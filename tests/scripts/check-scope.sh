#!/usr/bin/env bash
# scripts/check-scope: allowed, forbidden, unplanned and untouched paths.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/harness.sh"

describe "check-scope"

SANDBOX="$(new_sandbox)"
cd "$SANDBOX"

it "prints help"
assert_success ./scripts/check-scope --help
assert_output_contains "Usage: ./scripts/check-scope"

it "requires an issue number"
assert_failure ./scripts/check-scope

it "fails when there is no task contract"
assert_failure ./scripts/check-scope --issue 42
assert_output_contains "missing work/ISSUE-42/task.yml"

./scripts/task-create --issue 42 >/dev/null
fill_task "$SANDBOX" 42
fill_plan "$SANDBOX" 42 approved
BASE="$(sandbox_commit "$SANDBOX" "chore: task artefacts for 42")"

it "passes when the change is inside the allowed paths"
mkdir -p src
printf 'marker\n' > src/sample.txt
sandbox_commit "$SANDBOX" "feat: add sample (#42)" >/dev/null
assert_success ./scripts/check-scope --issue 42 --base "$BASE"
assert_output_contains "in scope: src/sample.txt"

it "fails when a file outside the allowed paths changed"
mkdir -p lib
printf 'out of scope\n' > lib/other.txt
sandbox_commit "$SANDBOX" "chore: touch an unrelated file" >/dev/null
assert_failure ./scripts/check-scope --issue 42 --base "$BASE"
assert_output_contains "out of scope: lib/other.txt"

it "reports the violation but exits 0 with --warn-only"
assert_success ./scripts/check-scope --issue 42 --base "$BASE" --warn-only
assert_output_contains "out of scope: lib/other.txt"

it "fails when a forbidden path changed"
git rm -q lib/other.txt
mkdir -p .github/workflows
printf 'name: sneaky\n' > .github/workflows/sneaky.yml
sandbox_commit "$SANDBOX" "chore: add a workflow" >/dev/null
assert_failure ./scripts/check-scope --issue 42 --base "$BASE"
assert_output_contains "forbidden path changed"

it "warns about an allowed file that the plan did not name"
git rm -q .github/workflows/sneaky.yml
mkdir -p src/extra
printf 'unplanned\n' > src/extra/unplanned.txt
"${PYTHON_BIN:-python3}" - <<'PY'
import io
path = "work/ISSUE-42/plan.md"
with io.open(path, encoding="utf-8") as handle:
    text = handle.read()
text = text.replace('  - "src/**"', '  - "src/sample.txt"')
with io.open(path, "w", encoding="utf-8") as handle:
    handle.write(text)
PY
sandbox_commit "$SANDBOX" "chore: unplanned file" >/dev/null
assert_success ./scripts/check-scope --issue 42 --base "$BASE"
assert_output_contains "allowed but not in the plan: src/extra/unplanned.txt"

it "excludes the issue's own artefacts by default"
assert_output_not_contains "work/ISSUE-42/task.yml"

it "includes them with --include-work"
assert_success ./scripts/check-scope --issue 42 --base "$BASE" --include-work
assert_output_contains "work/ISSUE-42"

it "warns about a planned path that was never touched"
"${PYTHON_BIN:-python3}" - <<'PY'
import io
path = "work/ISSUE-42/plan.md"
with io.open(path, encoding="utf-8") as handle:
    text = handle.read()
text = text.replace('  - "src/sample.txt"', '  - "src/sample.txt"\n  - "src/never-created.txt"')
with io.open(path, "w", encoding="utf-8") as handle:
    handle.write(text)
PY
assert_success ./scripts/check-scope --issue 42 --base "$BASE"
assert_output_contains "planned but not changed: src/never-created.txt"

finish
