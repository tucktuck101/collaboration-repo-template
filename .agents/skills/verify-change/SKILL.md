---
name: verify-change
description: Use when a build is complete and needs independent review before merge. Evaluates one result commit against the issue, the approved plan, the diff, the tests and the documentation, in a fresh context, and produces work/ISSUE-<n>/verification.md with a verdict. Never fixes the code.
role: verifier
stage: verify
artifact: work/ISSUE-<n>/verification.md
---

# Skill — verify-change

## Purpose

Decide, independently and on evidence, whether a specific commit does what the
issue asked — and say so in a way a human reviewer can act on in minutes.

## When to use

- A builder has produced a result commit and a handoff.
- After `address-review`, when the branch head has moved.
- After an integration combined this branch with another.

## When not to use

- In the same context or session as the build. That is not verification.
- To fix the problems you find — report them; `address-review` fixes them.
- As a substitute for human review. This report is input to a human, not a
  replacement for one.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| Issue number | yes | `--issue <n>` |
| Result commit | yes | The exact SHA under review |
| `task.yml`, `plan.md`, `build-handoff.md` | yes | The handoff is a claim to test |
| Verify worktree | recommended | `./scripts/worktree-create --issue <n> --role verify --commit <sha>` |

## Required reading order

1. `AGENTS.md`
2. The issue and `work/ISSUE-<n>/task.yml`
3. `docs/prd0.md` — only as far as the criteria need
4. `docs/architecture.md` and relevant accepted ADRs
5. This skill
6. `work/ISSUE-<n>/plan.md`, then `build-handoff.md`
7. `git diff <base>..<result>`, then the changed files in full

Run `./scripts/context-pack --issue <n> --role verifier`.

## Procedure

1. Record the base and result commits. Confirm the result commit is the current
   branch head; if it is not, the review is of history, and you must say so.
2. Start from the **acceptance criteria**, not the diff. For each, decide met /
   not met / not assessable, and give the evidence — a command and its output,
   or a file and line.
3. Run the checks yourself:
   ```bash
   ./scripts/check
   ./scripts/check-scope --issue <n>
   ```
   Record the exact commands and their real results. Do not copy the builder's
   claims. If you could not run something, mark it `not-run`.
4. Assess plan conformance: what the plan said versus what the diff does. Are
   the recorded deviations justified? Are there unrecorded ones?
5. Assess functional correctness by reading the code, including the edge cases
   the plan listed. Look for off-by-one, error paths, null and empty handling,
   concurrency, and incorrect assumptions about inputs.
6. Assess test quality. Would each new test fail if the behaviour regressed?
   Are assertions specific? Is anything tested only through mocks that never
   exercise the real path?
7. Assess regression risk: what else uses the changed code? Was it checked?
8. Assess security: input validation, authorisation, secrets, file paths,
   injection, deserialisation, dependency changes, workflow permissions. If the
   surface is significant, also apply the `security-review` skill.
9. Assess accessibility where there is a user interface; otherwise mark
   not-applicable with the reason.
10. Assess maintainability and documentation.
11. List unnecessary changes: anything in the diff the issue did not require.
12. Record findings with `blocking` / `major` / `minor` / `nit`, each with a
    location and a suggested resolution. Blocking means it must not merge.
13. Choose one verdict — `PASS`, `PASS_WITH_FOLLOW_UP`, `CHANGES_REQUIRED`,
    `BLOCKED` — and justify it in one paragraph.
14. Write `work/ISSUE-<n>/verification.md`, then run
    `./scripts/task-validate --issue <n>` and
    `./scripts/check-verification-freshness --issue <n>`.

## Outputs

`work/ISSUE-<n>/verification.md` with base and result commits, an
acceptance-criteria matrix, plan conformance, functional correctness, test
quality, regression risk, security, accessibility, maintainability,
documentation, unnecessary changes, findings with severity, and the verdict.

Plus the standard handoff block.

## Permission boundaries

- Read-only apart from `work/ISSUE-<n>/verification.md`.
- Do not edit code, tests, configuration or the plan — not even a typo.
- Do not amend, rebase or tidy the builder's commits.
- Do not approve or merge the Pull Request.
- Do not read the builder's transcript or reasoning; independence is the point.

## Escalation

- Required artefacts are missing, or the plan was never approved → `BLOCKED`.
- Acceptance criteria cannot be evaluated objectively → `BLOCKED`, and say why.
- The environment cannot run the checks → `BLOCKED`, listing what you could not
  run.
- The change implies an architecture decision nobody made.

## Completion criteria

- [ ] Base and result commits recorded, and freshness checked
- [ ] Every acceptance criterion has an explicit verdict and evidence
- [ ] Checks were run independently; results recorded honestly
- [ ] Every required assessment section is answered, including negatives
- [ ] Every finding has severity, location and a suggested resolution
- [ ] One verdict, justified
- [ ] No code was changed
