# Análisis del ejecutable (Fase 1)

Disco: **Buscando a Nemo**, NTSC-U, `SLUS-20628`, versión 1.01.
`SYSTEM.CNF` arranca `cdrom0:\SLUS_206.28;1`.

## El ejecutable: `SLUS_206.28`

| | |
|---|---|
| Formato | ELF32 little-endian, MIPS R5900 (Emotion Engine), enlazado estáticamente |
| Tamaño | 4,3 MB |
| Punto de entrada | `0x100008` |
| `.text` | `0x100000`, 0x1A22B0 bytes, unas 428.000 instrucciones |
| Símbolos | Sin tabla de símbolos, pero con cabeceras de sección (93) |
| Motor | NU2 de Traveller's Tales: quedan las rutas de 67 ficheros fuente en las cadenas de los asserts (`nu3d\nuanim.c`, `vu1man.c`, `ps2dma.c`, `mp2play.c`…) |

### Mezcla de instrucciones en `.text`

| Tipo | Número |
|---|---|
| FPU (COP1) | 34.524 |
| `JAL` | 20.521 |
| `LQ` / `SQ` (128 bits) | 12.417 / 11.723 |
| `LD` / `SD` (64 bits) | 7.539 |
| `JR` | 5.209 |
| `JALR` (llamadas indirectas) | 760 |
| MMI | 674 |
| VU0 en modo macro (COP2) | 670 |
| `SYSCALL` | 168 |

Poco VU0 y MMI: es sobre todo C compilado con GCC.

### Microcódigo VU1

Hay unas 80 secciones `.DVP.overlay…` con su tabla `.DVP.ovlytab` en `0x542D38`: son los
microprogramas del renderizador (`vu1man.c`). El recompilador del EE no las traduce; las
ejecuta o traduce aparte el runtime de VU1.

## Resto del disco

| Fichero | Qué es |
|---|---|
| `GAME.DAT` (403 MB) | Archivo empaquetado del motor con los recursos |
| `DUMMY.DAT` (27 MB) | Relleno de ceros para la colocación en el disco |
| `MOVIES/NTSC/*.PSS` (~1,7 GB) | Vídeos MPEG-2; los decodifica la IPU |
| `SYS/*.IRX`, `IOPRP250.IMG` | Módulos del IOP: SDK de Sony (`LIBSD`, `PADMAN`, `MCMAN`, `MCSERV`, `SIO2MAN`, `SDRDRV`, `MODHSYN`, `MODMIDI`) y `NUSOUND2.IRX`, el driver de sonido propio de TT |

## Qué implica para la recompilación

- El código del EE se puede traducir sin problemas especiales.
- El trabajo está en el hardware: VU1 + GS para los gráficos, la IPU para los vídeos y
  `NUSOUND2.IRX` en el IOP para el sonido.
