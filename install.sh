#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nono/profiles"

mkdir -p "$TARGET_DIR"

for profile in "$SCRIPT_DIR"/*.json; do
    name="$(basename "$profile")"
    ln -sfn "$profile" "$TARGET_DIR/$name"
    echo "linked $TARGET_DIR/$name -> $profile"
done
