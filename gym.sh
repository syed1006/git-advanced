#!/usr/bin/env bash
# Git Gym — practice sandbox generator for advanced git.
#
#   ./gym.sh list           show all exercises + status
#   ./gym.sh start <n>      create/reset the sandbox for exercise n
#   ./gym.sh check <n>      verify your solution
#   ./gym.sh hint <n>       nudge in the right direction
#   ./gym.sh solution <n>   full spoiler
#   ./gym.sh nuke           delete all sandboxes

set -euo pipefail
cd "$(dirname "$0")"

BOLD=$'\033[1m'; GREEN=$'\033[32m'; YELLOW=$'\033[33m'; DIM=$'\033[2m'; RESET=$'\033[0m'

find_exercise() {
  local pad f
  case "$1" in
    ''|*[!0-9]*) echo "Not a number: $1" >&2; exit 1 ;;
  esac
  pad=$(printf '%02d' "$((10#$1))")
  for f in exercises/"$pad"-*.sh; do
    if [ -e "$f" ]; then echo "$f"; return 0; fi
  done
  echo "No exercise numbered $1. Run: ./gym.sh list" >&2
  exit 1
}

cmd=${1:-list}
case "$cmd" in
  list|ls)
    echo
    echo "${BOLD}Git Gym — exercises${RESET}"
    echo "${DIM}(✔ solved · … in progress · ○ not started)${RESET}"
    echo
    for f in exercises/*.sh; do
      name=$(basename "$f" .sh)
      num=${name%%-*}
      status="○"
      if [ -d "sandbox/$name/.git" ]; then
        if bash "$f" check >/dev/null 2>&1; then status="${GREEN}✔${RESET}"; else status="${YELLOW}…${RESET}"; fi
      fi
      printf '  %b  %s\n' "$status" "$name"
    done
    echo
    echo "Start one with: ${BOLD}./gym.sh start <number>${RESET}"
    ;;
  start|reset|check|hint|solution|instructions)
    [ $# -ge 2 ] || { echo "usage: ./gym.sh $cmd <number>"; exit 2; }
    ex=$(find_exercise "$2")
    exec bash "$ex" "$cmd"
    ;;
  nuke)
    rm -rf sandbox
    echo "All sandboxes deleted. ./gym.sh start <n> to begin fresh."
    ;;
  *)
    sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'
    exit 2
    ;;
esac
