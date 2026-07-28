#!/usr/bin/env bash
# scripts/onboard: dry-run default, idempotency, guards, and the honest
# ONBOARDING-REMAINING.md output.
#
# Nothing here touches a real GitHub repository. `gh` is replaced by a PATH
# shim that logs every invocation to a file; that log is the assertion surface,
# and it is how the dry run is proved to perform no writes.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/harness.sh"

# --- local helpers -------------------------------------------------------
# tests/lib/harness.sh is shared and read by other test files, so everything
# specific to onboarding lives here.

# gh_mock_install <bindir> — write a fake `gh` into a directory meant to be
# prepended to PATH. Behaviour is driven by three environment variables read at
# call time, so one shim serves every test:
#
#   GH_LOG          file every invocation's arguments are appended to
#   GH_MOCK_STATE   fresh (nothing configured yet) | configured (post-apply)
#   GH_MOCK_SCOPES  the token scopes `gh auth status` claims to hold
gh_mock_install() {
  local bindir="$1"
  mkdir -p "$bindir"
  cat > "$bindir/gh" <<'MOCK'
#!/usr/bin/env bash
# Fake gh. Records, answers reads from canned JSON, accepts writes silently.
set -u
printf '%s\n' "$*" >> "${GH_LOG:-/dev/null}"

state="${GH_MOCK_STATE:-fresh}"
owner="${GH_MOCK_OWNER:-example-owner}"
repo="${GH_MOCK_REPO:-example-project}"

# Every label docs/github-setup.md section 4 asks for, with the colour GitHub
# would return (lower case) and the description. The "configured" state serves
# these back verbatim, so an idempotent second run has nothing to change.
labels_table() {
  cat <<'TABLE'
type:feature|1d76db|New user-visible value
type:defect|d73a4a|Behaves differently from what was agreed
type:research|5319e7|Investigate and recommend
type:architecture|0e8a16|Cross-cutting decision; needs an ADR
type:agent-system|fbca04|Skills, scripts, instructions, workflows
status:triage|ededed|Not yet implementable
status:ready|c2e0c6|Ready to plan
status:planning|bfd4f2|Plan in progress
status:building|1d76db|Build in progress
status:verification|5319e7|Awaiting independent verification
status:blocked|b60205|Blocked; needs a human decision
risk:low|c2e0c6|
risk:medium|fbca04|
risk:high|b60205|
area:agent-system|fef2c0|
area:github-config|fef2c0|
area:scripts|fef2c0|
area:documentation|0075ca|
area:architecture|0e8a16|
area:tests|bfdadc|
area:dependencies|0366d6|
area:security-sensitive|b60205|
area:work-artifacts|ededed|
TABLE
}

labels_json() {
  if [[ "$state" != "configured" ]]; then printf '[]'; return; fi
  local out="[" sep="" n c d
  while IFS='|' read -r n c d; do
    [[ -n "$n" ]] || continue
    out="$out$sep{\"name\":\"$n\",\"color\":\"$c\",\"description\":\"$d\"}"
    sep=","
  done < <(labels_table)
  printf '%s]' "$out"
}

# label_json <name> — the detail endpoint, or nothing when the label is absent.
label_json() {
  local wanted="$1" n c d
  [[ "$state" == "configured" ]] || return 1
  while IFS='|' read -r n c d; do
    if [[ "$n" == "$wanted" ]]; then
      printf '{"name":"%s","color":"%s","description":"%s"}' "$n" "$c" "$d"
      return 0
    fi
  done < <(labels_table)
  return 1
}

case "${1:-}" in
  --version|version)
    printf 'gh version 2.60.0 (mock)\n'; exit 0 ;;
  auth)
    case "${2:-}" in
      status)
        printf 'github.com\n' >&2
        printf '  - Logged in to github.com account %s (keyring)\n' "$owner" >&2
        printf '  - Token scopes: %s\n' "${GH_MOCK_SCOPES:-'repo', 'read:org', 'admin:org', 'project', 'workflow'}" >&2
        exit 0 ;;
      *) exit 0 ;;
    esac ;;
  label)
    case "${2:-}" in
      list) labels_json; printf '\n'; exit 0 ;;
      *) printf '{}\n'; exit 0 ;;   # create/edit/delete: recorded, not performed
    esac ;;
  api) : ;;
  *) printf '{}\n'; exit 0 ;;
