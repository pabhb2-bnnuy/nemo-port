# Estado del port

## 2026-12-18: primer build (ps2-native-recomp `041bc89`)

| Paso | Resultado |
|---|---|
| Compilar la herramienta (`scripts/setup.sh`) | ✅ |
| Traducir el EE a C++ y compilar (`scripts/build.sh`) | ✅ en ~2 min; binario nativo de 139 MB |
| Microprogramas VU1 | 537 encontrados; los que no se pueden traducir van al intérprete |
| CRC del juego (para parches PCSX2) | `1E70F18D` → los parches se llaman `SLUS-20628_1E70F18D.pnach` |
| **Arranque** | ❌ **Se queda atascado tras abrir `GAME.DAT`**: en 3600 frames dibuja 1 primitiva y no reproduce ningún vídeo |

### Diagnóstico inicial del bloqueo

- El IOP carga bien todos los módulos de `SYS/` (`SIO2MAN`, `PADMAN`, `MCMAN`, `MCSERV`,
  `LIBSD`, `SDRDRV`, `NUSOUND2`).
- El EE abre `cdrom0:\GAME.DAT` y entra en un bucle: llama **41.263 veces** al servidor RPC
  `0x00012345`, que es `NUSOUND2.IRX` ("MultiStream V5", el driver de sonido y streaming de TT).
- `NUSOUND2` lee del disco por su cuenta con `sceCdRead` desde el IOP (importa `cdvdman`).
  Sus hilos se quedan esperando en flags de evento y semáforos: lo más probable es que una
  lectura de CD o su callback no se complete en el runtime (`runtime/src/iop/cdvd.cpp`).

## 2026-12-18: arreglado el bloqueo de arranque

**Causa:** en el runtime, `sceCdSeek` era un stub que devolvía 1 y nunca llamaba al callback de
`sceCdCallback`. `NUSOUND2.IRX` conserva sus símbolos, y se ve que `_CdStreamStart` hace un
seek y espera al callback `_CdStreamInt`, que pone `CD_EVENT_OCCURED` y señala `gSem`, antes de
la primera lectura. Sin el callback, el stream no empezaba nunca.

**Arreglo:** `sceCdSeek` asíncrono, como las lecturas: termina un momento después, despierta
a quien espera en `sceCdSync` y llama al callback con `SCECdFuncSeek` (4). Está en
[`tool-patches/ps2-native-recomp/0001-cdvdman-async-seek.patch`](../tool-patches/ps2-native-recomp/0001-cdvdman-async-seek.patch).

**Resultado** en 3600 frames sin ventana:

| | Antes | Después |
|---|---|---|
| Primitivas dibujadas | 1 | 10,9 millones |
| Vídeos (IPU) | ninguno | se decodifican |
| Imágenes nuevas | 0 | 3487 en 3600 refrescos (~60 Hz) |

Llega a la pantalla de copyright y a los vídeos de Pixar, Disney, THQ y Traveller's Tales. La
exploración automática encontró 2 funciones nuevas y terminó sin errores.

Pendiente de revisar: un bloque raro en un fotograma del logo de Disney (puede ser la
animación o un fallo de decodificación).

## 2026-12-18: jugable, 1080p y 16:9

- **Jugable en ventana** (probado a mano). La exploración automática llega al primer nivel.
- **Velocidad:** el juego dibuja a **60 fps** también en partida (9468 imágenes nuevas en 9600
  refrescos con la exploración llegando al primer nivel).
- **1080p:** `scripts/play.sh` usa escala 3 por defecto: 640x448 → 1920x1344 internos.
- **16:9:** parche "Widescreen 16:9" de Arapapa (`pcsx2_patches`, fijado en
  `scripts/config.sh`). Cambia el FOV y mete 5 instrucciones en `0x296FA0`; he comprobado que
  esa zona son ceros de relleno entre funciones. El 2D (HUD, textos) sale algo ensanchado.

### Por qué no hay más de 60 fps (todavía)

La lógica del juego avanza un paso fijo de 1/60 s por imagen: hay unos 250 literales `1/60`
(y sus versiones PAL `1/50`) repartidos por el código de física, animación y cámara, además
de contadores en imágenes. Dibujar a 120 o 180 fps exige una de estas dos cosas:

1. **Paso variable:** cambiar el paso de tiempo de todo el motor (los literales y los contadores
   por imagen) y generar vblanks a 180 Hz. Es una modificación profunda del código del juego.
2. **Interpolación:** ejecutar la lógica a 60 Hz y dibujar imágenes intermedias interpolando
   cámara y objetos. Exige localizar en el motor NU2 dónde se fijan las matrices de cámara y de
   cada objeto.

Las dos son investigación para una fase posterior, con Ghidra sobre el motor NU2.

## 2026-12-18: texturas HD con IA

Cualquier usuario puede generar su paquete con `scripts/textures.sh all` (ver
[texturas-hd.md](texturas-hd.md)). En la prueba desde cero, con el tour
`00-intro-nivel-1`: 508 texturas volcadas y reescaladas x4 en 1,5 minutos (RX 6800 XT). En el
primer nivel, con 512 MB para texturas HD, cada textura se carga una sola vez y el juego
sigue a 60 fps.

## 2026-12-18: pez de los menús y diagonal del teclado

**Pez cursor visible en partida (16:9).** Los menús usan un pez como cursor; fuera de ellos el
juego lo aparca en x = -1.2, justo fuera de la imagen en 4:3. El parche 16:9 multiplica la X
por 0,75 y lo dejaba en -0,9, pegado al borde izquierdo durante toda la partida. Se encontró
con volcados de RAM (en partida, menú en «Resume», «Restart», «Exit»): el cursor está en
`0x4FDCD4/D8` y su posición de reposo es un dato del ejecutable en `0x4FDBDC` que solo se lee.
[`patches/arreglos.pnach`](../patches/arreglos.pnach) lo cambia a -2.0.

**Diagonal del teclado lenta.** Con dos teclas, el runtime ponía cada eje del stick a 90 de
127. El juego toma la velocidad del empuje, limitado al máximo. Medido con volcados de RAM
desde el mismo punto, durante 150 imágenes:

| Mando | Distancia |
|---|---|
| Recto | 113,5 |
| Diagonal en la esquina (como un mando de PS2) | 113,5 |
| Diagonal del teclado | 82,5 (-27 %) |

El parche [`0003`](../tool-patches/ps2-native-recomp/0003-key-diagonal-square.patch) añade
`PS2_KEY_DIAGONAL=square`, activado por defecto en `play.sh` (`NEMO_KEY_DIAGONAL`). Con un
mando físico no pasaba: el runtime ya lleva su diagonal a la esquina.

## Siguiente paso

1. Jugarlo en ventana: menús, primer nivel, sonido, guardar partida. Ir apuntando los fallos aquí.
2. Enviar el arreglo de `sceCdSeek` a ps2-native-recomp.
3. Grabar tours de todos los niveles para que el paquete HD salga completo.
4. Investigar más de 60 fps (ver arriba).
