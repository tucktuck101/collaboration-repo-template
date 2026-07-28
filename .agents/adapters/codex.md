---
vendor: codex
title: Codex — vendor notes
generates: .agents/adapters/generated/codex-shim.md
---

# Adapter: Codex

Codex reads `AGENTS.md` natively, so **no separate shim file is required** at
the repository root. The generated file below exists only so that the Codex
guidance is versioned and drift-checked in the same way as the other vendors;
point Codex at `AGENTS.md`.

## Invoking a stage

```bash
./scripts/worktree-create --issue 42 --role build
cd .worktrees/issue-42-build
./scripts/context-pack --issue 42 --role builder
codex            # then give it the stage prompt
```

Stage prompt shape:

```text
Use the build-issue skill in .agents/skills/build-issue/SKILL.md.
Issue: #42. Plan: work/ISSUE-42/plan.md (approved).
Follow AGENTS.md. Stay inside the task's allowed paths.
End with the handoff block from AGENTS.md section 16.
```

<!-- shim:begin -->
## Codex specifics

- Codex discovers `AGENTS.md` automatically, including nested ones. This
  repository intentionally keeps a **single** root `AGENTS.md`; do not add
  per-directory `AGENTS.md` files without an agent-system issue.
- **Sandbox and approvals**: run read-only stages (`plan-issue`,
  `verify-change`, `research-decision`) in a read-only sandbox. Run
  `build-issue` in a workspace-write sandbox scoped to the worktree. Never
  grant network write access or auto-approval for `git push`.
- Codex may run commands without asking in some configurations. Restrict it to
  the repository scripts; those are the only commands a stage needs.
- Verification runs should use a different vendor or model from the build where
  the team has one available — Codex verifying a Claude Code build, or the
  reverse, is the intended pattern.
<!-- shim:end -->