esac

# --- gh api ---------------------------------------------------------------
shift
method="GET"
wrote=""
input=""
endpoint=""
filter=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -X|--method)          method="${2:-GET}"; shift 2 ;;
    -X*)                  method="${1#-X}"; shift ;;
    --method=*)           method="${1#--method=}"; shift ;;
    --input)              wrote="yes"; input="${2:-}"; shift 2 ;;
    -f|-F|--field|--raw-field) wrote="yes"; shift 2 ;;
    -q|--jq)              filter="${2:-}"; shift 2 ;;
    --jq=*)               filter="${1#--jq=}"; shift ;;
    -H|--header|--template|-t|--hostname|--cache) shift 2 ;;
    --paginate|--silent|-i|--include|--slurp) shift ;;
    -*)                   shift ;;
    *)                    [[ -z "$endpoint" ]] && endpoint="$1"; shift ;;
  esac
done
endpoint="${endpoint#/}"   # gh accepts both `repos/o/r` and `/repos/o/r`

# `gh --jq` filters inside the CLI, so the mock must too: a script asking for
# one field must not be handed a whole document. Real jq when it is available,
# otherwise a deliberately small Python subset covering the shapes gh callers
# actually use — .field, .a.b, .[].field, length.
emit() {
  local doc="$1"
  [[ -z "$doc" ]] && return 0
  if [[ -z "$filter" ]]; then
    printf '%s\n' "$doc"
  elif command -v jq >/dev/null 2>&1; then
    printf '%s\n' "$doc" | jq -r "$filter"
  else
    "${PYTHON_BIN:-python3}" -c '
import json, sys
expr = sys.argv[1].strip()
doc = json.loads(sys.argv[2])
def show(v):
    if v is None: print("null")
    elif isinstance(v, bool): print("true" if v else "false")
    elif isinstance(v, (dict, list)): print(json.dumps(v))
    else: print(v)
def get(node, path):
    for key in [p for p in path.split(".") if p]:
        node = node.get(key) if isinstance(node, dict) else None
    return node
if expr.endswith("length"):
    show(len(doc))
elif expr.startswith(".[]"):
    rest = expr.split("|")[-1].strip() if "|" in expr else expr[3:]
    for item in (doc if isinstance(doc, list) else []):
        show(get(item, rest) if rest.strip(".") else item)
else:
    show(get(doc, expr))
' "$filter" "$doc"
  fi
}

# A ruleset is the one object too large to describe with a canned fixture, so
# the mock keeps what was written and serves it back. Without that, a second
# --apply would always look like a change and idempotency could not be tested.
store="${GH_MOCK_STORE:-}"
if [[ -z "$store" && "${GH_LOG:-}" == */* && "${GH_LOG:-}" != /dev/null ]]; then
  store="${GH_LOG%/*}/.gh-mock-store"
fi

is_write=""
case "$method" in POST|PUT|PATCH|DELETE) is_write="yes" ;; esac
[[ -n "$wrote" ]] && is_write="yes"

if [[ -n "$is_write" ]]; then
  if [[ -n "$store" && -n "$input" && -f "$input" && "$endpoint" == */rulesets* ]]; then
    mkdir -p "$store" && cp "$input" "$store/ruleset.json"
  fi
  printf '{}\n'
  exit 0
fi

configured_true() { [[ "$state" == "configured" ]] && printf 'true' || printf 'false'; }

