# Parches

Parches en formato PCSX2 (`.pnach`) para mejoras (60 fps, 16:9…). `scripts/build.sh` aplica
todos los `*.pnach` de esta carpeta al traducir el juego: un cambio en el código tiene que
estar en la traducción, así que **hay que recompilar después de añadir o tocar un parche**.

Juego: `SLUS-20628`, CRC `1E70F18D`.

Cada parche debe llevar comentarios que digan qué cambia, de dónde sale y quién es su autor.

## Parches de la comunidad

No se copian aquí porque el repositorio `PCSX2/pcsx2_patches` no tiene licencia.
`scripts/build.sh` descarga el fichero del juego en el commit fijado en `scripts/config.sh` y
aplica su sección `Widescreen 16:9` (autor: Arapapa). Para desactivarlo: `NEMO_WIDESCREEN=0`.
