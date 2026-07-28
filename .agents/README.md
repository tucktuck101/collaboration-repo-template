# `.agents/` — the agent system

Everything an agent needs to participate in this repository, in one place, in
plain text, vendor-neutral.

`AGENTS.md` at the repository root is the canonical instruction file. This
directory holds the machine-readable and reusable parts it refers to.

## Layout

| Path | What it is | Read by |
| --- | --- | --- |
| `manifest.yml` | The whole system in one file: paths, roles, artefacts, approval gates, rules | scripts, humans |
| `roles/*.yml` | What each role may read, write and never do | agents, scripts |
| `skills/<name>/SKILL.md` | One procedure per stage, with inputs, boundaries and completion criteria | agents |
| `policies/` | Permissions, approvals, branching, context management, prohibitions | agents, humans |
| `contracts/*.schema.json` | JSON Schema for the artefacts' machine-readable metadata | `scripts/task-validate` |
| `templates/` | The five per-issue artefact templates, plus `onboarding.yml` | `scripts/task-create`, `scripts/onboard` |
| `adapters/` | Thin vendor notes, and the source for the generated vendor shims | `scripts/sync-agent-instructions` |
| `local-bindings.example.yml` | How a developer maps stages to their own tools | humans |

## The three layers, and how to choose between them

This distinction matters more than any other in the template:

| Layer | Use it for | Property |
| --- | --- | --- |
| **Skill** (`.agents/skills/`) | Judgement — what to consider, what to reject, when to stop | Read by an agent; costs context; can be wrong |
| **Script** (`scripts/`) | Determinism — anything with one correct answer | Same result for a human, an agent and CI |
| **Action** (`.github/workflows/`) | Enforcement — running scripts on every change | Runs without a human present |

If a step has one correct answer, it belongs in a script, not in a skill.
If a script should run on every Pull Request, a workflow calls it — the
workflow never reimplements it.

## Adding a skill

1. Create `.agents/skills/<name>/SKILL.md` with frontmatter (`name`,
   `description`) and the required sections — copy an existing skill's shape:
   Purpose, When to use, When not to use, Inputs, Required reading order,
   Procedure, Outputs, Permission boundaries, Escalation, Completion criteria.
2. `description` should say *when* to use the skill, not just what it is; that
   is what an agent matches against.
3. Add it to the routing tables in `AGENTS.md` §17 and
   `.agents/adapters/_shim-core.md`, and to the owning role's `skills:` list.
4. Run `./scripts/validate-skills` and `./scripts/sync-agent-instructions`.
5. Ship it in an agent-system issue and Pull Request.

## Adding a vendor adapter

1. Create `.agents/adapters/<vendor>.md` with frontmatter (`vendor`, `title`,
   `generates`, optional `preamble`) and a `<!-- shim:begin -->` …
   `<!-- shim:end -->` block containing **only** genuinely vendor-specific
   guidance.
2. Add the generated path to `instructions.generated` in `manifest.yml`.
3. Run `./scripts/sync-agent-instructions`, then
   `./scripts/check-agent-instructions`.
4. Never put policy in a shim. Policy goes in `AGENTS.md`.

## Changing a contract

Contracts are consumed by `scripts/task-validate` and by every in-flight issue.
Changing one is an agent-system change with an ADR if it breaks existing
artefacts. Bump `schema_version` in the templates when you do.

## What this directory deliberately is not

No agent runtime, no model gateway, no message bus, no run database, no
transcript store. Stages communicate by writing files that humans read.
