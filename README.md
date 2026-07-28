# Human-led multi-agent collaboration template

> ## 🧭 This is the template master
>
> **You are looking at the canonical source of the template, not a project
> built with it.** Work in this repository *develops the template itself* —
> `AGENTS.md`, `.agents/**`, `scripts/**`, `.github/**` — and follows the
> `agent-system/<n>-<slug>` branch rules in [`AGENTS.md`](AGENTS.md) §5.
>
> **To use the template, do not commit here.** Click *Use this template* on
> GitHub (or `gh repo create <name> --template <owner>/collaboration-repo-template`)
> to generate your own repository, then run `./scripts/onboard --interactive`
> in *that* repository. Generated repositories show a *generated from* link
> back here.
>
> Delete this banner in a generated repository — if you can still see it in a
> project repo, it was copied rather than generated.

A GitHub repository template for two or more people who each use coding agents
— Claude Code, Codex, Gemini CLI, GitHub Copilot, Cursor, or whatever comes
next — and who still want changes that a human planned, reviewed, approved and
can explain.

> **Humans coordinate the work. GitHub stores shared state. Agents perform
> isolated, replaceable stages through standard contracts.**

Nothing here is a service. It is instructions, roles, skills, contracts,
scripts and workflows — plain text, no runtime, no vendor lock-in.

---

## What problems it solves

| Problem | How the template answers it |
| --- | --- |
| Two agents editing the same branch | One issue → one branch → one worktree → one writer, enforced by Git |
| Every vendor wants its own instruction file, and they drift | `AGENTS.md` is canonical; vendor files are generated and drift-checked in CI |
| "The AI reviewed it" — in the same context that wrote it | Verification is a separate stage, fresh context, preferably a different vendor, against a named commit |
| Nobody remembers what was agreed | Plans, handoffs and verifications are files in the Pull Request |
| A review that is stale by the time it merges | `check-verification-freshness` fails when the head moves past the verified commit |
| Scope creep inside a "small" change | `task.yml` declares allowed paths; `check-scope` compares them with the real diff |
| A green tick that means nothing | Unconfigured checks print `SKIP`, never a pass |
| Process improvements that never happen | Retrospectives must name one specific file to change |
| "Which model did this?" at assessment time | Every stage records the human operator and the tool in the Pull Request |

## What it deliberately does not do

No agent daemon or runtime. No model gateway or automatic model selection. No
agent-to-agent messaging. No run database or transcript storage. No automatic
issue assignment, no automatic invocation of paid agents, no automatic merging.
No deployment, no dashboard, no orchestration framework.

Those are not missing features; they are the decision. See
[`docs/decisions/ADR-0001-agent-collaboration-model.md`](docs/decisions/ADR-0001-agent-collaboration-model.md).

## Collaboration model

```text
                    Issue
                      ↓
                    Refine          refine-issue        (agent proposes, human accepts)
                      ↓
                    Plan            plan-issue          (read-only agent → plan.md)
                      ↓
              Human approval        ← gate: no build without an approved plan
                      ↓
                    Build           build-issue         (one branch, one worktree)
                      ↓
                Pull Request
                      ↓
             Independent verify     verify-change       (fresh context, other vendor)
                      ↓
                Human review        ← gate: a person reads the diff
                      ↓
                    Merge           ← performed by a human, never an agent
                      ↓
                 Retrospective      retrospective       (one improvement, named file)
```

Five roles, each with machine-readable permissions in `.agents/roles/`:

| Role | Access | Writes | Never |
| --- | --- | --- | --- |
| planner | read-only | `plan.md` | code, acceptance criteria |
| builder | write, scoped | code, tests, `build-handoff.md` | merge, expand scope |
| verifier | read-only | `verification.md` | fix the code it reviews |
| integrator | integration branch | conflict resolutions, notes | redesign finished work |
| process-maintainer | agent system | `.agents/**`, `scripts/**`, `.github/**` | mix with product changes |

## Quick start

### Onboarding a new repository

Adopting the template is one job with two front doors. Both produce the same
answers file, and the same script then does the work.

```text
  point a model at                            ─┐
  .agents/skills/onboard-repository/SKILL.md   │
                                               ├──►  onboarding.yml  ──►  ./scripts/onboard --apply
  or interview yourself with                   │        (committed)         local → repo → people
  ./scripts/onboard --interactive             ─┘                                  → ruleset
```

