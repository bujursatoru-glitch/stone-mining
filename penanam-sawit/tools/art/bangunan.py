"""Bangunan desa, kota, dan usaha. Dinding depan di y = 0, badan bangunan ke belakang (+y), tanah z = 0."""
from kendaraan import *

rp = ramp
CATKAYU = {}
FONT = {'A': '010101111101101', 'B': '110101110101110', 'C': '011100100100011', 'D': '110101101101110', 'E': '111100110100111', 'F': '111100110100100', 'G': '011100101101011', 'H': '101101111101101', 'I': '111010010010111', 'J': '001001001101010', 'K': '101101110101101',
        'L': '100100100100111', 'M': '101111111101101', 'N': '110101101101101', 'O': '010101101101010', 'P': '110101110100100', 'R': '110101110101101', 'S': '011100010001110', 'T': '111010010010010', 'U': '101101101101011', 'W': '101101111111101', 'Y': '101101010010010', 'Z': '111001010100111', ' ': '000000000000000', '-': '000000111000000', 'V': '101101101101010'}


def kayu_cat(c, vertikal=False, n=5, tua=0.):
    k = (c, vertikal, n, tua)
    if k not in CATKAYU:
        r = kain(c)
        if tua: r = [mix(q, (120, 112, 100), tua) for q in r]
        CATKAYU[k] = Bahan(r, tegak(n) if vertikal else papan(n), .15)
    return CATKAYU[k]


def polos(c, d=0., t=None): return kayu_cat2(c, d, t)


def kayu_cat2(c, d, t):
    k = ('p', c, d, t if t is None else id(t))
    if k not in CATKAYU: CATKAYU[k] = Bahan(kain(c), t, .15 + d)
    return CATKAYU[k]


def _bising(u, v, s=.09):
    return np.sin(u * s * 2.1 + np.sin(v * s * 1.7) * 2.2) * np.cos(v * s * 1.3 + np.sin(u * s) * 1.9)


def seng(c='8e9a9c', karat=.0):
    k = ('seng', c, karat)
    if k not in CATKAYU:
        a = kain(c); r = [mix(q, rgb('8a4a2c'), .72) for q in a]
        # karat dipilih lewat warna: ramp gabungan 10 warna, 0-4 seng, 5-9 karat
        def t(u, v, x, y, z):
            g = np.mod(u, 4); d = np.where(g < 1, -.95, np.where(g < 2, .55, 0)) + np.where(np.mod(v, 26) < 1, -.9, 0)
            return d
        CATKAYU[k] = Bahan(a, t, .1); CATKAYU[k].karat = (r, karat)
    return CATKAYU[k]


def genteng(c='a5502f'):
    k = ('gt', c)
    if k not in CATKAYU:
        def t(u, v, x, y, z):
            b = np.floor(v / 4.5).astype(int); q = np.mod(u + (b % 2) * 2.5, 5)
            return np.where(np.mod(v, 4.5) < 1.1, -1.2, 0) + np.where(q < 1, -.7, np.where(q < 2.4, .45, 0)) + np.where((np.floor((u + (b % 2) * 2.5) / 5).astype(int) * 7 + b * 13) % 11 == 0, -.5, 0)
        CATKAYU[k] = Bahan(kain(c), t, .1)
    return CATKAYU[k]


def sirap(c='6b5a4a'):
    k = ('sr', c)
    if k not in CATKAYU:
        def t(u, v, x, y, z):
            b = np.floor(v / 6).astype(int); q = np.floor((u + (b % 3) * 1.7) / 4).astype(int)
            return np.where(np.mod(v, 6) < 1.1, -1.3, 0) + np.where(np.mod(u + (b % 3) * 1.7, 4) < 1, -.6, 0) + ((q * 5 + b * 3) % 7) * .14 - .4
        CATKAYU[k] = Bahan(kain(c), t, .15)
    return CATKAYU[k]


def rumbia():
    k = 'rumbia'
    if k not in CATKAYU:
        CATKAYU[k] = Bahan(ramp('3f2f1c 64492a 8b6b3c b39356 d6bd80'), lambda u, v, x, y, z: np.where(np.mod(v, 7) < 1.2, -1.1, 0) + np.where((np.floor(u / 1.5).astype(int) * 3 + np.floor(v / 3.5).astype(int) * 5) % 4 == 0, -.7, .25), .1)
    return CATKAYU[k]


BETON = Bahan(ramp('4f5452 777d78 9ea39b c2c5ba e0e1d6'), lambda u, v, x, y, z: _bising(u, v, .16) * .35, .1); SEMEN = Bahan(ramp('55585a 7b7f7e a2a5a0 c4c6be e2e2d8')); GELAPB = Bahan(ramp('0d0f13 15181d 1e2329 2a3138 3a434a'))
ULIN = kayu_cat('7b5b43', n=5, tua=.18); TIANG = Bahan(ramp('2b211c 473428 65493a 87644f a98469')); PUTIH = polos('e6e2d2'); MEJA = kayu_cat('9a6d45', n=4)
JENDELA = Bahan(ramp('16242e 263e4b 3f6070 6b93a0 b4d6da'), kaca, -.2)


