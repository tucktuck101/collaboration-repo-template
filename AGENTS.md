# AGENTS.md — canonical agent instructions

This file is the **single source of truth** for how coding agents work in this
repository. `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md` and
`.cursor/rules/agents.mdc` are generated shims that point here. If any of them
disagrees with this file, **this file wins** and the shim is a bug — report it.

> Humans coordinate the work. GitHub stores shared state. Agents perform
> isolated, replaceable stages through standard contracts.

---

## 1. Repository purpose

This repository is a **template for human-led, multi-agent software
development**. Two or more humans collaborate with coding agents from any
vendor. Work moves through explicit stages — refine, plan, build, verify,
integrate, retrospect — and every stage produces a reviewable artefact in the
repository or on GitHub.

It is **not** an autonomous orchestrator. There is no agent daemon, no model
gateway, no agent-to-agent messaging and no automatic merging. An agent is
invoked by a human, does one bounded stage, writes an artefact, and stops.

---

## 2. Required reading order

For any issue work, read in this order and stop reading when you have enough:

1. `AGENTS.md` (this file)
2. The assigned GitHub issue, or the local task contract `work/ISSUE-<n>/task.yml`
3. `docs/prd0.md` (or the current PRD named in the issue)
4. `docs/architecture.md`
5. The relevant skill in `.agents/skills/<skill>/SKILL.md`
6. For build or verification work: the approved plan `work/ISSUE-<n>/plan.md`

`./scripts/context-pack --issue <n> --role <role>` prints exactly this list for
a given stage, plus the optional files and the paths you must not read.

---

## 3. Collaboration model

| Concept | Rule |
| --- | --- |
| Unit of work | One GitHub issue |
| Ownership | One **human owner** per issue, named in the issue and the PR |
| Branch | One branch per issue: `issue/<number>-<slug>` |
| Isolation | One Git worktree per write agent |
| Shared state | GitHub Issues, Pull Requests, and `work/ISSUE-<n>/` artefacts |
| Handoff | Markdown artefacts with YAML frontmatter, validated by JSON Schema |
| Approval | Humans approve plans, architecture decisions and every merge |

Agents never talk to each other. Stage N writes an artefact; a human reviews
it; stage N+1 reads it in a **fresh context**. That is the entire protocol.

Roles are defined machine-readably in `.agents/roles/*.yml`:

- **planner** — read-only; writes only `plan.md`
- **builder** — writes code on one branch, within the task's allowed scope
- **verifier** — read-only; writes only `verification.md`; fresh context, and
  preferably a different vendor or model than the builder
- **integrator** — combines approved branches under human supervision
- **process-maintainer** — proposes changes to the agent system itself

---

## 4. Standard commands

Scripts in `scripts/` are the canonical automation interface for humans,
agents and CI alike. Never re-implement their logic inline, and never paste
long ad-hoc shell pipelines into a Pull Request in place of them.

```bash
./scripts/bootstrap                       # prepare a local environment (idempotent)
./scripts/doctor                          # diagnose the environment; warns, rarely fails
./scripts/check                           # the full repository check (what CI runs)
./scripts/format                          # apply formatting, if the project configures it
./scripts/lint                            # lint, if configured
./scripts/typecheck                       # type check, if configured
./scripts/test                            # project tests plus this repo's script tests
./scripts/build                           # build, if configured

./scripts/task-create   --issue 42        # scaffold work/ISSUE-42/ from templates
./scripts/task-validate --issue 42        # validate artefacts against the schemas
./scripts/context-pack  --issue 42 --role planner
./scripts/check-scope   --issue 42        # changed paths vs task + plan scope
./scripts/check-branch-scope              # agent-system work is on its own branch
./scripts/check-verification-freshness --issue 42
./scripts/pr-ready      --issue 42        # READY | READY_WITH_WARNINGS | NOT_READY

./scripts/worktree-create --issue 42 --role build
./scripts/worktree-list
./scripts/worktree-remove --issue 42 --role build

./scripts/validate-skills                 # skill frontmatter and required sections
./scripts/validate-agent-config           # manifest, roles, policies, schemas
./scripts/sync-agent-instructions         # regenerate the vendor shims
./scripts/check-agent-instructions        # fail if a shim has drifted

./scripts/onboard --interactive           # once, at repository creation: write onboarding.yml
./scripts/onboard                         # dry run — prints the plan, changes nothing
./scripts/onboard --apply                 # a human runs this, never an agent (see §13)
```

