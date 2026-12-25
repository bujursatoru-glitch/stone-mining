"""Bangunan perluasan dunia: sekolah, layanan umum, kota, perkebunan besar, tambang, dan kampung nelayan.

Semua bangunan rekaan. Sekolah, dapur, dan koperasi di sini bukan replika bangunan sebenarnya.
"""
from bangunan import *
from bangunan import _bising

FONT.update({'0': '111101101101111', '1': '010110010010111', '2': '110001010100111', '3': '110001010001110', '4': '101101111001001', '5': '111100110001110', '6': '011100111101111', '7': '111001010010010', '8': '111101111101111', '9': '111101111001110', 'X': '101101010101101', 'Q': '010101101111011', '.': '000000000000010'})
KACAB = Bahan(ramp('1d3846 2c5566 45788a 74a6b2 bfe0e2'), kaca, -.1); ROLL = seng('9aa3a5')


def datar(g, x0, x1, y0, y1, z, c='b9b7a8', t=5, dalam='6f7270'):
    """Atap datar berpagar tembok."""
    b = polos(c); g.k(x0 + 1, x1 - 1, y0 + 1, y1 - 1, z - 1, z + 1.2, polos(dalam)); g.k(x0, x1, y1 - 3, y1, z, z + t, b); g.k(x0, x0 + 3, y0, y1, z, z + t, b); g.k(x1 - 3, x1, y0, y1, z, z + t, b); g.k(x0, x1, y0, y0 + 3, z, z + t, b)


def ac(g, x, z, y=0): g.k(x - 5, x + 5, y - 5, y, z, z + 7, polos('dfe0da')); g.k(x - 3, x + 1.6, y - 5.6, y - 5, z + 1.4, z + 5.6, HITAM)


def salib(g, x, z, y, r=6, latar='2f7a4c'):
    g.k(x - r, x + r, y - 1, y, z - r, z + r, polos(latar)); g.k(x - r * .2, x + r * .2, y - 1.8, y - 1, z - r * .62, z + r * .62, PUTIH); g.k(x - r * .62, x + r * .62, y - 1.8, y - 1, z - r * .2, z + r * .2, PUTIH)


def jendela_deret(g, xs, z, y=0, w=18, h=18, c='e8e4d4', tirai=None):
    for x in xs: g.jendela(x, z, y, w=w, h=h, c=c, tirai=tirai)


def pot(g, x, y, z=0, c='a5502f'): g.k(x - 4, x + 4, y - 3.4, y + 3.4, z, z + 6, polos(c)); g.bagian(); g.elips((x, y, z + 10), (5.6, 4.6, 5.4), DAUN())


def kanopi(g, x0, x1, dp, z, c, tiang=2, y=0, tb=4):
    g.k(x0, x1, y - dp, y, z, z + tb, polos(c))
    for i in range(tiang): x = x0 + 4 + (x1 - x0 - 8) * i / max(1, tiang - 1); g.k(x - 1.6, x + 1.6, y - dp + 2, y - dp + 5, 0, z, PUTIH)


def awning(g, x0, x1, z, c1, c2='efe7d0', dp=16, y=0, n=9):
    w = (x1 - x0) / n
    for i in range(n):
        b = polos(c1 if i % 2 == 0 else c2); x = x0 + i * w; g.bagian(); g.segi([(x, y - dp, z - 7), (x + w, y - dp, z - 7), (x + w, y, z), (x, y, z)], b, n=(0, -.4, .9)); g.segi([(x, y - dp, z - 10), (x + w, y - dp, z - 10), (x + w, y - dp, z - 7), (x, y - dp, z - 7)], b, n=(0, -1, 0))


# ------------------------------------------------------------------ sekolah
def kelas(n, c, lis, lantai=1, atap='a5502f', u=88):
    """Deret ruang kelas dengan selasar. n ruang per lantai."""
    g = Bgn(); a, b = -n * u / 2, n * u / 2; D = polos(c); L = polos(lis); H = 46
    g.k(a - 3, b + 3, -22, 78, 0, 7, BETON)
    for q in range(lantai):
        z = 7 + q * H; g.k(a, b, 0, 76, z, z + H, D); g.k(a - .5, b + .5, -.8, 0, z, z + 13, L); g.k(a, b, -.6, 0, z + H - 5, z + H - 3, L)
        for i in range(n):
            x = a + u * (i + .5); g.pintu(x - 28, z, w=17, h=33, c=('6a4530', '4f6f86')[q % 2]); g.jendela(x - 1, z + 14, w=20, h=17, c='efeade'); g.jendela(x + 27, z + 14, w=20, h=17, c='efeade')
        if q: g.k(a - 2, b + 2, -20, 0, z - 4, z, SEMEN); g.k(a, b, -20, -18.4, z + 13, z + 15, L); [g.k(x, x + 1.6, -19.8, -18.6, z, z + 13, L) for x in np.arange(a + 4, b - 4, 9)]
        for i in range(n + 1): x = a + u * i + (3 if i == 0 else (-3 if i == n else 0)); g.k(x - 2, x + 2, -20, -16, z, z + H - 2, PUTIH)
    z = 7 + lantai * H; g.pelana(a - 9, b + 9, -28, 86, z, 34, genteng(atap), dinding=D, dx=9); return g


def guru(c, lis, atap='a5502f', teks='RUANG GURU'):
    g = Bgn(); D = polos(c); g.k(-72, 72, 0, 74, 0, 7, BETON); g.k(-70, 70, 0, 72, 7, 54, D); g.k(-70.5, 70.5, -.8, 0, 7, 20, polos(lis)); g.pintu(0, 7, w=22, h=38, c='5a3826'); jendela_deret(g, (-46, -24, 24, 46), 24, w=17, h=19); g.limas(-79, 79, -13, 84, 54, 32, genteng(atap), .4); g.k(-20, 20, -16, 0, 0, 7, BETON); g.papan(0, -13, 56, 52, 10, teks, lis); return g


def kantin():
    g = Bgn(); D = kayu_cat('d9c79a'); g.k(-60, 60, 0, 50, 0, 5, BETON); g.k(-58, 58, 32, 48, 5, 48, D); g.k(-58, -54, 0, 48, 5, 28, D); g.k(54, 58, 0, 48, 5, 28, D)
    for x in (-56, 0, 56): g.k(x - 1.6, x + 1.6, 0, 3.4, 5, 48, TIANG)
    g.k(-52, 52, 3, 14, 5, 23, kayu_cat('d07a3f')); g.k(-54, 54, 1, 16, 23, 25, KAYU_P); g.barang(-48, 48, 31, 26, 9, 3, 12); g.barang(-50, -16, 6, 25, 11, 5, 8); g.barang(14, 50, 6, 25, 12, 5, 8); g.pelana(-66, 66, -14, 56, 48, 18, seng('c0563f', .1)); g.papan(0, -15, 50, 46, 10, 'KANTIN', 'd9a93f', '5a2a20'); return g


