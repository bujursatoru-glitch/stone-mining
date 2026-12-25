"""Gambar perluasan kehidupan: kawasan timur (minyak, vila, pantai), kandang dan hewan, dan ikon perasaan. Semuanya rekaan."""
from kota import *
from bangunan import _bising
from perabot_kota import spanduk
from perabot import R, kaki4
from kendaraan import ekstrud, roda4, cat, KACA, LAMPU, REM, HITAM, KROM, truk, bak

PASIR_ = polos('d9c08a')


# ------------------------------------------------------------------ bangunan
def vila(c, atap, lis, teks=None):
    """Rumah mewah dua lantai beratap landai dengan dinding kaca dan balkon."""
    g = Bgn(); D = polos(c); L = polos(lis); K = kayu_cat('8a5a34', True, 4)
    g.k(-150, 150, 0, 108, 0, 8, BETON); g.k(-146, 146, 6, 104, 8, 54, D); g.k(-146, -58, 4, 6, 8, 54, K)
    g.k(-36, 60, 4, 6, 10, 50, KACAB); [g.k(x - 1.2, x + 1.2, 3, 4, 10, 50, PUTIH) for x in (-36, -12, 12, 36, 60)]
    g.pintu(-100, 8, 4, w=30, h=40, c='3a2418'); g.k(74, 138, 4, 6, 10, 46, ROLL); g.k(70, 142, 3, 6, 46, 50, L)
    g.k(-156, 156, -14, 108, 54, 60, PUTIH); [(g.bagian(), g.silinder((x, -10, 8), (x, -10, 54), 3, PUTIH, 12)) for x in (-150, -62, 66, 150)]
    g.k(-96, 104, 18, 104, 60, 102, D); g.k(-70, 78, 16, 18, 63, 98, KACAB); [g.k(x - 1.2, x + 1.2, 15, 16, 63, 98, PUTIH) for x in range(-70, 79, 37)]
    g.k(-96, 104, -12, -10.4, 72, 74, L); [g.k(x, x + 1.4, -11.8, -10.6, 60, 72, L) for x in range(-95, 104, 8)]
    g.limas(-112, 120, -4, 116, 102, 26, genteng(atap), .55); g.k(-112, 120, -4, 116, 100, 103, PUTIH)
    g.k(-128, -72, -26, 0, 0, 8, BETON); g.tangga(-100, -26, 8, 50, 2)
    for x in (-134, -66, 68): pot(g, x, -12)
    if teks: g.papan(20, -15, 57, 4 * len(teks) + 18, 11, teks, lis, 'ffe9b8')
    g.parabola(84, 60, 122); return g


def showroom():
    g = Bgn(); D = polos('e4e8e6'); M = polos('b8382c'); g.k(-128, 128, 0, 92, 0, 5, BETON); g.k(-124, 124, 0, 90, 5, 74, D); g.k(-116, 70, -1.6, 0, 7, 56, KACAB); [g.k(x - 1.2, x + 1.2, -2.4, -1.6, 7, 56, PUTIH) for x in range(-116, 71, 31)]
    g.pintu(94, 5, w=26, h=40, c='3a4048'); datar(g, -128, 128, -3, 92, 74, 'dcdfd8'); g.k(-124.6, 124.6, -3, 0, 60, 72, M); g.tulis.append((-22, -3.6, 66, 'ETAM MOTOR', rgb('fff4d8')))
    for x, c in ((-86, 'c8503c'), (-24, '4f7f9c'), (38, 'e0a840')): g.bagian(); g.kotak((x, 8, 17), (40, 14, 9), polos(c)); g.kotak((x - 2, 8, 25), (22, 12, 8), KACA)
    return g