class Bgn(Bentuk):
    def __init__(self): super().__init__(); self.tulis = []; self.asap = []

    def k(self, x0, x1, y0, y1, z0, z1, b, **a): self.bagian(); self.kotak(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), b, **a)

    def pelana(self, x0, x1, y0, y1, z, naik, b, tebal=2.2, sumbu='x', dinding=None, dx=6, lis=None, miring=1.):
        """Atap pelana. sumbu x: bubungan mendatar, bidang depan menghadap kita."""
        lis = lis or polos('6b4a36')
        self.bagian()
        if sumbu == 'x':
            ym = y0 + (y1 - y0) * .5 * miring; L = math.hypot(ym - y0, naik); W = x1 - x0
            for a, c, n in ((y0, ym, -1), (y1, ym, 1)):
                l = math.hypot(c - a, naik); self.segi([(x0, a, z), (x1, a, z), (x1, c, z + naik), (x0, c, z + naik)], b, [(0, 0), (W, 0), (W, l), (0, l)], (0, -naik * (1 if a < c else -1) / l, abs(c - a) / l))
            self.bagian(); self.kotak(((x0 + x1) / 2, y0, z - tebal / 2 + .4), (W, 1.2, tebal + 1), lis)
            for x in (x0, x1):
                for a in (y0, y1): self.segi([(x, a, z - tebal), (x, a, z + .3), (x, ym, z + naik + .3), (x, ym, z + naik - tebal)], lis, n=(np.sign(x - (x0 + x1) / 2), 0, 0))
            self.bagian(); self.kapsul((x0, ym, z + naik), (x1, ym, z + naik), 1.5, 1.5, b, 8)
            if dinding is not None:
                for x in (x0 + dx, x1 - dx): self.segi([(x, y0 + dx, z), (x, y1 - dx, z), (x, ym, z + naik * .86)], dinding, n=(np.sign(x - (x0 + x1) / 2), 0, 0))
        else:
            xm = (x0 + x1) / 2; W = y1 - y0
            for a, s in ((x0, -1), (x1, 1)):
                l = math.hypot(xm - a, naik); self.segi([(a, y0, z), (xm, y0, z + naik), (xm, y1, z + naik), (a, y1, z)], b, [(0, 0), (0, l), (W, l), (W, 0)], (s * naik / l, 0, abs(xm - a) / l))
            self.bagian()
            for a in (x0, x1): self.segi([(a, y0, z - tebal), (a, y0, z + .6), (xm, y0, z + naik + .8), (xm, y0, z + naik - tebal)], lis, n=(0, -1, .1))
            self.bagian(); self.kapsul((xm, y0, z + naik), (xm, y1, z + naik), 1.4, 1.4, b, 8)
            if dinding is not None: self.bagian(); self.segi([(x0 + dx, y0 + dx, z), (x1 - dx, y0 + dx, z), (xm, y0 + dx, z + naik * .86)], dinding, n=(0, -1, 0))

    def limas(self, x0, x1, y0, y1, z, naik, b, sisa=.35, lis=None):
        """Atap limas: empat bidang bertemu di bubungan pendek."""
        ym = (y0 + y1) / 2; e = (x1 - x0) * (1 - sisa) / 2; a, c = x0 + e, x1 - e; l = math.hypot(ym - y0, naik); m = math.hypot(e, naik); self.bagian()
        self.segi([(x0, y0, z), (x1, y0, z), (c, ym, z + naik), (a, ym, z + naik)], b, [(0, 0), (x1 - x0, 0), (c - x0, l), (a - x0, l)], (0, -naik / l, (ym - y0) / l))
        self.segi([(x0, y1, z), (x1, y1, z), (c, ym, z + naik), (a, ym, z + naik)], b, None, (0, naik / l, (ym - y0) / l))
        self.bagian(); self.segi([(x0, y0, z), (a, ym, z + naik), (x0, y1, z)], b, [(0, 0), (l, m), (y1 - y0, 0)], (-naik / m, 0, e / m)); self.segi([(x1, y0, z), (c, ym, z + naik), (x1, y1, z)], b, [(0, 0), (l, m), (y1 - y0, 0)], (naik / m, 0, e / m))
        self.bagian(); self.kotak(((x0 + x1) / 2, y0, z - .8), (x1 - x0, 1.4, 3), lis or polos('6b4a36')); self.kapsul((a, ym, z + naik), (c, ym, z + naik), 1.5, 1.5, b, 8); self.kapsul((x0, y0, z + .5), (a, ym, z + naik), 1.1, 1.1, b, 6); self.kapsul((x1, y0, z + .5), (c, ym, z + naik), 1.1, 1.1, b, 6)

    def pintu(self, x, z, y=0, w=20, h=42, c='6a4530', buka=False):
        f = polos('e0d6bd') if c != 'e0d6bd' else polos('7a5a42')
        self.k(x - w / 2 - 2, x + w / 2 + 2, y - 1.6, y, z, z + h + 2.4, f)
        self.k(x - w / 2, x + w / 2, y - 2.2, y, z, z + h, GELAPB if buka else kayu_cat(c, True, 5))
        if not buka: self.k(x - w / 2 + 3, x + w / 2 - 3, y - 2.8, y, z + h * .56, z + h - 5, kayu_cat(c, False, 4)); self.k(x + w / 2 - 4, x + w / 2 - 2.4, y - 3.4, y, z + h * .44, z + h * .44 + 2, polos('e8c860'))

    def jendela(self, x, z, y=0, w=22, h=24, c='e0d6bd', daun=None, tirai=None):
        self.k(x - w / 2 - 2, x + w / 2 + 2, y - 1.6, y, z - 2, z + h + 2, polos(c)); self.k(x - w / 2, x + w / 2, y - 2.2, y, z, z + h, JENDELA)
        if tirai: self.k(x - w / 2, x - w / 2 + 4, y - 2.6, y, z, z + h, polos(tirai)); self.k(x + w / 2 - 4, x + w / 2, y - 2.6, y, z, z + h, polos(tirai))
        self.k(x - .8, x + .8, y - 2.7, y, z, z + h, polos(c)); self.k(x - w / 2, x + w / 2, y - 2.7, y, z + h * .56, z + h * .56 + 1.4, polos(c)); self.k(x - w / 2 - 3, x + w / 2 + 3, y - 3.6, y, z - 3.4, z - 1.6, polos(c))
        if daun:
            for s in (-1, 1): self.k(x + s * (w / 2 + 6) - 4.4, x + s * (w / 2 + 6) + 4.4, y - 2.4, y, z - 1, z + h + 1, kayu_cat(daun, False, 3))

    def kolong(self, x0, x1, y0, y1, h, n=5):
        """Tiang panggung dan gelap di bawah lantai."""
        self.k(x0 + 3, x1 - 3, y0 + 14, y1, 0, h, GELAPB)
        for i in range(n):
            x = x0 + 4 + (x1 - x0 - 8) * i / (n - 1); self.k(x - 2.2, x + 2.2, y0 + 1, y0 + 6, 0, h, TIANG)
        self.k(x0 - 2, x1 + 2, y0 - 2, y1, h, h + 3.4, ULIN)

    def tangga(self, x, y, h, w=22, n=3):
        for i in range(n): self.k(x - w / 2, x + w / 2, y - (n - i) * 7, y, 0, h * (i + 1) / (n + .4), KAYU_P)

    def teras(self, x0, x1, dp, zl, zt, tiang, pagar=True, buka=None, c='e0d6bd', atap=None, tur=9):
        """Teras depan sedalam dp: lantai, tiang, pagar, atap miring."""
        self.k(x0, x1, -dp, 0, zl - 3.4, zl, ULIN)
        if zl > 5:
            for i in range(tiang): x = x0 + 3 + (x1 - x0 - 6) * i / (tiang - 1); self.k(x - 2, x + 2, -dp + 1, -dp + 5, 0, zl - 3, TIANG)
            self.k(x0 + 4, x1 - 4, -dp + 9, 0, 0, zl - 3, GELAPB)
        for i in range(tiang):
            x = x0 + 2.4 + (x1 - x0 - 4.8) * i / (tiang - 1); self.k(x - 1.7, x + 1.7, -dp + 1, -dp + 4.4, zl, zt, polos(c))
        if pagar:
            for i in range(tiang - 1):
                a = x0 + 2.4 + (x1 - x0 - 4.8) * i / (tiang - 1); b = x0 + 2.4 + (x1 - x0 - 4.8) * (i + 1) / (tiang - 1)
                if buka is not None and i == buka: continue
                self.k(a, b, -dp + 2, -dp + 3.6, zl + 14, zl + 16, polos(c)); self.k(a, b, -dp + 2.2, -dp + 3.4, zl + 3, zl + 4.4, polos(c))
                q = a + 4
                while q < b - 2: self.k(q, q + 1.4, -dp + 2.3, -dp + 3.3, zl + 4, zl + 14, polos(c)); q += 5
        if atap is not None:
            L = math.hypot(dp + 10, tur); self.bagian(); self.segi([(x0 - 5, -dp - 6, zt), (x1 + 5, -dp - 6, zt), (x1 + 3, 4, zt + tur), (x0 - 3, 4, zt + tur)], atap, [(0, 0), (x1 - x0 + 10, 0), (x1 - x0 + 8, L), (2, L)], (0, -tur / L, (dp + 10) / L)); self.bagian(); self.kotak(((x0 + x1) / 2, -dp - 6, zt - .8), (x1 - x0 + 10, 1.2, 3), polos('6b4a36'))

    def papan(self, x, y, z, w, h, teks, c='2f5f4a', t='f3ead0', tiang=False):
        self.k(x - w / 2 - 1.4, x + w / 2 + 1.4, y - 1, y + 1, z - 1.4, z + h + 1.4, polos('e8dcb8' if c != 'e8dcb8' else '7a4a30')); self.k(x - w / 2, x + w / 2, y - 1.6, y, z, z + h, Bahan([rgb(c)] * 5, datar=True)); self.tulis.append((x, y - 1.7, z + h / 2, teks, rgb(t)))
        if tiang:
            for s in (-1, 1): self.k(x + s * (w / 2 - 4) - 1.4, x + s * (w / 2 - 4) + 1.4, y, y + 2, 0, z, TIANG)

    def barang(self, x0, x1, y, z, seed=1, d=6, t=7, warna=('c8503c', 'e0a840', '5a8f58', '4f7f9c', 'd9c9a0', '9a5f7c')):
        r = random.Random(seed); x = x0
        while x < x1 - 3:
            w = r.choice((3.4, 4.2, 5)); h = r.uniform(.55, 1.) * t; self.k(x, x + w - .6, y, y + d, z, z + h, polos(r.choice(warna))); x += w

    def tandon(self, x, y, h, c='d8843a'):
        for a in (-7, 7):
            for b in (-6, 6): self.k(x + a - 1, x + a + 1, y + b - 1, y + b + 1, 0, h, TIANG)
        self.k(x - 10, x + 10, y - 9, y + 9, h, h + 2, KAYU_P); self.bagian(); self.silinder((x, y, h + 2), (x, y, h + 22), 9, Bahan(kain(c), papan(5)), 18); self.putar([(0, 9), (3, 5), (4, 2.5)], (x, y, h + 22), (0, 0, 1), polos(c), 18)

    def parabola(self, x, y, z): self.bagian(); self.kapsul((x, y, z), (x, y, z + 8), .9, .9, KROM, 6); self.elips((x, y - 1, z + 13), (7, 2.4, 7), PUTIH, rx(-.5)); self.elips((x, y - 2.6, z + 13.6), (5.6, 1.4, 5.6), Bahan(PUTIH.ramp, dasar=-.8), rx(-.5)); self.kapsul((x, y - 3, z + 14), (x, y - 9, z + 17), .5, .8, HITAM, 5)


