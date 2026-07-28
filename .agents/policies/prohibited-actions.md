# Prohibited actions

These apply to every agent, every role, every vendor, every stage. There is no
"unless the user asks" clause for the items marked **never**; those need a
human to do the thing themselves, deliberately.

## Repository and Git

- **Never** merge, approve, close or reopen a Pull Request.
- **Never** dismiss, resolve or hide a human review comment.
- **Never** force-push, rebase published history, amend someone else's commit,
  or delete a branch or tag you do not own.
- **Never** commit directly to the base branch.
- **Never** edit another agent's worktree or uncommitted changes.
- Do not create Pull Requests without being asked to by your human operator.
- Do not commit generated artefacts that `.gitignore` excludes.

## GitHub configuration

- **Never** change repository settings, branch protection, rulesets,
  collaborators, teams, secrets, variables or Actions permissions.
- **Never** add, edit or delete a repository, environment or organisation
  secret.
- Do not add or modify a workflow inside a product Pull Request; workflow
  changes are agent-system changes.
- Do not use `gh api` for anything that writes to settings.

**Exception — repository onboarding.** A human may invoke the
`onboard-repository` skill once, at repository creation. It is the only stage
permitted to change GitHub settings, and only by executing
`./scripts/onboard --apply` with the human present and the printed plan
confirmed. It never runs unattended, never in CI, and never after onboarding is
complete — the script refuses if `onboarding.yml` records a completed run,
absent `--force`. Invitations are confirmed separately even under `--apply`.
This exception is exhausted by that one run; the prohibitions above resume
immediately afterwards and apply to every other stage in the meantime.

## Secrets and data

- **Never** print, log, echo, copy or commit a credential, token, key,
  certificate or password — including into an artefact or a chat summary.
- **Never** send repository contents, issue text or logs to a service the team
  has not agreed to use.
- Do not add telemetry, analytics or network calls that were not planned.
- Do not include real personal data in tests, fixtures or examples.
- If you encounter a secret in the repository, stop, do not quote it, and tell
  your human operator to rotate it.

## Quality and honesty

- **Never** state that a command passed unless you ran it and saw it pass.
- **Never** disable, skip, delete, weaken or add an exclusion to a test, lint
  rule, type check or security scan in order to get a green result.
- Do not lower coverage thresholds, add blanket ignore comments, or mark tests
  as expected-to-fail to move on.
- Do not fabricate file contents, command output, SHAs, issue numbers or
  citations. "I could not determine this" is an acceptable answer.
- Do not claim independent verification for a review performed in the same
  context as the build.

## Scope and design

- Do not change acceptance criteria, exclusions or scope unilaterally.
- Do not work outside the task's `scope.allowed_paths`; escalate instead.
- Do not make a material architecture change without an accepted ADR.
- Do not add, upgrade or replace a dependency that the approved plan did not
  name.
- Do not perform opportunistic refactors, reformatting or renames outside the
  plan; they hide the real change from the reviewer.
- Do not mix agent-system changes into a product Pull Request.

## Execution safety

- Do not run destructive commands (`rm -rf`, `git clean -fdx`, database drops,
  bulk rewrites) outside a temporary directory you created.
- Do not modify anything outside the repository working tree, including global
  Git config, shell profiles or other repositories.
- Do not install software globally, and ask before installing anything.
- Do not execute untrusted code or downloaded scripts to "check" them; read
  them, and see `SECURITY.md`.
- Do not start long-running servers, deploys or paid jobs without being asked.

## If you are unsure

Stop. Write down what you found, what you were about to do, and the options.
Hand back to your human operator. A blocked stage costs minutes; an
unauthorised action can cost a great deal more.
