# `work/` — per-issue artefacts

This directory is the handoff protocol. Each stage writes a file here; the next
stage reads it in a fresh context; humans review both.

```text
work/
├── README.md
├── ISSUE-42/
│   ├── task.yml            # the issue, machine-readable  (human)
│   ├── plan.md             # the approved approach        (planner)
│   ├── build-handoff.md    # what was actually built      (builder)
│   ├── verification.md     # independent assessment       (verifier)
│   └── retrospective.md    # one improvement to the system (optional)
└── integration/
    └── 2026-03-14-export-and-storage-notes.md   # integrator
```

## Creating a directory

```bash
./scripts/task-create --issue 42          # scaffolds from .agents/templates/
./scripts/task-validate --issue 42        # schemas, sections, placeholders, SHAs
```

`task-create` refuses to overwrite existing artefacts unless you pass `--force`,
because these files are a record.

## Rules

- One directory per issue, named `ISSUE-<number>` exactly.
- Artefacts are **committed** on the issue branch. They are reviewed with the
  code, in the same Pull Request.
- Every artefact records the commit SHAs it was written against. That is what
  makes verification checkable rather than a matter of trust.
- Artefacts are append-mostly. Correct a mistake, but do not rewrite history to
  make a stage look cleaner than it was; the retrospective depends on the truth.
- An agent writes only its own stage's artefact. A verifier never edits a plan.
- Do not store transcripts, prompts, chat logs, screenshots or scratch output
  here. Keep it to the five artefacts and integration notes.
- Do not put secrets, credentials or personal data here — this directory is
  committed and, in a public repository, world-readable.

## Why files rather than a database

A file in the repository is diffable, reviewable in a Pull Request, versioned
with the code it describes, readable by every vendor's agent without an
integration, and still readable in five years. A run database would be none of
those things, and would need a service to keep alive.

## Retention

Artefacts stay with the branch and merge with it. If a project accumulates too
many, archive them by date in a single agent-system change rather than deleting
them ad hoc — the retrospectives lose their evidence otherwise.

Generated context manifests (`work/**/context/`) are git-ignored; they are
derived data, regenerate them with `./scripts/context-pack`.
