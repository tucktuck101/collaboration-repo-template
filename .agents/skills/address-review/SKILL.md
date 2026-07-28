---
name: address-review
description: Use when a verification report or a human review has produced named findings that must be resolved. Handles each finding individually and reports its outcome as RESOLVED, PARTIALLY_RESOLVED, NOT_CHANGED_WITH_RATIONALE, NEEDS_DECISION or OUT_OF_SCOPE.
role: builder
stage: address-review
artifact: updated build-handoff.md plus a findings response table
---

# Skill — address-review

## Purpose

Close out review findings honestly: fix what should be fixed, argue clearly
about what should not, and never silently ignore anything.

## When to use

- `verification.md` returned `CHANGES_REQUIRED` or `PASS_WITH_FOLLOW_UP`.
- A human reviewer left findings on the Pull Request.
- A security review produced findings.

## When not to use

- No findings exist — nothing to address.
- The findings amount to a different approach — go back to `plan-issue`.
- You are the verifier for this change. Verifiers do not fix code.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| Issue number | yes | `--issue <n>` |
| Findings | yes | From `verification.md`, review comments, or both |
| Approved plan | yes | Fixes stay inside the agreed approach |
| Branch and worktree | yes | The issue's own build worktree |

## Required reading order

1. `AGENTS.md`
2. The issue and `work/ISSUE-<n>/task.yml`
3. This skill
4. `work/ISSUE-<n>/verification.md` and the Pull Request review comments
5. `work/ISSUE-<n>/plan.md`
6. The code each finding names

## Procedure

1. Enumerate every finding, from every source, with a stable identifier (`F1`,
   `F2`, or the review comment link). Missing one is the main failure mode.
2. For each finding, decide the outcome before touching code:

   | Outcome | Use when |
   | --- | --- |
   | `RESOLVED` | Fixed completely, with evidence |
   | `PARTIALLY_RESOLVED` | Improved, with the remainder named and filed |
   | `NOT_CHANGED_WITH_RATIONALE` | You disagree, with a technical reason |
   | `NEEDS_DECISION` | A human must choose; state the options |
   | `OUT_OF_SCOPE` | Real, but a separate issue — file it and link it |

3. Fix in small, separate commits, one per finding where practical, so the
   reviewer can follow: `fix(scope): address F2 — validate empty input (#<n>)`.
4. Add a regression test for every behavioural finding. A finding fixed without
   a test tends to come back.
5. Do not expand scope while fixing. A finding that requires new behaviour is
   `OUT_OF_SCOPE` or `NEEDS_DECISION`, not a quiet feature addition.
6. Re-run `./scripts/check` and `./scripts/check-scope --issue <n>`.
7. Update `work/ISSUE-<n>/build-handoff.md`: new result commit, new deviations,
   and the findings response table.
8. Post the findings response table on the Pull Request so the reviewer can
   check it against their own comments. Do not resolve their conversations for
   them.
9. Because the head moved, the change **must be reverified**. Say so explicitly
   in your handoff and re-run
   `./scripts/check-verification-freshness --issue <n>` to prove it is stale.

## Outputs

- Commits that fix the findings, with tests
- An updated `build-handoff.md` with the new result commit
- A findings response table:

  | ID | Finding | Outcome | Evidence or rationale | Follow-up issue |
  | --- | --- | --- | --- | --- |

- The standard handoff block, stating that reverification is required

## Permission boundaries

- Stay inside `scope.allowed_paths` and the approved approach.
- Do not edit `verification.md` — it is the verifier's artefact and a record.
- Do not resolve or hide reviewer conversations, and do not approve or merge.
- Do not disable a check to make a finding disappear.

## Escalation

- A finding contradicts the approved plan or the acceptance criteria.
- Two reviewers disagree with each other.
- A fix would require an architecture change or a new dependency.
- A finding suggests the whole approach is wrong — stop and replan.

## Completion criteria

- [ ] Every finding has exactly one recorded outcome
- [ ] Every `RESOLVED` finding has evidence — a test, a command or a diff line
- [ ] Every `PARTIALLY_RESOLVED`, `OUT_OF_SCOPE` item has a filed follow-up
- [ ] Every `NOT_CHANGED_WITH_RATIONALE` has a technical reason, not a
      preference
- [ ] `./scripts/check` and `./scripts/check-scope` pass
- [ ] `build-handoff.md` records the new result commit
- [ ] Reverification has been requested
