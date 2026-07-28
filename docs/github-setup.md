# GitHub setup

Some of this template cannot live in files. Branch protection, labels,
collaborators and security features are repository *settings*, and they are the
only layer a misconfigured agent cannot talk its way past.

**Most of it is automated.** From a fresh clone:

```bash
./scripts/onboard --interactive   # or point a model at
                                  # .agents/skills/onboard-repository/SKILL.md
./scripts/onboard                 # dry run — the default; prints the plan
./scripts/onboard --apply         # local files → settings → people → ruleset
```

That reads `onboarding.yml` and attempts everything marked **[automated]**
below. It probes before it acts — for `gh`, for an authenticated session, for
the token scopes each step needs, for the owner type, for plan-gated features —
and prints `ALREADY`, `CHANGED`, `SKIP` or `WOULD` per step. A step that did not
run is never reported as a pass; it prints `SKIP` with a reason, and it is
listed in `ONBOARDING-REMAINING.md` at the repository root when the run ends.

So this document has two jobs now:

1. **The reference** for what `./scripts/onboard --apply` will do to your
   repository, and why each setting is the way it is. Read it before the run,
   not after.
2. **The manual fallback**, click by click, for whatever the script skipped, for
   a repository you would rather configure by hand, and for the sections no API
   can reach.

Every section carries one of three marks:

| Mark | Meaning |
| --- | --- |
| **[automated]** | `./scripts/onboard --apply` attempts it, and records anything it could not do |
| **[automated, needs a second run]** | Finished by `./scripts/onboard --apply --phase checks`, after your first workflow run |
| **[manual only]** | No API path, or a decision no script should make on your behalf |

"Attempts" is the honest verb. Whether a given call succeeds depends on your
account, your plan, your organisation's policy and your token's scopes, and the
script reports what actually happened rather than what it hoped for.

Sections marked **Required** are load-bearing: without them, "a human approves
and a human merges" is a convention rather than a rule. Budget twenty minutes by
hand, or two minutes plus an honest read of the dry-run plan.

Placeholders to replace throughout: `<OWNER>`, `<REPO>`, `<TEAM>`,
`<HANDLE-A>`, `<HANDLE-B>`.

---

## 0. The template master is not an instance — Required reading

Everything in this document is written for a repository **generated from** the
template. The template master itself — the repository people click *Use this
template* on — is a different case, and treating it like an instance breaks
every repository generated from it afterwards.

**The master never runs full onboarding.** `./scripts/onboard --apply` writes
`onboarding.yml` to the repository root and stamps `completed: true` when every
phase succeeds. That file is not gitignored, because an instance is *supposed*
to commit its own. If the master ever commits a completed one, every generated
repository inherits `completed: true` and `./scripts/onboard --apply` refuses to
run there at all — the re-run guard fires on a repository that was never
configured. `./scripts/validate-agent-config` fails if this is ever committed,
but the cheapest fix is not to create it.

**The master still needs its own `main` protected.** Do it with the ruleset
phase alone, and keep the answers file outside the repository:

```bash
./scripts/onboard --interactive --config ~/master-onboarding.yml
./scripts/onboard              --config ~/master-onboarding.yml   # dry run
./scripts/onboard --apply --phase ruleset --config ~/master-onboarding.yml
```

`--phase ruleset` deliberately does not record completion — a partial run that
stamped itself complete would arm the re-run guard against a repository that
was never fully configured. `--config` keeps `onboarding.yml` out of the tree.
Skip the `people` and `checks` phases on a master: there are no collaborators to
invite, and required status-check names do not exist until a workflow has run.

**`ONBOARDING-REMAINING.md` is also per-repository output.** The master should
not commit it either.

**Branch rulesets need a public repository** on the free plan. If the master is
private and section 5 fails with a 403, that is why.

---

## 1. Create the repository — Required · [manual only]

*Onboarding configures a repository that already exists; it does not create one,
and it will not choose a name or an owner for you. Run it after the clone.*

From the template: **Use this template → Create a new repository**, or

```bash
gh repo create <OWNER>/<REPO> --template <OWNER>/<TEMPLATE-REPO> --private
```

Then, in the new repository:

```bash
git clone https://github.com/<OWNER>/<REPO>.git && cd <REPO>
./scripts/bootstrap
./scripts/doctor
./scripts/onboard --interactive     # then --apply; see the top of this document
```

If you want the repository itself to be a template for others:
**Settings → General → Template repository**.

## 2. Enable Issues — Required · [automated]

*The `repo` phase turns Issues on.*

**Settings → General → Features → Issues.**

Issues are on by default for new repositories but **off by default on forks**.
If you forked rather than templated, turn them on — the whole workflow starts
with an issue.

## 3. Add collaborators — Required · [automated]

*The `people` phase invites everyone under `collaborators:` in `onboarding.yml`,
after a confirmation of its own — even under `--apply` — that lists every handle
and permission, because an invitation is outward-facing and awkward to un-send.
`--yes` (or `ASSUME_YES=1`) skips that prompt only if you pass it deliberately.
Team permissions under `teams:` need the `admin:org` scope; without it the step
prints `SKIP` and the exact `gh auth refresh -s admin:org` command.*

