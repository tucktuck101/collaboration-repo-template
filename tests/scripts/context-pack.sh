#!/usr/bin/env bash
# scripts/context-pack: role routing, required files, missing-file detection.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/harness.sh"

describe "context-pack"

SANDBOX="$(new_sandbox)"
cd "$SANDBOX"

it "prints help"
assert_success ./scripts/context-pack --help
assert_output_contains "Usage: ./scripts/context-pack"

it "requires an issue number"
assert_failure ./scripts/context-pack --role planner

it "requires a role"
assert_failure ./scripts/context-pack --issue 42
assert_output_contains "role is required"

it "rejects an unknown role"
assert_failure ./scripts/context-pack --issue 42 --role deployer
assert_output_contains "unknown role"

it "rejects an unknown skill"
assert_failure ./scripts/context-pack --issue 42 --role planner --skill invent-things
assert_output_contains "unknown skill"

it "reports missing required artefacts and exits non-zero"
assert_failure ./scripts/context-pack --issue 42 --role planner
assert_output_contains "MISSING"
assert_output_contains "work/ISSUE-42/task.yml"

./scripts/task-create --issue 42 >/dev/null
fill_task "$SANDBOX" 42

it "succeeds for the planner once the task contract exists"
assert_success ./scripts/context-pack --issue 42 --role planner
assert_output_contains "AGENTS.md"
assert_output_contains ".agents/skills/plan-issue/SKILL.md"
assert_output_contains "docs/prd0.md"

it "puts the canonical instructions first"
run_capture ./scripts/context-pack --issue 42 --role planner
FIRST="$(printf '%s' "$LAST_OUTPUT" | grep -n '^1\. ' | head -1)"
if [[ "$FIRST" == *"AGENTS.md"* ]]; then pass; else
  fail "AGENTS.md is not the first required file" "$FIRST"; fi

it "selects the right default skill per role"
assert_success ./scripts/context-pack --issue 42 --role builder
assert_output_contains "build-issue"
assert_success ./scripts/context-pack --issue 42 --role verifier
assert_output_contains "verify-change"

it "requires the plan for the builder"
run_capture ./scripts/context-pack --issue 42 --role builder
assert_output_contains "work/ISSUE-42/plan.md"

it "tells the verifier not to read the builder's transcript"
run_capture ./scripts/context-pack --issue 42 --role verifier
assert_output_contains "transcript"

it "lists excluded paths for every role"
assert_output_contains "Do not read"
assert_output_contains ".worktrees/"

it "records the base commit and branch"
assert_output_contains "Base commit"
assert_output_contains "$(git rev-parse HEAD)"

it "does not dump file contents into the manifest"
LINES="$(printf '%s' "$LAST_OUTPUT" | wc -l | tr -d ' ')"
if [[ "$LINES" -lt 80 ]]; then pass; else
  fail "the context pack is $LINES lines; it should be a manifest, not a dump"; fi

it "writes the manifest to the git-ignored context directory with --write"
assert_success ./scripts/context-pack --issue 42 --role planner --write
assert_file_exists "work/ISSUE-42/context/planner.md"
run_capture git check-ignore -q work/ISSUE-42/context/planner.md
if [[ "$LAST_STATUS" -eq 0 ]]; then pass; else
  fail "the generated context manifest is not git-ignored"; fi

finish
