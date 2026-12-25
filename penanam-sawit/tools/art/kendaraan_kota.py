"""Kendaraan layanan dan angkutan: van MBG, ambulans, patroli, pemadam, bus, angkot, truk tambang, iring-iringan.

Dimuat otomatis oleh kendaraan.py. Pengendara motor di jalan umum selalu memakai helm.
"""
from kendaraan import *
import seragam

BIRU = Bahan(ramp('122a6a 1f4bb0 3f7fe8 86b6ff d8ecff'), datar=True, dasar=.6); MERAH = Bahan(ramp('6a1212 b0231f e8483a ff9280 ffe0d8'), datar=True, dasar=.6)

# orang yang hanya terlihat di atas kendaraan
ORANG.update({
    'petani_helm': dict(ORANG['petani'], kepala='helm', kain='c9473f', parang=False), 'polisi_motor': dict(ORANG['polisi_a'], kepala='helm', kain='eceee8'),
    'pengendara_a': O(kulit='sawo', kepala='helm', kain='3f6fa0', baju='4a4f5c', celana='2f3542', sepatu='kets'), 'pengendara_b': O(kulit='langsat', kepala='helm', kain='d4708f', baju='8fb0a0', celana='4a4660', lebar=.92, bahu=.88, tinggi=.95, sepatu='kets', lentik=True),
    'ojek': O(kulit='gelap', kepala='helm', kain='3f9a52', baju='3f8a4c', celana='2c3038', kumis='hitam', sepatu='kets'),
})
PENGENDARA = {'petani_helm', 'polisi_motor', 'pengendara_a', 'pengendara_b', 'ojek'}


def bar_sirene(g, y, z, w=20):
    g.bagian(); g.kotak((0, y, z), (w, 5, 1.4), HITAM)
    for s, m in ((-1, MERAH), (1, BIRU)): g.kotak((s * w * .27, y, z + 2.2), (w * .42, 4.4, 3.4), m)


def palang(g, c, n, r, m, putih=None):
    """Tanda silang medis di bidang dengan normal n."""
    c = np.asarray(c, float); n = np.asarray(n, float); Z = np.array([0, 0, 1.]); X = np.cross(n, Z); X /= np.linalg.norm(X)
    if putih is not None: g.segi([c + X * a * r * 1.5 + Z * b * r * 1.5 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], putih, n=n)
    q = c + n * .2
    for a, b in ((r, r * .36), (r * .36, r)): g.segi([q + X * i * a + Z * j * b for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], m, n=n)


def badan_van(g, c, u, strip, belakang=45, tinggi=46, w=37):
    roda4(g, (-15.2, 15.2), (-28, 28), 7.4, 5, u); g.bagian(); g.kotak((0, 0, 9), (31, 84, 5), HITAM)
    g.bagian(); ekstrud(g, [(-45, 9), (-46, 15), (-44, 24), (belakang, 24), (belakang, 9)], w, c, w)
    g.bagian(); ekstrud(g, [(-43.5, 24), (-27, 41), (-23, tinggi), (belakang - 1, tinggi), (belakang, 24)], w, c, w - 4, None, {0: KACA})
    for s in (-1, 1):
        a = lambda z: s * (w / 2 - (z - 24) / (tinggi - 24) * 2 + .25)
        g.segi([(a(26), -35, 26), (a(26), -14, 26), (a(39), -14, 39), (a(39), -26, 39)], KACA, n=(s, 0, .1))
        g.segi([(s * (w / 2 + .2), -44, 16.5), (s * (w / 2 + .2), belakang, 16.5), (s * (w / 2 + .2), belakang, 20.5), (s * (w / 2 + .2), -44, 20.5)], strip, n=(s, 0, 0)); g.kotak((s * (w / 2 + 1.6), -33, 29), (2.6, 1.6, 4.4), HITAM)
    g.bagian(); g.kotak((0, -46, 11), (w - 2, 2.4, 4.4), HITAM); g.kotak((0, -45.6, 18), (15, 1.2, 4), HITAM)
    for s in (-1, 1): g.bagian(); g.kotak((s * 13.4, -45.6, 18.6), (6.4, 1.6, 4), LAMPU); g.kotak((s * 16.2, belakang + .4, 21), (3, 1.2, 7), REM)
    g.bagian(); g.kotak((0, belakang + .5, 11), (w - 3, 1.8, 3), HITAM); g.segi([(-12, belakang + .3, 29), (12, belakang + .3, 29), (11, belakang - .1, 40), (-11, belakang - .1, 40)], KACA, n=(0, 1, 0)); g.kotak((0, belakang + .4, 22), (.6, .6, 24), HITAM)


