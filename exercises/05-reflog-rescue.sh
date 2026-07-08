#!/usr/bin/env bash
source "$(cd "$(dirname "$0")" && pwd)/../lib/common.sh"
EX_NAME="05-reflog-rescue"

setup() {
  new_sandbox

  cfile README.md "Initial commit" <<'EOF'
# Project
EOF
  cfile a.sh "Add feature A" <<'EOF'
feature_a() { echo "A"; }
EOF
  cfile b.sh "Add feature B" <<'EOF'
feature_b() { echo "B"; }
EOF
  cfile c.sh "Add feature C" <<'EOF'
feature_c() { echo "C"; }
EOF

  # a side branch with work on it...
  git checkout -qb experiment
  cfile notes.md "Add experiment notes" <<'EOF'
# Experiment log
Attempt 1: promising results.
EOF
  git checkout -q main

  # ...and now the "disaster": branch deleted, main reset two commits back
  git branch -qD experiment
  git reset -q --hard HEAD~2
}

instructions() {
  banner "Exercise 05 — Reflog rescue: nothing is ever really lost"
  cat <<EOF

Disaster struck. Someone (fine — it was you) ran:

    git branch -D experiment      # deleted a branch with unmerged work
    git reset --hard HEAD~2       # threw away the last two commits on main

${CYAN}git log --oneline${RESET} shows main stops at "Add feature A". The commits
"Add feature B", "Add feature C" and the whole experiment branch look gone.

They are not gone. ${BOLD}git reflog${RESET} records every place HEAD has been.

${BOLD}Your mission:${RESET}

  1. Restore main so it again ends at "Add feature C"
     (b.sh and c.sh back, history: C, B, A, Initial)
  2. Recreate the ${BOLD}experiment${RESET} branch pointing at its
     "Add experiment notes" commit (don't switch to it — just recreate it)
EOF
  where_am_i
}

hint() {
  cat <<EOF
- git reflog shows entries like: abc1234 HEAD@{2}: commit: Add feature C
- Restore main (while on main):  git reset --hard <sha-of-"Add feature C">
  (HEAD@{n} references work too, but the sha is unambiguous)
- The experiment commit is also in the reflog — look for
  "commit: Add experiment notes". Recreate the branch without switching:
      git branch experiment <sha>
- Lost track? git reflog is append-only; scroll further back.
EOF
}

solution() {
  cat <<EOF
git reflog                                  # find the two shas
git reset --hard <sha-of-"Add feature C">   # heal main
git branch experiment <sha-of-"Add experiment notes">
EOF
}

check() {
  local expected_main
  expected_main='Add feature C
Add feature B
Add feature A
Initial commit'

  expect_eq "you are on main" "$(git rev-parse --abbrev-ref HEAD)" "main"
  expect_eq "main history is fully restored" "$(git log --format=%s main)" "$expected_main"
  expect "b.sh is back" test -f b.sh
  expect "c.sh is back" test -f c.sh
  expect "branch 'experiment' exists again" git rev-parse --verify -q experiment
  expect_eq "experiment points at its notes commit" \
    "$(git log -1 --format=%s experiment 2>/dev/null)" "Add experiment notes"
  expect_contains "notes.md content survived" \
    "$(git show experiment:notes.md 2>/dev/null)" "Attempt 1"
  expect "working tree is clean" clean_tree
}

dispatch "$@"
