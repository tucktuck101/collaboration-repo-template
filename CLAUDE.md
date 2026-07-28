<!--
  GENERATED FILE — DO NOT EDIT BY HAND.

  Source:      .agents/adapters/claude-code.md
  Shared body: .agents/adapters/_shim-core.md
  Regenerate:  ./scripts/sync-agent-instructions
  Drift check: ./scripts/check-agent-instructions

  Canonical instructions live in AGENTS.md. This shim must never redefine
  project architecture or collaboration policy.
-->

# CLAUDE.md — vendor shim for Claude Code

Read [`AGENTS.md`](AGENTS.md) first. It is the canonical source of repository
instructions: collaboration model, roles, branch rules, permission boundaries,
prohibited actions, definition of done and the required handoff format. This
file adds vendor-specific mechanics only. **It never overrides `AGENTS.md`.**

## How to work here

1. Read `AGENTS.md`.
2. Read the assigned issue, or `work/ISSUE-<n>/task.yml`.
3. Read `docs/prd0.md` and `docs/architecture.md` as far as the task needs.
4. Pick one skill from `.agents/skills/` and read all of its `SKILL.md`.
5. For build or verification work, read the approved `work/ISSUE-<n>/plan.md`.
6. Do that one stage. Write its artefact. Stop and hand back to your human.

`./scripts/context-pack --issue <n> --role <role>` prints the exact file list
for a stage, including what to leave out.

## Choosing a skill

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

If no skill fits, say so and ask the human operator.

## Clean-context boundaries

- One stage per session. Do not plan and build in the same context.
- Verification must start from a fresh context, ideally with a different vendor
  or model than the build, and must not fix the code it reviews.
- Do not carry assumptions between issues. Re-read the artefacts.
- Prefer the narrow file set from `context-pack` over reading the whole tree.

## Standard commands

```bash
./scripts/check                    # the full repository check
./scripts/task-create   --issue 42
./scripts/task-validate --issue 42
./scripts/context-pack  --issue 42 --role planner
./scripts/pr-ready      --issue 42
```

## Hard limits

Humans approve plans, architecture and merges. Do not merge or approve Pull
Requests, do not force-push, do not change repository settings, do not commit
secrets, and never claim a check passed unless you ran it and saw it pass.

## Claude Code specifics

- **Plan mode** is a good fit for the `plan-issue` and `research-decision`
  skills: it keeps the session read-only until you approve. Use normal mode for
  `build-issue`.
- **Subagents** may be used *within* one stage (for example, parallel reading
  during `orient-repository`). They do not replace the human-reviewed handoff
  between stages, and their output is still owned by the stage's artefact.
- **Skills**: this repository stores skills in `.agents/skills/<name>/SKILL.md`
  rather than `.claude/skills/`, so that every vendor reads the same files.
  Load one by reading its `SKILL.md`; do not invent a variant.
- **Permissions**: prefer allowlisting the repository scripts over broad shell
  access. Never enable a mode that bypasses approval for `git push`, `gh pr
  merge` or repository-settings changes.
- **Context**: start a new session per stage rather than compacting across
  stages. If you must compact mid-stage, re-read the plan afterwards.
- **CLAUDE.md is generated.** Do not hand-edit it; edit
  `.agents/adapters/claude-code.md` and run `./scripts/sync-agent-instructions`.
