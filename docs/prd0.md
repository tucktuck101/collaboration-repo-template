# PRD 0 — the template itself

> **Adopters: replace this file.** `docs/prd0.md` is the product requirements
> document that agents read at step 3 of the required reading order. While you
> are still setting up, it describes the template. Once you start a real
> project, rewrite it to describe *your* product and keep the same filename, or
> name the current PRD explicitly in each issue.

## Product

A reusable GitHub repository template for human-led, multi-agent software
development.

## Users

| User | Need |
| --- | --- |
| Two or more collaborators on one repository | Work in parallel with agents without colliding or losing accountability |
| A coding agent, of any vendor | Unambiguous instructions, one bounded stage at a time |
| A reviewer | Enough artefacts to review the change quickly and honestly |
| A course assessor or auditor | Evidence of who did what, and who approved it |

## Requirements

### Must

1. `AGENTS.md` is the canonical instruction source; vendor files are generated
   shims that cannot silently diverge.
2. Roles (planner, builder, verifier, integrator, process-maintainer) have
   machine-readable permissions.
3. Every stage has a skill with inputs, boundaries and completion criteria.
4. Every issue produces artefacts: task, plan, build handoff, verification, and
   optionally a retrospective.
5. Artefact metadata is validated by JSON Schema.
6. Scripts are the single automation interface for humans, agents and CI.
7. Parallel work is isolated by branch and worktree; one writer per branch.
8. Humans approve plans, architecture decisions and merges. Agents never merge.
9. Verification is independent, records the commit it reviewed, and goes stale
   when the head moves.
10. The template is language-, vendor-, model- and platform-neutral.
11. Nothing requires a paid service, and nothing requires credentials to
    validate locally.

### Should

12. Checks degrade to an explicit `SKIP` rather than a false pass.
13. Optional tools (`jq`, `yq`, ShellCheck, actionlint, Gitleaks) improve the
    experience but are never required.
14. Retrospectives produce one specific, implementable improvement.

### Will not

15. No agent daemon, model gateway, agent database, transcript store or
    agent-to-agent messaging.
16. No automatic model selection, issue assignment, paid-agent invocation or
    Pull Request merging.
17. No deployment, no dashboard, no orchestration framework.

## Acceptance criteria

| ID | Criterion | How it is observed |
| --- | --- | --- |
| AC1 | The repository structure exists and is coherent | `./scripts/validate-agent-config` passes |
| AC2 | Skills are complete and well formed | `./scripts/validate-skills` passes |
| AC3 | Vendor shims cannot drift | `./scripts/check-agent-instructions` passes after an adapter edit |
| AC4 | Artefacts validate against their schemas | `./scripts/task-validate --issue <n>` on a filled example |
| AC5 | Script behaviour is tested | `./scripts/test --only-scripts` passes |
| AC6 | The whole check runs clean in a fresh template | `./scripts/check` exits 0 |
| AC7 | Workflows are valid and least-privilege | workflow audit in `validate-agent-config` passes |
| AC8 | Local bindings and secrets stay out of Git | `validate-agent-config` fails if they are tracked |

## Out of scope for version 0.1

Multi-repository coordination, an agent capability registry, automated stage
dispatch, metrics collection, and any hosted component.
