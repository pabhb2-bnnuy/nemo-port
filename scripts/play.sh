#!/usr/bin/env bash
# Arranca el juego en una ventana.
#
#   scripts/play.sh              resolución original
#   scripts/play.sh 2            el doble de resolución (1 a 8; cuanto más, más GPU necesita)
#
# Los argumentos que van detrás se pasan a ps2run, por ejemplo: scripts/play.sh 2 --fullscreen
set -euo pipefail
source "$(dirname "$0")/config.sh"

game="$RECOMP_DIR/games/$GAME_NAME"
run="$RECOMP_DIR/build/native-$GAME_NAME/ps2run"
[ -x "$run" ] || { echo "No hay build del juego: ejecuta primero scripts/setup.sh y scripts/build.sh" >&2; exit 1; }

if [[ "${1:-}" =~ ^[1-8]$ ]]; then
  export PS2_SCALE="$1"
  shift
fi

exec "$run" --disc "$game/disc.iso" --window --game-dir "$game" --memcard "$game/$GAME_NAME.ps2" "$@"
