# Tours

Grabaciones de mandos desde el encendido que recorren el juego. `scripts/textures.sh dump`
las reproduce sin ventana para volcar las texturas (`scripts/install.sh` lo hace solo). Solo
contienen pulsaciones y sumas de comprobación, nada del juego. Los graba quien mantiene el
proyecto; los usuarios no tienen que grabar nada. Ver [docs/texturas-hd.md](../docs/texturas-hd.md).

| Tour | Recorre | Imágenes |
|---|---|---|
| `00-intro-nivel-1.inputs` | Logos, vídeo de introducción, menú y comienzo del primer nivel (mandos generados por script) | 8400 |
| `nivel-02-field-trip.inputs` | Field Trip: unos 4 minutos de juego | 14220 |
| `nivel-03-the-drop-off.inputs` | The Drop Off: unos 3 minutos de juego | 10106 |
| `nivel-04-mask-chase.inputs` | Mask Chase: unos 3 minutos de juego | 9117 |

Los tours `nivel-NN-nombre.inputs` (de `scripts/tour.sh nivel N`) empiezan con todos los
niveles abiertos por [`niveles-abiertos.patches`](niveles-abiertos.patches). Ese fichero tiene
una línea por nivel en el formato de parches del runtime: `1` (cada imagen), la dirección del
byte de progreso del nivel (`0x438CAA` + 12 × nivel), `1` byte y el valor `1`
(«desbloqueado»). No contiene nada del juego.

Grabados con el build de `scripts/config.sh` (ps2-native-recomp `041bc89` + `tool-patches/`,
16:9 activado).
