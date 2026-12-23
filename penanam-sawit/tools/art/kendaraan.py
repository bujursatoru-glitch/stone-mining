"""Kendaraan bervolume, 16 arah hadap (9 digambar, sisanya cermin). Depan = -y, roda di z = 0."""
from gerak import *

KANVAS = (176, 150, 88, 104)
MIRING_K = math.radians(27)


def cat(c): return Bahan(kain(c), kuat=1.04, dasar=.1)


def kaca(u, v, x, y, z): return np.where(np.abs((u + v * .8) % 13 - 4) < 1.6, 1.6, 0.)


KACA = Bahan(ramp('16242e 263e4b 3f6070 6b93a0 b4d6da'), kaca, -.35); HITAM = Bahan(ramp('0b0d11 14181d 20262c 333b43 4e5962')); KROM = Bahan(ramp('3b444c 65717a 97a3aa c6d0d3 f3f7f6'))
LAMPU = Bahan(ramp('c9a85a e8cd80 f9e6ab fff6d6 ffffff'), datar=True, dasar=.4); REM = Bahan(ramp('5a1412 8f231c c43a2a e8604a ff9c84'), datar=True); SEIN = Bahan(ramp('8a4a10 c4701c ef9a34 ffc06a ffe0a8'), datar=True)


def papan(n=5):
    return lambda u, v, x, y, z: np.where(np.mod(v, n) < 1, -1.5, np.where(np.floor(v / n).astype(int) % 2 == 0, .25, -.15)) + np.where(np.mod(u + np.floor(v / n) * 17, 31) < 1, -.8, 0)


def tegak(n=5):
    return lambda u, v, x, y, z: np.where(np.mod(u, n) < 1, -1.4, np.where(np.floor(u / n).astype(int) % 2 == 0, .25, -.15))


KAYU = Bahan(ramp('3a241a 5e3d2a 86593b ad7d52 cfa474'), papan(4.5)); KAYU_P = Bahan(ramp('3a241a 5e3d2a 86593b ad7d52 cfa474')); ANYAM = Bahan(ramp('4a3118 74522a a27c43 c9a462 e8cd90'), lambda u, v, x, y, z: np.where((np.floor(u / 2).astype(int) + np.floor(v / 2).astype(int)) % 2 == 0, .6, -.6))


def ekstrud(g, pts, w, b, wa=None, bahan_sisi=None, muka=None):
    """Profil samping cembung [(y, z)] ditarik selebar w. wa = lebar di z tertinggi. muka = {indeks sisi: bahan}."""
    z0 = min(p[1] for p in pts); z1 = max(p[1] for p in pts); wa = w if wa is None else wa; muka = muka or {}
    hw = lambda z: (w + (wa - w) * (z - z0) / max(1e-6, z1 - z0)) / 2
    n = len(pts); L = [np.array([-hw(z), y, z]) for y, z in pts]; Rr = [np.array([hw(z), y, z]) for y, z in pts]
    cy, cz = np.mean(pts, 0)
    for i in range(n):
        j = (i + 1) % n; d = np.array([0, pts[j][1] - pts[i][1], -(pts[j][0] - pts[i][0])], float); d /= np.linalg.norm(d) + 1e-9
        m = np.array([0, (pts[i][0] + pts[j][0]) / 2 - cy, (pts[i][1] + pts[j][1]) / 2 - cz])
        if d @ m < 0: d = -d
        g.segi([L[i], Rr[i], Rr[j], L[j]], muka.get(i, b), n=d)
    s = bahan_sisi or b; t = (w - wa) / 2 / max(1e-6, z1 - z0); nn = 1 / math.hypot(1, t)
    uv = [(y - pts[0][0], z - z0) for y, z in pts]
    g.segi(L, s, uv, (-nn, 0, t * nn)); g.segi(Rr, s, uv, (nn, 0, t * nn))


