#!/usr/bin/env bash
# Arranca el juego en una ventana.
#
#   scripts/play.sh              escala por defecto (NEMO_SCALE en config.sh: 3 = 1080p)
#   scripts/play.sh 4            otra escala: 1 = original (640x448) … 4 = 2560x1792
#
# Los argumentos que van detrás se pasan a ps2run, por ejemplo: scripts/play.sh 3 --fullscreen
set -euo pipefail
source "$(dirname "$0")/config.sh"

run="$RECOMP_DIR/build/native-$GAME_NAME/ps2run"
saved="$NEMO_WORK/$GAME_NAME.play"
[ -x "$run" ] && [ -f "$saved" ] || { echo "No hay build del juego: ejecuta primero scripts/setup.sh y scripts/build.sh" >&2; exit 1; }

scale="$NEMO_SCALE"
if [[ "${1:-}" =~ ^[0-9]+$ ]]; then
  scale="$1"
  shift
fi
[[ "$scale" =~ ^[1-4]$ ]] || { echo "La escala va de 1 a 4 (has puesto $scale)" >&2; exit 1; }
export PS2_SCALE="$scale"

# Los argumentos que guardó build.sh, con rutas relativas a la carpeta de la herramienta.
read -ra args < "$saved"
cd "$RECOMP_DIR"
exec "$run" "${args[@]}" "$@"
