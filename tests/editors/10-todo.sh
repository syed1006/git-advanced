#!/usr/bin/env bash
f=$1; out=$(mktemp)
sed 's/^pick \([^ ]*\) Add auth and logging$/edit \1 Add auth and logging/' "$f" > "$out"
mv "$out" "$f"
