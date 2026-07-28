---
vendor: gemini-cli
title: GEMINI.md — vendor shim for Gemini CLI
generates: GEMINI.md
---

# Adapter: Gemini CLI

## Invoking a stage

```bash
./scripts/worktree-create --issue 42 --role verify --commit <result-sha>
cd .worktrees/issue-42-verify
./scripts/context-pack --issue 42 --role verifier
gemini           # then give it the stage prompt
```

Stage prompt shape:

```text
Use the verify-change skill in .agents/skills/verify-change/SKILL.md.
Issue: #42. Result commit: <sha>. Plan: work/ISSUE-42/plan.md.
You are read-only apart from work/ISSUE-42/verification.md. Do not fix code.
End with the handoff block from AGENTS.md section 16.
```

<!-- shim:begin -->
## Gemini CLI specifics

- `GEMINI.md` is loaded as hierarchical context. This repository keeps one root
  file only; it defers to `AGENTS.md` for all policy.
- **Read-only stages**: run verification and planning without write tools
  enabled where your configuration supports it, so the agent cannot "helpfully"
  fix what it is meant to report.
- **Large context is not a licence to read everything.** Use
  `./scripts/context-pack` and stay inside the listed files; a verifier that
  reads the builder's chat transcript is no longer independent.
- If you use extensions or MCP servers, list them in the Pull Request's
  agent-assisted stage table so reviewers know what touched the change.
- **GEMINI.md is generated.** Do not hand-edit it; edit
  `.agents/adapters/gemini-cli.md` and run `./scripts/sync-agent-instructions`.
<!-- shim:end -->
