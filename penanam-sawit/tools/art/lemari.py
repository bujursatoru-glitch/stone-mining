"""Lembar kecil untuk layar lemari: python3 lemari.py <folder game/art>. Potret dan badan tiap skin disalin dari lembar yang sudah jadi,
jadi memilih baju tidak perlu memuat semua lembar skin. Jalankan sesudah susun.py dan susun_skin.py.
"""
import io, json, sys
from PIL import Image
from susun import kemas


def ambil(buka, r):
    return buka(r[0]).crop((r[1], r[2], r[1] + r[3], r[2] + r[4]))


if __name__ == '__main__':
    A = sys.argv[1]; atlas = json.load(open(A + '/atlas.json')); lembar = {}; import os
    ids = ['petani'] + sorted(f[:-5] for f in os.listdir(A + '/skin') if f.endswith('.json') and f not in ('kepala.json', 'aksesori.json', 'pratinjau.json'))
    rec = []
    for i in ids:
        if i == 'petani':
            d = atlas['rec']; buka = lambda k: lembar.setdefault(k, Image.open(f"{A}/{atlas['lembar'][k]}.png").convert('RGBA'))
        else:
            d = json.load(open(f'{A}/skin/{i}.json')); im = Image.open(f'{A}/skin/{i}.png').convert('RGBA'); buka = lambda k, im=im: im
        for dari, ke in ((f'potret/{i}/biasa', 'potret'), (f'potret/{i}/senang', 'senang'), (f'{i}/diam/d/0', 'badan')):
            b = io.BytesIO(); ambil(buka, d[dari]).save(b, 'PNG'); rec.append((f'lemari/{i}/{ke}', b.getvalue(), d[dari][5], d[dari][6]))
    im, r = kemas(sorted(rec), 1024, 1024); assert len(im) == 1; im[0].save(A + '/skin/pratinjau.png', optimize=True); json.dump(r, open(A + '/skin/pratinjau.json', 'w'), separators=(',', ':'), sort_keys=True)
    print(im[0].size, len(r), os.path.getsize(A + '/skin/pratinjau.png') // 1024, 'KB')