def bak(g, y0, y1, w, z0, z1, b, t=1.6, dalam=None, belakang=True):
    """Bak terbuka: lantai dan empat dinding."""
    d = dalam or b; ym = (y0 + y1) / 2; L = y1 - y0
    g.kotak((0, ym, z0 + .6), (w, L, 1.2), d)
    for s in (-1, 1): g.kotak((s * (w / 2 - t / 2), ym, (z0 + z1) / 2), (t, L, z1 - z0), b)
    g.kotak((0, y0 + t / 2, (z0 + z1) / 2), (w, t, z1 - z0), b)
    if belakang: g.kotak((0, y1 - t / 2, (z0 + z1) / 2), (w, t, z1 - z0), b)


def muatan(g, y0, y1, w, z, r=4.6, lapis=2, seed=3):
    rn = random.Random(seed); b = bahan(ORANG['petani'])
    for l in range(lapis):
        iny = l * r * .9; yy = y0 + r + iny
        while yy <= y1 - r - iny + .1:
            lb = w / 2 - r - l * r * .8; nk = max(1, int(2 * lb / (r * 1.75)) + 1); xx = -(nk - 1) * r * 1.75 / 2
            for _ in range(nk):
                g.bagian(); q = r * rn.uniform(.92, 1.08); g.elips((xx + rn.uniform(-.7, .7), yy + rn.uniform(-.7, .7), z + r * .8 + l * r * 1.15), (q, q * .95, q * .92), b['buah'], rz(rn.uniform(0, 6)), 14, 8)
                xx += r * 1.75
            yy += r * 1.7


def roda4(g, xs, ys, r, w, u):
    for y in ys:
        for x in xs: g.bagian(); roda(g, (x, y, r), r, w, u)


def pickup(isi, u, warna='ded9c8'):
    g = Bentuk(); c = cat(warna); strip = cat('3f7d5e')
    roda4(g, (-15.5, 15.5), (-29, 27), 7.3, 5, u)
    g.bagian(); g.kotak((0, 0, 9), (31, 84, 5), HITAM)
    g.bagian(); ekstrud(g, [(-45, 9), (-46, 14), (-45, 21), (-20, 25), (5, 25), (5, 8)], 37, c)
    g.kotak((0, -1, 13.2), (37.6, 76, 1.6), strip)
    g.bagian(); ekstrud(g, [(-21, 24), (-12, 39), (3, 40), (5.5, 24)], 35, c, 28, KACA, {0: KACA, 2: KACA})
    g.bagian(); g.kotak((0, -4.5, 40), (28.4, 16, 1.6), c)
    for s in (-1, 1): g.kotak((s * 16.2, -8.5, 31.5), (1.6, 1.8, 15), c, rz(0) @ ry(-s * .22)); g.kotak((s * 20, -17, 26), (3, 1.6, 3.4), HITAM)
    g.bagian(); bak(g, 5.5, 45.5, 37, 13, 25, c, 1.8, Bahan(kain(warna), tegak(4), -.8))
    for y in (8, 25, 43):
        for s in (-1, 1): g.kapsul((s * 17.4, y, 25), (s * 17.4, y, 33), .8, .8, HITAM, 6)
    for s in (-1, 1): g.kapsul((s * 17.4, 8, 33), (s * 17.4, 43, 33), .9, .9, HITAM, 6)
    g.bagian(); g.kotak((0, -46, 11), (35, 2.4, 4.4), HITAM); g.kotak((0, -46.2, 17), (15, 1.2, 4), HITAM)
    for s in (-1, 1): g.bagian(); g.kotak((s * 13.4, -46, 17.6), (6.4, 1.6, 4), LAMPU); g.kotak((s * 16.4, 46, 19), (3.2, 1.2, 6), REM)
    g.bagian(); g.kotak((0, 46.4, 11), (34, 1.8, 3), KROM); g.kotak((0, 47.6, 14), (9, .6, 3.4), HITAM)
    if isi: muatan(g, 8, 44, 32, 15, 4.9, 2)
    return g


