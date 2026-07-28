# AI usage policy

How coding agents may be used in this repository, and what stays true no matter
which tool you use.

> The short version: **use whatever agent you like, for any stage, and own the
> result as if you had typed it.**

## Acceptable use

Encouraged, at any stage:

- Orienting in unfamiliar code, and summarising it
- Refining an issue into observable acceptance criteria
- Decomposing large work into reviewable issues
- Researching options and drafting a recommendation
- Writing an implementation plan for a human to approve
- Implementing an approved plan, with tests
- Independently verifying a specific commit
- Drafting documentation, ADRs and retrospectives
- Reviewing for security, accessibility and maintainability

Not acceptable:

- Merging, approving, or dismissing a review — a human does those
- Changing acceptance criteria, scope or architecture without a human decision
- Accepting an ADR (an agent may only propose one)
- Verifying a change in the same context that built it, and calling it
  independent
- Committing anything you have not read
- Disabling or weakening a test, lint rule or security check to get a pass
- Sending repository contents to a service the team has not agreed to use
- Producing content that is presented as a human's own unaided work where that
  matters (see *Courses and assessment*)

## Human accountability

**Every merged change has one accountable human**, named in the issue and the
Pull Request. That person:

- reviewed every line, including the parts the agent was confident about
- can explain what it does, why this approach, and what else was considered
- is answerable for defects, security problems and regressions in it

"The agent wrote it" explains nothing and excuses nothing. If you cannot
explain a change, do not open the Pull Request. If you cannot explain it during
review, it does not merge.

Agent output is a **draft**. Review is not a formality applied to it; review is
what turns it into your work.

## Disclosure

Disclosure is per stage, not per repository, and it is recorded where reviewers
will see it: the agent-assisted stage table in every Pull Request.

| Stage | Human operator | Tool or vendor | Artefact |
| --- | --- | --- | --- |
| Plan | @handle | an adapter name, or `none` | `work/ISSUE-<n>/plan.md` |

Rules:

- Record the **vendor**, using the adapter name (`claude-code`, `codex`,
  `gemini-cli`, `github-copilot`, `cursor`) — not a model identifier. Model
  names date immediately and the workflow must not depend on one.
- Record `none` for stages you did by hand. That is useful information.
- Say whether the verify stage used a different vendor than the build. This is
  the one disclosure that changes how much weight a reviewer gives the review.
- Do not label commits, branches or issues by vendor. Provenance belongs in the
  Pull Request, written by a human.

## Never share with an agent

- Credentials, tokens, API keys, private keys, connection strings
- Production data, personal data, or anything under an NDA
- Another person's private communications
- Anything from a repository you do not have permission to share

Assume anything in a prompt may be transmitted to the vendor, logged, and
retained. Check your organisation's agreement with the vendor before sending
anything you would not put in a public issue.

## Transcripts

**We do not store agent transcripts in this repository.** The record is the
artefacts and the Git history:

- `plan.md`, `build-handoff.md`, `verification.md`, `retrospective.md`
- commits, Pull Request review comments, and the stage table

Reasons: transcripts are large and unreviewable; they frequently contain
pasted context that should not be committed; and a verifier who reads the
builder's transcript inherits the builder's assumptions, which destroys the
independence the process depends on.

If a transcript matters — an unusual failure, an assessment requirement — keep
it **outside the repository**, and summarise the relevant part in the artefact.
If your course or organisation requires transcripts, store them where that
policy says, not here.

## Verification requirements

1. Verification is a **separate stage**, in a **fresh context**, at a **named
   commit**.
2. It should use a **different vendor or model** than the build where the team
   has one available. Two people with two tools is the ideal case; one person
   with two tools is the normal case.
3. The verifier does not fix code, and does not read the builder's transcript.
4. The verification records which checks it actually ran. A check that was not
   run is recorded as `not-run`, never as a pass.
5. Verification goes stale when the branch head moves —
   `./scripts/check-verification-freshness` enforces this.
6. A vendor's built-in review feature (Copilot review, Cursor's reviewer, and
   similar) is an **assist**, not the independent verification stage. Record it
   in the stage table as an assist.

## Vendor neutrality

No part of the core workflow may require a particular vendor or model.

- `AGENTS.md`, the roles, the skills, the scripts and the workflows must not
  name a vendor or a model.
- Vendor-specific guidance lives only in `.agents/adapters/` and the generated
  shims, and only where it is genuinely vendor-specific.
- Your personal stage-to-tool mapping lives in the git-ignored
  `.agents/local-bindings.yml`, described by capability, not by model name.
- Adding a vendor is a small agent-system change; removing one costs nothing.

## Cost and resource use

- Do not invoke a paid agent automatically from CI. No workflow here does.
- Prefer the narrow context pack over reading the whole repository — it is
  cheaper and produces better results.
- Long-running or expensive runs are a human's decision, not an agent's.

## Courses and assessment

If this repository is used for coursework or is otherwise assessed:

1. **Read your institution's rules first.** They override this file. Some
   courses forbid agent assistance entirely; some require declaration; some are
   indifferent.
2. **Declare honestly.** The stage table is designed to be exactly what an
   assessor needs: which stages were agent-assisted, by whom, with which tool.
   Do not under-report, and do not attribute your own work to a tool either.
3. **Be able to explain your work in person.** The definition of done already
   requires this. It is also the only defence against a plagiarism concern that
   actually works.
4. **Keep the artefacts.** `work/ISSUE-<n>/` is a stronger evidence trail than
   a chat log: it shows what was planned, what was built, what an independent
   pass found, and who approved what.
5. If your course requires transcripts or a different disclosure format,
   follow it — and note the deviation from this file in your repository's
   README so the difference is deliberate and visible.
