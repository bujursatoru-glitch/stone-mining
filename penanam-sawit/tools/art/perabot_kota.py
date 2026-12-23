"""Perabot perluasan dunia: taman bermain, pagar sekolah, rambu, tambang, kampung nelayan, dan acara desa."""
from perabot import *
from kota import PUTIH, DAUN, _bising

ARANG = Bahan(ramp('0b0d11 16191f 262a31 3b4048 565c64'), lambda u, v, x, y, z: _bising(x + y, z + y, .5) * 1.3)
MERAH, BIRU, KUNING, HIJAU_ = polos('c5342e'), polos('3f7fae'), polos('e8b93a'), polos('3f8f5a')


def ayunan():
    g = Bgn()
    for x in (-30, 30):
        for s in (-1, 1): g.bagian(); g.kapsul((x, s * 9, 0), (x, 0, 38), 1.4, 1.2, BIRU, 6)
    g.bagian(); g.kapsul((-31, 0, 38), (31, 0, 38), 1.5, 1.5, MERAH, 8)
    for x, y, z in ((-13, -3, 11), (13, 2, 11.6)):
        for s in (-4, 4): g.bagian(); g.kapsul((x + s, 0, 38), (x + s, y, z), .6, .6, KROM, 4)
        g.k(x - 6, x + 6, y - 3, y + 3, z - 1.4, z, KUNING)
    return R(g, 100, 90, 50, 66)


def perosotan():
    g = Bgn(); [g.k(x - 1, x + 1, y, y + 2, 0, 34, KUNING) for x in (-22, -10) for y in (-6, 6)]; g.k(-23, -9, -7, 9, 24, 26, MERAH); [g.k(-22, -10, -7.4, -6, 4 + i * 5, 5.4 + i * 5, KUNING) for i in range(4)]
    g.bagian(); g.segi([(-9, -6, 26), (24, -6, 4), (32, -6, 3), (32, 7, 3), (24, 7, 4), (-9, 7, 26)], BIRU, n=(.5, -.3, .8)); g.kapsul((-9, -7, 28), (24, -7, 6), 1.2, 1.2, polos('2f5f8a'), 6); g.kapsul((-9, 7, 28), (24, 7, 6), 1.2, 1.2, polos('2f5f8a'), 6); return R(g, 100, 90, 50, 66)


def jungkat():
    g = Bgn(); g.k(-3, 3, -4, 4, 0, 9, BIRU); g.bagian(); g.kotak((0, 0, 11), (58, 7, 2.4), KUNING, ry(.16)); [g.k(s * 24 - 1, s * 24 + 1, -4, 4, 11 - s * 4, 18 - s * 4, MERAH) for s in (-1, 1)]; return R(g)


def gawang(kiri=True):
    g = Bgn(); s = 1 if kiri else -1; jr = Bahan(ramp('8f9a94 b0b9b2 cdd3cc e2e6df f4f6f0'), lambda u, v, x, y, z: np.where((np.floor(y / 2.6).astype(int) + np.floor(z / 2.6).astype(int)) % 2 == 0, .6, -1.4))
    g.bagian(); g.segi([(-10 * s, -26, 0), (-10 * s, 26, 0), (0, 26, 26), (0, -26, 26)], jr, n=(s, 0, .3))
    for y in (-26, 26): g.bagian(); g.kapsul((0, y, 0), (0, y, 26), 1.5, 1.5, PUTIH, 8)
    g.bagian(); g.kapsul((0, -26, 26), (0, 26, 26), 1.5, 1.5, PUTIH, 8); return R(g, 60, 110, 30, 76)


def ring_basket(kiri=True):
    g = Bgn(); s = 1 if kiri else -1; g.bagian(); g.kapsul((-6 * s, 0, 0), (-6 * s, 0, 44), 1.7, 1.5, polos('3f6a94'), 8); g.k(-3 * s - 1, -3 * s + 1, -12, 12, 40, 56, PUTIH); g.k(-3 * s - 1.4 * s, -3 * s + 1.4 * s, -5, 5, 43, 50, MERAH); g.bagian(); g.putar([(0, 4.4), (1.2, 4.4)], (3 * s, 0, 42), (0, 0, 1), polos('e0672a'), 14); g.putar([(0, 2.6), (6, 4.2)], (3 * s, 0, 36), (0, 0, 1), Bahan(PUTIH.ramp, lambda u, v, x, y, z: np.where(np.mod(u * 12, 1) < .5, .3, -1.6)), 14); return R(g, 60, 100, 30, 76)


