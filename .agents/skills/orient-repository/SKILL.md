---
name: orient-repository
description: Use when an agent or a new collaborator needs a fast, accurate map of this repository before doing any work — what it is, how work flows, where things live, and which commands to run. Produces a written orientation and changes nothing.
role: planner
stage: orient
artifact: none (chat summary only)
---

# Skill — orient-repository

## Purpose

Produce a concise, accurate orientation to this repository so the next stage
starts from facts rather than guesses. Reading, not doing.

## When to use

- First session in this repository, or first session after a long absence.
- A new human collaborator is being onboarded.
- Before `decompose-work` or `refine-issue` on an unfamiliar area.
- After a large merge, when the structure may have changed.

## When not to use

- You already have an issue and a plan — go to `plan-issue` or `build-issue`.
- You need a deep answer about one subsystem — read that subsystem directly.
- You are being asked to change something. This skill never changes anything.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| Repository checkout | yes | Any commit; record which one |
| Area of interest | no | Narrows the orientation |

## Required reading order

1. `AGENTS.md`
2. `README.md`
3. `docs/prd0.md` (or the current PRD)
4. `docs/architecture.md`
5. `.agents/manifest.yml`
6. `docs/decisions/` — index and any accepted ADR relevant to the area
7. The top-level directory listing, and `scripts/` help text

## Procedure

1. Record the commit you are inspecting (`git rev-parse HEAD`).
2. Read the files above, in order. Stop when further reading stops changing
   your summary.
3. Run `./scripts/doctor` and note what is missing locally. Do not install
   anything.
4. List the top-level directories and, for each, one sentence on its role.
5. Identify the standard commands from `AGENTS.md` section 4, and note which
   ones are configured versus skipped in this project.
6. Identify the work in flight: open `work/ISSUE-*/` directories and their
   most advanced artefact.
7. Note anything that surprised you or contradicted the documentation. That
   list is the most valuable part of the output.

## Outputs

A chat summary, no files changed:

- Repository purpose, in two sentences
- Commit inspected
- Directory map, one line each
- How work flows, in one short list
- Standard commands, and which are configured
- Work currently in flight
- Contradictions, gaps or stale documentation found
- What you would read next for a given task

## Permission boundaries

- Read-only. Create no branches, no commits, no files.
- Do not install dependencies or run project builds.
- Do not read `.env`, credentials or anything git-ignored.

## Escalation

- Documentation contradicts the code → report both, do not "fix" either.
- The repository has no `AGENTS.md` or no PRD → say so; that is the finding.

## Completion criteria

- [ ] The commit inspected is recorded
- [ ] Every required file was read, or its absence noted
- [ ] The summary is short enough to be read in two minutes
- [ ] Contradictions and gaps are listed explicitly
- [ ] Nothing in the working tree changed
