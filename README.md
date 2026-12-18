# nemo-port

Port nativo para Linux de **Buscando a Nemo** (PS2, NTSC-U, `SLUS-20628`) mediante
**recompilación estática**: el código del procesador principal de la PS2 se traduce a C++ y
se compila como un programa nativo, sin emulador.

> **Este repo no contiene nada del juego.** Necesitas tu propia copia del disco. El
> `.gitignore` bloquea la ISO, los ficheros extraídos, la BIOS, las partidas y el C++
> generado (que es código del juego traducido).

## Objetivos

1. Jugar el juego completo de forma nativa en Linux.
2. Mejoras: más resolución, 16:9, texturas HD con IA, movimiento suave a la frecuencia de tu
   pantalla (120, 144, 180 Hz…).
3. Fácil para cualquiera: una orden con tu ISO y a jugar; nadie tiene que grabar ni ajustar nada.
4. Mantenerlo gestionable: builds reproducibles, cambios documentados y versionados.

## Qué tienes al instalarlo

- El juego nativo a 1080p reales (o más) y en 16:9, a 60 imágenes por segundo.
- Texturas HD generadas con IA desde tu propio disco. Las que falten pasan a HD solas mientras
  juegas, en unos segundos.
- **120 o 180 fps reales** (menú F1 → *Smooth motion* + *Drawn between*): el juego vuelve a
  dibujar cada imagen 1 o 2 veces con cada objeto movido parte del camino hacia su sitio
  siguiente. Son imágenes dibujadas, no inventadas: sin halos ni manchas. El juego sigue a su
  ritmo de 60 pasos por segundo, nada va más rápido.
- Arreglos sobre el original: sin estela al moverse rápido, sin el borde de colores que la
  distorsión del agua deja alrededor de los personajes, el pez de los menús ya no se queda en
  pantalla con el 16:9, y la diagonal del teclado va igual de rápida que con mando.

## Cómo funciona

Usamos [ps2-native-recomp](https://github.com/exoteric33/ps2-native-recomp) (MIT), fijado a un
commit en [`scripts/config.sh`](scripts/config.sh). Este repo aporta lo propio del juego:
scripts, parches y documentación. La herramienta, el juego traducido y los builds viven en
una carpeta de trabajo **fuera del repo** (por defecto `../nemo-work`).

```
nemo-port/                 ← este repo (público)
├── scripts/               install, play y el resto de pasos; config.sh con los ajustes
├── patches/               parches .pnach propios (arreglos del juego)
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

Una sola orden lo prepara todo: descarga y compila la herramienta, traduce y compila el juego
desde tu ISO y genera las texturas HD. La primera vez tarda un buen rato; no hay que jugar ni
grabar nada.

```sh
scripts/install.sh /ruta/a/nemo.iso
```

Para actualizar tras un `git pull`, `scripts/install.sh` otra vez (recuerda la ISO; las texturas
ya hechas no se repiten). Los pasos por separado siguen ahí: `scripts/setup.sh`,
`scripts/build.sh` y `scripts/textures.sh all` (ver [docs/texturas-hd.md](docs/texturas-hd.md)).

Para jugar:

```sh
scripts/play.sh                  # 1080p (escala 5: 1120 líneas reales), 16:9
scripts/play.sh 6                # escala 6 (1344 líneas reales; 3 si tu GPU va justa)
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
| **F1** | Menú rápido: teclas, resolución, **Smooth motion** y **Drawn between** (120/180 fps reales, ver abajo) |
| **F11** | Pantalla completa |
| **F5** / **F8** | Guardar / cargar estado |

Un mando funciona también; conéctalo antes de arrancar.

**Más de 60 fps.** En el menú F1 pon *Smooth motion* en *on* y *Drawn between* en 1 (120 fps)
o 2 (180 fps); se guarda en `keys.ini` (`smooth = on`, `between = 1`). Cada imagen intermedia
cuesta a la tarjeta gráfica una imagen entera más, así que quizá haga falta bajar la escala: con
una RX 6800 XT van bien 4x con 1 intermedia y 3x con 2. Si la tarjeta no llega, esa imagen va sin
intermedias y el juego no se ralentiza. Con *Drawn between* en *off*, Smooth motion inventa las
intermedias a partir de dos imágenes (más barato, pero con halos).

## Estado

Ver [docs/estado.md](docs/estado.md).

## Documentación

- [docs/analisis-elf.md](docs/analisis-elf.md): análisis del ejecutable y del disco.
- [docs/herramientas.md](docs/herramientas.md): recompiladores de PS2 existentes y por qué usamos este.
- [docs/estado.md](docs/estado.md): qué funciona y qué no.
- [docs/texturas-hd.md](docs/texturas-hd.md): texturas HD con IA y, para mantenedores, cómo grabar tours.
- [tool-patches/README.md](tool-patches/README.md): los cambios a ps2-native-recomp.
- [patches/README.md](patches/README.md): los arreglos al juego.

## Licencia

El código y la documentación de este repo están bajo licencia [MIT](LICENSE). No cubre el
juego ni nada derivado de él.

## Aviso legal

Proyecto no oficial, sin relación con Disney, Pixar, THQ ni Traveller's Tales. *Finding Nemo*
y sus personajes son propiedad de sus titulares. Solo para uso con una copia legítima del juego.