def rak_sepeda():
    g = Bgn(); g.k(-26, 26, 4, 6, 0, 9, KROM)
    from kendaraan import sepeda_b
    for i, c in enumerate((-17, 0, 17)): q = Bgn(); sepeda_b(q, 0); g.gabung(q, rz(.12 * (i - 1)), (c, 0, 0))
    return R(g, 100, 90, 50, 66)


def tong_sampah():
    g = Bgn()
    for x, c in ((-10, '4f8f4a'), (0, 'd9a93f'), (10, '3f6f9c')): g.k(x - 4.2, x + 4.2, -3.6, 3.6, 2, 14, polos(c)); g.k(x - 4.8, x + 4.8, -4.2, 4.2, 14, 16.4, polos(c, .5)); g.k(x - 2, x + 2, -4, -3.6, 7, 10, PUTIH)
    g.k(-16, 16, 1, 3, 0, 2, HITAM); return R(g)


def bak_sampah():
    g = Bgn(); g.k(-24, 24, -10, 12, 3, 22, polos('4f7a4a')); g.k(-25, 25, -11, 13, 20, 23, polos('3a5f38')); g.barang(-21, 21, -8, 20, 4, 14, 9, ('8a8478', '3b3f46', '6a7a5c', 'c9c2b0')); [g.k(x - 2, x + 2, -9, -6, 0, 3, HITAM) for x in (-18, 18)]; return R(g, 90, 80, 45, 56)


def pagar_tembok(c, arah='h'):
    g = Bgn(); W_ = polos('ece8da'); L = polos(c)
    if arah == 'h':
        g.k(-16, 16, -2, 2, 0, 8, W_); g.k(-16, 16, -2.6, 2.6, 8, 9.6, L); [g.k(x - .8, x + .8, -.8, .8, 9.6, 21, L) for x in (-13, -8, -3, 2, 7, 12)]; g.k(-16, 16, -.9, .9, 17, 18.4, L); g.k(-16, -13.6, -2.6, 2.6, 0, 22, W_)
    else:
        g.k(-2, 2, 0, 32, 0, 8, W_); g.k(-2.6, 2.6, 0, 32, 8, 9.6, L); [g.k(-.8, .8, y, y + 1.4, 9.6, 21, L) for y in (4, 10, 16, 22, 28)]; g.k(-.9, .9, 0, 32, 17, 18.4, L); g.k(-2.6, 2.6, 0, 3, 0, 22, W_)
    return R(g)


def pagar_kawat(arah='h'):
    g = Bgn(); j = Bahan(ramp('5a6668 7f8c8e a2aeae c3cccb e2e7e4'), lambda u, v, x, y, z: np.where((np.floor((x + y) / 2).astype(int) + np.floor(z / 2).astype(int)) % 2 == 0, .3, -2.2))
    if arah == 'h': g.k(-16, -14, -1, 1, 0, 24, KROM); g.k(-16, 16, -.5, .5, 2, 22, j); g.k(-16, 16, -.8, .8, 22, 23.4, KROM)
    else: g.k(-1, 1, 0, 2, 0, 24, KROM); g.k(-.5, .5, 0, 32, 2, 22, j); g.k(-.8, .8, 0, 32, 22, 23.4, KROM)
    return R(g)


def hidran():
    g = Bgn(); g.bagian(); g.silinder((0, 0, 0), (0, 0, 2), 4.6, MERAH, 12); g.silinder((0, 0, 2), (0, 0, 13), 3.2, MERAH, 12); g.elips((0, 0, 13.6), (3.6, 3.6, 3), MERAH); g.kapsul((-5.4, 0, 9), (5.4, 0, 9), 1.6, 1.6, polos('e8c04a'), 8); g.kapsul((0, -4.6, 7), (0, 0, 7), 1.8, 1.8, polos('e8c04a'), 8); return R(g, 40, 50, 20, 36)


