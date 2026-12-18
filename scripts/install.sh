#!/usr/bin/env bash
# Todo de una vez: la herramienta, el juego y las texturas HD.
#
#   scripts/install.sh /ruta/a/nemo.iso     la primera vez
#   scripts/install.sh                      para actualizar tras un git pull (recuerda la ISO)
#
# Se puede repetir sin miedo: las texturas ya hechas no se repiten.
set -euo pipefail
dir="$(cd "$(dirname "$0")" && pwd)"
iso_env="${NEMO_ISO:-}"
source "$dir/config.sh"

# La ISO: la de la línea de órdenes, si no la recordada, si no NEMO_ISO o ./nemo.iso.
remembered="$NEMO_WORK/iso-path"
if [ $# -ge 1 ]; then
  NEMO_ISO="$(realpath "$1")"
elif [ -z "$iso_env" ] && [ -f "$remembered" ] && [ ! -f "$NEMO_ISO" ]; then
  NEMO_ISO="$(cat "$remembered")"
fi
if [ ! -f "$NEMO_ISO" ]; then
  echo "No encuentro la ISO del juego ($NEMO_ISO)." >&2
  echo "Uso: scripts/install.sh /ruta/a/nemo.iso   (tu copia de Buscando a Nemo, versión NTSC-U SLUS-20628)" >&2
  exit 1
fi
export NEMO_ISO

# Lo que hace falta tener instalado, antes de pasar media hora compilando.
missing=()
for cmd in git clang++ cmake ninja python3 curl sha256sum; do
  command -v "$cmd" > /dev/null || missing+=("$cmd")
done
python3 -I -c 'import PIL' 2> /dev/null || missing+=("Pillow (python)")
if command -v pkg-config > /dev/null && ! pkg-config --exists sdl2; then missing+=("SDL2"); fi
if [ ${#missing[@]} -gt 0 ]; then
  echo "Falta: ${missing[*]}" >&2
  echo "En Arch/CachyOS: sudo pacman -S --needed git clang libc++ libc++abi cmake ninja python python-pillow sdl2 vulkan-icd-loader curl" >&2
  echo "En Debian/Ubuntu: sudo apt install git clang libc++-dev libc++abi-dev cmake ninja-build python3 python3-pil libsdl2-dev libvulkan1 curl" >&2
  exit 1
fi

mkdir -p "$NEMO_WORK"
echo "$NEMO_ISO" > "$remembered"
start=$SECONDS
step() { printf '\n=== [%s/3] %s\n' "$1" "$2"; }

step 1 "La herramienta (ps2-native-recomp y sus parches)"
"$dir/setup.sh" > "$NEMO_WORK/install-setup.log" 2>&1 || { echo "Ha fallado: mira $NEMO_WORK/install-setup.log" >&2; exit 1; }
grep -E '^(ps2-native-recomp en|aplicado|ya aplicado)' "$NEMO_WORK/install-setup.log" || true

step 2 "El juego: traducción a C++ y compilación (la primera vez tarda un buen rato)"
"$dir/build.sh" > "$NEMO_WORK/install-build.log" 2>&1 || { echo "Ha fallado: mira $NEMO_WORK/build-nemo.log" >&2; exit 1; }
grep -E 'patches, ' "$NEMO_WORK/install-build.log" || true

if [ "$NEMO_TEX_HD" = 1 ]; then
  step 3 "Texturas HD: el juego se reproduce solo, sin ventana, y la IA reescala lo que sale"
  "$dir/textures.sh" all || echo "Las texturas no han terminado bien; el juego funciona igual (mira arriba)." >&2
else
  step 3 "Texturas HD: desactivadas (NEMO_TEX_HD=0)"
fi

printf '\nListo en %d min. Para jugar:\n\n  scripts/play.sh\n\n' $(( (SECONDS - start + 59) / 60 ))
echo "F1 abre el menú: resolución, teclas y Smooth motion (imágenes a la frecuencia de tu pantalla)."
