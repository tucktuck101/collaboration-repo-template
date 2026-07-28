#!/usr/bin/env bash
# A very small Bash test harness.
#
# No dependencies, no framework. Each file in tests/scripts/ is a normal Bash
# script that sources this file, calls assertions, and ends with `finish`.
#
#   source "$(dirname "${BASH_SOURCE[0]}")/../lib/harness.sh"
#   describe "task-create"
#   it "creates the artefacts"
#   assert_success ./scripts/task-create --issue 42
#   finish
#
# Every test runs inside a temporary directory created by `new_sandbox`, and
# nothing ever writes to the developer's working tree.

# shellcheck shell=bash
set -uo pipefail          # NOT -e: assertions decide what is fatal.

TEST_PASSED=0
TEST_FAILED=0
CURRENT_TEST="(none)"
SANDBOXES=()

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  T_RED=$'\033[31m'; T_GREEN=$'\033[32m'; T_DIM=$'\033[2m'; T_RESET=$'\033[0m'
else
  T_RED=""; T_GREEN=""; T_DIM=""; T_RESET=""
fi

TEMPLATE_ROOT="${TEMPLATE_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
export TEMPLATE_ROOT

describe() { printf '\n%s── %s ──%s\n' "$T_DIM" "$1" "$T_RESET"; }

it() { CURRENT_TEST="$1"; }

pass() {
  TEST_PASSED=$((TEST_PASSED + 1))
  printf '  %sPASS%s %s\n' "$T_GREEN" "$T_RESET" "${1:-$CURRENT_TEST}"
}

fail() {
  TEST_FAILED=$((TEST_FAILED + 1))
  printf '  %sFAIL%s %s\n' "$T_RED" "$T_RESET" "$CURRENT_TEST"
  printf '       %s\n' "$1"
  if [[ -n "${2:-}" ]]; then
    printf '%s\n' "$2" | head -25 | sed 's/^/       | /'
  fi
}

# --- assertions ----------------------------------------------------------
# LAST_OUTPUT and LAST_STATUS are set by every command assertion.
LAST_OUTPUT=""
LAST_STATUS=0

run_capture() {
  LAST_OUTPUT="$("$@" 2>&1)"
  LAST_STATUS=$?
  return 0
}

assert_success() {
  run_capture "$@"
  if [[ "$LAST_STATUS" -eq 0 ]]; then
    pass
  else
    fail "expected success, got exit $LAST_STATUS from: $*" "$LAST_OUTPUT"
  fi
}

assert_failure() {
  run_capture "$@"
  if [[ "$LAST_STATUS" -ne 0 ]]; then
    pass
  else
    fail "expected failure, got exit 0 from: $*" "$LAST_OUTPUT"
  fi
}

assert_output_contains() {
  local needle="$1"
  if printf '%s' "$LAST_OUTPUT" | grep -qF -- "$needle"; then
    pass "$CURRENT_TEST — output contains '$needle'"
  else
    fail "output does not contain '$needle'" "$LAST_OUTPUT"
  fi
}

assert_output_not_contains() {
  local needle="$1"
  if printf '%s' "$LAST_OUTPUT" | grep -qF -- "$needle"; then
    fail "output unexpectedly contains '$needle'" "$LAST_OUTPUT"
  else
    pass "$CURRENT_TEST — output omits '$needle'"
  fi
}

assert_file_exists() {
  if [[ -f "$1" ]]; then pass "$CURRENT_TEST — $1 exists"
  else fail "expected file to exist: $1"; fi
}

assert_file_missing() {
  if [[ ! -e "$1" ]]; then pass "$CURRENT_TEST — $1 absent"
  else fail "expected file to be absent: $1"; fi
}

assert_file_contains() {
  local file="$1" needle="$2"
  if [[ -f "$file" ]] && grep -qF -- "$needle" "$file"; then
    pass "$CURRENT_TEST — $file contains '$needle'"
  else
    fail "$file does not contain '$needle'" "$( [[ -f $file ]] && head -20 "$file")"
  fi
}

assert_equals() {
  if [[ "$1" == "$2" ]]; then pass
  else fail "expected '$2', got '$1'"; fi
}

