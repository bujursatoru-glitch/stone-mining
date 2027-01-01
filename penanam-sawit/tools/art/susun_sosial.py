"""Rakit lembar gerak pergaulan semua warga: python3 susun_sosial.py <folder game/art>"""
import io, json, os, sys
from multiprocessing import Pool
from susun import kemas


def kerja(n):
    import orang, gerak_sosial; o = []
    for k, p, ar, al in gerak_sosial.semua(n):
        im = orang.gambar(n, p, ar, al).im; bb = im.getbbox(); b = io.BytesIO(); im.crop(bb).save(b, 'PNG'); o.append((k, b.getvalue(), bb[0] - orang.OX, bb[1] - orang.OY))
    return o


if __name__ == '__main__':
    import orang, gerak_sosial, kendaraan
    N = [n for n in orang.ORANG if n not in kendaraan.kendaraan_kota.PENGENDARA and not n.startswith('skin_') and n not in orang.duo.DUO and n not in gerak_sosial.LEWAT and n not in getattr(orang, 'MEME', ())]; rec = []
    with Pool(4) as p:
        for o in p.imap_unordered(kerja, N, 1): rec += o
    im, r = kemas(sorted(rec), 2048, 2048); print(len(N), 'orang', len(r), 'gambar', [i.size for i in im]); assert len(im) == 1, len(im); out = sys.argv[1] + '/skin'
    im[0].save(out + '/sosial.png', optimize=False, compress_level=9); json.dump(r, open(out + '/sosial.json', 'w'), separators=(',', ':'), sort_keys=True); print(os.path.getsize(out + '/sosial.png') // 1024, 'KB')
