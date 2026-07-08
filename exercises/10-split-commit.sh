#!/usr/bin/env bash
source "$(cd "$(dirname "$0")" && pwd)/../lib/common.sh"
EX_NAME="10-split-commit"

setup() {
  new_sandbox

  cfile README.md "Initial commit" <<'EOF'
# Server
EOF

  # one commit doing two unrelated things — a review nightmare
  cat > auth.sh <<'EOF'
#!/usr/bin/env bash
check_token() {
  [ "$1" = "$API_TOKEN" ]
}
EOF
  cat > logging.sh <<'EOF'
#!/usr/bin/env bash
log_info()  { echo "INFO:  $*" >&2; }
log_error() { echo "ERROR: $*" >&2; }
EOF
  git add auth.sh logging.sh
  git commit -qm "Add auth and logging"

  cfile docs.md "Add usage docs" <<'EOF'
# Usage
Source auth.sh and logging.sh, then call check_token / log_info.
EOF
}

instructions() {
  banner "Exercise 10 — Split a commit with rebase -i 'edit'"
  cat <<EOF

The commit ${BOLD}"Add auth and logging"${RESET} crams two unrelated changes
(auth.sh AND logging.sh) into one commit — and there's already another
commit on top of it, so you can't just amend.

${BOLD}Your mission:${RESET} split it into two clean commits, keeping "Add usage
docs" on top. Final history (newest first):

  Add usage docs
  Add logging module        <- touches ONLY logging.sh
  Add auth module           <- touches ONLY auth.sh
  Initial commit

${BOLD}The technique:${RESET}

  1. ${CYAN}git rebase -i HEAD~2${RESET} and mark "Add auth and logging" as ${BOLD}edit${RESET}
  2. Rebase stops right AFTER that commit. Undo the commit but keep its
     changes in the working tree:  ${CYAN}git reset HEAD^${RESET}
  3. Stage and commit each piece separately
  4. ${CYAN}git rebase --continue${RESET}
EOF
  where_am_i
}

hint() {
  cat <<EOF
- In the todo list change 'pick' to 'edit' (or 'e') on the
  "Add auth and logging" line; leave "Add usage docs" as pick.
- When it stops:  git reset HEAD^     <- soft-ish reset: files stay,
                                         commit is undone
    git add auth.sh    && git commit -m "Add auth module"
    git add logging.sh && git commit -m "Add logging module"
    git rebase --continue
- For splitting changes WITHIN one file, git add -p lets you stage
  hunk by hunk — same technique, finer knife.
EOF
}

solution() {
  cat <<EOF
git rebase -i HEAD~2        # mark "Add auth and logging" as: edit
git reset HEAD^
git add auth.sh
git commit -m "Add auth module"
git add logging.sh
git commit -m "Add logging module"
git rebase --continue
EOF
}

check() {
  local expected_log auth_sha log_sha
  expected_log='Add usage docs
Add logging module
Add auth module
Initial commit'

  expect_eq "history is the 4 expected commits" "$(subjects)" "$expected_log"

  auth_sha="$(git log --format='%H %s' | awk '/Add auth module$/ {print $1; exit}')"
  log_sha="$(git log --format='%H %s' | awk '/Add logging module$/ {print $1; exit}')"

  if [ -n "$auth_sha" ]; then
    expect_eq "'Add auth module' touches only auth.sh" \
      "$(git diff-tree --no-commit-id --name-only -r "$auth_sha")" "auth.sh"
  fi
  if [ -n "$log_sha" ]; then
    expect_eq "'Add logging module' touches only logging.sh" \
      "$(git diff-tree --no-commit-id --name-only -r "$log_sha")" "logging.sh"
  fi
  expect_contains "auth.sh content intact" "$(cat auth.sh 2>/dev/null)" "check_token"
  expect_contains "logging.sh content intact" "$(cat logging.sh 2>/dev/null)" "log_error"
  expect "working tree is clean (no rebase in progress)" clean_tree
  expect "no merge commits" no_merge_commits
}

dispatch "$@"
