#!/usr/bin/env bash
# Shared helpers for all exercises. Source this file; don't execute it.

set -euo pipefail

LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$LIB_DIR")"
SANDBOX_ROOT="$ROOT_DIR/sandbox"

BOLD=$'\033[1m'
GREEN=$'\033[32m'
RED=$'\033[31m'
YELLOW=$'\033[33m'
CYAN=$'\033[36m'
RESET=$'\033[0m'

sandbox_path() { echo "$SANDBOX_ROOT/$EX_NAME"; }

# Create a brand-new sandbox repo for this exercise and cd into it.
new_sandbox() {
  local path
  path="$(sandbox_path)"
  rm -rf "$path"
  mkdir -p "$path"
  cd "$path"
  git init -q -b main
  git config user.name "Git Gym"
  git config user.email "gym@example.com"
  git config commit.gpgsign false
  git config tag.gpgsign false
  git config advice.detachedHead false
}

# cd into the existing sandbox, or fail with a helpful message.
enter_sandbox() {
  local path
  path="$(sandbox_path)"
  if [ ! -d "$path/.git" ]; then
    echo "${RED}Sandbox for $EX_NAME not found. Start it first:${RESET} ./gym.sh start ${EX_NAME%%-*}"
    exit 1
  fi
  cd "$path"
}

# Write stdin to a file, stage it, commit it:  cfile <path> <message> <<'EOF' ... EOF
cfile() {
  local file=$1 msg=$2
  cat > "$file"
  git add "$file"
  git commit -qm "$msg"
}

# Append one line to a file and commit:  append_commit <file> <line> <message>
append_commit() {
  printf '%s\n' "$2" >> "$1"
  git add "$1"
  git commit -qm "$3"
}

# ---------- check helpers ----------

_PASS=0
_FAIL=0

ok()  { printf '  %s✓%s %s\n' "$GREEN" "$RESET" "$1"; _PASS=$((_PASS + 1)); }
bad() { printf '  %s✗%s %s\n' "$RED" "$RESET" "$1"; _FAIL=$((_FAIL + 1)); }

# expect <description> <command...>  — passes if the command succeeds
expect() {
  local desc=$1
  shift
  if "$@" >/dev/null 2>&1; then ok "$desc"; else bad "$desc"; fi
}

# expect_not <description> <command...>  — passes if the command fails
expect_not() {
  local desc=$1
  shift
  if "$@" >/dev/null 2>&1; then bad "$desc"; else ok "$desc"; fi
}

# expect_eq <description> <actual> <expected>
expect_eq() {
  if [ "$2" = "$3" ]; then
    ok "$1"
  else
    bad "$1"
    printf '      %sexpected:%s\n' "$YELLOW" "$RESET"
    printf '%s\n' "$3" | sed 's/^/        | /'
    printf '      %sactual:%s\n' "$YELLOW" "$RESET"
    printf '%s\n' "$2" | sed 's/^/        | /'
  fi
}

# expect_contains <description> <haystack> <needle>
expect_contains() {
  case "$2" in
    *"$3"*) ok "$1" ;;
    *) bad "$1 (missing: $3)" ;;
  esac
}

subjects() { git log --format=%s; }              # newest first
clean_tree() { [ -z "$(git status --porcelain)" ]; }
clean_tracked() { [ -z "$(git status --porcelain --untracked-files=no)" ]; }
no_merge_commits() { [ -z "$(git log --merges --format=%H)" ]; }
sha_by_subject() { git log --all --format='%H %s' | awk -v s="$1" '$0 ~ s {print $1; exit}'; }

verdict() {
  echo
  if [ "$_FAIL" -eq 0 ]; then
    echo "${GREEN}${BOLD}✔ Exercise complete — all $_PASS checks passed!${RESET}"
  else
    echo "${RED}${BOLD}✘ Not there yet: $_FAIL check(s) failing.${RESET}"
    echo "  Stuck? Try ${CYAN}./gym.sh hint ${EX_NAME%%-*}${RESET}, or start over with ${CYAN}./gym.sh start ${EX_NAME%%-*}${RESET}"
    exit 1
  fi
}

# ---------- pretty printing ----------

banner() {
  echo
  echo "${BOLD}${CYAN}══════════════════════════════════════════════════════════${RESET}"
  echo "${BOLD}${CYAN}  $1${RESET}"
  echo "${BOLD}${CYAN}══════════════════════════════════════════════════════════${RESET}"
}

where_am_i() {
  echo
  echo "${YELLOW}Sandbox:${RESET} cd sandbox/$EX_NAME"
  echo "${YELLOW}Check:${RESET}   ./gym.sh check ${EX_NAME%%-*}   (from the project root)"
}

# ---------- dispatch ----------

# Every exercise script defines: setup, instructions, hint, solution, check
dispatch() {
  case "${1:-start}" in
    start|setup|reset) setup; instructions ;;
    instructions|goal) instructions ;;
    check)             enter_sandbox; check; verdict ;;
    hint)              hint ;;
    solution)          solution ;;
    *) echo "usage: $0 [start|check|hint|solution|instructions]"; exit 2 ;;
  esac
}
