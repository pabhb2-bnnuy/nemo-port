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

## Siguiente paso

1. Reproducir el bloqueo y trazar las llamadas de `NUSOUND2` a `cdvdman` (qué función, qué
   espera y qué evento no llega).
2. Corregirlo en la herramienta y proponer el arreglo upstream.
3. Después: llegar al juego, probar `PS2_SCALE=2` y buscar o crear parches de 60 fps y 16:9.
