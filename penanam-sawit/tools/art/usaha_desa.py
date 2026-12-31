"""Bangunan desa yang dibangun ulang mengikuti rupa aslinya, dan dua usaha baru.

Kopdes mengikuti foto rujukan pemilik permainan: memanjang satu lantai, atap pelana merah marun, enam pintu gulung merah,
bidang abu-abu berlogo, dan jalur masuk kendaraan di ujung kanan. Dapur MBG mengikuti ciri umum dapur layanan gizi.
Bukan replika resmi. Nama berakhiran _tutup dipakai di luar jam buka.
"""
from kota import *
from bangunan import _bising

MARUN = '64202f'; GULUNG = '9e1d33'; KREM = 'ece6d8'
ABU_ = Bahan(ramp('3c3f45 53575e 6b7077 858a90 a3a7ab'), lambda u, v, x, y, z: _bising(u, v, .2) * .25, .1)
LAMPU_ = JENDELA


def gulung(g, x, z, w, h, y=0, c=GULUNG, buka=0.):
    """Pintu gulung: rusuk mendatar rapat. buka 0..1 menyisakan gulungan di atas."""
    b = Bahan(kain(c), lambda u, v, x, y, z: np.where(np.mod(np.floor(z), 4) < 1, -.95, np.where(np.mod(np.floor(z), 4) < 2, .5, 0)), .05)
    if buka < 1: g.k(x - w / 2, x + w / 2, y - 1.2, y, z + (h - 6) * buka, z + h, b)
    g.k(x - w / 2, x + w / 2, y - 3.4, y, z + h - 5, z + h, polos(c))
    if buka < .1: g.k(x - 3, x + 3, y - 2.2, y - 1.2, z + 5, z + 6.6, KROM)


def rak(g, x0, x1, y, z, tingkat, seed, d=5, t=7, warna=('c8503c', 'e0a840', '5a8f58', '4f7f9c', 'efe6cc', 'd9742f')):
    """Rak toko berisi barang."""
    for i in range(tingkat):
        q = z + i * (t + 3); g.k(x0, x1, y, y + d + 1, q - 1.2, q, KAYU_P); g.barang(x0 + 1, x1 - 1, y, q, seed + i, d, t, warna)


