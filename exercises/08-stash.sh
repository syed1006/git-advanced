#!/usr/bin/env bash
source "$(cd "$(dirname "$0")" && pwd)/../lib/common.sh"
EX_NAME="08-stash"

setup() {
  new_sandbox

  cfile README.md "Initial commit" <<'EOF'
# Toolbox
EOF

  cfile utils.sh "Add utils" <<'EOF'
#!/usr/bin/env bash
log() { echo "[log] $*"; }
EOF

  git branch feature/sorting

  # the "mistake": you started the sorting work while still on main
  cat > utils.sh <<'EOF'
#!/usr/bin/env bash
log() { echo "[log] $*"; }
sort_lines() { sort "$1" | tee "$1.sorted"; }
EOF
  cat > sort_impl.sh <<'EOF'
#!/usr/bin/env bash
# natural sort with duplicate removal
sort -u -V "$1"
EOF
}

instructions() {
  banner "Exercise 08 — Stash: move uncommitted work to the right branch"
  cat <<EOF

Run ${CYAN}git status${RESET}. Oops: you wrote the sorting feature while sitting on
${BOLD}main${RESET} — a modified utils.sh AND a brand-new untracked sort_impl.sh.
That work belongs on the ${BOLD}feature/sorting${RESET} branch, and main must stay
untouched.

${BOLD}Your mission:${RESET}

  1. Stash everything — careful: plain ${CYAN}git stash${RESET} ignores untracked
     files, sort_impl.sh needs the ${BOLD}-u${RESET} flag
  2. Switch to feature/sorting and un-stash there
  3. Commit it all as:  ${BOLD}Add sorting implementation${RESET}
  4. End state: main is clean and identical to before, the stash list
     is empty, and feature/sorting carries the work
EOF
  where_am_i
}

hint() {
  cat <<EOF
- git stash -u             (or --include-untracked) grabs new files too
- git switch feature/sorting
- git stash pop            applies AND drops the stash entry
  (git stash apply keeps the entry — then you'd 'git stash drop' it)
- git add -A && git commit -m "Add sorting implementation"
- Check main afterwards: git switch main && git status  → clean
EOF
}

solution() {
  cat <<EOF
git stash -u
git switch feature/sorting
git stash pop
git add -A
git commit -m "Add sorting implementation"
EOF
}

check() {
  expect_eq "main was left untouched (no new commits)" \
    "$(git log --format=%s main)" 'Add utils
Initial commit'
  expect_not "main's utils.sh does NOT have sort_lines" \
    bash -c 'git show main:utils.sh | grep -q sort_lines'
  expect_not "sort_impl.sh is not on main" \
    git cat-file -e main:sort_impl.sh
  expect_eq "feature/sorting has the new commit" \
    "$(git log -1 --format=%s feature/sorting 2>/dev/null)" "Add sorting implementation"
  expect_contains "utils.sh gained sort_lines on the feature branch" \
    "$(git show feature/sorting:utils.sh 2>/dev/null)" "sort_lines"
  expect_contains "sort_impl.sh landed on the feature branch" \
    "$(git show feature/sorting:sort_impl.sh 2>/dev/null)" "sort -u -V"
  expect_eq "stash list is empty" "$(git stash list)" ""
  expect "working tree is clean" clean_tree
}

dispatch "$@"
