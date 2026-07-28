---
vendor: github-copilot
title: Copilot instructions — vendor shim
generates: .github/copilot-instructions.md
---

# Adapter: GitHub Copilot

Copilot (chat, coding agent and code review) reads
`.github/copilot-instructions.md`. That file is generated from this adapter.

## Where Copilot fits

Copilot is well suited to *review-shaped* work: pull-request review comments,
small `address-review` passes and inline suggestions. Copilot review comments
are **input to a human reviewer**, not a substitute for the independent
`verify-change` stage, which must be run deliberately against a named commit
and produce `work/ISSUE-<n>/verification.md`.

<!-- shim:begin -->
## GitHub Copilot specifics

- Follow `AGENTS.md`; these instructions never override it.
- Suggestions must stay inside the issue's allowed paths. If a change needs a
  file outside the plan, say so in the Pull Request rather than editing it.
- Do not suggest edits to `AGENTS.md`, `.agents/**`, `.github/**` or
  `scripts/**` inside a product Pull Request. Those changes need their own
  agent-system issue and Pull Request.
- Do not propose disabling a lint rule, a test, or a security check to make CI
  pass; propose a fix or flag the constraint.
- Do not suggest adding dependencies, telemetry, network calls or secrets.
- A Copilot review does not satisfy the independent verification requirement.
  Record it in the Pull Request stage table as an assist, not as verification.
- **This file is generated.** Edit `.agents/adapters/github-copilot.md` and run
  `./scripts/sync-agent-instructions`.
<!-- shim:end -->