def warung_pantai():
    g = Bgn(); D = kayu_cat('5f9fa8', True); g.kolong(-52, 52, 0, 48, 9, 4); g.k(-50, 50, 30, 46, 12, 46, D); g.k(-50, -46, 2, 46, 12, 28, D); g.k(46, 50, 2, 46, 12, 28, D); g.k(-46, 46, 4, 14, 12, 28, kayu_cat('e0b45a')); g.k(-48, 48, 2, 16, 28, 30.4, KAYU_P)
    for x in (-48, 48): g.k(x - 1.8, x + 1.8, 0, 4, 12, 48, TIANG)
    g.barang(-42, 42, 6, 30.4, 17, 5, 8, ('6fae4a', 'e8d090', 'd9742f', '7fb04a')); g.pelana(-60, 60, -14, 54, 48, 24, rumbia()); g.papan(0, -15, 50, 62, 10, 'WARUNG PESISIR', '2f7f9c', 'fff4d8'); return g


def mercusuar():
    g = Bgn(); g.k(-34, 34, 0, 50, 0, 8, BETON); M, P = polos('c8382e'), PUTIH
    for i in range(6): a, b = 22 - i * 1.7, 22 - (i + 1) * 1.7; g.bagian(); g.putar([(0, a), (22, b)], (0, 24, 8 + i * 22), (0, 0, 1), M if i % 2 == 0 else P, 20)
    g.pintu(0, 8, 3, w=15, h=28, c='4a3a2c'); [g.k(-3, 3, 5 + i * 1.6, 7 + i * 1.6, 50 + i * 40, 58 + i * 40, HITAM) for i in range(2)]
    g.bagian(); g.putar([(0, 17), (4, 17)], (0, 24, 140), (0, 0, 1), HITAM, 20); g.putar([(0, 9), (17, 9)], (0, 24, 144), (0, 0, 1), LAMPU, 14); [(g.bagian(), g.kapsul((14 * math.cos(a), 24 + 14 * math.sin(a), 144), (14 * math.cos(a), 24 + 14 * math.sin(a), 152), .7, .7, KROM, 5)) for a in np.arange(0, TAU, TAU / 8)]
    g.bagian(); g.putar([(0, 12.5), (12, 1)], (0, 24, 161), (0, 0, 1), M, 18); return g


def kandang_besar():
    """Kandang ternak pemain: ruang beratap dengan bilik jerami dan palung."""
    g = Bgn(); D = kayu_cat('9a6a42', True); g.k(-92, 92, 0, 74, 0, 4, BETON); g.k(-90, 90, 68, 72, 4, 50, D); g.k(-90, -86, 0, 72, 4, 50, D); g.k(86, 90, 0, 72, 4, 50, D); g.k(-2, 2, 0, 70, 4, 34, D)
    for x in (-88, -44, 0, 44, 88): g.k(x - 2, x + 2, 0, 4, 4, 52, TIANG)
    for s in (-1, 1): g.k(s * 44 - 38, s * 44 + 38, 1, 3, 12, 15, KAYU_P); g.k(s * 44 - 38, s * 44 + 38, 1, 3, 21, 24, KAYU_P); g.bagian(); g.elips((s * 44, 46, 8), (30, 14, 8), polos('d9b45a'))
    g.pelana(-100, 100, -14, 82, 52, 30, seng('a5503a', .2), dinding=D, dx=6); g.papan(0, -15, 56, 62, 11, 'KANDANG', '5a3a24', 'ffe9b8'); return g


TIMUR = dict(
    kantor_bayu=lambda: kantor_tinggi('BAYU ENERGI', 'cfd8da', '23485a', 5, 'd2902c'), gudang_bayu=lambda: gudang_besar('BAYU ENERGI', '2f5a70', 'c4c9c6', False), graha_iky=lambda: kantor_tinggi('GRAHA IKY', 'efe4cc', '7a5a2c', 6, 'e8c04a'),
    vila_iky=lambda: vila('f3ead6', '4a5a6a', '7a5a2c', 'VILA IKY'), vila_a=lambda: vila('e2ddd0', '8a4a34', '4f6a5a'), vila_b=lambda: vila('d6e0e2', '3f5a4a', '2f5a70'), showroom=showroom, warung_pantai=warung_pantai, mercusuar=mercusuar, kandang=kandang_besar,
    gerbang_pantai=lambda: gerbang('PANTAI ETAM', '2f7f9c'), gerbang_bukit=lambda: gerbang('BUKIT KENCANA', '7a5a2c'), pos_mangrove=lambda: guru('dfe6d4', '3f7a5a', '4f7f5c', 'WISATA BAKAU'),
    kantor_lapangan=lambda: kantor_kebun('LAPANGAN MINYAK', '3f6a80', '23485a'))
