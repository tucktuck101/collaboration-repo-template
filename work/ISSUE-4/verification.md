---
artifact: verification
schema_version: "0.1"
issue: 4
role: verifier
stage: verify
skill: verify-change
base_commit: "009607cdca9d22c9514d18b18abe6f1a9edd5345"
result_commit: "<FILL_RESULT_COMMIT_SHA>"
branch: issue/4-issue-4
created: "2026-07-28"
author:
  human: "<FILL_HUMAN_OPERATOR>"
  tool: "<FILL_VENDOR_ADAPTER_NAME>"
verdict: BLOCKED          # PASS | PASS_WITH_FOLLOW_UP | CHANGES_REQUIRED | BLOCKED
independence:
  fresh_context: true
  same_vendor_as_build: unknown   # true | false | unknown
  read_build_transcript: false
acceptance_criteria:
  total: 0
  met: 0
  not_met: 0
  not_assessable: 0
findings:
  blocking: 0
  major: 0
  minor: 0
  nit: 0
checks:
  - command: "./scripts/check"
    result: not-run       # pass | fail | skipped | not-run
security_reviewed: false
accessibility_reviewed: not-applicable
follow_up_issues: []
---

# Verification — issue #4

<!-- Written by an independent verifier in a fresh context, ideally with a
     different vendor than the build. Read-only: do not fix the code. Report
     what you find; a separate address-review pass fixes it. -->

## Scope of this verification

- Base commit: `009607cdca9d22c9514d18b18abe6f1a9edd5345`
- Result commit: `<FILL_RESULT_COMMIT_SHA>`
- Diff reviewed: `git diff 009607cdca9d22c9514d18b18abe6f1a9edd5345..<FILL_RESULT_COMMIT_SHA>`
- Commands run independently: see the frontmatter `checks` list

## Acceptance-criteria matrix

| Criterion | Verdict | Evidence |
| --- | --- | --- |
| AC1 | met / not met / not assessable | <FILL_COMMAND_OUTPUT_OR_FILE_AND_LINE> |

## Plan conformance

<FILL_DID_THE_BUILD_FOLLOW_THE_APPROVED_PLAN_AND_ARE_DEVIATIONS_JUSTIFIED>

## Functional correctness

<FILL_DOES_IT_DO_THE_RIGHT_THING_INCLUDING_EDGE_CASES>

## Test quality

<FILL_DO_THE_TESTS_ACTUALLY_FAIL_WHEN_THE_BEHAVIOUR_BREAKS>

## Regression risk

<FILL_WHAT_ELSE_COULD_THIS_BREAK_AND_WAS_IT_CHECKED>

## Security

<FILL_AUTH_INPUT_SECRETS_NETWORK_FILES_DEPENDENCIES_OR_NONE_WITH_REASON>

## Accessibility

<FILL_ASSESSMENT_OR_NOT_APPLICABLE_WITH_REASON>

## Maintainability

<FILL_WILL_THE_NEXT_PERSON_UNDERSTAND_THIS>

## Documentation

<FILL_IS_THE_DOCUMENTATION_CORRECT_AND_SUFFICIENT>

## Unnecessary changes

<FILL_ANYTHING_IN_THE_DIFF_THAT_THE_ISSUE_DID_NOT_REQUIRE>

## Findings

| ID | Severity | Location | Finding | Suggested resolution |
| --- | --- | --- | --- | --- |
| F1 | blocking / major / minor / nit | `<FILL_FILE_AND_LINE>` | <FILL_WHAT_IS_WRONG> | <FILL_WHAT_WOULD_RESOLVE_IT> |

## Verdict

**<FILL_PASS_OR_PASS_WITH_FOLLOW_UP_OR_CHANGES_REQUIRED_OR_BLOCKED>**

<FILL_ONE_PARAGRAPH_JUSTIFICATION>

## Follow-up work proposed

- <FILL_FOLLOW_UP_OR_NONE>
