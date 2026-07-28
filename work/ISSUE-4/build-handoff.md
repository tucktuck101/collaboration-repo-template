---
artifact: build-handoff
schema_version: "0.1"
issue: 4
role: builder
stage: build
skill: build-issue
base_commit: "009607cdca9d22c9514d18b18abe6f1a9edd5345"
result_commit: "4715b74685378a46653ddfba3349146a4596fe34"
branch: agent-system/4-branch-scope-gate
created: "2026-07-28"
author:
  human: "@tucktuck101"
  tool: "claude-code"
outcome: COMPLETE
plan_followed: true
deviations: 4
files_changed: 8
tests_changed: 2
dependencies_added: []
known_limitations: 3
needs_security_review: false
checks:
  - command: "./scripts/check"
    result: pass
  - command: "./scripts/test"
    result: pass
  - command: "./scripts/check-scope --issue 4"
    result: pass
  - command: "./scripts/task-validate --issue 4"
    result: pass
needs_reviewer_attention:
  - "The change-set definition in collect_ahead: --no-merges --first-parent is what keeps CI green after a merge"
  - "The path classifier: two categories were widened beyond the approved plan"
  - "tests/scripts/check-branch-scope.sh AC4 case, which needs a real origin remote to be meaningful"
---

# Build handoff — issue #4

## Outcome

`scripts/check-branch-scope` is implemented and registered as step 4 of
`./scripts/check`. It enforces two rules: agent-system files may not change on
the base branch, and agent-system and product paths may not appear in the same
change set. `scripts/validate-agent-config` now fails when a tracked
`onboarding.yml` records `completed: true`. Thirty-three new assertions cover
the behaviour and the whole suite passes.

Four deviations from the approved plan, all discovered by the tests, all
recorded below. Two of them are bugs the plan would have shipped.

## Base and result commits

- Base commit: `009607cdca9d22c9514d18b18abe6f1a9edd5345`
- Result commit: `4715b74685378a46653ddfba3349146a4596fe34`
- Branch: `agent-system/4-branch-scope-gate`

This handoff is committed after the result commit, so the branch head is one
commit ahead of it. That later commit touches only `work/ISSUE-4/`.

## Files changed

| Path | Change | Why |
| --- | --- | --- |
| `scripts/check-branch-scope` | added | The check itself |
| `scripts/check` | modified | Registers it as step 4; usage renumbered to 9 steps |
| `scripts/validate-agent-config` | modified | Tracked-and-completed `onboarding.yml` guard (AC10) |
| `tests/scripts/check-branch-scope.sh` | added | 33 assertions covering AC1-AC8 |
| `tests/scripts/agent-config.sh` | modified | Three cases for AC10 |
| `docs/github-setup.md` | modified | New section 0, the master/instance boundary (AC12) |
| `AGENTS.md` | modified | Command list, section 4 |
| `README.md` | modified | Command list |

## Tests added or changed

| Test | New or changed | What it proves |
| --- | --- | --- |
| `check-branch-scope.sh` | new | `--help` exits 0 (AC1) |
| `check-branch-scope.sh` | new | Modified and untracked agent-system files on the base branch fail (AC2) |
| `check-branch-scope.sh` | new | The same change passes on `agent-system/*` and `issue/*` (AC3) |
| `check-branch-scope.sh` | new | A merge into the base branch stays green, with a real origin remote (AC4) |
| `check-branch-scope.sh` | new | A direct non-merge commit on the base branch still fails (AC2) |
| `check-branch-scope.sh` | new | Incomplete `onboarding.yml` skips; completed does not (AC5) |
| `check-branch-scope.sh` | new | The env var downgrades to a warning (AC6) |
| `check-branch-scope.sh` | new | Mixed agent-system and product paths fail (AC7) |
| `check-branch-scope.sh` | new | The failure names the `worktree-create` fix (AC8) |
| `check-branch-scope.sh` | new | Detached HEAD skips |
| `check-branch-scope.sh` | new | `docs/`, `work/` and `--warn-only` behave as specified |
| `agent-config.sh` | changed | Tracked + completed fails; untracked or incomplete passes (AC10) |

## Commands executed and results

```text
./scripts/check-branch-scope --help          -> exit 0
bash tests/scripts/check-branch-scope.sh     -> 33 passed, 0 failed
bash tests/scripts/agent-config.sh           -> 32 passed, 0 failed
./scripts/check                              -> OK, all 12 test files passed,
                                                check-branch-scope reported OK
./scripts/check-scope --issue 4              -> OK, all changed files in scope
./scripts/task-validate --issue 4            -> OK for stage build
```

## Plan deviations