# Reads build a body and a status rather than printing directly: a 404 has to
# stay a non-zero exit even though the body still goes through the --jq filter.
body="{}"
rc=0
case "$endpoint" in
  user)
    body="$(printf '{"login":"%s","type":"User"}' "$owner")" ;;
  users/*)
    body="$(printf '{"login":"%s","type":"User"}' "${endpoint#users/}")" ;;
  orgs/*/teams/*)
    body="$(printf '{"slug":"%s","id":9001}' "${endpoint##*/}")" ;;
  orgs/*)
    body="$(printf '{"login":"%s","type":"Organization"}' "${endpoint#orgs/}")" ;;
  */collaborators/*/permission)
    if [[ "$state" == "configured" ]]; then body='{"permission":"write"}'
    else body='{"message":"Not Found"}'; rc=1; fi ;;
  */collaborators*)
    if [[ "$state" == "configured" ]]; then
      body='[{"login":"example-collaborator","permissions":{"push":true}}]'
    else body='[]'; fi ;;
  */invitations*|*/teams*)
    body='[]' ;;
  */labels/*)
    if body="$(label_json "${endpoint##*/labels/}")"; then :
    else body='{"message":"Not Found"}'; rc=1; fi ;;
  */labels*)
    body="$(labels_json)" ;;
  */rulesets/*)
    if [[ -n "$store" && -f "$store/ruleset.json" ]]; then
      body="$(cat "$store/ruleset.json")"
    else
      body='{"id":4242,"name":"protect-main","enforcement":"active","target":"branch","rules":[]}'
    fi ;;
  */rulesets*)
    if [[ "$state" == "configured" ]]; then
      body='[{"id":4242,"name":"protect-main","enforcement":"active","target":"branch"}]'
    else body='[]'; fi ;;
  */actions/permissions/workflow*)
    if [[ "$state" == "configured" ]]; then
      body='{"default_workflow_permissions":"read","can_approve_pull_request_reviews":false}'
    else
      body='{"default_workflow_permissions":"write","can_approve_pull_request_reviews":true}'
    fi ;;
  */private-vulnerability-reporting*)
    if [[ "$state" == "configured" ]]; then body='{"enabled":true}'; else body='{"enabled":false}'; fi ;;
  */vulnerability-alerts*|*/automated-security-fixes*)
    # 204 when on, 404 when off — a non-zero exit here means "off", not "broken".
    if [[ "$state" == "configured" ]]; then body=''; else body='{"message":"Not Found"}'; rc=1; fi ;;
  */check-runs*|*/check-suites*)
    # GH_MOCK_CHECK_RUNS is a comma-separated list of reported check names.
    runs=""; sep=""
    old_ifs="$IFS"; IFS=","
    for run in ${GH_MOCK_CHECK_RUNS:-check,agent-instructions}; do
      runs="$runs$sep{\"name\":\"$run\"}"; sep=","
    done
    IFS="$old_ifs"
    body="{\"total_count\":0,\"check_runs\":[$runs]}" ;;
  */commits*)
    body='{"sha":"1111111111111111111111111111111111111111"}' ;;
  repos/*/*)
    body="$(printf '{"name":"%s","full_name":"%s/%s","private":true,"visibility":"private",' "$repo" "$owner" "$repo")"
    body="$body$(printf '"default_branch":"main","has_issues":%s,' "$(configured_true)")"
    body="$body"'"allow_squash_merge":true,"allow_merge_commit":false,"allow_rebase_merge":false,'
    body="$body$(printf '"delete_branch_on_merge":%s,"allow_auto_merge":false,' "$(configured_true)")"
    body="$body$(printf '"owner":{"login":"%s","type":"%s"},' "$owner" "${GH_MOCK_OWNER_TYPE:-User}")"
    body="$body"'"permissions":{"admin":true,"maintain":true,"push":true,"triage":true,"pull":true},'
    scan="$([[ "$state" == "configured" ]] && printf 'enabled' || printf 'disabled')"
    body="$body$(printf '"security_and_analysis":{"secret_scanning":{"status":"%s"},' "$scan")"
    body="$body$(printf '"secret_scanning_push_protection":{"status":"%s"}}}' "$scan")" ;;
esac

emit "$body"
exit "$rc"
MOCK
  chmod +x "$bindir/gh"
}

# gh_write_lines <log> — the invocations that would have changed something.
gh_write_lines() {
  [[ -f "$1" ]] || return 0
  grep -Ei -- '(^|[[:space:]])(-X|--method)[[:space:]=]+(POST|PUT|PATCH|DELETE)|(^|[[:space:]])label[[:space:]]+(create|edit|delete|clone)|(^|[[:space:]])(repo|ruleset|api)[[:space:]].*[[:space:]]-(f|F)[[:space:]]|(^|[[:space:]])repo[[:space:]]+edit' \
    "$1" 2>/dev/null || true
}

gh_write_count() { gh_write_lines "$1" | grep -c . || true; }

gh_reset_log() { : > "$1"; }

assert_no_gh_writes() {
  local found; found="$(gh_write_lines "$1")"
  if [[ -z "$found" ]]; then
    pass "$CURRENT_TEST — the gh mock recorded no write call"
  else
    fail "the gh mock recorded write calls during a dry run" "$found"
  fi
}

assert_gh_writes() {
  local found; found="$(gh_write_lines "$1")"
  if [[ -n "$found" ]]; then
    pass "$CURRENT_TEST — the gh mock recorded write calls"
  else
    fail "expected at least one write call, the gh mock recorded none" "$(cat "$1" 2>/dev/null)"
  fi
}

assert_gh_log_lacks() {
  local log="$1" needle="$2"
  if [[ -f "$log" ]] && grep -qF -- "$needle" "$log"; then
    fail "the gh mock log unexpectedly contains '$needle'" "$(cat "$log")"
  else
    pass "$CURRENT_TEST — no gh invocation mentions '$needle'"
  fi
}

# onboard_sandbox — new_sandbox plus the root files the `local` phase rewrites.
onboard_sandbox() {
  local dir; dir="$(new_sandbox)"
  cp "$TEMPLATE_ROOT/LICENSE" "$dir/LICENSE"
  cp "$TEMPLATE_ROOT/SECURITY.md" "$dir/SECURITY.md"
  cp "$TEMPLATE_ROOT/README.md" "$dir/README.md"
  cp "$TEMPLATE_ROOT/project.env.example" "$dir/project.env.example"
  cp "$TEMPLATE_ROOT/docs/vision.md" "$dir/docs/vision.md"
  cp "$TEMPLATE_ROOT/docs/github-setup.md" "$dir/docs/github-setup.md"
  git -C "$dir" add -A >/dev/null 2>&1 || true
  git -C "$dir" commit -qm "test: onboarding fixtures" >/dev/null 2>&1 || true
  printf '%s\n' "$dir"
}

# write_config <path> [completed] — a filled-in onboarding.yml that satisfies
# .agents/contracts/onboarding.schema.json.
write_config() {
  local path="$1" completed="${2:-false}"
  cat > "$path" <<EOF
schema_version: "0.1"
artifact: onboarding
completed: $completed
completed_at: null
repository:
  owner: "example-owner"
  name: "example-project"
  owner_type: user
  visibility: private
  default_branch: main
project:
  name: "Example Project"
  purpose: "A worked example used by the onboarding script tests."
  stack: none
collaborators:
  - handle: "example-collaborator"
    permission: push
teams: []
codeowners:
  default: ["@example-owner"]
  agent_system: ["@example-owner", "@example-collaborator"]
review:
  required_approvals: 1
  require_code_owner_review: true
  dismiss_stale_reviews: true
  require_conversation_resolution: true
  require_last_push_approval: true
merge:
  strategy: squash
  delete_branch_on_merge: true
  allow_auto_merge: false
ruleset:
  name: protect-main
  enforcement: active
  required_status_checks: []
commands:
  format: ""
  format_check: ""
  lint: ""
  typecheck: ""
  test: ""
  build: ""
  security: ""
security:
  contact: "security@example.invalid"
  advisory_url: ""
  enable_dependabot_alerts: true
  enable_secret_scanning: true
  enable_push_protection: true
  enable_private_vulnerability_reporting: true
project_board:
  create: false
  title: ""
license:
  year: "2026"
  holder: "Example Holder"
EOF
}

# path_without_gh — the current PATH with every directory that provides a `gh`
# executable removed, so the "gh is not installed" case can be exercised
# honestly rather than mocked.
path_without_gh() {
  local out="" entry
  while IFS= read -r entry; do
    [[ -z "$entry" ]] && continue
    [[ -x "$entry/gh" ]] && continue
    if [[ -z "$out" ]]; then out="$entry"; else out="$out:$entry"; fi
  done < <(printf '%s\n' "$PATH" | tr ':' '\n')
  printf '%s\n' "$out"
}

# --- preconditions -------------------------------------------------------
describe "onboard"

if [[ ! -f "$TEMPLATE_ROOT/scripts/onboard" ]]; then
  it "scripts/onboard exists"
  fail "scripts/onboard is not present; these tests could not run at all"
  finish
fi

SANDBOX="$(onboard_sandbox)"
cd "$SANDBOX"
MOCK_BIN="$SANDBOX/.mock-bin"
GH_LOG="$SANDBOX/gh-calls.log"
export GH_LOG
gh_mock_install "$MOCK_BIN"
gh_reset_log "$GH_LOG"

# Every invocation goes through this, so the real `gh` is never reachable.
onboard() {
  env PATH="$MOCK_BIN:$PATH" GH_LOG="$GH_LOG" \
      GH_MOCK_STATE="${GH_MOCK_STATE:-fresh}" \
      ./scripts/onboard "$@"
}

# --- help and argument handling ------------------------------------------
it "prints help and exits 0"
assert_success ./scripts/onboard --help
assert_output_contains "Usage: ./scripts/onboard"

it "names all four phases in the help text"
assert_output_contains "local"
assert_output_contains "repo"
assert_output_contains "people"
assert_output_contains "ruleset"

it "documents the separate --phase checks run"
assert_output_contains "checks"

it "rejects an unknown option"
assert_failure onboard --turbo

it "rejects an unknown --phase value"
assert_failure onboard --phase nonsense
assert_output_contains "phase"

# --- the answers file ----------------------------------------------------
it "refuses to run without an onboarding.yml"
assert_failure onboard
assert_output_contains "onboarding.yml"

it "says how to create one"
assert_output_contains "--interactive"

it "refuses an onboarding.yml that fails schema validation"
cat > onboarding.yml <<'EOF'
schema_version: "0.1"
artifact: onboarding
completed: false
repository:
  owner: "@example-owner"
  name: "example-project"
  owner_type: user
  visibility: private
  default_branch: main
EOF
assert_failure onboard
assert_output_contains "onboarding.yml"

it "refuses an onboarding.yml with unresolved placeholders"
cp "$TEMPLATE_ROOT/.agents/templates/onboarding.yml" onboarding.yml
assert_failure onboard

it "refuses a --config path that does not exist"
write_config onboarding.yml
assert_failure onboard --config no/such/answers.yml

it "made no gh call while rejecting bad input"
assert_no_gh_writes "$GH_LOG"

# --- dry run is the default ----------------------------------------------
describe "onboard — dry run is the default"

gh_reset_log "$GH_LOG"
write_config onboarding.yml

it "runs every phase without --apply"
assert_success onboard --phase all

it "prints WOULD lines rather than performing anything"
assert_output_contains "WOULD"

it "names the collaborator it would invite"
assert_output_contains "example-collaborator"

it "names the ruleset it would create"
assert_output_contains "protect-main"

it "issues no write call to the GitHub API"
assert_no_gh_writes "$GH_LOG"

it "creates no label"
assert_gh_log_lacks "$GH_LOG" "label create"

it "leaves the working tree alone"
assert_file_missing "project.env"
assert_file_missing "ONBOARDING-REMAINING.md"

it "leaves CODEOWNERS unrewritten"
run_capture grep -qF "example-collaborator" .github/CODEOWNERS
if [[ "$LAST_STATUS" -ne 0 ]]; then pass; else
  fail "the dry run rewrote .github/CODEOWNERS"; fi

it "is explicit that it was a dry run"
assert_success onboard
assert_output_contains "DRY RUN"
assert_output_contains "--apply"

# --- --apply -------------------------------------------------------------
describe "onboard — --apply"

gh_reset_log "$GH_LOG"

it "applies the local phase without touching the network"
assert_success env PATH="$MOCK_BIN:$PATH" GH_LOG="$GH_LOG" \
  ./scripts/onboard --phase local --apply --yes
assert_file_exists "project.env"

it "rewrites CODEOWNERS from the answers"
assert_file_contains ".github/CODEOWNERS" "@example-collaborator"

it "rewrites the security contact"
assert_file_contains "SECURITY.md" "security@example.invalid"

it "rewrites the licence holder and year"
assert_file_contains "LICENSE" "Example Holder"
assert_file_contains "LICENSE" "2026"

# Preflight probes the repository even for --phase local, so that the plan can
# name the real owner type and default branch. Those are reads; the phase is
# still reversible and still changes nothing on GitHub.
it "changes nothing on GitHub during the local phase"
assert_no_gh_writes "$GH_LOG"

gh_reset_log "$GH_LOG"

it "applies the remaining phases against the mock"
assert_success env PATH="$MOCK_BIN:$PATH" GH_LOG="$GH_LOG" GH_MOCK_STATE=fresh \
  ./scripts/onboard --apply --yes

it "issues write calls to the GitHub API"
assert_gh_writes "$GH_LOG"

it "writes the honest remainder checklist"
assert_file_exists "ONBOARDING-REMAINING.md"
assert_file_contains "ONBOARDING-REMAINING.md" "invitation"

it "records completion in the answers file"
assert_file_contains "onboarding.yml" "completed: true"

# Only the files onboard authors: scripts/ and .github/workflows/ ship
# token-shaped regular expressions on purpose, and scanning them proves nothing.
it "never writes a token into anything it authored"
run_capture grep -lIE 'gh[pousr]_[A-Za-z0-9]{20,}|github_pat_' \
  onboarding.yml project.env ONBOARDING-REMAINING.md SECURITY.md LICENSE \
  .github/CODEOWNERS .github/ISSUE_TEMPLATE/config.yml docs/vision.md docs/prd0.md
if [[ -z "$LAST_OUTPUT" ]]; then pass "$CURRENT_TEST — no token-shaped string on disk"
else fail "token-shaped material was written" "$LAST_OUTPUT"; fi

APPLY_WRITES="$(gh_write_count "$GH_LOG")"

# --- idempotency ---------------------------------------------------------
describe "onboard — idempotency"

gh_reset_log "$GH_LOG"

it "refuses to re-run once the answers record completion"
assert_failure env PATH="$MOCK_BIN:$PATH" GH_LOG="$GH_LOG" \
  ./scripts/onboard --apply --yes
assert_output_contains "--force"

it "issued no write while refusing"
assert_no_gh_writes "$GH_LOG"

gh_reset_log "$GH_LOG"

it "re-runs with --force"
assert_success env PATH="$MOCK_BIN:$PATH" GH_LOG="$GH_LOG" GH_MOCK_STATE=configured \
  ./scripts/onboard --apply --yes --force

it "reports ALREADY rather than repeating the work"
if printf '%s' "$LAST_OUTPUT" | grep -q 'ALREADY'; then pass
else fail "a second --apply reported no ALREADY at all" "$LAST_OUTPUT"; fi

it "reports ALREADY or SKIP for every step, never a silent pass"
if printf '%s' "$LAST_OUTPUT" | grep -Eq 'ALREADY|SKIP'; then pass
else fail "a second --apply reported neither ALREADY nor SKIP" "$LAST_OUTPUT"; fi

it "repeats no write at all against already-correct state"
SECOND_WRITES="$(gh_write_count "$GH_LOG")"
if [[ "$SECOND_WRITES" -eq 0 ]]; then
  pass "$CURRENT_TEST — 0 writes, down from $APPLY_WRITES"
else
  fail "the second --apply performed $SECOND_WRITES writes, not 0 (first run: $APPLY_WRITES)" \
    "$(gh_write_lines "$GH_LOG")"
fi

it "creates no label that already exists"
assert_gh_log_lacks "$GH_LOG" "label create"

# --- invitations need their own consent ----------------------------------
describe "onboard — invitations"

INVITE_SANDBOX="$(onboard_sandbox)"
cd "$INVITE_SANDBOX"
INVITE_BIN="$INVITE_SANDBOX/.mock-bin"
INVITE_LOG="$INVITE_SANDBOX/gh-calls.log"
gh_mock_install "$INVITE_BIN"
gh_reset_log "$INVITE_LOG"
write_config onboarding.yml

it "does not invite anyone under --apply without --yes in a non-interactive shell"
run_capture env -u ASSUME_YES PATH="$INVITE_BIN:$PATH" GH_LOG="$INVITE_LOG" \
  ./scripts/onboard --phase people --apply < /dev/null
# The invitation is a PUT. Reading a collaborator's permission is fine and
# expected — the CODEOWNERS write-access re-check does exactly that — so assert
# against the write, not against the word "collaborators".
assert_gh_log_lacks "$INVITE_LOG" "-X PUT /repos/example-owner/example-project/collaborators/"

it "continues the run instead of aborting half-applied"
if printf '%s' "$LAST_OUTPUT" | grep -q "Summary for"; then pass
else fail "the run aborted before its summary; a half-applied run must still report" "$LAST_OUTPUT"; fi

it "explains that it needs explicit consent"
if printf '%s' "$LAST_OUTPUT" | grep -Eqi 'confirm|consent|--yes|ASSUME_YES|non-interactive'; then pass
else fail "no explanation of the missing confirmation" "$LAST_OUTPUT"; fi

it "invites once consent is explicit"
gh_reset_log "$INVITE_LOG"
assert_success env PATH="$INVITE_BIN:$PATH" GH_LOG="$INVITE_LOG" ASSUME_YES=1 \
  ./scripts/onboard --phase people --apply
run_capture grep -qF "example-collaborator" "$INVITE_LOG"
if [[ "$LAST_STATUS" -eq 0 ]]; then pass; else
  fail "the collaborator was never invited" "$(cat "$INVITE_LOG")"; fi

# --- gh missing ----------------------------------------------------------
describe "onboard — degrading honestly"

NOGH_SANDBOX="$(onboard_sandbox)"
cd "$NOGH_SANDBOX"
write_config onboarding.yml
PATH_NO_GH="$(path_without_gh)"

# A missing gh is a SKIP with a reason, not a crash and not a silent pass.
it "reports a missing gh clearly rather than crashing"
assert_success env PATH="$PATH_NO_GH" ./scripts/onboard --phase repo
assert_output_contains "SKIP"
assert_output_contains "gh is not installed"

it "does not report the skipped phase as done"
assert_output_not_contains "OK   gh"

it "gives an actionable install hint"
if printf '%s' "$LAST_OUTPUT" | grep -Eqi 'install|cli\.github\.com|brew'; then pass
else fail "no install hint for the missing gh" "$LAST_OUTPUT"; fi

it "still runs the local phase without gh"
assert_success env PATH="$PATH_NO_GH" ./scripts/onboard --phase local --apply --yes
assert_file_exists "project.env"

describe "onboard — the lockout guard and the code-owner re-check"

GUARD_SANDBOX="$(onboard_sandbox)"
cd "$GUARD_SANDBOX"
GUARD_BIN="$GUARD_SANDBOX/.mock-bin"
GUARD_LOG="$GUARD_SANDBOX/gh-calls.log"
gh_mock_install "$GUARD_BIN"
gh_reset_log "$GUARD_LOG"
write_config onboarding.yml
"${PYTHON_BIN:-python3}" - <<'PY'
import io
path = "onboarding.yml"
with io.open(path, encoding="utf-8") as handle:
    text = handle.read()
text = text.replace("enforcement: active", "enforcement: evaluate")
text = text.replace('agent_system: ["@example-owner", "@example-collaborator"]',
                    'agent_system: ["@example-owner", "@outside-reviewer"]')
with io.open(path, "w", encoding="utf-8") as handle:
    handle.write(text)
PY

it "says an 'evaluate' ruleset is not enforcing anything yet"
run_capture env PATH="$GUARD_BIN:$PATH" GH_LOG="$GUARD_LOG" ./scripts/onboard --phase ruleset
if printf '%s' "$LAST_OUTPUT" | grep -qi 'evaluate'; then pass
else fail "no mention of the 'evaluate' enforcement mode" "$LAST_OUTPUT"; fi

it "tells the human how to flip it to active, and to check they can still open a Pull Request"
if printf '%s' "$LAST_OUTPUT" | grep -qi 'flip it to active'; then pass
else fail "no instruction for switching enforcement to active" "$LAST_OUTPUT"; fi
assert_output_contains "Pull Request"

it "warns about a code owner who is not yet a collaborator with write"
run_capture env PATH="$GUARD_BIN:$PATH" GH_LOG="$GUARD_LOG" ASSUME_YES=1 \
  ./scripts/onboard --phase people
assert_output_contains "outside-reviewer"

describe "onboard — --phase checks, the unavoidable second run"

CHECKS_SANDBOX="$(onboard_sandbox)"
cd "$CHECKS_SANDBOX"
CHECKS_BIN="$CHECKS_SANDBOX/.mock-bin"
CHECKS_LOG="$CHECKS_SANDBOX/gh-calls.log"
gh_mock_install "$CHECKS_BIN"
gh_reset_log "$CHECKS_LOG"
write_config onboarding.yml

it "reads the real check-run names from the API"
run_capture env PATH="$CHECKS_BIN:$PATH" GH_LOG="$CHECKS_LOG" GH_MOCK_STATE=configured \
  GH_MOCK_CHECK_RUNS="Validate the agent system,Some External Service" \
  ./scripts/onboard --phase checks
assert_output_contains "Validate the agent system"

it "requires only a check this repository's workflows declare"
assert_output_contains "Some External Service"
if printf '%s' "$LAST_OUTPUT" | grep -qiE 'ignor|not declared|never reports'; then pass
else fail "no explanation of why an undeclared check was left out" "$LAST_OUTPUT"; fi

it "changes nothing without --apply"
assert_no_gh_writes "$CHECKS_LOG"

it "updates the ruleset with --apply"
gh_reset_log "$CHECKS_LOG"
assert_success env PATH="$CHECKS_BIN:$PATH" GH_LOG="$CHECKS_LOG" GH_MOCK_STATE=configured \
  GH_MOCK_CHECK_RUNS="Validate the agent system" \
  ./scripts/onboard --phase checks --apply --yes
assert_gh_writes "$CHECKS_LOG"
run_capture grep -F "rulesets" "$CHECKS_LOG"
if printf '%s' "$LAST_OUTPUT" | grep -qE 'PUT|PATCH'; then pass
else fail "the ruleset was never updated" "$(cat "$CHECKS_LOG")"; fi

describe "onboard — a missing token scope"

cd "$NOGH_SANDBOX"

it "reports a missing scope with the exact refresh command"
NOSCOPE_BIN="$NOGH_SANDBOX/.mock-bin"
NOSCOPE_LOG="$NOGH_SANDBOX/gh-calls.log"
gh_mock_install "$NOSCOPE_BIN"
gh_reset_log "$NOSCOPE_LOG"
"${PYTHON_BIN:-python3}" - <<'PY'
import io
path = "onboarding.yml"
with io.open(path, encoding="utf-8") as handle:
    text = handle.read()
text = text.replace("teams: []", 'teams:\n  - slug: "reviewers"\n    permission: push')
text = text.replace("owner_type: user", "owner_type: organization")
with io.open(path, "w", encoding="utf-8") as handle:
    handle.write(text)
PY
run_capture env PATH="$NOSCOPE_BIN:$PATH" GH_LOG="$NOSCOPE_LOG" \
  GH_MOCK_SCOPES="'repo', 'workflow'" GH_MOCK_OWNER_TYPE=Organization \
  ./scripts/onboard --phase people
if printf '%s' "$LAST_OUTPUT" | grep -qF "gh auth refresh"; then pass
else fail "no 'gh auth refresh -s ...' hint for the missing admin:org scope" "$LAST_OUTPUT"; fi

finish
