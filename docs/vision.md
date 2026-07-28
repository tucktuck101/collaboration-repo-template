# Vision

> Replace this file with your project's vision when you adopt the template.
> Keep it to one page. It exists so that an agent reading it can tell whether a
> proposed change is in the spirit of the project.

## The problem

Coding agents are good at bounded, well-specified work and bad at knowing what
the team actually agreed. When several people each use a different agent, the
failure is not the code — it is the coordination: two agents editing the same
branch, a plan nobody approved, a review by the same context that wrote the
code, and a merge nobody can explain a week later.

## What this template is for

A small team — two people is the design point — should be able to use whatever
coding agents they like, in parallel, and still end up with changes that a
human understands, approved, and can defend.

The bet is that the coordination problem is solved by **artefacts and gates**,
not by more automation. GitHub already stores shared state. Git already
isolates parallel work. A Markdown file in the repository is already a
protocol every vendor's agent can read.

## Principles

1. **Humans coordinate.** Agents perform stages; people decide.
2. **GitHub is the control plane.** Issues and Pull Requests hold shared state;
   nothing important lives in a chat window.
3. **Artefacts are the protocol.** Plans, handoffs and verifications are files,
   reviewed like code.
4. **Stages are replaceable.** Any vendor can perform any stage, because the
   contract is a file, not an API.
5. **Verification is independent.** A fresh context, and preferably a different
   tool, checks the work — otherwise it is only a second opinion from the same
   opinion.
6. **Determinism where possible.** If a step has one right answer, it is a
   script, not a prompt.
7. **Honesty over green.** An unrun check is reported as unrun.
8. **The owner can explain it.** If nobody can explain a merged change, the
   process failed regardless of the test results.

## What success looks like

- Two collaborators run work in parallel without collisions or lost work.
- Every merged change has an issue, an approved plan, an independent
  verification and a named human owner.
- Switching one stage from one vendor to another costs nothing but a different
  command.
- The retrospectives change the template — the process improves from evidence.

## Non-goals

Autonomous agents, agent-to-agent messaging, a run database, transcript
storage, automatic merging, a dashboard, or a general orchestration framework.
Those are different products with different risks; see
`docs/decisions/ADR-0001-agent-collaboration-model.md`.
