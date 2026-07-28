#!/usr/bin/env bash
# validate-agent-config: manifest integrity, workflow audit, local bindings.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/harness.sh"

describe "validate-agent-config"

SANDBOX="$(new_sandbox)"
cd "$SANDBOX"
# The sandbox has only the generated Copilot shim under .github/; copy the rest
# of the real .github/ in so the workflow and issue-form checks have input.
mkdir -p "$SANDBOX/.github"
cp -R "$TEMPLATE_ROOT/.github/." "$SANDBOX/.github/"

it "prints help"
assert_success ./scripts/validate-agent-config --help
assert_output_contains "Usage: ./scripts/validate-agent-config"

it "accepts the template's own configuration"
assert_success ./scripts/validate-agent-config
assert_output_contains "Agent configuration is consistent"

it "fails when the manifest points at a missing role definition"
cp .agents/manifest.yml /tmp/manifest-backup.yml
"${PYTHON_BIN:-python3}" - <<'PY'
import io
path = ".agents/manifest.yml"
with io.open(path, encoding="utf-8") as handle:
    text = handle.read()
text = text.replace(".agents/roles/planner.yml", ".agents/roles/nonexistent.yml")
with io.open(path, "w", encoding="utf-8") as handle:
    handle.write(text)
PY
assert_failure ./scripts/validate-agent-config
assert_output_contains "definition file missing"
cp /tmp/manifest-backup.yml .agents/manifest.yml

it "fails when a role lists a skill that does not exist"
cp .agents/roles/planner.yml /tmp/planner-backup.yml
"${PYTHON_BIN:-python3}" - <<'PY'
import io
path = ".agents/roles/planner.yml"
with io.open(path, encoding="utf-8") as handle:
    text = handle.read()
text = text.replace("skills:\n", "skills:\n  - imaginary-skill\n", 1)
with io.open(path, "w", encoding="utf-8") as handle:
    handle.write(text)
PY
assert_failure ./scripts/validate-agent-config
assert_output_contains "imaginary-skill"
cp /tmp/planner-backup.yml .agents/roles/planner.yml

it "fails on malformed YAML anywhere under .agents/"
printf 'broken: a scalar\n  nested: not allowed here\n' > .agents/policies/broken.yml
assert_failure ./scripts/validate-agent-config
assert_output_contains "YAML parse errors"
rm .agents/policies/broken.yml

it "fails on a contract that is not valid JSON"
cp .agents/contracts/task.schema.json /tmp/task-schema-backup.json
printf '{ "not": valid json }' > .agents/contracts/task.schema.json
assert_failure ./scripts/validate-agent-config
assert_output_contains "invalid JSON"
cp /tmp/task-schema-backup.json .agents/contracts/task.schema.json

it "warns about a skill no role references"
mkdir -p .agents/skills/orphan
sed 's/^name: retrospective$/name: orphan/' .agents/skills/retrospective/SKILL.md \
  > .agents/skills/orphan/SKILL.md
assert_success ./scripts/validate-agent-config
assert_output_contains "not listed by any role"
rm -rf .agents/skills/orphan

it "fails when local bindings are committed"
cp .agents/local-bindings.example.yml .agents/local-bindings.yml
git add -f .agents/local-bindings.yml
assert_failure ./scripts/validate-agent-config
assert_output_contains "tracked by Git"
git rm -q --cached .agents/local-bindings.yml
rm .agents/local-bindings.yml

it "fails when .gitignore stops ignoring local bindings"
cp .gitignore /tmp/gitignore-backup
grep -v "local-bindings.yml" /tmp/gitignore-backup > .gitignore
assert_failure ./scripts/validate-agent-config
assert_output_contains "does not ignore"
cp /tmp/gitignore-backup .gitignore

it "fails when secret-looking material is committed under .agents/"
printf 'token: ghp_%s\n' "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" > .agents/leak.yml
assert_failure ./scripts/validate-agent-config
assert_output_contains "possible secret material"
rm .agents/leak.yml

describe "workflow audit"

it "fails a workflow with no permissions block"
cat > .github/workflows/loose.yml <<'EOF'
name: Loose
on: [push]
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - run: echo hello
EOF
assert_failure ./scripts/validate-agent-config
assert_output_contains "no explicit 'permissions:' block"

it "fails a workflow with write-all permissions"
cat > .github/workflows/loose.yml <<'EOF'
name: Loose
on: [push]
permissions: write-all
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - run: echo hello
EOF
assert_failure ./scripts/validate-agent-config
assert_output_contains "too broad"

it "fails an unpinned third-party action"
cat > .github/workflows/loose.yml <<'EOF'
name: Loose
on: [push]
permissions:
  contents: read
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: some-vendor/some-action@v1
EOF
assert_failure ./scripts/validate-agent-config
assert_output_contains "not pinned to a commit SHA"

it "accepts a third-party action pinned to a commit SHA"
cat > .github/workflows/loose.yml <<'EOF'
name: Loose
on: [push]
permissions:
  contents: read
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: some-vendor/some-action@1234567890abcdef1234567890abcdef12345678
EOF
assert_success ./scripts/validate-agent-config
rm .github/workflows/loose.yml

it "accepts an untracked onboarding.yml that records completion"
printf 'completed: true\n' > onboarding.yml
assert_success ./scripts/validate-agent-config
rm -f onboarding.yml

it "accepts a tracked onboarding.yml that is not yet completed"
printf 'completed: false\n' > onboarding.yml
git add onboarding.yml
assert_success ./scripts/validate-agent-config

it "rejects a tracked onboarding.yml that records completion"
printf 'completed: true\n' > onboarding.yml
git add onboarding.yml
assert_failure ./scripts/validate-agent-config
assert_output_contains "records completed: true"
git rm -q --cached onboarding.yml
rm -f onboarding.yml

it "is consistent again after every mutation is reverted"
assert_success ./scripts/validate-agent-config

finish
