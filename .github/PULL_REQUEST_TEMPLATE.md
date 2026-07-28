<!--
  A human owns this Pull Request. Agent output that reaches this diff has been
  read, understood and vouched for by that human. If you cannot explain a line
  of it, do not open the Pull Request yet.
-->

## Linked issue

Closes #<!-- issue number -->

**Human owner:** @<!-- handle of the person accountable for this change -->

## User-visible outcome

<!-- What can someone do now that they could not do before, or what stopped
     being broken? One short paragraph, in user terms, not implementation terms. -->

## Implementation summary

<!-- What you changed and why this shape. Three to six bullets is usually right. -->

-

## Agent-assisted stages

<!-- Every stage where an agent was used. "Tool or vendor" is the adapter name
     (claude-code, codex, gemini-cli, github-copilot, cursor) or "none".
     Do not record model names. Artefact is the file the stage produced. -->

| Stage | Human operator | Tool or vendor | Artefact |
| --- | --- | --- | --- |
| Refine | @ | | issue body |
| Plan | @ | | `work/ISSUE-<n>/plan.md` |
| Build | @ | | `work/ISSUE-<n>/build-handoff.md` |
| Verify | @ | | `work/ISSUE-<n>/verification.md` |
| Address review | @ | | findings table below |

**Verification independence:** the verify stage ran in a fresh context and
used <!-- the same / a different --> vendor than the build stage.

## Verification checklist

- [ ] The plan was approved by a human **before** building started
- [ ] Every acceptance criterion is met and demonstrated
- [ ] Tests cover the changed behaviour, and fail without the change
- [ ] `./scripts/check` passes locally
- [ ] `./scripts/check-scope --issue <n>` passes — no out-of-scope files
- [ ] `./scripts/pr-ready --issue <n>` reports READY or READY_WITH_WARNINGS
- [ ] An independent verification exists with verdict `PASS` or
      `PASS_WITH_FOLLOW_UP`, against the current head commit
- [ ] Documentation is updated; an ADR is filed if the change is material
- [ ] No secrets, credentials or personal data are in the diff
- [ ] This Pull Request contains **either** product changes **or**
      agent-system changes, not both

**Verified result commit:** `<!-- 40-character SHA from verification.md -->`

## Plan deviations

<!-- Every difference between the approved plan and this diff, with the reason.
     "None" is fine if it is true. -->

| Deviation | Why | Recorded in handoff |
| --- | --- | --- |

## Review findings addressed

<!-- Only if this Pull Request responds to review or verification findings. -->

| ID | Outcome | Evidence or rationale |
| --- | --- | --- |
|    | RESOLVED / PARTIALLY_RESOLVED / NOT_CHANGED_WITH_RATIONALE / NEEDS_DECISION / OUT_OF_SCOPE | |

## Risks

<!-- What could this break, who would notice first, and how would we roll back? -->

-

## Follow-up work

<!-- Issues filed for anything deliberately left undone. Link them; do not
     leave them as prose. -->

- [ ] #

## Why this implementation, and what else was considered

<!-- Written by the human owner, in their own words. Name one alternative you
     considered and say why you rejected it. This section is how the team knows
     the change is understood rather than merely generated. -->

**Chosen approach:**

**Alternative considered, and why not:**

---

<!-- Reviewers: a human approves, and a human merges. Agents do neither. -->
