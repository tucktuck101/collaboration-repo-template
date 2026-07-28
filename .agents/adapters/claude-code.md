---
vendor: claude-code
title: CLAUDE.md — vendor shim for Claude Code
generates: CLAUDE.md
---

# Adapter: Claude Code

How this repository is driven with Claude Code, and what the generated
`CLAUDE.md` shim contains.

## Invoking a stage

Run the agent from inside the worktree for the stage:

```bash
./scripts/worktree-create --issue 42 --role build
cd .worktrees/issue-42-build
./scripts/context-pack --issue 42 --role builder
claude          # then paste the stage prompt below
```

Stage prompt shape (the same shape works for every vendor):

```text
Use the build-issue skill in .agents/skills/build-issue/SKILL.md.
Issue: #42. Plan: work/ISSUE-42/plan.md (approved).
Follow AGENTS.md. Stay inside the task's allowed paths.
End with the handoff block from AGENTS.md section 16.
```

## Notes for maintainers

- Keep the shim thin. Anything true for every vendor belongs in `AGENTS.md`;
  anything true for every shim belongs in `.agents/adapters/_shim-core.md`.
- The shim block below is copied verbatim into `CLAUDE.md` by
  `./scripts/sync-agent-instructions`.

<!-- shim:begin -->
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
<!-- shim:end -->