def gerbang(teks, c, w=132):
    g = Bgn(); b = polos(c); h = w / 2
    for s in (-1, 1): g.k(s * h - 7, s * h + 7, -6, 6, 0, 50, PUTIH); g.k(s * h - 8, s * h + 8, -7, 7, 0, 10, b); g.k(s * h - 9, s * h + 9, -8, 8, 50, 54, b)
    g.k(-h - 8, h + 8, -4, 4, 56, 72, b); g.k(-h - 10, h + 10, -5, 5, 72, 75, PUTIH); g.k(-h - 10, h + 10, -5, 5, 54, 57, PUTIH); g.tulis.append((0, -5, 64.5, teks, rgb('fff4d8'))); return g


# ------------------------------------------------------------------ layanan umum
def puskesmas():
    g = Bgn(); D = polos('eef0e4'); H = seng('3f8f6a'); g.k(-108, 108, 0, 92, 0, 7, BETON); g.k(-106, 106, 0, 90, 7, 58, D); g.k(-106.5, 106.5, -.8, 0, 7, 19, polos('3f8f6a')); g.pintu(0, 7, w=30, h=40, c='4f8f86')
    jendela_deret(g, (-86, -60, -34, 34, 60, 86), 25, w=17, h=20, tirai='a9d2c4'); g.limas(-117, 117, -13, 102, 58, 36, H, .45, polos('eef0e4')); kanopi(g, -30, 30, 28, 46, '3f8f6a'); g.k(-34, 34, -30, 0, 0, 3, SEMEN); salib(g, 0, 68, -29, 8); g.papan(-64, -14, 60, 60, 11, 'PUSKESMAS', '2f7a4c'); pot(g, -40, -6); pot(g, 40, -6); return g


def rumah_sakit():
    g = Bgn(); D = polos('f0efe4'); a = polos('4f9a8c'); g.k(-164, 164, 0, 110, 0, 6, BETON); g.k(-160, 160, 0, 106, 6, 132, D)
    for z in (6, 48, 90): g.k(-160.6, 160.6, -.8, 0, z, z + 5, a)
    for z in (22, 64, 106):
        for x in (-140, -112, -84, 84, 112, 140): g.jendela(x, z, w=20, h=18, tirai='bfe0d6')
    for z in (64, 106): jendela_deret(g, (-44, -16, 16, 44), z, w=20, h=18, tirai='bfe0d6')
    g.k(-60, 60, -3, 0, 6, 44, KACAB); g.k(-1, 1, -3.6, -3, 6, 44, PUTIH); [g.k(x - 1, x + 1, -3.6, -3, 6, 44, PUTIH) for x in (-60, -30, 30, 60)]; kanopi(g, -66, 66, 34, 46, '4f9a8c', 4, 0, 6); g.k(-70, 70, -36, 0, 0, 4, SEMEN); datar(g, -164, 164, -3, 110, 132, 'e4e4d8'); g.tandon(120, 70, 132, '4f8fb0'); g.k(-50, 50, 40, 90, 132, 152, D); jendela_deret(g, (-30, 0, 30), 137, 40, 16, 9)
    salib(g, 0, 124, -1, 10); g.papan(0, -35, 47, 74, 11, 'RUMAH SAKIT', '2f7a6c'); ac(g, -98, 84); ac(g, 98, 40); return g


def kopdes():
    g = Bgn(); D = polos('f2ede0'); M = polos('c5342e'); g.k(-122, 122, 0, 92, 0, 7, BETON); g.k(-120, 120, 0, 90, 7, 60, D); g.k(-120.5, 120.5, -.8, 0, 7, 18, M)
    g.k(-108, -8, -1.4, 0, 20, 48, KACAB); [g.k(x - 1, x + 1, -2, -1.4, 20, 48, PUTIH) for x in (-108, -75, -41, -8)]; g.barang(-104, -44, -2.6, 20, 6, 2, 9); g.barang(-38, -11, -2.6, 20, 8, 2, 9); g.pintu(16, 7, w=24, h=40, c='c5342e'); g.jendela(58, 26, w=22, h=20, c='c5342e'); g.jendela(94, 26, w=22, h=20, c='c5342e')
    awning(g, -112, -4, 57, 'c5342e', 'f6f1e6', 18, 0, 11); g.pelana(-130, 130, -14, 102, 60, 36, genteng('a8402f'), dinding=D, dx=9); g.pelana(-4, 128, -22, 46, 60, 30, genteng('a8402f'), sumbu='y', dinding=D, dx=6); g.papan(62, -17, 62, 86, 11, 'KOPDES MERAH PUTIH', 'c5342e', 'ffffff'); g.k(40, 84, -8, 0, 0, 7, BETON); pot(g, 40, -8); return g


def gudang_kopdes():
    g = Bgn(); D = seng('d8d2c0', .1); g.k(-66, 66, 0, 78, 0, 5, BETON); g.k(-64, 64, 0, 76, 5, 60, D); g.k(-30, 30, -2, 0, 5, 46, ROLL); g.k(-33, 33, -2.6, 0, 46, 49, polos('c5342e')); g.pelana(-72, 72, -9, 84, 60, 28, seng('b8453a', .1), dinding=D, dx=8); g.papan(0, -10, 64, 60, 10, 'GUDANG', 'c5342e', 'ffffff'); g.k(42, 58, -14, -2, 0, 12, KAYU); return g


def dapur_mbg():
    g = Bgn(); D = polos('eef1ee'); B_ = polos('3f7fae'); g.k(-122, 122, 0, 96, 0, 7, BETON); g.k(-120, 120, 0, 94, 7, 62, D); g.k(-120.5, 120.5, -.8, 0, 7, 20, B_); g.k(-120.5, 120.5, -.8, 0, 56, 59, B_)
    g.pintu(-92, 7, w=22, h=40, c='4f8fb0'); g.k(-68, 4, -1.4, 0, 26, 48, KACAB); [g.k(x - 1, x + 1, -2, -1.4, 26, 48, PUTIH) for x in (-68, -44, -20, 4)]; g.k(-72, 8, -10, 0, 22, 25, KROM); g.barang(-66, 2, -9, 25, 14, 6, 5, ('dfe6e6', 'c9d4d8', 'e8c860', '7fb06a'))
    g.k(34, 100, -2, 0, 7, 48, GELAPB); g.k(34, 100, -2.4, 0, 40, 48, ROLL); g.k(30, 104, -14, 0, 0, 7, SEMEN); g.barang(40, 62, -6, 7, 15, 6, 12, ('dfe6e6', '4f8fb0', 'e8c860')); datar(g, -124, 124, -4, 98, 62, 'dfe6e4')
    for x in (-60, -30): g.bagian(); g.silinder((x, 60, 62), (x, 60, 92), 5, KROM, 14); g.putar([(0, 7.6), (4, 1)], (x, 60, 94), (0, 0, 1), KROM, 14); g.asap.append((x, 60, 98))
    g.k(10, 60, 40, 74, 62, 74, polos('c9d4d8')); g.tandon(94, 66, 62, 'd8843a'); g.papan(-20, -5, 66, 62, 13, 'DAPUR MBG', '2f6a94', 'ffffff'); return g