def van_mbg(isi, u):
    g = Bentuk(); badan_van(g, cat('f0ede2'), u, Bahan(kain('2f8a5a')))
    j, h, n_ = Bahan(kain('e8862f')), Bahan(kain('3f9a52')), Bahan(ramp('b0a890 d8d2bc f2eede ffffff ffffff'), dasar=.4)
    for s in (-1, 1):                                       # lambang mangkuk dan daun di sisi badan
        X = s * 18.35; g.segi([(X, 5 + 7.6 * math.cos(k), 34 - 6.0 * max(0, math.sin(k))) for k in np.linspace(0, math.pi, 12)], j, n=(s, 0, .05))
        for k in (-4.5, -1.5, 1.5, 4.5): g.elips((X, 5 + k, 34.8), (.4, 1.9, 1.7), n_)
        g.segi([(X, 5, 36.6), (X, 8, 41), (X, 12, 41.6), (X, 9.5, 37.4)], h, n=(s, 0, .05)); g.segi([(X, 5, 36.6), (X, 2, 40.4), (X, -1, 40.6), (X, 1.4, 37.0)], h, n=(s, 0, .05))
        for i in range(3): g.segi([(X, 17 + 0 * i, 38 - i * 4), (X, 34 - 4 * i, 38 - i * 4), (X, 34 - 4 * i, 36.4 - i * 4), (X, 17, 36.4 - i * 4)], Bahan(kain('5a6a62')), n=(s, 0, .05))
    g.bagian(); g.kotak((0, 12, 47), (22, 34, 1.4), Bahan(kain('d9d5c6')))
    return g


def ambulans(isi, u):
    g = Bentuk(); badan_van(g, cat('f3f3ee'), u, Bahan(kain('c9302a'))); m = Bahan(kain('d0322c'))
    for s in (-1, 1): palang(g, (s * 18.0, 14, 33.5), (s, 0, .06), 5.4, m)
    palang(g, (0, 14, 46.4), (0, -.001, 1.), 7, m) if False else None
    for a, b_ in ((7, 2.6), (2.6, 7)): g.kotak((0, 14, 46.4), (a * 2, b_ * 2, .8), m)
    bar_sirene(g, -20, 47); return g


def angkot(isi, u, warna='3f9a6a'):
    g = Bentuk(); badan_van(g, cat(warna), u, Bahan(kain('f0c84a')), 43, 45, 36)
    a = lambda z: 18.3 - (z - 24) / 21 * 2
    for s in (-1, 1): g.segi([(s * a(27), -10, 27), (s * a(27), 37, 27), (s * a(39), 37, 39), (s * a(39), -10, 39)], KACA, n=(s, 0, .08)); [g.kotak((s * 17.2, y, 33), (1.8, 1.8, 12.5), cat(warna)) for y in (3, 19)]
    g.bagian(); g.kotak((0, -21, 47), (20, 4, 5), Bahan(kain('f3eccd'))); g.kotak((0, -23.2, 47), (16, .6, 2.4), Bahan(kain('2f6a4a'))); return g