BANGUNAN.update(TIMUR)


# ------------------------------------------------------------------ perabot
def pompa(f):
    """Pompa angguk sumur minyak."""
    g = Bgn(); K = polos('d2902c'); B_ = polos('23485a'); a = math.sin(f * TAU / 8) * .30; g.k(-40, 34, -8, 8, 0, 4, BETON); P = np.array([0, 0, 40.])
    for s in (-1, 1): [(g.bagian(), g.kapsul((x, s * 6, 4), P + (0, s * 2, 0), 1.6, 1.4, B_, 7)) for x in (-12, 12)]
    d = np.array([math.cos(a), 0, math.sin(a)]); n = np.array([-math.sin(a), 0, math.cos(a)]); g.bagian(); g.kapsul(P - d * 30, P + d * 28, 2.4, 2.0, K, 8); h = P - d * 30
    g.bagian(); g.elips(h + n * -3, (4.4, 3, 9), K, ry(-a)); g.kapsul(h + d * -3.6 - n * 4, (h[0] - 4, 0, 6), .5, .5, HITAM, 5); g.k(h[0] - 7 if False else -38, -30, -3, 3, 4, 9, KROM)
    c = np.array([24, 0, 14.]); w = f * TAU / 8 + 1.6; e = c + np.array([math.cos(w) * 7, 0, math.sin(w) * 7]); g.bagian(); g.kotak(c + (0, 6, -4), (16, 7, 12), B_); g.bagian(); g.kapsul(e, P + d * 27, 1.1, 1.1, KROM, 6); g.elips(e, (6, 2.6, 6), polos('8a2f2a')); return rupa(g, 110, 90, 55, 70, -.12).cv


def tangki(c='cfd6d6', r=30, h=40):
    g = Bgn(); g.bagian(); g.silinder((0, r, 0), (0, r, h), r, seng(c, .1), 28); g.putar([(0, r), (6, r * .3), (6.6, 0)], (0, r, h), (0, 0, 1), polos(c), 26); g.bagian(); g.putar([(0, r + .4), (4, r + .4)], (0, r, h * .55), (0, 0, 1), polos('23485a'), 26)
    [g.k(r * .55, r * .55 + 7, -.4 + i * .0, 2, 4 + i * 5, 5.2 + i * 5, KROM) for i in range(int(h / 5) - 1)]; return rupa(g, 110, 110, 55, 90).cv


def suar():
    g = Bgn(); g.k(-9, 9, -6, 6, 0, 4, BETON); g.bagian(); g.kapsul((0, 0, 4), (0, 0, 92), 2.4, 1.8, KROM, 10); [(g.bagian(), g.kapsul((s * 12, 4, 0), (0, 0, 56), .5, .5, HITAM, 5)) for s in (-1, 1)]; g.bagian(); g.kapsul((0, 0, 92), (0, 0, 98), 2.8, 3.4, HITAM, 10); return rupa(g, 60, 130, 30, 114).cv


def pipa(arah='h'):
    g = Bgn(); K = polos('d2902c'); g.bagian()
    if arah == 'h': [g.kapsul((-16, s, 6 + q), (16, s, 6 + q), 1.8, 1.8, K if q else KROM, 8) for s, q in ((-2, 0), (2, 3))]; g.k(-2, 2, -4, 4, 0, 5, BETON)
    else: [g.kapsul((s, 0, 6 + q), (s, 32, 6 + q), 1.8, 1.8, K if q else KROM, 8) for s, q in ((-2, 0), (2, 3))]; g.k(-4, 4, 14, 18, 0, 5, BETON)
    return R(g)