def mobil(isi, u, warna='e9e6dc'):
    g = Bentuk(); c = cat(warna); hj = cat('2f6b52')
    roda4(g, (-15, 15), (-27, 26), 7.4, 5, u)
    g.bagian(); g.kotak((0, 0, 9), (30, 78, 5), HITAM)
    g.bagian(); ekstrud(g, [(-42, 9), (-44, 14), (-43, 22), (-20, 26), (38, 26), (42, 20), (42, 9)], 36, c, 34.5)
    for s in (-1, 1): g.segi([(s * 18.2, -14, 12.5), (s * 18.2, 34, 12.5), (s * 17.9, 38, 17), (s * 17.9, -19, 17)], hj, n=(s, 0, .1)); g.segi([(s * 18.4, 0, 18.4), (s * 18.4, 8, 18.4), (s * 18.2, 8, 23.6), (s * 18.2, 0, 23.6)], Bahan(kain('d7a93c')), n=(s, 0, .1))
    g.bagian(); ekstrud(g, [(-21, 25.5), (-11, 40), (30, 40.5), (38, 25.5)], 34, c, 28, KACA, {0: KACA, 2: KACA})
    g.bagian(); g.kotak((0, 9.5, 41), (28.6, 42, 1.8), c)
    for s in (-1, 1):
        for y in (-7, 9, 25): g.kotak((s * 15.8, y, 33), (1.5, 2, 15), c, ry(-s * .20))
        g.kotak((s * 20, -17, 27), (3, 1.6, 3.4), HITAM); g.kapsul((s * 12, -7, 44), (s * 12, 28, 44), .7, .7, HITAM, 6)
    for y in (-6, 5, 16, 27): g.kapsul((-12, y, 44), (12, y, 44), .7, .7, HITAM, 6)
    if isi: g.bagian(); g.kotak((0, 11, 48), (19, 24, 7), Bahan(kain('5a7fa0'))); g.kotak((0, 11, 48), (19.6, 2, 7.4), HITAM)
    g.bagian(); g.kotak((0, -44, 11), (34, 2.4, 4.4), HITAM); g.kotak((0, -43.8, 18), (14, 1.2, 4.4), KROM)
    for s in (-1, 1): g.bagian(); g.kotak((s * 13, -43.6, 18.6), (6.6, 1.6, 4.2), LAMPU); g.kotak((s * 15.4, 42.4, 21), (3.4, 1.4, 6), REM)
    g.bagian(); g.kotak((0, 42.8, 11), (33, 2, 4), HITAM); g.elips((0, 44, 24), (5.4, 2.4, 5.4), KARET)
    return g


def truk(isi, u, warna='dda63a'):
    g = Bentuk(); c = cat(warna); bk = Bahan(kain('8a5e3e'), papan(5))
    roda4(g, (-17.5, 17.5), (-45,), 9.2, 5.6, u); roda4(g, (-16.5, 16.5), (24, 43), 9.2, 8.5, u)
    g.bagian(); g.kotak((0, 4, 14), (22, 116, 4), HITAM)
    g.bagian(); ekstrud(g, [(-62, 11), (-63, 20), (-61, 34), (-34, 34), (-34, 11)], 43, c)
    g.bagian(); ekstrud(g, [(-61.5, 33), (-57, 51), (-35, 52), (-34, 33)], 42, c, 37, KACA, {0: KACA, 2: c})
    g.bagian(); g.kotak((0, -46.5, 52.4), (38, 24, 2), c); g.kotak((0, -57, 55), (24, 3, 3.4), HITAM)
    for s in (-1, 1): g.kotak((s * 20.2, -37, 43), (1.8, 4, 18), c, ry(-s * .12)); g.kotak((s * 24, -61, 41), (2.6, 1.8, 7), HITAM); g.kapsul((s * 21, -61, 38), (s * 24, -61, 41), .6, .6, HITAM, 5)
    g.bagian(); bak(g, -31, 62, 46, 20, 43, bk, 2.2, KAYU)
    for y in (-30, -14, 2, 18, 34, 50, 61):
        for s in (-1, 1): g.kotak((s * 23.4, y, 32), (1.6, 2.4, 25), c)
    for x in (-22, -8, 8, 22): g.kotak((x, 62.6, 32), (2.4, 1.4, 25), c)
    g.bagian(); g.kotak((0, -63.6, 13), (42, 3, 6), HITAM); g.kotak((0, -63.2, 25), (24, 1.4, 7), Bahan(kain('3a3f46'), papan(2.2)))
    for s in (-1, 1): g.bagian(); g.kotak((s * 16, -63.6, 19.6), (6, 2, 4.6), LAMPU); g.kotak((s * 20, -62.4, 26), (2.4, 2, 3), SEIN); g.kotak((s * 18, 62.6, 17), (5, 1.6, 3.6), REM)
    if isi: muatan(g, -28, 60, 41, 32, 6.0, 2)
    return g


