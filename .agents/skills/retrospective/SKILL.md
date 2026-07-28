---
name: retrospective
description: Use after an issue is merged or abandoned to turn what happened into one specific improvement to a skill, script, template or instruction. Produces work/ISSUE-<n>/retrospective.md. Short, evidence-based and blame-free.
role: process-maintainer
stage: retrospective
artifact: work/ISSUE-<n>/retrospective.md
---

# Skill — retrospective

## Purpose

Convert the friction of one issue into one concrete change to the agent system.
Not a diary; a change proposal with evidence.

## When to use

- An issue merged, especially after rework or a `CHANGES_REQUIRED` cycle.
- An issue was abandoned or blocked for a long time.
- A verification caught something that should have been caught earlier.
- Periodically, across several issues, when a pattern is suspected.

## When not to use

- Nothing notable happened and no artefact would change. Say that and skip it;
  an empty retrospective devalues the real ones.
- The issue is still in flight.
- As a place to criticise a person, or to praise a model.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| Issue number | yes | `--issue <n>` |
| All artefacts for the issue | yes | task, plan, handoff, verification |
| Pull Request history | yes | Review comments, force-pushes, rework commits |

## Required reading order

1. `AGENTS.md`
2. The issue and `work/ISSUE-<n>/task.yml`
3. This skill
4. `plan.md`, `build-handoff.md`, `verification.md` for the issue
5. The Pull Request conversation and commit history
6. The skills that were used, to see whether they were followed or worked around

## Procedure

1. Reconstruct the timeline from artefacts and commits: when each stage ran,
   what changed between them, where the delays and reversals were.
2. Answer each question with evidence, briefly:
   - **What worked** — what should be repeated deliberately?
   - **What caused rework** — which commit or comment triggered redoing work,
     and what was the earliest point it could have been prevented?
   - **Missing context** — what did an agent need to know that no artefact told
     it? This usually points at a template or a skill's reading order.
   - **Planning weaknesses** — what did the plan omit, assume or get wrong?
   - **Build misunderstandings** — where did the builder misread the plan or
     the code, and was the plan ambiguous or the code surprising?
   - **What verification caught** — and, more usefully, what it missed that a
     human found afterwards.
   - **Human interventions** — count them and, for each, ask whether a better
     artefact would have avoided it.
3. Look for the systemic cause, not the local one. "The builder forgot the
   migration" is local; "the plan template never asks about data migrations" is
   systemic and fixable.
4. Choose **exactly one** improvement. If you have several, propose the one
   with the best evidence and list the others as candidates.
5. Name the artefact to change: a specific skill, script, template, instruction
   file or workflow, by path.
6. State how you would know the change worked — the observable difference in
   the next similar issue.
7. Write `work/ISSUE-<n>/retrospective.md`.
8. If the improvement changes `AGENTS.md`, `.agents/**`, `.github/**` or
   `scripts/**`, open an agent-system issue (`type:agent-system`); that change
   gets its own branch and Pull Request.

## Outputs

`work/ISSUE-<n>/retrospective.md` containing: what worked, what caused rework,
missing context, planning weaknesses, build misunderstandings, what
verification caught, human interventions, one specific proposed improvement,
and the exact file that should change.

## Permission boundaries

- Write one file, plus optionally open an agent-system issue when asked.
- Do not implement the improvement here — that is a separate issue and Pull
  Request.
- Do not attribute failure to a person, a vendor or a model. Attribute it to a
  missing or misleading artefact, which is the thing you can fix.
- Do not record chat transcripts; the artefacts and commits are the record.

## Escalation

- The same improvement has been proposed and not implemented repeatedly.
- The friction comes from an approval gate that the team may want to change —
  that is an ADR, not a tweak.
- The retrospective reveals a security or data-handling problem in shipped
  work — file a defect immediately, do not wait.

## Completion criteria

- [ ] Timeline reconstructed from artefacts, not memory
- [ ] Every question answered with evidence, or explicitly marked "nothing"
- [ ] Human interventions counted
- [ ] Exactly one improvement proposed, specific enough to implement
- [ ] The file to change is named by path
- [ ] An agent-system issue is opened if the change touches the agent system
- [ ] The whole document can be read in three minutes