def payung(c, c2='f4efe0'):
    g = Bgn(); g.bagian(); g.kapsul((0, 0, 0), (2, 0, 34), .9, .8, KAYU_P, 6); g.bagian(); g.putar([(0, 20), (4, 15), (8, 7), (10, 0)], (2, 0, 29), (.06, 0, 1), Bahan(kain(c), lambda u, v, x, y, z: np.where(np.floor(u * 8).astype(int) % 2 == 0, 0, 2.2)), 24)
    g.bagian(); g.kotak((-14, -6, 4), (9, 20, 1.6), polos(c2)); g.kotak((-14, 5, 8), (9, 5, 1.6), polos(c2), rx(.7)); return R(g, 100, 90, 50, 66)


def perahu_bebek(c):
    g = Bgn(); b = polos(c); g.bagian(); g.elips((0, 0, 5), (20, 11, 6), b); g.kapsul((14, 0, 7), (19, 0, 22), 4, 3.4, b, 10); g.elips((20.5, 0, 25), (5, 4.4, 4.6), b); g.kapsul((24, 0, 24.6), (28.6, 0, 23.6), 2.0, 1.2, polos('e8912a'), 7); g.elips((23.2, -3.4, 26.4), (.9, .6, .9), HITAM); g.elips((-19, 0, 10), (5, 5, 3), b); g.k(-9, 5, -7, 7, 8, 10, polos('7a5238')); return rupa(g, 80, 60, 38, 46, -.2).cv


def palung(air=False):
    g = Bgn(); g.k(-15, 15, -4, 4, 2, 9, KAYU); g.k(-13, 13, -2.6, 2.6, 7.4, 9.2, KACA if air else polos('d9b45a')); [g.k(x - 1, x + 1, -4, 4, 0, 3, KAYU_P) for x in (-12, 12)]; return R(g)


def longsor():
    g = Bgn(); t = Bahan(ramp('3a2214 5f3a20 845430 a8744a c89a6c'), lambda u, v, x, y, z: _bising(x, y + z, .12) * 1.6); r = random.Random(7)
    for x, y, a, b, h in ((0, 6, 34, 13, 17), (-22, 2, 18, 9, 9), (24, 1, 19, 9, 10), (4, -4, 24, 8, 7)): g.bagian(); g.elips((x, y, 0), (a, b, h), t)
    for i in range(13): q = r.uniform(2.4, 5.2); g.bagian(); g.elips((r.uniform(-34, 34), r.uniform(-11, 4), r.uniform(1, 7)), (q, q * .8, q * .8), BATU_)
    g.bagian(); g.kapsul((-30, -6, 5), (12, -10, 9), 2.6, 1.8, KAYU_P, 8); return R(g, 110, 80, 55, 58)


BATU_ = Bahan(ramp('3a3f42 565d60 787f80 9aa09e c0c4be'))


# ------------------------------------------------------------------ hewan (menghadap kanan)
def kambing(f=0, makan=0, c='e6ddc8'):
    g = Bentuk(); b = Bahan(kain(c)); s = math.sin(f * TAU / 4) * 2.8; kaki4(g, 6.4, 2.4, 8.4, b, s, 1.1); g.bagian(); g.elips((0, 0, 11), (9, 4.2, 4.6), b); h = np.array([12, 0, 17.4]) if not makan else np.array([13.4, 0, 5])
    g.kapsul((6.6, 0, 12.6), h, 2.8, 2.1, b, 8); g.bagian(); g.kapsul(h, h + (4, 0, -1.6), 2.2, 1.5, b, 8); g.kapsul(h + (3, 0, -2.6), h + (2.4, 0, -5.4), .7, .4, polos('6a5a4a'), 5)
    for y in (-1.6, 1.6): g.kapsul(h + (0, y, 1.4), h + (-2.8, y * 1.6, 4.6), .8, .4, polos('8a7458'), 5); g.elips(h + (-.8, y * 1.9, .2), (.8, 1.8, .9), b)
    g.kapsul((-8.4, 0, 13), (-10.6, 0, 15), .9, .6, b, 5); return rupa(g, 56, 50, 24, 40, -.22).cv