def kopdes(tutup=False):
    g = Bgn(); D = polos(KREM); a, b = -142, 142; tiga = a + 176; empat = tiga + 52; H = 46
    g.k(a - 4, b + 4, -16, 94, 0, 6, BETON); g.k(a - 4, empat, -20, -16, 0, 3, SEMEN); g.k(empat + 2, b + 2, -30, -16, 0, 4, SEMEN)
    g.k(a, empat, 10, 92, 6, 74, D); g.k(a, b, 60, 92, 6, 74, D); g.k(b - 5, b, 0, 92, 6, 74, D)                 # badan, dinding belakang, dinding ujung kanan
    for i in range(6):
        x = a + 29.3 * i + 15; w = 24.4; bk = 0. if tutup else (1. if i in (2, 3, 4) else (.45 if i == 1 else 0.))
        if bk:
            g.k(x - w / 2, x + w / 2, 9, 10, 6, 6 + H, GELAPB)
            if i == 2: rak(g, x - 12, x + 12, 4, 10, 4, 11, 5, 6)
            elif i == 3: g.k(x - 12, x + 12, 0, 5, 6, 20, kayu_cat('b9814e')); g.k(x - 5, x + 3, 0, 4, 20, 26, polos('3a4350')); rak(g, x - 12, x + 12, 7, 28, 2, 21, 2, 7)
            elif i == 4: rak(g, x - 12, x - 1, 4, 10, 4, 31, 5, 6, ('efe6cc', 'd9c9a0', 'c8503c')); g.k(x + 1, x + 12, 3, 9, 6, 11, polos('c9b48a')); g.k(x + 2, x + 11, 3, 9, 11, 16, polos('dccba2')); g.k(x + 1, x + 12, 3, 9, 16, 21, polos('c9b48a'))
            else: rak(g, x - 12, x + 12, 5, 10, 1, 41, 4, 8)
        gulung(g, x, 6, w, H, 0, buka=bk)
    for i in range(7): x = a + 29.3 * i; g.k(x - 2.5, x + 2.5, -3.4, 1, 6, 54, polos(KREM, .1))                     # tiang krem di antara pintu
    g.k(a, tiga, 0, 10, 6 + H, 74, D)
    L = math.hypot(16, 7); g.bagian(); g.segi([(a - 3, -16, 52), (tiga + 2, -16, 52), (tiga + 2, 0, 59), (a - 3, 0, 59)], seng(MARUN), [(0, 0), (181, 0), (181, L), (0, L)], (0, -7 / L, 16 / L)); g.k(a - 3, tiga + 2, -17, -15.6, 49.6, 52.4, polos('f4f1ea'))      # atap tritis di atas pintu
    g.k(a + 2, tiga - 2, -.6, 0, 69, 74, GELAPB)                                                                    # celah angin di bawah atap
    for i in range(7): x = a + 29.3 * i + (2 if i == 0 else (-2 if i == 6 else 0)); g.bagian(); g.kapsul((x, -.6, 62), (x, -12, 73), .8, .8, polos('f4f1ea'), 6)
    g.k(tiga, empat, -2, 10, 6, 74, ABU_)                                                                           # bidang abu-abu berlogo
    m = (tiga + empat) / 2; R_ = Bahan(ramp('8a1626 b81f30 d92b3a ea4a50 f58080'), datar=True, dasar=.6)
    for p, q in (((-20, 50), (-6, 60.5)), ((-6, 60.5), (18, 50)), ((-15, 52), (-15, 36)), ((-15, 36), (17, 36)), ((17, 50), (17, 36))): g.bagian(); g.kapsul((m + p[0], -3, p[1]), (m + q[0], -3, q[1]), 1.1, 1.1, R_, 6)
    g.k(m - 12, m - 8, -3.6, -2, 39, 45, polos('f4f1ea'))
    g.tulis += [(m + 5, -3, 47.6, 'KOP', rgb('ff7a7a')), (m + 5, -3, 41, 'DES', rgb('ff7a7a')), (m, -3, 30, 'KOPERASI', rgb('d5dade')), (m, -3, 22.6, 'MERAH', rgb('ff5a5a')), (m, -3, 15.2, 'PUTIH', rgb('ffffff'))]
    g.k(empat, empat + 5, -3, 10, 6, 74, polos(KREM, .1)); g.k(b - 5, b, -3, 4, 6, 74, polos(KREM, .1)); g.k(empat, b, -3, 10, 62, 74, D)            # portal jalur kendaraan
    g.k(empat + 5, b - 5, 58, 60, 6, 62, GELAPB); gulung(g, (empat + b) / 2, 6, b - empat - 12, 54, 58)
    if not tutup: g.k(empat + 8, empat + 22, 40, 54, 6, 18, KAYU); g.k(empat + 10, empat + 21, 40, 52, 18, 28, KAYU_P)
    g.pelana(a - 11, b + 11, -14, 92, 74, 27, seng(MARUN), 3.4, lis=polos('eeeae2'), dinding=D, dx=11); return g


