# GitHub setup

Some of this template cannot live in files. Branch protection, labels,
collaborators and security features are repository *settings*, and they are the
only layer a misconfigured agent cannot talk its way past. Budget twenty
minutes.

Sections marked **Required** are load-bearing: without them, "a human approves
and a human merges" is a convention rather than a rule.

Placeholders to replace throughout: `<OWNER>`, `<REPO>`, `<TEAM>`,
`<HANDLE-A>`, `<HANDLE-B>`.

---

## 1. Create the repository — Required

From the template: **Use this template → Create a new repository**, or

```bash
gh repo create <OWNER>/<REPO> --template <OWNER>/<TEMPLATE-REPO> --private
```

Then, in the new repository:

```bash
git clone https://github.com/<OWNER>/<REPO>.git && cd <REPO>
./scripts/bootstrap
./scripts/doctor
```

If you want the repository itself to be a template for others:
**Settings → General → Template repository**.

## 2. Enable Issues — Required

**Settings → General → Features → Issues.**

Issues are on by default for new repositories but **off by default on forks**.
If you forked rather than templated, turn them on — the whole workflow starts
with an issue.

## 3. Add collaborators — Required

**Settings → Collaborators and teams → Add people.**

| Role | Permission | Why |
| --- | --- | --- |
| Each collaborator | Write | Push branches, open Pull Requests, review |
| Owner / maintainer | Admin | Settings, rulesets, secrets |

Give **Write**, not Admin, to people who do not administer the repository:
rulesets can exempt admins, and an accidental bypass defeats the point.

Organisation repositories: prefer a team (`@<OWNER>/<TEAM>`) over individuals,
so CODEOWNERS survives people joining and leaving.

## 4. Create the labels — Required

The issue forms and the labeler reference these. GitHub will not create them
for you; a missing label is silently dropped.

```bash
# Type
gh label create "type:feature"      --color 1D76DB --description "New user-visible value"
gh label create "type:defect"       --color D73A4A --description "Behaves differently from what was agreed"
gh label create "type:research"     --color 5319E7 --description "Investigate and recommend"
gh label create "type:architecture" --color 0E8A16 --description "Cross-cutting decision; needs an ADR"
gh label create "type:agent-system" --color FBCA04 --description "Skills, scripts, instructions, workflows"

# Status
gh label create "status:triage"       --color EDEDED --description "Not yet implementable"
gh label create "status:ready"        --color C2E0C6 --description "Ready to plan"
gh label create "status:planning"     --color BFD4F2 --description "Plan in progress"
gh label create "status:building"     --color 1D76DB --description "Build in progress"
gh label create "status:verification" --color 5319E7 --description "Awaiting independent verification"
gh label create "status:blocked"      --color B60205 --description "Blocked; needs a human decision"

# Risk
gh label create "risk:low"    --color C2E0C6
gh label create "risk:medium" --color FBCA04
gh label create "risk:high"   --color B60205

# Area (applied automatically by .github/workflows/labeler.yml)
gh label create "area:agent-system"      --color FEF2C0
gh label create "area:github-config"     --color FEF2C0
gh label create "area:scripts"           --color FEF2C0
gh label create "area:documentation"     --color 0075CA
gh label create "area:architecture"      --color 0E8A16
gh label create "area:tests"             --color BFDADC
gh label create "area:dependencies"      --color 0366D6
gh label create "area:security-sensitive" --color B60205
gh label create "area:work-artifacts"    --color EDEDED
```

Never create a label naming a vendor or a model. Provenance goes in the Pull
Request stage table, written by a human.

## 5. Protect `main` with a ruleset — Required

**Settings → Rules → Rulesets → New branch ruleset.**

Rulesets are the modern replacement for branch protection; classic branch
protection works too if that is what your plan offers.

- **Name:** `protect-main`
- **Enforcement status:** Active
- **Target branches:** Include default branch

Then enable:

| Rule | Setting | Why |
| --- | --- | --- |
| **Restrict deletions** | on | Nobody deletes `main`, including automation |
| **Block force pushes** | on | History stays reviewable; verification SHAs stay meaningful |
| **Require a pull request before merging** | on | No direct pushes to `main` |
| ↳ Required approvals | **1** minimum (2 for a larger team) | A human other than the author looks at it |
| ↳ Dismiss stale approvals when new commits are pushed | on | Approval applies to a commit, not a branch |
| ↳ Require review from Code Owners | on | Agent-system and architecture changes reach the right eyes |
| ↳ Require approval of the most recent reviewable push | on | The last push cannot be self-approved |
| ↳ Require conversation resolution before merging | on | Findings are answered, not buried |
| **Require status checks to pass** | on | See the next section |
| ↳ Require branches to be up to date before merging | on | Checks ran against what will actually land |
| **Require linear history** | optional | Choose it if you squash-merge |
| **Require signed commits** | optional | Good practice; adds setup friction |

### Required status checks

Add these by name once each workflow has run at least once:

- `Repository check` — from `ci.yml`
- `Artefact and linkage policy` — from `task-policy.yml`
- `Validate the agent system` — from `agent-system.yml` (path-filtered; it will
  not block Pull Requests that do not touch the agent system)
