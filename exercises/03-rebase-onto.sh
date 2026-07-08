#!/usr/bin/env bash
source "$(cd "$(dirname "$0")" && pwd)/../lib/common.sh"
EX_NAME="03-rebase-onto"

setup() {
  new_sandbox

  cfile README.md "Initial commit" <<'EOF'
# App
EOF

  cfile core.sh "Add core module" <<'EOF'
core() {
  echo "stable core"
}
EOF

  # develop: risky experiments you must NOT drag along
  git checkout -qb develop
  cfile core.sh "Experimental: rewrite core" <<'EOF'
core() {
  echo "EXPERIMENTAL CORE - DO NOT SHIP"
}
EOF
  cfile plugin.sh "Experimental: add plugin API" <<'EOF'
plugin_register() {
  echo "unstable plugin api"
}
EOF

  # feature/ui was branched from develop by mistake
  git checkout -qb feature/ui
  cfile ui.sh "Add UI button" <<'EOF'
button() {
  echo "[ OK ]"
}
EOF
  cfile ui.sh "Polish UI button" <<'EOF'
button() {
  echo "[  OK  ]"
}
EOF
}

instructions() {
  banner "Exercise 03 — git rebase --onto: transplant a branch"
  cat <<EOF

Run ${CYAN}git log --oneline --all --graph${RESET}. The picture:

  main ──► Add core module
              └─ develop ──► 2 "Experimental:" commits
                                └─ feature/ui ──► 2 UI commits

${BOLD}feature/ui was branched from develop by mistake.${RESET} Your UI work
doesn't need the experimental commits — but a plain 'git rebase main'
would drag them along (and conflict on core.sh).

${BOLD}Your mission:${RESET} transplant ONLY the two UI commits so they sit
directly on top of main. Afterwards:

  - feature/ui contains main's commits, but NOTHING from develop
  - core.sh on feature/ui says "stable core" again
  - plugin.sh does not exist on feature/ui

One command does this. Its shape:  git rebase --onto <new-base> <old-base> <branch>
EOF
  where_am_i
}

hint() {
  cat <<EOF
- git rebase --onto main develop feature/ui  reads as:
  "take the commits on feature/ui that are NOT on develop,
   and replay them onto main."
- <old-base> (develop) is the fence: everything up to and including it
  is left behind; only commits after it move.
- Verify with: git log --oneline --graph feature/ui
EOF
}

solution() {
  cat <<EOF
git rebase --onto main develop feature/ui
EOF
}

check() {
  local expected_ui
  expected_ui='Polish UI button
Add UI button'

  expect_eq "you are on feature/ui" "$(git rev-parse --abbrev-ref HEAD)" "feature/ui"
  expect "feature/ui is based on main" git merge-base --is-ancestor main HEAD
  expect_not "develop's experimental commits are NOT in feature/ui" \
    git merge-base --is-ancestor develop HEAD
  expect_eq "exactly the 2 UI commits sit on top of main" \
    "$(git log --format=%s main..HEAD)" "$expected_ui"
  expect_eq "core.sh is the stable version from main" \
    "$(git show HEAD:core.sh 2>/dev/null)" "$(git show main:core.sh)"
  expect "plugin.sh does not exist on feature/ui" test ! -e plugin.sh
  expect "working tree is clean" clean_tree
}

dispatch "$@"
