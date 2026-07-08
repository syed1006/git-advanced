#!/usr/bin/env bash
source "$(cd "$(dirname "$0")" && pwd)/../lib/common.sh"
EX_NAME="01-interactive-rebase"

setup() {
  new_sandbox

  cfile README.md "Initial commit" <<'EOF'
# Calculator
A tiny shell calculator.
EOF

  cfile calc.sh "Add add() function" <<'EOF'
add() {
  echo $(($1 + $2))
}
EOF

  cfile calc.sh "WIP" <<'EOF'
#!/usr/bin/env bash
add() {
  echo $(($1 + $2))
}
EOF

  cfile calc.sh "add multiply" <<'EOF'
#!/usr/bin/env bash
add() {
  echo $(($1 + $2))
}
multiply() {
  echo $(($1 * $2))
}
EOF

  cfile calc.sh "Add subtract() function" <<'EOF'
#!/usr/bin/env bash
add() {
  echo $(($1 + $2))
}
multiply() {
  echo $(($1 * $2))
}
subtract() {
  echo $(($1 - $2))
}
EOF

  cfile debug.sh "Add debug logging" <<'EOF'
set -x  # noisy debugging, was never meant to ship
EOF
}

instructions() {
  banner "Exercise 01 — Interactive rebase: squash, reword, drop"
  cat <<EOF

Your history is a mess (run ${CYAN}git log --oneline${RESET} to see it):

  * Add debug logging          <- was never meant to ship
  * Add subtract() function
  * add multiply               <- sloppy message
  * WIP                        <- half of "Add add() function"
  * Add add() function
  * Initial commit

${BOLD}Your mission${RESET} — using ONE interactive rebase (${CYAN}git rebase -i HEAD~5${RESET}):

  1. ${BOLD}squash${RESET} "WIP" into "Add add() function" (keep the message
     "Add add() function")
  2. ${BOLD}reword${RESET} "add multiply" to "Add multiply() function"
  3. ${BOLD}drop${RESET} "Add debug logging" entirely

When you're done the log should read (newest first):

  Add subtract() function
  Add multiply() function
  Add add() function
  Initial commit
EOF
  where_am_i
}

hint() {
  cat <<EOF
- git rebase -i HEAD~5 opens a todo list, OLDEST commit at the top.
- Change the word 'pick' at the start of a line to choose an action:
    squash (s) = meld into the commit ABOVE it, lets you edit the message
    reword (r) = keep the change, stop to edit the message
    drop   (d) = delete the commit (removing the line also works)
- After saving the todo list, git will reopen your editor for the
  squashed message and the reworded message — edit each and save.
- Made a mess mid-rebase? git rebase --abort returns you to the start.
EOF
}

solution() {
  cat <<EOF
git rebase -i HEAD~5

# In the todo list, edit it to:
#   pick   <sha> Add add() function
#   squash <sha> WIP
#   reword <sha> add multiply
#   pick   <sha> Add subtract() function
#   drop   <sha> Add debug logging
#
# 1st editor stop (squash): delete everything except "Add add() function"
# 2nd editor stop (reword): change message to "Add multiply() function"
EOF
}

check() {
  local expected_log expected_calc
  expected_log='Add subtract() function
Add multiply() function
Add add() function
Initial commit'
  expected_calc='#!/usr/bin/env bash
add() {
  echo $(($1 + $2))
}
multiply() {
  echo $(($1 * $2))
}
subtract() {
  echo $(($1 - $2))
}'

  expect_eq "history is exactly 4 commits with the right messages" "$(subjects)" "$expected_log"
  expect_eq "calc.sh still has all three functions and the shebang" "$(cat calc.sh 2>/dev/null)" "$expected_calc"
  expect "debug.sh is gone" test ! -e debug.sh
  expect "no merge commits (history is linear)" no_merge_commits
  expect "working tree is clean (no rebase in progress)" clean_tree
}

dispatch "$@"
