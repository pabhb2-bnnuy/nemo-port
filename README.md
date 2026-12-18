# nemo-port

Port nativo para Linux de **Buscando a Nemo** (PS2, NTSC-U, `SLUS-20628`) mediante
**recompilación estática**: el código del procesador principal de la PS2 se traduce a C++ y
se compila como un programa nativo, sin emulador.

> **Este repo no contiene nada del juego.** Necesitas tu propia copia del disco. El
> `.gitignore` bloquea la ISO, los ficheros extraídos, la BIOS, las partidas y el C++
> generado (que es código del juego traducido).

## Objetivos

1. Jugar el juego completo de forma nativa en Linux.
2. Mejoras: más resolución, 60 fps, 16:9.
3. Mantenerlo gestionable: builds reproducibles, cambios documentados y versionados.

## Cómo funciona

Usamos [ps2-native-recomp](https://github.com/exoteric33/ps2-native-recomp) (MIT), fijado a un
commit en [`scripts/config.sh`](scripts/config.sh). Este repo aporta lo propio del juego:
scripts, parches y documentación. La herramienta, el juego traducido y los builds viven en
una carpeta de trabajo **fuera del repo** (por defecto `../nemo-work`).

```
nemo-port/                 ← este repo (público)
├── scripts/               setup, build y configuración
├── patches/               parches .pnach propios (60 fps, 16:9…)
├── tool-patches/          arreglos a ps2-native-recomp pendientes de entrar upstream
├── tools/                 reescalado de texturas con IA
├── tours/                 grabaciones de mandos para volcar las texturas automáticamente
└── docs/                  análisis y notas del port
../nemo-work/              ← fuera del repo, nunca se sube
├── ps2-native-recomp/     herramienta + juego traducido + builds
├── textures/              texturas volcadas y paquete HD
├── tools/                 Real-ESRGAN
└── *.log
```

## Requisitos

Linux x86-64, git, clang (con libc++), CMake, Ninja, Python 3, SDL2 y un driver Vulkan.
En Arch/CachyOS:

```sh
sudo pacman -S --needed git clang libc++ libc++abi cmake ninja python python-pillow sdl2 vulkan-icd-loader
```

## Uso

```sh
# 1. Descarga y compila la herramienta (una vez, o al cambiar el commit fijado)
scripts/setup.sh

# 2. Traduce y compila el juego (la ISO por defecto es ./nemo.iso)
NEMO_ISO=/ruta/a/nemo.iso scripts/build.sh

# 3. Opcional: genera tu paquete de texturas HD (~2 min, ver docs/texturas-hd.md)
scripts/textures.sh all
```

Para jugar:

```sh
scripts/play.sh                  # 1080p (escala 3, 1920x1344 internos), 16:9
scripts/play.sh 4                # escala 4 (1440p, o supersampling en 1080p)
scripts/play.sh 3 --fullscreen   # lo que vaya detrás se pasa a ps2run
```

El build aplica por defecto el parche panorámico 16:9 de la comunidad de PCSX2 (autor:
Arapapa). Para el 4:3 original: `NEMO_WIDESCREEN=0 scripts/build.sh`.

Controles:

| Tecla | Qué hace |
|---|---|
| **W A S D** | Stick izquierdo |
| **Esc** | Start |
| **Espacio**, **E**, **Q**, **F**, **Shift** y botones del ratón | Botones del juego |
| **F1** | Menú rápido: teclas, resolución y **Smooth motion** (imágenes a la frecuencia de tu pantalla, p. ej. 180 Hz) |
| **F11** | Pantalla completa |
| **F5** / **F8** | Guardar / cargar estado |

Un mando funciona también; conéctalo antes de arrancar.

## Estado

Ver [docs/estado.md](docs/estado.md).

## Documentación

- [docs/analisis-elf.md](docs/analisis-elf.md): análisis del ejecutable y del disco.
- [docs/herramientas.md](docs/herramientas.md): recompiladores de PS2 existentes y por qué usamos este.
- [docs/estado.md](docs/estado.md): qué funciona y qué no.
- [docs/texturas-hd.md](docs/texturas-hd.md): texturas HD con IA y cómo grabar tours.

## Licencia

El código y la documentación de este repo están bajo licencia [MIT](LICENSE). No cubre el
juego ni nada derivado de él.

## Aviso legal

Proyecto no oficial, sin relación con Disney, Pixar, THQ ni Traveller's Tales. *Finding Nemo*
y sus personajes son propiedad de sus titulares. Solo para uso con una copia legítima del juego.
