# Parches a las herramientas

Arreglos propios a herramientas de terceros que todavía no están en su repositorio original.
`scripts/setup.sh` los aplica sobre el commit fijado (y se salta los que ya estén aplicados).
Cuando un arreglo entra upstream, se borra el parche de aquí y se sube el commit fijado en
`scripts/config.sh`.

| Parche | Qué arregla | Estado upstream |
|---|---|---|
| `ps2-native-recomp/0001-cdvdman-async-seek.patch` | `sceCdSeek` no llamaba al callback de `sceCdCallback`; `NUSOUND2.IRX` esperaba para siempre y el juego no pasaba de la pantalla negra | Sin enviar |
| `ps2-native-recomp/0002-tex-override-budget.patch` | El espacio para texturas HD estaba fijo en 112 MB; un nivel con texturas x4 no cabía y se recargaban PNGs en mitad de la partida. Ahora es configurable con `PS2_TEX_OVERRIDE_MB` | Sin enviar |
| `ps2-native-recomp/0003-key-diagonal-square.patch` | Con dos teclas, el stick quedaba a 90 de 127 en cada eje: en diagonal, Marlin nadaba un 27 % más lento. `PS2_KEY_DIAGONAL=square` lo pone en la esquina, como un mando de PS2 | Sin enviar |
| `ps2-native-recomp/0004-framegen-smooth-motion.patch` | Movimiento suave: entrada «Smooth motion» del menú F1 (y `smooth` en keys.ini, `PS2_FRAMEGEN`). Imágenes generadas entre las del juego, presentadas a la frecuencia de la pantalla | Sin enviar |
| `ps2-native-recomp/0005-tex-watch-index.patch` | `PS2_TEX_WATCH=1`: el índice de texturas HD se vuelve a leer mientras se juega, para que las texturas que se reescalan en segundo plano se usen al momento | Sin enviar |
| `ps2-native-recomp/0006-scale-up-to-6.patch` | Resolución interna hasta 6x (antes 4x). Este juego dibuja campos de 224 líneas: las líneas reales son 224 x la escala, y para 1080p hace falta la 5 | Sin enviar |
| `ps2-native-recomp/0007-nearest-upscaled-copies.patch` | Los triángulos que leen con filtro nearest una copia del cuadro (el efecto detrás de cada pez que nada) leían la copia a la resolución de la consola: líneas horizontales y bloques en los peces al moverse. Ahora leen a la resolución interna | Sin enviar |
| `ps2-native-recomp/0008-geometry-frames.patch` | Imágenes intermedias de verdad (120/180/240 fps): el hilo de dibujo retiene cada cuadro, empareja sus vértices con los del anterior y lo vuelve a dibujar con los vértices a medio camino. `between` en keys.ini, «Drawn between» en el menú F1, `PS2_GEO_FRAMES` | Sin enviar |