def traktor_b(g, isi, u):
    c = cat('c2482c'); a = cat('8d2f20')
    for s in (-1, 1):
        g.bagian(); roda(g, (s * 14.5, 13, 13), 13, 7.5, u * .6, Bahan(kain('d9b24a'))); g.bagian(); roda(g, (s * 11.5, -23, 7.8), 7.8, 5, u, Bahan(kain('d9b24a')))
        g.bagian(); g.putar([(-4.4, 14.6), (4.4, 14.6)], (s * 14.5, 13, 13.4), basis((1, 0, 0)), a, 20) if False else ekstrud(g, [(0, 24), (6, 28.5), (20, 28.5), (27, 23), (20, 26.6), (6, 26.6)], 1, a) if False else g.kotak((s * 14.5, 12, 28), (9.4, 20, 2.2), a)
    g.bagian(); g.kotak((0, 0, 14), (13, 40, 8), HITAM); g.kapsul((-11, -23, 8), (11, -23, 8), 1.6, 1.6, HITAM, 8)
    g.bagian(); ekstrud(g, [(-33, 14), (-34, 25), (-31, 31), (-5, 33), (-5, 14)], 15, c, 13)
    g.kotak((0, -34, 22), (11, 1.4, 12), Bahan(kain('3a3f46'), papan(2.4)))
    for s in (-1, 1): g.elips((s * 5, -34.4, 28), (2, 1.2, 2), LAMPU); g.kotak((s * 7.8, -19, 26), (.8, 18, 1.8), Bahan(kain('e8d9a8')))
    g.bagian(); g.kapsul((4.5, -13, 32), (4.5, -13, 47), 1.2, 1.2, HITAM, 8); g.kapsul((4.5, -13, 38), (4.5, -13, 43), 1.8, 1.8, KROM, 8)
    g.bagian(); g.kotak((0, 13, 23), (12, 11, 3), HITAM); g.kotak((0, 19, 29), (12, 2.4, 11), HITAM); g.kapsul((0, -4, 32), (0, 0, 35), .8, .8, HITAM, 6); g.putar([(0, 4.6), (.8, 4.6)], (0, .4, 35), (0, .5, 1), HITAM, 14)
    for x in (-12.5, 12.5):
        for y in (-5, 25): g.kapsul((x, y, 26), (x, y, 62), .9, .9, HITAM, 6)
    g.bagian(); g.kotak((0, 9.5, 63), (31, 38, 2.4), c); g.kotak((0, 9.5, 64.6), (25, 32, 1), cat('d9694a'))
    g.bagian(); bak(g, 27, 48, 30, 14, 24, KAYU, 1.6)
    if isi: muatan(g, 28, 48, 28, 16, 4.6, 2)


