---
adr: 1
title: Agent collaboration model
status: accepted
date: 2026-01-01
deciders: ["<TEMPLATE MAINTAINER>"]
issue: null
supersedes: null
superseded_by: null
---

# ADR-0001 — Agent collaboration model

## Context

A small team wants to use several coding-agent vendors — different people
prefer different tools, and using two vendors on one change is a genuine
quality mechanism, because a reviewer that shares the author's context is not
much of a reviewer.

The obvious design is an orchestrator: a service that holds agent sessions,
routes tasks between them, keeps a run database, and merges when the tests go
green. Everything about that design is attractive in a demo and expensive in
practice:

- it becomes a component to operate, with credentials to every vendor
- it puts shared state somewhere the team's existing review tools cannot see
- it lets work happen that no human reviewed, which is exactly the failure mode
  that costs the most to recover from
- it couples the team to whichever vendors the orchestrator supports

Meanwhile, three things already exist and are already trusted: Git isolates
parallel work, GitHub stores shared state and gates merges, and every vendor's
agent can read files in a repository.

The forces at the point of decision:

1. Two or more humans must work in parallel without collisions.
2. Any vendor must be able to perform any stage, replaceably.
3. Every merged change needs an accountable human who can explain it.
4. Verification must be genuinely independent of the build.
5. The team must not have to run or pay for new infrastructure.
6. It must be usable in a course or assessment setting, where provenance and
   disclosure matter.

## Options considered

### Option A — do nothing; ad-hoc agent use with normal Pull Requests

Each person uses their tool as they like; review happens at the Pull Request.
Cheap and familiar. But nothing makes planning explicit, nothing makes
verification independent, nothing prevents two agents on one branch, and there
is no record of which stage produced what. It works until two people and two
agents touch the same area in the same week.

### Option B — an autonomous multi-agent orchestrator

A runtime that holds sessions, passes messages between agents, records runs in
a database and merges on green. Highest ceiling, highest cost: a service to
operate, vendor credentials in one place, shared state outside GitHub, and
merges no human authored. It also inverts accountability — when something goes
wrong, the answer to "who decided this?" is "the pipeline".

### Option C — artefact-based, human-led stages on GitHub (chosen)

Humans invoke one agent per stage. Each stage reads files, writes one artefact,
and stops. GitHub holds the shared state and the gates. Git worktrees isolate
parallel work. Scripts give humans, agents and CI one interface. No new
infrastructure, no vendor lock-in, and every transition is visible in a diff.

The cost is real: more human involvement per change, and no unattended
throughput.

## Decision

We will coordinate multi-agent work through **human-led stages that exchange
versioned artefacts in the repository, with GitHub as the control plane**, and
we will not build an agent runtime, an agent-to-agent protocol or an agent run
database in version 0.1.

Concretely:

- `AGENTS.md` is the canonical instruction file; vendor files are generated
  shims, drift-checked in CI.
- Roles (planner, builder, verifier, integrator, process-maintainer) have
  machine-readable permissions and one artefact each.
- Handoffs are Markdown files with schema-validated frontmatter in
  `work/ISSUE-<n>/`, recording the commits they were written against.
- One issue, one branch, one write agent, one worktree.
- Verification runs in a fresh context, preferably on a different vendor, and
  is invalidated automatically when the branch head moves.
- Humans approve plans, accept ADRs and perform every merge.

## Consequences

**Easier**

- Adding or swapping a vendor: write an adapter; the artefacts do not change.
- Reviewing: the plan, the build report and the verification are in the diff.
- Auditing: who did what, with which tool, is recorded per stage.
- Onboarding: the whole process is readable text with no service to explain.
- Reproducing CI locally: the workflow runs the same script you do.

**Harder**

- Throughput: a human is in the loop at every gate, by design.
- Ceremony on small changes: even a one-line fix wants an issue and a short
  plan. Teams that find this intolerable should change the gates deliberately
  in a new ADR rather than skipping them quietly.
- Cross-issue awareness: no shared agent memory means the integrator stage does
  real work.

**Now maintained**

- The scripts, the skills, the contracts, and the drift check — a small amount
  of Bash and Python that the team owns.

## Reversal cost

Low to moderate. The artefacts are plain files; an orchestrator could later
read and write the same ones. Nothing in this decision blocks adding automation
later, and the schemas were designed with that in mind (`run.schema.json`
records a stage without requiring a transcript). Removing the human gates,
however, would be a values change and would need its own ADR.

## Alternatives rejected

- **Option A (ad hoc)** — no independent verification, no isolation guarantee,
  no provenance.
- **Option B (orchestrator)** — new infrastructure, vendor coupling, shared
  state outside GitHub, and merges without a human author.
- **Agent-to-agent messaging** — the message becomes the record, and it is not
  reviewable. A file in a Pull Request is.
- **Transcript storage** — large, sensitive, and it tempts a verifier into
  reading how the code was written, destroying independence.
- **Naming models in the workflow** — would date immediately and would break
  vendor neutrality; capability profiles in a local, git-ignored file instead.

## References

- `docs/vision.md` — principles
- `docs/architecture.md` — how the pieces fit
- `.agents/manifest.yml` — the machine-readable expression of this decision
- `.agents/policies/approvals.yml` — the human gates