```bash
git clone <your-repo> && cd <your-repo>
./scripts/bootstrap                  # idempotent; never overwrites your config

./scripts/onboard --interactive      # asks the questions, writes onboarding.yml
$EDITOR onboarding.yml               # or fill it in by hand; it is plain YAML

./scripts/onboard                    # dry run — the default. Prints the plan:
                                     #   WOULD invite @handle as push
                                     #   WOULD create ruleset protect-main
./scripts/onboard --apply            # do it
```

The dry run is the default and `--apply` is explicit, because three of the four
phases are outward-facing. Invitations ask for their own confirmation even under
`--apply`. Every step reads the current state first and prints `ALREADY`,
`CHANGED`, `SKIP` or `WOULD`, so re-running is safe. Once onboarding records
`completed: true`, a full `--apply` is refused to stop an accidental redo — but
the dry run always works, and stays useful as a drift check against the answers
file. A single phase can still be re-applied deliberately with `--phase`.

Two things it deliberately does not pretend to finish:

- **Required status checks** need a second run. A check name does not exist
  until a workflow has reported it, so after your first Pull Request run
  `./scripts/onboard --apply --phase checks` to read the real names and add
  them to the ruleset.
- **Anything the API cannot reach** — accepting an invitation, CodeQL default
  setup, organisation policy and SSO, features gated behind a paid plan. The
  script attempts what it can and records what it could not do, with the reason
  and a deep link, in `ONBOARDING-REMAINING.md` at the repository root. That
  file is the honest output; work through it by hand.

`onboarding.yml` is committed on purpose: it is the reviewable record of what
was configured, it holds settings and never credentials, and it is re-runnable
input rather than a one-shot. [`docs/github-setup.md`](docs/github-setup.md) is
both the reference for what each phase does and the manual click-path for
anything that was skipped.

### Your first issue, end to end

```bash
# 1. Onboarding done, environment ready:
./scripts/doctor             # what is installed, what is missing, what to do

# 2. Replace the product documents
#    onboarding stubs docs/vision.md and docs/prd0.md with your project's
#    name and purpose; the content is yours to write

# 3. Open the issue
gh issue create --title "feat: ..." --label type:feature   # or use the web forms
./scripts/task-create --issue 1
$EDITOR work/ISSUE-1/task.yml                              # fill every <FILL_...>
./scripts/task-validate --issue 1

# 4. Plan (read-only agent), then have a human approve plan.md
./scripts/context-pack --issue 1 --role planner

# 5. Build in an isolated worktree
./scripts/worktree-create --issue 1 --role build
cd .worktrees/issue-1-build
../../scripts/context-pack --issue 1 --role builder

# 6. Verify independently, at the exact result commit
./scripts/worktree-create --issue 1 --role verify --commit <result-sha>

# 7. Before opening the Pull Request
./scripts/pr-ready --issue 1        # READY | READY_WITH_WARNINGS | NOT_READY
```

### How a two-person team uses this

Alice and Bob share one repository and use different tools.

1. **Both** read `AGENTS.md` once. It is the only process document they must
   know by heart.
2. Alice owns issue #42, Bob owns #57. Each is the named human owner in the
   issue and the Pull Request. Ownership is not shared — one throat to clear.
3. Each runs their own worktree: `.worktrees/issue-42-build` and
   `.worktrees/issue-57-build`. Git refuses to check the same branch out twice,
   so they cannot collide.
4. **They verify each other's work.** Alice's build is verified by Bob, in a
   fresh session, with his tool — that is the mechanism that makes the review
   independent rather than a second opinion from the same context. Neither
   verifies their own build.
5. Plans need approval from the *other* person. It takes two minutes and it is
   where wrong approaches die cheaply.
6. Merges are performed by the reviewer, never by the author's agent.
7. Every couple of weeks they run `retrospective` on one messy issue and open a
   single `type:agent-system` issue from it. The template gets better from
   evidence, not from opinion.

If they disagree about design, that is an ADR, not a Slack argument.

## Repository structure

