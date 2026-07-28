#!/usr/bin/env bash
# scripts/check-branch-scope: base-branch rule, mixing rule, exemptions.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/harness.sh"

describe "check-branch-scope"

SANDBOX="$(new_sandbox)"
cd "$SANDBOX"

it "prints help"                                                    # AC1
assert_success ./scripts/check-branch-scope --help
assert_output_contains "Usage: ./scripts/check-branch-scope"

it "passes on a clean base branch"
assert_success ./scripts/check-branch-scope

# --- rule A: agent-system changes on the base branch ----------------------

it "rejects an agent-system change on the base branch"              # AC2
printf '\n# touched by the test\n' >> scripts/check
assert_failure ./scripts/check-branch-scope
assert_output_contains "scripts/check"
assert_output_contains "base branch"

it "names the fix in the failure message"                           # AC8
assert_failure ./scripts/check-branch-scope
assert_output_contains "worktree-create"

it "rejects an untracked agent-system file on the base branch"      # AC2
git checkout -q -- scripts/check
printf '#!/usr/bin/env bash\n' > scripts/brand-new-thing
assert_failure ./scripts/check-branch-scope
assert_output_contains "scripts/brand-new-thing"

it "allows the same change on an agent-system branch"               # AC3
git checkout -q -b agent-system/4-example
assert_success ./scripts/check-branch-scope
assert_output_contains "Branch scope is correct"

it "allows the same change on an issue branch"                      # AC3
git checkout -q -b issue/9-example
assert_success ./scripts/check-branch-scope

it "honours the escape hatch on the base branch"                    # AC6
git checkout -q main
ALLOW_BASE_BRANCH_AGENT_SYSTEM=1 assert_success ./scripts/check-branch-scope
assert_output_contains "ALLOW_BASE_BRANCH_AGENT_SYSTEM"
assert_output_contains "scripts/brand-new-thing"

it "reports violations but exits 0 under --warn-only"
assert_success ./scripts/check-branch-scope --warn-only

it "treats docs and work artefacts as neutral"
rm -f scripts/brand-new-thing
printf '\n<!-- test -->\n' >> docs/architecture.md
mkdir -p work/ISSUE-9 && printf 'issue: 9\n' > work/ISSUE-9/task.yml
assert_success ./scripts/check-branch-scope
rm -rf work/ISSUE-9
git checkout -q -- docs/architecture.md

# --- exemption while onboarding is in progress ----------------------------

it "skips while onboarding is incomplete"                           # AC5
printf 'completed: false\n' > onboarding.yml
printf '\n# owner\n' >> .github/CODEOWNERS
assert_success ./scripts/check-branch-scope
assert_output_contains "onboarding is in progress"

it "does not skip once onboarding records completion"               # AC5
printf 'completed: true\n' > onboarding.yml
assert_failure ./scripts/check-branch-scope
assert_output_contains ".github/CODEOWNERS"
rm -f onboarding.yml
git checkout -q -- .github/CODEOWNERS

# --- rule B: mixing agent-system and product changes ----------------------

it "rejects a change mixing agent-system and product paths"         # AC7
git checkout -q -b issue/10-mixed
mkdir -p src
printf 'print("hello")\n' > src/app.py
printf '\n# touched by the test\n' >> scripts/check
assert_failure ./scripts/check-branch-scope
assert_output_contains "mixes agent-system and product"
assert_output_contains "src/app.py"
assert_output_contains "scripts/check"

it "allows a product-only change on an issue branch"
git checkout -q -- scripts/check
assert_success ./scripts/check-branch-scope

# --- detached HEAD --------------------------------------------------------

it "skips when HEAD is detached"
rm -rf src
git checkout -q main
git checkout -q --detach
assert_success ./scripts/check-branch-scope
assert_output_contains "detached"
git checkout -q main

# --- merged history must not re-trigger the check -------------------------
# A separate sandbox with a real origin, because the rule only consults
# commits ahead of origin/<base>.

it "stays green on the base branch after a legitimate merge"        # AC4
MERGE_SANDBOX="$(new_sandbox)"
cd "$MERGE_SANDBOX"
REMOTE="$(mktemp -d "${TMPDIR:-/tmp}/agent-template-remote.XXXXXX")"
git init -q --bare "$REMOTE"
git remote add origin "$REMOTE"
git push -q -u origin main

git checkout -q -b agent-system/11-merged
printf '\n# authored on a branch\n' >> scripts/check
git add -A && git commit -qm "chore: agent-system change on a branch"
git checkout -q main
git merge -q --no-ff -m "Merge agent-system/11-merged" agent-system/11-merged

# main now carries the change, as a merge commit, and is ahead of origin/main.
assert_success ./scripts/check-branch-scope
assert_output_contains "Branch scope is correct"

it "still catches a direct non-merge commit on the base branch"     # AC2
printf '\n# committed straight to main\n' >> scripts/check
git add -A && git commit -qm "chore: straight to main"
assert_failure ./scripts/check-branch-scope
assert_output_contains "scripts/check"

rm -rf "$REMOTE"
cd "$SANDBOX"
