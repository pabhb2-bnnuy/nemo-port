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

Las dos son investigación para una fase posterior, con Ghidra sobre el motor NU2. Mientras
tanto hay una tercera vía, en marcha desde el 18-12-2026: generar imágenes intermedias a partir
de las ya dibujadas (ver «Movimiento suave» más abajo). Desde el 19-12-2026 hay una cuarta, que
sí da 120/180 fps reales sin tocar el juego: ver «Imágenes intermedias dibujadas» más abajo.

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

## 2026-12-18: estela al moverse y movimiento suave a la frecuencia de la pantalla

**Estela borrosa en movimientos rápidos.** El juego dibuja 60 campos entrelazados de 640x224 y
baja cada campo impar media línea (XYOFFSET Y + 8 en unidades de 1/16 de píxel; el valor está en
`0x4FBE38` = campo × 8, escrito en `0x184848` y `0x184B58`). Medido sobre dos campos seguidos de
una escena quieta: el segundo coincide con el primero desplazado -0,5 líneas. El runtime lo
disimulaba mezclando cada imagen con la anterior, y con movimiento eso deja una estela.
[`patches/arreglos.pnach`](../patches/arreglos.pnach) deja el desplazamiento a 0 y `play.sh`
apaga la mezcla (`PS2_NO_DEINTERLACE=1`). Después del parche los campos coinciden sin desplazar.

**Movimiento suave (F1 → Smooth motion).** Parche
[`0004`](../tool-patches/ps2-native-recomp/0004-framegen-smooth-motion.patch). El juego sigue a
60 imágenes por segundo, y un hilo aparte presenta a la frecuencia de la pantalla (la que da SDL)
con imágenes generadas entre las dos últimas del juego:

1. Copias en gris de las dos imágenes (320x224).
2. Búsqueda por bloques de 8x8 (±24 píxeles de consola por imagen), con ajuste por debajo del
   píxel y una mediana de 3x3 para quitar vectores sueltos.
3. Cada píxel prueba el movimiento de los cuatro bloques de alrededor y el nulo, y se queda con
   el que mejor casa A adelantada con B atrasada. Si ninguno casa (algo que aparece por detrás
   de otra cosa), muestra la imagen más cercana en el tiempo. En un cambio de plano no mezcla.

Lo que cuesta: una imagen de retraso (unos 17 ms) y trabajo de GPU por imagen mostrada.

Medido en una pantalla de 180 Hz, a escala 3: 180 imágenes por segundo en pantalla, de ellas unas
120-170 generadas, y el juego a 60, también en los vídeos.

Problemas encontrados por el camino:

- Con Fifo, cada presentación hacía esperar a la cola de la GPU. Los vídeos leen imágenes de
  vuelta en cada imagen y bajaron a 1 imagen por segundo. Ahora el hilo presenta en Mailbox y se
  marca el ritmo con su propio reloj.
- El hilo de la ventana se quedaba sin el cerrojo de la superficie y congelaba el juego.
  Ahora un cambio de tamaño solo se anota, y el panel del menú tiene su propio cerrojo.

Limitaciones: halos en los bordes de lo que se mueve distinto del fondo, y movimientos de más
de 24 píxeles por imagen (giros de cámara muy bruscos) se mezclan en vez de seguirse.
`PS2_FRAMEGEN_DUMP=<carpeta>` (con `PS2_FRAMEGEN_DUMP_FROM=<imagen>`) guarda A, B y la imagen
generada para revisarlas.

## 2026-12-19: instalación de una orden y texturas HD al momento

- [`scripts/install.sh`](../scripts/install.sh) hace setup, build y texturas de una vez.
  Comprueba antes las dependencias y recuerda la ISO para actualizar después.
- Mientras se juega, las texturas que los tours no cubren se reescalan en segundo plano
  (`play.sh`, `NEMO_TEX_LIVE`). El juego las usa en cuanto están gracias al parche
  [`0005`](../tool-patches/ps2-native-recomp/0005-tex-watch-index.patch).
- Los tours son trabajo de quien mantiene el proyecto: el usuario no graba nada.

