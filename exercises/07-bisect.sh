#!/usr/bin/env bash
source "$(cd "$(dirname "$0")" && pwd)/../lib/common.sh"
EX_NAME="07-bisect"

setup() {
  new_sandbox

  cat > lib.sh <<'EOF'
#!/usr/bin/env bash
# adds two numbers
echo $(($1 + $2))
EOF
  cat > test.sh <<'EOF'
#!/usr/bin/env bash
[ "$(bash "$(dirname "$0")/lib.sh" 2 3)" = "5" ]
EOF
  chmod +x test.sh
  : > data.txt
  git add lib.sh test.sh data.txt
  git commit -qm "Initial commit"

  local i bad_sha=""
  for i in 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15; do
    printf 'measurement %s: ok\n' "$i" >> data.txt
    git add data.txt
    if [ "$i" = "09" ]; then
      # the saboteur: slipped a lib.sh "cleanup" into a routine data commit
      cat > lib.sh <<'EOF'
#!/usr/bin/env bash
# adds two numbers
echo $(($1 - $2))
EOF
      git add lib.sh
    fi
    git commit -qm "Record measurement $i"
    if [ "$i" = "09" ]; then
      bad_sha="$(git rev-parse HEAD)"
    fi
  done

  # stashed away for the checker; finding it yourself IS the exercise
  echo "$bad_sha" > .git/EXPECTED_BAD
}

instructions() {
  banner "Exercise 07 — git bisect: binary-search for the bad commit"
  cat <<EOF

Sometime in the last 15 commits, ${BOLD}./test.sh started failing${RESET} (try it).
Every commit looks like an innocent "Record measurement NN". Checking
them one by one would take forever — bisect finds it in ~4 steps.

${BOLD}Your mission:${RESET}

  1. Start bisecting: current HEAD is bad, the initial commit is good.
       ${CYAN}git bisect start${RESET}
       ${CYAN}git bisect bad${RESET}
       ${CYAN}git bisect good \$(git rev-list --max-parents=0 HEAD)${RESET}
  2. Either test each step by hand (${CYAN}./test.sh; echo \$?${RESET} then
     ${CYAN}git bisect good${RESET} / ${CYAN}git bisect bad${RESET}), or let git drive:
       ${CYAN}git bisect run ./test.sh${RESET}
  3. Note the "first bad commit" git reports, then clean up:
       ${CYAN}git bisect reset${RESET}
  4. Write your answer into a file named ${BOLD}ANSWER${RESET} in the sandbox root —
     the bad commit's hash (>= 7 chars) or its exact subject line:
       ${CYAN}echo <hash-or-subject> > ANSWER${RESET}
EOF
  where_am_i
}

hint() {
  cat <<EOF
- bisect run treats exit code 0 as "good", non-zero as "bad", and
  drives the whole search for you.
- After it finishes, the report line looks like:
      <sha> is the first bad commit
  You can also inspect it afterwards: git bisect log (before reset).
- Don't forget 'git bisect reset' — it returns HEAD to where you started.
- Bonus: look at WHY it broke:  git show <sha>
EOF
}

solution() {
  cat <<EOF
git bisect start
git bisect bad
git bisect good \$(git rev-list --max-parents=0 HEAD)
git bisect run ./test.sh          # prints: <sha> is the first bad commit
git bisect reset
echo <that-sha> > ANSWER
EOF
}

check() {
  local expected answer subject
  expected="$(cat .git/EXPECTED_BAD 2>/dev/null || true)"
  [ -n "$expected" ] || { bad "internal: expected answer missing — restart the exercise"; return; }
  subject="$(git log -1 --format=%s "$expected" 2>/dev/null || true)"

  expect "bisect session was cleaned up (git bisect reset)" test ! -f .git/BISECT_LOG
  expect_eq "HEAD is back on main" "$(git rev-parse --abbrev-ref HEAD)" "main"

  if [ ! -f ANSWER ]; then
    bad "no ANSWER file found (echo <hash-or-subject> > ANSWER)"
    return
  fi
  answer="$(tr -d '[:space:]' < ANSWER)"
  local answer_raw
  answer_raw="$(sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' ANSWER | head -1)"

  if [ "${#answer}" -ge 7 ] && case "$expected" in "$answer"*) true ;; *) false ;; esac; then
    ok "ANSWER identifies the first bad commit ($subject)"
  elif [ "$answer_raw" = "$subject" ]; then
    ok "ANSWER identifies the first bad commit ($subject)"
  else
    bad "ANSWER doesn't match the first bad commit — bisect again"
  fi
  expect "tracked files are unmodified" clean_tracked
}

dispatch "$@"
