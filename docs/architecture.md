# Architecture of the template

This describes the architecture of the *collaboration system*, not of any
product built with it. Adopters should keep this file and add their product
architecture alongside it, or replace it and move this content to
`docs/agent-system.md`.

## The one-sentence design

> Humans coordinate the work. GitHub stores shared state. Agents perform
> isolated, replaceable stages through standard contracts.

Everything below follows from that sentence.

## Components

```text
┌──────────────────────────── GitHub (control plane) ────────────────────────┐
│  Issues            Pull Requests         Actions          Branch rules     │
│  what & why        review & merge        enforcement      human approval   │
└──────────┬──────────────────┬───────────────────┬──────────────────────────┘
           │                  │                   │
           ▼                  ▼                   ▼
┌────────────────────────── the repository ──────────────────────────────────┐
│                                                                            │
│  AGENTS.md ──────────── canonical instructions (one source of truth)       │
│      │                                                                     │
│      ├── .agents/adapters/*.md ──► generated shims: CLAUDE.md, GEMINI.md,  │
│      │                             copilot-instructions.md, cursor rules   │
│      ├── .agents/skills/ ───────── judgement: how to perform a stage       │
│      ├── .agents/roles/ ────────── permissions per role                    │
│      ├── .agents/policies/ ─────── approvals, branching, context, limits   │
│      ├── .agents/contracts/ ────── JSON Schema for artefact metadata       │
│      └── .agents/templates/ ────── artefact templates + onboarding.yml     │
│                                                                            │
│  scripts/ ───────────── determinism: one interface for humans, agents, CI  │
│  work/ISSUE-<n>/ ────── the handoff protocol, as reviewable files          │
│  docs/ ──────────────── vision, PRD, this file, glossary, ADRs             │
└────────────────────────────────────────────────────────────────────────────┘
           ▲                                            ▲
           │ read / write one stage at a time           │
┌──────────┴───────────┐                     ┌──────────┴───────────┐
│  agent in worktree A │                     │  agent in worktree B │
│  issue/42 (build)    │                     │  issue/42 (verify)   │
│  vendor: any         │                     │  vendor: preferably  │
│                      │                     │  a different one     │
└──────────────────────┘                     └──────────────────────┘
```

## GitHub as control plane

Shared state lives where both humans and tooling can already see it:

| State | Where it lives | Why there |
| --- | --- | --- |
| What to build, and why | Issue (+ `task.yml` mirror) | Discussion, labels, history, links |
| Readiness, stage | Issue labels (`status:*`) | Visible on a board, filterable |
| The change under review | Pull Request | Diff, review, required checks |
| Approval | Pull Request review, ADR status, plan frontmatter | Attributable to a person |
| Enforcement | Actions and branch rules | Runs whether or not anyone remembers |

There is no separate database, service or dashboard to keep alive. If GitHub
is up, the process works; if it is down, the artefacts are still in the repo.

## Repository artefacts as the handoff protocol

A stage never talks to the next stage. It writes a file:

```text
task.yml ──► plan.md ──► [human approval] ──► build-handoff.md ──►
              [human review] ──► verification.md ──► [human merge] ──► retrospective.md
```

Each artefact is Markdown with YAML frontmatter: prose for humans, metadata for
scripts. `.agents/contracts/*.schema.json` validates the metadata —
identifiers, commit SHAs, enumerations, counts — and deliberately does not try
to validate the narrative.

Every artefact records the commit it was written against. That is what turns
"the verifier says it's fine" into a checkable claim:
`./scripts/check-verification-freshness` compares the verified commit with the
branch head and fails when they differ.

## Canonical instructions plus vendor shims

Every vendor wants its own instruction file. Duplicating policy across five
files guarantees they diverge, and a divergent shim is worse than no shim
because an agent will follow it.

So: `AGENTS.md` holds all policy. `.agents/adapters/<vendor>.md` holds only
vendor mechanics. `./scripts/sync-agent-instructions` composes
`_shim-core.md` + the vendor block into the generated file;
`./scripts/check-agent-instructions` regenerates in memory and fails on any
difference. Drift becomes a CI failure rather than a slow rot.

