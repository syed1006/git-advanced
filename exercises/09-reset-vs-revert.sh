#!/usr/bin/env bash
source "$(cd "$(dirname "$0")" && pwd)/../lib/common.sh"
EX_NAME="09-reset-vs-revert"

setup() {
  new_sandbox

  cfile README.md "Initial commit" <<'EOF'
# Store
EOF

  cfile prices.txt "Add price list" <<'EOF'
apples: 3
bananas: 2
cherries: 8
EOF

  # the bad commit: a fat-fingered price
  cfile prices.txt "Update cherry price" <<'EOF'
apples: 3
bananas: 2
cherries: 80
EOF

  cfile hours.txt "Add store hours" <<'EOF'
mon-fri: 9-18
sat: 10-16
EOF

  # a private local branch full of junk commits
  git checkout -qb experiment
  cfile debug1.txt "temp: debug print spam" <<'EOF'
scratch output, delete me
EOF
  cfile debug2.txt "temp: more debugging" <<'EOF'
more scratch, delete me too
EOF
  git checkout -q main
}

instructions() {
  banner "Exercise 09 — Undoing things: revert (shared) vs reset (private)"
  cat <<EOF

Two mistakes, two different cures:

${BOLD}A) main — already pushed/shared.${RESET} The commit "Update cherry price"
   set cherries to 80 instead of 8. You may NOT rewrite shared history —
   add a new commit that undoes it: ${CYAN}git revert <sha>${RESET}.
   (Note it's not the latest commit — "Add store hours" came after.)

${BOLD}B) experiment — local only, never pushed.${RESET} Its last two commits
   ("temp: ...") are junk. Since nobody has seen them, erase them
   outright so they never happened: ${CYAN}git reset --hard${RESET}.

${BOLD}End state:${RESET}
  - main: cherries back to 8, "Update cherry price" STILL in the log,
    plus a new Revert commit on top
  - experiment: ends at "Add store hours", no "temp:" commits,
    debug files gone
  - finish back on main
EOF
  where_am_i
}

hint() {
  cat <<EOF
A) git log --oneline           -> find the sha of "Update cherry price"
   git revert <sha>            -> opens an editor for the message; the
                                  default "Revert ..." message is fine
   It works even though a later commit exists, because that later
   commit touched a different file.

B) git switch experiment
   git reset --hard HEAD~2     -> moves the branch pointer back 2 and
                                  resets the working tree to match
   git switch main

Rule of thumb: revert = safe for shared history (adds a commit);
reset = rewrites history, only for commits nobody else has pulled.
EOF
}

solution() {
  cat <<EOF
# A) shared history -> revert
git revert --no-edit \$(git log --format='%H %s' | grep 'Update cherry price' | cut -d' ' -f1)

# B) private history -> reset
git switch experiment
git reset --hard HEAD~2
git switch main
EOF
}

check() {
  local bad_sha
  bad_sha="$(git log main --format='%H %s' | awk '/Update cherry price$/ {print $1; exit}')"

  expect_eq "you finished on main" "$(git rev-parse --abbrev-ref HEAD)" "main"
  if [ -n "$bad_sha" ]; then
    ok "the bad commit is still in main's history (no rewrite of shared history)"
  else
    bad "the bad commit vanished from main — on shared history use revert, not reset"
  fi
  expect_contains "a revert commit sits on main" \
    "$(git log main --format=%s)" 'Revert "Update cherry price"'
  expect_contains "cherries price is fixed" "$(git show main:prices.txt)" "cherries: 8"
  expect_not "…and not still 80" bash -c 'git show main:prices.txt | grep -q "cherries: 80"'

  expect_eq "experiment ends at 'Add store hours'" \
    "$(git log -1 --format=%s experiment 2>/dev/null)" "Add store hours"
  expect_not "no 'temp:' commits left on experiment" \
    bash -c 'git log experiment --format=%s | grep -q "^temp:"'
  expect_not "debug files erased from experiment" \
    git cat-file -e experiment:debug1.txt
  expect "working tree is clean" clean_tree
}

dispatch "$@"
