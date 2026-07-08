#!/usr/bin/env bash
source "$(cd "$(dirname "$0")" && pwd)/../lib/common.sh"
EX_NAME="02-rebase-conflicts"

setup() {
  new_sandbox

  cfile config.yaml "Add service config" <<'EOF'
timeout: 30
retries: 3
EOF

  git branch feature/logging

  # main moves on: someone bumps the timeout
  cfile config.yaml "Bump timeout for slow CI" <<'EOF'
timeout: 60
retries: 3
EOF

  # meanwhile the feature branch edits the SAME line, then adds a setting
  git checkout -q feature/logging
  cfile config.yaml "Document timeout units" <<'EOF'
timeout: 30 # seconds
retries: 3
EOF
  cfile config.yaml "Add log_level setting" <<'EOF'
timeout: 30 # seconds
retries: 3
log_level: info
EOF
}

instructions() {
  banner "Exercise 02 — Rebase with conflicts"
  cat <<EOF

You are on ${BOLD}feature/logging${RESET}, which branched off main two commits ago.
Since then, main changed the same line of config.yaml that your branch
touched. Run ${CYAN}git log --oneline --all --graph${RESET} to see the divergence.

${BOLD}Your mission:${RESET}

  1. Rebase feature/logging onto main: ${CYAN}git rebase main${RESET}
  2. You WILL hit a conflict in config.yaml. Resolve it so the line
     combines both sides:   ${BOLD}timeout: 60 # seconds${RESET}
  3. Finish the rebase. Final config.yaml must be exactly:

       timeout: 60 # seconds
       retries: 3
       log_level: info

  4. History must stay linear: no merge commits, and your two feature
     commits sit on top of main's commits.
EOF
  where_am_i
}

hint() {
  cat <<EOF
- When the rebase stops, git status shows the conflicted file.
- Open config.yaml, look for <<<<<<< ======= >>>>>>> markers, and edit
  the file to the final content you want (markers removed).
- Then: git add config.yaml && git rebase --continue
- Do NOT 'git commit' during a rebase — 'git rebase --continue' does it.
- git rebase --abort undoes everything if you get lost.
EOF
}

solution() {
  cat <<EOF
git rebase main
# conflict! edit config.yaml so the conflicted line reads:
#   timeout: 60 # seconds
# (keep 'retries: 3' below it, remove all <<< === >>> markers)
git add config.yaml
git rebase --continue
# the second commit ("Add log_level setting") applies cleanly
EOF
}

check() {
  local expected_config expected_new
  expected_config='timeout: 60 # seconds
retries: 3
log_level: info'
  expected_new='Add log_level setting
Document timeout units'

  expect_eq "you are on feature/logging" "$(git rev-parse --abbrev-ref HEAD)" "feature/logging"
  expect "main's commits are now part of your branch history" \
    git merge-base --is-ancestor main HEAD
  expect_eq "exactly your 2 feature commits sit on top of main" \
    "$(git log --format=%s main..HEAD)" "$expected_new"
  expect_eq "config.yaml has the merged content" "$(cat config.yaml 2>/dev/null)" "$expected_config"
  expect "no merge commits (you rebased, not merged)" no_merge_commits
  expect "working tree is clean (no rebase in progress)" clean_tree
}

dispatch "$@"