def masjid():
    g = Bgn(); D = polos('f0eedd'); H = polos('2f7f62'); K = polos('e8c860'); g.k(-134, 134, -8, 122, 0, 9, BETON); g.k(-112, 112, 10, 118, 9, 70, D); g.k(-112.5, 112.5, 9.2, 10, 9, 20, H)
    for x in (-88, -62, -36, 36, 62, 88): g.k(x - 10, x + 10, 8.6, 10, 22, 48, JENDELA); g.bagian(); g.elips((x, 9.6, 48), (10, 1.4, 8), JENDELA); g.k(x - 11.5, x - 10, 8, 10, 20, 50, H); g.k(x + 10, x + 11.5, 8, 10, 20, 50, H)
    g.k(-20, 20, 8.6, 10, 9, 50, kayu_cat('5a3a26', True, 5)); g.bagian(); g.elips((0, 9.4, 50), (20, 1.6, 13), kayu_cat('5a3a26', True, 5))
    for x in (-108, -72, -30, 30, 72, 108): g.bagian(); g.silinder((x, -2, 9), (x, -2, 58), 3.4, PUTIH, 12); g.k(x - 5, x + 5, -7, 3, 9, 13, H)
    g.k(-118, 118, -8, 12, 58, 64, D); g.k(-118.5, 118.5, -8.6, -8, 60, 62.4, H); datar(g, -118, 118, -8, 120, 70, 'f0eedd', 5, '8fa89a'); g.k(-40, 40, 30, 100, 70, 84, D); g.bagian(); g.putar([(0, 37), (8, 40), (20, 36), (32, 25), (42, 11), (50, 1)], (0, 64, 84), (0, 0, 1), Bahan(kain('3f9a78'), lambda u, v, x, y, z: np.where(np.mod(u * 14, 1) < .1, -.9, .15)), 28); g.kapsul((0, 64, 134), (0, 64, 146), 1.1, .8, K, 6); g.elips((0, 64, 142), (3.4, 3, 3.4), K)
    g.bagian(); g.silinder((124, 30, 9), (124, 30, 130), 9, D, 16); g.putar([(0, 12), (5, 12)], (124, 30, 96), (0, 0, 1), H, 16); g.putar([(0, 12.5), (5, 12.5)], (124, 30, 128), (0, 0, 1), H, 16); g.putar([(0, 9), (5, 10), (13, 7), (20, 1)], (124, 30, 133), (0, 0, 1), polos('3f9a78'), 16); g.kapsul((124, 30, 152), (124, 30, 160), .9, .7, K, 6)
    g.tangga(0, -8, 9, 60, 2); g.papan(0, -9, 78, 70, 11, 'MASJID JAMI', '2f7f62', 'fff4c8'); return g


def polisi():
    g = Bgn(); D = polos('ece8da'); A = polos('5a4a3c'); H = genteng('3f5a78'); g.k(-116, 116, 0, 92, 0, 8, BETON); g.k(-114, 114, 0, 90, 8, 62, D); g.k(-114.5, 114.5, -.8, 0, 8, 22, A); g.pintu(0, 8, w=30, h=42, c='4a4038'); jendela_deret(g, (-92, -64, -36, 36, 64, 92), 28, w=18, h=20)
    g.limas(-125, 125, -14, 104, 62, 38, H, .5); g.k(-30, 30, -24, 0, 0, 8, BETON); [(g.bagian(), g.silinder((x, -20, 8), (x, -20, 56), 3, PUTIH, 12)) for x in (-26, 26)]; g.pelana(-38, 38, -30, 40, 56, 22, H, sumbu='y', dinding=D, dx=6)
    g.papan(0, -27, 46, 70, 11, 'KANTOR POLISI', '2a2f38', 'f0d060'); g.bagian(); g.elips((0, -25, 67), (6, 1.4, 6), polos('e8c04a')); g.elips((0, -26, 67), (3.4, 1.4, 3.4), polos('8a3a2c')); g.tangga(0, -24, 8, 40, 2); g.k(98, 104, 10, 16, 62, 116, KROM); g.bagian(); g.elips((101, 13, 118), (3, 3, 3), REM); return g


def damkar():
    g = Bgn(); D = polos('e9e2d2'); M = polos('c0342c'); g.k(-126, 126, 0, 96, 0, 5, BETON); g.k(-122, 122, 0, 94, 5, 74, D); g.k(-122.6, 122.6, -.8, 0, 64, 70, M)
    for x in (-82, -14): g.k(x - 29, x + 29, -1.6, 0, 5, 54, GELAPB); g.k(x - 29, x + 29, -2, 0, 38, 54, M); [g.k(x - 29, x + 29, -2.4, 0, z, z + 1.4, PUTIH) for z in (42, 47)]; g.k(x - 32, x + 32, -2.6, 0, 54, 57, HITAM)
    g.pintu(52, 5, w=20, h=38, c='6a4530'); jendela_deret(g, (88,), 26, w=30, h=20); datar(g, -126, 126, -3, 96, 74, 'dcd4c2'); g.k(62, 112, 30, 80, 74, 150, D); g.k(61, 113, 29.2, 30, 110, 114, M); jendela_deret(g, (76, 98), 122, 30, 14, 16); g.limas(56, 118, 22, 88, 150, 18, seng('c0342c'), .1); g.bagian(); g.elips((87, 24, 160), (4, 4, 4), REM)
    g.papan(-48, -4, 60, 84, 12, 'PEMADAM KEBAKARAN', 'a8241f', 'ffe9a8'); g.k(-126, 28, -26, 0, 0, 2, SEMEN); return g


def pos_ronda():
    g = Bgn(); g.kolong(-30, 30, 0, 40, 9, 3); g.k(-28, 28, 34, 38, 12, 46, kayu_cat('8a6a4c', True)); g.k(-28, -25, 0, 38, 12, 26, kayu_cat('8a6a4c', True)); g.k(25, 28, 0, 38, 12, 26, kayu_cat('8a6a4c', True)); g.k(-24, 24, 22, 34, 12, 20, KAYU_P)
    for x in (-27, 27): g.k(x - 1.6, x + 1.6, 1, 4, 12, 46, TIANG)
    g.pelana(-38, 38, -10, 46, 46, 18, seng('8a4f3e', .3)); g.bagian(); g.kapsul((18, -4, 26), (18, -4, 38), 2.6, 2.6, KAYU_P, 8); g.papan(0, -11, 46, 46, 9, 'POS RONDA', '2f5f4a'); return g


def panggung():
    g = Bgn(); g.k(-96, 96, 0, 70, 0, 14, kayu_cat('8a6a4c')); g.k(-96, 96, -1, 0, 9, 14, polos('c5342e')); g.k(-90, 90, 62, 66, 14, 74, polos('c5342e')); g.k(-90, 90, 61, 62, 14, 40, PUTIH)
    for x in (-92, 92):
        for y in (4, 64): g.k(x - 2, x + 2, y - 2, y + 2, 14, 76, HITAM)
    g.pelana(-102, 102, -8, 76, 76, 18, seng('c8c4b4')); g.k(-76, -64, 8, 18, 14, 36, HITAM); g.k(64, 76, 8, 18, 14, 36, HITAM); g.k(-6, 6, 12, 20, 14, 32, KAYU); g.tangga(-108, 60, 14, 18, 2) if False else None; return g


