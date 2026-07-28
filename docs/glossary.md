# Glossary

Terms used consistently across `AGENTS.md`, the skills, the scripts and the
workflows. If you add a term to the process, add it here.

| Term | Meaning |
| --- | --- |
| **Acceptance criterion** | An observable statement of done, checkable by a named command or a specific inspection. Numbered `AC1`, `AC2`, … |
| **Adapter** | A file in `.agents/adapters/` holding vendor-specific notes and the shim block for one coding-agent vendor. |
| **ADR** | Architecture Decision Record. A numbered file in `docs/decisions/` recording a decision, its options and its consequences. |
| **Agent** | A coding agent from any vendor, invoked by a human to perform one stage. Not a persistent process. |
| **Agent system** | `AGENTS.md`, `.agents/**`, `scripts/**` and `.github/**` — the machinery of collaboration, as opposed to the product. |
| **Artefact** | A file a stage produces: `task.yml`, `plan.md`, `build-handoff.md`, `verification.md`, `retrospective.md`. |
| **Base commit** | The commit a stage was performed against, recorded in the artefact so claims can be checked. |
| **Builder** | The role that implements an approved plan on one branch. |
| **Canonical instructions** | `AGENTS.md`. The only place repository-wide agent policy is defined. |
| **Context pack** | The output of `./scripts/context-pack`: which files a stage should read, and which to avoid. |
| **Contract** | A JSON Schema in `.agents/contracts/` validating an artefact's machine-readable metadata. |
| **Definition of done** | The checklist in `AGENTS.md` §14 that an issue must satisfy before it merges. |
| **Drift** | A generated vendor shim that no longer matches its adapter. Detected by `./scripts/check-agent-instructions`. |
| **Escalation** | Stopping a stage and handing the decision back to a human, with what was found and the options. |
| **Finding** | A problem recorded by a verification or security review, with a severity and a location. |
| **Handoff** | The artefact plus the standard summary block (`AGENTS.md` §16) that ends every stage. |
| **Human owner** | The one person accountable for an issue, and for explaining every line of the merged change. |
| **Integrator** | The role that combines approved branches and finds semantic conflicts. |
| **Issue branch** | `issue/<number>-<slug>`, one per issue. |
| **Local bindings** | `.agents/local-bindings.yml` — a developer's private mapping of stages to their own tools. Never committed. |
| **Planner** | The read-only role that produces `plan.md`. |
| **Process maintainer** | The role that changes the agent system, in its own issue and Pull Request. |
| **Reverification** | A fresh verification required when the branch head moves after a verification. |
| **Result commit** | The commit a build produced, and the commit a verification reviewed. |
| **Role** | A bounded set of permissions and outputs, defined in `.agents/roles/*.yml`. |
| **Scope** | `scope.allowed_paths` in `task.yml` — the paths a builder may modify. Enforced by `./scripts/check-scope`. |
| **Semantic conflict** | Two changes that each pass alone and are wrong together. Git cannot detect these; the integrator must. |
| **Shim** | A thin, generated vendor instruction file that points at `AGENTS.md`. |
| **Skill** | A procedure in `.agents/skills/<name>/SKILL.md` for one stage: when to use it, how, and when to stop. |
| **SKIP** | A check that did not run because nothing is configured. Never counted as a pass. |
| **Stage** | One bounded unit of agent work: orient, refine, decompose, research, plan, build, verify, address-review, integrate, document, security-review, architecture-decision, retrospective. |
| **Task contract** | `work/ISSUE-<n>/task.yml` — the machine-readable mirror of the issue. |
| **Verdict** | `PASS`, `PASS_WITH_FOLLOW_UP`, `CHANGES_REQUIRED` or `BLOCKED`. |
| **Verifier** | The read-only role that independently assesses a result commit. |
| **Worktree** | A separate working directory for one branch, created by `./scripts/worktree-create`, so agents do not share uncommitted state. |