def air_mancur():
    g = Bgn(); AIRB = Bahan(ramp('2f6f8a 4a93aa 72b8c6 a4dbe0 e2f7f4'), lambda u, v, x, y, z: np.sin(x * .9) * np.cos(y * 1.1) * .8, datar=True); g.bagian(); g.putar([(0, 34), (9, 35), (9.1, 30)], (0, 0, 0), (0, 0, 1), SEMEN, 30); g.putar([(0, .1), (.01, 30)], (0, 0, 7), (0, 0, 1), AIRB, 30); g.silinder((0, 0, 7), (0, 0, 22), 4, PUTIH, 14); g.putar([(0, 5), (5, 15), (5.1, 13)], (0, 0, 20), (0, 0, 1), SEMEN, 22); g.putar([(0, .1), (.01, 13)], (0, 0, 23.6), (0, 0, 1), AIRB, 20); g.silinder((0, 0, 24), (0, 0, 31), 2, PUTIH, 10); g.putar([(0, 4), (3, 6), (3.1, 5)], (0, 0, 31), (0, 0, 1), SEMEN, 14)
    for i in range(10): a = i * TAU / 10; g.bagian(); g.kapsul((math.cos(a) * 5, math.sin(a) * 5, 36), (math.cos(a) * 9, math.sin(a) * 9, 26), .7, .9, AIRB, 5); g.kapsul((math.cos(a) * 14, math.sin(a) * 14, 25), (math.cos(a) * 20, math.sin(a) * 20, 9), .7, 1, AIRB, 5)
    return R(g, 110, 110, 55, 80)


def rambu(jenis):
    g = Bgn(); g.bagian(); g.kapsul((0, 0, 0), (0, 0, 40), 1.2, 1.2, KROM, 6); g.bagian()
    if jenis == 'sekolah': g.segi([(-9, -2, 43), (0, -2, 34), (9, -2, 43), (0, -2, 52)], KUNING, n=(0, -1, 0)); [g.k(x - 1, x + 1, -2.8, -2, 39, 45, HITAM) for x in (-2.4, 2.4)]; [(g.bagian(), g.elips((x, -2.6, 47), (1.4, .6, 1.4), HITAM)) for x in (-2.4, 2.4)]
    elif jenis == 'stop': g.elips((0, -2, 44), (8.6, 1.4, 8.6), MERAH); g.k(-5, 5, -4, -3, 42.6, 45.4, PUTIH)
    else: g.k(-8, 8, -2.4, -1, 36, 52, polos('2f6fae')); g.k(-3.4, -1, -3, -2.4, 39, 49, PUTIH); g.k(-1, 3.4, -3, -2.4, 47, 49, PUTIH); g.k(1.6, 3.6, -3, -2.4, 43, 49, PUTIH); g.k(-1, 3.4, -3, -2.4, 43, 44.6, PUTIH)
    return R(g, 50, 80, 25, 66)


def lampu_merah(w=0):
    g = Bgn(); g.bagian(); g.kapsul((0, 0, 0), (0, 0, 46), 1.5, 1.3, HITAM, 8); g.k(-5, 5, -4, 2, 44, 66, HITAM)
    for i, c in enumerate(('d8402c', 'e8b03a', '4fb85a')): g.bagian(); g.elips((0, -4.4, 62 - i * 7), (2.8, 1, 2.8), Bahan(kain(c), datar=True, dasar=2) if i == (0, 2)[w] else Bahan(kain(c), dasar=-2.4))
    return R(g, 50, 100, 25, 80)


def tiang_listrik():
    g = Bgn(); g.bagian(); g.kapsul((0, 0, 0), (0, 0, 96), 2.2, 1.5, BETON, 10); g.k(-18, 18, -1.4, 1.4, 86, 88.6, HITAM); g.k(-14, 14, -1.4, 1.4, 78, 80.4, HITAM); [(g.bagian(), g.elips((x, 0, 90.5), (1.7, 1.7, 2.4), polos('8fa9b0'))) for x in (-16, 0, 16)]; g.k(3, 10, -4, 4, 62, 73, polos('8f9a98')); return R(g, 60, 130, 30, 112)


def reklame(teks1, teks2, c):
    g = Bgn(); [g.k(x - 2, x + 2, -2, 2, 0, 40, HITAM) for x in (-30, 30)]; g.k(-46, 46, -3, 1, 38, 72, polos('e8e4d4')); g.k(-43, 43, -3.6, -3, 41, 69, polos(c)); g.tulis += [(0, -4, 60, teks1, rgb('fff4d8')), (0, -4, 50, teks2, rgb('ffd98a'))]; h = rupa(g, 120, 110, 60, 86); cv = h.cv
    for x, y, z, t, w in g.tulis: a, b, _ = h.titik((x, y, z)); tulis(cv, a, b, t, w)
    return cv


