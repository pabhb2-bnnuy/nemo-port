#!/usr/bin/env python3
"""Reescala con IA las texturas volcadas por el runtime (PS2_TEX_DUMP) y crea un paquete HD
que el runtime carga con PS2_TEX_OVERRIDES.

  python3 -I tools/upscale_textures.py --dump DIR --out DIR --esrgan BIN [--model NOMBRE] [--scale 2|4]

- Solo procesa las texturas que aún no están en el paquete: se puede repetir tras cada volcado.
- Las texturas de PS2 se repiten (tile) sobre la geometría: antes de reescalar se añade un borde
  con la propia textura repetida y después se recorta, para que no aparezcan costuras.
- El canal alfa se reescala aparte (bicúbico): el modelo solo ve RGB.
- El índice del paquete lleva tamaño y fecha 0: el runtime solo usa un fichero si no coincide
  con su original, y así cualquier PNG del paquete cuenta como modificado.
"""
import argparse
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

MODEL_SCALE = 4  # los modelos realesrgan-x4plus* reescalan x4


def read_index(path):
    """key -> (ancho, alto, fichero) de un textures_index.tsv."""
    entries = {}
    if not path.exists():
        return entries
    for line in path.read_text().splitlines():
        if not line or line.startswith('#'):
            continue
        cols = line.split('\t')
        if len(cols) < 6:
            continue
        entries[cols[0]] = (int(cols[1]), int(cols[2]), cols[5])
    return entries


def pad_wrap(im, pad):
    """La imagen con un borde de `pad` píxeles tomado del lado contrario (como al repetirse)."""
    w, h = im.size
    out = Image.new(im.mode, (w + 2 * pad, h + 2 * pad))
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            out.paste(im, (pad + dx * w, pad + dy * h))
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--dump', type=Path, required=True, help='carpeta del volcado (con textures_index.tsv)')
    ap.add_argument('--out', type=Path, required=True, help='carpeta del paquete HD')
    ap.add_argument('--esrgan', type=Path, required=True, help='el ejecutable realesrgan-ncnn-vulkan')
    ap.add_argument('--model', default='realesrgan-x4plus', help='modelo de la carpeta models/ (por defecto realesrgan-x4plus)')
    ap.add_argument('--scale', type=int, choices=(2, 4), default=4, help='tamaño final respecto al original')
    ap.add_argument('--min-size', type=int, default=8, help='no reescala texturas con un lado menor que esto')
    ap.add_argument('--redo', action='store_true', help='rehace también las que ya están en el paquete')
    args = ap.parse_args()

    dump = read_index(args.dump / 'textures_index.tsv')
    if not dump:
        sys.exit(f'No hay texturas volcadas en {args.dump}: ejecuta antes scripts/textures.sh dump o juega con scripts/play.sh')
    args.out.mkdir(parents=True, exist_ok=True)
    out_index = args.out / 'textures_index.tsv'
    done = {} if args.redo else read_index(out_index)

    todo = [k for k, (w, h, _) in dump.items()
            if k not in done and min(w, h) >= args.min_size and (args.dump / dump[k][2]).exists()]
    print(f'{len(dump)} texturas volcadas, {len(done)} ya en el paquete, {len(todo)} por reescalar')
    if not todo:
        return

    with tempfile.TemporaryDirectory(prefix='nemo-tex-') as tmp:
        tmp_in, tmp_out = Path(tmp) / 'in', Path(tmp) / 'out'
        tmp_in.mkdir()
        tmp_out.mkdir()
        meta = {}
        for k in todo:
            w, h, rel = dump[k]
            im = Image.open(args.dump / rel).convert('RGBA')
            pad = min(16, w, h)
            meta[k] = (w, h, pad, im.getchannel('A'))
            pad_wrap(im.convert('RGB'), pad).save(tmp_in / f'{k}.png')

        cmd = [str(args.esrgan), '-i', str(tmp_in), '-o', str(tmp_out), '-n', args.model, '-s', str(MODEL_SCALE), '-f', 'png']
        print('Reescalando con', args.model, '...', flush=True)
        r = subprocess.run(cmd, cwd=args.esrgan.parent, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True)
        if r.returncode != 0:
            sys.exit(f'realesrgan-ncnn-vulkan ha fallado ({r.returncode}):\n{r.stderr[-2000:]}')

        lines = []
        for k in todo:
            w, h, pad, alpha = meta[k]
            up = tmp_out / f'{k}.png'
            if not up.exists():
                print(f'  aviso: no hay salida para {k}', file=sys.stderr)
                continue
            big = Image.open(up).convert('RGB')
            p = pad * MODEL_SCALE
            rgb = big.crop((p, p, p + w * MODEL_SCALE, p + h * MODEL_SCALE))
            size = (w * args.scale, h * args.scale)
            if rgb.size != size:
                rgb = rgb.resize(size, Image.LANCZOS)
            a = alpha.resize(size, Image.BICUBIC)
            final = rgb.convert('RGBA')
            final.putalpha(a)
            name = f'{k}.png'
            final.save(args.out / name)
            lines.append(f'{k}\t{w}\t{h}\t0\t0\t{name}\n')

    new_file = not out_index.exists() or args.redo
    with open(out_index, 'w' if new_file else 'a') as f:
        if new_file:
            f.write('# key_hex\twidth\theight\tmtime_ns\tsize_bytes\trel_path\n')
        f.writelines(lines)
    print(f'{len(lines)} texturas nuevas en {args.out}')


if __name__ == '__main__':
    main()
