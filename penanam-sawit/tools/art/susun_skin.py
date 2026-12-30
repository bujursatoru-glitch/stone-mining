"""Rakit skin pemain: python3 susun_skin.py <folder game/art> [skin ...]. Tiap skin satu lembar sendiri yang baru dimuat saat dipakai.

Isi lembar: semua gerak pemain, kendaraan yang pengendaranya terlihat, dan potret. Nama rekamnya sama dengan milik "petani"
tetapi memakai nama skin, dan kendaraan memakai "k/<varian>@<skin>/<arah>/<frame>".
Letak kepala tiap gambar pemain (untuk aksesori) ditulis ke art/skin/kepala.json, dan aksesorinya ke art/skin/aksesori.png.
"""
import hashlib, io, json, os, sys
from multiprocessing import Pool
from PIL import Image
from susun import kemas

NAIK = ('sepeda', 'motor', 'motor_kebun', 'motor_kebun_i', 'traktor', 'traktor_i', 'perahu', 'perahu_i')
HELM = ('motor', 'motor_kebun', 'motor_kebun_i')


def kerja(a):
    import orang, gerak, kendaraan as k, potret, skin
    jenis, id_, bag = a; o = []; kp = {}
    def tambah(n, cv, an, pangkas=True):
        im = cv.im; bb = im.getbbox() if pangkas else (0, 0, im.width, im.height); c = im.crop(bb); b = io.BytesIO(); c.save(b, 'PNG'); o.append((n, b.getvalue(), bb[0] - an[0], bb[1] - an[1]))
    nm = 'petani' if id_ == 'petani' else 'skin_' + id_
    if jenis == 'gerak':
        for i, (q, p, ar, al) in enumerate(gerak.semua(nm)):
            if i % 4 != bag: continue
            cv = orang.gambar(nm, p, ar, al) if id_ != 'petani' else None
            if cv is not None: tambah(id_ + q[len(nm):], cv, (orang.OX, orang.OY))
            # letak pusat kepala dan miringnya, untuk aksesori
            import numpy as np, math
            J = orang.rangka(orang.ORANG[nm], p)
            kp[id_ + q[len(nm):]] = _kepala(orang, J, ar)
    elif jenis == 'naik':
        for v in NAIK:
            j, org, isi, n = k.VARIAN[v]; sp = skin.PENGENDARA_SKIN[id_] if v in HELM else skin.SKIN[id_]; k.VARIAN['_' + id_] = (j, dict(sp), isi, n)
            for ar in range(9):
                for f in range(n): tambah(f'k/{v}@{id_}/{ar}/{f}', k.kendaraan('_' + id_, ar, f), (k.KANVAS[2], k.KANVAS[3]))
    elif jenis == 'potret':
        for r in potret.RAUT: tambah(f'potret/{id_}/{r}', potret.potret(nm, r), (0, 0), False)
    return id_, o, kp


def _kepala(orang, J, ar):
    import numpy as np, math
    yaw = orang.ARAH[ar]; g = orang.Bentuk(); g.bagian(); g.elips(J['K'], (1, 1, 1), orang.Bahan(orang.KULIT['sawo']))
    h = orang.rupa(g, orang.W, orang.H, orang.OX, orang.OY, yaw, pitch=orang.MIRING); q = h.titik(J['K']); v = h.R @ J['Rh'] @ np.array([0, 0, 1.]); f = h.R @ J['Rh'] @ np.array([0, -1., 0])
    return [round(float(q[0]) - orang.OX), round(float(q[1]) - orang.OY), int(abs(v[0]) > .34 or v[2] < .55)]


if __name__ == '__main__':
    import skin
    out = sys.argv[1] + '/skin'; os.makedirs(out, exist_ok=True); ID = sys.argv[2:] or [*skin.SKIN]; T = [(j, i, b) for i in ID for j, n in (('gerak', 4), ('naik', 1), ('potret', 1)) for b in range(n)] + [('gerak', 'petani', b) for b in range(4)]
    per = {i: [] for i in ID}; kp = {}
    with Pool(4) as p:
        for i, o, k in p.imap_unordered(kerja, T, 1): per.setdefault(i, []).extend(o); kp.setdefault(i, {}).update(k)
    import perabot_hidup
    rec = []
    for n, cv in perabot_hidup.aksesori().items(): bb = cv.im.getbbox(); b = io.BytesIO(); cv.im.crop(bb).save(b, 'PNG'); rec.append((n, b.getvalue(), bb[0] - 24, bb[1] - 24))
    im, r = kemas(sorted(rec), 256, 256); im[0].save(out + '/aksesori.png'); json.dump(r, open(out + '/aksesori.json', 'w'), separators=(',', ':'), sort_keys=True)
    lama = json.load(open(out + '/kepala.json')) if os.path.exists(out + '/kepala.json') else {}
    for i in ID:
        im, r = kemas(sorted(per[i]), 2048, 2048); assert len(im) == 1, (i, len(im)); im[0].save(f'{out}/{i}.png', optimize=False, compress_level=9); json.dump(r, open(f'{out}/{i}.json', 'w'), separators=(',', ':'), sort_keys=True); print(i, im[0].size, len(r), os.path.getsize(f'{out}/{i}.png') // 1024, 'KB')
    for i, k in kp.items(): lama[i] = {q[len(i) + 1:]: v for q, v in sorted(k.items())}
    json.dump(lama, open(out + '/kepala.json', 'w'), separators=(',', ':'), sort_keys=True); print('kepala KB', os.path.getsize(out + '/kepala.json') // 1024)
