"""Rakit semua gambar: python3 susun.py <folder game/art>. Dirender paralel, dibagi ke beberapa lembar supaya muat di ponsel.

Keluaran: atlas_<lembar>.png, atlas.json = {"lembar": [...], "rec": {nama: [lembar, x, y, w, h, ox, oy]}, "tapak": {bangunan: ...}}
"""
import hashlib, io, json, os, sys
from multiprocessing import Pool
from PIL import Image


def tugas():
    import orang, kendaraan, bangunan, kota, perluasan, usaha_desa, alam, gerak
    N = [n for n in orang.ORANG if n not in kendaraan.kendaraan_kota.PENGENDARA and not n.startswith('skin_') and n not in orang.duo.DUO]          # skin dan dua tokoh dramok punya lembar sendiri: susun_skin.py, susun_duo.py
    t = [('orang', n, 'orang') for n in N] + [('potret', n, 'ui') for n in N]
    for v in kendaraan.VARIAN: t.append(('kendaraan', v, 'kendaraan' if v.split('_')[0] in ('sepeda', 'motor', 'traktor', 'perahu') else 'kendaraan'))
    t += [('bangunan', b, 'dunia') for b in bangunan.BANGUNAN]
    import palms
    for s in palms.STAGES:
        for m in (palms.MUT if s in ('dewasa', 'produktif', 'tua') else ['normal']): t.append(('sawit', (s, m), 'dunia'))
    t += [('alam', None, 'dunia'), ('perabot', None, 'dunia'), ('perabot_kota', None, 'dunia'), ('perluasan', None, 'dunia'), ('lama', None, 'ui')]
    return t


def kerja(a):
    jenis, x, lembar = a; o = []; info = {}
    def tambah(n, cv, an, pangkas=True):
        im = cv.im; bb = im.getbbox() if pangkas else (0, 0, im.width, im.height)
        if bb is None: return
        c = im.crop(bb); b = io.BytesIO(); c.save(b, 'PNG'); o.append((n, lembar, b.getvalue(), bb[0] - an[0], bb[1] - an[1]))
    if jenis == 'orang':
        import gerak, orang
        for k, p, ar, al in gerak.semua(x): tambah(k, orang.gambar(x, p, ar, al), (orang.OX, orang.OY))
    elif jenis == 'potret':
        import potret
        for r in potret.RAUT: tambah(f'potret/{x}/{r}', potret.potret(x, r), (0, 0), False)
    elif jenis == 'kendaraan':
        import kendaraan as k
        for ar in range(9):
            for f in range(k.VARIAN[x][3]): tambah(f'k/{x}/{ar}/{f}', k.kendaraan(x, ar, f), (k.KANVAS[2], k.KANVAS[3]))
    elif jenis == 'bangunan':
        import bangunan as b, kota, perluasan, usaha_desa
        import numpy as np
        cv, an, malam, asap = b.bangunan(x); tambah('bgn/' + x, cv, an)
        if malam: tambah('malam/' + x, malam, an)
        T = np.concatenate(b.BANGUNAN[x]().t).reshape(-1, 8)[:, :3]; q = T[(T[:, 2] < 26) & (T[:, 1] > -3)]
        info = {x: dict(tapak=[round(float(q[:, 0].min())), round(float(q[:, 0].max())), round(float(max(8, q[:, 1].max()) * b.SP))], asap=[[round(a), round(c)] for a, c in asap], muka=round(float(-T[:, 1].min() * b.SP)))}
    elif jenis == 'sawit':
        import alam
        s, m = x; besar = s in ('dewasa', 'produktif', 'tua')
        for v in range(2 if m == 'normal' else 1):
            for f in ((0, 1, 2) if besar and m == 'normal' else ((1, 2) if besar else (0,))): tambah(f'sawit/{s}/{m}/{f}' + ('b' if v else ''), alam.sawit(s, m, f, v), (95, 176))
        if m == 'normal' and s != 'bibit': tambah(f'sawit/{s}/kering/0', alam.sawit(s, m, 0, 0, 1), (95, 176))
    elif jenis == 'alam':
        import alam
        for n, (c, an) in alam.alam().items(): tambah('obj/' + n, c, an)
    elif jenis == 'perabot':
        import perabot
        for n, (c, an) in perabot.perabot().items(): tambah('obj/' + n, c, an, not n.startswith('papan_jem') and not n.startswith('papan_rus') and not n.startswith('papan_der'))
        tambah('sawit/peremajaan/normal/0', perabot.tunggul_sawit(), (60, 70))
    elif jenis == 'perabot_kota':
        import perabot_kota
        import perabot_acara
        import perabot_cerita, perabot_desa, perabot_gawat, perabot_hidup, rumah_duo
        for n, (c, an) in {**perabot_kota.perabot_kota(), **perabot_acara.perabot_acara(), **perabot_desa.perabot_desa(), **perabot_gawat.perabot_gawat(), **perabot_cerita.perabot_cerita(), **perabot_hidup.perabot_hidup(), **rumah_duo.perabot_duo()}.items(): tambah('obj/' + n, c, an)
    elif jenis == 'perluasan':
        import perluasan
        for n, (c, an) in perluasan.perluasan().items(): tambah('obj/' + n, c, an)
    elif jenis == 'lama':
        import props
        import ikon
        g = {**{'ikon/' + k: c for k, c in props.icons().items()}, **{'ui/' + k: c for k, c in props.ui().items()}, **ikon.semua()}
        for k, c in g.items(): tambah(k, c, (0, 0), False)
        import kamar
        for k, c in kamar.semua().items(): tambah(k, c, (0, 0))
        # ikon 24 pixel yang dikecilkan ke 16 pixel, supaya ukuran kecil pun tetap memakai pixel utuh
        for k, c in g.items():
            if k.startswith('ikon/'): tambah('ikon_k/' + k[5:], ikon.kecil(c), (0, 0), False)
    return o, info


