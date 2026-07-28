---
artifact: build-handoff
schema_version: "0.1"
issue: {{ISSUE}}
role: builder
stage: build
skill: build-issue
base_commit: "{{BASE_COMMIT}}"
result_commit: "<FILL_RESULT_COMMIT_SHA>"
branch: {{BRANCH}}
created: "{{DATE}}"
author:
  human: "<FILL_HUMAN_OPERATOR>"
  tool: "<FILL_VENDOR_ADAPTER_NAME>"
outcome: COMPLETE         # COMPLETE | PARTIAL | BLOCKED
plan_followed: true
deviations: 0
files_changed: 0
tests_changed: 0
dependencies_added: []
known_limitations: 0
needs_security_review: false
checks:
  - command: "./scripts/check"
    result: not-run       # pass | fail | skipped | not-run
needs_reviewer_attention: []
---

# Build handoff — issue #{{ISSUE}}

<!-- Written by the builder at the end of the build stage. Record what
     actually happened, not what was supposed to happen. A check you did not
     run is `not-run`; a check that failed is `fail`. -->

## Outcome

<FILL_ONE_PARAGRAPH_WHAT_WAS_DELIVERED>

## Base and result commits

- Base commit: `{{BASE_COMMIT}}`
- Result commit: `<FILL_RESULT_COMMIT_SHA>`
- Branch: `{{BRANCH}}`

## Files changed

| Path | Change | Why |
| --- | --- | --- |
| `<FILL_PATH>` | added / modified / deleted | <FILL_REASON> |

## Tests added or changed

| Test | New or changed | What it proves |
| --- | --- | --- |
| `<FILL_TEST_PATH>` | new | <FILL_BEHAVIOUR_PROVEN> |

## Commands executed and results

```text
<FILL_COMMAND>            -> <FILL_RESULT>
```

## Plan deviations

<!-- Every difference from the approved plan, with the reason. "None." is a
     valid answer, but only if it is true. -->

1. <FILL_DEVIATION_AND_REASON_OR_NONE>

## Assumptions

- <FILL_ASSUMPTION_MADE_WHERE_THE_PLAN_WAS_SILENT>

## Known limitations

- <FILL_WHAT_IS_NOT_HANDLED_YET>

## Areas requiring reviewer attention

- <FILL_WHERE_A_HUMAN_SHOULD_LOOK_HARDEST_AND_WHY>

## Acceptance criteria self-assessment

<!-- The verifier will assess these independently. This is your claim, not
     the evidence. -->

| Criterion | Claim | Evidence |
| --- | --- | --- |
| AC1 | met / not met | <FILL_COMMAND_OR_FILE_AND_LINE> |