def bus(isi, u, warna='e8b02f', strip='2a2d35', tanda=None):
    g = Bentuk(); c = cat(warna); st = Bahan(kain(strip)); w = 44; b, d = 66, -68
    roda4(g, (-17.6, 17.6), (-44, 38), 9.4, 6, u); g.bagian(); g.kotak((0, 0, 11), (38, 126, 6), HITAM)
    g.bagian(); ekstrud(g, [(d + 1, 10), (d, 18), (d + 1, 32), (b, 32), (b, 10)], w, c)
    g.bagian(); ekstrud(g, [(d + 1, 32), (d + 5, 53), (d + 9, 58), (b - 2, 58), (b, 53), (b, 32)], w, c, w - 4, None, {0: KACA})
    a = lambda z: 22.3 - (z - 32) / 26 * 2
    for s in (-1, 1):
        for k in range(6):
            y0 = -52 + k * 18.6; g.segi([(s * a(35), y0, 35), (s * a(35), y0 + 15.6, 35), (s * a(50), y0 + 15.6, 50), (s * a(50), y0, 50)], KACA, n=(s, 0, .07))
        for z in (19, 27.5): g.segi([(s * 22.2, d + 2, z), (s * 22.2, b, z), (s * 22.2, b, z + (2.2 if z > 20 else 3.6)), (s * 22.2, d + 2, z + (2.2 if z > 20 else 3.6))], st, n=(s, 0, 0))
        g.kapsul((s * 21, d + 2, 46), (s * 25.5, d - 1, 45), .6, .6, HITAM, 5); g.kotak((s * 25.6, d - 1, 41), (2.4, 1.6, 7), HITAM)
    g.segi([(-22.3, -62, 13), (-22.3, -52, 13), (-21.0, -52, 48), (-21.0, -62, 48)], Bahan(kaca_pintu, dasar=-.2), n=(-1, 0, .05))
    g.bagian(); g.kotak((0, d + 7, 57.6), (28, 3.6, 6), HITAM); g.kotak((0, d + 5, 57.6), (24, .8, 3.2), Bahan(ramp('8a5a10 c98a20 f0b840 ffdc80 fff2c0'), datar=True, dasar=.3)); g.kotak((0, 10, 59), (30, 34, 2), Bahan(kain('d9d5c6')))
    g.bagian(); g.kotak((0, d - .4, 13), (w - 2, 2.6, 5), HITAM); g.kotak((0, d - .6, 23), (18, 1.2, 5), HITAM)
    for s in (-1, 1): g.bagian(); g.kotak((s * 16.4, d - .5, 22), (6.4, 1.8, 5), LAMPU); g.kotak((s * 17.4, b + .5, 24), (4, 1.4, 7), REM); g.kotak((s * 15, d + 9, 60), (3, 2.4, 2), SEIN)
    g.bagian(); g.kotak((0, b + .5, 13), (w - 3, 2, 4), HITAM); g.segi([(-16, b + .3, 38), (16, b + .3, 38), (15, b - .2, 50), (-15, b - .2, 50)], KACA, n=(0, 1, 0))
    return g


kaca_pintu = ramp('16242e 263e4b 3f6070 6b93a0 b4d6da')


def patroli(isi, u):
    g = mobil(0, u, '2f4a7a'); p = Bahan(kain('eef0ec'))
    for s in (-1, 1): g.segi([(s * 18.7, -13, 11.5), (s * 18.7, 18, 11.5), (s * 18.2, 18, 24.4), (s * 18.2, -13, 24.4)], p, n=(s, 0, .05)); g.elips((s * 18.8, 2, 18), (.4, 3.2, 3.4), Bahan(kain('d7a93c')))
    bar_sirene(g, 2, 45.4, 22); return g


def dinas(isi, u):
    """Mobil iring-iringan: hitam mengilap dengan bendera kecil di kap."""
    g = mobil(0, u, '262a33'); k = Bahan(ramp('0c0e13 171b23 262c38 465063 8a98ac'))
    for s in (-1, 1): g.segi([(s * 18.7, -20, 11.5), (s * 18.7, 39, 11.5), (s * 18.2, 39, 24), (s * 18.2, -20, 24)], k, n=(s, 0, .05))
    for s in (-1, 1):
        g.kapsul((s * 14, -37, 22), (s * 14, -37, 34), .4, .4, KROM, 5); g.segi([(s * 14, -37, 34), (s * 14, -30, 34), (s * 14, -30, 31.4), (s * 14, -37, 31.4)], Bahan(kain('d0322c')), n=(s, 0, .1)); g.segi([(s * 14, -37, 31.4), (s * 14, -30, 31.4), (s * 14, -30, 28.8), (s * 14, -37, 28.8)], Bahan(kain('f4f1e6')), n=(s, 0, .1))
    return g