# ------------------------------------------------------------------ rumah
def rumah_kayu(c, atap, w=150, d=96, zl=14, h=50, naik=32, sumbu='x', teras=0, pintu=0, jend=(-46, 46), daun=None, cp='6a4530', tirai=None, lebar_teras=None, vert=False, kolong=6, geser=0):
    g = Bgn(); a, b = -w / 2, w / 2; D = kayu_cat(c, vert)
    g.kolong(a, b, 0, d, zl, kolong); g.k(a, b, 0, d, zl + 3, zl + h, D)
    for x in (a, b): g.k(x - 1.6, x + 1.6, -1.2, 3, zl + 3, zl + h, polos('e0d6bd'))
    g.pintu(pintu, zl + 3, c=cp)
    for x in jend: g.jendela(x, zl + 19, daun=daun, tirai=tirai)
    o = 9
    if sumbu == 'x': g.pelana(a - o, b + o, -o - 3, d + o, zl + h, naik, atap, dinding=D, dx=o)
    else: g.pelana(a - o, b + o, -o - 4, d + 4, zl + h, naik, atap, sumbu='y', dinding=D, dx=o)
    if teras:
        x0, x1 = lebar_teras or (a + 4, b - 4); n = 5; g.teras(x0, x1, teras, zl + 3, zl + h - 5, n, True, int((pintu - x0) / (x1 - x0) * (n - 1)), atap=atap)
        g.tangga(pintu, -teras, zl + 3)
    else: g.tangga(pintu, -2, zl + 3)
    return g


def rumah1(): g = rumah_kayu('8a6a4c', seng('8f9693', .5), 138, 86, 12, 46, 27, jend=(-42, 42), pintu=2, tirai='b8604a'); g.k(-66, -52, -14, -2, 0, 12, KAYU); g.k(50, 60, -13, -4, 0, 13, polos('4f7f9c')); return g
def rumah2(): g = rumah_kayu('5f8a7c', genteng('a3532f'), 168, 98, 14, 50, 34, jend=(-56, 56), teras=30, tirai='d9b45a', cp='7a4a30', daun='e0d6bd'); g.parabola(58, 40, 86); return g


def rumah3():
    g = Bgn(); D = polos('e4dcc4'); g.k(-98, 98, 0, 104, 0, 9, BETON); g.k(-96, 96, 0, 102, 9, 64, D); g.k(-96.6, 96.6, -.8, 0, 9, 20, polos('8a7258', 0, None)); g.pintu(0, 9, w=28, h=44, c='5a3826')
    for x in (-68, -40, 40, 68): g.jendela(x, 27, w=20, h=26, tirai='7f9f8a', c='5a3826')
    g.limas(-108, 108, -14, 114, 64, 46, genteng('8c3f2c')); g.k(-34, 34, -26, 0, 0, 8, BETON); g.tangga(0, -26, 8, 30, 2)
    for x in (-31, 31): g.bagian(); g.silinder((x, -22, 8), (x, -22, 58), 3, PUTIH, 12); g.k(x - 4.4, x + 4.4, -26.4, -17.6, 8, 12, PUTIH)
    g.pelana(-42, 42, -34, 40, 58, 28, genteng('8c3f2c'), sumbu='y', dinding=D, dx=6); g.tandon(86, 70, 58, 'd8843a') if False else None
    return g


def rumah_a(): return rumah_kayu('5d86a4', seng('9aa5a6', .3), 128, 84, 14, 48, 34, 'y', jend=(38,), pintu=-26, tirai='d8d2bc', daun='dfe0d2')
def rumah_b(): return rumah_kayu('cf9f4c', seng('8a4f3e', .2), 150, 90, 12, 48, 30, jend=(-48, -18), pintu=40, teras=24, lebar_teras=(10, 71), tirai='8f4a3c')
def rumah_c(): return rumah_kayu('6f9568', sirap('6d5a4a'), 140, 88, 16, 46, 38, jend=(-40, 40), pintu=0, daun='c9d2b0', cp='4a5f48', kolong=7)
def rumah_d(): return rumah_kayu('7f6a55', rumbia(), 122, 80, 18, 42, 36, 'y', jend=(-32,), pintu=20, vert=True, cp='5a4030', kolong=5)


