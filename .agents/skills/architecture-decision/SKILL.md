---
name: architecture-decision
description: Use when a material, cross-cutting or hard-to-reverse decision must be made — a dependency, an interface, a data model, a contract, a collaboration rule. Produces a proposed ADR in docs/decisions/. A human accepts or rejects it; agents never do.
role: process-maintainer
stage: architecture-decision
artifact: docs/decisions/ADR-<n>-<slug>.md (status proposed)
---

# Skill — architecture-decision

## Purpose

Record a decision, its options and its consequences, so that six months later
someone can tell what was decided, why, and what would justify changing it.

## When to use

A change would:

- introduce, replace or remove a dependency, service or data store
- change a public interface, data model, or a contract in `.agents/contracts/`
- change how agents hand off work, or what a role may do
- affect security, privacy, authentication or authorisation
- be expensive or embarrassing to reverse
- set a precedent others will copy

## When not to use

- The decision is local to one module and easily reversed — record it in the
  plan.
- The question is "which library?" with no cross-cutting consequence — use
  `research-decision` and note the outcome in the plan.
- An accepted ADR already covers it — follow it, or propose superseding it.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| The decision, as a question | yes | One sentence |
| Options and evidence | yes | Often from `research-decision` |
| Constraints | yes | PRD, existing architecture, team, licence, budget |

## Required reading order

1. `AGENTS.md`
2. The driving issue
3. `docs/prd0.md`
4. `docs/architecture.md`
5. `docs/decisions/README.md` and the existing ADRs — especially any this one
   would supersede
6. This skill

## Procedure

1. Pick the next ADR number: the highest existing number plus one, four digits.
2. Copy the structure from `docs/decisions/README.md`.
3. Write the **context**: the forces in play, in plain language — what makes
   this a decision rather than an obvious choice. Include what is true today.
4. Write the **options**, at least three, including "do nothing". For each:
   how it works, what it costs, what it forecloses.
5. Write the **decision** as a single, unambiguous sentence in the active
   voice: "We will …".
6. Write the **consequences**: what becomes easier, what becomes harder, what
   must now be maintained, and what would have to happen to reverse it.
7. Note the **reversal cost** honestly, and any migration implied.
8. Record who was consulted, and any dissent. Dissent that is recorded is
   useful; dissent that is smoothed over is a future argument.
9. Set `status: proposed`. **Never** set `accepted` — a human does that, and
   the human's name goes in the file.
10. Link the ADR from the driving issue and from `docs/architecture.md` if it
    changes the described structure.
11. If this supersedes an earlier ADR, say so in both files.
12. If the decision changes the agent system, the implementation goes in a
    separate agent-system issue and Pull Request.

## Outputs

`docs/decisions/ADR-<nnnn>-<slug>.md` with frontmatter (number, title, status
`proposed`, date, deciders placeholder, related issue) and the sections:
Context, Options considered, Decision, Consequences, Reversal cost,
Alternatives rejected, References.

Plus the standard handoff block, and a request for human acceptance.

## Permission boundaries

- Write one file: the new ADR. Update `docs/architecture.md` only if the plan
  or the issue asked for it.
- Never change the status of an ADR to `accepted`, `rejected` or `superseded`
  — a human does that.
- Never implement the decision in the same change as proposing it.
- Never edit an accepted ADR's decision text; supersede it with a new ADR.

## Escalation

- The deciders disagree, and the choice is a product or business judgement.
- The decision has legal, licensing, privacy or cost implications.
- The decision would contradict an accepted ADR — propose superseding it
  explicitly rather than quietly diverging.

## Completion criteria

- [ ] ADR file created with the next sequential number and `status: proposed`
- [ ] Context explains the forces, not just the conclusion
- [ ] At least three options, including doing nothing
- [ ] Decision stated in one active sentence
- [ ] Consequences and reversal cost stated, including the downsides
- [ ] Superseded ADRs are cross-referenced
- [ ] A human has been asked to accept or reject
- [ ] No implementation was started
