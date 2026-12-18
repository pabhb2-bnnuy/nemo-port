#!/usr/bin/env bash
# Descarga ps2-native-recomp en el commit fijado y compila el traductor y el runtime.
set -euo pipefail
source "$(dirname "$0")/config.sh"

mkdir -p "$NEMO_WORK"
if [ ! -d "$RECOMP_DIR/.git" ]; then
  git clone "$RECOMP_REPO" "$RECOMP_DIR"
fi
git -C "$RECOMP_DIR" fetch --quiet origin
git -C "$RECOMP_DIR" checkout --quiet "$RECOMP_COMMIT"
echo "ps2-native-recomp en $(git -C "$RECOMP_DIR" log -1 --format='%h (%ad)' --date=short)"

cd "$RECOMP_DIR"
bash scripts/setup.sh --native-only
