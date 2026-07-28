---
name: decompose-work
description: Use when a PRD, epic or issue is too large for one reviewable Pull Request. Produces a dependency-aware set of small, independently verifiable issues, with a suggested order and parallelisation plan for two or more collaborators.
role: planner
stage: decompose
artifact: proposed issue set (chat)
---

# Skill — decompose-work

## Purpose

Split large work into issues that are small enough to plan, build, verify and
review one at a time — and ordered so that two people can work in parallel
without colliding.

## When to use

- A PRD section needs turning into issues.
- An issue's plan would touch many subsystems, or the diff would be large
  enough that a human could not review it carefully.
- Two collaborators want to work on the same feature at once.
- An issue has repeatedly bounced between build and verification.

## When not to use

- The work is already one focused change — plan it.
- The request is not yet clear — use `refine-issue` first.
- The split depends on an unmade architecture decision — resolve that first.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| The PRD section, epic or large issue | yes | The thing being split |
| `docs/architecture.md` | yes | Seams to split along |
| Number of parallel collaborators | no | Defaults to two |

## Required reading order

1. `AGENTS.md`
2. The PRD section, epic or issue
3. `docs/architecture.md`
4. `docs/decisions/` — accepted ADRs that constrain the split
5. The existing code at the seams you intend to split along
6. This skill

## Procedure

1. Restate the whole outcome in one sentence, so the parts can be checked
   against it.
2. Identify natural seams: interface boundaries, data-model changes,
   user-visible slices. Prefer vertical slices that deliver observable value
   over horizontal layers that cannot be verified alone.
3. Draft each candidate issue with a title, a one-line outcome, and at least
   one observable acceptance criterion.
4. Apply the size test to each: could one person plan, build, verify and review
   it in a focused sitting, and is the diff small enough to review carefully?
   If not, split again.
5. Apply the independence test: can it be verified without merging a sibling?
   If not, either merge the two issues or record the dependency explicitly.
6. Build the dependency graph. Mark `blocked-by`, `blocks` and `related-to`.
   Flag any cycle — a cycle means the seam is wrong.
7. Identify shared-file risk: two issues editing the same file concurrently.
   Either sequence them, or narrow each issue's `scope.allowed_paths`.
8. Propose an order and a parallelisation plan: which issues each collaborator
   can own simultaneously, and where they must wait.
9. Name what is deliberately deferred, so the plan is honest about scope.

## Outputs

A proposal in chat containing:

- The overall outcome, restated
- A numbered list of proposed issues, each with outcome, acceptance criteria,
  exclusions, scope paths, risk level and estimated size
- A dependency table or simple graph
- A suggested order, and a parallel-work plan for the collaborators
- Shared-file collision risks and how the split avoids them
- Explicitly deferred work

## Permission boundaries

- Read-only. Do not create issues, branches or files unless asked.
- Do not decide architecture; if a split requires a decision, escalate.
- Do not create more than roughly a week of issues at once — a stale backlog is
  worse than none.

## Escalation

- The work cannot be split without an architecture decision.
- Every candidate split produces issues that cannot be verified alone.
- The PRD is ambiguous about the outcome.
- The dependency graph contains a cycle you cannot remove.

## Completion criteria

- [ ] Every proposed issue has at least one observable acceptance criterion
- [ ] Every proposed issue is independently reviewable, or its dependency is
      recorded
- [ ] Dependencies form a directed acyclic graph
- [ ] Shared-file collisions are identified and mitigated
- [ ] A parallel-work plan for the collaborators is included
- [ ] Deferred work is named
