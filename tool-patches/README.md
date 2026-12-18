# Parches a las herramientas

Arreglos propios a herramientas de terceros que todavía no están en su repositorio original.
`scripts/setup.sh` los aplica sobre el commit fijado (y se salta los que ya estén aplicados).
Cuando un arreglo entra upstream, se borra el parche de aquí y se sube el commit fijado en
`scripts/config.sh`.

| Parche | Qué arregla | Estado upstream |
|---|---|---|
| `ps2-native-recomp/0001-cdvdman-async-seek.patch` | `sceCdSeek` no llamaba al callback de `sceCdCallback`; `NUSOUND2.IRX` esperaba para siempre y el juego no pasaba de la pantalla negra | Sin enviar |
