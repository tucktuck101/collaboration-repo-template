#!/usr/bin/env bash
# scripts/check-verification-freshness: missing, stale, rewritten, current.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/harness.sh"

describe "check-verification-freshness"

SANDBOX="$(new_sandbox)"
cd "$SANDBOX"

it "prints help"
assert_success ./scripts/check-verification-freshness --help
assert_output_contains "Usage: ./scripts/check-verification-freshness"

it "requires an issue number"
assert_failure ./scripts/check-verification-freshness

it "fails when there is no verification report"
./scripts/task-create --issue 42 >/dev/null
rm work/ISSUE-42/verification.md
assert_failure ./scripts/check-verification-freshness --issue 42
assert_output_contains "no verification report"

it "fails when the report still has placeholder metadata"
./scripts/task-create --issue 42 --only verification >/dev/null
assert_failure ./scripts/check-verification-freshness --issue 42
assert_output_contains "verification metadata is invalid"

it "fails when result_commit is not a real SHA"
fill_verification "$SANDBOX" 42 "0000000000000000000000000000000000000000"
assert_failure ./scripts/check-verification-freshness --issue 42
assert_output_contains "not in this repository"

it "passes when the verified commit is the current head"
mkdir -p src && printf 'marker\n' > src/sample.txt
HEAD_SHA="$(sandbox_commit "$SANDBOX" "feat: add sample (#42)")"
fill_verification "$SANDBOX" 42 "$HEAD_SHA"
assert_success ./scripts/check-verification-freshness --issue 42
assert_output_contains "verification is current"

it "fails when code changed after the verified commit"
printf 'changed after verification\n' >> src/sample.txt
sandbox_commit "$SANDBOX" "feat: change after verification (#42)" >/dev/null
assert_failure ./scripts/check-verification-freshness --issue 42
assert_output_contains "require reverification"

it "passes again once reverified at the new head"
NEW_HEAD="$(git rev-parse HEAD)"
fill_verification "$SANDBOX" 42 "$NEW_HEAD"
assert_success ./scripts/check-verification-freshness --issue 42

it "tolerates later commits that only touch the issue's own artefacts"
printf '\nA note added while documenting the review.\n' >> work/ISSUE-42/verification.md
sandbox_commit "$SANDBOX" "docs: record the review (#42)" >/dev/null
assert_success ./scripts/check-verification-freshness --issue 42
assert_output_contains "only touch"

it "rejects a CHANGES_REQUIRED verdict"
CURRENT="$(git rev-parse HEAD)"
fill_verification "$SANDBOX" 42 "$CURRENT" CHANGES_REQUIRED
assert_failure ./scripts/check-verification-freshness --issue 42
assert_output_contains "does not permit merging"

it "rejects a BLOCKED verdict"
fill_verification "$SANDBOX" 42 "$CURRENT" BLOCKED
assert_failure ./scripts/check-verification-freshness --issue 42

it "accepts PASS_WITH_FOLLOW_UP"
fill_verification "$SANDBOX" 42 "$CURRENT" PASS_WITH_FOLLOW_UP
assert_success ./scripts/check-verification-freshness --issue 42

it "fails when the branch was rewritten so the verified commit is unreachable"
# Move to an earlier commit, then rewrite the report there: the verified commit
# exists but is no longer an ancestor of this head.
sandbox_commit "$SANDBOX" "docs: record the final verification (#42)" >/dev/null
git checkout -q --detach HEAD~3
fill_verification "$SANDBOX" 42 "$CURRENT" PASS
assert_failure ./scripts/check-verification-freshness --issue 42
assert_output_contains "not an ancestor"

finish
