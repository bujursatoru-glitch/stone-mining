"""Benda untuk kejadian dan acara: bola, kebakaran, banjir, jalan rusak, kecelakaan, kunjungan, dan kegiatan warga."""
from perabot_kota import *
from perabot import api as _api


def bola(f=0):
    H = Bahan(ramp('8b9296 b9bfc0 dfe2df f6f6f0 ffffff'), lambda u, v, x, y, z: np.where((np.sin(x * 1.9 + f * TAU / 4) * np.cos(z * 1.9 + f) + np.sin(y * 2.1)) > .95, -3.4, .2))
    g = Bgn(); g.bagian(); g.elips((0, 0, 4), (3.9, 3.9, 3.9), H); return R(g, 24, 24, 12, 18)


def karung_pasir():
    g = Bgn(); b = Bahan(ramp('6a5a3c 8f7c56 b39d72 d2bf94 ebdcb8'), lambda u, v, x, y, z: np.where((np.floor(x * 1.2).astype(int) + np.floor(z * 1.2).astype(int)) % 3 == 0, -.5, .2))
    for z, xs in ((3.4, (-24, -8, 8, 24)), (9.4, (-16, 0, 16)), (15.4, (-8, 8))):
        for x in xs: g.bagian(); g.elips((x, 0, z), (8.6, 6, 3.9), b, rz(.08 * ((x + z) % 3 - 1)))
    return R(g)


def datar(w, h, gambar):
    """Bercak datar di tanah, digambar langsung dari kisi pixel."""
    cv = Cv(w, h); A = cv.arr(); ys, xs = np.mgrid[0:h, 0:w]; gambar(A, xs - w / 2 + .5, (ys - h / 2 + .5) * w / h, w / 2); return cv.setarr(A)


def _lubang(A, x, y, r):
    n = vnoise(64, 64, 5, 9); q = np.hypot(x, y) / r + (n[(y.astype(int)) % 64, x.astype(int) % 64] - .5) * .5
    for k, c in ((.86, '4a4038'), (.7, '3a3029'), (.52, '2b2520'), (.34, '3c5560')): A[q < k] = (*rgb(c), 255)


def _genangan(A, x, y, r):
    n = vnoise(64, 64, 7, 12); q = np.hypot(x, y) / r + (n[(y.astype(int)) % 64, x.astype(int) % 64] - .5) * .55
    for k, c, a in ((.88, '6a5a44', 150), (.8, '5b7a80', 205), (.62, '6d929a', 215), (.3, '9dbcc0', 225)): A[q < k] = (*rgb(c), a)


def _gosong(A, x, y, r):
    n = vnoise(64, 64, 4, 21); q = np.hypot(x, y) / r + (n[(y.astype(int)) % 64, x.astype(int) % 64] - .5) * .8
    for k, c, a in ((.9, '3a2f28', 120), (.72, '2a2320', 200), (.45, '1d1a1a', 230)): A[q < k] = (*rgb(c), a)
    A[(q < .6) & (n[(y.astype(int) * 3) % 64, (x.astype(int) * 3) % 64] > .82)] = (*rgb('8a8580'), 235)


def _karpet(A, x, y, r): A[...] = (*rgb('a8262a'), 255); A[np.abs(y) > r * .86] = (*rgb('d8a840'), 255); A[(np.abs(y) > r * .74) & (np.abs(y) <= r * .8)] = (*rgb('7a1a20'), 255); A[(x.astype(int) % 6 == 0) & (np.abs(y) < r * .7)] = (*rgb('9a2025'), 255)


def podium():
    g = Bgn(); g.k(-15, 15, -8, 8, 0, 5, polos('7a4a30')); g.k(-10, 10, -5, 5, 5, 25, polos('9a6238')); g.k(-11, 11, -7, 6, 25, 27.4, polos('6a3c26')); g.k(-6, 6, -5.6, -5, 10, 21, polos('c5342e')); g.k(-6, 6, -5.8, -5.2, 10, 15.4, PUTIH)
    for x in (-3, 3): g.bagian(); g.kapsul((x, -1, 27), (x * .5, -4, 34), .5, .5, HITAM, 5); g.elips((x * .5, -4.4, 35), (1.4, 1.4, 1.8), HITAM)
    return R(g)


def kursi(n=3):
    g = Bgn(); b = polos('3f7fae')
    for i in range(n): x = (i - (n - 1) / 2) * 17; [g.k(x + a - .8, x + a + .8, c - .8, c + .8, 0, 9, KROM) for a in (-5, 5) for c in (-4, 4)]; g.k(x - 6, x + 6, -5, 5, 9, 10.8, b); g.k(x - 6, x + 6, 4, 5.4, 10.8, 21, b)
    return R(g)