# ------------------------------------------------------------------ kota
def blok_kota(w, d, lantai, c, lis, n, dasar=44, h=40, tirai=None, kacajd=False, balkon=False):
    """Gedung bertingkat beratap datar. n jendela per lantai."""
    g = Bgn(); a, b = -w / 2, w / 2; D = polos(c); L = polos(lis); z1 = 6 + dasar + (lantai - 1) * h; g.k(a - 3, b + 3, 0, d + 2, 0, 6, BETON); g.k(a, b, 0, d, 6, z1, D)
    for q in range(1, lantai):
        z = 6 + dasar + (q - 1) * h; g.k(a - .6, b + .6, -1, 0, z - 2, z + 2, L)
        for i in range(n):
            x = a + (w / n) * (i + .5); u = min(30, w / n - 9)
            if balkon: g.k(x - u / 2, x + u / 2, -1.4, 0, z + 6, z + h - 8, JENDELA); g.k(x - u / 2 - 2, x + u / 2 + 2, -10, 0, z + 1, z + 4, SEMEN); g.k(x - u / 2 - 2, x + u / 2 + 2, -10, -8.8, z + 12, z + 13.6, L); [g.k(v, v + 1.2, -9.8, -8.8, z + 4, z + 12, L) for v in np.arange(x - u / 2 - 1, x + u / 2, 5)]
            elif kacajd: g.k(x - u / 2 - 2, x + u / 2 + 2, -1.6, 0, z + 5, z + h - 5, JENDELA if (i * 3 + q) % 4 else KACAB)
            else: g.jendela(x, z + 9, w=u, h=h - 18, tirai=tirai)
    datar(g, a - 3, b + 3, -3, d + 2, z1, lis); return g, z1


def apartemen():
    g, z = blok_kota(206, 96, 7, 'e6d9c4', '9a6a4c', 5, 46, 38, balkon=True); g.k(-60, 60, -2, 0, 6, 42, KACAB); [g.k(x - 1, x + 1, -2.6, -2, 6, 42, PUTIH) for x in (-60, -20, 20, 60)]; kanopi(g, -70, 70, 26, 46, '9a6a4c', 4); g.k(-74, 74, -28, 0, 0, 4, SEMEN); pot(g, -84, -8); pot(g, 84, -8); g.tandon(66, 60, z, 'd8843a'); g.tandon(36, 60, z, 'd8843a'); g.k(-70, -20, 40, 80, z, z + 22, polos('e6d9c4')); g.parabola(-84, 40, z); g.papan(0, -27, 47, 84, 11, 'APARTEMEN REZA', '7a4a30', 'ffe9b8')
    for x in (-82, -40, 41, 82): ac(g, x + 20 if x < 0 else x - 20, 96 + (x % 3) * 38)
    return g


def ruko(teks, warna, seed=1, atap='b0563f'):
    g = Bgn(); n = len(teks); u = 78; w = n * u; a = -w / 2; g.k(a - 2, a + w + 2, -10, 82, 0, 5, BETON); r = random.Random(seed)
    for i, (t, c) in enumerate(zip(teks, warna)):
        x0 = a + i * u; xm = x0 + u / 2; D = polos(c); g.k(x0 + .4, x0 + u - .4, 0, 80, 5, 96, D); g.k(x0 + 1, x0 + 4, -1.2, 0, 5, 96, PUTIH); g.k(x0 + u - 4, x0 + u - 1, -1.2, 0, 5, 96, PUTIH)
        if r.random() < .6: g.k(x0 + 8, x0 + u - 8, -1.4, 0, 5, 40, KACAB); g.k(xm - 1, xm + 1, -2, 0, 5, 40, PUTIH); g.barang(x0 + 10, x0 + u - 10, -2.6, 8, seed * 7 + i, 2, 11)
        else: g.k(x0 + 8, x0 + u - 8, -1.4, 0, 5, 40, GELAPB); g.k(x0 + 8, x0 + u - 8, -1.8, 0, 30, 40, ROLL); g.barang(x0 + 11, x0 + u - 11, 0, 8, seed * 5 + i, 2, 16)
        for x in (xm - 18, xm + 18): g.jendela(x, 62, w=20, h=20, tirai=('c9b48a', 'a9c4b8', 'd8a08c')[i % 3])
        k = ('8f2f2c', '24456a', '2f5f4a', '7a4a8a', '9a5a1c', '2a2f38')[(seed + i * 2) % 6]; g.k(x0 + 6, x0 + u - 6, -3, 0, 43, 55, polos(k)); g.tulis.append((xm, -3.4, 49, t, rgb('fff4d8')))
        if i % 2: ac(g, x0 + u - 16, 84)
    g.pelana(a - 7, a + w + 7, -12, 90, 96, 28, genteng(atap), dinding=polos(warna[0]), dx=7); return g


def swalayan():
    g = Bgn(); D = polos('eceae0'); M = polos('d8492e'); g.k(-168, 168, 0, 118, 0, 6, BETON); g.k(-164, 164, 0, 114, 6, 82, D); g.k(-150, 150, -1.6, 0, 8, 48, KACAB); [g.k(x - 1.2, x + 1.2, -2.4, -1.6, 8, 48, PUTIH) for x in range(-150, 151, 30)]; g.barang(-146, -36, -3, 8, 21, 2, 12); g.barang(36, 146, -3, 8, 22, 2, 12); g.k(-26, 26, -3, 0, 6, 46, GELAPB); g.k(-24, -1, -3.6, -3, 6, 44, KACAB); g.k(1, 24, -3.6, -3, 6, 44, KACAB)
    g.k(-172, 172, -18, 0, 50, 56, M); g.k(-164.6, 164.6, -1, 0, 74, 79, M); datar(g, -168, 168, -3, 118, 82, 'dedccf'); g.k(-70, 70, -6, 6, 58, 96, M); g.k(-66, 66, -7, -6, 62, 92, polos('f6efe0')); g.tulis.append((0, -7.6, 80, 'PASAR MODERN', rgb('a8241f'))); g.tulis.append((0, -7.6, 71, 'ETAM', rgb('2f5f4a')))
    for x in (-120, -80, 90, 130): g.k(x - 14, x + 14, 60, 84, 82, 94, polos('b9beb8')); g.k(x - 10, x + 10, 59, 60, 85, 91, HITAM)
    for x in (-160, 160): g.k(x - 2, x + 2, -16, -12, 0, 50, PUTIH)
    return g


def kantor_tinggi(teks, c, lis, lantai=5, logo='e8c04a'):
    g, z = blok_kota(176, 88, lantai, c, lis, 5, 46, 36, kacajd=True); g.k(-50, 50, -2, 0, 6, 42, KACAB); [g.k(x - 1, x + 1, -2.6, -2, 6, 42, PUTIH) for x in (-50, -17, 17, 50)]; kanopi(g, -54, 54, 22, 46, lis, 2); g.k(-58, 58, -24, 0, 0, 4, SEMEN); g.papan(0, -5, z - 1, 4 * len(teks) + 18, 13, teks, lis, 'ffffff'); g.bagian(); g.elips((0, -1, z + 26), (9, 2, 9), polos(logo)); g.k(-1, 1, 0, 2, z + 12, z + 18, KROM); g.k(40, 70, 40, 70, z, z + 14, polos('b9beb8')); return g