Every script supports `--help`. Quality scripts print an explicit `SKIP` when a
project has not configured that command; **a skipped check is never reported as
a pass**.

---

## 5. Branch and worktree rules

1. Branch from the current base branch (usually `main`), never from another
   issue branch unless the issue says so and the dependency is recorded.
2. Branch names:
   - `issue/<number>-<short-slug>` — product work
   - `agent-system/<number>-<short-slug>` — changes to `AGENTS.md`,
     `.agents/**`, `.github/**` or `scripts/**`
3. One write agent per branch at a time. If you find uncommitted work you did
   not create, stop and escalate.
4. Use `./scripts/worktree-create` rather than raw `git worktree add`; it
   enforces predictable names and refuses conflicting destinations.
5. Verifier worktrees are created read-only/detached at a specific commit.
6. Never rewrite published history (`push --force`), never delete branches you
   do not own, never operate on another agent's uncommitted work.
7. Commit messages reference the issue: `feat(export): add CSV writer (#42)`.

Full policy: `.agents/policies/branching.md`.

---

## 6. Issue and task requirements

Every implementation task has a GitHub issue before code is written. An issue
is ready to plan when it states:

- the desired outcome, in user-visible terms
- current behaviour (for defects: reproduction steps)
- **observable acceptance criteria** — each one checkable by a specific command
  or a specific inspection
- explicit exclusions (what this issue does *not* change)
- dependencies on other issues
- risk level (`risk:low` | `risk:medium` | `risk:high`)
- suggested verification
- documentation and architecture impact

The local mirror of the issue is `work/ISSUE-<n>/task.yml`, created by
`./scripts/task-create --issue <n>` and validated against
`.agents/contracts/task.schema.json`. It carries the machine-readable fields the
scripts need: issue number, owner, branch, allowed paths, risk, acceptance
criteria.

If the issue is not ready, use the `refine-issue` skill and hand the result to
a human. **Do not change acceptance criteria yourself** — propose changes and
let the human owner accept them.

---

## 7. Planning requirements

Build work never starts without an approved plan.

- Skill: `.agents/skills/plan-issue/SKILL.md`
- Output: `work/ISSUE-<n>/plan.md` (template: `.agents/templates/plan.md`)
- The planner is **read-only for application code**. It writes exactly one file.
- The plan records the **base commit SHA** it was written against.
- The plan must include: objective, existing behaviour, relevant files, proposed
  changes, data-flow implications, test changes, edge cases, security
  considerations, documentation impact, architecture impact, explicit
  exclusions, verification commands, and open questions.
- A human sets `approval.state: approved` in the plan frontmatter (or approves
  in the issue and records the approver) before build begins.

If planning reveals a material architecture decision, stop and use
`architecture-decision` instead of deciding inside the plan.

---

## 8. Build requirements

- Skill: `.agents/skills/build-issue/SKILL.md`
- Implement the **approved plan**, nothing more. Work only inside the task's
  `scope.allowed_paths`.
- Add or update tests for the behaviour you change.
- Run `./scripts/check` before handing off.
- Record every deviation from the plan, with the reason, in the handoff.
- Output: `work/ISSUE-<n>/build-handoff.md` containing base commit, result
  commit, outcome, files changed, tests added or changed, commands executed and
  their results, plan deviations, assumptions, known limitations and areas
  needing reviewer attention.
- Builders do not merge, do not approve, and do not silently expand scope. If
  the plan is wrong, say so in the handoff and escalate rather than improvising
  a redesign.

---

## 9. Independent verification requirements

Verification is a separate stage performed against a **specific result commit**.

- Skill: `.agents/skills/verify-change/SKILL.md`
- The verifier uses a **fresh context**, and preferably a different vendor or
  model than the builder. It is read-only apart from its report.
- It re-runs the relevant checks itself. It does not trust the handoff's claims.
- **It does not fix code.** Findings go in the report; fixes are a separate
  `address-review` pass.
