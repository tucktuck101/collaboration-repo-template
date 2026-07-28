# Contributing

This describes the **human** workflow, from an idea to a merged change. Agents
follow [`AGENTS.md`](AGENTS.md); you follow this. They should agree — if they
do not, `AGENTS.md` wins and the disagreement is a bug worth an issue.

## Before your first change

```bash
./scripts/bootstrap     # idempotent; never overwrites your configuration
./scripts/doctor        # tells you what is missing and how to fix it
```

That is the whole setup for everyone except one person. **The repository owner
runs onboarding once**, when the repository is new — it writes `onboarding.yml`
and then configures the local files, the repository settings, the labels, the
invitations and the branch ruleset:

```bash
./scripts/onboard --interactive   # or point a model at
                                  # .agents/skills/onboard-repository/SKILL.md
./scripts/onboard                 # dry run — the default; prints the plan
./scripts/onboard --apply
```

It is a once-per-repository job, not a per-person one, and it refuses to re-run
once `onboarding.yml` records `completed: true`. If you joined an existing
repository, `bootstrap` is all you need — you will be asked to accept a
collaborator invitation, which is the one part nobody can do for you.
[`docs/github-setup.md`](docs/github-setup.md) is the reference for what
onboarding does, what it cannot do, and how to do any of it by hand.

Read `AGENTS.md` once, properly. It is the only process document you need to
know by heart. Then skim `docs/architecture.md` and `docs/prd0.md`.

Optionally, tell the template which tools you use:

```bash
cp .agents/local-bindings.example.yml .agents/local-bindings.yml   # git-ignored
```

## 1. Open an issue

Every implementation task has an issue. Use the forms in
`.github/ISSUE_TEMPLATE/`: feature, defect, research, architecture decision, or
agent-system improvement.

An issue is ready when it states the desired outcome, current behaviour,
**observable** acceptance criteria, exclusions, dependencies, risk and
suggested verification. "Works correctly" is not an acceptance criterion;
"`./scripts/test` includes a case that fails before and passes after" is.

If your issue is vague, run the `refine-issue` skill with an agent and accept
or edit what it proposes. If it is large, run `decompose-work` and split it.

Name yourself — or someone who agreed — as the **human owner**, and label it
`status:ready` when it is implementable.

## 2. Create the task artefacts

```bash
./scripts/task-create --issue 42
$EDITOR work/ISSUE-42/task.yml       # replace every <FILL_...>
./scripts/task-validate --issue 42
```

`task.yml` is the machine-readable mirror of the issue. Its
`scope.allowed_paths` is what `check-scope` will hold the change to, so keep it
as narrow as the work honestly allows.

## 3. Plan, and get the plan approved

```bash
./scripts/context-pack --issue 42 --role planner
# run the plan-issue skill with your agent, in a read-only mode if it has one
```

The planner writes `work/ISSUE-42/plan.md` and nothing else. Then **a human who
is not the planner's operator** reads it and sets, in the frontmatter:

```yaml
approval:
  state: approved
  approver: "<their handle>"
  date: "2026-03-14"
```

This is the cheapest gate in the process. A wrong approach costs two minutes
here and half a day after the build.

## 4. Build in a worktree

```bash
./scripts/worktree-create --issue 42 --role build --slug export-project
cd .worktrees/issue-42-build
../../scripts/context-pack --issue 42 --role builder
# run the build-issue skill
```

One branch, one worktree, one writer. Commit with the issue number:
`feat(export): add CSV writer (#42)`.

Before you leave the build stage:

```bash
../../scripts/check
../../scripts/check-scope --issue 42
../../scripts/task-validate --issue 42 --stage build
```

The builder writes `work/ISSUE-42/build-handoff.md` recording the base and
result commits, what changed, which commands ran and what they actually
returned, and every deviation from the plan.

## 5. Open the Pull Request

```bash
./scripts/pr-ready --issue 42        # READY | READY_WITH_WARNINGS | NOT_READY
git push -u origin issue/42-export-project
gh pr create --fill                  # then complete the template
```

Fill in the whole template, including the agent-assisted stage table and the
last section — the implementation you chose and one alternative you rejected,
in your own words. If you cannot write that section, you do not yet understand
the change well enough to own it.

## 6. Verify independently

Verification is a separate stage, by a **different person or at least a fresh
context, preferably a different tool**, at a specific commit:

```bash
./scripts/worktree-create --issue 42 --role verify --commit <result-sha>
cd .worktrees/issue-42-verify
../../scripts/context-pack --issue 42 --role verifier
# run the verify-change skill
```

It produces `work/ISSUE-42/verification.md` with a verdict of `PASS`,
`PASS_WITH_FOLLOW_UP`, `CHANGES_REQUIRED` or `BLOCKED`. The verifier reports;
it does not fix. Do not verify your own build.

## 7. Address findings

Use the `address-review` skill. Every finding gets exactly one outcome:
`RESOLVED`, `PARTIALLY_RESOLVED`, `NOT_CHANGED_WITH_RATIONALE`,
`NEEDS_DECISION` or `OUT_OF_SCOPE`. Post the table on the Pull Request.

Because the head moved, the change must be **reverified**:

```bash
./scripts/check-verification-freshness --issue 42
```

## 8. Review and merge

As a reviewer:

- Read the diff, not just the artefacts. The artefacts tell you where to look.
- Check the acceptance criteria yourself. Two of them, at least.
- Ask the owner to explain anything you cannot follow. "The agent wrote it" is
  not an answer; if the owner cannot explain it, it does not merge.
- Confirm the verification is current and passing.
- Resolve your own conversations. Do not let anyone else resolve them for you.

**A human merges.** Not an agent, not automation. Use squash or merge as your
team prefers, and delete the branch afterwards:

```bash
./scripts/worktree-remove --issue 42 --role build --delete-branch
./scripts/worktree-remove --issue 42 --role verify
```

## 9. Retrospect, sometimes

After a messy issue — rework, a late finding, a long block — run the
`retrospective` skill. It produces one specific improvement and names the file
that should change. If that file is `AGENTS.md`, `.agents/**`, `.github/**` or
`scripts/**`, open a `type:agent-system` issue; that change gets its own branch
and Pull Request, never mixed with product work.

## Changing the agent system

The machinery has the same rules as the product, plus two:

1. Its own issue (`type:agent-system`) and its own branch
   (`agent-system/<n>-<slug>`).
2. Evidence — usually a retrospective — for why the change is needed.

Then:

```bash
./scripts/validate-agent-config
./scripts/validate-skills
./scripts/sync-agent-instructions     # never hand-edit a generated shim
./scripts/check-agent-instructions
./scripts/test --only-scripts
```

## Conventions

| Thing | Convention |
| --- | --- |
| Branch | `issue/<n>-<slug>`, `agent-system/<n>-<slug>`, `integrate/<date>-<topic>` |
| Commit | `type(scope): summary (#<n>)` — feat, fix, docs, test, chore, refactor |
| Artefacts | `work/ISSUE-<n>/`, committed on the issue branch |
| Labels | `type:*`, `status:*`, `risk:*`, `area:*` — never a vendor or model name |
| Docs | Ship with the behaviour they describe, in the same Pull Request |

## Getting unstuck

- The issue is unclear → `refine-issue`, then ask the owner.
- The plan is wrong → say so and replan. Do not improvise inside a build.
- A check fails for unrelated reasons → open a separate defect issue; do not
  fix it inside your change, and do not disable the check.
- You disagree about design → `research-decision`, then an ADR. Not a long
  Pull Request thread.
- You are unsure whether something is in scope → it is not. Ask.