def rumah_makan():
    g = Bgn(); D = polos('f0dcb0'); M = polos('b8382c'); g.k(-92, 92, 0, 80, 0, 6, BETON); g.k(-90, 90, 22, 78, 6, 58, D); g.k(-90, -84, 0, 78, 6, 34, D); g.k(84, 90, 0, 78, 6, 34, D); g.k(-88, 88, 21, 22, 6, 54, GELAPB)
    for x in (-88, -30, 30, 88): g.k(x - 2, x + 2, 0, 4, 6, 58, M)
    g.k(-78, 10, 14, 22, 6, 24, kayu_cat('8a4a2c')); g.k(-80, 12, 12, 20, 24, 48, KACAB); g.barang(-76, 8, 11, 26, 31, 2, 9, ('c8503c', 'd9742f', 'e0a840', '8f5f3c')); g.barang(-76, 8, 11, 37, 32, 2, 8, ('6f9f48', 'c8503c', 'e0a840'))
    for x in (34, 64): g.k(x - 11, x + 11, 6, 16, 18, 20, KAYU_P); g.k(x - 1.5, x + 1.5, 10, 13, 6, 18, HITAM)
    g.pelana(-100, 100, -13, 88, 58, 34, genteng('a03a2c'), dinding=D, dx=9); awning(g, -90, 90, 56, 'b8382c', 'f0c84a', 18, 0, 13); g.papan(0, -14, 62, 92, 12, 'RM SELERA ETAM', 'b8382c', 'ffe9a8'); return g


def bengkel_kota():
    g = Bgn(); D = polos('dfe2dc'); O_ = polos('d9742f'); g.k(-104, 104, 0, 88, 0, 5, BETON); g.k(-102, 102, 0, 86, 5, 66, D); g.k(-102.6, 102.6, -.8, 0, 56, 62, O_)
    for x in (-66, 0): g.k(x - 27, x + 27, -1.6, 0, 5, 50, GELAPB); g.k(x - 27, x + 27, -2, 0, 42, 50, ROLL); g.barang(x - 22, x + 22, 0, 6, int(x) + 90, 2, 18, ('707f8c', 'c8503c', 'a2b1ba', 'd9a93f'))
    g.pintu(52, 5, w=18, h=36, c='4f6f86'); g.jendela(82, 22, w=22, h=18); datar(g, -106, 106, -3, 90, 66, 'c9cdc6'); g.papan(-20, -4, 66, 92, 13, 'BENGKEL KOTA', '24456a', 'ffd98a')
    for z in (0, 5.4, 10.8, 16): g.bagian(); g.putar([(0, 8), (1, 9.4), (4.4, 9.4), (5.2, 8)], (92, -14, z), (0, 0, 1), KARET, 16)
    return g


def terminal():
    g = Bgn(); g.k(-190, 190, 0, 100, 0, 6, BETON); D = polos('e9e4d4'); g.k(-60, 60, 46, 98, 6, 60, D); g.k(-60.6, 60.6, 45.2, 46, 6, 18, polos('3f6a94')); g.pintu(0, 6, 46, w=26, h=38, c='4f6f86'); jendela_deret(g, (-42, -22, 22, 42), 24, 46, 16, 18)
    for x in (-184, -124, -66, 66, 124, 184):
        for y in (6, 92): g.k(x - 2.4, x + 2.4, y - 2.4, y + 2.4, 6, 62, polos('3f6a94'))
    for x in (-150, -100, 100, 150): g.k(x - 20, x + 20, 50, 60, 15, 18, KAYU_P); g.k(x - 17, x - 14, 52, 58, 6, 15, HITAM); g.k(x + 14, x + 17, 52, 58, 6, 15, HITAM)
    g.pelana(-198, 198, -12, 112, 62, 30, seng('4f7f9c')); g.papan(0, -13, 64, 110, 14, 'TERMINAL ETAM', '24456a', 'ffe9a8'); return g


def sasana():
    g = Bgn(); D = polos('c9c2b0'); M = polos('b03a34'); B_ = polos('2f5a8a'); g.k(-100, 100, 0, 92, 0, 6, BETON); g.k(-98, 98, 0, 90, 6, 68, D); g.k(-98.6, 0, -.8, 0, 6, 24, M); g.k(0, 98.6, -.8, 0, 6, 24, B_); g.k(-24, 24, -1.6, 0, 6, 48, GELAPB); g.k(-24, -13, -2.2, 0, 6, 48, M); g.k(13, 24, -2.2, 0, 6, 48, B_)
    for x in (-72, -46, 46, 72): g.jendela(x, 30, w=18, h=20)
    for s, b in ((-1, M), (1, B_)): g.bagian(); g.elips((s * 60, -2, 60), (6, 3, 6), b); g.elips((s * 55, -2, 57), (3, 2.4, 3.4), b)
    g.pelana(-106, 106, -9, 98, 68, 26, seng('6f7f86', .3), dinding=D, dx=8); g.papan(0, -10, 72, 84, 12, 'SASANA GERAL', '2a2f38', 'ffd24a'); g.bagian(); g.kapsul((86, -10, 8), (86, -10, 30), 5, 5, M, 10); return g


def losmen():
    g, z = blok_kota(184, 80, 2, 'd9c08a', '7a4a34', 5, 44, 42, balkon=True); g.pintu(0, 6, w=26, h=36, c='5a3826'); jendela_deret(g, (-72, -40, 40, 72), 20, w=18, h=18, tirai='c8785c'); g.pelana(-100, 100, -14, 90, z, 30, genteng('9a4a30'), dinding=polos('d9c08a'), dx=8); g.papan(0, -12, 45, 66, 11, 'LOSMEN ETAM', '7a4a34', 'ffe9b8'); pot(g, -22, -6); pot(g, 22, -6); return g


def rumah_mewah(c, atap, lis):
    g = Bgn(); D = polos(c); H = genteng(atap); g.k(-104, 104, 0, 96, 0, 8, BETON); g.k(-102, 102, 0, 94, 8, 56, D); g.k(-70, 70, 6, 90, 56, 98, D); g.k(-102.5, 102.5, -.8, 0, 8, 16, polos(lis)); g.pintu(0, 8, w=30, h=40, c='4a2c1e'); jendela_deret(g, (-80, -48, 48, 80), 24, w=22, h=22, c='fbf6e6', tirai='d9c48a'); jendela_deret(g, (-48, -20, 20, 48), 68, 6, 18, 20, 'fbf6e6', 'd9c48a')
    g.limas(-112, 112, -13, 106, 56, 18, H, .7); g.k(-70, 70, 5, 90, 62, 98, D); jendela_deret(g, (-48, -20, 20, 48), 70, 5, 18, 20, 'fbf6e6', 'd9c48a'); g.limas(-80, 80, -6, 100, 98, 34, H, .3); [(g.bagian(), g.silinder((x, -22, 8), (x, -22, 60), 3.6, PUTIH, 14)) for x in (-30, -12, 12, 30)] ; g.k(-38, 38, -28, 0, 0, 8, BETON); g.k(-38, 38, -28, 4, 60, 65, PUTIH); g.pelana(-42, 42, -31, 12, 65, 16, H, sumbu='y', dinding=D, dx=5); g.tangga(0, -28, 8, 40, 2); pot(g, -50, -8); pot(g, 50, -8); return g