def rumah_e():
    g = Bgn(); D = polos('d9a79a'); g.k(-74, 74, 0, 90, 0, 6, BETON); g.k(-72, 72, 0, 88, 6, 56, D); g.k(-72.5, 72.5, -.7, 0, 6, 16, polos('8d5a52')); g.pintu(-30, 6, c='e0d6bd'); g.jendela(4, 24, w=26, tirai='7f9f8a'); g.jendela(44, 24, w=26, tirai='7f9f8a')
    g.pelana(-82, 82, -11, 98, 56, 30, seng('4f7f6a', .1), dinding=D, dx=9); g.teras(-70, 70, 24, 6, 50, 4, False, atap=seng('4f7f6a', .1)); g.k(52, 60, -20, -12, 6, 12, polos('a5502f')); g.bagian(); g.elips((56, -16, 17), (5, 4, 5), DAUN()); return g


def DAUN():
    if 'daun' not in CATKAYU: CATKAYU['daun'] = Bahan(ramp('17382a 27553a 3d7a48 63a058 97c46c'), lambda u, v, x, y, z: np.where((np.floor(u * 17).astype(int) * 3 + np.floor(v * 11).astype(int) * 5) % 4 == 0, .9, np.where((np.floor(u * 23).astype(int) + np.floor(v * 7).astype(int)) % 3 == 0, -.8, 0)))
    return CATKAYU['daun']


def surau():
    g = Bgn(); D = polos('e2e6d6'); H = seng('3f7f62'); g.k(-56, 56, 0, 92, 0, 10, BETON); g.k(-54, 54, 0, 90, 10, 58, D)
    for x in (-36, 36): g.jendela(x, 26, w=16, h=26, c='3f7f62')
    g.pintu(0, 10, w=24, h=42, c='4a7a5c'); g.limas(-68, 68, -15, 104, 58, 30, H, .18, polos('e8dcb8')); g.k(-22, 22, 24, 66, 72, 88, D); g.limas(-30, 30, 14, 76, 88, 28, H, .02, polos('e8dcb8')); g.bagian(); g.kapsul((0, 45, 116), (0, 45, 126), 1, .8, polos('e8c860'), 6); g.elips((0, 45, 121), (3, 3, 3), polos('e8c860')); g.tangga(0, -1, 10, 34, 2); return g


# ------------------------------------------------------------------ usaha dan layanan desa
def toko():
    g = Bgn(); D = kayu_cat('d8c39a'); g.k(-80, 80, 0, 84, 0, 7, BETON); g.k(-78, 78, 0, 82, 7, 60, D); g.pintu(54, 7, w=22, h=42, c='8a3a34'); g.k(-68, 30, -1.4, 0, 22, 50, GELAPB); g.k(-68, 30, -1.6, 0, 35, 36.6, KAYU_P); g.barang(-66, 29, -4, 23, 2, 4, 10); g.barang(-66, 29, -4, 37, 5, 4, 10); g.k(-72, 34, -9, 0, 7, 22, kayu_cat('9c4a3c')); g.barang(-70, 32, -9, 22, 9, 7, 5)
    g.pelana(-88, 88, -12, 92, 60, 32, seng('a04a42', .25), dinding=D, dx=9)
    for i in range(10): g.bagian(); x = -74 + i * 11; g.segi([(x, -27, 45), (x + 11, -27, 45), (x + 11, 0, 54), (x, 0, 54)], polos('c8473c' if i % 2 == 0 else 'efe7d0'), n=(0, -.4, .9)); g.segi([(x, -27, 41.5), (x + 11, -27, 41.5), (x + 11, -27, 45), (x, -27, 45)], polos('c8473c' if i % 2 == 0 else 'efe7d0'), n=(0, -1, 0))
    for x in (-73, 35): g.k(x - 1.2, x + 1.2, -26, -23.6, 0, 45, TIANG)
    g.k(40, 52, -16, -5, 0, 10, KAYU); g.k(66, 76, -15, -6, 0, 15, polos('5f8f4a')); g.papan(-19, -13, 62, 62, 12, 'TOKO SARI', '8f2f2c'); return g


def warung():
    g = Bgn(); D = kayu_cat('8a6a4c', True); g.k(-52, 52, 0, 46, 0, 4, ULIN); g.k(-50, 50, 30, 46, 4, 50, D); g.k(-50, -46, 0, 46, 4, 30, D); g.k(46, 50, 0, 46, 4, 30, D)
    for x in (-48, 48): g.k(x - 1.6, x + 1.6, 1, 4.4, 4, 50, TIANG)
    g.k(-46, 46, 4, 16, 4, 23, kayu_cat('4f8f86')); g.k(-48, 48, 2, 18, 23, 25, KAYU_P); g.barang(-40, 40, 29, 26, 4, 3, 12); g.barang(-44, -10, 8, 25, 3, 5, 8)
    for x, c in ((2, 'c8d8c8'), (9, 'e0a840'), (16, 'c8503c')): g.bagian(); g.silinder((x, 9, 25), (x, 9, 32), 2.8, polos(c), 10)
    g.bagian(); g.elips((32, 9, 29), (4.4, 4.4, 4), KROM); g.kapsul((36, 9, 29), (40, 9, 32), .8, .7, KROM, 6)
    g.pelana(-60, 60, -16, 54, 50, 20, rumbia(), sumbu='x', dinding=None); g.k(-44, 44, -22, -14, 9, 11, KAYU_P)
    for x in (-40, 0, 40): g.k(x - 1.4, x + 1.4, -20, -16, 0, 9, TIANG)
    g.papan(0, -17, 53, 50, 11, 'WARUNG', 'd9a93f', '5a2a20'); return g


def balai():
    g = Bgn(); D = polos('ece4cc'); g.k(-112, 112, -8, 104, 0, 10, BETON); g.k(-100, 100, 22, 100, 10, 66, D); g.k(-100.5, 100.5, 21.2, 22, 10, 24, polos('7a4a34')); g.pintu(0, 10, 22, w=34, h=46, c='6a3f2a')
    for x in (-78, -44, 44, 78): g.jendela(x, 30, 22, w=22, h=26, c='6a3f2a')
    for x in (-106, -64, -24, 24, 64, 106): g.bagian(); g.silinder((x, -3, 10), (x, -3, 64), 3.4, PUTIH, 12); g.k(x - 5, x + 5, -8, 2, 10, 15, polos('7a4a34'))
    g.limas(-124, 124, -20, 116, 65, 50, genteng('a04a30'), .3); g.k(-20, 20, 30, 66, 100, 110, D) if False else None; g.tangga(0, -8, 10, 46, 3); g.papan(0, -21, 68, 76, 13, 'BALAI DESA', '2f5f4a'); return g


def penyuluh():
    g = rumah_kayu('d6cfae', seng('4f8a62', .1), 116, 74, 10, 46, 26, jend=(18, 42), pintu=-26, cp='3f6a4c'); g.papan(8, -12, 57, 78, 11, 'PENYULUH', '3f6a4c'); g.k(44, 56, -14, -4, 0, 9, KAYU); g.bagian(); g.elips((50, -9, 13), (6, 5, 5), DAUN()); return g