# --- sandboxes -----------------------------------------------------------
# new_sandbox [--git] -> prints the path of a fresh temporary repository
# containing the agent system, the scripts and a minimal docs tree.
new_sandbox() {
  local with_git=1
  [[ "${1:-}" == "--no-git" ]] && with_git=0
  local dir
  dir="$(mktemp -d "${TMPDIR:-/tmp}/agent-template-test.XXXXXX")"
  SANDBOXES+=("$dir")

  cp -R "$TEMPLATE_ROOT/.agents" "$dir/.agents"
  cp -R "$TEMPLATE_ROOT/scripts" "$dir/scripts"
  rm -rf "$dir/scripts/lib/__pycache__"
  cp "$TEMPLATE_ROOT/AGENTS.md" "$dir/AGENTS.md"
  cp "$TEMPLATE_ROOT/.gitignore" "$dir/.gitignore"
  # The generated vendor shims, so drift and manifest checks have something to
  # compare against.
  cp "$TEMPLATE_ROOT/CLAUDE.md" "$dir/CLAUDE.md"
  cp "$TEMPLATE_ROOT/GEMINI.md" "$dir/GEMINI.md"
  mkdir -p "$dir/.cursor/rules" "$dir/.github"
  cp "$TEMPLATE_ROOT/.cursor/rules/agents.mdc" "$dir/.cursor/rules/agents.mdc"
  cp -R "$TEMPLATE_ROOT/.github/." "$dir/.github/"
  mkdir -p "$dir/docs/decisions" "$dir/work" "$dir/tests"
  cp "$TEMPLATE_ROOT/docs/prd0.md" "$dir/docs/prd0.md"
  cp "$TEMPLATE_ROOT/docs/architecture.md" "$dir/docs/architecture.md"
  cp "$TEMPLATE_ROOT/docs/glossary.md" "$dir/docs/glossary.md"
  cp "$TEMPLATE_ROOT/docs/vision.md" "$dir/docs/vision.md"
  cp "$TEMPLATE_ROOT/docs/github-setup.md" "$dir/docs/github-setup.md"
  cp "$TEMPLATE_ROOT/docs/decisions/README.md" "$dir/docs/decisions/README.md"
  printf '# work\n' > "$dir/work/README.md"

  if [[ "$with_git" -eq 1 ]]; then
    git -C "$dir" init -q -b main
    git -C "$dir" config user.email "test@example.invalid"
    git -C "$dir" config user.name "Test Harness"
    git -C "$dir" config commit.gpgsign false
    git -C "$dir" add -A
    git -C "$dir" commit -qm "test: sandbox baseline"
  fi
  printf '%s\n' "$dir"
}

sandbox_commit() {
  local dir="$1" message="${2:-test: change}"
  git -C "$dir" add -A
  git -C "$dir" commit -qm "$message"
  git -C "$dir" rev-parse HEAD
}

# fill_task <sandbox> <issue> — replace the task template placeholders with
# values that satisfy the schema, so validation can be tested past that point.
fill_task() {
  # Note: bash expands every word of a `local` statement before assigning any
  # of them, so a later variable cannot reference an earlier one on the same
  # line. Declare dependent variables separately.
  local dir="$1" issue="$2"
  local file="$dir/work/ISSUE-$issue/task.yml"
  local sha; sha="$(git -C "$dir" rev-parse HEAD 2>/dev/null || echo UNKNOWN)"
  cat > "$file" <<EOF
artifact: task
schema_version: "0.1"
issue: $issue
title: "Add a sample capability"
type: feature
risk: low
owner: "test-owner"
status: ready
branch: issue/$issue-issue-$issue
base_branch: main
base_commit: "$sha"
created: "2026-01-01"
acceptance_criteria:
  - id: AC1
    statement: "The sample file exists and contains the marker"
    check: "grep marker src/sample.txt"
exclusions:
  - "Does not change unrelated modules"
dependencies: []
risks:
  - "None of consequence"
scope:
  allowed_paths:
    - "work/ISSUE-$issue/**"
    - "src/**"
  forbidden_paths:
    - ".github/**"
verification:
  commands:
    - "./scripts/check"
  independence: different-vendor-preferred
documentation_impact: none
architecture_impact: none
security_impact: none
EOF
}

