#!/usr/bin/env bash
f=$1
if grep -q 'WIP' "$f"; then
  echo "Add add() function" > "$f"
elif grep -q 'add multiply' "$f"; then
  echo "Add multiply() function" > "$f"
fi
