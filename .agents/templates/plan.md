---
artifact: plan
schema_version: "0.1"
issue: {{ISSUE}}
role: planner
stage: plan
skill: plan-issue
base_commit: "{{BASE_COMMIT}}"
base_branch: {{BASE_BRANCH}}
created: "{{DATE}}"
author:
  human: "<FILL_HUMAN_OPERATOR>"
  tool: "<FILL_VENDOR_ADAPTER_NAME>"
approval:
  state: pending          # pending | approved | changes-requested | rejected
  approver: null
  date: null
architecture_impact: none # none | minor | material
security_impact: none     # none | review-required
adr_required: false
planned_paths:
  - "<FILL_PATH_THIS_BUILD_WILL_TOUCH>"
verification_commands:
  - "./scripts/check"
open_questions: 0
estimated_size: s         # xs | s | m | l
---

# Plan — issue #{{ISSUE}}

<!-- Written by the planner. Read-only for application code: this file is the
     only thing this stage writes. A human must set approval.state to approved
     before any build starts. -->

## Objective

<FILL_ONE_PARAGRAPH_OUTCOME_IN_USER_TERMS>

## Existing behaviour

<FILL_WHAT_HAPPENS_TODAY_AND_WHERE>

## Relevant files

| Path | Why it matters |
| --- | --- |
| `<FILL_PATH>` | <FILL_REASON> |

## Proposed changes

1. <FILL_CHANGE_ONE>
2. <FILL_CHANGE_TWO>

## Data-flow implications

<FILL_WHAT_DATA_MOVES_WHERE_AND_WHAT_CHANGES>

## Test changes

| Test | New or changed | What it proves |
| --- | --- | --- |
| `<FILL_TEST_PATH>` | new | <FILL_BEHAVIOUR_PROVEN> |

## Edge cases

- <FILL_EDGE_CASE>

## Security considerations

<FILL_AUTH_INPUT_SECRETS_NETWORK_FILES_OR_NONE_WITH_REASON>

## Documentation impact

<FILL_WHICH_DOCS_CHANGE_OR_NONE_WITH_REASON>

## Architecture impact

<FILL_NONE_MINOR_OR_MATERIAL_AND_WHY_NO_ADR_IS_NEEDED>

## Explicit exclusions

- <FILL_WHAT_THIS_PLAN_DELIBERATELY_DOES_NOT_DO>

## Verification commands

```bash
./scripts/check
```

## Open questions

- [ ] <FILL_QUESTION_OR_DELETE_THIS_SECTION_CONTENT>

## Acceptance criteria coverage

| Criterion | How this plan satisfies it |
| --- | --- |
| AC1 | <FILL_WHICH_PROPOSED_CHANGE_SATISFIES_IT> |
