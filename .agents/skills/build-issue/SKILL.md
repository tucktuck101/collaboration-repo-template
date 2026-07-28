---
name: build-issue
description: Use when a human has approved an issue plan and the code must now be written. Implements exactly that plan on the issue branch in its own worktree, adds tests, and produces work/ISSUE-<n>/build-handoff.md. Never merges.
role: builder
stage: build
artifact: work/ISSUE-<n>/build-handoff.md
---

# Skill — build-issue

## Purpose

Implement one approved plan, with tests, inside the declared scope — and report
truthfully what was done, what deviated and what still is not right.

## When to use

- `work/ISSUE-<n>/plan.md` exists with `approval.state: approved`.
- You are working in the issue's own worktree on the issue's own branch.

## When not to use

- The plan is missing, unapproved or stale relative to the current base.
- You are fixing review findings — `address-review`.
- You are combining branches — `integrate-branches`.
- You are changing `AGENTS.md`, `.agents/**`, `.github/**` or `scripts/**` in a
  product issue — that needs its own agent-system issue.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| Issue number | yes | `--issue <n>` |
| Approved plan | yes | `work/ISSUE-<n>/plan.md` |
| `task.yml` scope | yes | `scope.allowed_paths` bounds the work |
| Worktree | yes | `./scripts/worktree-create --issue <n> --role build` |

## Required reading order

1. `AGENTS.md`
2. The issue and `work/ISSUE-<n>/task.yml`
3. `docs/prd0.md` — only as far as the issue needs
4. `docs/architecture.md`
5. This skill
6. `work/ISSUE-<n>/plan.md` (the approved plan)
7. The code and tests the plan names

Run `./scripts/context-pack --issue <n> --role builder`.

## Procedure

1. Confirm the plan is approved and note its `base_commit`. If the branch has
   moved far from it, say so before starting.
2. Confirm you are in the right worktree and on the right branch:
   `git rev-parse --abbrev-ref HEAD`.
3. Re-read the acceptance criteria. They, not the plan's prose, define done.
4. Implement the plan's numbered changes in order. Keep commits small and
   reference the issue: `feat(scope): summary (#<n>)`.
5. Write tests as the plan specifies. Where practical, watch a new test fail
   before the change and pass after — and say in the handoff whether you did.
6. Stay inside `scope.allowed_paths`. If you need a path outside it, stop and
   escalate. Do not opportunistically reformat, rename or refactor.
7. Update the documentation the plan named, in this same change.
8. Run the checks:
   ```bash
   ./scripts/format
   ./scripts/check
   ./scripts/check-scope --issue <n>
   ```
   Record the exact commands and their real results.
9. If a check fails and the fix is inside the plan, fix it. If the fix would
   change the approach, stop and escalate.
10. Record every deviation from the plan as you make it, with its reason. Do
    not reconstruct them afterwards from memory.
11. Commit, then capture the result commit: `git rev-parse HEAD`.
12. Write `work/ISSUE-<n>/build-handoff.md` and commit it. Set `result_commit`
    to the commit that contains the code — note in the handoff if the artefact
    commit is later, which is normal.
13. Validate: `./scripts/task-validate --issue <n>`, then `./scripts/pr-ready
    --issue <n>`.
14. Hand back to your human with the standard handoff block. **Do not open,
    approve or merge a Pull Request unless your operator asks you to open one.**

## Outputs

`work/ISSUE-<n>/build-handoff.md` containing base commit, result commit,
outcome, files changed, tests added or changed, commands executed and their
results, plan deviations, assumptions, known limitations, and areas requiring
reviewer attention.

Plus the code, the tests, the documentation, and the handoff block.

## Permission boundaries

- Write only inside `scope.allowed_paths`, plus your own `build-handoff.md`.
- One branch, one worktree, one writer. Never touch another agent's worktree.
- Never merge, approve, force-push, or change repository settings.
- Never weaken, skip or exclude a test, lint rule or security check.
- Never add a dependency the plan did not name.
- Never commit secrets, `.env` files or `.agents/local-bindings.yml`.

## Escalation

- The plan is wrong, incomplete or impossible as written.
- The change needs paths outside the allowed scope.
- A pre-existing failure blocks you, unrelated to this issue.
- The work turns out to touch authentication, secrets, payments or personal
  data and the plan did not flag it.
- An architecture change or a new dependency becomes necessary.
- You cannot make a check pass honestly.

## Completion criteria

- [ ] Every acceptance criterion is implemented and demonstrated
- [ ] Tests cover the changed behaviour
- [ ] `./scripts/check` passes, or every failure is reported in the handoff
- [ ] `./scripts/check-scope --issue <n>` passes
- [ ] Documentation named by the plan is updated
- [ ] `build-handoff.md` is complete, with real commands and real results
- [ ] `./scripts/task-validate --issue <n>` passes
- [ ] Nothing was merged, approved or force-pushed
