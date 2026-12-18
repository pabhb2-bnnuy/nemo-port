#!/usr/bin/env bash
# Traduce el juego a C++ y compila el ejecutable nativo.
# Aplica todos los parches de patches/*.pnach. Los argumentos extra se pasan a port.sh,
# por ejemplo: scripts/build.sh --widescreen   o   scripts/build.sh --no-explore
set -euo pipefail
source "$(dirname "$0")/config.sh"

[ -f "$NEMO_ISO" ] || { echo "No encuentro la ISO: $NEMO_ISO (usa NEMO_ISO=/ruta/al/disco.iso)" >&2; exit 1; }
[ -d "$RECOMP_DIR" ] || { echo "Primero ejecuta scripts/setup.sh" >&2; exit 1; }

repo="$(cd "$(dirname "$0")/.." && pwd)"
args=()
shopt -s nullglob
for p in "$repo"/patches/*.pnach; do args+=(--pnach "$p"); done

cd "$RECOMP_DIR"
bash scripts/port.sh "$GAME_NAME" "$NEMO_ISO" --native-only "${args[@]}" "$@" 2>&1 | tee "$NEMO_WORK/build-$GAME_NAME.log"
