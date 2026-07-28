---
name: onboard-repository
description: Use once, on a fresh repository created from this template, when the human who administers it asks you to turn the placeholders into a real configured repository. Interviews them, writes onboarding.yml, runs the dry run and explains the plan — then hands them the apply command to run themselves. Never runs unattended.
role: process-maintainer
stage: onboard
artifact: onboarding.yml
---

# Skill — onboard-repository

## Purpose

Turn a freshly templated repository into a configured one: real names in
`.github/CODEOWNERS`, `SECURITY.md` and `LICENSE`, real settings on GitHub, real
labels, real people — and an honest written list of everything the API could not
do. The interview exists so the human answers roughly ten questions instead of
reading `docs/github-setup.md` end to end; the script exists so the answers are
applied the same way every time.

You are the interviewer and the narrator. `./scripts/onboard` is the actor.

## When to use

- A repository has just been created from this template and still contains
  placeholders, and the human in the conversation administers that repository.
- The human asks to "set this repository up", "do the GitHub setup", or points
  you at this skill by name.
- A previous onboarding stopped part-way and the human wants to resume it — the
  script is idempotent, so re-running it is the supported repair.
- Later, once CI has run at least once, to add the real check names to the
  ruleset with `--phase checks`. That second run is expected, not a mistake.

## When not to use

- The repository is already onboarded (`completed: true` in `onboarding.yml`).
  The script refuses anyway; do not reach for `--force` to get past it.
- In CI, in a hook, in a scheduled job, or in any context where no human is
  reading your output. This skill requires someone present to confirm the plan.
- To change a setting on a running repository. That is a deliberate human action
  in the GitHub UI, or an agent-system issue with a plan and a review — not an
  interview.
- To create the repository, transfer it, or change its visibility. Onboarding
  configures a repository that already exists.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| A human who administers the repository | yes | Present for the whole session |
| A clone of the fresh repository | yes | You work in the repository root |
| `gh`, authenticated | yes | Probe it; do not assume it |
| `.agents/templates/onboarding.yml` | yes | The shape of the answers file |
| `.agents/contracts/onboarding.schema.json` | yes | What "valid" means |
| Collaborator handles and permissions | no | Placeholder if unknown |
| Organisation team slugs | no | Organisation repositories only |

## Required reading order

1. `AGENTS.md`
2. This skill
3. `.agents/templates/onboarding.yml` — the answers file, with its comments
4. `.agents/contracts/onboarding.schema.json` — the enumerations and patterns
   you must respect
5. `docs/github-setup.md` — what each setting is for, and the two things people
   get wrong about CODEOWNERS
6. `./scripts/onboard --help` — the phases, the flags and the defaults
7. `docs/architecture.md`, only if the human questions why a setting is the way
   it is

## Procedure

### 1. Probe before you ask

Ask nothing you can read. Establish, and tell the human what you found:

- `gh` is installed and on the path; `gh auth status` succeeds.
- Which account is authenticated, and whether it has admin on the repository.
- The owner, name, owner type, visibility and default branch of the repository.
- Existing collaborators, teams, labels and rulesets — a partially configured
  repository is common and changes what you should propose.
- Token scopes: `admin:org` is needed for team permissions, `project` for a
  board. If one is missing, print the exact `gh auth refresh -s <scope>` command
  and let the human decide whether to widen the token or drop that answer.

If `gh` is absent or unauthenticated, stop. Say so, give the install or
`gh auth login` step, and offer to fill in `onboarding.yml` anyway so the human
can run the script later. Do not proceed as though the probe passed.

### 2. Interview, in the order the answers file uses

Roughly ten questions. Confirm what you probed rather than asking it again, and
offer the template's default as the default:

1. **Repository** — owner, name, owner type, visibility, default branch.
   Confirm from the probe; ask only where the probe was inconclusive.
2. **Project** — name, one-line purpose, stack. The purpose seeds
   `docs/vision.md` and `docs/prd0.md`, so make it a sentence a stranger would
   understand.
3. **Collaborators** — handle and permission each. Write, not admin, for people
   who do not administer the repository.
4. **Teams** — organisation repositories only, and only with `admin:org`.
5. **Code owners** — the default owner, and the two people who own the agent
   system (`AGENTS.md`, `.agents`, `.github`, `scripts`,
   `docs/architecture.md`, `docs/decisions`). Two if the team has two.
6. **Review** — required approvals, and the four review rules. The template's
   answers are the recommended ones; changing them is the human's call.
7. **Merge** — strategy, delete branch on merge. Auto-merge stays off; the
   schema will not let it be anything else, and the reason is the whole point
   of the template.
8. **Commands** — the seven project commands. Empty string means "this project
   has no such command", which makes the matching script print `SKIP` with a
   reason. That is the honest answer for a repository with no code yet.
9. **Security** — the private reporting contact, an optional advisory URL, and
   the four security features.
10. **Project board and licence** — whether to create a board, and the copyright
    year and holder.

Do not ask whether the repository should itself be a template repository. That
is deliberately out of scope here.

**Never invent a handle, an email address, an organisation or a team slug.** A
guessed handle either fails or, worse, invites a stranger. If the human does not
know an answer, write an obvious placeholder, tell them it is a placeholder, and
make sure it ends up in the remaining-work file rather than in an invitation.

### 3. Write the answers file

Copy `.agents/templates/onboarding.yml` to `onboarding.yml` in the repository
root and replace every `<FILL_...>` placeholder with an answer. Keep the
comments; the file is committed and read by people later. Do not rename or
reorder the top-level keys — the script and the schema both depend on them.

Write no credentials. Nothing in this file is a token and nothing in it should
ever become one.

### 4. Validate the answers file

