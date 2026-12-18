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

# Parches de la comunidad de PCSX2 (github.com/PCSX2/pcsx2_patches), fijados a un commit.
# No llevan licencia, así que no se copian al repo: build.sh los descarga al compilar.
PCSX2_PATCHES_COMMIT="1b2f9080d45ea626df84b818bcedf23c6edd635b"
PCSX2_PATCH_FILE="SLUS-20628_1E70F18D.pnach"

# 1 = pantalla panorámica 16:9 (parche "Widescreen 16:9" de Arapapa). 0 = 4:3 original.
NEMO_WIDESCREEN="${NEMO_WIDESCREEN:-1}"

# Resolución interna por defecto de scripts/play.sh: el juego dibuja a 640x448 por esta escala.
# 3 = 1920x1344, lo justo para 1080p. 4 = 2560x1792, para 1440p o como supersampling en 1080p.
NEMO_SCALE="${NEMO_SCALE:-3}"
