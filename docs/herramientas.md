# Herramientas de recompilación de PS2 (diciembre 2026)

| Proyecto | Enfoque | Linux | VU1 / GS / sonido / vídeo | Licencia |
|---|---|---|---|---|
| [exoteric33/ps2-native-recomp](https://github.com/exoteric33/ps2-native-recomp) | ISO → programa nativo. EE a C++, resto del hardware reimplementado | Sí (probado en CachyOS) | Completo: VU1 a C++, GS en GPU (Vulkan), SPU2 e IPU | MIT |
| [snuri00/ps2-web-recomp](https://github.com/snuri00/ps2-web-recomp) | Igual, para el navegador; base del anterior | Compila en Linux | Completo (WebGPU) | MIT |
| [ran-j/PS2Recomp](https://github.com/ran-j/PS2Recomp) | ELF → C++ guiado por Ghidra y TOML; runtime propio | Genérico (CMake) | En gran parte stubs | GPL-3.0 |
| [luisbraganca/ps2n](https://github.com/luisbraganca/ps2n) | C++ precompilado sobre el núcleo de PCSX2; necesita BIOS | No probado en Linux nativo | Lo pone PCSX2 | GPL-3.0 |
| [ghidra-emotionengine-reloaded](https://github.com/chaoticgd/ghidra-emotionengine-reloaded) | Extensión de Ghidra para el R5900 | Sí | — | — |

## Decisión

Usamos **ps2-native-recomp** porque:

- funciona en Linux y en CachyOS,
- trae ya el hardware necesario (VU1, GS, IPU, SPU2),
- permite subir la resolución (`PS2_SCALE`), aplicar parches `.pnach` (60 fps, 16:9) y sustituir texturas.

Lo que es propio de este juego (parches, documentación y, más adelante, cambios en el
código del juego) vive en este repo, separado de la herramienta. El commit de la herramienta
está fijado en `scripts/config.sh`.

PS2Recomp + Ghidra queda como opción para la Fase 2 si hace falta tocar código del juego a
fondo (por ejemplo, un modo de 60 fps que no se pueda hacer con un parche).
