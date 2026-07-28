---
name: plan-issue
description: Use when a ready issue needs an implementation plan before any code is written. Produces work/ISSUE-<n>/plan.md against a recorded base commit, for a human to approve. Writes no application code.
role: planner
stage: plan
artifact: work/ISSUE-<n>/plan.md
---

# Skill — plan-issue

## Purpose

Write a plan concrete enough that a different agent, in a fresh context, could
implement the issue without inventing anything — and specific enough that a
human can spot a wrong approach before any code exists.

## When to use

- An issue is `status:ready` with observable acceptance criteria.
- Rework after `CHANGES_REQUIRED` that changes the approach, not just details.
- Before any build. There is no "small enough to skip planning" exception; for
  a trivial change the plan is simply short.

## When not to use

- The issue is vague — `refine-issue` first.
- The issue is too large — `decompose-work` first.
- The approach hinges on an unmade decision — `research-decision` or
  `architecture-decision` first.
- You are being asked to fix review findings — `address-review`.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| Issue number | yes | `--issue <n>` |
| `work/ISSUE-<n>/task.yml` | yes | Create with `./scripts/task-create` |
| Base commit | yes | `git rev-parse HEAD`, recorded in the plan |
| Approved criteria | yes | From the issue; do not change them |

## Required reading order

1. `AGENTS.md`
2. The GitHub issue and `work/ISSUE-<n>/task.yml`
3. `docs/prd0.md`
4. `docs/architecture.md`, plus any accepted ADR the issue touches
5. This skill
6. The existing code and tests in the area the issue names

Run `./scripts/context-pack --issue <n> --role planner` for the exact list.

## Procedure

1. Record the base commit: `git rev-parse HEAD`. Every claim in the plan is
   relative to it.
2. Read the issue's acceptance criteria and write them out. If any is not
   observable, stop and escalate; do not repair it yourself.
3. Read the existing behaviour in the code. Describe what happens **today**,
   with file and function names, before proposing anything.
4. List the relevant files and why each matters.
5. Propose the changes as a numbered sequence a builder can follow. Name
   functions, modules and interfaces. Avoid "refactor as needed".
6. Describe data-flow implications: what data moves, what shape it takes, what
   is persisted, what changes for existing data.
7. Specify test changes: which tests, at which level, proving which behaviour.
   A behaviour with no test is a gap — say so explicitly.
8. List edge cases: empty input, missing file, concurrent use, large input,
   permission denied, partial failure, unicode, timezone — as applicable.
9. Write security considerations. If the answer is "none", give the reason.
   If the change touches authentication, authorisation, user input, files,
   network, secrets, dependencies or personal data, mark
   `security_impact: review-required`.
10. State documentation impact and architecture impact. If the impact is
    material, stop and use `architecture-decision`.
11. Write explicit exclusions — what this plan will not do.
12. Give the exact verification commands.
13. List open questions. An unanswered question is not a licence to guess.
14. Fill `planned_paths` in the frontmatter; `./scripts/check-scope` compares
    it with the eventual diff.
15. Validate: `./scripts/task-validate --issue <n>`.
16. Hand to a human for approval. Build does not start until
    `approval.state: approved`.

## Outputs

`work/ISSUE-<n>/plan.md`, from `.agents/templates/plan.md`, containing: issue
number, base commit, objective, existing behaviour, relevant files, proposed
changes, data-flow implications, test changes, edge cases, security
considerations, documentation impact, architecture impact, explicit exclusions,
verification commands, open questions, and an acceptance-criteria coverage
table.

Plus the standard handoff block from `AGENTS.md` section 16.

## Permission boundaries

- **Write exactly one file**: `work/ISSUE-<n>/plan.md`.
- No application code, configuration, test or documentation edits.
- No commits to shared branches, no Pull Requests, no dependency installs.
- Do not change acceptance criteria, scope or exclusions in `task.yml`.

## Escalation

- An acceptance criterion is not observable.
- The plan would conflict with `docs/architecture.md` or an accepted ADR.
- The work needs paths outside `scope.allowed_paths`.
- A new dependency, service or data store would be required.
- The change would be too large for one reviewable Pull Request.
- More than a couple of open questions block the approach itself.

## Completion criteria

- [ ] `plan.md` exists with a valid base commit and complete frontmatter
- [ ] Every required section is present and specific
- [ ] Every acceptance criterion is covered by a named proposed change
- [ ] Exclusions and open questions are explicit
- [ ] `planned_paths` is filled in
- [ ] `./scripts/task-validate --issue <n>` passes
- [ ] No file other than `plan.md` changed
- [ ] A human has been asked to approve