- `Lint workflows and scripts` — from `workflow-security.yml` (path-filtered)
- `Secret detection` — from `security.yml`

Add a check only after you have seen it pass once. A required check that never
reports blocks every merge.

### Bypass list — Required

**Bypass list: empty**, if you can bear it. If you must add something:

- Prefer a named human over "Organisation admin" or "Repository admin".
- Never add a GitHub App, a bot, or an agent's token.
- Review the list when someone leaves.

This is what makes "agents do not merge" true rather than aspirational: an
agent with a repository token still cannot push to `main` or approve a Pull
Request.

## 6. CODEOWNERS — Required

Edit `.github/CODEOWNERS` and replace `@OWNER-PLACEHOLDER` and
`@SECOND-REVIEWER-PLACEHOLDER`:

```text
*                       @<HANDLE-A>
/AGENTS.md              @<HANDLE-A> @<HANDLE-B>
/.agents/               @<HANDLE-A> @<HANDLE-B>
/.github/               @<HANDLE-A> @<HANDLE-B>
/scripts/               @<HANDLE-A> @<HANDLE-B>
/docs/architecture.md   @<HANDLE-A> @<HANDLE-B>
/docs/decisions/        @<HANDLE-A> @<HANDLE-B>
```

Two things people get wrong:

1. **An owner without write access is ignored silently.** GitHub shows no
   error; the rule simply never applies.
2. **CODEOWNERS does nothing on its own.** It only bites when the ruleset
   requires review from Code Owners.

Verify: open a test Pull Request touching `scripts/` and confirm the reviewer
is requested automatically.

## 7. Merge settings — Recommended

**Settings → General → Pull Requests:**

- Choose one merge strategy and stick to it (squash keeps `main` readable;
  merge commits keep the stage history).
- **Automatically delete head branches:** on.
- **Allow auto-merge: off.** Auto-merge is how a change merges without a human
  in the room, which is the one thing this template exists to prevent.

## 8. Actions permissions — Required

**Settings → Actions → General:**

- **Actions permissions:** "Allow <OWNER> actions and reusable workflows", plus
  the specific third-party actions you have pinned. Avoid "Allow all actions".
- **Workflow permissions:** **Read repository contents and packages
  permissions** (the read-only default). Every workflow here declares the
  permissions it needs.
- **Allow GitHub Actions to create and approve pull requests: off.**
- **Fork pull request workflows:** require approval for first-time
  contributors, at least.

## 9. Pin the actions — Required before production use

The workflows ship tag references (`actions/checkout@v4`) because they are
readable and reviewable in a template. A tag can be moved; a commit SHA cannot.
Before you rely on this repository:

```bash
gh api repos/actions/checkout/git/ref/tags/v4 --jq '.object.sha'
```

Then:

```yaml
- uses: actions/checkout@<40-character-sha>  # v4.x.y
```

`workflow-security.yml` fails on unpinned **third-party** actions and warns on
first-party ones, so you will be reminded.

## 10. Security features — Recommended

**Settings → Code security:**

| Feature | Setting | Notes |
| --- | --- | --- |
| Private vulnerability reporting | on | The intake path in `SECURITY.md` |
| Dependency graph | on | `dependency-review-action` needs it |
| Dependabot alerts | on | |
| Dependabot security updates | on | Still reviewed and merged by a human |
| Secret scanning | on | Free for public repositories |
| Push protection | on | Blocks a secret at push time — the best moment |
| Code scanning (CodeQL) | **default setup**, once you have a language | The template ships no `codeql.yml` on purpose: a generic one fails on every language-less repository |

Also update `SECURITY.md`: the advisory URL, the contact address and the
response targets.

## 11. Update `.github/ISSUE_TEMPLATE/config.yml` — Required

It contains `github.com/OWNER/REPO` placeholder links. Replace them, and delete
the Discussions entry unless you enable Discussions
(**Settings → General → Features → Discussions**).

## 12. A project board — Optional

**Projects → New project → Board.** Useful for two people; unnecessary for one.

Suggested columns, mapped to the `status:*` labels: Triage → Ready → Planning →
Building → Verification → Review → Done. Add a workflow to move an item to
Triage on issue creation and to Done on close.

The board is a view, not the source of truth. The issue and the artefacts are.

---

## Verifying the setup

Run through this once, with a throwaway issue:

- [ ] `gh issue create` offers the five forms
- [ ] The labels above all exist
- [ ] A Pull Request cannot be pushed straight to `main`
- [ ] A Pull Request touching `scripts/` requests the Code Owner automatically
- [ ] CI, task-policy and security checks appear on the Pull Request
- [ ] The Pull Request cannot be merged without one approval
- [ ] Pushing a new commit dismisses the existing approval
- [ ] The labeler applied an `area:*` label
- [ ] `git push --force origin main` is rejected
- [ ] The account you use for agent work cannot merge

## What cannot be enforced by GitHub

Document these as team agreements — they are in `AGENTS.md` and
`CONTRIBUTING.md`, and they rely on people:

- The verification used a genuinely fresh context, and a different vendor
- The plan was approved **before** building started (Git history shows this
  only when the artefacts land in separate commits — `task-validate` warns when
  it cannot tell)
- The human owner actually read the diff
- Nobody verified their own build
- The stage table in the Pull Request is truthful
