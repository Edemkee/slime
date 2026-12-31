#!/usr/bin/env bash
# Downloads the pinned Godot build for Linux (used by CI) and prints the path of the binary.
# Usage: GODOT="$(scripts/get_godot.sh)"
set -euo pipefail
VERSION="4.7.2-stable"
DIR="${GODOT_DIR:-$HOME/.cache/godot}"
NAME="Godot_v${VERSION}_linux.x86_64"
if [ ! -x "$DIR/$NAME" ]; then
  mkdir -p "$DIR"
  curl -fsSL --retry 3 -o "$DIR/godot.zip" "https://github.com/godotengine/godot/releases/download/${VERSION}/${NAME}.zip"
  unzip -oq "$DIR/godot.zip" -d "$DIR"
  rm "$DIR/godot.zip"
  chmod +x "$DIR/$NAME"
fi
echo "$DIR/$NAME"
