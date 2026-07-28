---
name: research-decision
description: Use when a technical choice needs evidence before anyone commits — a library, a pattern, a data format, a migration strategy. Compares options against stated criteria and recommends one. The agent recommends; a human decides.
role: planner
stage: research
artifact: research summary (chat), optionally docs/decisions/ADR draft input
---

# Skill — research-decision

## Purpose

Give a human enough evidence to make a technical decision quickly and defend it
later. Not to make the decision.

## When to use

- An issue is labelled `type:research`.
- A plan is blocked on "which approach?" rather than "how?".
- Before `architecture-decision`, to supply the options and trade-offs.
- A dependency is being considered, replaced or removed.

## When not to use

- The decision is already recorded in an accepted ADR — follow it, or open an
  issue to supersede it.
- The choice is trivial and reversible — pick the conventional option, note it
  in the plan, and move on.
- The question is about *what* to build — that is `refine-issue`.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| The question, stated precisely | yes | If it is fuzzy, sharpen it first |
| Decision criteria | yes | Derived from the PRD and architecture if not given |
| Constraints | yes | Licence, runtime, budget, team skills, timeline |

## Required reading order

1. `AGENTS.md`
2. The research issue or the blocked plan
3. `docs/prd0.md` — what the product actually needs
4. `docs/architecture.md` and accepted ADRs — existing constraints
5. The current code that the decision touches
6. This skill

## Procedure

1. Write the question as a single sentence, and the decision criteria as a
   short weighted list (correctness, fit, operational cost, reversibility,
   maintenance burden, licence, accessibility, security).
2. Identify **at least three** options, and always include "do nothing" or "use
   what we already have" as one of them.
3. For each option, gather evidence: official documentation, source, licence,
   release cadence, known limitations. Prefer primary sources.
4. Where feasible and cheap, prototype the risky part in a scratch directory
   outside the repository, and report what you observed rather than what you
   expected.
5. Fill in the comparison table. Mark anything you could not verify as
   **unverified** — do not present a guess as a finding.
6. State the reversal cost of each option: how hard is it to undo in six
   months?
7. Recommend one option, in one paragraph, naming the criterion that decided
   it and the strongest argument against it.
8. State what would change the recommendation.
9. Hand to the human. If the decision is material and cross-cutting, the next
   step is `architecture-decision`.

## Outputs

- The question and decision criteria
- Options considered, including the status quo
- A comparison table against the criteria, with sources cited by URL or file
- Explicitly unverified claims, labelled
- Reversal cost per option
- One recommendation with its strongest counter-argument
- What evidence would change it
- Suggested next step: ADR, issue, or no change

## Permission boundaries

- Read-only in this repository. No dependencies installed into the project.
- Prototypes go in a temporary directory outside the working tree.
- Cite sources. Never invent a benchmark, a version number or a quotation.
- Do not sign up for services, create accounts or spend money.

## Escalation

- The criteria conflict and only a product owner can prioritise them.
- Every option is unacceptable — report that rather than picking the least bad.
- The decision has legal, licensing or privacy implications.
- Evaluating properly would need a spike larger than the issue itself.

## Completion criteria

- [ ] The question and criteria are written down
- [ ] At least three options, including the status quo
- [ ] Every claim is sourced, or marked unverified
- [ ] Reversal cost stated per option
- [ ] One recommendation, with its strongest counter-argument
- [ ] The decision is explicitly left to a human