def duduk_di(y, z, tangan, kaki, condong=.12, kepala=.0, **k):
    """Pengendara: panggul di (y, z), tangan dan telapak di titik kendaraan."""
    sp = ORANG['petani']; hz = 3.75 + 19.62 * sp['tinggi']
    return pose(h=(0, y, z - hz + 2.4), pr=(0, condong, 0), cr=(0, condong * .6, 0), hr=(0, kepala - condong * .5, 0), kl=(kaki[0][0], kaki[0][1], kaki[0][2], 0, .5), kk=(-kaki[1][0], kaki[1][1], kaki[1][2], 0, -.5), tl=('ik', (tangan[0], tangan[1], tangan[2]), (1, .6, -.5)), tk=('ik', (-tangan[0], tangan[1], tangan[2]), (-1, .6, -.5)), duduk=True, **k)


def sepeda_b(g, u):
    c = cat('356f8f'); a, b_ = (0, 15, 8.4), (0, -15, 8.4)
    for q in (a, b_): g.bagian(); roda(g, q, 8.4, 1.5, u, KROM, 6)
    g.bagian(); p, s, h, f = (0, 1, 7.5), (0, 5, 21), (0, -9.5, 22.5), (0, -12, 18)
    for m, n in ((p, s), (s, h), (p, f), (a, p), (a, s)): g.kapsul(m, n, .95, .95, c, 6)
    for x in (-1.3, 1.3): g.kapsul((x, -12, 18), (x, -15, 8.4), .7, .7, KROM, 6)
    g.kapsul((0, -9, 22), (0, -8, 27.5), .8, .8, KROM, 6); g.kapsul((-7.5, -5.5, 28), (7.5, -5.5, 28), .8, .8, KROM, 6); g.kapsul((-7.5, -7.5, 28), (-7.5, -4, 28), 1, 1, HITAM, 6); g.kapsul((7.5, -7.5, 28), (7.5, -4, 28), 1, 1, HITAM, 6)
    g.bagian(); g.elips((0, 6, 22.6), (2.7, 4.2, 1.5), HITAM)
    g.bagian(); g.kotak((0, 15.5, 18.5), (7, 11, 1.2), KROM); g.bagian(); bak(g, -20.5, -12.5, 9.5, 19, 26, ANYAM, 1)
    an = TAU * u
    for x, k in ((3, 0), (-3, math.pi)): g.kapsul((x * .6, 1, 7.5), (x, 1 - math.sin(an + k) * 4.2, 7.5 - math.cos(an + k) * 4.2), .6, .6, KROM, 5); g.kotak((x * 1.3, 1 - math.sin(an + k) * 4.2, 7.2 - math.cos(an + k) * 4.2), (3.4, 3, 1), HITAM)


def sepeda_pose(u):
    an = TAU * u; q = lambda k: (1 - math.sin(an + k) * 4.2 + 1.5, 7.2 - math.cos(an + k) * 4.2 + .4)
    a, b = q(0), q(math.pi)
    return duduk_di(7, 24.5, (6.6, -5.0, 29), ((4.2, *a), (4.2, *b)), .24)