## Skills versus scripts versus Actions

The most important separation in the template:

| | Skill | Script | Action |
| --- | --- | --- | --- |
| Contains | Judgement | Determinism | Enforcement |
| Read or run by | An agent, into its context | Humans, agents, CI | GitHub, on events |
| Cost | Context tokens | Milliseconds | CI minutes |
| Can be wrong | Yes — it is guidance | Only if buggy | Only if misconfigured |
| Rule of thumb | "How should I think about this?" | "What is the answer?" | "Did they do it?" |

Consequences:

- A step with one correct answer never lives in a skill. It becomes a script.
- A workflow never re-implements logic; it calls the script. That way the CI
  result is reproducible locally with the same command.
- A skill may *reference* a script, but must not restate what it does.

## Human approval boundaries

Five gates, defined in `.agents/policies/approvals.yml`:

1. **issue-ready** — before planning
2. **plan-approved** — before building
3. **architecture-accepted** — before implementing a cross-cutting decision
4. **verification-passed** — before merging
5. **merge** — performed by a human, never automated

Gates are enforced in three layers, deliberately overlapping: the instructions
(an agent that follows them stops), the scripts (`task-validate` refuses an
unapproved plan at build stage; `check-verification-freshness` refuses a stale
review), and GitHub branch rules (which are the only layer a misbehaving agent
cannot talk its way past — see `docs/github-setup.md`).

## Local vendor bindings

Which tool performs which stage is a personal choice, so it lives in a
git-ignored `.agents/local-bindings.yml` described by capability profile, not
by model name. Two collaborators can use entirely different tools on the same
issue; the artefacts are identical either way. This is what "replaceable
stages" means in practice — and it is why no workflow, label or script may
mention a vendor.

## Worktree isolation

```text
repo/                        main checkout — humans, review, integration
repo/.worktrees/
  issue-42-build/            branch issue/42-…    one write agent
  issue-42-verify/           DETACHED at <sha>    read-only by construction
  issue-57-build/            branch issue/57-…    a second collaborator
```

Git refuses to check out one branch in two worktrees, which enforces "one
writer per branch" without any code of ours. A verifier worktree is detached
on purpose: it cannot advance a branch even if the agent tries. Worktrees are
git-ignored and disposable; the artefacts, not the directory, are the record.

## Extension points

| You want to… | Do this |
| --- | --- |
| Support another vendor | Add `.agents/adapters/<vendor>.md`, list it in `manifest.yml`, regenerate |
| Add a stage | Add a skill, a template and (if it produces metadata) a contract; wire it into a role |
| Enforce a new policy | Add a script, then call it from `scripts/check` and a workflow |
| Use real project commands | Fill in `project.env` (or add `format`/`lint`/`test`/`build` package scripts or Makefile targets) |
| Change an artefact's shape | Edit the template and its schema together; bump `schema_version` |
| Add a repository-wide rule | Edit `AGENTS.md`; never a vendor shim |
| Store extra metadata about a run | Extend `run.schema.json` — but see the non-goals first |

## Deliberate omissions

No agent runtime or daemon; no model gateway or router; no agent-to-agent
messaging; no run database; no transcript storage; no automatic merging; no
dashboard. Each of these would add a component to operate, a new failure mode,
and — most importantly — a way for work to happen that no human reviewed.
The reasoning is recorded in
`docs/decisions/ADR-0001-agent-collaboration-model.md`.

## Known limitations

- Instructions are contracts, not sandboxes. A misconfigured agent can exceed
  them; pair this template with the vendor's own permission settings and with
  branch protection.
- Semantic conflict detection is a human-supervised procedure, not automation.
- Sequencing checks rely on Git history; if a plan and a handoff land in one
  commit, the check can only warn.
- The bundled YAML and JSON Schema validators cover the subset this repository
  uses. Install `yq` or a full JSON Schema validator for stricter checking.
