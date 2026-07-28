---
name: security-review
description: Use when a change touches authentication, authorisation, user input, file handling, network access, secrets, CI workflows, dependencies or sensitive data. Produces a focused security assessment with severity-rated findings. Reports; does not fix.
role: verifier
stage: security-review
artifact: security section of work/ISSUE-<n>/verification.md, or a standalone report
---

# Skill — security-review

## Purpose

Find the security problems in a specific change, before it merges, without
turning every review into a full audit.

## When to use

Any of these is true of the change:

- authentication, authorisation, sessions or access control
- user input, parsing, deserialisation, templating or database queries
- file paths, uploads, downloads, archives or temporary files
- outbound network calls, webhooks or callbacks
- secrets, tokens, keys, credentials or configuration for them
- GitHub Actions workflows, permissions or third-party actions
- dependencies added, upgraded or replaced
- personal, financial or otherwise sensitive data
- cryptography of any kind

## When not to use

- As a general code review — that is `verify-change`.
- As a substitute for a specialist review of a genuinely high-risk system.
- To fix findings. Report them; `address-review` fixes them.

## Inputs

| Input | Required | Notes |
| --- | --- | --- |
| Issue number and result commit | yes | The exact change under review |
| The diff | yes | `git diff <base>..<result>` |
| Threat context | no | Who the untrusted party is, and what they want |

## Required reading order

1. `AGENTS.md`
2. `SECURITY.md`
3. The issue and `work/ISSUE-<n>/plan.md`
4. This skill
5. The diff, then the changed files in full
6. `.github/workflows/**` if any workflow changed

## Procedure

1. Establish the trust boundary: which inputs come from an untrusted party, and
   what the change lets them influence.
2. Walk the checklist that applies:

   **Input handling** — validation at the boundary; length and type limits;
   injection into SQL, shell, HTML, templates, logs or file paths; path
   traversal; deserialisation of untrusted data; XML and archive expansion.

   **AuthN / AuthZ** — is every new endpoint or action authorised, not just
   authenticated? Are object-level permissions checked, not just route-level?
   Any way to reach it unauthenticated? Session, token lifetime and revocation.

   **Secrets** — nothing hard-coded, nothing logged, nothing in error messages
   or test fixtures; the right store is used; rotation is possible.

   **Data** — what personal or sensitive data is stored, logged or sent
   outward, and was that intended? Encryption in transit. Retention.

   **Dependencies** — new packages: what do they do, who maintains them, what
   licence, what transitive additions, do they run install scripts?

   **CI and supply chain** — workflow `permissions` least-privilege; no secrets
   exposed to `pull_request_target` or untrusted forks; third-party actions
   pinned; no untrusted input interpolated into `run:` blocks.

   **Errors and logging** — no stack traces or internal detail to users; no
   secrets or personal data in logs; failures close rather than open.

3. Run the available tooling and record what actually ran:
   ```bash
   ./scripts/check
   gitleaks detect --no-banner    # if installed
   ```
4. For each finding, record location, severity (`critical` / `high` /
   `medium` / `low` / `informational`), a concrete exploitation or impact
   scenario, and a suggested remediation.
5. Do not report generic advice as a finding. "Consider input validation" with
   no location is noise; "line 42 passes `req.query.path` to `readFile` without
   normalisation" is a finding.
6. State explicitly what you did **not** review, and why.

## Outputs

- The security section of `work/ISSUE-<n>/verification.md`, or a standalone
  report in the same shape
- Findings with severity, location, impact and remediation
- Tooling actually run, and its results
- Scope not covered

## Permission boundaries

- Read-only. Do not fix code, and do not "quietly harden" anything.
- Never exfiltrate, print or commit a secret you discover. Report its
  existence and location, and tell a human to rotate it.
- Do not run exploitation attempts against live systems, only against local
  code and test data.
- Do not add security dependencies or scanners as part of this review.

## Escalation

Escalate to a human **immediately**, before finishing the review, if you find:

- a committed live credential
- an authentication or authorisation bypass
- personal data being sent somewhere unexpected
- a workflow that exposes secrets to untrusted Pull Requests

## Completion criteria

- [ ] Trust boundary stated
- [ ] Every applicable checklist area assessed, including "no issues, because…"
- [ ] Findings have location, severity, impact and remediation
- [ ] Tooling run is recorded honestly, including what could not run
- [ ] Out-of-scope areas named
- [ ] Nothing was changed, and no secret was reproduced in the report
