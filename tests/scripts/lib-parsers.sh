#!/usr/bin/env bash
# scripts/lib: the bundled YAML subset parser and JSON Schema validator.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/harness.sh"

describe "bundled parsers"

FIXTURES="$TEMPLATE_ROOT/tests/fixtures"
AGENTKIT=("${PYTHON_BIN:-python3}" "$TEMPLATE_ROOT/scripts/lib/agentkit.py")

it "parses the supported YAML subset"
assert_success "${AGENTKIT[@]}" yaml "$FIXTURES/valid-subset.yml"

it "reads a nested value"
assert_success "${AGENTKIT[@]}" get "$FIXTURES/valid-subset.yml" nested.level_two.level_three
assert_output_contains "deep"

it "reads a value from a list of mappings"
assert_success "${AGENTKIT[@]}" get "$FIXTURES/valid-subset.yml" list_of_maps.1.label
assert_output_contains "Beta"

it "keeps a literal block scalar's newlines"
assert_success "${AGENTKIT[@]}" get "$FIXTURES/valid-subset.yml" literal_block
assert_output_contains "line one"
assert_output_contains "line two"

it "folds a folded block scalar"
assert_success "${AGENTKIT[@]}" get "$FIXTURES/valid-subset.yml" folded_block
assert_output_contains "folded line one folded line two"

it "does not mistake a URL for a mapping"
assert_success "${AGENTKIT[@]}" get "$FIXTURES/valid-subset.yml" url
assert_output_contains "https://example.invalid/path"

it "rejects a duplicate mapping key"
assert_failure "${AGENTKIT[@]}" yaml "$FIXTURES/invalid-duplicate-key.yml"
assert_output_contains "duplicate key"

it "rejects broken indentation"
assert_failure "${AGENTKIT[@]}" yaml "$FIXTURES/invalid-indent.yml"

it "reports the line number of a syntax error"
assert_output_contains "line "

describe "JSON Schema validation"

it "accepts a valid instance"
assert_success "${AGENTKIT[@]}" validate \
  --schema "$FIXTURES/sample.schema.json" --data "$FIXTURES/sample-instance.json"

SANDBOX="$(new_sandbox --no-git)"
cp "$FIXTURES/sample-instance.json" "$SANDBOX/instance.json"
MUTATE=("${PYTHON_BIN:-python3}" -c '
import json, sys
path, key, value = sys.argv[1], sys.argv[2], sys.argv[3]
with open(path) as handle:
    data = json.load(handle)
if value == "__delete__":
    data.pop(key, None)
else:
    data[key] = json.loads(value)
with open(path, "w") as handle:
    json.dump(data, handle)
')

it "rejects a missing required property"
"${MUTATE[@]}" "$SANDBOX/instance.json" verdict __delete__
assert_failure "${AGENTKIT[@]}" validate \
  --schema "$FIXTURES/sample.schema.json" --data "$SANDBOX/instance.json"
assert_output_contains "missing required property"

it "rejects a value outside an enum"
cp "$FIXTURES/sample-instance.json" "$SANDBOX/instance.json"
"${MUTATE[@]}" "$SANDBOX/instance.json" verdict '"MAYBE"'
assert_failure "${AGENTKIT[@]}" validate \
  --schema "$FIXTURES/sample.schema.json" --data "$SANDBOX/instance.json"
assert_output_contains "is not one of"

it "rejects a malformed commit SHA via pattern"
cp "$FIXTURES/sample-instance.json" "$SANDBOX/instance.json"
"${MUTATE[@]}" "$SANDBOX/instance.json" commit '"nope"'
assert_failure "${AGENTKIT[@]}" validate \
  --schema "$FIXTURES/sample.schema.json" --data "$SANDBOX/instance.json"
assert_output_contains "does not match pattern"

it "rejects the wrong type"
cp "$FIXTURES/sample-instance.json" "$SANDBOX/instance.json"
"${MUTATE[@]}" "$SANDBOX/instance.json" issue '"forty-two"'
assert_failure "${AGENTKIT[@]}" validate \
  --schema "$FIXTURES/sample.schema.json" --data "$SANDBOX/instance.json"
assert_output_contains "expected type integer"

it "rejects an unexpected property"
cp "$FIXTURES/sample-instance.json" "$SANDBOX/instance.json"
"${MUTATE[@]}" "$SANDBOX/instance.json" surprise '"hello"'
assert_failure "${AGENTKIT[@]}" validate \
  --schema "$FIXTURES/sample.schema.json" --data "$SANDBOX/instance.json"
assert_output_contains "unexpected property"

it "rejects an invalid nested array item"
cp "$FIXTURES/sample-instance.json" "$SANDBOX/instance.json"
"${MUTATE[@]}" "$SANDBOX/instance.json" checks '[{"command": "x", "result": "maybe"}]'
assert_failure "${AGENTKIT[@]}" validate \
  --schema "$FIXTURES/sample.schema.json" --data "$SANDBOX/instance.json"
assert_output_contains "checks[0].result"

describe "frontmatter and placeholders"

printf -- '---\nname: demo\nvalue: 3\n---\n\n# Body\n' > "$SANDBOX/doc.md"

it "extracts Markdown frontmatter"
assert_success "${AGENTKIT[@]}" frontmatter "$SANDBOX/doc.md"
assert_output_contains '"value": 3'

it "fails on a document with no frontmatter"
printf '# No frontmatter\n' > "$SANDBOX/plain.md"
assert_failure "${AGENTKIT[@]}" frontmatter "$SANDBOX/plain.md"
assert_output_contains "missing YAML frontmatter"

it "fails on unterminated frontmatter"
printf -- '---\nname: demo\n\n# Body\n' > "$SANDBOX/unterminated.md"
assert_failure "${AGENTKIT[@]}" frontmatter "$SANDBOX/unterminated.md"

it "detects unresolved placeholders"
printf -- '# Title\n\nOwner: <FILL_OWNER>\n' > "$SANDBOX/placeholder.md"
assert_failure "${AGENTKIT[@]}" placeholders "$SANDBOX/placeholder.md"
assert_output_contains "FILL_OWNER"

it "accepts a document with no placeholders"
printf -- '# Title\n\nOwner: a-real-person\n' > "$SANDBOX/clean.md"
assert_success "${AGENTKIT[@]}" placeholders "$SANDBOX/clean.md"

it "checks required Markdown sections"
printf -- '# Doc\n\n## Purpose\nx\n' > "$SANDBOX/sections.md"
assert_success "${AGENTKIT[@]}" sections "$SANDBOX/sections.md" --section Purpose
assert_failure "${AGENTKIT[@]}" sections "$SANDBOX/sections.md" --section Escalation

finish
