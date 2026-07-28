# Context management policy

Context is a budget and a boundary. This policy exists because most bad agent
output in a multi-stage workflow comes from one of two failures: too much
irrelevant context, or context leaking between stages that were meant to be
independent.

## One stage, one context

Start a new session for every stage. Do not plan and build in the same
context; do not build and verify in the same context, ever.

| Stage | Fresh context | May read the previous stage's artefact |
| --- | --- | --- |
| plan | required | task.yml, issue |
| build | required | plan.md (approved) |
| verify | **required, and independent** | plan.md, build-handoff.md as claims to test |
| address-review | required | verification.md, plan.md |
| integrate | required | verification.md per branch |
| retrospective | required | all artefacts for the issue |

The verifier must not receive the builder's transcript, reasoning or chat
history. It receives the diff, the artefacts and the repository. If it inherits
the builder's assumptions, verification is theatre.

## What to load

Use `./scripts/context-pack --issue <n> --role <role>`. It prints:

- required files, in reading order
- optional files, if the task needs them
- excluded paths — vendor caches, lock files, `.worktrees/`, other issues' work
- the current base commit and the selected role and skill
- any missing required artefact

It deliberately does **not** concatenate the repository into a prompt. Read the
listed files with your own tools, so the vendor's own retrieval and caching
work normally.

## Rules of thumb

- Prefer the diff over the file; prefer the file over the directory; prefer the
  directory over the repository.
- Read the whole of a `SKILL.md`. Skim source files.
- If a file is over a few hundred lines and only one function matters, read the
  function.
- Never read `.env`, credentials, or anything under `.gitignore`.
- Never read another issue's `work/ISSUE-*/` unless the task names it as a
  dependency.
- Do not paste large outputs back into the conversation; summarise them and
  keep the artefact as the record.

## When context runs low mid-stage

1. Write what you have into the stage artefact — a partial plan with open
   questions beats a lost session.
2. Record the base commit and what remains.
3. Hand back with `OUTCOME: PARTIAL` and a clear `NEXT`.
4. Resume in a fresh session by reading the artefact, not by compacting.

Compaction inside a stage is acceptable if you re-read the plan and the task
afterwards. Compaction *across* stages is not — it is how a verifier ends up
agreeing with the builder it was meant to check.

## Long-running work

Large work is decomposed, not held in one enormous context. If an issue needs
more than roughly one focused session per stage, use `decompose-work` and split
it. That is a planning signal, not a context-window problem.
