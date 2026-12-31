#!/usr/bin/env bash
# Runs all tests headless. GODOT may point to the binary; on CI scripts/get_godot.sh provides it.
# Test files run side by side, one Godot each.
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
OUT="$(mktemp -d)"
"$GODOT" --headless --import > "$OUT/import.log" 2>&1
bash tests/test_tag_release.sh > "$OUT/tag.log" 2>&1 & tag=$!
pids=(); names=()
for f in tests/unit/test_*.gd; do
  n="$(basename "$f" .gd)"
  "$GODOT" --headless -s addons/gut/gut_cmdln.gd -gconfig=res://tests/gut_single.json -gtest="res://$f" -gexit > "$OUT/$n.log" 2>&1 &
  pids+=($!); names+=("$n")
done
fail=0
# The real game must start and quit cleanly (regression: it used to crash on exit).
code=0; "$GODOT" --headless --quit-after 60 > "$OUT/boot.log" 2>&1 || code=$?
if [ $code -ne 0 ] || grep -q "SCRIPT ERROR\|Parse Error" "$OUT/boot.log"; then
  fail=1; echo "FAILED boot and quit (exit $code)"; tail -20 "$OUT/boot.log"
else
  echo "ok boot and quit"
fi
for i in "${!pids[@]}"; do
  code=0; wait "${pids[$i]}" || code=$?
  log="$OUT/${names[$i]}.log"
  # A script that does not even load makes GUT report success with no tests: treat that as a failure.
  if [ $code -ne 0 ] || grep -q "SCRIPT ERROR\|Parse Error" "$log" || ! grep -q "Passing Tests" "$log"; then
    fail=1; echo "FAILED ${names[$i]}"; grep -vE "^\s*$" "$log" | tail -60
  else
    echo "ok ${names[$i]}: $(grep -E "^Passing Tests" "$log" | tr -s ' ')"
  fi
done
if wait $tag; then echo "ok release tagging"; else fail=1; echo "FAILED release tagging"; tail -20 "$OUT/tag.log"; fi
exit $fail
