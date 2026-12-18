#!/usr/bin/env bash
# Texturas HD: volcar, reescalar con IA y ver el estado. Ver docs/texturas-hd.md.
#
#   scripts/textures.sh all       dump + upscale (lo normal la primera vez)
#   scripts/textures.sh dump      reproduce los tours de tours/ sin ventana y vuelca sus texturas
#   scripts/textures.sh upscale   reescala las texturas volcadas que aún no estén en el paquete HD
#   scripts/textures.sh status    cuántas texturas hay volcadas y en el paquete
#   scripts/textures.sh redo      rehace el paquete HD entero (tras cambiar NEMO_TEX_MODEL o NEMO_TEX_SCALE)
set -euo pipefail
source "$(dirname "$0")/config.sh"
repo="$(cd "$(dirname "$0")/.." && pwd)"

count() { [ -f "$1/textures_index.tsv" ] && grep -vc '^#' "$1/textures_index.tsv" || echo 0; }

need_build() {
  [ -x "$RECOMP_DIR/build/native-$GAME_NAME/ps2run" ] && [ -f "$NEMO_WORK/$GAME_NAME.play" ] ||
    { echo "No hay build del juego: ejecuta primero scripts/setup.sh y scripts/build.sh" >&2; exit 1; }
}

# Real-ESRGAN ncnn-vulkan: se descarga una vez y se comprueba su hash.
need_esrgan() {
  local bin="$REALESRGAN_DIR/realesrgan-ncnn-vulkan"
  [ -x "$bin" ] && return
  local zip="$NEMO_WORK/tools/realesrgan.zip"
  mkdir -p "$NEMO_WORK/tools"
  echo "Descargando Real-ESRGAN ncnn-vulkan..."
  curl -fL --progress-bar -o "$zip.tmp" "$REALESRGAN_URL"
  echo "$REALESRGAN_SHA256  $zip.tmp" | sha256sum -c --quiet - ||
    { rm -f "$zip.tmp"; echo "El fichero descargado no coincide con el hash esperado" >&2; exit 1; }
  mv "$zip.tmp" "$zip"
  rm -rf "$REALESRGAN_DIR"
  mkdir -p "$REALESRGAN_DIR"
  python3 -I -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extractall(sys.argv[2])' "$zip" "$REALESRGAN_DIR"
  chmod +x "$bin"
}

need_pillow() {
  python3 -I -c 'import PIL' 2> /dev/null ||
    { echo "Falta Pillow para Python (Arch/CachyOS: sudo pacman -S python-pillow; Debian/Ubuntu: sudo apt install python3-pil)" >&2; exit 1; }
}

dump() {
  need_build
  shopt -s nullglob
  local tours=("$repo"/tours/*.inputs)
  [ ${#tours[@]} -gt 0 ] || { echo "No hay tours en tours/"; return; }
  [ "$NEMO_WIDESCREEN" = 1 ] || echo "Aviso: los tours se grabaron con NEMO_WIDESCREEN=1; con otro build pueden desviarse." >&2

  # La orden de play.sh, sin ventana ni tarjeta: cada tour empieza con una tarjeta nueva.
  local saved=() base=()
  read -ra saved < "$NEMO_WORK/$GAME_NAME.play"
  local skip=0
  for x in "${saved[@]}"; do
    if [ $skip = 1 ]; then skip=0; continue; fi
    case "$x" in
      --window) ;;
      --memcard) skip=1 ;;
      *) base+=("$x") ;;
    esac
  done

  mkdir -p "$NEMO_TEX_DUMP_DIR"
  local before; before=$(count "$NEMO_TEX_DUMP_DIR")
  local failed=0
  for t in "${tours[@]}"; do
    local tmp extra=(); tmp="$(mktemp -d)"
    echo "== $(basename "$t")"
    # Los tours nivel-* se grabaron con todos los niveles abiertos (scripts/tour.sh nivel N).
    case "$(basename "$t")" in nivel-*) extra=(--patches "$repo/tours/niveles-abiertos.patches") ;; esac
    # PS2_EE_LIVE: código que el build aún no tiene se traduce al vuelo, como en la ventana (sin
    # ventana el runtime se pararía en él; un build recién hecho no conoce todo el código).
    (cd "$RECOMP_DIR" && PS2_EE_LIVE=1 PS2_TEX_DUMP="$NEMO_TEX_DUMP_DIR" "$RECOMP_DIR/build/native-$GAME_NAME/ps2run" "${base[@]}" "${extra[@]}" \
        --memcard "$tmp/card.ps2" --quick-dir "$tmp" --replay "$t" --replay-continue > "$tmp/log" 2>&1) || true
    if grep -q 'same to the end' "$tmp/log"; then
      echo "   igual hasta el final"
    else
      failed=1
      grep -m1 -E 'DIFFERENT|went another way' "$tmp/log" | sed 's/^/   /' || echo "   no ha terminado bien: mira $tmp/log"
    fi
    cp "$tmp/log" "$NEMO_TEX/dump-$(basename "$t" .inputs).log"
    rm -rf "$tmp"
  done
  echo "Texturas volcadas: $(count "$NEMO_TEX_DUMP_DIR") ($(( $(count "$NEMO_TEX_DUMP_DIR") - before )) nuevas)"
  [ $failed = 0 ] || echo "Algún tour se ha desviado: lo volcado hasta ahí sirve; juega esa parte con scripts/play.sh para completar." >&2
}

upscale() {
  need_pillow
  need_esrgan
  python3 -I "$repo/tools/upscale_textures.py" --dump "$NEMO_TEX_DUMP_DIR" --out "$NEMO_TEX_HD_DIR" \
    --esrgan "$REALESRGAN_DIR/realesrgan-ncnn-vulkan" --model "$NEMO_TEX_MODEL" --scale "$NEMO_TEX_SCALE" "$@"
}

case "${1:-}" in
  dump) dump ;;
  upscale) upscale ;;
  redo) upscale --redo ;;
  all) dump; upscale ;;
  status)
    echo "Volcadas:     $(count "$NEMO_TEX_DUMP_DIR")  ($NEMO_TEX_DUMP_DIR)"
    echo "Paquete HD:   $(count "$NEMO_TEX_HD_DIR")  ($NEMO_TEX_HD_DIR)"
    ;;
  *) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