**Fallo encontrado al probar `install.sh` desde cero**, en una carpeta de trabajo vacía como la
de un usuario nuevo. El tour se paraba en la imagen 3860 («missing code at 0x106D1C») y solo
se volcaban 3 texturas de 508. Un build recién hecho no conoce todo el código del juego: en la
ventana el runtime lo traduce al vuelo (ee-live), pero sin ventana estaba apagado. En la carpeta
de trabajo de siempre no se veía porque las exploraciones de días anteriores ya habían añadido
esa dirección. Ahora `textures.sh` y `tour.sh` reproducen con `PS2_EE_LIVE=1`. Desde cero salen
las 508 texturas y el tour se reproduce igual hasta el final.

**Saltar a cada nivel.** Para tours cortos, uno por nivel: `scripts/tour.sh nivel N`.
- Los trucos del juego no sirven. Hay cuatro códigos guardados como texto en `0x4EE5A0`-`0x4EE600`
  (`t` = △, `s` = □, `o` = ○): Open Levels, Invincibility, Credits y Reward. Escribirlos activa
  un byte en `0x4FE080` y el aviso «Cheat!».
- El estado real del truco está en otra variable (`$gp-0x4760` para Open Levels), y se cambia en
  una fila de menú que no hemos encontrado. Además, la selección de nivel solo deja pasar a los
  niveles desbloqueados.
- El progreso de cada nivel ocupa 12 bytes a partir de `0x438CA8`, y el bit 0 del byte 2 indica
  «desbloqueado». Escribirlo en cada imagen para los 18 niveles
  (`tours/niveles-abiertos.patches`, el mecanismo `patch=1` de los pnach) deja que → y ← recorran
  todos los niveles.
- Probado: un tour de Field Trip se reproduce igual hasta el final, y sin esos parches se desvía
  en la imagen 15.
- La segunda página de la selección (↑) es «Bonus», con los minijuegos.

## 2026-12-19: borde de colores alrededor de los personajes

Síntoma: de vez en cuando, un borde de colores y una copia fantasma alrededor de lo que se mueve,
con o sin Smooth motion. Se ve sobre todo cuando hay agua detrás: burbujas dobladas y Marlin a lo
lejos «borroso».

Es un efecto del propio juego, el agua ondulante:
- Al final de cada imagen convierte la profundidad en una máscara de distancia (el Z leído como
  índices de 8 bits con una paleta).
- Copia la imagen al búfer `0x2300` con 328 triángulos cuyas esquinas se mueven con una tabla de
  senos (función en `0x140CC8`, vértices escritos en `0x141350`).
- Mezcla esa copia sobre la imagen según la máscara.

Las esquinas se desplazan hasta 24/16 = 1,5 píxeles (amplitudes en `0x4FBF4C` y `0x4FBF50`).
En los bordes, eso arrastra el color del personaje al agua. En la PS2 eran 2 líneas de 448 en
una tele de tubo; a 1080p se ve.

Arreglo: `patches/sin-distorsion.patches` pone las dos amplitudes a 0. Se mantiene el color del
agua (la mezcla sigue), y la imagen apenas cambia (0,4/255 de media) salvo en esos bordes.
- Quitar la pasada entera no sirve: también lleva el tono verdoso del agua.
- Con amplitud 8 desaparece la copia fantasma, pero queda parte del borde.

Solo lo añade `play.sh` (`NEMO_DISTORSION=1` deja el efecto original), así que no entra en el
build ni en los tours.

## 2026-12-19: el juego se veía borroso en vertical

Tras quitar la distorsión del agua seguía viéndose borroso, en cualquier resolución. Al medir una
captura de 1920x1344, las filas venían por parejas idénticas: la imagen real era de 1920x**672**.
- Buscando a Nemo dibuja campos de 224 líneas, y la PS2 entrelazaba dos para hacer 448.
- El runtime escala igual en los dos ejes, así que las líneas reales son 224 x la escala. Con la
  escala 3, en una pantalla de 1080 líneas, la vertical tenía menos de dos tercios de detalle:
  bordes en escalera y aspecto borroso.
- Que el juego dibuje imágenes de 448 líneas no cabe: dos imágenes de 640x448 más la profundidad
  casi llenan los 4 MB de vídeo, y el resto lo usan los efectos y las texturas.

Arreglo: el parche [`0006`](../tool-patches/ps2-native-recomp/0006-scale-up-to-6.patch) sube el
límite de escala de 4 a 6 (era un simple límite). `NEMO_SCALE` pasa de 3 a 5 por defecto, con
1120 líneas reales para 1080p. Probado: a escala 5 el tour 00 se reproduce y los bordes salen
más finos. Cuesta (5/3)² ≈ 2,8 veces más trabajo de GPU que la escala 3.