def motor_b(g, u, kebun=False, isi=False):
    c = cat('b8362c' if not kebun else '4d6a3c'); r = 7.6 if not kebun else 8.4; w = 3 if not kebun else 4
    y0 = 16.5 if not kebun else 18
    for y in (-y0, y0): g.bagian(); roda(g, (0, y, r), r, w, u, KROM, 5)
    g.bagian()
    for x in (-2.2, 2.2): g.kapsul((x, -y0, r), (x, -y0 + 7, 25), .85, .85, KROM, 6)
    g.kapsul((0, 1, 9), (0, 6, 9), 4.2, 3.6, Bahan(ramp('22262a 3a4147 596168 838c92 b4bcc0')), 10); g.kapsul((3.6, 3, 6), (3.8, y0 + 5, 7.6), 1.5, 1.8, KROM, 8)
    g.bagian()
    if not kebun:
        ekstrud(g, [(-11, 8), (-14.5, 13), (-9.5, 29), (-7, 29), (-8, 11)], 9.5, c, 6)      # tameng depan
        ekstrud(g, [(-8, 10), (-7, 15), (4, 17), (4, 11)], 5, c)
        g.bagian(); ekstrud(g, [(2, 12), (0, 20), (22, 22.5), (24, 19), (12, 11)], 7.5, c, 6)
        g.bagian(); g.kapsul((0, 1, 21.6), (0, 19, 23), 2.8, 2.5, HITAM, 10); g.kotak((0, 25, 20), (4, 1.4, 2.6), REM); g.kotak((0, -y0 + .3, 16.4), (3.6, 8, 1), c, rx(-.25))
        g.bagian(); g.elips((0, -11.5, 27.5), (3.4, 2.2, 2.6), c); g.elips((0, -13.2, 27), (2.3, 1.2, 1.9), LAMPU)
    else:
        g.kapsul((0, -8, 21), (0, 3, 20), 3.4, 3.0, c, 10); g.kapsul((0, 4, 21), (0, 21, 24), 2.6, 2.2, HITAM, 10); g.kotak((0, -y0 - 1, 20), (4, 15, 1), c, rx(.05)); g.kotak((0, 25, 23), (4, 12, 1), c, rx(-.12)); g.kotak((0, 30, 22), (3.4, 1.2, 2.2), REM)
        g.bagian(); g.kotak((0, -13, 26.5), (5, 2, 5.4), c); g.elips((0, -14.2, 26.6), (2, 1, 2), LAMPU)
        for s in (-1, 1):
            g.bagian(); bak(g, 7.5, 24.5, 9, 9, 23, ANYAM, 1.2) if False else keranjang(g, s * 9.8, 16, isi)
        g.kotak((0, 16, 23.6), (22, 3, 1.2), KAYU_P)
    zs = 30 if not kebun else 31
    g.bagian(); g.kapsul((-8, -7, zs), (8, -7, zs), .85, .85, KROM, 6)
    for s in (-1, 1): g.kapsul((s * 8, -8, zs), (s * 8.6, -5, zs), 1.15, 1.15, HITAM, 6); g.kapsul((s * 6.5, -8, zs), (s * 8.4, -8.4, zs + 5), .45, .45, HITAM, 4); g.elips((s * 8.6, -8.6, zs + 6), (1.8, .6, 1.4), KACA)


def keranjang(g, x, y, isi):
    g.kotak((x, y, 15), (8.5, 17, 13), ANYAM); g.kotak((x, y, 21.4), (9.2, 17.8, 1.4), KAYU_P)
    if isi:
        b = bahan(ORANG['petani'])
        for k, (dy, z) in enumerate(((-4.6, 24.5), (4.4, 24.8), (0, 28.6))): g.bagian(); g.elips((x, y + dy, z), (4.5, 4.6, 4.2), b['buah'], rz(k * 2.), 14, 8)


def motor_pose(kebun=False):
    return duduk_di(7 if not kebun else 5.5, 24.5 if not kebun else 24.8, (7.4, -6.4, 31 if not kebun else 32), ((6.0, -3.5, 7), (6.0, -3.5, 7)), .10)


