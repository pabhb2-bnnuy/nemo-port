# Texturas HD

El paquete de texturas HD **no se distribuye** (son texturas del juego). Cada usuario genera
el suyo a partir de su propio disco, con un par de órdenes.

## Para jugar con texturas HD

No hay que hacer nada aparte: `scripts/install.sh` ya genera el paquete. Por separado:

```sh
scripts/textures.sh all    # ~2 minutos con una GPU moderna
scripts/play.sh            # carga el paquete solo
```

Nadie tiene que grabar ni jugar nada para esto: los tours ya vienen en el repo (los graba quien
mantiene el proyecto, ver más abajo). Se reproducen con `PS2_EE_LIVE=1`: el código que un build
recién hecho aún no conoce se traduce al vuelo, como en la ventana.

`textures.sh all` hace tres cosas:

1. **Volcar** (`dump`): reproduce sin ventana los *tours* de [`tours/`](../tours/), grabaciones
   de mandos que recorren el juego, y guarda cada textura original que aparece en
   `../nemo-work/textures/dump/`.
2. **Reescalar** (`upscale`): pasa las texturas nuevas por
   [Real-ESRGAN](https://github.com/xinntao/Real-ESRGAN) (se descarga solo, con hash
   comprobado; funciona con cualquier GPU con Vulkan) y escribe el paquete en
   `../nemo-work/textures/hd/`.
3. `play.sh` encuentra el paquete y lo carga.

Además, **mientras juegas, las texturas que aún no tienes pasan a HD solas**: las de zonas que
los tours no cubren. `play.sh` las vuelca y las reescala en segundo plano con prioridad baja,
y el juego las usa en cuanto están, sin reiniciar. Cada textura se ve con su resolución
original solo unos segundos, una vez (registro en `../nemo-work/textures/live-upscale.log`).
Si una textura no tiene versión HD, el juego usa la original: nunca falta nada.

### Requisitos

- Python 3 con Pillow (`sudo pacman -S python-pillow` / `sudo apt install python3-pil`).
- Una GPU con Vulkan.

### Ajustes (en `scripts/config.sh` o como variables de entorno)

| Variable | Por defecto | Qué hace |
|---|---|---|
| `NEMO_TEX_SCALE` | `4` | Tamaño de las texturas HD: `4` (más nítido) o `2` (menos memoria) |
| `NEMO_TEX_MODEL` | `realesrgan-x4plus` | Modelo; `realesrgan-x4plus-anime` da un aspecto más plano, de dibujo |
| `NEMO_TEX_VRAM_MB` | `512` | Memoria de vídeo para las texturas HD. Un nivel x4 ocupa ~200 MB |
| `NEMO_TEX_DUMP` | `1` | `0` = no volcar texturas al jugar |
| `NEMO_TEX_HD` | `1` | `0` = jugar con las texturas originales |
| `NEMO_TEX_LIVE` | `1` | `0` = no reescalar en segundo plano mientras juegas |

Tras cambiar el modelo o la escala: `scripts/textures.sh redo`.

## Cómo funciona

- El runtime identifica cada textura por un hash de 64 bits de su contenido tal como llega
  a la memoria de vídeo de la PS2 (más su paleta). El volcado escribe `<hash>.png` y un
  índice `textures_index.tsv`.
- [`tools/upscale_textures.py`](../tools/upscale_textures.py) reescala cada PNG con estos pasos:
  - Las texturas de PS2 se repiten (tile) sobre la geometría: antes de reescalar se añade un
    borde con la propia textura repetida y después se recorta, para que no salgan costuras.
  - El canal alfa (transparencia) se reescala aparte, con bicúbico.
  - El índice del paquete lleva tamaño y fecha 0, así el runtime trata cada PNG como modificado
    y lo usa en lugar del original.
- El runtime reservaba 112 MB para texturas HD; un nivel a x4 no cabía y volvía a leer PNGs
  del disco en mitad de la partida. El parche
  [`0002-tex-override-budget`](../tool-patches/ps2-native-recomp/0002-tex-override-budget.patch)
  lo hace configurable (`PS2_TEX_OVERRIDE_MB`). En el primer nivel: 1119 cargas para 492
  texturas con 112 MB, 492 cargas con 512 MB.
- El runtime leía el índice HD solo al arrancar. El parche
  [`0005-tex-watch-index`](../tool-patches/ps2-native-recomp/0005-tex-watch-index.patch)
  (`PS2_TEX_WATCH=1`) lo vuelve a leer cada 2 segundos si ha crecido, y usa las texturas nuevas
  desde el siguiente dibujo. Probado con el tour 00 desde un paquete vacío: se añadieron 254
  texturas a mitad de partida y se cargaron 226, las que salieron en pantalla después.

## Para mantenedores: grabar tours

Cuantos más tours, más completo sale el paquete para todos. Un tour es una grabación de
mandos desde el encendido (sin rutas ni datos personales: `tour.sh` los limpia).

```sh
scripts/tour.sh nivel 5              # tour del nivel 5 (Catch Dory) con todos los niveles abiertos
scripts/tour.sh record NOMBRE        # tour libre desde el encendido
scripts/tour.sh verify               # comprueba que todos se reproducen igual
```

**Un tour por nivel.** `tour.sh nivel N` abre todos los niveles y guarda el tour como
`tours/nivel-NN-nombre.inputs`. Para abrirlos escribe en cada imagen el bit «desbloqueado» de
los 18 niveles ([`tours/niveles-abiertos.patches`](../tours/niveles-abiertos.patches)). En la
ventana: New Game, → hasta el nivel, ✕ Play, y juegas un par de minutos por zonas distintas.
Para recorrer los 18 niveles basta con unos 40 minutos. Los tours `nivel-*` se reproducen
siempre con esos parches (`tour.sh` y `textures.sh` lo hacen solos). Sin ellos el juego va por
otro camino desde la imagen 15.

Los trucos del propio juego no sirven para esto. Hay cuatro códigos guardados como texto en el
ejecutable (`t` △, `s` □, `o` ○): Open Levels (△△△□□○□△○□△□△□△○△△), Invincibility, Credits y
Reward. Solo marcan el truco como escrito; luego hay que activarlo en una fila de un menú que no
hemos encontrado. Además, la selección de nivel solo deja pasar a los niveles que la partida
tiene desbloqueados.

Reglas:

- **No uses F5/F8** (guardar/cargar estado) durante la grabación: el tour tiene que poder
  reproducirse desde el encendido.
- La grabación empieza con una tarjeta de memoria nueva: no se cargan tus partidas.
- `record` solo guarda el tour si al reproducirlo sin ventana el juego va igual.
- Un tour depende del build exacto: el commit de la herramienta, sus parches, el parche 16:9 y
  los de `patches/`. Si cambia alguno, las sumas de comprobación dejan de coincidir y
  `tour.sh verify` da `DIFFERENT`, aunque el juego haga lo mismo. Para el volcado no importa:
  `textures.sh dump` sigue reproduciendo los mandos (`--replay-continue`) y vuelca lo que
  vaya saliendo. Solo hay que volver a grabar un tour si el cambio altera lo que pasa en
  partida.

Hay que tener en cuenta que no está comprobado que un tour se reproduzca igual en otro
ordenador (otro procesador, otra GPU). Si se desvía, lo volcado hasta ese punto vale igual, y
el resto se completa jugando.
