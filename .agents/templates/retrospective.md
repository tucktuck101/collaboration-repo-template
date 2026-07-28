---
artifact: retrospective
schema_version: "0.1"
issue: {{ISSUE}}
stage: retrospective
role: human
skill: retrospective
created: "{{DATE}}"
author:
  human: "<FILL_HUMAN_OPERATOR>"
  tool: "<FILL_VENDOR_ADAPTER_NAME_OR_NONE>"
base_commit: "{{BASE_COMMIT}}"
result_commit: "NONE"
outcome: COMPLETE         # COMPLETE | PARTIAL | BLOCKED
artefacts:
  - work/ISSUE-{{ISSUE}}/plan.md
  - work/ISSUE-{{ISSUE}}/build-handoff.md
  - work/ISSUE-{{ISSUE}}/verification.md
human_interventions: 0
rework_cycles: 0
improvement:
  target: none            # skill | script | template | instruction | workflow | policy | none
  path: "<FILL_PATH_TO_CHANGE>"
  summary: "<FILL_ONE_SENTENCE_SPECIFIC_IMPROVEMENT>"
  issue: null
---

# Retrospective — issue #{{ISSUE}}

<!-- Short and specific. The output that matters is the single proposed
     improvement at the end, and the file it should change. -->

## What worked

- <FILL_SOMETHING_TO_KEEP_DOING>

## What caused rework

- <FILL_WHAT_HAD_TO_BE_REDONE_AND_WHY>

## Missing context

<!-- What did an agent need to know that no artefact told it? -->

- <FILL_MISSING_CONTEXT>

## Planning weaknesses

- <FILL_WHAT_THE_PLAN_GOT_WRONG_OR_LEFT_OUT>

## Build misunderstandings

- <FILL_WHERE_THE_BUILDER_MISREAD_THE_PLAN_OR_THE_CODE>

## What verification caught

- <FILL_FINDINGS_THAT_MATTERED_AND_WHAT_IT_MISSED>

## Human interventions

| When | Why the human had to step in | Could an artefact have prevented it? |
| --- | --- | --- |
| <FILL_STAGE> | <FILL_REASON> | <FILL_YES_WITH_WHICH_ARTEFACT_OR_NO> |

## Proposed improvement

<!-- Exactly one, specific enough to implement. Vague resolutions such as
     "communicate better" are not improvements. -->

**Change:** <FILL_SPECIFIC_CHANGE>

**Where:** `<FILL_SKILL_SCRIPT_TEMPLATE_OR_INSTRUCTION_PATH>`

**Why it will help:** <FILL_EVIDENCE_FROM_THIS_ISSUE>

**Next step:** open an agent-system issue (`type:agent-system`) if this changes
`AGENTS.md`, `.agents/**`, `.github/**` or `scripts/**`.
