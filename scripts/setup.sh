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

# Arreglos propios a la herramienta que aún no están upstream (tool-patches/ps2-native-recomp/*.patch).
repo="$(cd "$(dirname "$0")/.." && pwd)"
shopt -s nullglob
for p in "$repo"/tool-patches/ps2-native-recomp/*.patch; do
  if git -C "$RECOMP_DIR" apply --reverse --check "$p" 2> /dev/null; then
    echo "ya aplicado: $(basename "$p")"
  else
    git -C "$RECOMP_DIR" apply "$p"
    echo "aplicado:    $(basename "$p")"
  fi
done

cd "$RECOMP_DIR"
bash scripts/setup.sh --native-only
