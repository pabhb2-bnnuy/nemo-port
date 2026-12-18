#!/usr/bin/env bash
# Arranca el juego en una ventana.
#
#   scripts/play.sh              escala por defecto (NEMO_SCALE en config.sh: 5 = 1080p)
#   scripts/play.sh 6            otra escala, de 1 (la original) a 6 (líneas reales: 224 x escala)
#
# Los argumentos que van detrás se pasan a ps2run, por ejemplo: scripts/play.sh 3 --fullscreen
#
# Texturas HD: el paquete (scripts/textures.sh) se carga solo. Mientras juegas, las texturas que aún no
# tenga se vuelcan y se reescalan en segundo plano: pasan a HD en unos segundos, sin reiniciar
# (NEMO_TEX_LIVE=0 lo desactiva; NEMO_TEX_DUMP=0 desactiva también el volcado).
set -euo pipefail
source "$(dirname "$0")/config.sh"
repo="$(cd "$(dirname "$0")/.." && pwd)"

run="$RECOMP_DIR/build/native-$GAME_NAME/ps2run"
saved="$NEMO_WORK/$GAME_NAME.play"
[ -x "$run" ] && [ -f "$saved" ] || { echo "No hay build del juego: ejecuta primero scripts/setup.sh y scripts/build.sh" >&2; exit 1; }

scale="$NEMO_SCALE"
if [[ "${1:-}" =~ ^[0-9]+$ ]]; then
  scale="$1"
  shift
fi
[[ "$scale" =~ ^[1-6]$ ]] || { echo "La escala va de 1 a 6 (has puesto $scale)" >&2; exit 1; }
export PS2_SCALE="$scale"
export PS2_KEY_DIAGONAL="$NEMO_KEY_DIAGONAL"
# El parche de patches/arreglos.pnach quita el temblor entrelazado: sin él hace falta la mezcla.
export PS2_NO_DEINTERLACE=1

if [ "$NEMO_TEX_DUMP" = 1 ]; then
  mkdir -p "$NEMO_TEX_DUMP_DIR"
  export PS2_TEX_DUMP="$NEMO_TEX_DUMP_DIR"
fi
if [ "$NEMO_TEX_HD" = 1 ]; then
  mkdir -p "$NEMO_TEX_HD_DIR"
  export PS2_TEX_OVERRIDES="$NEMO_TEX_HD_DIR"
  export PS2_TEX_OVERRIDE_MB="$NEMO_TEX_VRAM_MB"
  export PS2_TEX_WATCH=1  # el juego lee las líneas nuevas del índice HD mientras corre
  hd=0
  [ -f "$NEMO_TEX_HD_DIR/textures_index.tsv" ] && hd=$(grep -vc '^#' "$NEMO_TEX_HD_DIR/textures_index.tsv" || true)
  echo "Texturas HD: $hd en $NEMO_TEX_HD_DIR"
fi

# Reescalado en segundo plano: cuando el juego vuelca texturas nuevas, las reescala con prioridad baja.
# Termina con el juego (exec deja el mismo número de proceso).
esrgan="$REALESRGAN_DIR/realesrgan-ncnn-vulkan"
if [ "$NEMO_TEX_LIVE" = 1 ] && [ "$NEMO_TEX_DUMP" = 1 ] && [ "$NEMO_TEX_HD" = 1 ]; then
  if [ -x "$esrgan" ] && python3 -I -c 'import PIL' 2> /dev/null; then
    game=$$
    (
      index="$NEMO_TEX_DUMP_DIR/textures_index.tsv"
      last=""
      while kill -0 "$game" 2> /dev/null; do
        sleep 3
        now=$(stat -c %s "$index" 2> /dev/null || echo 0)
        [ "$now" = "$last" ] && continue
        last=$now
        nice -n 15 python3 -I "$repo/tools/upscale_textures.py" \
          --dump "$NEMO_TEX_DUMP_DIR" --out "$NEMO_TEX_HD_DIR" --esrgan "$esrgan" \
          --model "$NEMO_TEX_MODEL" --scale "$NEMO_TEX_SCALE" >> "$NEMO_TEX/live-upscale.log" 2>&1 || true
      done
    ) &
  else
    echo "Texturas nuevas en HD al momento: desactivado hasta ejecutar scripts/textures.sh una vez"
  fi
fi

# Los argumentos que guardó build.sh, con rutas relativas a la carpeta de la herramienta.
read -ra args < "$saved"
# patches/sin-distorsion.patches: amplitud 0 en la rejilla de distorsión del agua (ver config.sh).
[ "$NEMO_DISTORSION" = 1 ] || args+=(--patches "$repo/patches/sin-distorsion.patches")
cd "$RECOMP_DIR"
exec "$run" "${args[@]}" "$@"
