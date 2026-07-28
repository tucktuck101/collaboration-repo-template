---
artifact: plan
schema_version: "0.1"
issue: 4
role: planner
stage: plan
skill: plan-issue
base_commit: "009607cdca9d22c9514d18b18abe6f1a9edd5345"
base_branch: main
created: "2026-07-28"
author:
  human: "@tucktuck101"
  tool: "claude-code"
approval:
  state: approved         # pending | approved | changes-requested | rejected
  approver: "@tucktuck101"
  date: "2026-07-28"
architecture_impact: minor
security_impact: none
adr_required: false
planned_paths:
  - "scripts/check-branch-scope"
  - "scripts/check"
  - "scripts/validate-agent-config"
  - "tests/scripts/check-branch-scope.sh"
  - "tests/scripts/agent-config.sh"
  - "docs/github-setup.md"
  - "AGENTS.md"
  - "README.md"
  - "work/ISSUE-4/**"
verification_commands:
  - "./scripts/check"
  - "./scripts/test"
  - "./scripts/task-validate --issue 4"
open_questions: 0
estimated_size: m
---

# Plan — issue #4

## Decision summary — read this to approve

**What changes:** one new script, `scripts/check-branch-scope`, wired into `./scripts/check`; one new guard in `scripts/validate-agent-config`; tests; and docs.

**What it does:** refuses to let agent-system files (`AGENTS.md`, `.agents/**`, `scripts/**`, `.github/**`, the vendor shims) be changed on `main` without a branch, and refuses to let agent-system and product changes mix in one change set.

**The three judgment calls I made, which you can overturn:**

1. **It inspects the working tree and unpushed commits — never merged history.** A path-diff against history would fail CI on `main` after every legitimate merge, giving you a permanently red default branch. This is the single most important design decision here.
2. **The escape hatch is an environment variable** (`ALLOW_BASE_BRANCH_AGENT_SYSTEM=1`), not a `--force` flag. Both are bypassable; an env var is harder to bake permanently into a shell alias.
3. **It fails rather than warns.** With `protect-main` now active you cannot push to `main` anyway, so this is an early warning that saves wasted work rather than the last line of defence.

**What could go wrong:** a false positive blocks everyone, including CI. AC4 (merged history) and AC5 (mid-onboarding) are the two cases that would cause that, and both have dedicated tests.

**Biggest risk to the schedule:** this file and the fixture-cleanup issue both edit `scripts/check`. That issue must land after this one.

---

## Objective

Make the branch and separation rules that `AGENTS.md` already states enforceable by the command everyone runs. Today they live in prose and in a CI workflow that only triggers on pull requests, which is why all four commits in this repository's history bypassed them without anything noticing.

## Existing behaviour

`.github/workflows/task-policy.yml` enforces issue linkage, artefact validity, scope and agent-system separation — but only `on: pull_request`. A direct push to `main` runs `.github/workflows/ci.yml`, which runs `./scripts/check`, which validates the agent config, the skills, shim drift and the test suite. It has no branch, scope, artefact or linkage gate.

`scripts/pr-ready` and `scripts/worktree-create` both know the branch patterns (`issue/<n>-<slug>`, `agent-system/<n>-<slug>`, `integrate/<topic>`), but both are invoked only by someone already following the process.

Separately, `onboarding.yml` defaults to the repository root (`scripts/onboard:111`) and is not gitignored. A completed one committed to this master would propagate to every generated repository, where `--apply` then refuses at `scripts/onboard:605`.

## Relevant files

| Path | Why it matters |
| --- | --- |
| `scripts/check` | The mandatory entry point; the new check must run here to have any effect |
| `scripts/lib/common.sh` | Supplies `REPO_ROOT`, `in_git_repo`, base-branch detection and the `ok`/`warn`/`die` helpers to reuse |
| `.github/workflows/task-policy.yml` | Its "Check agent-system labelling" step defines the path classification to mirror exactly |
| `scripts/pr-ready` | Holds the canonical branch-name patterns |
| `scripts/check-scope` | The closest existing analogue; follow its option parsing and output style |
| `scripts/validate-agent-config` | Where the committed-onboarding guard belongs |
| `tests/lib/harness.sh` | `new_sandbox`, `sandbox_commit` and the assertion helpers the new tests need |
| `scripts/onboard` | Writes `.github/CODEOWNERS` and never commits — the reason AC5 keys off the working tree |

## Proposed changes

1. **`scripts/check-branch-scope`** — new, executable, `--help` supported, following the house style of `scripts/check-scope`.

   Path classification, mirroring `task-policy.yml` exactly:
   - *agent-system*: `AGENTS.md`, `.agents/**`, `.github/**`, `scripts/**`, `CLAUDE.md`, `GEMINI.md`, `.cursor/**`
   - *neutral*: `work/**`, `docs/**`, root `*.md` not listed above
   - *product*: everything else

   Algorithm:
   - If not in a git repository, or `HEAD` is detached → `SKIP` with the reason. Verifier worktrees are detached by design (`AGENTS.md` section 5) and must never fail here.
   - Determine the base branch from `origin/HEAD`, falling back to `main`.
   - Build the change set as the union of the working tree (`git status --porcelain`, including staged and untracked) and, when `origin/<base>` exists locally, `git diff --name-only origin/<base>..HEAD`. If that ref is missing — a shallow CI clone — use the working tree alone and say so.
   - **Rule A (base branch):** if the current branch is the base branch and the change set contains agent-system paths → fail, unless exempt.
   - **Rule B (mixing):** if the change set contains both agent-system and product paths → fail, on any branch.
   - Exemption for Rule A: an `onboarding.yml` exists and does not record `completed: true` → `SKIP` with the reason.
   - Escape hatch for Rule A: `ALLOW_BASE_BRANCH_AGENT_SYSTEM=1` → `WARN`, listing the files, exit 0.
   - Failure output lists every offending path and prints the fix: `./scripts/worktree-create --issue <n> --role build`.