def damkar(isi, u):
    g = Bentuk(); c = cat('c8302a'); p = Bahan(kain('f0ede2')); roda4(g, (-17.5, 17.5), (-45,), 9.2, 5.6, u); roda4(g, (-16.5, 16.5), (24, 43), 9.2, 8.5, u); g.bagian(); g.kotak((0, 4, 14), (22, 116, 4), HITAM)
    g.bagian(); ekstrud(g, [(-62, 11), (-63, 20), (-61, 34), (-26, 34), (-26, 11)], 44, c); g.bagian(); ekstrud(g, [(-61.5, 33), (-57, 52), (-27, 53), (-26, 33)], 43, c, 39, KACA, {0: KACA, 2: c}); g.bagian(); g.kotak((0, -42.5, 53.4), (40, 32, 2), c)
    for s in (-1, 1): g.kotak((s * 20.8, -41, 43), (1.6, 3, 18), c); g.kotak((s * 24.4, -61, 41), (2.6, 1.8, 7), HITAM); g.segi([(s * 22.3, -61, 19), (s * 22.3, -26, 19), (s * 22.3, -26, 23), (s * 22.3, -61, 23)], p, n=(s, 0, 0))
    g.bagian(); g.kotak((0, 18, 31), (45, 86, 28), c); g.kotak((0, 18, 45.4), (43, 84, 1.6), Bahan(kain('9aa2a6')))
    for s in (-1, 1):
        g.segi([(s * 22.8, -24, 19), (s * 22.8, 60, 19), (s * 22.8, 60, 23), (s * 22.8, -24, 23)], p, n=(s, 0, 0))
        for k in range(3): g.segi([(s * 22.9, -20 + k * 27, 26), (s * 22.9, 2 + k * 27, 26), (s * 22.9, 2 + k * 27, 42), (s * 22.9, -20 + k * 27, 42)], Bahan(ramp('3a4046 5e676e 8d979d bcc5c8 e8eeee'), papan(2.6)), n=(s, 0, 0))
    g.bagian()                                              # tangga di atap dan gulungan selang
    for x in (-13, -4): g.kapsul((x, -22, 49), (x, 60, 51), .9, .9, KROM, 6)
    for y in range(-20, 60, 8): g.kapsul((-13, y, 49), (-4, y, 49.4), .7, .7, KROM, 5)
    g.bagian(); g.putar([(-4, 7), (-3.8, 8), (3.8, 8), (4, 7)], (11, 34, 53), basis((1, 0, 0)), Bahan(ramp('6a5a42 94805c bfa97e dccba2 f3e9c9'), papan(2)), 18); g.bagian(); g.kapsul((11, 0, 47), (11, 0, 54), 1.6, 1.4, KROM, 8); g.kapsul((11, 2, 54), (11, -12, 58), 1.5, 2.0, Bahan(seragam.EMAS), 8)
    bar_sirene(g, -42, 55, 26); g.bagian(); g.kotak((0, -63.6, 13), (43, 3, 6), KROM); g.kotak((0, -63.2, 25), (22, 1.4, 6), HITAM)
    for s in (-1, 1): g.bagian(); g.kotak((s * 16, -63.6, 20), (6, 2, 4.6), LAMPU); g.kotak((s * 18, 61.4, 20), (5, 1.6, 6), REM)
    for z in (28, 34, 40): g.kotak((0, 61.4, z), (30, 1, 1.4), HITAM)
    return g


def truk_tambang(isi, u):
    g = Bentuk(); c = cat('e0a42a'); g2 = Bahan(ramp('0c0d10 1b1e24 33383f 555d66 8b959d'), lambda u, v, x, y, z: np.where((np.floor(x / 2.3) + np.floor(y / 2.7)).astype(int) % 2 == 0, .9, -.9))
    roda4(g, (-20, 20), (-40,), 14, 9, u); roda4(g, (-19, 19), (32,), 14, 13, u); g.bagian(); g.kotak((0, 0, 20), (24, 104, 7), HITAM)
    g.bagian(); g.kotak((0, -44, 31), (50, 26, 16), c); g.kotak((0, -57.6, 30), (24, 1.6, 12), Bahan(kain('3a3f46'), papan(2.6))); g.bagian(); ekstrud(g, [(-55, 39), (-53, 56), (-34, 57), (-33, 39)], 24, c, 22, KACA, {0: KACA, 2: c}); g.kotak((0, -43.5, 57.6), (26, 24, 2), c)
    for s in (-1, 1): g.bagian(); g.kotak((s * 19, -57.4, 28), (6, 1.8, 5), LAMPU); g.kapsul((s * 23, -56, 40), (s * 23, -34, 40), .7, .7, KROM, 5); [g.kapsul((s * 23, y, 38), (s * 23, y, 46), .6, .6, KROM, 5) for y in (-56, -45, -34)]
    g.bagian(); ekstrud(g, [(-30, 34), (-58, 62), (-56, 65), (56, 58), (60, 48), (50, 30)], 52, c, 56) if False else bak(g, -30, 58, 54, 32, 55, c, 2.6, HITAM); g.kotak((0, -42, 61), (52, 26, 3), c)
    for y in (-20, 0, 20, 40): [g.kotak((s * 27.4, y, 44), (1.8, 3, 22), cat('b8821e')) for s in (-1, 1)]
    if isi: g.bagian(); g.elips((0, 14, 52), (24, 40, 12), g2); g.elips((-6, 2, 56), (13, 16, 9), g2); g.elips((7, 28, 55), (12, 15, 8), g2)
    g.bagian(); [g.kotak((s * 20, 58.8, 27), (5, 1.4, 5), REM) for s in (-1, 1)]; return g


