#!/usr/bin/env bash
# Tours: grabaciones de mandos desde el encendido que recorren el juego. scripts/textures.sh dump
# los reproduce sin ventana para volcar las texturas sin que cada usuario tenga que jugarlo todo.
#
#   scripts/tour.sh nivel N         graba un tour del nivel N (1-18) con todos los niveles abiertos
#   scripts/tour.sh record NOMBRE   juegas en una ventana; al cerrar se comprueba y se guarda en tours/NOMBRE.inputs
#   scripts/tour.sh verify          reproduce todos los tours y dice si van igual que al grabarlos
#
# Al grabar: empieza una tarjeta de memoria nueva (no carga tus partidas) y NO uses F5/F8
# (guardar/cargar estado): un tour tiene que poder reproducirse desde el encendido.
# Los tours llamados nivel-* se graban y reproducen con tours/niveles-abiertos.patches.
set -euo pipefail
source "$(dirname "$0")/config.sh"
repo="$(cd "$(dirname "$0")/.." && pwd)"
run="$RECOMP_DIR/build/native-$GAME_NAME/ps2run"
saved="$NEMO_WORK/$GAME_NAME.play"
[ -x "$run" ] && [ -f "$saved" ] || { echo "No hay build del juego: ejecuta primero scripts/setup.sh y scripts/build.sh" >&2; exit 1; }

# La orden de play.sh sin --memcard (y sin --window si $1 = headless).
base_args() {
  local saved_args=() skip=0
  read -ra saved_args < "$saved"
  for x in "${saved_args[@]}"; do
    if [ $skip = 1 ]; then skip=0; continue; fi
    case "$x" in
      --memcard) skip=1 ;;
      --window) [ "${1:-}" = headless ] || printf '%s\n' "$x" ;;
      *) printf '%s\n' "$x" ;;
    esac
  done
}

# Los tours nivel-* llevan los niveles abiertos (tours/niveles-abiertos.patches), al grabar y al reproducir.
extra_args() {
  case "$(basename "$1")" in
    nivel-*) printf '%s\n' --patches "$repo/tours/niveles-abiertos.patches" ;;
  esac
}

# Nombres de los niveles, en el orden de la selección de nivel.
niveles=(going-to-school field-trip the-drop-off mask-chase catch-dory minefield submarine hide-and-seek
  mask-search anglerfish-chase mount-wannahockaloogie jellyfish-race training-with-gill
  east-australian-current the-plan whale-chase treatment-plant fishing-net-rescue)

# Reproduce un tour sin ventana con una tarjeta nueva. Devuelve 0 si va igual hasta el final.
replay() {
  local tmp args=()
  tmp="$(mktemp -d)"
  mapfile -t args < <(base_args headless; extra_args "$2")
  (cd "$RECOMP_DIR" && PS2_EE_LIVE=1 "$run" "${args[@]}" --memcard "$tmp/card.ps2" --quick-dir "$tmp" --replay "$1" > "$tmp/log" 2>&1) || true
  if grep -q 'same to the end' "$tmp/log"; then
    rm -rf "$tmp"
    return 0
  fi
  grep -m1 -E 'DIFFERENT|went another way' "$tmp/log" >&2 || echo "   no ha terminado bien: mira $tmp/log" >&2
  return 1
}

# Quita del encabezado todo lo que dependa de este ordenador (rutas con tu carpeta personal).
sanitize() {
  python3 -I - "$1" "$2" <<'EOF'
import sys
src, dst = sys.argv[1], sys.argv[2]
fixed = {'program': 'program games/nemo/patched/SLUS_206.28', 'game-dir': 'game-dir games/nemo', 'disc': 'disc games/nemo/disc.iso'}
out = []
for line in open(src, encoding='utf-8'):
    key = line.split(' ', 1)[0]
    if key in fixed:
        line = fixed[key] + '\n'
    elif line.startswith('h ') or line.startswith('p1 ') or line.startswith('p2 '):
        pass
    elif '/' in line or '\\' in line:
        sys.exit(f'encabezado con una ruta que no sé limpiar: {line.strip()}')
    out.append(line)
open(dst, 'w', encoding='utf-8').writelines(out)
EOF
}

if [ "${1:-}" = nivel ]; then
  n="${2:-}"
  [[ "$n" =~ ^[0-9]+$ ]] && [ "$n" -ge 1 ] && [ "$n" -le ${#niveles[@]} ] || { echo "Uso: scripts/tour.sh nivel N (1-${#niveles[@]})" >&2; exit 1; }
  set -- record "$(printf 'nivel-%02d-%s' "$n" "${niveles[$((n-1))]}")"
  echo "Todos los niveles están abiertos. En el menú: New Game, pulsa → $((n-1)) veces hasta el nivel $n y ✕ Play."
  echo "Juega un par de minutos por el nivel (zonas distintas, enemigos, objetos) y cierra la ventana."
fi

case "${1:-}" in
  record)
    name="${2:-}"
    [[ "$name" =~ ^[a-z0-9][a-z0-9-]*$ ]] || { echo "Uso: scripts/tour.sh record NOMBRE (minúsculas, números y guiones)" >&2; exit 1; }
    dest="$repo/tours/$name.inputs"
    [ ! -e "$dest" ] || { echo "Ya existe $dest" >&2; exit 1; }
    tmp="$(mktemp -d)"
    mapfile -t args < <(base_args; extra_args "$name")
    echo "Grabando el tour '$name'. Juega la parte que quieras cubrir y cierra la ventana. No uses F5/F8."
    mkdir -p "$NEMO_TEX_DUMP_DIR"
    (cd "$RECOMP_DIR" && PS2_SCALE="$NEMO_SCALE" PS2_KEY_DIAGONAL="$NEMO_KEY_DIAGONAL" PS2_TEX_DUMP="$NEMO_TEX_DUMP_DIR" "$run" "${args[@]}" \
        --memcard "$tmp/card.ps2" --quick-dir "$tmp" --record "$tmp/tour.inputs") || true
    [ -s "$tmp/tour.inputs" ] || { echo "No se ha grabado nada" >&2; exit 1; }
    sanitize "$tmp/tour.inputs" "$tmp/clean.inputs"
    echo "Comprobando que el tour se reproduce igual sin ventana..."
    if replay "$tmp/clean.inputs" "$name"; then
      mkdir -p "$repo/tours"
      cp "$tmp/clean.inputs" "$dest"
      rm -rf "$tmp"
      echo "Guardado: tours/$name.inputs ($(grep -c '^h ' "$dest") comprobaciones)"
    else
      echo "El tour no se reproduce igual; no se guarda. La grabación está en $tmp" >&2
      exit 1
    fi
    ;;
  verify)
    shopt -s nullglob
    bad=0
    for t in "$repo"/tours/*.inputs; do
      printf '%-40s ' "$(basename "$t")"
      if replay "$t" "$t"; then echo "igual hasta el final"; else bad=1; fi
    done
    exit $bad
    ;;
  *) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