def bebek(f=0, patuk=0, c='e9dfc4'):
    g = Bentuk(); b = polos(c); s = math.sin(f * TAU / 4) * 1.6; o = polos('e08a2a')
    for y, q in ((-1.4, s), (1.4, -s)): g.kapsul((0, y, 3), (q, y, .4), .8, .8, o, 5); g.kapsul((q, y, .4), (q + 1.8, y, .3), .9, .7, o, 5)
    g.bagian(); g.elips((0, 0, 5.2), (5.4, 3, 3), b, ry(.1)); g.elips((-5, 0, 6.4), (2, 1.4, 1.2), b); h = np.array([5, 0, 12]) if not patuk else np.array([8, 0, 2.6]); g.kapsul((3.6, 0, 6), h, 1.6, 1.4, b, 7); g.elips(h, (2.1, 1.8, 1.9), polos('3f6a4a') if c != 'e9dfc4' else b); g.kapsul(h + (1.6, 0, -.3), h + (4.4, 0, -.8), 1.1, 1.0, o, 6)
    return rupa(g, 40, 36, 20, 28, -.25).cv


def anjing(f=0, duduk=0, c='b98a54'):
    g = Bentuk(); b = Bahan(kain(c)); p = polos('efe6d4'); s = math.sin(f * TAU / 4) * 3
    if duduk: g.bagian(); g.elips((-1, 0, 6), (4.6, 3.6, 6), b, ry(-.45)); [g.kapsul((3.4, y, 7), (4.2, y, .6), 1.2, 1, b, 6) for y in (-1.6, 1.6)]; g.kapsul((-4, 0, 1.6), (-8, -3, 3 + f), 1, .7, b, 5); h = np.array([4.4, 0, 14.4])
    else: kaki4(g, 6, 2, 6.6, b, s, 1.1, p); g.bagian(); g.elips((0, 0, 8.6), (8, 3.2, 3.4), b); g.kapsul((-7.4, 0, 9.6), (-11, 0, 14.4 + s * .3), 1.1, .7, b, 5); g.kapsul((6, 0, 9.6), (9.6, 0, 13), 2.4, 2, b, 7); h = np.array([10.4, 0, 13.8])
    g.bagian(); g.elips(h, (3, 2.8, 2.8), b); g.kapsul(h + (2, 0, -.8), h + (5, 0, -1.4), 1.5, 1.1, p, 6); g.elips(h + (5.4, 0, -1), (.8, .8, .7), HITAM); [g.kapsul(h + (-.6, y, 2), h + (-1.6, y * 1.5, -.6), 1, .8, polos('6a4426'), 5) for y in (-2, 2)]; return rupa(g, 48, 42, 22, 34, -.25).cv


def rusa(f=0, makan=0):
    g = Bentuk(); b = Bahan(ramp('3f2616 63402a 8a5c3a b07f54 d2a67a')); s = math.sin(f * TAU / 4) * 4; kaki4(g, 8, 2.6, 15, b, s, 1.2); g.bagian(); g.elips((0, 0, 18), (11.4, 5, 5.4), b); h = np.array([15, 0, 29]) if not makan else np.array([18, 0, 6]); g.kapsul((8, 0, 20), h, 3.2, 2.2, b, 8); g.bagian(); g.kapsul(h, h + (5, 0, -1.8), 2.4, 1.4, b, 8); g.elips(h + (5.8, 0, -2), (1, 1, .9), HITAM)
    for y in (-1.8, 1.8):
        g.elips(h + (-1, y * 1.8, 1.4), (1, 2, 1.2), b); P = [h + (0, y, 2), h + (-3, y * 2.2, 7), h + (-2, y * 3.2, 12)]
        for a, c in zip(P, P[1:]): g.kapsul(a, c, .8, .6, polos('b89a72'), 5)
        g.kapsul(P[1], P[1] + (3, y * .4, 3), .6, .4, polos('b89a72'), 5)
    g.elips((-11, 0, 20), (1.6, 1.4, 2), polos('efe6d4')); return rupa(g, 70, 70, 30, 56, -.2).cv