***Accepting an invitation is [manual only].*** Nobody can accept on your
collaborator's behalf, and GitHub silently ignores a code owner who has not
accepted, so the script re-checks the CODEOWNERS entries afterwards and warns
about anyone who is not yet a collaborator with write access.

**Settings → Collaborators and teams → Add people.**

| Role | Permission | Why |
| --- | --- | --- |
| Each collaborator | Write | Push branches, open Pull Requests, review |
| Owner / maintainer | Admin | Settings, rulesets, secrets |

Give **Write**, not Admin, to people who do not administer the repository:
rulesets can exempt admins, and an accidental bypass defeats the point.

Organisation repositories: prefer a team (`@<OWNER>/<TEAM>`) over individuals,
so CODEOWNERS survives people joining and leaving.

## 4. Create the labels — Required · [automated]

*The `people` phase creates every label below, and updates any whose colour or
description differs from this list. That means a colour you edit in the GitHub
UI is reverted on the next run: change it here and in the script's table
together, and they must stay identical. Labels you add yourself, that are not in
this list, are left alone.*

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

## 5. Protect `main` with a ruleset — Required · [automated, needs a second run]

*The `ruleset` phase runs last, deliberately: a mistake in the rules cannot lock
you out of the earlier phases if the earlier phases have already finished. It
creates or updates a ruleset named after `ruleset.name` in `onboarding.yml`,
with the review settings from the `review:` block. The required status checks
are the part that needs the second run — see below.*

*If you set `ruleset.enforcement: evaluate`, the script says so plainly at the
end of the run: the rules are recorded but nothing is blocked. Open a throwaway
Pull Request, confirm you can still work, then flip it to `active` and re-run
`./scripts/onboard --apply --phase ruleset`.*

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

### Required status checks — [automated, needs a second run]

This is the one part of onboarding that genuinely cannot be done in a single
pass, and the script does not hide it. A required status check is matched by the
**name the check run reports**, and that name does not exist anywhere in the API
until a workflow has actually run and reported it. Guessing the names would
produce required checks that never report, which blocks every merge — the exact
failure mode this section warns about.

So the sequence is:

1. `./scripts/onboard --apply` creates the ruleset with no required checks and
   leaves `ruleset.required_status_checks` empty.
2. Open your first Pull Request, let the workflows finish, **and merge it**.
   The script reads the check runs attached to the head commit of the default
   branch, so a check that has only ever run on a branch is invisible to it.
3. `./scripts/onboard --apply --phase checks` reads the real check-run names
   from the API, writes them into `onboarding.yml`, and adds them to the
   ruleset.

Of the workflows this template ships, expect the script to find these:

- `Repository check` — from `ci.yml`, runs on push to the default branch
- `Secret detection` — from `security.yml`, runs on push to the default branch
- `Validate the agent system` — from `agent-system.yml`, if that merge touched
  the agent system (the workflow is path-filtered)
- `Lint workflows and scripts` — from `workflow-security.yml`, likewise
  path-filtered

**It will not find `Artefact and linkage policy`** from `task-policy.yml`, which
triggers on `pull_request:` only and therefore never reports on the default
branch. The same applies to the labeler. If you want the task-policy check
required — and you probably do, it is the one that enforces the artefacts — add
it by hand in the ruleset UI after you have seen it pass on a Pull Request.

Adding them by hand works just as well. Either way, add a check only after you
have seen it pass once. A required check that never reports blocks every merge,
and a path-filtered workflow that never runs on a given Pull Request will not
report at all.

### Bypass list — Required · [manual only]

*Onboarding creates the ruleset with an empty bypass list and never adds to it.
Who may bypass your protections is not a decision to delegate to a script.*

**Bypass list: empty**, if you can bear it. If you must add something:

- Prefer a named human over "Organisation admin" or "Repository admin".
- Never add a GitHub App, a bot, or an agent's token.
- Review the list when someone leaves.

This is what makes "agents do not merge" true rather than aspirational: an
agent with a repository token still cannot push to `main` or approve a Pull
Request.

## 6. CODEOWNERS — Required · [automated]

*The `local` phase writes `.github/CODEOWNERS` from the `codeowners:` block —
`default` for `*` and for the generated vendor shims, `agent_system` for
`AGENTS.md`, `.agents/`, `.github/`, `.github/workflows/`, `scripts/`,
`SECURITY.md`, `docs/architecture.md` and `docs/decisions/`. It is a local file
edit, so it is reversible with `git checkout` if you dislike the result. After
the `people` phase it re-checks every owner against the collaborator list and
warns about anyone without write access, for the reason immediately below.*

Edit `.github/CODEOWNERS` and replace `@OWNER-PLACEHOLDER` and
`@SECOND-REVIEWER-PLACEHOLDER`:

