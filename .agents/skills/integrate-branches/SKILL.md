---
name: integrate-branches
description: Use when two or more independently verified branches must be combined before merge. Surfaces textual and semantic conflicts, records every resolution, runs the full repository check, and hands the result to a human. Never merges to the base branch.
role: integrator
stage: integrate
artifact: work/integration/<date>-<topic>-notes.md
---

# Skill — integrate-branches

## Purpose

Combine approved work safely, and make incompatible assumptions visible before
they reach the base branch.

## When to use

- Two or more branches are verified `PASS` or `PASS_WITH_FOLLOW_UP` and touch
  overlapping code.
- A long-running branch must be brought up to date with the base branch.
- A human has asked for an integration and named the branches.

## When not to use

- Only one branch is involved — merge it normally, with human review.
- A branch has not been verified, or its verification is stale.
- The branches are independent and Git can merge them with no overlap; let the
  normal Pull Request flow handle it.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| Branch names | yes | Named by a human |
| Each branch's verification | yes | Verdict `PASS` or `PASS_WITH_FOLLOW_UP`, and current |
| Base branch | yes | Usually `main` |

## Required reading order

1. `AGENTS.md`
2. Each issue and `work/ISSUE-<n>/task.yml`
3. `docs/architecture.md`
4. This skill
5. Each `work/ISSUE-<n>/plan.md` and `verification.md`
6. `git diff <base>...<branch>` for every branch

## Procedure

1. Verify preconditions. For each branch, confirm the verification verdict and
   that `./scripts/check-verification-freshness --issue <n>` passes on that
   branch. Stop if any fails.
2. Record the base commit and every branch head SHA.
3. Create a fresh integration branch and worktree from the base branch:
   ```bash
   git fetch --all --prune
   ./scripts/worktree-create --issue <n> --role integrate --branch integrate/<date>-<topic>
   ```
4. Merge branches one at a time, in the order the humans agreed — usually the
   riskiest or most foundational first. Never squash away the individual
   histories without being asked.
5. Resolve **textual** conflicts conservatively: keep both intents, and if you
   cannot, stop and ask. Record each resolution.
6. Hunt for **semantic** conflicts, which Git will not show you:
   - the same behaviour implemented twice under different names
   - one branch changing a function's contract that another branch calls
   - competing migrations, fixtures, seeds or configuration defaults
   - shared constants, feature flags or environment variables set differently
   - tests that pass alone and contradict each other together
   - documentation that now describes two different behaviours
7. Run the complete check on the combined result:
   ```bash
   ./scripts/check
   ```
   Investigate anything that passed on each branch alone but fails together —
   that is the whole point of this stage.
8. Write `work/integration/<date>-<topic>-notes.md`: base commit, branch heads,
   merge order, every conflict and its resolution, every semantic issue found,
   check results, and which issues now need reverification.
9. Push the integration branch only if asked, and open a Pull Request only if
   asked. A human merges.

## Outputs

- An integration branch whose full check passes, or a clear report of why not
- `work/integration/<date>-<topic>-notes.md`
- An explicit list of issues requiring reverification
- The standard handoff block

## Permission boundaries

- Write only on the integration branch, in its own worktree.
- Never push to, or merge into, the base branch.
- Never redesign, refactor or "improve" completed work while integrating.
- Never drop a change from an input branch without recording it and saying so.
- Never resolve a conflict that changes agreed behaviour — escalate.

## Escalation

- Two branches make incompatible assumptions about behaviour or data.
- A conflict resolution would change what was verified.
- The combined result fails checks that each branch passed alone and the cause
  is a design disagreement.
- A branch's verification is stale or missing.

## Completion criteria

- [ ] Every input branch was verified and current before integration
- [ ] Base commit and all branch heads recorded
- [ ] Every textual conflict resolution is recorded
- [ ] Semantic conflicts were actively searched for, and the search is described
- [ ] `./scripts/check` passes on the integration branch, or failures are
      reported
- [ ] Issues needing reverification are named
- [ ] Nothing was merged into the base branch