def biawak(f=0):
    g = Bentuk(); b = Bahan(ramp('1f2618 38422a 57633c 7a8650 a4ac74'), lambda u, v, x, y, z: np.where((np.floor(x / 2) + np.floor(y * 1.3)).astype(int) % 3 == 0, 1.4, -.2)); s = math.sin(f * TAU / 4) * 2.6
    for x, y, q in ((6, -3, s), (6, 3, -s), (-5, -3, -s), (-5, 3, s)): g.kapsul((x, y, 3), (x + q, y * 1.9, .7), .9, .7, b, 5)
    g.bagian(); g.elips((0, 0, 3.4), (9, 3, 2.4), b); g.kapsul((8, 0, 3.8), (15, s * .3, 4.6), 1.9, 1.3, b, 7); pr = np.array([-8, 0, 3.2])
    for i in range(1, 6): c = np.array([-8 - i * 4, math.sin(i * .8 + f * TAU / 4) * 2, 2.8 - i * .4]); g.kapsul(pr, c, 2 - i * .3, 1.8 - i * .3, b, 6); pr = c
    return rupa(g, 70, 36, 38, 26, -.25).cv


def kupu(f, c):
    cv = Cv(12, 12); w = (5, 3, 1, 3)[f]; a, b = rgb(c), mix(rgb(c), rgb('ffffff'), .45)
    for s in (-1, 1): cv.poly([(6, 6), (6 + s * w, 2), (6 + s * w, 6)], a); cv.poly([(6, 6), (6 + s * max(1, w - 1), 7), (6 + s * max(1, w - 2), 10)], b)
    cv.rect(6, 4, 1, 5, rgb('241a16')); return cv


def pipit(f, terbang=1, c='7a5a3c'):
    cv = Cv(16, 14); b, t = rgb(c), mix(rgb(c), rgb('f0e2c4'), .6)
    if terbang: cv.ell(8, 8, 3.4, 1.8, b); cv.ell(11, 7, 1.7, 1.5, b); cv.px(13, 7, rgb('e0a03a')); cv.poly([(5, 8), (2, 9), (2, 7)], b); y = (1, 5, 12, 6)[f]; cv.poly([(6, 7), (10, 7), (6, y)], t)
    else: cv.ell(7, 8, 3.2, 2.6, b); cv.ell(7, 9, 2.4, 1.4, t); cv.ell(10, 5 if f == 0 else 7, 1.9, 1.8, b); cv.px(12, 5 if f == 0 else 8, rgb('e0a03a')); cv.poly([(5, 8), (1, 9), (4, 10)], b); cv.rect(7, 11, 1, 2, rgb('e0a03a')); cv.rect(9, 11, 1, 2, rgb('e0a03a'))
    return cv


def capung(f): cv = Cv(12, 8); cv.rect(2, 4, 8, 1, rgb('c8382e')); cv.rect(9, 3, 2, 2, rgb('5a1a1a')); w = rgb('d8f0f4'); cv.line(7, 4, 5 if f else 7, 0 if f else 1, w, 1); cv.line(7, 4, 5 if f else 7, 7 if f else 6, w, 1); return cv