def truk_sampah(isi, u):
    g = Bentuk(); c = cat('3f8a5a'); t = truk(0, u, '3f8a5a'); b = Bahan(kain('35784d'), tegak(9))
    t.bagian(); t.kotak((0, 16, 40), (45, 86, 34), b); t.kotak((0, 16, 57.6), (41, 80, 2), c); t.kotak((0, 60, 38), (42, 6, 30), Bahan(kain('2c5f40')))
    for s in (-1, 1): t.segi([(s * 22.8, -14, 36), (s * 22.8, 44, 36), (s * 22.8, 44, 41), (s * 22.8, -14, 41)], Bahan(kain('f0d060')), n=(s, 0, 0))
    return t


def motor_polisi(g, u):
    p = Bahan(kain('eef0ec')); motor_b(g, u, True, False) if False else motor_b(g, u)
    for s in (-1, 1): g.bagian(); g.kotak((s * 7.6, 18, 17), (5, 12, 9), p); g.kotak((s * 10.3, 18, 17.5), (.6, 9, 2.2), Bahan(kain('2f4a7a')))
    g.bagian(); g.kapsul((0, 26, 20), (0, 26, 36), .5, .5, KROM, 5); g.elips((0, 26, 37), (1.8, 1.8, 2.0), BIRU); g.elips((0, -13.6, 24), (4.6, 2.2, 5.6), p)


def truk_tangki(isi, u):
    """Truk tangki perusahaan minyak: tangki lonjong di atas rangka truk."""
    g = Bentuk(); c = cat('e6e2d4'); b = cat('23485a'); o = cat('d2902c'); roda4(g, (-17.5, 17.5), (-45,), 9.2, 5.6, u); roda4(g, (-16.5, 16.5), (24, 43), 9.2, 8.5, u); g.bagian(); g.kotak((0, 4, 14), (22, 116, 4), HITAM)
    g.bagian(); ekstrud(g, [(-62, 11), (-63, 20), (-61, 34), (-34, 34), (-34, 11)], 43, b); g.bagian(); ekstrud(g, [(-61.5, 33), (-57, 51), (-35, 52), (-34, 33)], 42, b, 37, KACA, {0: KACA, 2: b}); g.bagian(); g.kotak((0, -46.5, 52.4), (38, 24, 2), b)
    for s in (-1, 1): g.kotak((s * 24, -61, 41), (2.6, 1.8, 7), HITAM)
    B_ = basis((0, 1, 0)); g.bagian(); g.putar([(0, 14), (3, 18), (88, 18), (91, 14), (92, 0)], (0, -30, 36), B_, c, 22); g.bagian(); g.putar([(0, 18.6), (7, 18.6)], (0, 12, 36), B_, o, 22); [g.elips((0, y, 54.6), (5, 5, 2), KROM) for y in (-12, 30)]
    g.bagian(); g.kotak((0, -63.6, 13), (42, 3, 6), HITAM); [(g.bagian(), g.kotak((s * 16, -63.6, 19.6), (6, 2, 4.6), LAMPU), g.kotak((s * 14, 62.6, 17), (5, 1.6, 3.6), REM)) for s in (-1, 1)]; return g


def sedan(isi, u, warna='9a2430'):
    """Sedan mewah: rendah, panjang, dan mengilap."""
    g = Bentuk(); c = Bahan(kain(warna), kuat=1.25, dasar=.15); roda4(g, (-15.5, 15.5), (-28, 27), 6.8, 5, u); g.bagian(); g.kotak((0, 0, 7.6), (31, 86, 4), HITAM)
    g.bagian(); ekstrud(g, [(-47, 7.4), (-49, 12), (-46, 18), (-20, 21.4), (32, 22), (47, 19.6), (48, 13), (46, 7.4)], 38, c, 35.5)
    for s in (-1, 1): g.segi([(s * 19.2, -44, 11), (s * 19.2, 45, 11), (s * 19.2, 45, 12.4), (s * 19.2, -44, 12.4)], KROM, n=(s, 0, .1))
    g.bagian(); ekstrud(g, [(-18, 21), (-6, 33.4), (17, 33.8), (32, 21.6)], 34, c, 27, KACA, {0: KACA, 2: KACA}); g.bagian(); g.kotak((0, 5.6, 34.4), (27.4, 22, 1.5), c)
    for s in (-1, 1): g.kotak((s * 15.6, 6, 27.6), (1.4, 2, 11), c, ry(-s * .26)); g.kotak((s * 20.4, -14, 23), (3.4, 2, 2.8), c)
    g.bagian(); g.kotak((0, -48.6, 9), (34, 2.2, 3.4), HITAM); g.kotak((0, -48.4, 14), (13, 1.2, 4.6), KROM)
    for s in (-1, 1): g.bagian(); g.kotak((s * 13.4, -47.6, 15), (8, 1.6, 2.8), LAMPU); g.kotak((s * 13, 47.6, 16.6), (9, 1.4, 2.6), REM)
    return g