def umbul(c1, c2):
    g = Bgn(); g.bagian(); g.kapsul((0, 0, 0), (0, 0, 62), 1.1, .8, BAMBU(), 6); K = Bahan(kain(c1), lambda u, v, x, y, z: np.where(np.mod(z, 16) < 8, 0, -9)) if False else polos(c1); q = polos(c2)
    for i in range(5): z = 58 - i * 9; g.bagian(); w = 12 - i * 1.6; g.segi([(1, 0, z), (1 + w, -1, z - 3), (1 + w * .8, -1.6, z - 9), (1, 0, z - 9)], K if i % 2 == 0 else q, n=(.2, -1, .1))
    return R(g, 50, 100, 20, 80)


def BAMBU(): return Bahan(HIJAU['bambu'][:5], lambda u, v, x, y, z: np.where(np.mod(v, 9) < 1.2, -1.2, .2))


def spanduk(teks, c, t='ffffff'):
    g = Bgn(); [(g.bagian(), g.kapsul((x, 0, 0), (x, 0, 54), 1.5, 1.2, BAMBU(), 6)) for x in (-62, 62)]; g.k(-60, 60, -1, 0, 34, 50, polos(c)); g.tulis.append((0, -1.8, 42, teks, rgb(t))); h = rupa(g, 150, 90, 75, 70); cv = h.cv
    for x, y, z, s, w in g.tulis: a, b, _ = h.titik((x, y, z)); tulis(cv, a, b, s, w)
    return cv


def tenda(c1, c2='efe7d0', isi=1):
    g = Bgn(); [g.k(x - 1.2, x + 1.2, y - 1.2, y + 1.2, 0, 40, KROM) for x in (-26, 26) for y in (0, 34)]; g.k(-24, 24, 4, 16, 0, 15, polos(c1)); g.k(-25, 25, 2, 18, 15, 17, KAYU_P); g.barang(-22, 22, 5, 17, isi, 8, 8)
    for i in range(7): b = polos(c1 if i % 2 == 0 else c2); x = -31 + i * 62 / 7; w = 62 / 7; g.bagian(); g.segi([(x, -6, 38), (x + w, -6, 38), (x + w * (1 - (i - 3) * .1), 17, 54), (x - w * (i - 3) * .1 + 0, 17, 54)], b, n=(0, -.5, .85)); g.segi([(x, -6, 34), (x + w, -6, 34), (x + w, -6, 38), (x, -6, 38)], b, n=(0, -1, 0))
    return R(g, 90, 100, 45, 76)


def meja_payung(c='c5342e'):
    g = Bgn(); g.bagian(); g.kapsul((0, 0, 0), (0, 0, 40), .9, .9, KROM, 6); g.silinder((0, 0, 11), (0, 0, 12.6), 10, PUTIH, 18); g.putar([(0, 21), (8, 11), (12, .6)], (0, 0, 32), (0, 0, 1), Bahan(kain(c), lambda u, v, x, y, z: np.where(np.floor(u * 8).astype(int) % 2 == 0, 0, 2.2)), 24); [g.k(x - 4, x + 4, -4, 4, 6, 7.6, KAYU_P) for x in (-17, 17)]; [g.k(x - 1, x + 1, -1, 1, 0, 6, HITAM) for x in (-17, 17)]; return R(g)


def pot_besar():
    g = Bgn(); g.k(-15, 15, -6, 6, 0, 9, SEMEN); g.k(-16, 16, -7, 7, 8, 10, polos('c9b48a')); r = random.Random(2)
    for i in range(7): x = -12 + i * 4; g.bagian(); g.elips((x, r.uniform(-2, 2), 13 + r.uniform(0, 2)), (4, 3.6, 4.4), DAUN()); g.elips((x + 1, -4, 14 + r.uniform(0, 3)), (1.4, 1, 1.4), polos(r.choice(('d86a94', 'f2c94c', 'e8604a'))))
    return R(g)


# ------------------------------------------------------------------ tambang dan hutan
def batubara(n=1):
    g = Bgn(); g.bagian(); r = 20 * n; g.putar([(0, r), (r * .28, r * .78), (r * .55, r * .45), (r * .78, 1)], (0, 0, 0), (0, 0, 1), ARANG, 24, .8); return R(g, 130, 100, 65, 76)