1. **`--first-parent` added to the ahead-commit query.** The plan said
   `git diff --name-only origin/<base>..HEAD`. The AC4 test failed against it:
   after merging a branch into the base, the branch's own work commit is still
   reachable from the base branch, so the check flagged a legitimate merge —
   the permanently-red-`main` failure mode the plan set out to avoid. Narrowing
   to `rev-list --no-merges --first-parent` excludes work that arrived by merge
   while still catching commits made straight onto the base branch. Both cases
   are now tested.

2. **`onboarding.yml` and `project.env` classified as neutral.** The plan said
   to mirror `task-policy.yml` exactly, which classifies them as product. The
   AC5 test failed as a result: a repository mid-onboarding has both
   `onboarding.yml` (product, under the mirrored rules) and
   `.github/CODEOWNERS` (agent-system) modified, so rule B fired on the exact
   situation AC5 exists to exempt.

3. **This template's own test harness classified as agent-system.** Again a
   deviation from mirroring `task-policy.yml`. `./scripts/check` failed on this
   very branch: `scripts/*` is agent-system but `tests/*` was product, so
   changing a script and its tests together read as mixing. `tests/run`,
   `tests/lib/`, `tests/scripts/` and `tests/fixtures/` are now agent-system;
   everything else under `tests/` stays product, so an adopting project's own
   tests are unaffected.

4. **`ONBOARDING-REMAINING.md` left untracked rather than gitignored.**
   Gitignoring it means editing `.gitignore`, which is outside this issue's
   `scope.allowed_paths`. Left for the public-repo hardening issue.

## Assumptions

- The base branch is whatever `default_base_branch` resolves to (`origin/HEAD`,
  then a local `main`/`master`, then `main`). The plan did not say, and reusing
  the existing helper keeps one definition in the repository.
- `--warn-only` should mirror `check-scope`'s flag of the same name, including
  suppressing the exit code but not the output.
- A repository with no `origin/<base>` ref degrades to a working-tree-only
  check and says so, rather than failing. A shallow CI clone is the common
  case and failing there would be a false positive.

## Known limitations

1. **`.github/workflows/task-policy.yml` has the same two classification bugs**
   found in deviations 2 and 3. Its "Check agent-system labelling" step would
   fail any pull request that changes a script and its tests together, and any
   that touches `onboarding.yml` alongside agent-system files. It is in this
   issue's `forbidden_paths`, so it was deliberately not touched. **This will
   fire on this very pull request.** It needs its own issue.
2. **`scripts/check-scope` does not see untracked files.** It uses `git diff`,
   so the two new files in this change were reported as "planned but not
   changed" rather than verified as in scope. Pre-existing, not introduced
   here, but it weakens the scope guarantee for any change that adds files.
3. **A squash merge performed locally** produces a non-merge commit on the base
   branch and would be flagged. Squash merges happen on GitHub in this
   workflow, so this is theoretical, but it is a real false-positive path.

## Areas requiring reviewer attention

- **`collect_ahead` in `scripts/check-branch-scope`.** The `--no-merges
  --first-parent` pair is the single most consequential line. If it is wrong,
  CI on `main` goes permanently red or the check silently stops catching
  direct commits. Both directions have tests; please confirm the tests actually
  prove what they claim rather than trusting them.
- **The `classify` function.** It now diverges from `task-policy.yml` in two
  places, deliberately. Judge whether the divergence is right and whether
  `task-policy.yml` should be brought into line rather than the reverse.
- **The AC4 test.** It is the only one that constructs a real origin remote. If
  that setup is wrong, the test passes for the wrong reason and the most
  important regression is uncovered.
- **The AC5 exemption** keys off the working tree because `scripts/onboard`
  never commits — verified by grepping the script for `git add`/`git commit`.
  If that ever changes, the exemption breaks silently.

## Acceptance criteria self-assessment

| Criterion | Claim | Evidence |
| --- | --- | --- |
| AC1 | met | `./scripts/check-branch-scope --help` exits 0; test "prints help" |
| AC2 | met | Tests "rejects an agent-system change on the base branch", "rejects an untracked agent-system file", "still catches a direct non-merge commit" |
| AC3 | met | Tests "allows the same change on an agent-system branch", "on an issue branch" |
| AC4 | met | Test "stays green on the base branch after a legitimate merge", with a real origin |
| AC5 | met | Tests "skips while onboarding is incomplete", "does not skip once onboarding records completion" |
| AC6 | met | Test "honours the escape hatch on the base branch" |
| AC7 | met | Test "rejects a change mixing agent-system and product paths" |
| AC8 | met | Test "names the fix in the failure message"; `scripts/check-branch-scope` failure block |
| AC9 | met | `scripts/check` step 4; Summary block shows `check-branch-scope OK` |
| AC10 | met | Three cases in `tests/scripts/agent-config.sh` |
| AC11 | met | `tests/scripts/check-branch-scope.sh`, 33 assertions, passing under `./scripts/test` |
| AC12 | met | `docs/github-setup.md` section 0 |
| AC13 | met | `./scripts/check` exits 0 on this branch |
