---
name: refine-issue
description: Use when a request, bug report or idea is not yet implementable — vague outcome, no observable acceptance criteria, unclear scope. Produces a proposed, implementation-ready issue for a human to accept. Never changes accepted criteria itself.
role: planner
stage: refine
artifact: proposed issue body (chat), optionally work/ISSUE-<n>/task.yml
---

# Skill — refine-issue

## Purpose

Turn an incomplete request into an issue a different person could implement
and verify without asking follow-up questions.

## When to use

- An issue is labelled `status:triage` and lacks acceptance criteria.
- A human describes work in conversation and wants it captured properly.
- A defect report has no reproduction steps or no expected behaviour.
- Before planning, when the issue would force the planner to guess.

## When not to use

- The issue is already `status:ready` with observable criteria — plan it.
- The work is clearly several issues — use `decompose-work` first.
- The request is a technical choice rather than a change — use
  `research-decision`.
- You are tempted to *change* criteria a human already accepted. Propose
  instead, and say what you would change and why.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| The raw request or issue | yes | Text, transcript or issue URL |
| `docs/prd0.md` | yes | To place the request in product context |
| Related code | no | Enough to judge feasibility, not to design |

## Required reading order

1. `AGENTS.md`
2. The raw request or existing issue
3. `docs/prd0.md`
4. `docs/architecture.md` (only if feasibility is in question)
5. `.github/ISSUE_TEMPLATE/` — match the fields the team already collects
6. This skill

## Procedure

1. State the desired outcome in one sentence, in user-visible terms.
2. State the current behaviour. For a defect, give exact reproduction steps and
   the observed versus expected result.
3. Draft acceptance criteria. Each must be **observable**: name the command to
   run or the specific thing to inspect. Number them `AC1`, `AC2`, …
   - Reject "works correctly", "is fast", "is clean".
   - Accept "`./scripts/test` includes a case that fails before and passes
     after", "the exported file opens in <named tool> with all columns".
4. Write explicit exclusions — the adjacent things this issue will not do.
5. List dependencies on other issues, and the relationship.
6. List risks, and assign a level (`risk:low` | `risk:medium` | `risk:high`).
7. Suggest verification: what an independent reviewer should run and inspect.
8. State documentation impact and architecture impact.
9. If the answer to any of these is unknown, write the **question**, do not
   invent an answer.
10. Present the proposed issue to the human owner for acceptance. Once
    accepted, they (or you, if asked) create the issue and, if work is
    starting, run `./scripts/task-create --issue <n>`.

## Outputs

A proposed issue body using the matching form in `.github/ISSUE_TEMPLATE/`:

- Title, desired outcome, current behaviour
- Acceptance criteria `AC1..ACn`, each observable
- Exclusions, dependencies, risks and risk level
- Suggested verification
- Documentation and architecture impact
- Open questions for the human

Optionally, after the issue exists, a populated `work/ISSUE-<n>/task.yml`.

## Permission boundaries

- Read-only for code. You may write `work/ISSUE-<n>/task.yml` only when asked
  and only after the issue exists.
- Do not create, edit, label or close GitHub issues unless your operator asks;
  the default output is a proposal in chat.
- Never silently alter criteria a human has already accepted.

## Escalation

- The request conflicts with the PRD or an accepted ADR.
- Two stakeholders want incompatible outcomes.
- The work cannot be made observable without a product decision.
- Feasibility depends on an unmade architecture decision → `research-decision`
  or `architecture-decision`.

## Completion criteria

- [ ] Outcome stated in user-visible terms
- [ ] Every acceptance criterion names how it is observed
- [ ] Exclusions, dependencies, risks and verification are present
- [ ] Documentation and architecture impact stated
- [ ] Open questions listed rather than guessed
- [ ] A human has been asked to accept the proposal