def lapak():
    g = Bgn(); g.k(-70, 70, 0, 66, 0, 4, BETON); g.k(-68, 68, 52, 66, 4, 52, kayu_cat('8a6a4c', True)); g.k(-68, -64, 20, 66, 4, 34, kayu_cat('8a6a4c', True))
    for x in (-66, 0, 66): g.k(x - 2, x + 2, 1, 5, 4, 52, TIANG)
    g.k(8, 40, 10, 34, 4, 7, KROM); g.k(20, 28, 34, 38, 4, 40, polos('4f7f9c')); g.bagian(); g.elips((24, 33, 42), (8, 2.4, 8), PUTIH); g.elips((24, 30.6, 42), (1, 1, 5), polos('c8473c'))
    muatan_di(g, -58, -14, 12, 46, 4, 5.4, 3); g.k(48, 62, 16, 30, 4, 18, KAYU)
    g.pelana(-78, 78, -13, 74, 52, 24, seng('8f9693', .6), dinding=None); g.papan(0, -14, 54, 92, 12, 'TIMBANG SAWIT', '9a4a2a'); return g


def muatan_di(g, x0, x1, y0, y1, z, r=5, lapis=2, seed=2):
    q = Bgn(); muatan(q, 0, y1 - y0, x1 - x0, z, r, lapis, seed); g.gabung(q, None, ((x0 + x1) / 2, y0, 0))


def bengkel():
    g = Bgn(); D = seng('5f7a8c', .3); g.k(-82, 82, 0, 74, 0, 4, BETON); g.k(-80, 80, 60, 74, 4, 58, D); g.k(-80, -76, 8, 74, 4, 58, D); g.k(76, 80, 8, 74, 4, 58, D); g.k(-76, 76, 58, 60, 4, 56, GELAPB)
    for x in (-78, 0, 78): g.k(x - 2, x + 2, 1, 5, 4, 58, HITAM)
    g.k(-70, -30, 44, 56, 4, 24, KAYU); g.barang(-68, -32, 45, 24, 4, 6, 9, ('707f8c', 'c8503c', 'a2b1ba', 'd9a93f')); g.k(-66, -14, 57, 58.4, 34, 50, KAYU)
    for i in range(7): g.k(-62 + i * 7, -60 + i * 7, 56, 57, 36, 46, KROM)
    for z in (4, 9.4, 14.8): g.bagian(); g.putar([(0, 8), (1, 9.4), (4.4, 9.4), (5.2, 8)], (60, 26, z), (0, 0, 1), KARET, 16)
    g.k(22, 44, 20, 50, 4, 13, HITAM); motor_kecil(g, 26, 26); g.bagian(); g.silinder((52, 48, 4), (52, 48, 20), 6, polos('b8362c'), 14)
    g.pelana(-90, 90, -14, 82, 58, 24, seng('4f6f86', .35), dinding=None); g.papan(0, -15, 60, 84, 12, 'BENGKEL ANDI', '24456a'); return g


def motor_kecil(g, x, y): q = Bgn(); motor_b(q, 0); g.gabung(q, rz(.9), (x, y, 4))


def pembibitan():
    g = Bgn(); net = Bahan([mix(c, (40, 70, 50), .3) for c in kain('4f8f6a')], lambda u, v, x, y, z: np.where((np.floor(u).astype(int) + np.floor(v).astype(int)) % 2 == 0, .5, -.7), .1)
    for x in (-88, -44, 0, 44, 88):
        for y in (3, 70): g.k(x - 1.6, x + 1.6, y - 1.6, y + 1.6, 0, 54, TIANG)
    b = bahan(ORANG['petani'])
    for r, y in enumerate((10, 26, 42, 58)):
        g.k(-84, 84, y - 5, y + 5, 0, 3, KAYU_P)
        for i in range(11):
            x = -78 + i * 15.4; g.bagian(); g.silinder((x, y, 3), (x, y, 9), 3.6, HITAM, 8)
            for a, l in ((-.8, 9), (-.2, 12), (.35, 11), (.9, 9)): g.kapsul((x, y, 9), (x + math.sin(a) * l * .8, y - .6, 9 + math.cos(a) * l), .85, .4, b['pelepah'], 5)
    g.bagian(); g.segi([(-94, -4, 52), (94, -4, 52), (94, 38, 64), (-94, 38, 64)], net, [(0, 0), (188, 0), (188, 44), (0, 44)], (0, -.27, .96)); g.segi([(-94, 78, 52), (94, 78, 52), (94, 38, 64), (-94, 38, 64)], net, None, (0, .27, .96)); g.papan(0, -5, 44, 92, 12, 'PEMBIBITAN', '3f6a3c'); return g


def kantor_kab():
    g = Bgn(); D = polos('efece0'); bs = polos('6f8a8c'); g.k(-140, 140, -4, 116, 0, 12, BETON); g.k(-132, 132, 20, 112, 12, 96, D); g.k(-132.6, 132.6, 19, 20, 12, 28, bs); g.k(-133, 133, 18.6, 20, 54, 58, bs); g.pintu(0, 12, 20, w=38, h=36, c='4a3a34')
    for x in (-112, -86, -60, 60, 86, 112):
        for z in (30, 66): g.jendela(x, z, 20, w=18, h=20, c='dfe2da')
    for x in (-22, 0, 22): g.jendela(x, 66, 20, w=16, h=20, c='dfe2da')
    g.limas(-146, 146, 4, 126, 96, 44, genteng('4f5f6a'), .5)
    for x in (-34, -12, 12, 34): g.bagian(); g.silinder((x, -14, 12), (x, -14, 58), 3.6, PUTIH, 12)
    g.k(-40, 40, -20, 0, 0, 12, BETON); g.k(-42, 42, -20, 20, 58, 63, PUTIH); g.pelana(-46, 46, -23, 24, 63, 20, genteng('4f5f6a'), sumbu='y', dinding=D, dx=5); g.tangga(0, -20, 12, 60, 3); g.papan(0, -23, 48, 76, 9, 'KANTOR KABUPATEN', '24384a') if False else g.papan(0, -21, 50, 66, 9, 'KABUPATEN', '24384a'); return g