def perluasan():
    o = {}; S = (40, 66); A = lambda n, c, a=S: o.__setitem__(n, (c, a))
    for f in range(8): A(f'pompa/{f}', pompa(f), (55, 70))
    A('tangki0', tangki(), (55, 90)); A('tangki1', tangki('d9a94a', 20, 34), (55, 90)); A('suar', suar(), (30, 114)); A('pipa_h', pipa()); A('pipa_v', pipa('v')); A('palung', palung()); A('palung_air', palung(True)); A('longsor', longsor(), (55, 58))
    for i, c in enumerate(('c8382e', '2f7fae', 'e0a030')): A(f'payung{i}', payung(c), (50, 66))
    A('perahu_bebek0', perahu_bebek('f4f0e4'), (38, 46)); A('perahu_bebek1', perahu_bebek('f0c84a'), (38, 46))
    A('spanduk_wisata', spanduk('PANTAI ETAM BERSIH', '2f7f9c'), (75, 70)); A('spanduk_nikah', spanduk('SELAMAT MENEMPUH', 'c86a8a'), (75, 70)); A('spanduk_bola', spanduk('PIALA SOTEK', '2f6a4c', 'ffe9a8'), (75, 70)); A('spanduk_kerja', spanduk('LOWONGAN KERJA', '24456a', 'ffe9a8'), (75, 70)); A('spanduk_promo', spanduk('PROMO PASAR', 'e0862f'), (75, 70)); A('spanduk_ultah', spanduk('SELAMAT ULANG TAHUN', '7a4a8a'), (75, 70))
    for i, c in enumerate(('e6ddc8', '6a4630', '2f2a28')):
        for f in range(4): A(f'kambing{i}/jalan/{f}', kambing(f, 0, c), (24, 40))
        for f in range(2): A(f'kambing{i}/makan/{f}', kambing(f, 1, c), (24, 40))
    for i, c in enumerate(('e9dfc4', '8a6a48')):
        for f in range(4): A(f'bebek{i}/jalan/{f}', bebek(f, 0, c), (20, 28))
        for f in range(2): A(f'bebek{i}/patuk/{f}', bebek(0, f, c), (20, 28))
    for i, c in enumerate(('b98a54', '3a332e')):
        for f in range(4): A(f'anjing{i}/jalan/{f}', anjing(f, 0, c), (22, 34))
        for f in range(2): A(f'anjing{i}/duduk/{f}', anjing(f, 1, c), (22, 34))
    for i, c in enumerate(('8a8a88', '2f2b2c')):
        from perabot import kucing
        for f in range(4): A(f'kucing{i + 1}/jalan/{f}', kucing(f, 0, c), (20, 28))
        A(f'kucing{i + 1}/duduk/0', kucing(0, 1, c), (20, 28))
    for f in range(4): A(f'rusa/jalan/{f}', rusa(f), (30, 56)); A(f'biawak/jalan/{f}', biawak(f), (38, 26))
    for f in range(2): A(f'rusa/makan/{f}', rusa(f, 1), (30, 56)); A(f'capung/{f}', capung(f), (6, 4))
    for i, c in enumerate(('e8a02a', '4f8fd0', 'd85a8a')):
        for f in range(4): A(f'kupu{i}/{f}', kupu(f, c), (6, 6))
    for f in range(4): A(f'pipit/terbang/{f}', pipit(f), (8, 7))
    for f in range(2): A(f'pipit/diam/{f}', pipit(f, 0), (8, 13))
    return o


if __name__ == '__main__':
    import sys
    if sys.argv[1] == 'b': L = [(n, bangunan(n)[0]) for n in TIMUR]
    else: L = [(n, c) for n, (c, a) in perluasan().items()]
    im = Image.new('RGB', (1900, 1500), (96, 132, 88)); x = y = 6; t = 0
    for n, c in L:
        q = c.im; q = q.crop(q.getbbox())
        if x + q.width > 1890: x = 6; y += t + 6; t = 0
        im.paste(q, (x, y), q); x += q.width + 6; t = max(t, q.height)
    im.crop((0, 0, 1900, min(1500, y + t + 6))).save(sys.argv[2])
