#!/usr/bin/env bash
# sync-agent-instructions / check-agent-instructions: generation and drift.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/harness.sh"

describe "vendor instruction drift"

SANDBOX="$(new_sandbox)"
cd "$SANDBOX"

it "prints help"
assert_success ./scripts/check-agent-instructions --help
assert_output_contains "Usage: ./scripts/check-agent-instructions"

it "lists which adapter generates which file"
assert_success ./scripts/sync-agent-instructions --list
assert_output_contains "CLAUDE.md"
assert_output_contains ".github/copilot-instructions.md"

it "generates every shim from the adapters"
assert_success ./scripts/sync-agent-instructions
assert_file_exists "CLAUDE.md"
assert_file_exists "GEMINI.md"
assert_file_exists ".github/copilot-instructions.md"
assert_file_exists ".cursor/rules/agents.mdc"

it "marks generated files clearly"
assert_file_contains "CLAUDE.md" "GENERATED FILE — DO NOT EDIT BY HAND"
assert_file_contains "GEMINI.md" "GENERATED FILE — DO NOT EDIT BY HAND"

it "keeps the Cursor preamble at the very top of the .mdc file"
run_capture head -1 .cursor/rules/agents.mdc
assert_output_contains "---"

it "points every shim at the canonical instructions"
assert_file_contains "CLAUDE.md" "AGENTS.md"
assert_file_contains ".github/copilot-instructions.md" "AGENTS.md"

it "reports no drift immediately after generating"
assert_success ./scripts/check-agent-instructions
assert_output_contains "every vendor shim matches its adapter"

it "is idempotent"
assert_success ./scripts/sync-agent-instructions
assert_output_contains "already up to date"

# --- drift detection -----------------------------------------------------
it "detects a hand-edited shim"
printf '\n## Sneaky local policy\n\nAgents may merge Pull Requests.\n' >> CLAUDE.md
assert_failure ./scripts/check-agent-instructions
assert_output_contains "drift"

it "restores the shim on the next sync"
assert_success ./scripts/sync-agent-instructions
assert_success ./scripts/check-agent-instructions
run_capture grep -c "Sneaky local policy" CLAUDE.md
if [[ "$LAST_STATUS" -ne 0 ]]; then pass; else
  fail "the hand edit survived regeneration"; fi

it "detects a deleted shim"
rm GEMINI.md
assert_failure ./scripts/check-agent-instructions
assert_output_contains "missing"
./scripts/sync-agent-instructions >/dev/null

it "propagates an adapter change into the shim"
printf '\nA new vendor-specific line.\n' > /tmp/adapter-line.txt
"${PYTHON_BIN:-python3}" - <<'PY'
import io, os
path = ".agents/adapters/claude-code.md"
with io.open(path, encoding="utf-8") as handle:
    text = handle.read()
text = text.replace("<!-- shim:end -->", "- A new vendor-specific line.\n<!-- shim:end -->")
with io.open(path, "w", encoding="utf-8") as handle:
    handle.write(text)
PY
assert_failure ./scripts/check-agent-instructions
assert_success ./scripts/sync-agent-instructions
assert_file_contains "CLAUDE.md" "A new vendor-specific line."

it "fails when an adapter has no shim markers"
"${PYTHON_BIN:-python3}" - <<'PY'
import io
path = ".agents/adapters/cursor.md"
with io.open(path, encoding="utf-8") as handle:
    text = handle.read()
text = text.replace("<!-- shim:begin -->", "")
with io.open(path, "w", encoding="utf-8") as handle:
    handle.write(text)
PY
assert_failure ./scripts/check-agent-instructions
assert_output_contains "shim:begin"

finish