def kemas(rec, W, H):
    """Rak bertingkat. Kembali daftar lembar [(gambar, {nama: rect})]; gambar yang sama persis hanya disimpan sekali."""
    unik = {}; alias = {}
    for n, png, ox, oy in rec:
        h = hashlib.md5(png).hexdigest(); alias[n] = (h, ox, oy); unik.setdefault(h, Image.open(io.BytesIO(png)).convert('RGBA'))
    urut = sorted(unik.items(), key=lambda e: (-e[1].height, -e[1].width)); lembar = []; letak = {}
    rak = []            # tiap lembar: [[y, tinggi, x]], tinggi terpakai
    for h, im in urut:
        w, t = im.size; ok = False
        for i, (img, R, st) in enumerate(lembar):
            best = None
            for r in R:
                if r[2] + w + 2 <= W and t <= r[1] and (best is None or r[1] < best[1]) and t > r[1] * .62: best = r
            if best is None and st[0] + t + 2 <= H: best = [st[0], t, 2]; R.append(best); st[0] += t + 2
            if best is None:
                for r in R:
                    if r[2] + w + 2 <= W and t <= r[1]: best = r; break
            if best is not None: img.paste(im, (best[2], best[0])); letak[h] = (i, best[2], best[0], w, t); best[2] += w + 2; ok = True; break
        if not ok: img = Image.new('RGBA', (W, H)); lembar.append((img, [[2, t, 2 + w + 2]], [2 + t + 2])); img.paste(im, (2, 2)); letak[h] = (len(lembar) - 1, 2, 2, w, t)
    return [(l[0].crop((0, 0, W, min(H, l[2][0] + 1)))) for l in lembar], {n: [*letak[h], ox, oy] for n, (h, ox, oy) in alias.items()}


def ikon_aplikasi(out):
    import alam, potret
    from px import rgb
    from PIL import ImageDraw
    def isi(latar=True):
        im = Image.new('RGBA', (128, 128)); d = ImageDraw.Draw(im)
        if latar:
            for y in range(128): t = y / 127; d.line([(0, y), (127, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(rgb('f3b765'), rgb('4f7f52'))) + (255,))
            d.ellipse((30, 12, 98, 80), fill=(*rgb('fbe0a0'), 255))
        p = alam.sawit('produktif', 'normal', 2).im; p = p.crop(p.getbbox()); im.alpha_composite(p, (64 - p.width // 2, 6)); q = potret.potret('petani', 'senang').im; q = q.crop(q.getbbox()); im.alpha_composite(q, (64 - q.width // 2, 128 - q.height)); return im
    im = isi(); m = Image.new('L', (128, 128)); ImageDraw.Draw(m).rounded_rectangle((0, 0, 127, 127), 26, fill=255); r = Image.new('RGBA', (128, 128)); r.paste(im, (0, 0), m); r.resize((512, 512), 0).save(out + '/ikon.png')
    dp = Image.new('RGBA', (432, 432)); q = isi(False).resize((256, 256), 0); mk = Image.new('L', (432, 432)); ImageDraw.Draw(mk).ellipse((66, 66, 366, 366), fill=255); t = Image.new('RGBA', (432, 432)); t.alpha_composite(q, (88, 104)); dp.paste(t, (0, 0), mk); dp.save(out + '/ikon_depan.png')
    lt = Image.new('RGBA', (432, 432)); d = ImageDraw.Draw(lt)
    for y in range(432): t_ = y / 431; d.line([(0, y), (431, y)], fill=tuple(int(a + (b - a) * t_) for a, b in zip(rgb('f3b765'), rgb('4f7f52'))) + (255,))
    lt.save(out + '/ikon_latar.png')


if __name__ == '__main__':
    out = sys.argv[1]; T = tugas(); T.sort(key=lambda t: 0 if t[0] in ('orang', 'alam', 'perabot') else 1); per = {}; info = {}
    with Pool(4) as p:
        for i, (o, f) in enumerate(p.imap_unordered(kerja, T, 1)):
            info.update(f)
            for n, l, png, ox, oy in o: per.setdefault(l, []).append((n, png, ox, oy))
    lembar = []; rec = {}
    for l in ('ui', 'dunia', 'orang', 'kendaraan'):
        im, r = kemas(sorted(per[l]), 2048 if l != 'ui' else 1024, 2048)
        for i, g in enumerate(im): nm = f'atlas_{l}{i}'; g.save(f'{out}/{nm}.png', optimize=False, compress_level=9); print(nm, g.size)
        for n, q in r.items(): rec[n] = [len(lembar) + q[0], *q[1:]]
        lembar += [f'atlas_{l}{i}' for i in range(len(im))]
    ikon_aplikasi(out)
    json.dump(dict(lembar=lembar, rec=rec, bangunan=info), open(out + '/atlas.json', 'w'), separators=(',', ':'), sort_keys=True); print('gambar', len(rec))