```text
*                       @<HANDLE-A>
/AGENTS.md              @<HANDLE-A> @<HANDLE-B>
/.agents/               @<HANDLE-A> @<HANDLE-B>
/.github/               @<HANDLE-A> @<HANDLE-B>
/scripts/               @<HANDLE-A> @<HANDLE-B>
/SECURITY.md            @<HANDLE-A> @<HANDLE-B>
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

## 7. Merge settings — Recommended · [automated]

*The `repo` phase sets the strategy from `merge.strategy`, turns on delete-on-
merge and forces auto-merge off. The schema pins `allow_auto_merge` to `false`:
turning it on is an architecture decision, not a setting, so it belongs in an
ADR rather than in an answers file.*

**Settings → General → Pull Requests:**

- Choose one merge strategy and stick to it (squash keeps `main` readable;
  merge commits keep the stage history).
- **Automatically delete head branches:** on.
- **Allow auto-merge: off.** Auto-merge is how a change merges without a human
  in the room, which is the one thing this template exists to prevent.

## 8. Actions permissions — Required · [automated]

*The `repo` phase sets the default workflow token to read-only and turns off
"create and approve pull requests" — the two that matter most and the two the
API exposes cleanly. The allowed-actions policy and the fork-approval setting
are **[manual only]**: they are marked below, and they end up in
`ONBOARDING-REMAINING.md`.*

**Settings → Actions → General:**

- **Actions permissions** — *manual only.* "Allow <OWNER> actions and reusable
  workflows", plus the specific third-party actions you have pinned. Avoid
  "Allow all actions". Which actions you trust is your call, and an
  organisation may have taken it already.
- **Workflow permissions:** **Read repository contents and packages
  permissions** (the read-only default). Every workflow here declares the
  permissions it needs.
- **Allow GitHub Actions to create and approve pull requests: off.**
- **Fork pull request workflows** — *manual only.* Require approval for
  first-time contributors, at least.

## 9. Pin the actions — Required before production use · [manual only]

*Pinning is a source change, not a setting, and choosing which SHA to trust is a
review decision. `workflow-security.yml` will keep reminding you.*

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

## 10. Security features — Recommended · [automated]

*The `repo` phase attempts each feature you enabled in the `security:` block,
one call at a time so that one refusal does not take the rest down with it. Two
honest outcomes are common and neither is a failure: secret scanning and push
protection on a **private** repository need GitHub Advanced Security, so a `403`
there prints `SKIP: needs GitHub Advanced Security` and is written to
`ONBOARDING-REMAINING.md`; and an organisation may have set these at org level,
in which case the repository-level call is refused and the setting is already
correct anyway. Check, do not assume.*

***Code scanning (CodeQL) is [manual only].*** Default setup is configured in
the web UI, it needs a language GitHub can detect, and enabling it on a
language-less repository produces a permanently failing check. The `local` phase
does not write a `codeql.yml` either, for the same reason.

*The `local` phase does update `SECURITY.md` with your contact and advisory
URL.*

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

## 11. Update `.github/ISSUE_TEMPLATE/config.yml` — Required · [automated]

*The `local` phase substitutes your owner and repository into the links. It does
**not** enable Discussions — that is a feature you either want or do not — so
delete the Discussions entry yourself if you are not turning it on.*

It contains `github.com/OWNER/REPO` placeholder links. Replace them, and delete
the Discussions entry unless you enable Discussions
(**Settings → General → Features → Discussions**).

## 12. A project board — Optional · [automated]

*Off by default: `project_board.create` is `false` in the template. Set it to
`true` with a title and the `people` phase creates the board, provided your
token carries the `project` scope — if it does not, the step prints `SKIP` and
the `gh auth refresh -s project` command that fixes it. The columns and the
automation below are yours to set up; the script creates an empty board and
says so.*

**Projects → New project → Board.** Useful for two people; unnecessary for one.

Suggested columns, mapped to the `status:*` labels: Triage → Ready → Planning →
Building → Verification → Review → Done. Add a workflow to move an item to
Triage on issue creation and to Done on close.

The board is a view, not the source of truth. The issue and the artefacts are.

---

## Verifying the setup

Whether you ran the script or clicked through it, verify the result the same
way — a plan that succeeded is not the same as a repository that behaves.

Start with the two cheap checks:

- [ ] `./scripts/onboard` (dry run) reports no changes: everything is `ALREADY`
      or an understood `SKIP`. Anything still `WOULD` did not happen, whatever
      the earlier run printed.
- [ ] `ONBOARDING-REMAINING.md` has been read, and each item is either done or
      a decision you made on purpose.

Then run through this once, with a throwaway issue:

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
- [ ] Every collaborator has **accepted** their invitation — a pending
      invitation looks identical to a configured one in `onboarding.yml`
- [ ] After the first workflow run: the required checks are attached, added by
      `./scripts/onboard --apply --phase checks` or by hand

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

Two more that onboarding cannot enforce either, for a different reason — GitHub
would let you, but nothing checks:

- **That `onboarding.yml` still describes reality.** Anyone with admin rights
  can change a setting in the web UI afterwards and the file will not notice.
  `./scripts/onboard` as a dry run is your drift check: anything it prints as
  `WOULD` has drifted, or never happened.
- **That the ruleset is actually enforcing.** A ruleset left on `evaluate`
  records violations and blocks nothing, and looks configured from every angle
  except the one that matters.