def kotak_mbg():
    g = Bgn(); g.k(-20, 20, -9, 9, 0, 2, KAYU_P); r = random.Random(4)
    for z in range(4):
        for x in range(4 - (z == 3)): X = -14 + x * 9.4 + (2.6 if z == 3 else 0); g.k(X - 4.2, X + 4.2, -6, 6, 2 + z * 4, 5.4 + z * 4, polos('ece6d2')); g.k(X - 4.3, X + 4.3, -6.1, 6.1, 5 + z * 4, 5.8 + z * 4, polos(('2f8a5a', 'e8862f')[(x + z) % 2]))
    return R(g)


def kamera_tv():
    g = Bgn(); [(g.bagian(), g.kapsul((math.cos(a) * 9, math.sin(a) * 9, 0), (0, 0, 24), .9, .9, HITAM, 5)) for a in (.5, 2.6, 4.7)]; g.k(-8, 7, -4, 4, 24, 32, HITAM); g.k(-14, -8, -2.4, 2.4, 25.6, 30.4, KROM); g.k(2, 6, -5, -4, 26, 30, polos('c5342e')); return R(g, 50, 60, 25, 46)


def tiang_tumbang():
    g = Bgn(); g.bagian(); g.kapsul((-46, 4, 3), (40, -3, 6), 2.4, 1.7, BETON, 10); g.k(30, 33, -20, 14, 5, 8, HITAM); [(g.bagian(), g.elips((31.5, y, 9), (1.8, 1.8, 2.2), polos('8fa9b0'))) for y in (-16, 0, 11)]
    for a, c in (((31, -16, 8), (8, -24, .6)), ((31, 11, 8), (54, 17, .6))): g.bagian(); g.kapsul(a, c, .5, .5, HITAM, 4)
    return R(g, 120, 80, 60, 56)


def papan_proyek():
    g = Bgn(); [g.k(x - 1.2, x + 1.2, -1, 1, 0, 20, TIANG) for x in (-24, 24)]; g.k(-32, 32, -2, 0, 18, 46, polos('e9e5d6')); g.k(-32, 32, -2.6, -2, 39, 46, polos('2f5f8a')); g.tulis += [(0, -3, 42.6, 'PROYEK JALAN', rgb('fff4d8')), (0, -3, 33, 'ANGGARAN DESA', rgb('33404a')), (0, -3, 25, 'SELESAI 40 HARI', rgb('a8382c'))]; h = rupa(g, 90, 80, 45, 60); cv = h.cv
    for x, y, z, t, w in g.tulis: a, b, _ = h.titik((x, y, z)); tulis(cv, a, b, t, w)
    return cv


def papan_griya():
    g = Bgn(); [g.k(x - 1.2, x + 1.2, -1, 1, 0, 20, TIANG) for x in (-26, 26)]; g.k(-34, 34, -2, 0, 18, 46, polos('e9e5d6')); g.k(-34, 34, -2.6, -2, 38, 46, polos('2f7a5a')); g.tulis += [(0, -3, 42, 'GRIYA ETAM', rgb('fff4d8')), (0, -3, 32, 'RUMAH WARGA', rgb('33404a')), (0, -3, 24, 'TAHAP DUA', rgb('a8382c'))]; h = rupa(g, 90, 80, 45, 60); cv = h.cv
    for x, y, z, t, w in g.tulis: a, b, _ = h.titik((x, y, z)); tulis(cv, a, b, t, w)
    return cv


def bata(n=3):
    import kota
    g = Bgn(); r = random.Random(n); g.k(-19, 19, -8, 8, 0, 2.4, KAYU_P)
    for z in range(n): d = z * 2.2; g.k(-17 + d, 17 - d * (1 + z % 2), -7, 7, 2.4 + z * 5, 7.4 + z * 5, kota.BATA)
    for x, y in ((-24, -4), (23, -7), (25, 3)): g.k(x - 3.6, x + 3.6, y - 1.8, y + 1.8, 0, 3, kota.BATA, )
    return R(g)


def semen():
    g = Bgn(); b = polos('b9b3a4'); g.k(-20, 6, -8, 8, 0, 2.4, KAYU_P)
    for i, (x, y, z) in enumerate(((-13, 0, 5), (0, 0, 5), (-7, 0, 10))): g.bagian(); g.elips((x, y, z), (7.4, 6, 3.2), b); g.k(x - 4, x + 4, y - 6.4, y - 5, z - 1, z + 1, polos('3f7fae'))
    g.k(10, 30, -7, 7, 0, 5, polos('6b4a36')); g.k(12, 28, -5, 5, 3, 5.6, SEMEN); return R(g)


