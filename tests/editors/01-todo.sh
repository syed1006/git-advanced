#!/usr/bin/env bash
f=$1; out=$(mktemp)
while IFS= read -r line; do
  case "$line" in
    pick*" WIP")               printf 'squash %s\n' "${line#pick }" ;;
    pick*" add multiply")      printf 'reword %s\n' "${line#pick }" ;;
    pick*" Add debug logging") ;;
    *)                         printf '%s\n' "$line" ;;
  esac
done < "$f" > "$out"
mv "$out" "$f"
