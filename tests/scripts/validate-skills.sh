#!/usr/bin/env bash
# scripts/validate-skills: frontmatter, naming, sections, referenced paths.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/harness.sh"

describe "validate-skills"

SANDBOX="$(new_sandbox)"
cd "$SANDBOX"

it "prints help"
assert_success ./scripts/validate-skills --help
assert_output_contains "Usage: ./scripts/validate-skills"

it "accepts the skills shipped with the template"
assert_success ./scripts/validate-skills
assert_output_contains "skill(s) valid"

it "rejects an unknown --skill"
assert_failure ./scripts/validate-skills --skill does-not-exist

it "validates a single named skill"
assert_success ./scripts/validate-skills --skill plan-issue

# --- missing frontmatter -------------------------------------------------
it "fails a skill with no frontmatter"
mkdir -p .agents/skills/broken-frontmatter
cat > .agents/skills/broken-frontmatter/SKILL.md <<'EOF'
# Skill — broken

## Purpose
No frontmatter above.
EOF
assert_failure ./scripts/validate-skills --skill broken-frontmatter
assert_output_contains "frontmatter"
rm -rf .agents/skills/broken-frontmatter

# --- name mismatch -------------------------------------------------------
it "fails when the frontmatter name does not match the directory"
mkdir -p .agents/skills/name-mismatch
cp .agents/skills/plan-issue/SKILL.md .agents/skills/name-mismatch/SKILL.md
assert_failure ./scripts/validate-skills --skill name-mismatch
assert_output_contains "does not match directory"
rm -rf .agents/skills/name-mismatch

# --- short description ---------------------------------------------------
it "fails a description too short to route on"
mkdir -p .agents/skills/terse
cat > .agents/skills/terse/SKILL.md <<'EOF'
---
name: terse
description: Does things.
---

## Purpose
x
## When to use
x
## When not to use
x
## Inputs
x
## Required reading order
x
## Procedure
x
## Outputs
x
## Permission boundaries
x
## Escalation
x
## Completion criteria
x
EOF
assert_failure ./scripts/validate-skills --skill terse
assert_output_contains "description is too short"
rm -rf .agents/skills/terse

# --- missing section -----------------------------------------------------
it "fails a skill that is missing a required section"
mkdir -p .agents/skills/incomplete
grep -v "^## Escalation$" .agents/skills/retrospective/SKILL.md \
  | sed 's/^name: retrospective$/name: incomplete/' \
  > .agents/skills/incomplete/SKILL.md
assert_failure ./scripts/validate-skills --skill incomplete
assert_output_contains "Escalation"
rm -rf .agents/skills/incomplete

# --- broken file reference ----------------------------------------------
it "fails a skill that references a path which does not exist"
mkdir -p .agents/skills/bad-reference
sed -e 's/^name: orient-repository$/name: bad-reference/' \
    -e 's|`AGENTS.md`|`docs/does-not-exist.md`|' \
    .agents/skills/orient-repository/SKILL.md > .agents/skills/bad-reference/SKILL.md
printf '\nSee `scripts/not-a-real-script` for details.\n' \
  >> .agents/skills/bad-reference/SKILL.md
assert_failure ./scripts/validate-skills --skill bad-reference
assert_output_contains "does not exist"
rm -rf .agents/skills/bad-reference

# --- directory with no SKILL.md -----------------------------------------
it "fails a skill directory with no SKILL.md"
mkdir -p .agents/skills/empty-skill
assert_failure ./scripts/validate-skills
assert_output_contains "no SKILL.md"
rm -rf .agents/skills/empty-skill

it "is valid again once the broken skills are removed"
assert_success ./scripts/validate-skills

finish
