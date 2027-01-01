"""Rakit lembar tokoh Semesta Meme dan barang yang dipegang warga: python3 susun_meme.py <folder game/art> [pratinjau.png]"""
import io, json, os, sys
from multiprocessing import Pool
from PIL import Image
from susun import kemas


def kerja(j):
    import meme, potret; o = []
    for k, cv, an in meme.semua(j):
        im = cv.im; bb = im.getbbox(); b = io.BytesIO(); im.crop(bb).save(b, 'PNG'); o.append((k, b.getvalue(), bb[0] - an[0], bb[1] - an[1]))
    return o


if __name__ == '__main__':
    import meme; rec = []
    with Pool(4) as p:
        for o in p.imap_unordered(kerja, meme.TOKOH, 1): rec += o
    im, r = kemas(sorted(rec), 1024, 2048); print(len(r), 'gambar', [i.size for i in im]); assert len(im) == 1, len(im); out = sys.argv[1] + '/skin'
    im[0].save(out + '/meme.png', optimize=False, compress_level=9); json.dump(r, open(out + '/meme.json', 'w'), separators=(',', ':'), sort_keys=True); print(os.path.getsize(out + '/meme.png') // 1024, 'KB')
    if len(sys.argv) > 2:
        d = {k: im[0].crop((e[1], e[2], e[1] + e[3], e[2] + e[4])) for k, e in r.items()}; baris = {}
        for k in sorted(d): baris.setdefault(k.split('/')[0], []).append(k)
        y = 4; W = 1500; M = Image.new('RGBA', (W, 3000), (120, 150, 110, 255))
        for t in meme.TOKOH:
            x = 4; h = 0
            for k in baris.get(t, []):
                g = d[k]
                if x + g.width + 4 > W: x = 4; y += h + 4; h = 0
                M.alpha_composite(g, (x, y)); x += g.width + 4; h = max(h, g.height)
            y += h + 10
        M.crop((0, 0, W, y)).save(sys.argv[2])
