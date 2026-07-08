#!/usr/bin/env bash
# Solves every exercise non-interactively and asserts each checker behaves:
# fails on a fresh sandbox, passes after the reference solution.
# Interactive rebases are driven via GIT_SEQUENCE_EDITOR/GIT_EDITOR scripts.

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
ED="$ROOT/tests/editors"
mkdir -p "$ED"

PASS=0
FAIL=0

note() { printf '\n\033[1m== %s ==\033[0m\n' "$1"; }

must_fail_check() {
  if bash exercises/"$1"-*.sh check >/dev/null 2>&1; then
    echo "  ✗ check PASSED on fresh sandbox (should fail)"; FAIL=$((FAIL + 1))
  else
    echo "  ✓ fresh sandbox fails check"; PASS=$((PASS + 1))
  fi
}

must_pass_check() {
  local out
  if out=$(bash exercises/"$1"-*.sh check 2>&1); then
    echo "  ✓ solved sandbox passes check"; PASS=$((PASS + 1))
  else
    echo "  ✗ solved sandbox FAILS check:"; FAIL=$((FAIL + 1))
    printf '%s\n' "$out" | sed 's/^/    /'
  fi
}

# ---------- scripted editors for the interactive rebases ----------

cat > "$ED/01-todo.sh" <<'SCRIPT'
#!/usr/bin/env bash
f=$1; out=$(mktemp)
while IFS= read -r line; do
  case "$line" in
    pick*" WIP")               printf 'squash %s\n' "${line#pick }" ;;
    pick*" add multiply")      printf 'reword %s\n' "${line#pick }" ;;
    pick*" Add debug logging") ;;
    *)                         printf '%s\n' "$line" ;;
  esac
done < "$f" > "$out"
mv "$out" "$f"
SCRIPT

cat > "$ED/01-msg.sh" <<'SCRIPT'
#!/usr/bin/env bash
f=$1
if grep -q 'WIP' "$f"; then
  echo "Add add() function" > "$f"
elif grep -q 'add multiply' "$f"; then
  echo "Add multiply() function" > "$f"
fi
SCRIPT

cat > "$ED/10-todo.sh" <<'SCRIPT'
#!/usr/bin/env bash
f=$1; out=$(mktemp)
sed 's/^pick \([^ ]*\) Add auth and logging$/edit \1 Add auth and logging/' "$f" > "$out"
mv "$out" "$f"
SCRIPT

chmod +x "$ED"/*.sh

# ---------- reference solutions ----------

solve_01() {( cd sandbox/01-interactive-rebase
  GIT_SEQUENCE_EDITOR="$ED/01-todo.sh" GIT_EDITOR="$ED/01-msg.sh" \
    git rebase -i HEAD~5 >/dev/null 2>&1
)}

solve_02() {( cd sandbox/02-rebase-conflicts
  git rebase main >/dev/null 2>&1 || true
  printf 'timeout: 60 # seconds\nretries: 3\n' > config.yaml
  git add config.yaml
  GIT_EDITOR=true git rebase --continue >/dev/null 2>&1
)}

solve_03() {( cd sandbox/03-rebase-onto
  git rebase --onto main develop feature/ui >/dev/null 2>&1
)}

solve_04() {( cd sandbox/04-cherry-pick
  sha=$(git log feature/big-refactor --format='%H %s' \
    | awk '/Fix crash on empty input$/ {print $1; exit}')
  git cherry-pick "$sha" >/dev/null 2>&1
)}

solve_05() {( cd sandbox/05-reflog-rescue
  git reset --hard 'HEAD@{1}' >/dev/null
  sha=$(git log -g --format='%H %s' | awk '/Add experiment notes$/ {print $1; exit}')
  git branch experiment "$sha"
)}

solve_06() {( cd sandbox/06-autosquash
  cat > greet.sh <<'EOF'
#!/usr/bin/env bash
name=${1:-world}
echo "Hello, $name!"
EOF
  git add greet.sh
  sha=$(git log --format='%H %s' | awk '/Add greeting script$/ {print $1; exit}')
  git commit -q --fixup="$sha"
  GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash HEAD~3 >/dev/null 2>&1
)}

solve_07() {( cd sandbox/07-bisect
  git bisect start HEAD "$(git rev-list --max-parents=0 HEAD)" >/dev/null 2>&1
  git bisect run ./test.sh >/dev/null 2>&1
  bad=$(git rev-parse refs/bisect/bad)
  git bisect reset >/dev/null 2>&1
  git rev-parse --short=10 "$bad" > ANSWER
)}

solve_08() {( cd sandbox/08-stash
  git stash -u >/dev/null
  git switch -q feature/sorting
  git stash pop >/dev/null
  git add -A
  git commit -qm "Add sorting implementation"
)}

solve_09() {( cd sandbox/09-reset-vs-revert
  sha=$(git log --format='%H %s' | awk '/Update cherry price$/ {print $1; exit}')
  git revert --no-edit "$sha" >/dev/null 2>&1
  git switch -q experiment
  git reset -q --hard HEAD~2
  git switch -q main
)}

solve_10() {( cd sandbox/10-split-commit
  GIT_SEQUENCE_EDITOR="$ED/10-todo.sh" git rebase -i HEAD~2 >/dev/null 2>&1 || true
  git reset -q HEAD^
  git add auth.sh    && git commit -qm "Add auth module"
  git add logging.sh && git commit -qm "Add logging module"
  GIT_EDITOR=true git rebase --continue >/dev/null 2>&1
)}

# ---------- run ----------

run_exercise() {
  local n=$1 solver=$2
  note "Exercise $n"
  bash exercises/"$n"-*.sh start >/dev/null
  must_fail_check "$n"
  if ! $solver; then
    echo "  ✗ reference solution errored"; FAIL=$((FAIL + 1))
  fi
  must_pass_check "$n"
}

run_exercise 01 solve_01
run_exercise 02 solve_02
run_exercise 03 solve_03
run_exercise 04 solve_04
run_exercise 05 solve_05
run_exercise 06 solve_06
run_exercise 07 solve_07
run_exercise 08 solve_08
run_exercise 09 solve_09
run_exercise 10 solve_10

echo
if [ "$FAIL" -eq 0 ]; then
  printf '\033[32m\033[1mAll %d assertions passed.\033[0m\n' "$PASS"
else
  printf '\033[31m\033[1m%d assertion(s) failed (%d passed).\033[0m\n' "$FAIL" "$PASS"
  exit 1
fi