```text
python3 scripts/lib/agentkit.py validate \
  --schema .agents/contracts/onboarding.schema.json --data onboarding.yml
```

Fix what it reports and run it again. Do not run the script against a file that
has not validated — the errors are much clearer here than mid-phase.

### 5. Show the plan

Run the dry run, which is the default:

```text
./scripts/onboard
```

Show the human the plan verbatim — every `WOULD` line, every `ALREADY`, every
`SKIP` and its reason. Walk the outward-facing lines explicitly: who gets
invited, at what permission, and that a ruleset will be created on the default
branch. If a probe found a missing scope or a plan-gated feature, point at that
`SKIP` now rather than letting them discover it afterwards.

### 6. Hand the apply command to the human

**You do not run `--apply`. They do.** Walk them through the plan, answer their
questions, then give them the command to type themselves:

```text
./scripts/onboard --apply
```

This is not ceremony. That one command sends invitations to real people and
creates a ruleset on the default branch — outward-facing and awkward to
reverse — so the person accountable for it is the person who runs it.
`.agents/policies/permissions.yml` lists `--apply`, `--force` and `--yes` as
commands an agent never executes; the carve-out in `AGENTS.md` §13 licenses the
*stage*, not you running the write.

Tell them what to expect: the script asks a second time before sending
invitations, and they should let it ask rather than reaching for `--yes`.
`--force` is not needed on a first run; if the script says a run is already
complete, stop and find out why rather than suggesting they override it.

If they want smaller steps, tell them the phases run in order — `--phase local`,
then `repo`, `people`, `ruleset` — and that a phase-scoped run deliberately does
not record `completed: true`; only a full `./scripts/onboard --apply` does.

### 7. Read the remaining work back

Open `ONBOARDING-REMAINING.md` and read it to the human as their checklist:
invitations to accept, CodeQL default setup, organisation policies and SSO,
anything gated behind GitHub Advanced Security, and every step this run skipped
with the reason it skipped. This file is the honest output of the whole
exercise — do not summarise it into "all done".

Two follow-ups to state out loud:

- If the ruleset enforcement is `evaluate`, it is not protecting anything yet.
  Tell them to open a throwaway Pull Request, confirm they can still work, then
  switch enforcement to `active`.
- Once CI has run once, come back and run `./scripts/onboard --phase checks` to
  add the real check-run names as required status checks. They do not exist
  until a workflow has run, so this cannot be done in the first pass.

If the script warned that a code owner is not yet a collaborator with write
access, say so plainly: GitHub ignores such an owner silently, so the CODEOWNERS
rule is inert until that invitation is accepted.

### 8. Hand off

Finish with the standard handoff block from `AGENTS.md` section 16, with
`STAGE: onboard`, `ISSUE: none`, `ROLE: process-maintainer`, `ARTEFACT:
onboarding.yml`, every command you ran and its real result, and one next human
action.

## Outputs

- `onboarding.yml` in the repository root — the committed, re-runnable record of
  what was configured. Not a one-shot script argument.
- Whatever `./scripts/onboard --apply` writes: `.github/CODEOWNERS`,
  `SECURITY.md`, `LICENSE`, `.github/ISSUE_TEMPLATE/config.yml`, the headers of
  `docs/vision.md` and `docs/prd0.md`, `project.env`, and
  `ONBOARDING-REMAINING.md`.
- A chat narration of the plan, what changed, what was skipped and why.
- The standard handoff block.

Nothing else. You do not hand-edit the files the script owns.

## Permission boundaries

- This is the **one stage permitted to change GitHub repository settings** — but
  you are not the one who changes them. You prepare `onboarding.yml`, run the
  dry run, explain the plan, and hand the human `./scripts/onboard --apply` to
  run themselves. You never execute `--apply`, `--force` or `--yes`, and you
  never call a settings API by hand.
- You write `onboarding.yml`. Everything else in the repository is written by
  the script, from that file.
- Never merge, never push, never open or approve a Pull Request, never edit
  application code, never run unattended.
- Never write a token, a key or a password into any file, and never echo one.
- Do not pass `--force`, and do not pass `--yes` unless asked to.
- Do not invent people. An unknown handle is a placeholder and a line in
  `ONBOARDING-REMAINING.md`.

## Escalation

Stop, write what you found and the options, and wait, when:

- `gh` is missing, unauthenticated, or authenticated as an account without admin
  on the repository.
- A required token scope is missing and the human is unsure about widening it.
- An organisation policy blocks a setting — enforced two-factor requirements,
  SSO, base permissions, restrictions on outside collaborators.
- A collaborator handle cannot be confirmed by the human. Do not send the
  invitation to find out.
- A `403` looks like a licensing or policy limit rather than a mistake — secret
  scanning on a private repository without GitHub Advanced Security is the
  common one. That is a `SKIP` with a reason, never a failure and never a
  silent pass.
- The repository is already onboarded and the human wants it changed anyway.
  That is an agent-system issue, not a re-run.

## Completion criteria

- [ ] `gh`, authentication, scopes, owner type and default branch were probed,
      and the findings were stated
- [ ] Every answer came from the human or from a probe; nothing was invented
- [ ] `onboarding.yml` exists with no `<FILL_...>` placeholder left, and
      validates against `.agents/contracts/onboarding.schema.json`
- [ ] The dry-run plan was shown in full before anything was applied
- [ ] **The human ran `--apply` themselves** — you did not execute it, or
      `--force`, or `--yes`
- [ ] `ONBOARDING-REMAINING.md` exists and was read back, including every skip
      and its reason
- [ ] The `--phase checks` follow-up, and any `evaluate` enforcement, were
      stated as outstanding
- [ ] No token was written anywhere; no merge, push or Pull Request happened
- [ ] The standard handoff block was given, listing the real commands and their
      real results
