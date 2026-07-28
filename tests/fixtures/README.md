# Test fixtures

Small, static inputs for the script tests. Anything that depends on a commit
SHA or on the sandbox path is generated at run time by the helpers in
`tests/lib/harness.sh` (`fill_task`, `fill_plan`, `fill_handoff`,
`fill_verification`) rather than stored here.

| File | Used by | Purpose |
| --- | --- | --- |
| `valid-subset.yml` | `lib-parsers.sh` | Every YAML construct the bundled parser must support |
| `invalid-duplicate-key.yml` | `lib-parsers.sh` | Duplicate mapping key — must be rejected |
| `invalid-indent.yml` | `lib-parsers.sh` | Broken indentation — must be rejected |
| `sample-instance.json` | `lib-parsers.sh` | Valid instance for the schema test |
| `sample.schema.json` | `lib-parsers.sh` | Exercises the JSON Schema keywords the contracts use |

Fixtures are read-only. A test that needs to modify one copies it into its
sandbox first.