def halte():
    g = Bgn(); g.k(-44, 44, 0, 24, 0, 5, BETON); [g.k(x - 1.6, x + 1.6, 18, 21, 5, 44, HITAM) for x in (-38, 0, 38)]; g.k(-40, 40, 20, 21, 14, 38, KACAB); g.k(-34, 34, 10, 18, 13, 15.4, KAYU_P); [g.k(x - 1.2, x + 1.2, 12, 16, 5, 13, HITAM) for x in (-28, 28)]; g.k(-48, 48, -4, 26, 44, 48, polos('3f6a94')); g.papan(0, -5, 42, 30, 8, 'HALTE', '24456a'); return g


def tugu():
    """Tugu kebun: tandan sawit di atas tiang, penanda taman kota."""
    g = Bgn(); [g.k(-s, s, 4 - s * .6, 4 + s * .6, z, z + 5, c) for s, z, c in ((30, 0, SEMEN), (24, 5, polos('c9b48a')), (17, 10, SEMEN))]; g.k(-6, 6, 0, 9, 15, 62, PUTIH); g.k(-6.6, 6.6, -.8, 0, 26, 40, polos('2f5f4a')); g.k(-10, 10, -4, 13, 62, 67, polos('e8c860')); g.bagian(); b = bahan(ORANG['petani'])['buah']; g.elips((0, 4, 78), (11, 10, 13), b); [g.kapsul((0, 4, 88), (math.sin(a) * 15, 4 + math.cos(a) * 4, 98 - abs(a) * 5), 1.6, .5, DAUN(), 6) for a in (-1.2, -.6, 0, .6, 1.2)]; return g


def pos_jaga(teks='POS', c='3f6a94'):
    g = Bgn(); g.k(-24, 24, 0, 34, 0, 5, BETON); g.k(-22, 22, 0, 32, 5, 46, polos('ece8da')); g.k(-22.5, 22.5, -.8, 0, 5, 16, polos(c)); g.pintu(-11, 5, w=13, h=32, c='5a4a3c'); g.jendela(10, 22, w=16, h=15); g.k(-27, 27, -7, 36, 46, 51, polos(c)); g.papan(0, -8, 48, 26, 8, teks, c); return g


# ------------------------------------------------------------------ perkebunan besar, tambang, pesisir
def kantor_kebun(teks, c='5f8a5a', lis='2f5f3a'):
    g = Bgn(); D = polos('ebe6d0'); g.k(-82, 82, 0, 76, 0, 8, BETON); g.k(-80, 80, 0, 74, 8, 56, D); g.k(-80.5, 80.5, -.8, 0, 8, 20, polos(c)); g.pintu(-10, 8, w=22, h=38, c='4a3a2c'); jendela_deret(g, (-58, -34, 26, 54), 25, w=18, h=19); g.pelana(-90, 90, -12, 84, 56, 28, seng(c, .1), dinding=D, dx=9); g.teras(-78, 78, 20, 8, 48, 6, False, atap=seng(c, .1), tur=6); g.papan(0, -22, 56, 4 * len(teks) + 16, 11, teks, lis); return g


def gudang_besar(teks='GUDANG TBS', c='a8573f', d='b9b7a4', isi=True):
    g = Bgn(); D = seng(d, .25); g.k(-104, 104, 0, 92, 0, 6, BETON); g.k(-102, 102, 0, 90, 6, 72, D)
    for x in (-54, 40): g.k(x - 26, x + 26, -2, 0, 6, 54, seng('5f7a6a', .2)); g.k(x - 28, x + 28, -2.6, 0, 54, 57, HITAM)
    g.pelana(-111, 111, -10, 100, 72, 32, seng(c, .4), dinding=D, dx=8); g.papan(-8, -11, 76, 4 * len(teks) + 18, 12, teks, '9a4a2a')
    if isi: muatan_di(g, 72, 98, -18, -4, 0, 4.6, 2, 9)
    return g


def kantor_tambang():
    g = Bgn(); O_ = seng('d08a2f', .15); g.k(-88, 88, 0, 62, 0, 4, BETON)
    for x, z, c in ((-42, 4, seng('4f7f9c', .15)), (42, 4, O_), (0, 46, seng('d8d2c0', .1))):
        g.k(x - 41, x + 41, 2, 58, z, z + 41, c); g.pintu(x - 22, z, 2, w=16, h=32, c='4a5a64'); g.jendela(x + 12, z + 15, 2, w=30, h=15)
    g.k(-46, 46, -10, 2, 44, 47, SEMEN); g.k(-46, 46, -10, -8.8, 57, 58.6, polos('e8b93a')); [g.k(x, x + 1.4, -9.8, -8.8, 47, 57, polos('e8b93a')) for x in range(-45, 46, 10)]; g.k(-45, 45, 0, 60, 87, 90, SEMEN); [g.k(-58 + i * 1.5 - 7, -58 + i * 1.5 + 7, -10, -2, i * 7.4 + 4, i * 7.4 + 6, KROM) for i in range(6)]; g.papan(0, 1, 90, 78, 12, 'TAMBANG ETAM', '2a2f38', 'ffc64a'); return g


def pemecah():
    """Penggerus dan ban berjalan batu bara."""
    g = Bgn(); K = polos('d9a02f'); ARANG = Bahan(ramp('0b0d11 16191f 262a31 3b4048 565c64'), lambda u, v, x, y, z: _bising(x + y, z + y, .4) * 1.2)
    g.k(-120, -56, 10, 60, 0, 40, seng('707f86', .4)); g.k(-124, -52, 6, 64, 40, 46, K); g.bagian(); g.segi([(-124, 6, 66), (-52, 6, 66), (-68, 14, 46), (-108, 14, 46)], K, n=(0, -1, -.2)); g.segi([(-124, 6, 66), (-52, 6, 66), (-52, 64, 66), (-124, 64, 66)], ARANG, n=(0, 0, 1)); g.k(-104, -72, 8, 10, 4, 28, GELAPB)
    g.bagian(); g.kotak((10, 34, 46), (140, 12, 6), K, ry(-.42)); g.kotak((10, 34, 50), (140, 9, 3), ARANG, ry(-.42))
    for x, h in ((-20, 28), (24, 48), (62, 66)): g.k(x - 1.8, x + 1.8, 30, 38, 0, h, HITAM)
    g.bagian(); g.putar([(0, 40), (12, 31), (26, 17), (38, 3)], (84, 34, 0), (0, 0, 1), ARANG, 26); return g