def dapur_mbg(tutup=False):
    g = Bgn(); D = polos('f3f5f2'); B1 = polos('2f6ea8'); B2 = polos('7fbbe0'); atap = seng('2c5a8c'); a, b = -120, 120
    g.k(a - 3, b + 3, -10, 97, 0, 7, BETON); g.k(a, b, 0, 94, 7, 60, D)
    g.k(a - .5, b + .5, -.8, 0, 7, 17, B1); g.k(a - .5, b + .5, -.8, 0, 17, 19, B2); g.k(a - .5, b + .5, -.8, 0, 55, 58, B2)
    # kiri: ruang kemas, jendela lebar berkasa dan meja stainless tempat ompreng
    g.k(-108, -44, -1.4, 0, 27, 49, JENDELA if tutup else KACAB); [g.k(x - 1, x + 1, -2, -1.4, 27, 49, PUTIH) for x in (-108, -87, -65, -44)]; g.k(-110, -42, -2, 0, 25, 27, PUTIH); g.k(-110, -42, -2, 0, 49, 51, PUTIH)
    if not tutup:
        g.k(-108, -44, -11, -2, 20, 22, KROM); [g.k(x, x + 1.6, -10, -9, 7, 20, KROM) for x in (-107, -77, -47)]
        for x in (-104, -94, -84, -74): [g.k(x, x + 8, -10, -4, 22 + i * 1.7, 23.2 + i * 1.7, KROM) for i in range(5 + (x // 10) % 3)]
        g.k(-62, -48, -10, -4, 22, 29, polos('2f6ea8'))
    # tengah: portal dengan papan nama
    g.k(-44, 44, -14, 16, 60, 92, D); g.k(-46, 46, -15, 17, 92, 96, B1); g.k(-46, 46, -15, 0, 57, 61, B1)
    for x in (-40, 40): g.k(x - 3, x + 3, -14, -8, 7, 58, D); g.k(x - 3.4, x + 3.4, -14.4, -7.6, 7, 17, B1)
    g.k(-20, 20, -1.6, 0, 7, 46, GELAPB if not tutup else KACAB); g.k(-20, -1, -2, 0, 7, 46, KACAB); g.k(-22, 22, -2.4, 0, 46, 49, PUTIH); g.k(-1, 1, -2.6, 0, 7, 46, PUTIH); g.k(-24, 24, -22, -10, 0, 4, SEMEN)
    g.bagian(); g.elips((-32, -15, 77), (8, 1.6, 8), B1); g.elips((-32, -16, 77), (5.6, 1.4, 5.6), polos('ffffff')); g.elips((-32, -17, 76), (3.4, 1.2, 2.2), polos('e8a53a')); g.elips((-31, -17.4, 79), (2.0, 1, 1.6), polos('4f9a4a'))
    g.tulis += [(10, -15, 86, 'DAPUR MBG', rgb('1f4f80')), (10, -15, 78.6, 'SPPG SOTEK', rgb('2f6ea8')), (10, -15, 71, 'MAKAN BERGIZI', rgb('4a5a66')), (10, -15, 64.6, 'GRATIS', rgb('c8503c'))]
    # kanan: pintu muat, kanopi baja, dan kerat makanan
    gulung(g, 74, 7, 50, 44, 0, '8fa3b0', 0. if tutup else .72)
    if not tutup: g.k(50, 98, 4, 5, 7, 40, GELAPB); g.barang(52, 72, -5, 7, 6, 5, 17, ('2f6ea8', 'dfe6e6', '7fbbe0')); g.barang(80, 97, -5, 7, 9, 5, 12, ('dfe6e6', '2f6ea8'))
    L = math.hypot(26, 5); g.bagian(); g.segi([(44, -26, 53), (104, -26, 53), (104, 0, 58), (44, 0, 58)], seng('2c5a8c'), [(0, 0), (60, 0), (60, L), (0, L)], (0, -5 / L, 26 / L)); g.k(44, 104, -27, -25.6, 50.6, 53.4, PUTIH); [g.k(x - 1, x + 1, -25, -23, 0, 51, KROM) for x in (47, 101)]; g.k(44, 104, -14, 0, 0, 7, SEMEN)
    # tabung gas dalam kerangkeng di ujung kanan
    for i in range(3): g.bagian(); g.silinder((108 + i * 5, -6, 7), (108 + i * 5, -6, 19), 2.6, polos('4f9a58' if i % 2 else 'd9742f'), 10); g.k(107 + i * 5, 109 + i * 5, -7, -5, 19, 21, KROM)
    g.pelana(a - 10, b + 10, -12, 106, 60, 30, atap, 3., lis=polos('eef1ee'), dinding=D, dx=10)
    for x in (-74, -52): g.bagian(); g.silinder((x, 62, 82), (x, 62, 112), 5, KROM, 14); g.putar([(0, 7.6), (4, 1)], (x, 62, 114), (0, 0, 1), KROM, 14); g.asap.append((x, 62, 118))
    ac(g, 112, 40); return g


def kafe(tutup=False):
    """Kopi Senja: bangunan kayu dan bata ringan, dinding depan terbuka, dek kayu, papan menu, dan untaian lampu."""
    g = Bgn(); T_ = polos('3b4046'); K = kayu_cat('a87345', True, 5); a, b = -84, 84; DEK = kayu_cat('9a6d45', n=6)
    g.k(a - 4, b + 4, -40, 74, 0, 5, DEK); g.k(a - 4, b + 4, -41, -39.6, 0, 5, KAYU_P); g.k(-16, 16, -48, -40, 0, 2.6, KAYU_P)
    g.k(a, b, 34, 72, 5, 60, T_); g.k(a, a + 26, 0, 72, 5, 60, K); g.k(b - 6, b, 0, 72, 5, 60, K); g.k(a + 26, b - 6, 32, 34, 5, 56, polos('c79a6c')); g.k(a + 26, b - 6, 31.4, 32, 5, 18, kayu_cat('8a5c3a', True, 4))
    # dalam: meja saji, mesin kopi, rak cangkir, papan menu
    g.k(-46, 26, 14, 24, 5, 24, kayu_cat('c08a55', True, 4)); g.k(-48, 28, 12, 26, 24, 26, KAYU_P)
    if not tutup: g.k(-38, -20, 15, 23, 26, 38, KROM); g.k(-36, -22, 14, 15, 30, 33, HITAM); g.k(-14, -6, 15, 22, 26, 34, polos('8a2f2a')); g.barang(2, 22, 15, 26, 5, 5, 8, ('d9a05a', 'e8c08a', 'b9703a', 'f0dcb0'))
    rak(g, -44, 6, 30, 32, 2, 8, 2, 6, ('f3ead8', 'e8dcc4', 'c98a4a', '7a4a30')); g.k(12, 44, 31, 32, 32, 52, Bahan(ramp('14181c 1d2328 283036 39434a 55616a'))); [g.k(15, 15 + w, 30.4, 31, 47 - i * 4, 48.2 - i * 4, polos('e8e0c8')) for i, w in enumerate((22, 16, 24, 18))]
    for x in (52, 66): g.k(x - 4, x + 4, 26, 32, 5, 40, DAUN()) if x == 66 else g.k(x - 4, x + 4, 24, 32, 5, 14, polos('d9d0bc'))
    for x in (-40, -14, 12, 38, 62): g.k(x - .5, x + .5, 2, 3, 50, 58, HITAM); g.k(x - 3.4, x + 3.4, 0, 5, 46, 50.4, LAMPU_)                       # lampu gantung, menyala malam
    g.jendela(a + 13, 22, w=15, h=24, c='2b2f34')
    if tutup: [gulung(g, x, 5, 27, 50, 2, '54483f') for x in (-44, -16, 12, 40, 64)]
    g.k(a - 3, b + 3, -4, 76, 60, 66, T_); g.k(a - 4, b + 4, -5, 77, 66, 68, K); g.k(a + 26, b, -3, 0, 54, 60, T_)
    # pergola dan untaian lampu di atas dek
    for s in (-1, 1):
        x = s * 86; g.k(x - 1.6, x + 1.6, -38, -35, 5, 72, KAYU_P); pr = None
        for i in range(8):
            t = i / 7; q = np.array([x + (s * 30 - x) * t, -36 + 31 * t, 71 - 8 * t - 9 * math.sin(math.pi * t)])
            if pr is not None: g.bagian(); g.kapsul(pr, q, .45, .45, HITAM, 4)
            if 0 < i < 7: g.bagian(); g.elips(q - (0, 0, 2.2), (1.7, 1.7, 2.1), LAMPU_)
            pr = q
    for x in (a + 10, b - 10): g.k(x - 9, x + 9, -37, -32, 5, 11, kayu_cat('7b5b43')); [(g.bagian(), g.elips((x + o, -34.5, 15), (4.2, 3, 5), DAUN())) for o in (-5, 1, 6)]
    g.papan(8, -6, 66, 80, 14, 'KOPI SENJA', '2b2f34', 'ffd98a'); g.bagian(); g.elips((-36, -7, 73), (5, 1.4, 5), polos('f0a04a')); g.k(-42, -30, -9, -6, 66, 70, Bahan([rgb('2b2f34')] * 5, datar=True)); return g


def laundry(tutup=False):
    """Laundry Lisya: rumah toko merah muda, kaca lebar dengan deretan mesin cuci, meja terima, dan jemuran di samping."""
    g = Bgn(); D = polos('f3d3d6'); T_ = polos('d9718c'); a, b = -72, 72
    g.k(a - 3, b + 3, -14, 70, 0, 6, BETON); g.k(a, b, 14, 68, 6, 62, D); g.k(a, a + 8, 0, 68, 6, 62, D); g.k(b - 8, b, 0, 68, 6, 62, D); g.k(a, b, 0, 14, 50, 62, D); g.k(a - .5, a + 8.5, -.8, 0, 6, 18, T_); g.k(b - 8.5, b + .5, -.8, 0, 6, 18, T_)
    g.k(a + 8, b - 8, 13, 14, 6, 50, polos('bfe0e0'))
    # deret mesin cuci
    M_ = polos('eef2f2')
    for i in range(4):
        x = -50 + i * 17
        for q in (0, 1):
            z = 6 + q * 18; g.k(x - 7.6, x + 7.6, 3, 13, z, z + 17, M_); g.bagian(); g.elips((x, 2.6, z + 7.6), (5.4, 1.0, 5.4), KROM); g.elips((x, 1.9, z + 7.6), (4.0, .8, 4.0), polos(('4f8fb0', '6fb0c8', 'c86a8a', '7f9fc8')[(i + q) % 4])); g.k(x - 6, x + 1, 2.4, 3, z + 14, z + 15.6, polos('d9718c')); g.k(x + 3, x + 5.4, 2.4, 3, z + 14, z + 15.6, polos('5a6a72'))
    # meja terima dan pakaian siap ambil
    if not tutup:
        g.k(16, 44, 0, 8, 6, 22, T_); g.k(14, 46, -1, 9, 22, 24, polos('ffffff')); g.k(18, 26, 1, 6, 24, 27, polos('5fa0c0')); g.k(18, 26, 1, 6, 27, 30, polos('f0c86a')); g.k(30, 38, 1, 5, 24, 31, polos('3a4350'))
    g.k(14, 60, 9, 10, 46, 47.4, KROM); [g.k(x, x + 5, 8, 11, 30, 46, polos(c)) for x, c in zip(range(16, 58, 7), ('5b8a78', 'e8e2d0', 'c8503c', '4f7fae', 'd9a93f', '8a6aa8'))]
    if tutup: [gulung(g, x, 6, 31, 44, 0, 'c86a86') for x in (-47, -15, 17, 48)]
    awning(g, a - 2, b + 2, 60, 'd9718c', 'fbf3f0', 20, 0, 13); datar(g, a - 2, b + 2, -3, 70, 62, 'f7e6e6', 6, 'a9979c')
    g.papan(0, -6, 66, 104, 16, 'LAUNDRY LISYA', 'c25578', 'ffffff')
    for x, z, r in ((-46, 88, 5), (-38, 92, 3.4), (47, 88, 4.4), (40, 92, 2.8)): g.bagian(); g.elips((x, -6, z), (r, 1.4, r), Bahan(ramp('6fa8c0 93c6d8 bfe4ee e2f6fa ffffff'), dasar=.3))
    g.tandon(48, 46, 62, '4f8fb0'); pot(g, -62, -8, 6, 'd9718c'); ac(g, 62, 40); return g


BANGUNAN.update(kopdes=kopdes, kopdes_tutup=lambda: kopdes(True), dapur_mbg=dapur_mbg, dapur_mbg_tutup=lambda: dapur_mbg(True), kafe=kafe, kafe_tutup=lambda: kafe(True), laundry=laundry, laundry_tutup=lambda: laundry(True))

import rumah_duo          # rumah Reza Auditore dan Ladesh Gimank

if __name__ == '__main__':
    import sys
    from PIL import Image
    im = []
    for n in sys.argv[2:]:
        c, an, m, s = bangunan(n); q = c.im.copy()
        if n.endswith('_malam'): q.alpha_composite(m.im)
        im.append(q)
    W = sum(i.width for i in im) + 10 * len(im); H = max(i.height for i in im); o = Image.new('RGBA', (W, H + 10), (86, 120, 74, 255)); x = 5
    for i in im: o.alpha_composite(i, (x, H - i.height)); x += i.width + 10
    o.resize((o.width * 2, o.height * 2), 0).convert('RGB').save(sys.argv[1])
