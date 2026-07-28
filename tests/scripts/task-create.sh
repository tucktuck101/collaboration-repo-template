#!/usr/bin/env bash
# scripts/task-create: scaffolding, argument validation, overwrite refusal.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/harness.sh"

describe "task-create"

SANDBOX="$(new_sandbox)"
cd "$SANDBOX"

it "prints help and exits 0"
assert_success ./scripts/task-create --help
assert_output_contains "Usage: ./scripts/task-create"

it "rejects a missing issue number"
assert_failure ./scripts/task-create
assert_output_contains "issue number is required"

it "rejects a non-numeric issue number"
assert_failure ./scripts/task-create --issue abc
assert_output_contains "invalid issue number"

it "rejects a negative issue number"
assert_failure ./scripts/task-create --issue -5

it "rejects an unknown option"
assert_failure ./scripts/task-create --issue 42 --nonsense

it "rejects an invalid slug"
assert_failure ./scripts/task-create --issue 42 --slug "Not A Slug"
assert_output_contains "invalid slug"

it "rejects an unknown --only value"
assert_failure ./scripts/task-create --issue 42 --only nonsense
assert_output_contains "--only must be one of"

it "creates all five artefacts"
assert_success ./scripts/task-create --issue 42
assert_file_exists "work/ISSUE-42/task.yml"
assert_file_exists "work/ISSUE-42/plan.md"
assert_file_exists "work/ISSUE-42/build-handoff.md"
assert_file_exists "work/ISSUE-42/verification.md"
assert_file_exists "work/ISSUE-42/retrospective.md"

it "substitutes the template tokens"
assert_file_contains "work/ISSUE-42/task.yml" "issue: 42"
assert_file_contains "work/ISSUE-42/plan.md" "Plan — issue #42"
assert_output_not_contains "{{ISSUE}}"
run_capture grep -r "{{" work/ISSUE-42/
it "leaves no unsubstituted {{TOKEN}} behind"
if [[ "$LAST_STATUS" -ne 0 ]]; then pass; else
  fail "unsubstituted tokens remain" "$LAST_OUTPUT"; fi

it "records the current base commit"
EXPECTED_SHA="$(git rev-parse HEAD)"
assert_file_contains "work/ISSUE-42/task.yml" "$EXPECTED_SHA"

it "uses the derived branch name"
assert_file_contains "work/ISSUE-42/task.yml" "branch: issue/42-issue-42"

it "honours an explicit slug"
assert_success ./scripts/task-create --issue 43 --slug export-project
assert_file_contains "work/ISSUE-43/task.yml" "branch: issue/43-export-project"

# --- overwrite protection ------------------------------------------------
printf 'HUMAN EDIT\n' >> work/ISSUE-42/plan.md

it "refuses to overwrite an existing artefact by default"
assert_success ./scripts/task-create --issue 42
assert_output_contains "already exists"
assert_file_contains "work/ISSUE-42/plan.md" "HUMAN EDIT"

it "refuses --force in a non-interactive shell without ASSUME_YES"
assert_failure env -u ASSUME_YES ./scripts/task-create --issue 42 --force < /dev/null
assert_file_contains "work/ISSUE-42/plan.md" "HUMAN EDIT"

it "overwrites with --force when consent is explicit"
assert_success env ASSUME_YES=1 ./scripts/task-create --issue 42 --force
run_capture grep -c "HUMAN EDIT" work/ISSUE-42/plan.md
if [[ "$LAST_STATUS" -ne 0 ]]; then pass; else
  fail "the human edit survived --force" "$LAST_OUTPUT"; fi

it "creates a single artefact with --only"
assert_success ./scripts/task-create --issue 44 --only task
assert_file_exists "work/ISSUE-44/task.yml"
assert_file_missing "work/ISSUE-44/plan.md"

finish