def rumah_nelayan(c, atap, w=104, sumbu='x'):
    g = Bgn(); a, b = -w / 2, w / 2; D = kayu_cat(c, True); zl = 22; g.k(a + 4, b - 4, 12, 72, 0, zl, GELAPB); [g.k(x - 2, x + 2, y, y + 4, 0, zl, TIANG) for x in np.linspace(a + 4, b - 4, 5) for y in (-14, 1)]; g.k(a - 2, b + 2, -16, 74, zl, zl + 3, ULIN); g.k(a, b, 0, 72, zl + 3, zl + 42, D); g.pintu(-12, zl + 3, w=17, h=32, c='5a4030'); g.jendela(20, zl + 15, w=20, h=16)
    if sumbu == 'x': g.pelana(a - 8, b + 8, -13, 80, zl + 42, 26, atap, dinding=D, dx=8)
    else: g.pelana(a - 8, b + 8, -13, 76, zl + 42, 32, atap, sumbu='y', dinding=D, dx=8)
    [g.k(-22 + i * 0 - 0, -4, -16 - (3 - i) * 5, -16, 0, zl * (i + 1) / 4, KAYU_P) for i in range(4)]; g.k(24, 46, -15, -4, zl + 3, zl + 9, polos('3f7f9c')); return g


def pelelangan():
    g = Bgn(); g.k(-100, 100, 0, 72, 0, 6, BETON); [g.k(x - 2.4, x + 2.4, y - 2, y + 2, 6, 54, polos('4f8fa0')) for x in (-94, -32, 32, 94) for y in (4, 68)]; r = random.Random(5)
    for x in (-64, 0, 64):
        g.k(x - 24, x + 24, 18, 40, 6, 18, SEMEN); g.k(x - 22, x + 22, 20, 38, 18, 20, polos('cfe2e6'))
        for i in range(9): g.bagian(); g.elips((x - 16 + (i % 5) * 8, 24 + (i // 5) * 8, 21), (3.6, 1.5, 1.4), polos(r.choice(('8fa3ad', 'b8c6cc', 'd08a7a', '6f8a94'))), rz(r.uniform(-.4, .4)))
    g.pelana(-108, 108, -12, 84, 54, 26, seng('4f8fa0', .3)); g.papan(0, -13, 56, 96, 12, 'PELELANGAN IKAN', '1f5a6a', 'fff4d8'); return g


def saung():
    g = Bgn(); g.kolong(-26, 26, 0, 34, 12, 3); g.k(-24, -22, 0, 34, 15, 25, KAYU_P); g.k(22, 24, 0, 34, 15, 25, KAYU_P); [g.k(x - 1.5, x + 1.5, y, y + 3, 15, 44, TIANG) for x in (-24, 24) for y in (1, 31)]; g.pelana(-34, 34, -10, 42, 44, 22, rumbia(), sumbu='x'); return g


def pos_konservasi():
    g = rumah_kayu('5f7f5a', sirap('5f5044'), 112, 72, 14, 46, 30, jend=(16, 40), pintu=-26, cp='4a3a2c'); g.papan(8, -12, 60, 66, 11, 'KONSERVASI', '2f5a3a', 'fff0b8'); g.k(40, 54, -14, -4, 0, 9, KAYU); g.bagian(); g.elips((47, -9, 13), (7, 5, 5), DAUN()); return g


# ------------------------------------------------------------------ rumah tambahan
def rumah_beton(c, lis, atap, w=140, naik=32, teras=22, sumbu='y'):
    g = Bgn(); a, b = -w / 2, w / 2; D = polos(c); H = genteng(atap); g.k(a - 2, b + 2, 0, 88, 0, 6, BETON); g.k(a, b, 0, 86, 6, 54, D); g.k(a - .5, b + .5, -.8, 0, 6, 16, polos(lis)); g.pintu(a + 36, 6, c='5a3826'); g.jendela(a + 80, 24, w=24, tirai='d9c48a'); g.jendela(b - 26, 24, w=22, tirai='d9c48a')
    g.limas(a - 9, b + 9, -12, 97, 54, naik, H, .4); g.pelana(a + 4, a + 70, -26, 44, 54, 24, H, sumbu='y', dinding=D, dx=5); [g.k(x - 1.8, x + 1.8, -teras, -teras + 3.6, 6, 54, PUTIH) for x in (a + 9, a + 65)]; g.k(a + 4, a + 70, -teras - 2, 0, 0, 6, BETON); pot(g, b - 26, -7); return g


BATA = Bahan(ramp('5f2c22 85402f a9583e c27356 d99a7a'), lambda u, v, x, y, z: np.where(np.mod(z, 4) < .9, -1.0, np.where(np.mod(x + y + np.floor(z / 4) * 4, 8) < 1., -.8, .12)))


def proyek(t):
    """Rumah beton yang sedang dibangun: 0 pondasi, 1 tembok setengah, 2 tembok dan kuda-kuda, 3 genteng dan perancah."""
    g = Bgn(); a, b = -67, 67; BS = polos('8c5a3a'); SP = polos('c99a5c'); g.k(a - 2, b + 2, 0, 88, 0, 6, BETON); tinggi = (0, 24, 54, 54)[t]; tiang = (a + 2, a + 48, b - 48, b - 2)
    if t == 0:
        for x in (a - 7, b + 7):
            for y in (-8, 92): g.k(x - 1, x + 1, y - 1, y + 1, 0, 13, SP)
        for y in (-8, 92): g.bagian(); g.kapsul((a - 7, y, 11), (b + 7, y, 11), .45, .45, PUTIH, 4)
        for x in (a - 7, b + 7): g.bagian(); g.kapsul((x, -8, 11), (x, 92, 11), .45, .45, PUTIH, 4)
    for y in ((82, 2) if t < 3 else ()):                                      # besi kolom
        for x in tiang:
            g.k(x - 2.6, x + 2.6, y - 2.8, y + 3, 6, (15, 36, 54)[t], SEMEN)
            for q in (-1.4, 1.4): g.bagian(); g.kapsul((x + q, y, 6), (x + q, y, (27, 48, 61)[t]), .5, .5, BS, 4)
    if t:
        g.k(a, b, 82, 86, 6, 6 + tinggi, BATA); g.k(a, a + 4, 2, 84, 6, 6 + tinggi, BATA); g.k(b - 4, b, 2, 84, 6, 6 + tinggi, BATA)
        lubang = ((a + 26, a + 46, 0), (a + 68, a + 92, 18), (b - 37, b - 15, 18))
        x = a
        for p0, p1, dasar in lubang:                                           # tembok depan dengan lubang pintu dan jendela
            g.k(x, p0, 0, 4, 6, 6 + tinggi, BATA)
            if dasar: g.k(p0, p1, 0, 4, 6, 6 + min(tinggi, dasar), BATA)
            if t > 1: g.k(p0 - 3, p1 + 3, -.6, 4, 48, 6 + tinggi, SEMEN); g.k(p0, p1, 3, 4.6, 6 + dasar, 48, GELAPB); [g.k(q - 1, q + 1, -.8, 3, 6 + dasar, 48, polos('b98d5c')) for q in (p0 + 1, p1 - 1)]
            x = p1
        g.k(x, b, 0, 4, 6, 6 + tinggi, BATA)
        if t > 1: g.k(a - .6, b + .6, -.8, 4, 6 + tinggi - 3, 6 + tinggi, SEMEN); g.k(a, b, 4, 82, 6, 8, GELAPB)
    if t == 2:                                                                # kuda-kuda atap
        z = 60; r = lambda p, q, d=1.5: (g.bagian(), g.kapsul(p, q, d, d, SP, 5))
        for x in (-44, -15, 15, 44): r((x, -8, z), (x, 43, z + 32)); r((x, 94, z), (x, 43, z + 32)); r((x, -4, z), (x, 90, z), 1.1); r((x, 43, z), (x, 43, z + 32), 1.1)
        for y, h in ((-8, 0), (14, 14), (43, 32)): r((-46, y, z + h), (46, y, z + h), 1.2)
        for s in (-1, 1): r((s * 74, -8, z), (s * 46, 43, z + 32)); r((s * 74, 94, z), (s * 46, 43, z + 32)); r((s * 74, -8, z), (s * 46, -8, z), 1.2)
    if t == 3:
        g.limas(a - 9, b + 9, -12, 97, 60, 32, genteng('a5502f'), .4); g.k(a + 1, a + 24, -.6, 0, 8, 58, SEMEN)
        for x in (a - 4, a + 28, a + 62, b - 24, b + 4): g.bagian(); g.kapsul((x, -13, 0), (x, -13, 66), 1.2, 1.1, polos('b7a052'), 6)
        for z in (24, 46): g.k(a - 8, b + 8, -17, -8, z, z + 1.8, KAYU_P); g.bagian(); g.kapsul((a - 8, -13.6, z + 9), (b + 8, -13.6, z + 9), .8, .8, polos('b7a052'), 5)
        g.k(a + 70, a + 78, -15, -10, 25.8, 31, SEMEN)
    return g


def rumah_vina():
    g = rumah_kayu('d98aa0', genteng('8a4a6a'), 148, 90, 12, 48, 30, jend=(-50, -22), pintu=36, teras=24, lebar_teras=(8, 68), tirai='f0d8b0', cp='8a3a58', daun='f6e6ea')
    for x in (-62, -48, -34, -20): pot(g, x, -8, 0, 'c86a8a')
    return g


TAMBAHAN = dict(
    kelas_sd=lambda: kelas(4, 'f0e6d0', 'b8382c'), guru_sd=lambda: guru('f0e6d0', 'b8382c'), gerbang_sd=lambda: gerbang('SDN 005 PENAJAM', 'b8382c'),
    kelas_smp=lambda: kelas(4, 'e6ecec', '2f5a8a', 1, '4f6a86'), guru_smp=lambda: guru('e6ecec', '2f5a8a', '4f6a86'), gerbang_smp=lambda: gerbang('SMPN 7 PENAJAM', '2f5a8a'),
    kelas_sma=lambda: kelas(4, 'ece8dc', '5a6a72', 2, '8a5a44'), guru_sma=lambda: guru('ece8dc', '5a6a72', '8a5a44'), gerbang_sma=lambda: gerbang('SMAN 10 PENAJAM', '4a5a64'), kantin=kantin,
    puskesmas=puskesmas, rumah_sakit=rumah_sakit, kopdes=kopdes, gudang_kopdes=gudang_kopdes, dapur_mbg=dapur_mbg, masjid=masjid, polisi=polisi, damkar=damkar, pos_ronda=pos_ronda, panggung=panggung,
    apartemen=apartemen, swalayan=swalayan, rumah_makan=rumah_makan, bengkel_kota=bengkel_kota, terminal=terminal, sasana=sasana, losmen=losmen, halte=halte, tugu=tugu, pos_jaga=pos_jaga,
    ruko_a=lambda: ruko(('APOTEK', 'SUARA ETAM', 'FOTOKOPI'), ('d9c08a', 'a9bfc4', 'dba690'), 1), ruko_b=lambda: ruko(('TOKO BAJU', 'ELEKTRONIK', 'SALON'), ('c9d2b0', 'e6dcc4', 'd4b0c0'), 2, '7a5a4a'), ruko_c=lambda: ruko(('BANK ETAM', 'TOKO EMAS'), ('dfe2da', 'e0c48a'), 5, '4f6a86'), ruko_d=lambda: ruko(('KOPI ETAM', 'TOKO BUKU', 'CUKUR'), ('b9a488', 'cfd6c0', 'c8b8d0'), 4),
    kantor_tio=lambda: kantor_tinggi('ETAM MINERAL', 'c9cdc8', '3a4048', 5, 'd9a02f'), kantor_bian=lambda: kantor_tinggi('BIAN AGRO', 'e0dcc8', '3f6a3c', 4, 'e0672a'),
    rumah_mewah=lambda: rumah_mewah('efe6cc', '7a3a2c', '8a7258'), rumah_mewah2=lambda: rumah_mewah('d6dcd8', '3f4f5a', '5a6a72'), kantor_kebun=lambda: kantor_kebun('KEBUN RISKI'), kantor_bian2=lambda: kantor_kebun('KEBUN BIAN', 'c98a3a', '7a4a1c'), kantor_dinas=lambda: kantor_kebun('KEBERSIHAN', '4f7fa0', '2f4f6a'), gudang_tbs=gudang_besar, gudang_tani=lambda: gudang_besar('GUDANG TANI', '4f7f6a', 'c9c4b0'),
    kantor_tambang=kantor_tambang, pemecah=pemecah, nelayan_a=lambda: rumah_nelayan('6f8fa0', seng('8f9693', .5)), nelayan_b=lambda: rumah_nelayan('a5845c', rumbia(), 96, 'y'), nelayan_c=lambda: rumah_nelayan('7f9a7a', seng('a04a42', .4), 110), pelelangan=pelelangan, saung=saung, pos_konservasi=pos_konservasi,
    **{f'proyek{i}': (lambda i=i: proyek(i)) for i in range(4)},
    rumah_f=lambda: rumah_beton('cfdde0', '4f7f9c', '9a4a30'), rumah_g=lambda: rumah_beton('ead9a0', 'a5702f', '6a4a3a', 148), rumah_h=lambda: rumah_beton('c4d8bc', '4f7a4c', 'a5502f', 134), rumah_i=lambda: rumah_kayu('a5603c', seng('5f7a8c', .3), 132, 84, 14, 48, 30, jend=(-38, 38), pintu=0, daun='e6dcc0', cp='4a3226'), rumah_j=lambda: rumah_kayu('d9d2bc', seng('b0563f', .2), 124, 80, 12, 46, 34, 'y', jend=(30,), pintu=-22, tirai='7fa0b0', daun='7fa0b0'), rumah_vina=rumah_vina,
    los_desa=lambda: pasar_los_(('PASAR DESA', '4f7f6a')), kios3=lambda: kios(0), kios4=lambda: kios(1), kios5=lambda: kios(2))


def pasar_los_(a):
    import bangunan as m
    asli = m.seng; m.seng = lambda c='', k=0.: asli(a[1], .25) if c == 'a8573f' else asli(c, k)
    try: g = m.pasar_los()
    finally: m.seng = asli
    x, y, z, _, c = g.tulis[-1]; g.tulis[-1] = (x, y, z, a[0], c); return g


BANGUNAN.update(TAMBAHAN)