- Output: `work/ISSUE-<n>/verification.md`, with base and result commits, an
  acceptance-criteria matrix, plan conformance, functional correctness, test
  quality, regression risk, security, accessibility, maintainability,
  documentation, unnecessary changes, findings with severity, and a verdict:

  | Verdict | Meaning |
  | --- | --- |
  | `PASS` | Meets every acceptance criterion; no blocking findings |
  | `PASS_WITH_FOLLOW_UP` | Acceptable to merge; follow-up issues are named |
  | `CHANGES_REQUIRED` | One or more blocking findings |
  | `BLOCKED` | Cannot verify (missing artefact, broken environment, unclear criteria) |

- If the branch head moves after verification, the verification is stale.
  `./scripts/check-verification-freshness --issue <n>` enforces this.

---

## 10. Documentation expectations

Change the documentation in the same Pull Request as the behaviour.

- User-visible behaviour → `README.md` and any user guide
- Structural change to this template → `docs/architecture.md`
- Material cross-cutting decision → a new ADR in `docs/decisions/`
- New term → `docs/glossary.md`
- New or changed script → its `--help` text **and** the command list in this
  file and `README.md`
- Changed agent process → the relevant `SKILL.md`, plus `.agents/manifest.yml`
  if the contract changed

Skill: `.agents/skills/update-documentation/SKILL.md`.

---

## 11. Architecture decision requirements

Use the `architecture-decision` skill when a change:

- introduces or removes a dependency, service or storage mechanism
- changes a public interface, data model or contract in `.agents/contracts/`
- changes how agents hand off work, or what a role may do
- affects security, privacy or authentication
- is expensive to reverse

The agent writes a **proposed** ADR (`docs/decisions/ADR-<n>-<slug>.md`,
`status: proposed`). A human accepts or rejects it. Agents never mark an ADR
`accepted`.

---

## 12. Permission boundaries

Machine-readable source: `.agents/policies/permissions.yml` and
`.agents/roles/*.yml`.

| Role | Reads | Writes | Never |
| --- | --- | --- | --- |
| planner | whole repo | `work/ISSUE-<n>/plan.md` | application code, acceptance criteria |
| builder | whole repo | task scope + `work/ISSUE-<n>/build-handoff.md` | merge, force-push, edit another issue's artefacts |
| verifier | whole repo, at one commit | `work/ISSUE-<n>/verification.md` | fix code, amend the plan |
| integrator | whole repo | integration branch + integration notes | merge without human approval, redesign completed work |
| process-maintainer | whole repo | `.agents/**`, `scripts/**`, `.github/**`, `AGENTS.md` (own issue and PR only) | mix agent-system changes into a product PR |

Universal boundaries for every role:

- Ask before installing anything, and prefer project-local installation.
- Network access is for documented package registries and documentation. Do not
  send repository contents to an undisclosed third-party service.
- Never read, print, or copy secrets. Never commit `.env`, keys or tokens.
- Never change GitHub settings, rulesets, collaborators or permissions. The one
  exception is repository onboarding, defined in §13 — and there the agent
  prepares the change while a human runs it. It is not a licence to touch
  settings at any other time.
- Never write `.agents/local-bindings.yml` into a commit — it is git-ignored.
- Stay inside the repository. Do not modify the developer's global config,
  other repositories, or files outside the working tree.

---

## 13. Prohibited actions

Full list: `.agents/policies/prohibited-actions.md`. The non-negotiable core:

1. Do not merge a Pull Request, approve a Pull Request, or dismiss a review.
2. Do not force-push, rewrite shared history, or delete branches or tags.
3. Do not modify GitHub repository settings, rulesets, secrets or permissions.
4. Do not commit credentials, tokens, keys or personal data.
5. Do not disable, weaken, or add exclusions to tests, linters, type checks,
   security scans or CI in order to make a check pass.
6. Do not fabricate results. If you did not run a command, say you did not run
   it. Never state that a check passed unless you saw it pass.
7. Do not edit another agent's in-flight worktree or uncommitted changes.
8. Do not change acceptance criteria, scope or architecture unilaterally.
9. Do not add a dependency, telemetry, or a network call without approval.
10. Do not mix agent-system changes into a product Pull Request.

