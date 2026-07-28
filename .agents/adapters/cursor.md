---
vendor: cursor
title: Cursor rules — vendor shim
generates: .cursor/rules/agents.mdc
preamble: |
  ---
  description: Canonical agent instructions for this repository. Always apply.
  alwaysApply: true
  ---
---

# Adapter: Cursor

Cursor reads project rules from `.cursor/rules/*.mdc`. This template generates
one always-applied rule, `.cursor/rules/agents.mdc`, which points at
`AGENTS.md`. The `.mdc` frontmatter is emitted from the `preamble` field above,
before the generated-file banner, because Cursor requires frontmatter at the
top of the file.

## Where Cursor fits

Cursor is convenient for `build-issue` and `address-review` because the human
stays in the editor loop. Keep one Cursor window per worktree so two agents
never share a branch.

<!-- shim:begin -->
## Cursor specifics

- Open the **worktree** for the stage as the project root
  (`.worktrees/issue-<n>-<role>`), not the main checkout. One window per branch.
- Agent mode may edit files; keep it inside the issue's allowed paths and run
  `./scripts/check-scope --issue <n>` before opening a Pull Request.
- Disable auto-run for commands that push, merge, or change repository
  settings. The repository scripts are the only commands a stage needs.
- Cursor's own review/"bugbot" output is an assist, not the independent
  `verify-change` stage.
- Add further rules as separate `.mdc` files only through an agent-system
  issue, and never restate architecture or collaboration policy in them.
- **This file is generated.** Edit `.agents/adapters/cursor.md` and run
  `./scripts/sync-agent-instructions`.
<!-- shim:end -->