def ekskavator():
    g = Bgn(); K = polos('e0a02c'); [(g.bagian(), g.kapsul((-20, y, 5), (20, y, 5), 5, 5, HITAM, 10)) for y in (-11, 11)]; g.k(-14, 14, -8, 8, 6, 12, HITAM); g.k(-22, 12, -11, 11, 12, 26, K); g.k(-2, 14, -11, 1, 26, 44, K); g.k(0, 13, -11.8, -11, 29, 41, KACA); g.k(14, 14.8, -10, 0, 29, 41, KACA); g.bagian(); g.kapsul((10, 6, 24), (40, 6, 50), 4, 3.2, K, 8); g.kapsul((40, 6, 50), (58, 6, 22), 3.2, 2.4, K, 8); g.kapsul((14, 6, 34), (32, 6, 44), 1.4, 1.4, KROM, 6); g.bagian(); g.segi([(50, -2, 20), (66, -2, 18), (62, -2, 4), (50, -2, 8)], HITAM, n=(0, -1, .1)); g.segi([(50, -2, 20), (66, -2, 18), (66, 13, 18), (50, 13, 20)], HITAM, n=(0, 0, 1)); g.k(-24, -18, -10, 10, 14, 28, HITAM); return R(g, 170, 110, 75, 80)


def tunggul(b=0):
    g = Bgn(); k = KULITKAYU['coklat']; g.bagian(); h = 7 + b * 3; g.silinder((0, 0, 0), (0, 0, h), 8 + b, k, 14, Bahan(ramp('8a6a44 ab8758 caa670 e2c48e f2deb4'), lambda u, v, x, y, z: np.where(np.floor(np.hypot(x, y) / 2).astype(int) % 2 == 0, .2, -.6), datar=True)); [(g.bagian(), g.kapsul((math.cos(a) * 7, math.sin(a) * 6, 2), (math.cos(a) * 13, math.sin(a) * 10, 0), 2.4, 1, k, 6)) for a in (.4, 1.9, 3.3, 4.9)]; return R(g, 50, 50, 25, 32)


def gelondongan():
    g = Bgn(); k = KULITKAYU['coklat']; m = Bahan(ramp('8a6a44 ab8758 caa670 e2c48e f2deb4'), datar=True)
    for y, z in ((-8, 6), (4, 6), (16, 6), (-2, 16), (10, 16), (4, 26)): g.bagian(); g.silinder((-34, y, z), (34, y, z), 5.8, k, 12, m)
    return R(g, 110, 90, 55, 62)


