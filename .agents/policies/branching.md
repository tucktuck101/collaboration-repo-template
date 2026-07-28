# Branching and worktree policy

Companion to `AGENTS.md` section 5. The rules exist so that two humans and
several agents can work at once without stepping on each other's uncommitted
state.

## The thirteen rules

1. Every implementation task has a GitHub issue.
2. Every issue has exactly one human owner.
3. Every issue uses exactly one branch.
4. Every write agent works in its own Git worktree.
5. Only one write agent works on a branch at a time.
6. Multiple read-only agents may inspect the same commit simultaneously.
7. Agents never operate on another agent's uncommitted work.
8. Plans and verification reports record the commit SHAs they inspected.
9. Material changes after verification require reverification.
10. Agents do not merge Pull Requests.
11. Humans approve architecture decisions and merges.
12. Agent-system changes use their own issue and Pull Request.
13. The human owner must be able to explain every merged change.

## Branch names

```text
issue/42-export-project
issue/57-fix-storage-migration
agent-system/61-improve-verify-skill
integrate/2026-03-14-export-and-storage
```

Format: `<prefix>/<issue-number>-<short-slug>`, lowercase, hyphenated, ideally
under 50 characters.

| Prefix | Use |
| --- | --- |
| `issue/` | Product work — features, defects, docs, research spikes |
| `agent-system/` | `AGENTS.md`, `.agents/**`, `.github/**`, `scripts/**` |
| `integrate/` | Temporary branch combining approved branches |

Branch from the current base branch (`main` unless the issue says otherwise).
If an issue depends on another, say so in the issue and record the dependency
in `task.yml`, rather than quietly branching from a feature branch.

## Worktrees

One directory per write agent, created by script:

```bash
./scripts/worktree-create --issue 42 --role build     # .worktrees/issue-42-build
./scripts/worktree-create --issue 42 --role verify \
    --commit 8f1c2d...                                 # detached, read-only intent
./scripts/worktree-list
./scripts/worktree-remove --issue 42 --role verify
```

- Build worktrees check out the issue branch. The script refuses if that branch
  is already checked out elsewhere — that is rule 5, enforced by Git itself.
- Verify worktrees are **detached at a specific commit**. A detached worktree
  cannot advance a branch, which keeps the verifier honest.
- Worktrees live in `.worktrees/`, which is git-ignored.
- `worktree-remove` refuses to discard a dirty worktree without `--force`.

## Commits

- Reference the issue: `fix(storage): guard against empty migration (#57)`.
- Keep the artefact commit (`work/ISSUE-<n>/**`) separate from code commits
  where practical; it makes review and reverification easier to read.
- Never rewrite history that has been pushed. Never force-push a shared branch.
- Do not commit `.worktrees/`, `.agents/local-bindings.yml`, or anything in
  `.gitignore`.

## Parallel work patterns

**Two humans, two issues.** Each owns an issue, a branch and a worktree. They
meet at the Pull Request. No coordination is needed beyond the base branch.

**Two humans, one issue.** One owns it. The second acts as the independent
verifier, ideally with a different vendor. The owner does not verify their own
build.

**One human, two agents.** Build in `.worktrees/issue-42-build`, verify in
`.worktrees/issue-42-verify` at the result commit. Two terminals, two vendors,
one human reading both.

**Dependent issues.** Merge the dependency first. If you cannot wait, branch
from the dependency, record it in `task.yml` under `dependencies`, and rebase
onto the base branch once the dependency merges — then reverify.

## Conflicts

Textual conflicts are Git's problem. Semantic conflicts — two branches that
each pass alone and are wrong together — are the integrator's problem. Use the
`integrate-branches` skill, and reverify anything the integration changed.