# fill_plan <sandbox> <issue> [approval-state]
fill_plan() {
  local dir="$1" issue="$2" state="${3:-approved}"
  local file="$dir/work/ISSUE-$issue/plan.md"
  local sha; sha="$(git -C "$dir" rev-parse HEAD 2>/dev/null || echo UNKNOWN)"
  local approver="null"
  [[ "$state" == "approved" ]] && approver='"test-reviewer"'
  cat > "$file" <<EOF
---
artifact: plan
schema_version: "0.1"
issue: $issue
role: planner
stage: plan
skill: plan-issue
base_commit: "$sha"
base_branch: main
created: "2026-01-01"
approval:
  state: $state
  approver: $approver
  date: null
architecture_impact: none
security_impact: none
adr_required: false
planned_paths:
  - "src/**"
verification_commands:
  - "./scripts/check"
open_questions: 0
estimated_size: xs
---

# Plan — issue #$issue

## Objective
Add a sample file.

## Existing behaviour
There is no sample file.

## Relevant files
src/sample.txt

## Proposed changes
1. Create src/sample.txt containing the marker.

## Data-flow implications
None.

## Test changes
None required for a fixture.

## Edge cases
None.

## Security considerations
None: no input, no secrets, no network.

## Documentation impact
None.

## Architecture impact
None.

## Explicit exclusions
- No changes outside src/.

## Verification commands
./scripts/check

## Open questions
None.
EOF
}

# fill_handoff <sandbox> <issue> <result-sha>
fill_handoff() {
  local dir="$1" issue="$2" result="$3"
  local base; base="$(git -C "$dir" rev-parse --verify -q HEAD~1 || git -C "$dir" rev-parse HEAD)"
  cat > "$dir/work/ISSUE-$issue/build-handoff.md" <<EOF
---
artifact: build-handoff
schema_version: "0.1"
issue: $issue
role: builder
stage: build
skill: build-issue
base_commit: "$base"
result_commit: "$result"
branch: issue/$issue-issue-$issue
created: "2026-01-01"
outcome: COMPLETE
plan_followed: true
deviations: 0
files_changed: 1
tests_changed: 0
checks:
  - command: "./scripts/check"
    result: pass
---

# Build handoff — issue #$issue

## Outcome
Created the sample file.

## Base and result commits
Base $base, result $result.

## Files changed
src/sample.txt

## Tests added or changed
None.

## Commands executed and results
./scripts/check -> pass

## Plan deviations
None.

## Assumptions
None.

## Known limitations
None.

## Areas requiring reviewer attention
None.
EOF
}

# fill_verification <sandbox> <issue> <result-sha> [verdict]
fill_verification() {
  local dir="$1" issue="$2" result="$3" verdict="${4:-PASS}"
  local base; base="$(git -C "$dir" rev-parse --verify -q HEAD~1 || git -C "$dir" rev-parse HEAD)"
  cat > "$dir/work/ISSUE-$issue/verification.md" <<EOF
---
artifact: verification
schema_version: "0.1"
issue: $issue
role: verifier
stage: verify
skill: verify-change
base_commit: "$base"
result_commit: "$result"
created: "2026-01-01"
verdict: $verdict
independence:
  fresh_context: true
  same_vendor_as_build: false
  read_build_transcript: false
acceptance_criteria:
  total: 1
  met: 1
  not_met: 0
  not_assessable: 0
findings:
  blocking: 0
  major: 0
  minor: 0
  nit: 0
checks:
  - command: "./scripts/check"
    result: pass
security_reviewed: true
accessibility_reviewed: not-applicable
follow_up_issues: []
---

# Verification — issue #$issue

## Acceptance-criteria matrix
AC1 met.

## Plan conformance
Followed.

## Functional correctness
Correct.

## Test quality
Adequate for a fixture.

## Regression risk
None.

## Security
No security surface.

## Accessibility
Not applicable.

## Maintainability
Fine.

## Documentation
Not required.

## Unnecessary changes
None.

## Findings
None.

## Verdict
PASS
EOF
}

cleanup_sandboxes() {
  local dir
  for dir in ${SANDBOXES[@]+"${SANDBOXES[@]}"}; do
    if [[ -d "$dir" && "$dir" == *agent-template-test.* ]]; then
      # Remove any worktrees first so git does not leave locks behind.
      chmod -R u+w "$dir" 2>/dev/null || true
      rm -rf "$dir"
    fi
  done
}

finish() {
  cleanup_sandboxes
  printf '\n  %d passed, %d failed\n' "$TEST_PASSED" "$TEST_FAILED"
  [[ "$TEST_FAILED" -eq 0 ]] || exit 1
  exit 0
}

trap cleanup_sandboxes EXIT