def molen():
    g = Bgn(); m = polos('d9892f'); k = Bahan(m.ramp, lambda u, v, x, y, z: np.where(np.mod(np.arctan2(y, x + 1e-6) * 3, 2) < .35, -1.6, .1))
    for x in (-10, 10): g.bagian(); g.kapsul((x, 7, 0), (x * .7, 0, 17), 1.4, 1.2, HITAM, 5); g.bagian(); g.kapsul((x, -7, 0), (x * .7, 0, 17), 1.4, 1.2, HITAM, 5)
    g.bagian(); g.putar([(0, 3), (3, 9), (11, 11.6), (18, 8.4), (22, 5.4)], (-6, 0, 17), (.5, -.34, .8), k, 20); g.bagian(); g.putar([(21, 5.2), (21.2, .2)], (-6, 0, 17), (.5, -.34, .8), HITAM, 20)
    g.k(8, 18, 1, 9, 6, 15, polos('3f6f9c')); g.bagian(); g.silinder((-13, -7.5, 4.4), (-13, -5, 4.4), 4.4, HITAM, 14); g.bagian(); g.silinder((13, -7.5, 4.4), (13, -5, 4.4), 4.4, HITAM, 14); return R(g)


def _pasir(A, x, y, r):
    n = vnoise(64, 64, 5, 31); q = np.hypot(x, y) / r + (n[(y.astype(int)) % 64, x.astype(int) % 64] - .5) * .3
    for k, c in ((.92, '9a7f4e'), (.8, 'bd9f66'), (.6, 'd3b87c'), (.34, 'e6d09a')): A[q + np.clip(y / r, -.4, .4) * .5 < k] = (*rgb(c), 255)


def papan_bunga():
    g = Bgn(); [g.k(x - 1, x + 1, 0, 8, 0, 14, TIANG) for x in (-24, 24)]; g.k(-32, 32, -1.6, 0, 8, 48, polos('2f7a5a')); r = random.Random(8)
    for i in range(46): a = i * TAU / 46; x, z = math.cos(a) * 30, 28 + math.sin(a) * 19; g.bagian(); g.elips((x, -2.4, z), (2.6, 1.4, 2.6), polos(r.choice(('d84a5a', 'f2c94c', 'f3eee0', 'e8862f'))))
    g.tulis += [(0, -3, 33, 'SELAMAT', rgb('fff4d8')), (0, -3, 25, 'DATANG', rgb('ffe39a'))]; h = rupa(g, 90, 90, 45, 66); cv = h.cv
    for x, y, z, t, w in g.tulis: a, b, _ = h.titik((x, y, z)); tulis(cv, a, b, t, w)
    return cv


def api_besar(f=0):
    c = _api(f).im; return Cv_dari(c.resize((c.width * 2, c.height * 2), 0))


def Cv_dari(im):
    cv = Cv(im.width, im.height); cv.im.paste(im, (0, 0)); return cv


def dompet():
    g = Bgn(); g.k(-6, 6, -4, 4, 0, 2.4, polos('7a4a2c')); g.k(-6, 6, -4.2, -3.6, 0, 2.6, polos('5a3420')); g.k(-3, 6.4, -1, 1.4, 2.4, 3, polos('d8b060')); return R(g, 30, 24, 15, 16)


def perabot_acara():
    o = {}; S = (40, 66); A = lambda n, c, a=S: o.__setitem__(n, (c, a))
    for f in range(4): A(f'bola/{f}', bola(f), (12, 18)); A(f'api_besar/{f}', api_besar(f), (28, 62))
    A('karung_pasir', karung_pasir()); A('lubang_jalan', datar(40, 24, _lubang), (20, 12)); A('genangan0', datar(96, 56, _genangan), (48, 28)); A('genangan1', datar(56, 34, _genangan), (28, 17)); A('gosong', datar(72, 44, _gosong), (36, 22)); A('karpet', datar(32, 32, _karpet), (16, 16))
    A('podium', podium()); A('kursi', kursi()); A('kotak_mbg', kotak_mbg()); A('kamera_tv', kamera_tv(), (25, 46)); A('tiang_tumbang', tiang_tumbang(), (60, 56)); A('papan_proyek', papan_proyek(), (45, 60)); A('papan_bunga', papan_bunga(), (45, 66)); A('dompet', dompet(), (15, 16))
    A('papan_griya', papan_griya(), (45, 60)); A('bata', bata()); A('bata1', bata(2)); A('semen', semen()); A('molen', molen()); A('pasir', datar(58, 30, _pasir), (29, 20))
    A('spanduk_kerja', spanduk('KERJA BAKTI WARGA', '2f6a4c', 'ffe9a8'), (75, 70)); A('spanduk_jalan', spanduk('PERBAIKI JALAN KAMI', 'f0ead8', 'a8241f'), (75, 70)); A('spanduk_hutan', spanduk('JAGA HUTAN KITA', 'f0ead8', '24603a'), (75, 70)); A('spanduk_tinju', spanduk('LAGA TINJU AMAL', '24456a', 'ffe9a8'), (75, 70)); A('spanduk_kunjungan', spanduk('SELAMAT DATANG PRESIDEN', 'c5342e'), (75, 70))
    return o