2. **`scripts/check`** — add `check-branch-scope` as a step and to the Summary block, following the existing `validate-agent-config` pattern, including the ERR-trap discipline at `scripts/check:59-64`.

3. **`scripts/validate-agent-config`** — fail when `onboarding.yml` is *tracked by git* and records `completed: true`. Tracked, not merely present: the master's own protection run uses a config outside the repository, and a generated repository is supposed to commit its own.

4. **`tests/scripts/check-branch-scope.sh`** — new, using `new_sandbox`.

5. **`tests/scripts/agent-config.sh`** — extend for the new guard.

6. **Docs** — `docs/github-setup.md` gains the master/instance section (AC12); `AGENTS.md` section 4 and `README.md` gain `check-branch-scope` in the command list.

## Data-flow implications

None. The script reads git state and the filesystem, writes only to stdout and stderr, makes no network calls, and touches no credentials. It is pure inspection.

## Test changes

| Test | New or changed | What it proves |
| --- | --- | --- |
| `tests/scripts/check-branch-scope.sh` | new | `--help` exits 0 (AC1) |
| `tests/scripts/check-branch-scope.sh` | new | Agent-system change on the base branch fails and names the path (AC2) |
| `tests/scripts/check-branch-scope.sh` | new | The same change on `agent-system/<n>-<slug>` passes (AC3) |
| `tests/scripts/check-branch-scope.sh` | new | Clean base branch after a merge passes (AC4) |
| `tests/scripts/check-branch-scope.sh` | new | Incomplete `onboarding.yml` plus modified CODEOWNERS skips (AC5) |
| `tests/scripts/check-branch-scope.sh` | new | The env var downgrades failure to a warning (AC6) |
| `tests/scripts/check-branch-scope.sh` | new | Mixed agent-system and product paths fail on a feature branch (AC7) |
| `tests/scripts/check-branch-scope.sh` | new | Detached HEAD skips rather than fails |
| `tests/scripts/agent-config.sh` | changed | Tracked `onboarding.yml` with `completed: true` fails (AC10) |

## Edge cases

- **Detached HEAD** — verifier worktrees run detached; must `SKIP`, never fail.
- **No remote / missing `origin/<base>`** — a fresh clone or shallow CI checkout. Degrade to the working tree and report the degradation rather than silently checking less.
- **Untracked files** — a new `scripts/foo` is exactly the case to catch, so `git status --porcelain` must include untracked entries.
- **Renames** — `git status` reports `R  old -> new`; both sides must be classified.
- **Paths containing spaces** — the repository's own directory has one. Use `-z` output and NUL-delimited reads throughout.
- **`.worktrees/**`** — must be ignored; it is gitignored already but the script should not be confused by it.
- **`work/ISSUE-*/` artefacts** — neutral, so a builder committing a handoff on the base branch is not blocked.

## Security considerations

None. No authentication, no secrets, no network, no writes outside stdout. The script reduces risk by making an existing policy enforceable. It must not print file *contents* — only paths — so that a check failure cannot leak the contents of an unstaged secret.

## Documentation impact

`docs/github-setup.md` gains the master/instance section. `AGENTS.md` section 4 and `README.md` gain the new command. Per `AGENTS.md` section 10, a new script must appear in its `--help`, in the section 4 command list and in `README.md`.

## Architecture impact

Minor. This implements policy that `AGENTS.md` already states; it does not change what the policy is. No ADR required. It does move the enforcement boundary from "CI on a pull request" to "the local check", which is a deliberate structural improvement and is why the impact is not `none`.

## Explicit exclusions

- The light lane (`AGENTS.md` section 6) — separate issue.
- Promoting missing artefacts to hard failures in `task-policy.yml` — separate issue, depends on the light lane.
- Deleting the `work/ISSUE-*` fixtures and the fixture-validity check — separate issue; it also edits `scripts/check` and must land after this one.
- Pinning GitHub Actions to commit SHAs — separate issue.
- Any change to `scripts/onboard` itself.

## Verification commands

```bash
./scripts/check
./scripts/test
./scripts/task-validate --issue 4
./scripts/check-branch-scope --help
ALLOW_BASE_BRANCH_AGENT_SYSTEM=1 ./scripts/check-branch-scope
```

## Open questions

None. The three judgment calls are recorded in the decision summary above; overturn any of them at approval and I will revise before building.

## Acceptance criteria coverage

| Criterion | How this plan satisfies it |
| --- | --- |
| AC1 | Change 1 — new script with `--help`, house style from `scripts/check-scope` |
| AC2 | Change 1, Rule A |
| AC3 | Change 1, Rule A — branch-name comparison against the detected base |
| AC4 | Change 1 — change set is working tree plus unpushed commits only, never merged history |
| AC5 | Change 1 — `onboarding.yml` exemption, keyed off the working tree because `scripts/onboard` never commits |
| AC6 | Change 1 — `ALLOW_BASE_BRANCH_AGENT_SYSTEM=1` downgrades to a warning |
| AC7 | Change 1, Rule B — applies on every branch |
| AC8 | Change 1 — failure lists paths and prints the `worktree-create` command |
| AC9 | Change 2 — registered in `scripts/check` and its Summary block |
| AC10 | Change 3 — tracked-and-completed guard in `validate-agent-config` |
| AC11 | Changes 4 and 5 — nine test cases spanning AC2 to AC7 plus detached HEAD |
| AC12 | Change 6 — master/instance section in `docs/github-setup.md` |
| AC13 | Verified by running `./scripts/check` on the branch before handoff |
