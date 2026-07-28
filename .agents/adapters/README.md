# Vendor adapters

One file per coding-agent vendor. Each adapter holds two things:

1. **Notes for humans** — how to drive a stage with that tool in this
   repository (worktree, context pack, prompt shape, sandbox settings).
2. **The shim block** — the small, genuinely vendor-specific section that is
   copied verbatim into that vendor's generated instruction file.

## How generation works

```text
AGENTS.md                      canonical policy — never duplicated
        │
        ├── _shim-core.md      the shared shim body (same for every vendor)
        │
        └── <vendor>.md        frontmatter + <!-- shim:begin --> block
                    │
                    ▼
         ./scripts/sync-agent-instructions
                    │
                    ▼
   CLAUDE.md · GEMINI.md · .github/copilot-instructions.md
   .cursor/rules/agents.mdc · .agents/adapters/generated/codex-shim.md
```

Generated files carry a "GENERATED FILE — DO NOT EDIT BY HAND" banner.
`./scripts/check-agent-instructions` regenerates them in memory and fails if
what is committed differs, so a hand-edit cannot survive CI.

## Adapter frontmatter

```yaml
---
vendor: claude-code            # identifier, matches the file name
title: CLAUDE.md — vendor shim for Claude Code
generates: CLAUDE.md           # path relative to the repository root
preamble: |                    # optional: emitted verbatim before the banner
  ---
  alwaysApply: true
  ---
---
```

## Rules for shim content

- Genuinely vendor-specific only: sandbox modes, file locations, session
  mechanics, review-tool behaviour.
- Never restate architecture, collaboration policy, permissions or the
  definition of done. Those live in `AGENTS.md`.
- Never name a model. The workflow must not depend on one.
- Keep it short. A shim that grows past a screen is usually policy in disguise.

## Current adapters

| Vendor | Generates | Notes |
| --- | --- | --- |
| `claude-code` | `CLAUDE.md` | Plan mode for read-only stages |
| `codex` | `.agents/adapters/generated/codex-shim.md` | Reads `AGENTS.md` natively; no root shim needed |
| `gemini-cli` | `GEMINI.md` | Hierarchical context; keep one root file |
| `github-copilot` | `.github/copilot-instructions.md` | Review assist, not independent verification |
| `cursor` | `.cursor/rules/agents.mdc` | One window per worktree |

Adding a vendor is a small agent-system change: write the adapter, add the
generated path to `.agents/manifest.yml`, regenerate, commit.
