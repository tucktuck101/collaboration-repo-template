---
name: update-documentation
description: Use when behaviour, structure, interfaces or process have changed and the documentation must catch up. Determines which of README, architecture, ADR, API, user guide and developer docs need changes, and makes them in the same change as the behaviour.
role: builder
stage: document
artifact: updated documentation files
---

# Skill — update-documentation

## Purpose

Keep the documentation true. Out-of-date documentation is worse than none,
because agents and humans both act on it.

## When to use

- As part of a build whose plan named documentation impact.
- A verification finding says the documentation is wrong or missing.
- A script, command or agent-system behaviour changed.
- A term needs defining consistently across the repository.

## When not to use

- To rewrite documentation stylistically while unrelated work is in flight.
- To document a decision — that is `architecture-decision`.
- To document something you have not verified is true.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| The change | yes | Diff, plan or merged issue |
| Issue number | yes | Documentation ships with its change |
| Audience | yes | User, contributor, or agent |

## Required reading order

1. `AGENTS.md`
2. The issue and `work/ISSUE-<n>/plan.md`
3. This skill
4. The current text of every document you intend to change
5. The code, to confirm what is actually true now

## Procedure

1. Work out who the reader is. User-facing behaviour, contributor process and
   agent instructions are three different documents.
2. Use this routing table:

   | Change | Document |
   | --- | --- |
   | User-visible behaviour | `README.md`, user guide |
   | How to contribute or review | `CONTRIBUTING.md` |
   | Repository structure or a new extension point | `docs/architecture.md` |
   | A material cross-cutting decision | new ADR in `docs/decisions/` |
   | A new or changed term | `docs/glossary.md` |
   | A new or changed script | script `--help`, `AGENTS.md` §4, `README.md` |
   | An agent process change | the relevant `SKILL.md`, `.agents/manifest.yml` |
   | Vendor mechanics | `.agents/adapters/<vendor>.md`, then regenerate shims |
   | Agent policy | `AGENTS.md` — **never** a vendor shim |

3. Make the smallest true change. Do not restructure a document while
   correcting one sentence.
4. Verify every command, path and flag you write by running or opening it.
   Never document an option you have not confirmed exists.
5. If you changed a vendor adapter, run `./scripts/sync-agent-instructions`
   and commit the regenerated shims. Never hand-edit a generated file.
6. Keep the canonical instruction rule: policy lives in `AGENTS.md`; shims and
   skills point at it.
7. Check cross-references still resolve, including relative links.
8. Run `./scripts/check` — it validates the agent configuration and shim drift.

## Outputs

- The updated documents, in the same change as the behaviour
- Regenerated vendor shims when an adapter changed
- A one-line summary per document changed, for the handoff

## Permission boundaries

- Do not hand-edit generated files (`CLAUDE.md`, `GEMINI.md`,
  `.github/copilot-instructions.md`, `.cursor/rules/agents.mdc`).
- Do not move policy out of `AGENTS.md` into a vendor shim.
- Do not change `docs/architecture.md` or an ADR outside an agent-system issue
  unless the approved plan named that change.
- Do not mark an ADR `accepted`; only a human does that.

## Escalation

- The documentation and the code disagree and you cannot tell which is right.
- The change implies an architecture decision that was never recorded.
- Correcting the documentation would reveal that the shipped behaviour is
  wrong — that is a defect issue, not a documentation fix.

## Completion criteria

- [ ] Every affected document is updated, or its non-impact is explained
- [ ] Every documented command, path and flag was verified
- [ ] Generated shims are regenerated, not hand-edited
- [ ] Cross-references resolve
- [ ] `./scripts/check` passes
- [ ] The documentation change ships with the behaviour change
