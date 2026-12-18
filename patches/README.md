# Parches

Parches en formato PCSX2 (`.pnach`) para arreglos y mejoras del juego. `scripts/build.sh` aplica
todos los `*.pnach` de esta carpeta al traducir el juego: un cambio en el código tiene que
estar en la traducción, así que **hay que recompilar después de añadir o tocar un parche**.

Juego: `SLUS-20628`, CRC `1E70F18D`.

Cada parche debe llevar comentarios que digan qué cambia, de dónde sale y quién es su autor.

| Parche | Qué arregla |
|---|---|
| `arreglos.pnach` | El pez cursor de los menús se veía en el borde izquierdo durante toda la partida con el 16:9. Y la estela al moverse rápido: el temblor de media línea entre campos entrelazados |

**Cuidado:** cambiar un parche cambia el ejecutable, y las sumas de comprobación de los tours
dejan de coincidir (`scripts/tour.sh verify` lo dirá). Ver [docs/texturas-hd.md](../docs/texturas-hd.md).

## Parches de la comunidad

No se copian aquí porque el repositorio `PCSX2/pcsx2_patches` no tiene licencia.
`scripts/build.sh` descarga el fichero del juego en el commit fijado en `scripts/config.sh` y
aplica su sección `Widescreen 16:9` (autor: Arapapa). Para desactivarlo: `NEMO_WIDESCREEN=0`.
