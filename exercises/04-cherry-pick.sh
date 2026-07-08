#!/usr/bin/env bash
source "$(cd "$(dirname "$0")" && pwd)/../lib/common.sh"
EX_NAME="04-cherry-pick"

setup() {
  new_sandbox

  cfile README.md "Initial commit" <<'EOF'
# App
EOF

  cfile app.sh "Add input handler" <<'EOF'
#!/usr/bin/env bash
read -r input
echo "you said: $input"
EOF

  git checkout -qb feature/big-refactor
  cfile app.sh "WIP: tear apart input handler" <<'EOF'
#!/usr/bin/env bash
# TODO: rewrite everything, currently broken
exit 1
EOF
  cfile validate.sh "Fix crash on empty input" <<'EOF'
#!/usr/bin/env bash
validate_input() {
  [ -n "$1" ] || { echo "error: empty input" >&2; return 1; }
}
EOF
  cfile plugins.sh "WIP: experiment with plugins" <<'EOF'
# half-finished plugin loader, do not use
EOF

  git checkout -q main
}

instructions() {
  banner "Exercise 04 — Cherry-pick: rescue one commit from a messy branch"
  cat <<EOF

A teammate's branch ${BOLD}feature/big-refactor${RESET} is months from ready — but
buried in it is one urgent bugfix that production needs TODAY:

  ${CYAN}git log --oneline feature/big-refactor${RESET}

    WIP: experiment with plugins     <- junk
    Fix crash on empty input         <- you want THIS one
    WIP: tear apart input handler    <- junk (breaks app.sh!)
    ...

${BOLD}Your mission:${RESET} you are on main. Bring ONLY the commit
"Fix crash on empty input" onto main.

  - main must gain validate.sh
  - main must NOT gain any "WIP" commits, and app.sh must stay working
EOF
  where_am_i
}

hint() {
  cat <<EOF
- Find the commit hash: git log --oneline feature/big-refactor
- Apply exactly that commit here: git cherry-pick <hash>
- Cherry-pick creates a NEW commit on main with the same changes and
  message — the original on the branch is untouched.
- Picked the wrong one? git reset --hard HEAD~1 (main is local here).
EOF
}

solution() {
  cat <<EOF
git log --oneline feature/big-refactor   # find the hash of the fix
git cherry-pick <hash-of-"Fix crash on empty input">
EOF
}

check() {
  local expected_log
  expected_log='Fix crash on empty input
Add input handler
Initial commit'

  expect_eq "you are on main" "$(git rev-parse --abbrev-ref HEAD)" "main"
  expect_eq "main has exactly the fix on top (and no WIP commits)" \
    "$(subjects)" "$expected_log"
  expect "validate.sh arrived with its content" \
    grep -q "empty input" validate.sh
  expect_contains "app.sh is still the working version" \
    "$(git show main:app.sh 2>/dev/null)" "you said:"
  expect "no merge commits" no_merge_commits
  expect "working tree is clean (no cherry-pick in progress)" clean_tree
}

dispatch "$@"
