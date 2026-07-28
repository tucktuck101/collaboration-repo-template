# Security policy

## Reporting a vulnerability

> **Adopters: replace the placeholders below before publishing this
> repository.**

- **Preferred:** open a private advisory —
  `https://github.com/<OWNER-PLACEHOLDER>/<REPO-PLACEHOLDER>/security/advisories/new`
  (enable *Private vulnerability reporting* in Settings → Code security first).
- **Alternative:** email `<SECURITY-CONTACT-PLACEHOLDER>`.

**Do not open a public issue for a vulnerability**, and do not include working
exploit code in the first report.

Please include: what you found, where, how to reproduce it, the impact you
believe it has, and any suggested remediation.

| Stage | Target |
| --- | --- |
| Acknowledgement | `<N>` working days |
| Initial assessment | `<N>` working days |
| Fix or mitigation plan | `<N>` working days, depending on severity |

We will credit reporters who want it. We ask for reasonable time to fix before
public disclosure.

### Supported versions

| Version | Supported |
| --- | --- |
| `main` | Yes |
| Older tags | `<state your policy>` |

## Secret handling

**Never commit a secret.** Not in code, not in a test fixture, not in a work
artefact, not in an issue or a Pull Request comment, not "temporarily".

- Secrets live in your own environment, in a local `.env` (git-ignored), or in
  GitHub Actions secrets. Nowhere else.
- `.gitignore` covers `.env`, `*.pem`, `*.key` and `secrets.*`. Do not force-add
  past it.
- `./scripts/pr-ready` runs Gitleaks when it is installed, and
  `.github/workflows/security.yml` scans on every push and weekly. Neither is a
  substitute for not committing the secret.
- **If a secret is committed: rotate it first.** Removing it from history does
  not un-leak it — assume anything pushed is compromised. Rotate, then clean
  history, then tell the team.
- Never paste a secret into an agent session. Assume anything in a prompt may
  be transmitted to the vendor and retained.

## Agent permission principles

1. **Least privilege per stage.** Planning and verification run read-only.
   Building runs write-scoped to one worktree and the task's allowed paths.
2. **No merge rights.** Agents never merge, approve, or dismiss a review. This
   is enforced by branch protection, not only by instructions.
3. **No settings access.** Repository settings, rulesets, secrets, and
   collaborators are changed by humans, through the UI.
4. **Approval before side effects.** Installing packages, reaching the network
   beyond documented registries and documentation, or running anything with
   external effects requires a human decision.
5. **Isolation by construction.** One writer per branch, enforced by Git; a
   detached verify worktree cannot advance a branch even if asked to.
6. **Instructions are not a sandbox.** `.agents/policies/permissions.yml`
   describes what an agent *should* do. Configure your vendor's own sandbox and
   approval settings to constrain what it *can* do, and rely on branch
   protection for the rest.
7. **Least-privilege tokens.** If you give an agent a GitHub token, scope it to
   the repository and to the minimum permissions; never a classic token with
   `repo` plus `workflow` plus `admin`.

## GitHub Actions security

The workflows here follow these rules; keep them if you add more.

- **Explicit, minimal `permissions:`** on every workflow — `contents: read` by
  default, escalated per job only where genuinely needed (the labeler needs
  `pull-requests: write` and nothing else).
- **No `pull_request_target`.** It combines a writable token and repository
  secrets with untrusted code. `workflow-security.yml` fails the build if it
  appears.
- **No untrusted interpolation into shell.** Never
  `run: echo ${{ github.event.pull_request.title }}`; pass values through
  `env:` and quote them. This is checked automatically.
- **No secrets exposed to fork Pull Requests.** Fork runs get a read-only
  token; jobs that need write are skipped rather than made to work.
- **Pin third-party actions to a full commit SHA.** The template ships tag
  references (`@v4`) for readability and flags them; pin before production use.
  See `docs/github-setup.md`.
- **Never auto-merge.** No workflow in this template merges anything, and none
  should.
- **Workflows call scripts.** Logic lives in `scripts/`, so a CI failure is
  reproducible locally and reviewable as ordinary code.
- **Workflow changes are agent-system changes** — separate issue, separate
  Pull Request, CODEOWNERS review.

## Running code that an agent generated

Treat generated code as untrusted until you have read it.

- **Read the diff before you run it.** Especially install scripts, `postinstall`
  hooks, build configuration, and anything that touches the network or the
  filesystem outside the repository.
- **Check every new dependency by hand:** does it exist, is it the package you
  meant, who maintains it, when was it last released, what does it pull in?
  Hallucinated and typosquatted package names are a real attack path.
- **Run unfamiliar code in a container or a throwaway environment** — not in
  your main shell with your credentials loaded.
- **Watch for**: base64 or hex blobs decoded and executed, `curl | sh`,
  requests to unfamiliar hosts, writes outside the repository, disabled TLS
  verification, weakened checks, and anything that reads environment variables
  it has no business reading.
- **Never run a generated script against production data**, a live database or
  a real account.
- **Do not let an agent "fix" a failing security check** by suppressing it. A
  suppressed check is a finding in its own right.

## Security review

Any change touching authentication, authorisation, user input, file handling,
network access, secrets, workflows, dependencies or sensitive data gets a
focused review — `.agents/skills/security-review/SKILL.md` — and a human
reviewer with security context, before merge.
