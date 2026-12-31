"""Rakit lembar Reza Auditore dan Ladesh Gimank beserta propertinya: python3 susun_duo.py <folder game/art> [pratinjau.png]"""
import hashlib, io, json, os, sys
from multiprocessing import Pool
from PIL import Image
from susun import kemas

BAG = 4


def kerja(a):
    import orang, gerak, potret, duo
    jenis, n, bag = a; o = []
    def tambah(k, cv, an, pangkas=True):
        im = cv.im; bb = im.getbbox() if pangkas else (0, 0, im.width, im.height); b = io.BytesIO(); im.crop(bb).save(b, 'PNG'); o.append((k, b.getvalue(), bb[0] - an[0], bb[1] - an[1]))
    if jenis == 'gerak':
        for i, (k, p, ar, al) in enumerate(gerak.semua(n)):
            if i % BAG == bag: tambah(k, orang.gambar(n, p, ar, al), (orang.OX, orang.OY))
    elif jenis == 'potret':
        for r in potret.RAUT: tambah(f'potret/{n}/{r}', potret.potret(n, r), (0, 0), False)
    else:
        for k, (cv, an) in duo.properti().items(): tambah('duo/' + k, cv, an)
    return o


if __name__ == '__main__':
    import duo
    T = [('gerak', n, b) for n in duo.DUO for b in range(BAG)] + [('potret', n, 0) for n in duo.DUO] + [('prop', '', 0)]; rec = []
    with Pool(4) as p:
        for o in p.imap_unordered(kerja, T, 1): rec += o
    im, r = kemas(sorted(rec), 2048, 2048); assert len(im) == 1, len(im); out = sys.argv[1] + '/skin'
    im[0].save(out + '/duo.png', optimize=False, compress_level=9); json.dump(r, open(out + '/duo.json', 'w'), separators=(',', ':'), sort_keys=True); print('duo', im[0].size, len(r), os.path.getsize(out + '/duo.png') // 1024, 'KB')