```text
AGENTS.md              canonical agent instructions — the one source of truth
CLAUDE.md              generated shim  ─┐
GEMINI.md              generated shim   ├─ from .agents/adapters/, drift-checked
.github/copilot-instructions.md         │
.cursor/rules/agents.mdc                ┘
CONTRIBUTING.md        the human workflow, issue to merge
AI_USAGE.md            acceptable agent use, disclosure, accountability
SECURITY.md            reporting, secrets, agent permissions, CI safety
project.env.example    where a real project declares its real commands
onboarding.yml         the answers ./scripts/onboard applies — committed, no
                       tokens; ONBOARDING-REMAINING.md, written beside it,
                       lists what only a human can finish

docs/
  vision.md            why this exists
  prd0.md              what version 0.1 must do  (replace when you adopt)
  architecture.md      how the template itself is built
  glossary.md          terms used consistently everywhere
  github-setup.md      the settings you must click, not commit
  decisions/           ADRs, starting with the collaboration model

.agents/
  manifest.yml         the whole system in one readable file
  roles/               planner, builder, verifier, integrator, process-maintainer
  skills/              14 stage procedures, each a SKILL.md
  policies/            permissions, approvals, branching, context, prohibitions
  contracts/           JSON Schema for artefact metadata
  templates/           the five per-issue artefact templates, plus onboarding.yml
  adapters/            per-vendor notes and shim sources
  local-bindings.example.yml   your private stage→tool mapping

work/
  ISSUE-<n>/           task.yml, plan.md, build-handoff.md, verification.md,
                       retrospective.md — the handoff protocol

scripts/               the automation interface for humans, agents and CI
tests/                 plain-Bash tests for the scripts
.github/workflows/     ci, agent-system, task-policy, workflow-security,
                       security, labeler
Taskfile.yml           optional convenience wrappers
```

## Standard issue lifecycle

| Stage | Skill | Artefact | Gate after it |
| --- | --- | --- | --- |
| Refine | `refine-issue` | issue body | human accepts, label `status:ready` |
| Decompose (if large) | `decompose-work` | issue set | human accepts the split |
| Research (if unclear) | `research-decision` | recommendation | human decides |
| Plan | `plan-issue` | `plan.md` | **human approves the plan** |
| Build | `build-issue` | `build-handoff.md` | Pull Request opened |
| Verify | `verify-change` | `verification.md` | verdict `PASS` / `PASS_WITH_FOLLOW_UP` |
| Address review | `address-review` | findings table | reverification |
| Integrate (if needed) | `integrate-branches` | integration notes | human review |
| Merge | — | — | **human merges** |
| Retrospect | `retrospective` | `retrospective.md` | agent-system issue, if any |

## Standard commands

```bash
./scripts/onboard [--interactive]       # configure a new repository from onboarding.yml
                  [--apply]             #   dry run by default; --apply is explicit
                  [--phase local|repo|people|ruleset|checks|all]
./scripts/bootstrap                     # prepare a local environment
./scripts/doctor                        # diagnose tools, config and drift
./scripts/check                         # everything CI runs

./scripts/format  [--check]             # project commands; SKIP if unconfigured
./scripts/lint                          # + ShellCheck over scripts/
./scripts/typecheck
./scripts/test    [--only-scripts]      # project tests + this repo's script tests
./scripts/build

./scripts/task-create   --issue 42
./scripts/task-validate --issue 42 [--stage plan|build|verify]
./scripts/context-pack  --issue 42 --role planner
./scripts/check-scope   --issue 42
./scripts/check-branch-scope
./scripts/check-verification-freshness --issue 42
./scripts/pr-ready      --issue 42 [--merge]

./scripts/worktree-create --issue 42 --role build|verify|integrate
./scripts/worktree-list
./scripts/worktree-remove --issue 42 --role build

./scripts/validate-skills
./scripts/validate-agent-config
./scripts/sync-agent-instructions
./scripts/check-agent-instructions
```

Every script has `--help`. The scripts are canonical; `Taskfile.yml` is only a
convenience layer (`task check`, `task task:create -- 42`).

## How to add a vendor adapter

1. Write `.agents/adapters/<vendor>.md` with frontmatter (`vendor`, `title`,
   `generates`, optional `preamble`) and one `<!-- shim:begin -->` …
   `<!-- shim:end -->` block of genuinely vendor-specific guidance.
