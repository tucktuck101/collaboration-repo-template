#!/usr/bin/env bash
# Shared helpers for the scripts in `scripts/`.
#
# Source this from every script:
#   source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"
#
# It provides consistent logging, a repository-root lookup, a wrapper around
# the Python helper (`scripts/lib/agentkit.py`) and project-command detection
# for the language-neutral quality scripts.

# shellcheck shell=bash

set -Eeuo pipefail

SCRIPT_NAME="${SCRIPT_NAME:-$(basename "${BASH_SOURCE[1]:-$0}")}"

# --- output --------------------------------------------------------------
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  C_RESET=$'\033[0m'; C_RED=$'\033[31m'; C_GREEN=$'\033[32m'
  C_YELLOW=$'\033[33m'; C_BLUE=$'\033[34m'; C_DIM=$'\033[2m'
else
  C_RESET=""; C_RED=""; C_GREEN=""; C_YELLOW=""; C_BLUE=""; C_DIM=""
fi

log()   { printf '%s\n' "$*"; }
info()  { printf '%s==>%s %s\n' "$C_BLUE" "$C_RESET" "$*"; }
ok()    { printf '%sOK%s   %s\n' "$C_GREEN" "$C_RESET" "$*"; }
skip()  { printf '%sSKIP%s %s\n' "$C_DIM" "$C_RESET" "$*"; }
warn()  { printf '%sWARN%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
error() { printf '%sFAIL%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }

die() {
  local code=1
  if [[ "${1:-}" =~ ^[0-9]+$ ]]; then code="$1"; shift; fi
  error "$SCRIPT_NAME: $*"
  exit "$code"
}

on_error() {
  local exit_code=$?
  local line=${1:-?}
  error "$SCRIPT_NAME: unexpected failure at line $line (exit $exit_code)"
  exit "$exit_code"
}
trap 'on_error $LINENO' ERR

have() { command -v "$1" >/dev/null 2>&1; }

# --- repository ----------------------------------------------------------
# Always derived from this file's location, never from an inherited REPO_ROOT:
# a script that shells out to another repository's scripts (the test sandboxes
# do exactly that) must not drag its own root along.
repo_root() {
  local here
  here="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
  if have git && git -C "$here" rev-parse --show-toplevel >/dev/null 2>&1; then
    git -C "$here" rev-parse --show-toplevel
  else
    printf '%s\n' "$here"
  fi
}

REPO_ROOT="$(repo_root)"
export REPO_ROOT
LIB_DIR="$REPO_ROOT/scripts/lib"

in_git_repo() { have git && git -C "$REPO_ROOT" rev-parse --git-dir >/dev/null 2>&1; }

current_commit() {
  if in_git_repo && git -C "$REPO_ROOT" rev-parse HEAD >/dev/null 2>&1; then
    git -C "$REPO_ROOT" rev-parse HEAD
  else
    printf 'UNKNOWN\n'
  fi
}

current_branch() {
  if in_git_repo; then
    git -C "$REPO_ROOT" rev-parse --abbrev-ref HEAD 2>/dev/null || printf 'HEAD\n'
  else
    printf 'UNKNOWN\n'
  fi
}

# Default base branch: honour an explicit override, then the remote HEAD, then
# a local `main`/`master`. Never guesses silently — callers print what was used.
default_base_branch() {
  if [[ -n "${BASE_BRANCH:-}" ]]; then printf '%s\n' "$BASE_BRANCH"; return 0; fi
  local ref
  if in_git_repo; then
    if ref="$(git -C "$REPO_ROOT" symbolic-ref --quiet refs/remotes/origin/HEAD 2>/dev/null)"; then
      printf '%s\n' "${ref#refs/remotes/origin/}"
      return 0
    fi
    for candidate in main master; do
      if git -C "$REPO_ROOT" show-ref --verify --quiet "refs/heads/$candidate"; then
        printf '%s\n' "$candidate"
        return 0
      fi
    done
  fi
  printf 'main\n'
}

# --- python helper -------------------------------------------------------
PYTHON_BIN="${PYTHON_BIN:-}"
python_bin() {
  if [[ -n "$PYTHON_BIN" ]]; then printf '%s\n' "$PYTHON_BIN"; return 0; fi
  for candidate in python3 python; do
    if have "$candidate"; then printf '%s\n' "$candidate"; return 0; fi
  done
  return 1
}

require_python() {
  if ! python_bin >/dev/null; then
    die "python3 is required for structured validation but was not found.
     Install Python 3.8+ (https://www.python.org/downloads/) and re-run.
     Everything else in this template works without it."
  fi
}

# agentkit <subcommand> [args...]
agentkit() {
  require_python
  "$(python_bin)" "$LIB_DIR/agentkit.py" "$@"
}

# --- issue helpers -------------------------------------------------------
validate_issue_number() {
  local value="${1:-}"
  [[ -n "$value" ]] || die "an issue number is required (for example: --issue 42)"
  [[ "$value" =~ ^[1-9][0-9]{0,8}$ ]] \
    || die "invalid issue number '$value': expected a positive integer such as 42"
  printf '%s\n' "$value"
}

issue_dir() { printf '%s/work/ISSUE-%s\n' "$REPO_ROOT" "$1"; }

# --- project command detection -------------------------------------------
# The template is language-neutral. Adopting projects declare their real
# commands in `project.env` at the repository root (see project.env.example).
# Failing that, we look for a matching package.json script or Makefile target.
load_project_env() {
  local env_file="$REPO_ROOT/project.env"
  if [[ -f "$env_file" ]]; then
    # shellcheck disable=SC1090
    set -a; source "$env_file"; set +a
  fi
}

node_package_manager() {
  [[ -f "$REPO_ROOT/package.json" ]] || return 1
  if   [[ -f "$REPO_ROOT/pnpm-lock.yaml" ]] && have pnpm; then printf 'pnpm\n'
  elif [[ -f "$REPO_ROOT/yarn.lock" ]]     && have yarn; then printf 'yarn\n'
  elif [[ -f "$REPO_ROOT/bun.lockb" ]]     && have bun;  then printf 'bun\n'
  elif have npm; then printf 'npm\n'
  else return 1; fi
}

has_package_script() {
  local name="$1"
  [[ -f "$REPO_ROOT/package.json" ]] || return 1
  if have jq; then
    jq -e --arg n "$name" '.scripts[$n] // empty' "$REPO_ROOT/package.json" >/dev/null 2>&1
  else
    require_python
    "$(python_bin)" - "$REPO_ROOT/package.json" "$name" <<'PY'
import json, sys
try:
    with open(sys.argv[1], encoding="utf-8") as handle:
        data = json.load(handle)
except Exception:
    raise SystemExit(1)
raise SystemExit(0 if (data.get("scripts") or {}).get(sys.argv[2]) else 1)
PY
  fi
}

has_make_target() {
  [[ -f "$REPO_ROOT/Makefile" ]] || return 1
  grep -Eq "^$1:" "$REPO_ROOT/Makefile"
}

# project_command <kind>  ->  prints the command to run, or returns 1
# `kind` is one of: format, lint, typecheck, test, build
project_command() {
  local kind="$1" override_var override pm
  load_project_env
  override_var="$(printf '%s_CMD' "$kind" | tr '[:lower:]' '[:upper:]')"
  override="${!override_var:-}"
  if [[ -n "$override" ]]; then printf '%s\n' "$override"; return 0; fi
  if has_package_script "$kind" && pm="$(node_package_manager)"; then
    if [[ "$pm" == "npm" ]]; then printf 'npm run %s --silent\n' "$kind"
    else printf '%s run %s\n' "$pm" "$kind"; fi
    return 0
  fi
  if has_make_target "$kind"; then printf 'make %s\n' "$kind"; return 0; fi
  return 1
}

# run_project_stage <kind> <human label>
# Runs the detected command, or prints an honest SKIP. Never reports success
# for a check that did not execute.
run_project_stage() {
  local kind="$1" label="${2:-$1}" command upper
  upper="$(printf '%s' "$kind" | tr '[:lower:]' '[:upper:]')"
  if command="$(project_command "$kind")"; then
    info "$label: $command"
    if ( cd "$REPO_ROOT" && eval "$command" ); then
      ok "$label passed"
      return 0
    fi
    error "$label failed: $command"
    return 1
  fi
  skip "$label: no project command configured (set ${upper}_CMD in project.env, add a '$kind' package.json script, or add a '$kind' Makefile target)"
  return 0
}

# --- misc ----------------------------------------------------------------
is_full_sha() { [[ "${1:-}" =~ ^[0-9a-f]{40}$ ]]; }

commit_exists() {
  in_git_repo && git -C "$REPO_ROOT" cat-file -e "${1}^{commit}" 2>/dev/null
}

confirm() {
  local prompt="${1:-Continue?}"
  if [[ -n "${ASSUME_YES:-}" ]]; then return 0; fi
  if [[ ! -t 0 ]]; then
    die "$prompt (refusing in a non-interactive shell; pass --force or set ASSUME_YES=1)"
  fi
  read -r -p "$prompt [y/N] " reply
  [[ "$reply" == "y" || "$reply" == "Y" ]]
}
