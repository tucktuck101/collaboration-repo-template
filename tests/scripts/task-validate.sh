#!/usr/bin/env bash
# scripts/task-validate: placeholders, schemas, sections, SHAs, sequencing.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/harness.sh"

describe "task-validate"

SANDBOX="$(new_sandbox)"
cd "$SANDBOX"

it "prints help"
assert_success ./scripts/task-validate --help
assert_output_contains "Usage: ./scripts/task-validate"

it "fails when the issue directory does not exist"
assert_failure ./scripts/task-validate --issue 99
assert_output_contains "no artefacts for issue #99"

it "rejects an unknown stage"
./scripts/task-create --issue 42 >/dev/null
assert_failure ./scripts/task-validate --issue 42 --stage nonsense
assert_output_contains "--stage must be one of"

it "fails a freshly scaffolded task because placeholders remain"
assert_failure ./scripts/task-validate --issue 42
assert_output_contains "unresolved placeholders"

it "passes once task.yml is filled in"
fill_task "$SANDBOX" 42
assert_success ./scripts/task-validate --issue 42

it "detects a schema violation in task.yml"
cp work/ISSUE-42/task.yml /tmp/task-42-backup.yml
sed -i.bak 's/^risk: low$/risk: catastrophic/' work/ISSUE-42/task.yml
rm -f work/ISSUE-42/task.yml.bak
assert_failure ./scripts/task-validate --issue 42
assert_output_contains "schema validation failed"
cp /tmp/task-42-backup.yml work/ISSUE-42/task.yml

it "detects a malformed commit SHA"
sed -i.bak 's/^base_commit: .*/base_commit: "not-a-sha"/' work/ISSUE-42/task.yml
rm -f work/ISSUE-42/task.yml.bak
assert_failure ./scripts/task-validate --issue 42
cp /tmp/task-42-backup.yml work/ISSUE-42/task.yml
assert_success ./scripts/task-validate --issue 42

it "requires plan.md at the plan stage"
rm work/ISSUE-42/plan.md
assert_failure ./scripts/task-validate --issue 42 --stage plan
assert_output_contains "missing required artefact"

it "accepts a filled, approved plan at the plan stage"
fill_plan "$SANDBOX" 42 approved
assert_success ./scripts/task-validate --issue 42 --stage plan

it "rejects an unapproved plan at the build stage"
fill_plan "$SANDBOX" 42 pending
RESULT_SHA="$(git rev-parse HEAD)"
fill_handoff "$SANDBOX" 42 "$RESULT_SHA"
assert_failure ./scripts/task-validate --issue 42 --stage build
assert_output_contains "not approved"

it "accepts an approved plan with a handoff at the build stage"
fill_plan "$SANDBOX" 42 approved
assert_success ./scripts/task-validate --issue 42 --stage build

it "detects a missing required section"
cp work/ISSUE-42/plan.md /tmp/plan-42-backup.md
grep -v "^## Edge cases$" /tmp/plan-42-backup.md > work/ISSUE-42/plan.md
assert_failure ./scripts/task-validate --issue 42 --stage plan
assert_output_contains "missing required section"
cp /tmp/plan-42-backup.md work/ISSUE-42/plan.md

it "fails when verification reviewed a different commit than the handoff"
OTHER_SHA="$(printf '%040d' 1 | tr '0' 'a')"
fill_verification "$SANDBOX" 42 "$OTHER_SHA"
assert_failure ./scripts/task-validate --issue 42 --stage verify
assert_output_contains "verification.md reviewed"

it "passes at the verify stage when the commits agree"
fill_verification "$SANDBOX" 42 "$RESULT_SHA"
assert_success ./scripts/task-validate --issue 42 --stage verify

# --- plan-before-build sequencing ----------------------------------------
describe "task-validate — plan-before-build sequencing"

SEQ="$(new_sandbox)"
cd "$SEQ"
./scripts/task-create --issue 7 >/dev/null
fill_task "$SEQ" 7
fill_plan "$SEQ" 7 approved
rm "$SEQ/work/ISSUE-7/build-handoff.md" "$SEQ/work/ISSUE-7/verification.md" \
   "$SEQ/work/ISSUE-7/retrospective.md"
PLAN_COMMIT="$(sandbox_commit "$SEQ" "plan: issue 7")"
BUILD_SHA="$PLAN_COMMIT"
fill_handoff "$SEQ" 7 "$BUILD_SHA"
sandbox_commit "$SEQ" "build: issue 7" >/dev/null

it "confirms the plan was committed before the handoff"
assert_success ./scripts/task-validate --issue 7 --stage build
assert_output_contains "plan.md was committed before build-handoff.md"

SEQ2="$(new_sandbox)"
cd "$SEQ2"
./scripts/task-create --issue 8 >/dev/null
fill_task "$SEQ2" 8
fill_plan "$SEQ2" 8 approved
HEAD_SHA="$(git -C "$SEQ2" rev-parse HEAD)"
fill_handoff "$SEQ2" 8 "$HEAD_SHA"
rm "$SEQ2/work/ISSUE-8/verification.md" "$SEQ2/work/ISSUE-8/retrospective.md"
sandbox_commit "$SEQ2" "plan and build together" >/dev/null

it "warns when the plan and the handoff land in one commit"
assert_success ./scripts/task-validate --issue 8 --stage build
assert_output_contains "cannot show that planning came first"

it "escalates that warning to a failure with --strict"
assert_failure ./scripts/task-validate --issue 8 --stage build --strict

finish