def spbu():
    g = Bgn(); g.k(-150, 150, 0, 84, 0, 3, BETON); D = polos('e8e4d8'); g.k(64, 144, 40, 84, 3, 50, D); g.pintu(84, 3, 40, w=20, h=38, c='4f7f9c'); g.jendela(118, 18, 40, w=32, h=20, c='dfe2da'); g.k(60, 148, 34, 88, 50, 57, polos('c0392f'))
    for x in (-112, -28): g.k(x - 5, x + 5, 34, 44, 3, 68, PUTIH)
    for x in (-112, -70, -28):
        g.k(x - 14, x + 14, 26, 50, 3, 7, SEMEN)
        if x != -200: g.k(x - 8 + 0, x + 8, 20, 32, 7, 36, polos('c0392f')); g.k(x - 6, x + 6, 19, 20, 22, 32, Bahan(ramp('0f1a1a 1c2f2c 3a6a52 7fc48a d6f6c8'), lambda u, v, a, b, c: np.where(np.mod(v, 3) < 1, -2, .6), datar=True)); g.bagian(); g.kapsul((x + 8, 24, 28), (x + 12, 22, 14), .9, .9, HITAM, 6); g.kapsul((x + 12, 22, 14), (x + 9, 20, 22), .9, .9, HITAM, 6)
    A = polos('c0392f'); g.bagian(); g.kotak((-70, 36, 74), (128, 84, 14), PUTIH, sisi=A, atas=Bahan(PUTIH.ramp, papan(14), .1)); g.k(-134.6, -5.4, -7, -6, 67, 81, A); g.k(-134.8, -5.2, -7.4, -6, 67, 69, PUTIH); g.tulis.append((-70, -7.6, 75, 'BBM SOTEK', rgb('fff4dc'))); g.k(-90, -50, 20, 52, 81, 82, A); return g


