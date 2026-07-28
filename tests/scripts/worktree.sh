#!/usr/bin/env bash
# worktree-create / -list / -remove: argument validation and isolation rules.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/harness.sh"

describe "worktree scripts"

SANDBOX="$(new_sandbox)"
cd "$SANDBOX"

it "prints help for each worktree script"
assert_success ./scripts/worktree-create --help
assert_output_contains "Usage: ./scripts/worktree-create"
assert_success ./scripts/worktree-list --help
assert_success ./scripts/worktree-remove --help

# --- argument validation -------------------------------------------------
it "requires an issue number"
assert_failure ./scripts/worktree-create --role build
assert_output_contains "issue number is required"

it "requires a role"
assert_failure ./scripts/worktree-create --issue 42
assert_output_contains "role is required"

it "rejects an unknown role"
assert_failure ./scripts/worktree-create --issue 42 --role deploy
assert_output_contains "invalid role"

it "rejects a non-numeric issue"
assert_failure ./scripts/worktree-create --issue forty-two --role build

it "rejects an invalid slug"
assert_failure ./scripts/worktree-create --issue 42 --role build --slug "Bad Slug"
assert_output_contains "invalid slug"

it "rejects a branch name that breaks the convention"
assert_failure ./scripts/worktree-create --issue 42 --role build --branch "wip/whatever"
assert_output_contains "invalid branch name"

it "rejects an unknown option"
assert_failure ./scripts/worktree-create --issue 42 --role build --turbo

# --- build worktree ------------------------------------------------------
it "creates a build worktree on a new branch"
assert_success ./scripts/worktree-create --issue 42 --role build --slug export-project
assert_output_contains ".worktrees/issue-42-build"
if [[ -d .worktrees/issue-42-build ]]; then pass; else fail "worktree directory missing"; fi

it "checks out the expected branch there"
BRANCH="$(git -C .worktrees/issue-42-build rev-parse --abbrev-ref HEAD)"
assert_equals "$BRANCH" "issue/42-export-project"

it "refuses to create a second write worktree for the same branch"
assert_failure ./scripts/worktree-create --issue 42 --role integrate \
  --branch issue/42-export-project
assert_output_contains "already checked out"

it "refuses a destination that already exists and is not empty"
assert_failure ./scripts/worktree-create --issue 42 --role build --slug export-project
assert_output_contains "already exists"

# --- verify worktree -----------------------------------------------------
it "creates a detached verify worktree at a named commit"
TARGET_SHA="$(git rev-parse HEAD)"
assert_success ./scripts/worktree-create --issue 42 --role verify --commit "$TARGET_SHA"
assert_output_contains "detached"

it "leaves the verify worktree unable to advance a branch"
VERIFY_BRANCH="$(git -C .worktrees/issue-42-verify rev-parse --abbrev-ref HEAD)"
assert_equals "$VERIFY_BRANCH" "HEAD"

it "rejects a commit that does not exist"
assert_failure ./scripts/worktree-create --issue 43 --role verify \
  --commit deadbeefdeadbeefdeadbeefdeadbeefdeadbeef
assert_output_contains "not found"

# --- listing -------------------------------------------------------------
it "lists the worktrees it created"
assert_success ./scripts/worktree-list
assert_output_contains "issue-42-build"
assert_output_contains "issue-42-verify"

it "supports machine-readable output"
assert_success ./scripts/worktree-list --porcelain
assert_output_contains "issue/42-export-project"

# --- removal -------------------------------------------------------------
it "refuses to remove a worktree that does not exist"
assert_failure ./scripts/worktree-remove --issue 99 --role build
assert_output_contains "no such worktree"

it "refuses to remove a dirty worktree without --force"
printf 'uncommitted agent work\n' > .worktrees/issue-42-build/scratch.txt
assert_failure ./scripts/worktree-remove --issue 42 --role build
assert_output_contains "refusing to remove a dirty worktree"
if [[ -d .worktrees/issue-42-build ]]; then pass; else fail "the dirty worktree was removed"; fi

it "removes a dirty worktree with --force and explicit consent"
assert_success env ASSUME_YES=1 ./scripts/worktree-remove --issue 42 --role build --force
assert_file_missing ".worktrees/issue-42-build"

it "keeps the branch when the worktree is removed"
run_capture git show-ref --verify --quiet refs/heads/issue/42-export-project
if [[ "$LAST_STATUS" -eq 0 ]]; then pass; else fail "the branch was deleted unexpectedly"; fi

it "removes a clean worktree without --force"
assert_success ./scripts/worktree-remove --issue 42 --role verify
assert_file_missing ".worktrees/issue-42-verify"

it "refuses to remove the main working tree"
assert_failure ./scripts/worktree-remove --path .
assert_output_contains "main working tree"

finish
