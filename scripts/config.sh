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

# Resolución interna por defecto de scripts/play.sh (1 a 6). El juego dibuja campos de 224
# líneas, así que las líneas reales son 224 x la escala: 3 = 672 (borroso en 1080p),
# 5 = 1120 (lo justo para 1080p), 6 = 1344. En horizontal, 640 x la escala.
NEMO_SCALE="${NEMO_SCALE:-5}"

# Diagonal del teclado: square = en la esquina, como un mando de PS2 (Marlin nada igual de rápido
# en diagonal que recto). round = la del runtime original, un 27 % más lenta en este juego.
NEMO_KEY_DIAGONAL="${NEMO_KEY_DIAGONAL:-square}"

# Distorsión del agua: el juego copia la imagen desplazada por una rejilla ondulante y la mezcla
# sobre lo que tiene agua detrás. En alta resolución deja un borde de colores y una copia
# fantasma alrededor de los personajes. 0 = quitada (se mantiene el color del agua), 1 = como en
# la PS2. Solo al jugar (play.sh): no cambia la partida ni los tours.
NEMO_DISTORSION="${NEMO_DISTORSION:-0}"

# --- Texturas HD (docs/texturas-hd.md) ---------------------------------------
NEMO_TEX="$NEMO_WORK/textures"
NEMO_TEX_DUMP_DIR="$NEMO_TEX/dump"   # texturas originales volcadas (de los tours y al jugar)
NEMO_TEX_HD_DIR="$NEMO_TEX/hd"       # paquete HD generado
# 1 = play.sh vuelca las texturas nuevas que encuentres jugando (luego: scripts/textures.sh upscale).
NEMO_TEX_DUMP="${NEMO_TEX_DUMP:-1}"
# 1 = play.sh carga el paquete HD si existe.
NEMO_TEX_HD="${NEMO_TEX_HD:-1}"
# 1 = mientras juegas, las texturas nuevas se reescalan en segundo plano y pasan a HD en unos segundos
# (hace falta haber ejecutado scripts/textures.sh una vez, que descarga Real-ESRGAN).
NEMO_TEX_LIVE="${NEMO_TEX_LIVE:-1}"
# Tamaño de las texturas HD respecto a las originales: 4 (más nítido) o 2 (menos memoria).
NEMO_TEX_SCALE="${NEMO_TEX_SCALE:-4}"
# Modelo de Real-ESRGAN: realesrgan-x4plus (general) o realesrgan-x4plus-anime (más plano, tipo dibujo).
NEMO_TEX_MODEL="${NEMO_TEX_MODEL:-realesrgan-x4plus}"
# Memoria de vídeo para texturas HD (MB). Un nivel con x4 ocupa ~200 MB. Con x2, 256 sobra.
NEMO_TEX_VRAM_MB="${NEMO_TEX_VRAM_MB:-512}"

# Real-ESRGAN ncnn-vulkan (BSD-3, xinntao), funciona con cualquier GPU con Vulkan.
REALESRGAN_URL="https://github.com/xinntao/Real-ESRGAN/releases/download/v0.2.5.0/realesrgan-ncnn-vulkan-20220424-ubuntu.zip"
REALESRGAN_SHA256="e5aa6eb131234b87c0c51f82b89390f5e3e642b7b70f2b9bbe95b6a285a40c96"
REALESRGAN_DIR="$NEMO_WORK/tools/realesrgan"
