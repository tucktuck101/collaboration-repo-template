# Architecture Decision Records

An ADR records a decision that was expensive to make and would be expensive to
reverse: what we chose, what else we considered, and what it costs us.

## Index

| ADR | Title | Status | Date |
| --- | --- | --- | --- |
| [0001](ADR-0001-agent-collaboration-model.md) | Agent collaboration model | accepted | 2026-01-01 |

Keep this table up to date; it is the first thing anyone reads.

## When to write one

Write an ADR when a change would:

- introduce, replace or remove a dependency, service or data store
- change a public interface, data model or a contract in `.agents/contracts/`
- change how agents hand off work, or what a role may do
- affect security, privacy, authentication or authorisation
- be expensive or embarrassing to reverse
- set a precedent that others will copy

Do not write one for a decision that is local to a module and easy to change;
record that in the issue plan.

## Process

1. An agent may draft an ADR using the `architecture-decision` skill, with
   `status: proposed`.
2. Humans discuss it on the driving issue or the Pull Request.
3. **A human** changes the status to `accepted` or `rejected`, and puts their
   name in `deciders`. Agents never change ADR status.
4. Implementation happens in a separate issue and Pull Request.
5. A superseded ADR keeps its file; both files cross-reference each other.

## Statuses

| Status | Meaning |
| --- | --- |
| `proposed` | Drafted, not yet decided |
| `accepted` | Decided, and in force |
| `rejected` | Considered and declined — kept, so it is not re-proposed blindly |
| `superseded` | Replaced by a later ADR, which is named in this one |
| `deprecated` | No longer relevant; nothing replaced it |

## Numbering and naming

`ADR-<nnnn>-<kebab-case-title>.md`, four digits, sequential, never reused.

## Template

```markdown
---
adr: 0002
title: Short decision title
status: proposed        # proposed | accepted | rejected | superseded | deprecated
date: 2026-03-14
deciders: ["<HUMAN 1>", "<HUMAN 2>"]
issue: 61
supersedes: null
superseded_by: null
---

# ADR-0002 — Short decision title

## Context

What forces are in play, and what is true today. Enough that a reader who was
not there understands why this needed deciding.

## Options considered

### Option A — do nothing
How it works, what it costs, what it forecloses.

### Option B — …

### Option C — …

## Decision

We will … (one sentence, active voice).

## Consequences

**Easier:** …
**Harder:** …
**Now maintained:** …

## Reversal cost

What it would take to undo this in six months.

## Alternatives rejected

Why each other option lost, in one line each.

## References

Links, issues, prior ADRs, sources.
```
