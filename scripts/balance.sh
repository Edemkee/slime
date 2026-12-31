#!/usr/bin/env bash
# Plays the whole game with several scripted players at once.
# Usage: scripts/balance.sh [seeds] [key=value ...], e.g. scripts/balance.sh 6 delay=0.32 wall=55
# Full logs (with verbose=1) are kept in $OUT, default /tmp/balance.
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
OUT="${OUT:-/tmp/balance}"; mkdir -p "$OUT"
n="${1:-6}"; shift || true
for s in $(seq 1 "$n"); do
  "$GODOT" --headless -s tools/balance.gd -- "seed=$s" "$@" > "$OUT/$s.txt" 2>&1 &
done
wait
for s in $(seq 1 "$n"); do grep -hE "^seed|ERROR" "$OUT/$s.txt" || echo "seed $s: no report"; done