def bibit_rak():
    g = Bgn(); g.k(-26, 26, -9, 9, 6, 8, KAYU_P); [g.k(x - 1, x + 1, y - 1, y + 1, 0, 6, TIANG) for x in (-24, 24) for y in (-7, 7)]
    for i in range(12): x = -21 + (i % 6) * 8.4; y = -4 + (i // 6) * 8; g.bagian(); g.silinder((x, y, 8), (x, y, 12), 2.6, HITAM, 8); g.elips((x, y, 16), (3, 2.8, 4), DAUN())
    return R(g)


# ------------------------------------------------------------------ pesisir dan sawah
def jaring():
    g = Bgn(); j = Bahan(ramp('27504f 3a6f6a 58938a 82b8aa b4dccb'), lambda u, v, x, y, z: np.where((np.floor((x + z) / 2.4).astype(int) + np.floor((x - z) / 2.4).astype(int)) % 2 == 0, .5, -1.6)); [(g.bagian(), g.kapsul((x, 0, 0), (x, 0, 30), 1.4, 1.2, TIANG, 6)) for x in (-28, 28)]; g.bagian(); g.kapsul((-28, 0, 29), (28, 0, 29), 1, 1, TIANG, 6)
    for i in range(7): a, b = -28 + i * 8, -20 + i * 8; za, zb = 8 + abs(i - 3.5) * 2, 8 + abs(i - 2.5) * 2; g.segi([(a, -1, 29), (b, -1, 29), (b, -2, zb), (a, -2, za)], j, n=(0, -1, .1))
    return R(g)


def rak_ikan():
    g = Bgn(); [g.k(x - 1, x + 1, y - 1, y + 1, 0, 14, TIANG) for x in (-28, 28) for y in (-9, 9)]; g.k(-30, 30, -11, 11, 14, 15.6, ANYAM); r = random.Random(3)
    for i in range(18): x = -25 + (i % 9) * 6.2; y = -5 + (i // 9) * 10; g.bagian(); g.elips((x, y, 16.4), (1.6, 4, .9), polos(r.choice(('c9b48a', 'b89a70', 'd8c8a0'))), rz(r.uniform(-.3, .3)))
    return R(g)


def jerami():
    g = Bgn(); g.bagian(); g.putar([(0, 15), (12, 13), (22, 7), (27, 1)], (0, 0, 0), (0, 0, 1), Bahan(ramp('6a5228 96783c c09c52 dcbd74 f0dca0'), lambda u, v, x, y, z: np.where((np.floor(u * 40).astype(int) * 3 + np.floor(v / 3).astype(int) * 5) % 4 == 0, -.8, .25)), 20); return R(g)


def orang_sawah():
    g = Bgn(); g.bagian(); g.kapsul((0, 0, 0), (0, 0, 36), 1.2, 1.2, TIANG, 6); g.kapsul((-15, 0, 25), (15, 0, 25), 1, 1, TIANG, 6); g.k(-7, 7, -2, 2, 13, 27, polos('b8503c')); g.k(-15, -7, -1.6, 1.6, 21, 27, polos('b8503c')); g.k(7, 15, -1.6, 1.6, 21, 27, polos('b8503c')); g.bagian(); g.elips((0, 0, 32), (4.4, 4, 4.4), polos('d9c9a0')); g.putar([(0, 10), (4, 4), (7, .4)], (0, 0, 34), (0, 0, 1), Bahan(ramp('5a3d20 8a6432 b98d4c d9b46e f0d797')), 16); return R(g)


def kandang():
    g = Bgn(); g.k(-22, 22, 0, 22, 6, 24, Bahan(ramp('3a2a1c 5e4630 86694a ad8c66 cfb08a'), lambda u, v, x, y, z: np.where(np.mod(x, 5) < 2, .4, -2.4))); [g.k(x - 1.4, x + 1.4, 0, 3, 0, 6, TIANG) for x in (-20, 20)]; g.pelana(-26, 26, -5, 27, 24, 10, rumbia()); return R(g, 90, 80, 45, 56)


def garis_polisi():
    g = Bgn(); [g.k(x - 1, x + 1, -1, 1, 0, 24, HITAM) for x in (-16, 16)]; g.k(-16, 16, -1.4, -.6, 17, 21, Bahan(kain('e8c02a'), lambda u, v, x, y, z: np.where(np.mod(x + z, 9) < 4, -4.2, .3))); return R(g)


def barikade():
    g = Bgn(); M = Bahan(kain('e0e0dc'), lambda u, v, x, y, z: np.where(np.mod(x + z, 12) < 6, 0, -.2)); [g.k(-20, 20, -2, 0, z, z + 5, Bahan(kain('d8452e'), lambda u, v, x, y, z: np.where(np.mod(x, 12) < 6, 0, 3.2))) for z in (9, 17)]; [(g.bagian(), g.kapsul((x, s * 7, 0), (x, 0, 24), 1.2, 1, KROM, 6)) for x in (-17, 17) for s in (-1, 1)]; return R(g)


def bianglala(f=0):
    g = Bgn(); W_ = PUTIH; c = (0, 10, 74); [(g.bagian(), g.kapsul((s * 34, y, 0), c, 2, 1.6, MERAH, 8)) for s in (-1, 1) for y in (4, 18)]; warna = ('c5342e', 'e8b93a', '3f8f5a', '3f7fae', '9a5fae', 'e0672a', '4fb0b8', 'd86a94')
    for i in range(8):
        a = i * TAU / 8 + f * TAU / 32; b = a + TAU / 8; P = np.array([math.cos(a) * 58, 8, 74 + math.sin(a) * 58]); Q = np.array([math.cos(b) * 58, 8, 74 + math.sin(b) * 58]); g.bagian(); g.kapsul(P, Q, 1.3, 1.3, W_, 5); g.kapsul(c, P, .9, .9, W_, 5); g.kapsul(np.array(c) + (P - np.array(c)) * .55, np.array(c) + (Q - np.array(c)) * .55, .8, .8, polos('e8b93a'), 5)
        g.bagian(); g.k(P[0] - 7, P[0] + 7, -2, 8, P[2] - 15, P[2] - 7, polos(warna[i])); g.k(P[0] - 8, P[0] + 8, -3, 9, P[2] - 2, P[2] + 1, polos(warna[i])); [g.k(P[0] + s - .5, P[0] + s + .5, 2, 3, P[2] - 7, P[2] - 2, KROM) for s in (-6, 6)]
    g.k(-40, 40, -2, 24, 0, 5, polos('5a6a72')); return rupa(g, 170, 170, 85, 146).cv


def kipas_asap(f=0): return api(f)


def perabot_kota():
    o = {}; S = (40, 66); A = lambda n, c, a=S: o.__setitem__(n, (c, a))
    A('ayunan', ayunan(), (50, 66)); A('perosotan', perosotan(), (50, 66)); A('jungkat', jungkat()); A('gawang_kiri', gawang(True), (30, 76)); A('gawang_kanan', gawang(False), (30, 76)); A('ring_kiri', ring_basket(True), (30, 76)); A('ring_kanan', ring_basket(False), (30, 76)); A('rak_sepeda', rak_sepeda(), (50, 66)); A('tong_sampah', tong_sampah()); A('bak_sampah', bak_sampah(), (45, 56))
    for n, c in (('sd', 'b8382c'), ('smp', '2f5a8a'), ('sma', '5a6a72')): A(f'pagar_{n}_h', pagar_tembok(c)); A(f'pagar_{n}_v', pagar_tembok(c, 'v'))
    A('pagar_kawat_h', pagar_kawat()); A('pagar_kawat_v', pagar_kawat('v')); A('hidran', hidran(), (20, 36)); A('air_mancur', air_mancur(), (55, 80)); A('rambu_sekolah', rambu('sekolah'), (25, 66)); A('rambu_stop', rambu('stop'), (25, 66)); A('rambu_parkir', rambu('parkir'), (25, 66)); A('lampu_merah/0', lampu_merah(0), (25, 80)); A('lampu_merah/1', lampu_merah(1), (25, 80)); A('tiang_listrik', tiang_listrik(), (30, 112))
    A('reklame0', reklame('PUPUK ORGANIK', 'PANEN MELIMPAH', '2f6a4c'), (60, 86)); A('reklame1', reklame('JAGA HUTAN', 'JAGA SUNGAI', '24456a'), (60, 86)); A('reklame2', reklame('KOPI ETAM', 'SEDAP SELALU', '7a3a24'), (60, 86))
    for i, (a, b) in enumerate((('c5342e', 'f4f0e6'), ('e8b93a', '3f8f5a'), ('3f7fae', 'e8b93a'))): A(f'umbul{i}', umbul(a, b), (20, 80))
    A('spanduk_pasar', spanduk('PASAR MALAM DESA', 'b8382c', 'ffe9a8'), (75, 70)); A('spanduk_selamat', spanduk('SELAMAT DATANG', 'c5342e'), (75, 70)); A('spanduk_panen', spanduk('PESTA PANEN', '2f6a4c', 'ffe9a8'), (75, 70)); A('spanduk_aspirasi', spanduk('DENGAR SUARA WARGA', 'f0ead8', '2a2f38'), (75, 70)); A('spanduk_harga', spanduk('HARGA ADIL PETANI', 'f0ead8', 'a8241f'), (75, 70))
    for i, c in enumerate(('c5342e', '3f7fae', '3f8f5a', 'e0862f')): A(f'tenda{i}', tenda(c, isi=i + 3), (45, 76))
    A('meja_payung0', meja_payung()); A('meja_payung1', meja_payung('3f7fae')); A('pot_besar', pot_besar()); A('batubara0', batubara(), (65, 76)); A('batubara1', batubara(1.8), (65, 76)); A('ekskavator', ekskavator(), (75, 80)); A('tunggul0', tunggul(), (25, 32)); A('tunggul1', tunggul(1), (25, 32)); A('gelondongan', gelondongan(), (55, 62)); A('bibit_rak', bibit_rak()); A('jaring', jaring()); A('rak_ikan', rak_ikan()); A('jerami', jerami()); A('orang_sawah', orang_sawah()); A('kandang', kandang(), (45, 56)); A('garis_polisi', garis_polisi()); A('barikade', barikade())
    for f in range(4): A(f'bianglala/{f}', bianglala(f), (85, 146))
    return o