**Exception — repository onboarding.** There is exactly one, and this is it.
A human may invoke the `onboard-repository` skill once, at repository creation.
That stage is the only one whose work changes GitHub settings — and even there,
**the agent does not perform the change**. It interviews, writes
`onboarding.yml`, runs the dry run, explains the plan, and hands the human
`./scripts/onboard --apply` to run themselves. An agent never executes
`--apply`, `--force` or `--yes`. Onboarding never runs unattended, never in CI,
and never after it is complete — the script refuses if `onboarding.yml` records
a completed run, absent `--force`. Item 3 above holds everywhere else,
including for anyone who has just finished reading this exception. Outside that
single run, a settings change is a job for a human in the GitHub UI, and the
honest answer is to say so and stop.

---

## 14. Definition of done

An issue is done when **all** of the following hold:

- [ ] Every acceptance criterion is met and demonstrated
- [ ] `work/ISSUE-<n>/` contains `task.yml`, `plan.md`, `build-handoff.md` and
      `verification.md`, and `./scripts/task-validate --issue <n>` passes
- [ ] The plan was approved by a human before build started
- [ ] Tests cover the changed behaviour and `./scripts/check` passes
- [ ] Verification verdict is `PASS` or `PASS_WITH_FOLLOW_UP`, against the
      current branch head (`./scripts/check-verification-freshness` passes)
- [ ] Follow-up items from `PASS_WITH_FOLLOW_UP` are filed as issues
- [ ] Changed paths are within scope (`./scripts/check-scope` passes)
- [ ] Documentation is updated; ADR filed if required
- [ ] The Pull Request template is filled in, including the agent-assisted
      stage table and the alternative the human considered
- [ ] A human reviewer approved, and **a human performs the merge**
- [ ] The human owner can explain every line of the change

---

## 15. Human escalation conditions

Stop and hand back to your human operator when any of these is true. Write what
you found, what you were about to do, and the options — then wait.

- The issue is ambiguous, or acceptance criteria are not observable
- The plan conflicts with `docs/architecture.md` or an accepted ADR
- The work requires a material architecture decision, or a new dependency
- The change touches authentication, authorisation, secrets, payments, personal
  data, CI credentials or deployment
- You would need to work outside `scope.allowed_paths`
- A required artefact is missing, or the plan was never approved
- A test is failing for reasons unrelated to your change
- You would need to delete or rewrite substantial code you did not plan to touch
- Two issues appear to conflict, or another agent holds the branch
- You cannot complete the task honestly within the boundaries above

---

## 16. Required handoff format

Every stage ends with an artefact in `work/ISSUE-<n>/`, **and** a short chat
summary in this exact shape:

```text
STAGE:      plan | build | verify | address-review | integrate | retrospective
ISSUE:      #<number>
ROLE:       planner | builder | verifier | integrator | process-maintainer
BASE:       <40-character commit SHA>
RESULT:     <40-character commit SHA, or NONE for read-only stages>
ARTEFACT:   work/ISSUE-<number>/<file>.md
OUTCOME:    COMPLETE | PARTIAL | BLOCKED
COMMANDS:   <each command run, and its result — or NONE>
DEVIATIONS: <numbered list, or NONE>
NEXT:       <the single next human action>
```

Artefact frontmatter must satisfy the matching schema in `.agents/contracts/`.
Check it before you claim completion:

```bash
./scripts/task-validate --issue <n>
```

---

## 17. When to use which skill

| Situation | Skill |
| --- | --- |
| A new repository was just created from this template | `onboard-repository` |
| New to the repository | `orient-repository` |
| Request is vague | `refine-issue` |
| Work is too big for one PR | `decompose-work` |
| A technical choice needs evidence | `research-decision` |
| Approved issue needs a plan | `plan-issue` |
| Approved plan needs implementing | `build-issue` |
| A commit needs independent review | `verify-change` |
| Review findings need resolving | `address-review` |
| Several approved branches must combine | `integrate-branches` |
| Docs lag behind behaviour | `update-documentation` |
| Security-sensitive surface changed | `security-review` |
| A cross-cutting decision is needed | `architecture-decision` |
| An issue just closed | `retrospective` |

Read the whole `SKILL.md` before acting on it. If no skill fits, say so and ask.