def perahu_b(g, isi, u):
    k = Bahan(ramp('3b2318 5d3a26 835536 a97a4e cda273'), papan(3)); cc = cat('2f7f8a'); y = np.array([-52, -44, -30, -10, 14, 32, 42, 45]); w = np.array([1.2, 6, 10.5, 12.6, 12.8, 11.4, 9.0, 7.6]); z = np.array([13.5, 11, 9, 8.2, 8.2, 8.8, 9.8, 10.4]); wb = w * .62
    n = len(y); g.bagian()
    for s in (-1, 1):
        for i in range(n - 1):
            q = [(s * wb[i], y[i], -1.), (s * wb[i + 1], y[i + 1], -1.), (s * w[i + 1], y[i + 1], z[i + 1]), (s * w[i], y[i], z[i])]
            nn = np.cross(np.subtract(q[1], q[0]), np.subtract(q[3], q[0])); nn = nn / np.linalg.norm(nn); nn = nn if nn[0] * s > 0 else -nn
            g.segi(q, k, [(y[i], 0), (y[i + 1], 0), (y[i + 1], 9), (y[i], 9)], nn)
            q2 = [(p[0] * .97, p[1], p[2]) for p in q]; g.segi(q2, Bahan(k.ramp, k.tekstur, -1.3), [(y[i], 0), (y[i + 1], 0), (y[i + 1], 9), (y[i], 9)], -nn)
    g.segi([(-wb[i] * 1.1, y[i], 1.5) for i in range(n)] + [(wb[i] * 1.1, y[i], 1.5) for i in reversed(range(n))], Bahan(k.ramp, tegak(4), -.7), n=(0, 0, 1))
    g.segi([(-7.6, 45, 10.4), (7.6, 45, 10.4), (4.7, 45, -1), (-4.7, 45, -1)], k, n=(0, 1, 0))
    g.bagian()
    for s in (-1, 1):
        for i in range(n - 1): g.kapsul((s * w[i], y[i], z[i]), (s * w[i + 1], y[i + 1], z[i + 1]), 1.15, 1.15, cc, 6)
    g.kapsul((0, -52, 13.5), (0, -56, 18), 1.4, .9, cc, 8)
    for yy, ww in ((-28, 19), (-6, 23), (30, 21)): g.bagian(); g.kotak((0, yy, 7), (ww, 5, 1.4), KAYU_P)
    g.bagian(); g.kotak((0, 47, 13), (7, 8, 7), HITAM); g.kotak((0, 47, 17.4), (6, 7, 2), cat('b8362c')); g.kapsul((0, 50, 12), (0, 66, 0), .8, .7, KROM, 6); g.kapsul((0, 43, 15), (4, 34, 18), .7, .7, HITAM, 6)
    if isi:
        muatan(g, -25, -8, 18, 3, 4.4, 1); muatan(g, -4, 14, 18, 3, 4.4, 2)


def perahu_pose():
    p = duduk_di(27, 9.0, (6.5, 25, 20), ((3.6, 13, 1.8), (3.6, 14, 1.8)), .04); p['tl'] = ('ik', (4.4, 34, 18.5), (1, .3, -.2)); return p


VARIAN = {      # nama -> (jenis, pengendara atau None, isi, frame roda)
    'sepeda': ('sepeda', 'petani', 0, 4), 'sepeda_p': ('sepeda', None, 0, 1), 'sepeda_a': ('sepeda', 'warga_b', 0, 4),
    'motor': ('motor', 'petani', 0, 2), 'motor_p': ('motor', None, 0, 1), 'motor_a': ('motor', 'warga_e', 0, 2), 'motor_b': ('motor', 'warga_a', 0, 2),
    'motor_kebun': ('motor_kebun', 'petani', 0, 2), 'motor_kebun_i': ('motor_kebun', 'petani', 1, 2), 'motor_kebun_p': ('motor_kebun', None, 0, 1), 'motor_kebun_pi': ('motor_kebun', None, 1, 1), 'motor_kebun_a': ('motor_kebun', 'pekerja_a', 1, 2),
    'pickup': ('pickup', None, 0, 2), 'pickup_i': ('pickup', None, 1, 2), 'pickup_a': ('pickup_b', None, 1, 2), 'mobil': ('mobil', None, 0, 2), 'mobil_i': ('mobil', None, 1, 2), 'mobil_a': ('mobil_b', None, 0, 2),
    'traktor': ('traktor', 'petani', 0, 2), 'traktor_i': ('traktor', 'petani', 1, 2), 'traktor_p': ('traktor', None, 0, 1), 'traktor_pi': ('traktor', None, 1, 1),
    'truk': ('truk', None, 0, 2), 'truk_i': ('truk', None, 1, 2), 'truk_a': ('truk_b', None, 1, 2), 'truk_ak': ('truk_b', None, 0, 2),
    'perahu': ('perahu', 'petani', 0, 1), 'perahu_i': ('perahu', 'petani', 1, 1), 'perahu_p': ('perahu', None, 0, 1), 'perahu_a': ('perahu', 'warga_d', 0, 1),
}
BENTUK = {'pickup': pickup, 'pickup_b': lambda i, u: pickup(i, u, '4f7f9c'), 'mobil': mobil, 'mobil_b': lambda i, u: mobil(i, u, '8c2f34'), 'truk': truk, 'truk_b': lambda i, u: truk(i, u, '3f8a66')}