## 2026-12-19: líneas horizontales en los peces al moverse

Detrás de cada pez que nada, el juego dibuja triángulos que leen una copia del cuadro con filtro
nearest y coordenadas desplazadas. El runtime solo leía a la resolución interna las copias con
filtro bilineal; con nearest, cada píxel tomaba la submuestra de su propio índice dentro del texel
de la consola, y la copia salía como un mosaico de píxeles de consola: líneas horizontales y bloques
que aparecían y desaparecían con el movimiento. Arreglo: parche
[`0007`](../tool-patches/ps2-native-recomp/0007-nearest-upscaled-copies.patch).

## 2026-12-19: imágenes intermedias dibujadas (120/180 fps reales)

Se comprobó otra vez que subir los fps de verdad no es viable parcheando el juego: el manejador
del vblank (0x185C40) cuenta vblanks y el bucle principal (~0x20A0CC) hace una actualización por
vblank transcurrido. Con vblanks a 120 Hz el juego va al doble de rápido; cambiando las ~226
constantes 1/60 y 1/30 el reloj va bien pero Marlin casi no se mueve, porque la natación suma la
velocidad por paso sin dt (0x2559E8).

Lo que sí funciona: el juego dibuja cada cuadro desde cero y casi en el mismo orden. Medido en el
nivel 2 (~30.000–38.000 primitivas por cuadro), entre dos cuadros seguidos el 99,8 % de las
primitivas está en lotes con el mismo estado y en el mismo orden, y el ~95 % con el mismo número de
primitivas; los vértices se mueven de mediana 0,1 px (0,75 px girando la cámara). Así que el hilo de
dibujo puede dibujar la imagen intermedia con las propias primitivas del juego, cada vértice a
medio camino. Parche [`0008`](../tool-patches/ps2-native-recomp/0008-geometry-frames.patch):

- Retiene los mensajes de un cuadro hasta su present, los lee sin dibujar y anota cada vértice
  con una clave de su estado (tipo de primitiva y registros del contexto, sin las direcciones que
  rotan: búfer de destino, páginas de textura y CLUT).
- Empareja los vértices con los del cuadro anterior por tramos de la misma clave (mismo número
  de vértices). Los que no tienen pareja (modelos cortados en el borde, partículas que aparecen)
  se dibujan donde los pone el cuadro nuevo.
- Dibuja el cuadro 1–3 veces con los vértices movidos, se lo pasa al hilo de Smooth motion, y
  luego lo dibuja tal cual. La imagen intermedia sale del búfer que mostraba el present anterior:
  el juego intercambia búferes en el vblank siguiente al de su dibujo.
- Si la GPU no ha terminado el cuadro anterior, ese va sin intermedias y el juego no se ralentiza.

Al principio se descartaban los tramos que se movían más de 96 px, pero entonces quedaban grietas
blancas entre tramos movidos y sin mover (el suelo); sin ese límite se empareja el ~95 % y no hay
grietas. En la ventana, con la RX 6800 XT: 4x con 1 intermedia y 3x con 2 dan las dos 180
imágenes por segundo en una pantalla de 180 Hz, ~98,6 % de vértices emparejados; 4x con 2 no llega.
Coste en CPU: ~0,6 ms de lectura y ~3,5 ms por pasada en el hilo de dibujo.

Para comprobarlo sin ventana: `PS2_THREADS=1 PS2_GEO_FRAMES=1 PS2_GEO_DUMP=<carpeta>
PS2_GEO_DUMP_FROM=<cuadro>` guarda `f<cuadro>_0.ppm` (el real) y `f<cuadro>_<k>.ppm` (los
intermedios). `PS2_GEO_LOG=<n>` da cada n cuadros el emparejamiento y los tiempos.

## Siguiente paso

1. Grabar un tour por nivel (`scripts/tour.sh nivel 1` … `18`), para que el paquete HD salga
   completo.
2. Imágenes intermedias dibujadas: probarlas en más niveles y en las escenas de vídeo; las
   partículas sin pareja siguen a 60.
3. Jugarlo entero e ir apuntando los fallos aquí.
4. Enviar los arreglos de `tool-patches/` a ps2-native-recomp.
