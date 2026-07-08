#!/usr/bin/env bash
source "$(cd "$(dirname "$0")" && pwd)/../lib/common.sh"
EX_NAME="06-autosquash"

setup() {
  new_sandbox

  cfile README.md "Initial commit" <<'EOF'
# Greetings
EOF

  # note the bug: $NAME (uppercase) is never set
  cfile greet.sh "Add greeting script" <<'EOF'
#!/usr/bin/env bash
name=${1:-world}
echo "Hello, $NAME!"
EOF

  cfile farewell.sh "Add farewell script" <<'EOF'
#!/usr/bin/env bash
name=${1:-world}
echo "Goodbye, $name!"
EOF
}

instructions() {
  banner "Exercise 06 — commit --fixup + rebase --autosquash"
  cat <<EOF

From inside the sandbox, run ${CYAN}bash greet.sh Alice${RESET}... it prints "Hello, !".
The commit "Add greeting script" shipped a bug: it echoes ${BOLD}\$NAME${RESET}
but the variable is ${BOLD}\$name${RESET}. The branch hasn't been pushed, so
instead of a "fix typo" commit, fold the fix into the ORIGINAL commit —
as if the bug never existed.

${BOLD}Your mission:${RESET}

  1. Edit greet.sh: change ${BOLD}\$NAME${RESET} to ${BOLD}\$name${RESET} on the echo line
  2. Stage it, then commit with:
         ${CYAN}git commit --fixup=<sha-of-"Add greeting script">${RESET}
     (note the auto-generated "fixup! ..." message)
  3. Fold it in:
         ${CYAN}git rebase -i --autosquash HEAD~3${RESET}
     Look at the todo list git prepared for you — then just save & quit.

Afterwards: 3 commits, no "fixup!" anywhere, and "Add greeting script"
itself contains the correct code.
EOF
  where_am_i
}

hint() {
  cat <<EOF
- Find the sha: git log --oneline
- --fixup=<sha> creates a commit titled "fixup! Add greeting script".
- --autosquash makes rebase -i pre-arrange the todo list: it moves the
  fixup commit directly under its target and marks it 'fixup'.
  You don't edit anything — just save the todo list as-is.
- Tip for real life: git config --global rebase.autosquash true makes
  every rebase -i do this automatically.
EOF
}

solution() {
  cat <<EOF
# 1. fix the bug
sed -i '' 's/\$NAME/\$name/' greet.sh    # or edit by hand
git add greet.sh

# 2. fixup commit targeting the buggy commit
git commit --fixup=\$(git log --format='%H %s' | grep 'Add greeting script' | cut -d' ' -f1)

# 3. autosquash rebase — just save the pre-arranged todo list
git rebase -i --autosquash HEAD~3
EOF
}

check() {
  local expected_log greet_sha
  expected_log='Add farewell script
Add greeting script
Initial commit'

  expect_eq "history is 3 commits, no fixup! commits left" "$(subjects)" "$expected_log"
  expect_contains "greet.sh now uses \$name" "$(cat greet.sh 2>/dev/null)" 'Hello, $name!'

  greet_sha="$(git log --format='%H %s' | awk '/Add greeting script$/ {print $1; exit}')"
  if [ -n "$greet_sha" ]; then
    expect_contains "the ORIGINAL commit now contains the fix (history rewritten)" \
      "$(git show "$greet_sha":greet.sh 2>/dev/null)" 'Hello, $name!'
  else
    bad "could not find commit 'Add greeting script'"
  fi
  expect "working tree is clean" clean_tree
  expect "no merge commits" no_merge_commits
}

dispatch "$@"