TAMBAHAN = {}       # bentuk beroda dua dari kendaraan_kota.py


def kendaraan(var, arah, f=0):
    """arah 0..8: 0 bawah, 4 kanan, 8 atas."""
    j, org, isi, n = VARIAN[var]; u = f / n if n > 2 else f / 8.; yaw = math.pi * arah / 8
    if j in BENTUK: return rupa(BENTUK[j](isi, u), *KANVAS, yaw, pitch=MIRING_K).cv
    fn = {'sepeda': lambda g: sepeda_b(g, u), 'motor': lambda g: motor_b(g, u), 'motor_kebun': lambda g: motor_b(g, u, True, isi), 'traktor': lambda g: traktor_b(g, isi, u), 'perahu': lambda g: perahu_b(g, isi, u), **{k: (lambda g, f_=f_: f_(g, u)) for k, f_ in TAMBAHAN.items()}}[j]
    if org is None:
        g = Bentuk(); fn(g); return rupa(g, *KANVAS, yaw, pitch=MIRING_K).cv
    if isinstance(org, tuple): return berboncengan(org, yaw, fn)
    p = {'sepeda': lambda: sepeda_pose(u), 'motor': motor_pose, 'motor_polisi': motor_pose, 'motor_kebun': lambda: motor_pose(True), 'traktor': lambda: duduk_di(13, 25.5, (4.4, .5, 36), ((5.4, -1.5, 19), (5.4, -1.5, 19)), .05), 'perahu': perahu_pose}[j]()
    return gambar(org, p, yaw, lambda g, J, b: fn(g), KANVAS, MIRING_K)


def berboncengan(orang, yaw, fn):
    """Pengemudi di depan dan penumpang di jok belakang, dua-duanya memakai helm."""
    sp = [ORANG[n] for n in orang]; p = [motor_pose(), duduk_di(18.5, 26.5, (5.6, 5.5, 31), ((6.4, 12, 8), (6.4, 12, 8)), .06)]
    (g, J), (q, K) = tubuh(sp[0], p[0]), tubuh(sp[1], p[1]); fn(g)
    n, b = g.part + 1, len(g.bahan)
    g.t += q.t; g.mt += [m + b for m in q.mt]; g.pt += [m + n for m in q.pt]; g.bahan += q.bahan; g.part = n + q.part
    h = rupa(g, *KANVAS, yaw, pitch=MIRING_K)
    for s, o, j in ((sp[1], p[1], K), (sp[0], p[0], J)): wajah(h, s, o, j); kancing(h, s, o, j)
    return h.cv


def semua_kendaraan():
    for v, (_, _, _, n) in VARIAN.items():
        for a in range(9):
            for f in range(n): yield f'k/{v}/{a}/{f}', v, a, f


import kendaraan_kota      # menambah BENTUK, VARIAN, dan TAMBAHAN
TAMBAHAN = kendaraan_kota.TAMBAHAN
