#!/usr/bin/env bash
# Plays the whole game with several scripted players at once. Usage: scripts/balance.sh [seeds] [extra key=value ...]
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
n="${1:-6}"; shift || true
for s in $(seq 1 "$n"); do
  timeout "${LIMIT:-90}" "$GODOT" --headless -s tools/balance.gd -- "seed=$s" "$@" 2>&1 | grep -E "^seed|ERROR|min  run|----" > "/tmp/balance_$s.txt" &
done
wait
for s in $(seq 1 "$n"); do grep -h "^seed" "/tmp/balance_$s.txt" || { echo "seed $s: did not finish"; tail -1 "/tmp/balance_$s.txt"; }; done
