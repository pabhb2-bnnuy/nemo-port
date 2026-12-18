# Configuración común de los scripts. Se puede sobrescribir con variables de entorno.

# Carpeta de trabajo FUERA del repo: herramientas, juego traducido y builds.
# Nada de lo que hay ahí se sube a GitHub.
NEMO_WORK="${NEMO_WORK:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/nemo-work}"

# Imagen del disco (la tuya: SLUS-20628, Buscando a Nemo NTSC-U).
NEMO_ISO="${NEMO_ISO:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/nemo.iso}"

# Recompilador, fijado a un commit concreto para que los builds sean reproducibles.
# Para actualizar: cambia el commit, ejecuta scripts/setup.sh y vuelve a probar el juego.
RECOMP_REPO="https://github.com/exoteric33/ps2-native-recomp.git"
RECOMP_COMMIT="041bc897304148e6a39578b00655781008d6cdef"
RECOMP_DIR="$NEMO_WORK/ps2-native-recomp"

GAME_NAME="nemo"
