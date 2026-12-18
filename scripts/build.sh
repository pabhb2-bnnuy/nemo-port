#!/usr/bin/env bash
# Traduce el juego a C++ y compila el ejecutable nativo.
#
# Aplica:
#   - el parche 16:9 de la comunidad de PCSX2 (salvo con NEMO_WIDESCREEN=0),
#   - todos los parches propios de patches/*.pnach.
# Los argumentos extra se pasan a port.sh, por ejemplo: scripts/build.sh --no-explore
set -euo pipefail
source "$(dirname "$0")/config.sh"

[ -f "$NEMO_ISO" ] || { echo "No encuentro la ISO: $NEMO_ISO (usa NEMO_ISO=/ruta/al/disco.iso)" >&2; exit 1; }
[ -d "$RECOMP_DIR" ] || { echo "Primero ejecuta scripts/setup.sh" >&2; exit 1; }

repo="$(cd "$(dirname "$0")/.." && pwd)"
args=()

if [ "$NEMO_WIDESCREEN" = 1 ]; then
  community="$NEMO_WORK/pcsx2_patches/$PCSX2_PATCHES_COMMIT/$PCSX2_PATCH_FILE"
  if [ ! -f "$community" ]; then
    mkdir -p "$(dirname "$community")"
    curl -fsSL -o "$community.tmp" \
      "https://raw.githubusercontent.com/PCSX2/pcsx2_patches/$PCSX2_PATCHES_COMMIT/patches/$PCSX2_PATCH_FILE"
    mv "$community.tmp" "$community"
  fi
  args+=(--pnach "$community" --pnach-section "Widescreen 16:9")
fi

shopt -s nullglob
for p in "$repo"/patches/*.pnach; do args+=(--pnach "$p"); done

log="$NEMO_WORK/build-$GAME_NAME.log"
cd "$RECOMP_DIR"
bash scripts/port.sh "$GAME_NAME" "$NEMO_ISO" --native-only "${args[@]}" "$@" 2>&1 | tee "$log"

# port.sh termina con la orden exacta para jugar (ejecutable parcheado, --widescreen, --patches…).
# play.sh la usa tal cual: se guardan sus argumentos, sin el programa.
play_line="$(grep '^Play it natively:' "$log" | tail -1 | sed -E 's/^Play it natively: +[^ ]+ //')"
[ -n "$play_line" ] || { echo "port.sh no ha dado la orden para jugar; mira $log" >&2; exit 1; }
printf '%s\n' "$play_line" > "$NEMO_WORK/$GAME_NAME.play"
rm -f "$NEMO_WORK/$GAME_NAME.widescreen"