2. Add the generated path to `instructions.generated` in `.agents/manifest.yml`.
3. `./scripts/sync-agent-instructions && ./scripts/check-agent-instructions`
4. Ship it as a `type:agent-system` issue and Pull Request.

Policy never goes in a shim. If you are tempted, it belongs in `AGENTS.md`.

## How to add a skill

1. Create `.agents/skills/<name>/SKILL.md` with `name` and `description`
   frontmatter — the description must say *when* to use it — and the ten
   required sections (copy any existing skill).
2. List it in the owning role's `skills:` and in the routing tables in
   `AGENTS.md` §17 and `.agents/adapters/_shim-core.md`.
3. `./scripts/validate-skills && ./scripts/sync-agent-instructions`

## Adopting the template for a real project

Start with onboarding. It does most of this list for you, from one committed
answers file:

```bash
./scripts/onboard --interactive   # or point a model at the onboard-repository skill
./scripts/onboard                 # read the plan
./scripts/onboard --apply
```

**What onboarding does**, in four phases, in this order:

1. **`local`** — rewrites `.github/CODEOWNERS`, `SECURITY.md`, `LICENSE` and
   the placeholder links in `.github/ISSUE_TEMPLATE/config.yml`; stubs
   `docs/vision.md` and `docs/prd0.md` with your project's name and purpose;
   writes `project.env` with your real `FORMAT_CMD`, `FORMAT_CHECK_CMD`,
   `LINT_CMD`, `TYPECHECK_CMD`, `TEST_CMD`, `BUILD_CMD` and `SECURITY_CMD`. Commands you
   leave blank keep printing `SKIP` — honest, but not much use. No network,
   fully reversible.
2. **`repo`** — Issues on, one merge strategy, delete branch on merge,
   auto-merge off, Actions' default token read-only, and the security features
   your account and plan actually allow.
3. **`people`** — every label listed in
   [`docs/github-setup.md`](docs/github-setup.md) §4, then collaborator
   invitations and team permissions.
4. **`ruleset`** — the `protect-main` branch ruleset, last, so a mistake cannot
   lock you out mid-run. The repository files alone cannot enforce "a human
   merges"; this can.

**What is still yours to do:**

5. **Write the product documents.** Onboarding gives `docs/vision.md` and
   `docs/prd0.md` a heading and your one-line purpose. The rest is thinking,
   and no script does that.
6. **Add the required status checks** once your first workflow has reported:
   `./scripts/onboard --apply --phase checks`.
7. **Pin the actions.** Replace `@v4`-style refs with full commit SHAs before
   you rely on the workflows.
8. **Clear `ONBOARDING-REMAINING.md`** — accepting invitations, CodeQL default
   setup, organisation policy and SSO, anything your plan gated, plus whatever
   this particular run skipped and why. The script writes the checklist; only a
   person can tick it off.
9. **Decide your gates.** Two-person hobby project? Keep them. Solo weekend
   project? Loosen them deliberately in an ADR rather than skipping them
   quietly.
10. **Run one issue end to end** before you trust it with real work.

Prefer to click through it yourself, or need to redo one setting by hand?
[`docs/github-setup.md`](docs/github-setup.md) documents every section as a
manual procedure and marks which ones onboarding automates.

## Limitations and future extension points

- **Instructions are contracts, not sandboxes.** A misconfigured agent can
  exceed them. Pair this with the vendor's own permission settings and with
  branch protection, which is the only layer an agent cannot argue with.
- **The bundled validators cover a YAML and JSON Schema subset** — enough for
  the files here. Install `yq` or a full JSON Schema validator for stricter
  checking; the scripts prefer real tools when present.
- **Sequencing checks depend on Git history.** A plan and a handoff committed
  together can only produce a warning.
- **Semantic conflict detection is a procedure, not automation.**
- **`task-policy.yml` warns where it cannot be certain.** Some policy is
  documented as a manual requirement on purpose; brittle checks get ignored.
- **Python 3 is required** for artefact and schema validation. Everything else
  works without it.
- **Natural extension points**, in rough order of value: a `codeql.yml` once
  you have a language; project-specific skills; a metrics script over
  `work/**` for cycle time and rework; per-directory scope defaults; a
  richer `run.schema.json` if you ever do want structured run records.

## Licence

MIT — see [`LICENSE`](LICENSE). Replace `<YEAR>` and `<COPYRIGHT_HOLDER>`.