def pasar_los():
    g = Bgn(); g.k(-130, 130, 0, 92, 0, 5, BETON)
    for x in (-126, -84, -42, 0, 42, 84, 126):
        for y in (4, 88): g.k(x - 2, x + 2, y - 2, y + 2, 5, 56, polos('6f8a6c'))
    rn = random.Random(4)
    for r, y in enumerate((12, 48)):
        for i in range(6):
            x = -105 + i * 42; g.k(x - 17, x + 17, y, y + 18, 5, 17, KAYU); 
            for q in range(6):
                c = rn.choice(('c8503c', 'e0a840', '6f9f48', 'd9742f', '8f5f9c', 'c9d29a', '4f8f4a')); xx = x - 13 + (q % 3) * 13; yy = y + 5 + (q // 3) * 9; g.bagian(); g.kotak((xx, yy, 18), (10, 7.6, 2.6), ANYAM)
                for w in range(4): g.elips((xx - 2.6 + (w % 2) * 5, yy - 1.6 + (w // 2) * 3.4, 20.4), (2.5, 2.3, 2.1), polos(c), seg=8, m=6)
    g.pelana(-140, 140, -12, 104, 56, 32, seng('a8573f', .35), dinding=kayu_cat('d8c39a'), dx=9); g.papan(0, -13, 59, 92, 12, 'PASAR KABUPATEN', '2f5f4a'); return g


def kios(i):
    g = Bgn(); c = ('c8473c', '3f7f62', 'd9a93f')[i]; g.k(-34, 34, 10, 36, 0, 18, KAYU); rn = random.Random(i + 7)
    for q in range(10):
        x = -27 + (q % 5) * 13.5; y = 15 + (q // 5) * 13; k = (('c8503c', 'd9742f', '9f2f3c'), ('6f9f48', 'c9d29a', '4f8f4a'), ('e0a840', 'd9c9a0', '8f5f3c'))[i][q % 3]; g.bagian(); g.kotak((x, y, 19), (11.4, 11, 3), ANYAM)
        for w in range(5): g.elips((x - 3 + (w % 3) * 3, y - 2.4 + (w // 3) * 4.6, 21.8), (2.6, 2.4, 2.3), polos(k), seg=8, m=6)
    for x in (-33, 33):
        for y in (8, 38): g.k(x - 1.3, x + 1.3, y - 1.3, y + 1.3, 0, 48 + (6 if y > 20 else 0), TIANG)
    for k in range(8): x = -40 + k * 10; g.bagian(); g.segi([(x, -4, 45), (x + 10, -4, 45), (x + 10, 44, 57), (x, 44, 57)], polos(c if k % 2 == 0 else 'efe7d0'), n=(0, -.3, .95)); g.segi([(x, -4, 41.4), (x + 10, -4, 41.4), (x + 10, -4, 45), (x, -4, 45)], polos(c if k % 2 == 0 else 'efe7d0'), n=(0, -1, 0))
    return g


def gudang_pelabuhan():
    g = Bgn(); D = seng('b06a4a', .4); g.k(-116, 116, 0, 96, 0, 6, BETON); g.k(-114, 114, 0, 94, 6, 70, D)
    for x in (-60, 34): g.k(x - 26, x + 26, -2, 0, 6, 52, seng('4f6f86')); g.k(x - 28, x + 28, -2.6, 0, 52, 55, HITAM)
    g.jendela(90, 30, w=22, h=18); g.pelana(-124, 124, -10, 104, 70, 34, seng('7f8f92', .5), dinding=D, dx=9); g.papan(-12, -11, 74, 88, 12, 'PELABUHAN', '24456a'); return g


def barak():
    g = Bgn(); D = kayu_cat('a9b38c'); g.kolong(-128, 128, 0, 66, 9, 9); g.k(-126, 126, 0, 64, 12, 54, D)
    for i in range(4): x = -96 + i * 63; g.pintu(x - 12, 12, w=18, h=36, c=('5f7f9c', 'a5603c', '6f8f5a', '8a5a7c')[i]); g.jendela(x + 14, 26, w=18, h=18); g.tangga(x - 12, -22, 12, 18, 2)
    g.pelana(-136, 136, -9, 74, 54, 24, seng('8f9693', .7), dinding=D, dx=8); g.teras(-128, 128, 22, 12, 48, 9, False, atap=seng('8f9693', .6), c='7a5a42', tur=6); return g


def pos_hutan():
    g = rumah_kayu('6d7f56', sirap('5f5044'), 100, 70, 14, 44, 32, 'y', jend=(24,), pintu=-20, cp='4a3a2c'); g.papan(0, -13, 60, 58, 11, 'POS HUTAN', '2f4a34'); return g


def menara():
    g = Bgn()
    for x in (-1, 1):
        for y in (-1, 1): g.bagian(); g.kapsul((x * 22, 20 + y * 18, 0), (x * 14, 20 + y * 12, 120), 2.2, 1.8, TIANG, 8)
    for z, s in ((30, 20), (62, 18), (94, 16)):
        for y in (-1, 1): g.bagian(); g.kapsul((-s, 20 + y * s * .8, z), (s, 20 + y * s * .8, z), 1.1, 1.1, TIANG, 6); g.kapsul((-s, 20 + y * s * .8, z), (s - 2, 20 + y * (s - 2) * .8, z + 32 if z < 90 else z + 24), 1, 1, TIANG, 6)
    g.k(-22, 22, 0, 40, 118, 122, ULIN); g.k(-20, 20, 4, 38, 122, 136, kayu_cat('6d7f56'))
    for x in (-19, 19): g.k(x - 1.2, x + 1.2, 3, 6, 136, 158, TIANG); g.k(x - 1.2, x + 1.2, 35, 38, 136, 158, TIANG)
    g.limas(-28, 28, -4, 46, 158, 20, seng('a04a42', .2), .1)
    for i in range(12): g.k(-5, 5, -1.4 + i * .9, .2 + i * .9, 4 + i * 9.6, 5.6 + i * 9.6, KAYU_P)
    for x in (-5, 5): g.bagian(); g.kapsul((x, -2, 0), (x, 9, 118), .9, .9, TIANG, 6)
    return g


def pabrik():
    g = Bgn(); D = seng('8fa0a0', .35); H = seng('3f7f62', .15); g.k(-190, 200, 0, 130, 0, 6, BETON)
    g.k(-180, -20, 10, 124, 6, 96, D); g.k(-20, 84, 20, 124, 6, 74, seng('b8b09a', .3)); 
    for x in (-150, -100, -50): g.k(x - 18, x + 18, 8.6, 10, 60, 78, JENDELA)
    g.k(-130, -84, 8, 10, 6, 52, GELAPB); g.k(-134, -80, 7, 9, 52, 56, polos('d9a93f')); g.pelana(-190, -10, 0, 134, 96, 36, H, dinding=D, dx=9); g.pelana(-22, 92, 12, 132, 74, 26, seng('a5603c', .3), dinding=None)
    for x in (4, 34, 64): g.jendela(x, 34, 20, w=18, h=20)
    for x, h in ((-150, 214), (-122, 190)):
        g.bagian(); g.silinder((x, 96, 100), (x, 96, h), 7.5, Bahan(kain('a9aeb0'), papan(9)), 16); g.putar([(0, 8.4), (6, 8.4)], (x, 96, h - 14), (0, 0, 1), polos('c0392f'), 16); g.putar([(0, 8.4), (6, 8.4)], (x, 96, h - 34), (0, 0, 1), polos('c0392f'), 16); g.asap.append((x, 96, h))
    for x, r, h in ((118, 22, 78), (168, 22, 78)): g.bagian(); g.silinder((x, 60, 6), (x, 60, h), r, Bahan(kain('d5d8cf'), papan(12)), 24); g.putar([(0, r), (7, r * .55), (9, 1)], (x, 60, h), (0, 0, 1), polos('d5d8cf'), 24); g.bagian(); g.kapsul((x - r + 2, 40, 6), (x - r + 2, 40, h), .8, .8, HITAM, 6)
    g.bagian(); g.kapsul((118, 60, 50), (168, 60, 50), 2, 2, polos('d9a93f'), 8); g.kapsul((84, 50, 44), (118, 60, 44), 2, 2, polos('d9a93f'), 8)
    for i in range(4): x = 30 + i * 0; 
    g.bagian(); g.kotak((62, 6, 58), (110, 10, 7), polos('c98a3a'), ry(.42)); g.kotak((62, .6, 58), (110, 1, 3), HITAM, ry(.42))
    for x in (24, 60, 96): g.k(x - 1.6, x + 1.6, 4, 8, 6, 78 - (x - 24) * .42, TIANG)
    g.k(98, 134, -4, 22, 6, 22, BETON); muatan_di(g, 100, 132, 0, 20, 20, 5, 2); g.papan(-107, 0, 84, 118, 14, 'BORNEO LESTARI', '2f5f4a'); return g


def rumah_walet():
    g = Bgn(); D = polos('b9b3a2', 0); g.k(-46, 46, 0, 70, 0, 4, BETON); g.k(-44, 44, 0, 68, 4, 128, Bahan(kain('a9a69a'), lambda u, v, x, y, z: np.where(np.sin(u * .9) * np.sin(u * .37 + 1) > .62 - np.mod(v, 31) * .012, -.7, 0) + np.where(np.mod(v, 31) < 1.2, -1.2, 0), .1))
    for z in (44, 76, 104):
        for x in (-30, -15, 0, 15, 30): g.k(x - 1.8, x + 1.8, -1, 0, z, z + 3.6, GELAPB)
    g.pintu(20, 4, w=18, h=36, c='5a6a70'); g.k(-50, 50, -6, 74, 128, 133, SEMEN); g.k(-20, 20, 20, 50, 133, 150, polos('a9a69a')); g.k(-10, 6, 19, 20, 138, 146, GELAPB); return g


# ------------------------------------------------------------------ fasilitas pemain
def gudang():
    g = Bgn(); D = kayu_cat('a5603c', True, 6); g.k(-62, 62, 0, 72, 0, 5, BETON); g.k(-60, 60, 0, 70, 5, 56, D); g.k(-22, 22, -2, 0, 5, 44, kayu_cat('8a4a30', True, 6)); 
    for s in (-1, 1): g.bagian(); g.kapsul((s * 20, -2.6, 7), (s * 2, -2.6, 42), 1, 1, polos('e0d6bd'), 6); g.kapsul((s * 2, -2.6, 7), (s * 20, -2.6, 42), 1, 1, polos('e0d6bd'), 6)
    g.pelana(-69, 69, -9, 78, 56, 30, seng('8f9693', .4), dinding=D, dx=8); g.k(34, 52, -12, -2, 0, 12, KAYU); g.jendela(-42, 28, w=16, h=14); return g


def timbang():
    g = Bgn(); g.k(-56, 56, -14, 34, 0, 3, BETON); g.k(-52, 24, -10, 28, 3, 6, Bahan(kain('707f8c'), papan(6))); g.k(30, 56, 4, 36, 3, 46, polos('e0dcc8')); g.jendela(43, 20, 4, w=16, h=16); g.pelana(24, 62, -4, 42, 46, 14, H1(), dinding=None)
    for x in (-52, 24): g.k(x - 1.4, x + 1.4, 26, 29, 3, 44, HITAM)
    g.papan(-14, 27, 34, 62, 11, 'TIMBANGAN', '24456a'); return g


def H1(): return seng('3f7f62', .1)


def garasi():
    g = Bgn(); g.k(-70, 70, 0, 72, 0, 4, BETON); g.k(-68, 68, 62, 72, 4, 52, seng('8fa0a0', .3)); g.k(-68, -64, 6, 72, 4, 52, seng('8fa0a0', .3)); g.k(64, 68, 6, 72, 4, 52, seng('8fa0a0', .3)); g.k(-64, 64, 60, 62, 4, 50, GELAPB)
    for x in (-66, 0, 66): g.k(x - 2, x + 2, 1, 5, 4, 52, HITAM)
    for z in (4, 9.4): g.bagian(); g.putar([(0, 7), (1, 8.4), (4.4, 8.4), (5.2, 7)], (52, 44, z), (0, 0, 1), KARET, 16)
    g.k(-60, -30, 46, 58, 4, 22, KAYU); g.barang(-58, -32, 47, 22, 4, 6, 8, ('707f8c', 'c8503c', 'a2b1ba')); g.pelana(-76, 76, -12, 80, 52, 22, seng('b0563f', .2), dinding=None); return g


def kantor():
    g = Bgn(); D = polos('e6e0cc'); g.k(-68, 68, 0, 78, 0, 8, BETON); g.k(-66, 66, 0, 76, 8, 58, D); g.k(-66.6, 66.6, -.8, 0, 8, 20, polos('3f6a8c')); g.pintu(0, 8, w=24, h=40, c='3a5068'); 
    for x in (-42, 42): g.jendela(x, 27, w=28, h=20, c='dfe2da')
    g.limas(-76, 76, -13, 88, 58, 32, seng('3f6a8c'), .4); g.tangga(0, -1, 8, 32, 2); g.papan(0, -14, 60, 56, 11, 'KANTOR', '24384a'); return g


def mess():
    g = Bgn(); D = kayu_cat('a08aa8'); g.kolong(-74, 74, 0, 60, 9, 6); g.k(-72, 72, 0, 58, 12, 52, D)
    for i in range(3): x = -48 + i * 48; g.pintu(x - 10, 12, w=17, h=35, c=('6a4530', '5f7f9c', '6f8f5a')[i]); g.jendela(x + 12, 25, w=15, h=17)
    g.pelana(-81, 81, -9, 66, 52, 24, seng('8f9693', .3), dinding=D, dx=8); g.tangga(-10, -2, 12, 120, 2); return g


def pabrik_mini():
    g = Bgn(); D = seng('9aa79f', .2); g.k(-76, 80, 0, 80, 0, 5, BETON); g.k(-72, 26, 4, 78, 5, 66, D); g.k(-46, -10, 2.6, 4, 5, 44, GELAPB); g.pelana(-80, 34, -6, 84, 66, 26, seng('a5603c', .2), dinding=D, dx=8); g.jendela(8, 30, 4, w=18, h=18)
    g.bagian(); g.silinder((-56, 60, 70), (-56, 60, 138), 5, Bahan(kain('a9aeb0'), papan(9)), 14); g.asap.append((-56, 60, 138)); g.bagian(); g.silinder((54, 42, 5), (54, 42, 60), 17, Bahan(kain('d5d8cf'), papan(11)), 22); g.putar([(0, 17), (5, 9), (7, 1)], (54, 42, 60), (0, 0, 1), polos('d5d8cf'), 22); muatan_di(g, 28, 70, 2, 20, 5, 4.6, 2); return g


def papan_lot(): g = Bgn(); g.papan(0, 0, 17, 34, 15, 'LAHAN', 'b98d5c', '3a2418', tiang=True); return g


def peron():
    """Pelataran muat TBS (tempat pengumpulan hasil)."""
    g = Bgn(); g.k(-60, 60, 0, 44, 0, 12, BETON); g.k(-60, -56, 0, 44, 12, 22, SEMEN); g.k(56, 60, 0, 44, 12, 22, SEMEN); g.k(-60, 60, 40, 44, 12, 22, SEMEN); muatan_di(g, -50, 50, 6, 40, 12, 5.6, 3, 5); g.papan(0, 44, 30, 60, 11, 'MUAT TBS', '9a4a2a', tiang=False); g.k(-26, -23, 44, 47, 0, 30, TIANG); g.k(23, 26, 44, 47, 0, 30, TIANG); return g


def gapura():
    g = Bgn()
    for s in (-1, 1): g.k(s * 66 - 7, s * 66 + 7, -7, 7, 0, 70, polos('d8c39a')); g.k(s * 66 - 9, s * 66 + 9, -9, 9, 0, 14, polos('7a4a34')); g.k(s * 66 - 9, s * 66 + 9, -9, 9, 66, 72, polos('a04a30'))
    g.k(-78, 78, -4, 4, 72, 88, polos('3f6a4c')); g.pelana(-86, 86, -12, 12, 88, 14, genteng('a04a30'), sumbu='x'); g.tulis.append((0, -5, 80, 'DESA SOTEK', rgb('f6e6b0'))); return g


BANGUNAN = dict(rumah1=rumah1, rumah2=rumah2, rumah3=rumah3, rumah_a=rumah_a, rumah_b=rumah_b, rumah_c=rumah_c, rumah_d=rumah_d, rumah_e=rumah_e, surau=surau, toko=toko, warung=warung, balai=balai, pos_penyuluh=penyuluh, lapak=lapak, bengkel=bengkel, pembibitan=pembibitan,
                kantor_kab=kantor_kab, spbu=spbu, pasar_los=pasar_los, kios0=lambda: kios(0), kios1=lambda: kios(1), kios2=lambda: kios(2), gudang_pelabuhan=gudang_pelabuhan, barak=barak, pos_hutan=pos_hutan, menara=menara, pabrik=pabrik, rumah_walet=rumah_walet, gudang=gudang, timbang=timbang, garasi=garasi, kantor=kantor, mess=mess, pabrik_mini=pabrik_mini, papan_lot=papan_lot, peron=peron, gapura=gapura)


FONT.update(M='1000111011101011000110001', N='10011101101110011001', W='1000110001101011101110001')


def tulis(cv, x, y, teks, c):
    g = [FONT.get(ch, FONT[' ']) for ch in teks]; w = sum(len(q) // 5 + 1 for q in g) - 1; x0 = int(round(x - w / 2)); y0 = int(round(y - 2.5))
    for q in g:
        n = len(q) // 5
        for k, b in enumerate(q):
            if b == '1': cv.px(x0 + k % n, y0 + k // n, c)
        x0 += n + 1


def bangunan(nama):
    """Kembali (gambar, letak asal, gambar jendela menyala, [cerobong])."""
    g = BANGUNAN[nama](); T = np.concatenate(g.t).reshape(-1, 8)[:, :3]; hw = int(max(abs(T[:, 0]).max() + 8, 30)); up = int((T[:, 2] * CP + T[:, 1] * SP).max() + 8); dn = int(-(T[:, 2] * CP + T[:, 1] * SP).min() + 8)
    h = rupa(g, hw * 2, up + dn, hw, up, 0., tajam=2.0); cv = h.cv
    # karat pada seng: bercak berukuran wajar, bukan titik acak
    for i, b in enumerate(g.bahan):
        kr = getattr(b, 'karat', None)
        if kr and kr[1] > 0:
            A = cv.arr(); ys, xs = np.mgrid[0:cv.h, 0:cv.w]; n = vnoise(cv.w + 32, cv.h + 32, 16, sum(map(ord, nama)))[:cv.h, :cv.w] * .6 + vnoise(cv.w + 32, cv.h + 32, 4, 5)[:cv.h, :cv.w] * .4
            m = (h.I == i) & (n > .86 - kr[1] * .34)
            for a, c in zip(b.ramp, kr[0]): A[m & (A[..., :3] == np.array(a, np.uint8)).all(-1), :3] = c
            cv.setarr(A)
    for x, y, z, t, c in g.tulis: px_, py_, _ = h.titik((x, y, z)); tulis(cv, px_, py_, t, c)
    # jendela menyala di malam hari
    J = [i for i, b in enumerate(g.bahan) if b is JENDELA]; N = Cv(cv.w, cv.h); m = np.isin(h.I, J)
    if m.any():
        A = N.arr(); L = cv.arr()[..., :3].astype(int).sum(-1); A[m] = (*rgb('f7c566'), 255); A[m & (L > 420)] = (*rgb('fff0b8'), 255); A[m & (L < 190)] = (*rgb('d9913f'), 255); N.setarr(A)
    return cv, (hw, up), (N if m.any() else None), [(h.titik(a)[0] - hw, h.titik(a)[1] - up) for a in g.asap]