BENTUK.update({'truk_tangki': truk_tangki, 'sedan': sedan, 'sedan_b': lambda i, u: sedan(i, u, '2a3040'), 'pickup_bayu': lambda i, u: pickup(i, u, '2f5a70')})
VARIAN.update({'truk_tangki': ('truk_tangki', None, 0, 2), 'sedan': ('sedan', None, 0, 2), 'sedan_b': ('sedan_b', None, 0, 2), 'pickup_bayu': ('pickup_bayu', None, 0, 2)})
BENTUK.update({'van_mbg': van_mbg, 'ambulans': ambulans, 'patroli': patroli, 'damkar': damkar, 'dinas': dinas, 'truk_tambang': truk_tambang, 'truk_sampah': truk_sampah, 'angkot': angkot, 'angkot_b': lambda i, u: angkot(i, u, '3f6fa8'),
    'bus_sekolah': bus, 'bus_kota': lambda i, u: bus(i, u, '4a90b8', 'f0ede2'), 'mobil_c': lambda i, u: mobil(i, u, 'a9b4bc'), 'mobil_d': lambda i, u: mobil(i, u, '3f6a5a'), 'pickup_kopdes': lambda i, u: pickup(i, u, 'c23a30'), 'truk_c': lambda i, u: truk(i, u, '4a7ab0')})
TAMBAHAN = {'motor_polisi': motor_polisi}
VARIAN.update({'van_mbg': ('van_mbg', None, 0, 2), 'ambulans': ('ambulans', None, 0, 2), 'polisi': ('patroli', None, 0, 2), 'damkar': ('damkar', None, 0, 2), 'dinas': ('dinas', None, 0, 2), 'truk_tambang': ('truk_tambang', None, 1, 2), 'truk_tambang_k': ('truk_tambang', None, 0, 2), 'truk_sampah': ('truk_sampah', None, 0, 2),
    'angkot': ('angkot', None, 0, 2), 'angkot_b': ('angkot_b', None, 0, 2), 'bus_sekolah': ('bus_sekolah', None, 0, 2), 'bus_kota': ('bus_kota', None, 0, 2), 'mobil_c': ('mobil_c', None, 0, 2), 'mobil_d': ('mobil_d', None, 0, 2), 'pickup_kopdes': ('pickup_kopdes', None, 0, 2), 'truk_c': ('truk_c', None, 1, 2), 'truk_ck': ('truk_c', None, 0, 2),
    'motor_polisi': ('motor_polisi', 'polisi_motor', 0, 2), 'motor_polisi_p': ('motor_polisi', None, 0, 1), 'motor_c': ('motor', 'pengendara_a', 0, 2), 'motor_d': ('motor', 'pengendara_b', 0, 2), 'motor_o': ('motor', 'ojek', 0, 2), 'motor_op': ('motor', None, 0, 1), 'motor_ob': ('motor', ('ojek', 'petani_helm'), 0, 2), 'sepeda_b': ('sepeda', 'murid_smp_l', 0, 4), 'sepeda_c': ('sepeda', 'pedagang_a', 0, 4),
    'perahu_n': ('perahu', 'nelayan', 0, 1),
    'motor': ('motor', 'petani_helm', 0, 2), 'motor_a': ('motor', 'pengendara_a', 0, 2), 'motor_b': ('motor', 'pengendara_b', 0, 2), 'motor_kebun': ('motor_kebun', 'petani_helm', 0, 2), 'motor_kebun_i': ('motor_kebun', 'petani_helm', 1, 2)})
for _k in ('motor_c', 'motor_d'): VARIAN.pop(_k)
