"""Perabot dunia: pagar, rambu, lampu, jembatan, perkakas, satwa, dan benda temuan."""
from alam import *

LMP = Bahan(ramp('e0a040 f4c860 ffe49a fff4cc ffffff'), datar=True, dasar=2)
RUMPUTB = Bahan(HIJAU['muda'], None, .1)


def R(g, W=80, H=90, ox=40, oy=66, yaw=0., **a): return rupa(g, W, H, ox, oy, yaw, **a).cv


def pagar_h():
    g = Bgn()
    for x in (-15, 0, 15): g.k(x - 1.5, x + 1.5, -1.5, 1.5, 0, 17, TIANG)
    for z in (6, 12): g.k(-16.2, 16.2, -2.4, -1.2, z, z + 2.6, KAYU_P)
    return R(g)


def pagar_v():
    g = Bgn()
    for y in (-1, 15, 30): g.k(-1.5, 1.5, y - 1.5, y + 1.5, 0, 17, TIANG)
    for z in (6, 12): g.k(-1, 1, 0, 32, z, z + 2.6, KAYU_P)
    return R(g)


def pagar_bambu():
    g = Bgn(); b = Bahan(HIJAU['bambu'][:5], lambda u, v, x, y, z: np.where(np.mod(v, 7) < 1.2, -1.2, .2))
    for i in range(8): x = -14 + i * 4; g.bagian(); g.kapsul((x, 0, 0), (x, 0, 15 + (i * 5) % 4), 1.2, 1.1, b, 6)
    for z in (5, 12): g.bagian(); g.kapsul((-16, -1.6, z), (16, -1.6, z), 1, 1, b, 6)
    return R(g)


def petunjuk():
    g = Bgn(); g.k(-1.8, 1.8, -1.8, 1.8, 0, 36, TIANG); g.bagian(); P = KAYU_P
    g.segi([(-13, -2.4, 24), (10, -2.4, 24), (15, -2.4, 28.5), (10, -2.4, 33), (-13, -2.4, 33)], P, n=(0, -1, 0)); g.k(-8, 6, -3, -2.4, 27.6, 29, polos('4a3222')); return R(g)


def papan_info():
    g = Bgn()
    for x in (-19, 19): g.k(x - 1.6, x + 1.6, -1.6, 1.6, 0, 34, TIANG)
    g.k(-22, 22, -2.6, -1, 12, 33, polos('d9c9a0')); r = random.Random(3)
    for i, c in enumerate(('f2ead6', 'e9c860', 'c8dce0', 'f0b8a0')): g.k(-18 + i * 9.4, -11 + i * 9.4, -3.2, -2.6, 16 + r.uniform(0, 3), 28 + r.uniform(0, 2), polos(c)); g.k(-16.5 + i * 9.4, -12.5 + i * 9.4, -3.6, -3.2, 23, 24, polos('6a6256'))
    g.pelana(-27, 27, -9, 8, 34, 9, genteng('a04a30')); return R(g)


def papan_hutan():
    g = Bgn()
    for x in (-24, 24): g.k(x - 1.6, x + 1.6, -1.6, 1.6, 0, 30, TIANG)
    g.papan(0, -1, 13, 60, 20, '', '2f4a34'); cv = rupa(g, 100, 90, 50, 66).cv; tulis(cv, 50, 43, 'HUTAN', rgb('f3ead0')); tulis(cv, 50, 50, 'LINDUNG', rgb('d9e8b0')); return cv


def lampu():
    g = Bgn(); g.bagian(); g.silinder((0, 0, 0), (0, 0, 3), 3.4, HITAM, 10); g.kapsul((0, 0, 3), (0, 0, 58), 1.3, 1, HITAM, 8); g.kapsul((0, 0, 57), (0, -8, 60), 1, .9, HITAM, 6); g.bagian(); g.putar([(0, 5), (3, 3.8), (6, 1.4)], (0, -8.6, 57), (0, 0, 1), polos('4f6f86'), 12); g.elips((0, -8.6, 55.6), (3.8, 3.8, 2.8), LMP); return R(g, 60, 100, 30, 80)


def obor():
    g = Bgn(); g.bagian(); g.kapsul((0, 0, 0), (0, 0, 22), 1.1, 1.1, TIANG, 6); g.elips((0, 0, 24), (2, 2, 2.6), LMP); return R(g)


def sumur():
    g = Bgn(); B = Bahan(BETON.ramp, lambda u, v, x, y, z: np.where(np.mod(v, 5) < 1, -1.1, 0) + np.where(np.mod(np.floor(u * 9) + np.floor(v / 5) % 2 * .5, 1) < .12, -1, 0) + (np.floor(u * 16).astype(int) * 5 + np.floor(v / 5).astype(int) * 3) % 5 * .14 - .3); g.bagian(); g.silinder((0, 0, 0), (0, 0, 14), 13, B, 24, Bahan(ramp('0c1a22 12303c 1b4654 2f6472 5a93a0'), datar=True, dasar=-1))
    for i in range(20): a = i * TAU / 20; g.elips((math.cos(a) * 12, math.sin(a) * 12, 14), (2.6, 2.6, 1.5), BETON)
    for x in (-13, 13): g.k(x - 1.4, x + 1.4, -1.4, 1.4, 0, 40, TIANG)
    g.bagian(); g.kapsul((-13, 0, 31), (13, 0, 31), 1.6, 1.6, KAYU_P, 8); g.kapsul((3, 0, 31), (3, -1, 20), .7, .7, ANYAM, 5); g.silinder((3, -1, 14), (3, -1, 20), 3, KROM, 10); g.pelana(-19, 19, -10, 10, 38, 11, sirap('7a5a42')); return R(g, 80, 100, 40, 76)


def drum(c='3f6f94'):
    g = Bgn(); g.bagian(); g.silinder((0, 0, 0), (0, 0, 17), 6, Bahan(kain(c), lambda u, v, x, y, z: np.where((np.mod(v, 6) < 1.2), .8, np.where(np.mod(v, 6) > 5, -.8, 0))), 18, Bahan(kain(c), dasar=.6)); return R(g)


def peti():
    g = Bgn()
    for x, y, z in ((-8, 0, 0), (7, 1, 0), (-2, 3, 12)): g.k(x - 6.6, x + 6.6, y - 5, y + 6, z, z + 11.6, KAYU); g.k(x - 6.8, x + 6.8, y - 5.6, y - 5, z, z + 2, KAYU_P); g.k(x - 6.8, x + 6.8, y - 5.6, y - 5, z + 9.6, z + 11.8, KAYU_P)
    return R(g)


def karung():
    g = Bgn(); b = Bahan(ramp('6a5a42 8f7d5e b5a27d d6c6a0 efe4c6'), lambda u, v, x, y, z: np.where((np.floor(x * 1.2).astype(int) + np.floor(z * 1.2).astype(int)) % 2 == 0, .35, -.3))
    for x, y, z, q in ((-7, 0, 0, .1), (7, 1, 0, -.2), (0, 2, 7, .3)): g.bagian(); g.elips((x, y, z + 4), (8.4, 5.4, 4.6), b, rz(q)); g.k(x - 3, x + 3, y - 5.4, y - 4.8, z + 2.4, z + 6, polos('4f8f5a'))
    return R(g)


def gerobak():
    g = Bgn(); G = polos('3f7f62'); g.bagian(); g.segi([(-12, -7, 16), (12, -7, 16), (8, -5, 7), (-8, -5, 7)], G, n=(0, -1, .3)); g.segi([(12, -7, 16), (12, 7, 16), (8, 5, 7), (8, -5, 7)], G, n=(1, 0, .3)); g.segi([(-12, -7, 16), (12, -7, 16), (12, 7, 16), (-12, 7, 16)], Bahan(G.ramp, dasar=-1), n=(0, 0, 1)); roda(g, (13, 0, 5), 5, 1.6, 0) if False else (g.bagian(), g.silinder((13, -1.4, 5), (13, 1.4, 5), 5, KARET, 14, PELEK))
    for y in (-5, 5): g.bagian(); g.kapsul((8, y, 8), (-24, y, 14), 1, 1, KAYU_P, 6); g.kapsul((-8, y, 9), (-9, y, 0), .9, .9, HITAM, 5)
    return R(g)


def tumpuk_tbs(n=1):
    g = Bgn(); muatan_di(g, -16 * n, 16 * n, -8, 8, 0, 5.4, 3 + (n > 1), 3); return R(g, 110, 90, 55, 66)


def jemuran():
    g = Bgn()
    for x in (-29, 29): g.bagian(); g.kapsul((x, 0, 0), (x, 0, 32), 1.3, 1.1, TIANG, 6); g.kapsul((x, -5, 31), (x, 5, 31), .9, .9, TIANG, 5)
    g.bagian(); g.kapsul((-29, 0, 30), (29, 0, 30), .8, .8, PUTIH, 4)
    for x, w, h, c in ((-19, 12, 17, 'c8503c'), (-5, 11, 21, '4f7f9c'), (9, 13, 15, 'e8dcc0'), (22, 9, 19, '5f8f5a')): g.k(x - w / 2, x + w / 2, -.8, .8, 30 - h, 30.6, Bahan(kain(c), lambda u, v, x, y, z: np.where(np.mod(u, 5) < 1.4, -.6, .15)))
    return R(g)


def bangku():
    g = Bgn(); g.k(-17, 17, -4, 5, 9, 11.4, KAYU_P); g.k(-17, 17, 5, 6.4, 13, 22, KAYU_P)
    for x in (-13, 13): g.k(x - 1.5, x + 1.5, -3, -.4, 0, 9, HITAM); g.k(x - 1.5, x + 1.5, 4, 6, 0, 22, HITAM)
    return R(g)


def bendera(f=0):
    g = Bgn(); g.k(-6, 6, -5, 5, 0, 5, BETON); g.bagian(); g.kapsul((0, 0, 5), (0, 0, 78), 1.1, .8, KROM, 6); g.elips((0, 0, 79), (1.6, 1.6, 1.6), polos('e8c860'))
    for z0, z1, c in ((69, 77, 'cf2f2c'), (61, 69, 'f4f0e6')):
        g.bagian(); T, U, F, N = [], [], [], []
        for i in range(9): x = 1 + i * 3; y = -math.sin(i * .8 - f * TAU / 4) * i * .32; dz = -i * .18 + math.sin(i * .9 - f * TAU / 4) * .5; T += [(x, y, z0 + dz), (x, y, z1 + dz)]; U += [(i, 0), (i, 1)]; n = np.array([.5 * math.cos(i * .8 - f * TAU / 4), -1, .3]); n /= np.linalg.norm(n); N += [n, n]
        for i in range(8): a = i * 2; F += [(a, a + 2, a + 3), (a, a + 3, a + 1)]
        g._add(np.array(T, float), np.array(N), np.array(U, float), np.array(F), polos(c))
    return R(g, 90, 110, 30, 92)


def papan_jembatan(rusak=False, arah='h'):
    """Papan lantai jembatan 32x32, memanjang tegak lurus arah jalan."""
    cv = Cv(32, 32); r = random.Random(5 if not rusak else 9); P = ramp('4a3527 66493a 87644a a98462 c7a37c')
    for i in range(4):
        d = r.choice((0, 0, 1, -1)); x = i * 8
        for yy in range(32):
            for xx in range(8): k = 2 + (d if xx in range(1, 7) else 0) + (1 if xx == 1 else 0); cv.px(x + xx, yy, P[0] if xx == 7 else P[max(0, min(4, k - (1 if (yy * 3 + i * 7 + xx) % 23 == 0 else 0)))])
        for yy in (3, 28): cv.px(x + 3, yy, P[0]); cv.px(x + 4, yy, P[4])
        if rusak and i in (1, 2): A = cv.arr(); a, b = ((10, 32), (0, 20))[i - 1]; A[a:b, x:x + 8] = 0; cv.setarr(A); 
    if arah == 'v': cv = Cv(32, 32).setarr(np.rot90(cv.arr()).copy())
    return cv


def rel_jembatan(besi=False):
    g = Bgn(); a = polos('c98a3a') if besi else KAYU_P; b = polos('6f8a8c') if besi else TIANG
    for x in (-15, 1): g.k(x - 1.8, x + 1.8, -1.6, 1.6, -6, 20, b)
    for z in (9, 16): g.k(-16.2, 16.2, -2.6, -1.2, z, z + 2.8, a)
    return R(g)


def rangka_jembatan():
    """Rangka baja jembatan kendaraan, satu ruas 64 px."""
    g = Bgn(); S = polos('5f8a7c')
    for z in (0, 46): g.k(-32.4, 32.4, -2, 2, z, z + 4.4, S)
    for x in (-32, 0): g.k(x - 1.8, x + 1.8, -2, 2, 0, 48, S)
    for a, b in ((-32, 0), (0, 32)): g.bagian(); g.kapsul((a, -1, 3), (b, -1, 47), 1.6, 1.6, S, 6); g.kapsul((a, -1, 47), (b, -1, 3), 1.6, 1.6, S, 6)
    return R(g, 100, 90, 50, 66)


def palang():
    g = Bgn(); W_ = Bahan(kain('e8a23a'), lambda u, v, x, y, z: np.where(np.mod(x + z, 10) < 5, -3.4, .4))
    for x in (-14, 14): g.k(x - 1.6, x + 1.6, -1.6, 1.6, 0, 24, TIANG)
    for z in (9, 18): g.k(-20, 20, -2.8, -1.4, z, z + 5, W_)
    return R(g)


def klotok():
    q = Bgn(); L = [(-42, 3, 14), (-34, 11, 9), (-10, 14, 6), (22, 13, 7), (38, 7, 12), (46, 1, 18)]; H = Bahan(ramp('35231a 543a2a 7b5840 a37c5a c9a27c'), papan(4)); q.bagian(); T = []; N = []; U = []; F = []
    for x, w, z in L:
        for y, zz, n in ((-w * .5, z - 9, (0, -.8, -.6)), (-w, z, (0, -1, .1)), (w, z, (0, 1, .1)), (w * .5, z - 9, (0, .8, -.6))): T.append((x, y, zz)); N.append(np.array(n) / np.linalg.norm(n)); U.append((x, zz))
    for i in range(5):
        for j in range(3): a = i * 4 + j; F += [(a, a + 4, a + 5), (a, a + 5, a + 1)]
    q._add(np.array(T, float), np.array(N, float), np.array(U, float), np.array(F), H); q.bagian()
    for i in range(5): a, b = L[i], L[i + 1]; q.segi([(a[0], -a[1], a[2]), (b[0], -b[1], b[2]), (b[0], b[1], b[2]), (a[0], a[1], a[2])], KAYU_P, n=(0, 0, 1)); q.kapsul((a[0], -a[1], a[2]), (b[0], -b[1], b[2]), 1, 1, polos('c8503c'), 6); q.kapsul((a[0], a[1], a[2]), (b[0], b[1], b[2]), 1, 1, polos('c8503c'), 6)
    q.k(-26, 18, -9, 9, 8, 26, polos('dfe2d2'))
    for x in (-18, -4, 10): q.k(x - 4, x + 4, -9.6, -9, 14, 22, JENDELA)
    q.k(-30, 22, -12, 12, 26, 28.4, polos('4f7f9c')); return R(q, 130, 90, 65, 60)


def perahu_tambat():
    from kendaraan import kendaraan as kd
    return kd('perahu', 4, 0)


def teratai(b=0):
    cv = Cv(40, 24); r = random.Random(b + 3); G = HIJAU['muda']
    for i in range(3 + b):
        x, y, w = r.uniform(8, 32), r.uniform(6, 18), r.uniform(4, 6.4); cv.ell(x, y + .8, w, w * .6, HIJAU['tua'][1]); cv.ell(x, y, w, w * .6, G[2]); cv.ell(x - 1, y - .6, w * .6, w * .34, G[3]); cv.line(x, y, x + w * .8, y - w * .3, HIJAU['tua'][1])
    x, y = r.uniform(12, 28), r.uniform(8, 14)
    if b != 1: cv.ell(x, y, 3, 2.2, rgb('d86a94')); cv.ell(x, y - 1, 2.2, 1.6, rgb('f4b0c8')); cv.px(x, y - 1, rgb('fff0a8'))
    return cv


# ------------------------------------------------------------------ kerja kebun dan benda temuan
def lubang():
    g = Bgn(); r = random.Random(2)
    for i in range(16): a = i * TAU / 16; g.bagian(); g.elips((math.cos(a) * 11, math.sin(a) * 9, .4), (3.8, 3.2, 2.6 + r.uniform(0, 1.4)), Bahan(RP['soil'], dasar=r.choice((-.4, 0, .3))))
    g.bagian(); g.elips((0, 0, -.6), (9, 7, .8), Bahan(ramp('1c1210 2a1a14 3b251a 4b3022 5c3c2a'), datar=True)); return R(g, 50, 50, 25, 30)


def hama():
    """Ulat api di pelepah: tanda serangan di pangkal pokok."""
    g = Bgn(); b = Bahan(ramp('4a5a1c 7a8a24 aab83a d6da62 f6f2a4'), lambda u, v, x, y, z: np.where(np.mod(x, 3) < 1, -1.4, .2))
    for x, y, q in ((-9, -2, .3), (6, -5, -.5), (1, 4, 1.2)): g.bagian(); d = np.array([math.cos(q), math.sin(q), 0]); [g.elips(np.array([x, y, 2.2 + math.sin(i * 1.3) * .8]) + d * (i - 2) * 2.2, (1.9, 1.9, 2), b) for i in range(5)]; g.elips(np.array([x, y, 2.6]) + d * 6, (1.8, 1.8, 1.8), polos('b8402c'))
    return R(g, 50, 50, 25, 30)


def tikus():
    g = Bgn(); b = Bahan(ramp('3a2f2a 584840 7a665a 9c877a bfab9c')); g.bagian(); g.elips((0, 0, 3), (6, 3.4, 3.2), b); g.elips((6, 0, 3.4), (3, 2.2, 2.2), b); g.elips((7, -1.6, 5.4), (1.2, .8, 1.2), polos('d99a90')); g.kapsul((-6, 0, 2), (-14, 1, 3), .9, .6, polos('c08a80'), 5); return R(g, 50, 40, 25, 26)


def tph():
    """Tempat pengumpulan hasil: pelataran kecil di tepi jalan kebun."""
    g = Bgn(); g.k(-22, 22, -10, 14, 0, 3, BETON); g.k(-1.4, 1.4, 14, 17, 0, 26, TIANG); g.papan(0, 14, 18, 22, 10, 'TPH', '9a4a2a'); return R(g)


def sampah():
    g = Bgn(); g.bagian(); g.silinder((-7, 0, 2), (2, 3, 2), 2.2, Bahan(kain('7fb0c0'), dasar=.5), 8); g.kapsul((2, 3, 2), (4, 3.6, 2), 1, 1, polos('c8473c'), 6); g.elips((7, -2, 2.4), (5, 3.4, 2.8), polos('e8e4dc')); g.k(-3, 3, -7, -3, 0, 4, polos('d9a93f')); g.bagian(); g.elips((9, 4, 1.6), (3, 2, 1.8), polos('4f7f9c')); return R(g, 50, 44, 25, 28)


def madu():
    g = Bgn(); b = Bahan(ramp('6a3f12 9c651c cf9430 ecbf52 fbe08c'), papan(3)); g.bagian(); g.elips((0, 0, 9), (7.4, 6.6, 9), b); g.elips((1, -6, 7), (1.8, 1, 1.8), HITAM); return R(g, 50, 50, 25, 36)


def damar():
    g = Bgn(); b = Bahan(ramp('6e3412 a55c1c d98f2e f6bf5a fff0b4'), kaca)
    for x, y, h, q in ((-5, 1, 11, -.2), (2, -2, 14, .1), (7, 2, 9, .3)): g.bagian(); g.putar([(0, 3.6), (h * .55, 3), (h, .4)], (x, y, 0), (math.sin(q), 0, math.cos(q)), b, 6)
    return R(g, 50, 50, 25, 36)


def rotan():
    g = Bgn(); b = Bahan(ramp('5c431f 8a6a38 b8904e d9b878 f0dba8'))
    for z, r in ((1.4, 9), (3.8, 8.4), (6.2, 8.8)):
        g.bagian(); P = [(math.cos(a) * r, math.sin(a) * r, z) for a in np.linspace(0, TAU, 17)]
        for i in range(16): g.kapsul(P[i], P[i + 1], 1.4, 1.4, b, 6)
    g.bagian(); g.kapsul((8, -3, 4), (17, -6, 9), 1.2, .9, b, 6); return R(g, 60, 50, 30, 34)


def jamur():
    g = Bgn()
    for x, y, h, r, c in ((-6, 1, 6, 4.4, 'c8503c'), (3, -2, 9, 5.4, 'd9783c'), (9, 3, 5, 3.4, 'a83a34')): g.bagian(); g.kapsul((x, y, 0), (x, y, h), 1.5, 1.2, PUTIH, 8); g.putar([(-.6, r), (r * .4, r * .8), (r * .72, .4)], (x, y, h), (0, 0, 1), Bahan(kain(c), lambda u, v, x, y, z: np.where((np.floor(u * 7).astype(int) + np.floor(v).astype(int)) % 4 == 0, 1.6, 0)), 14)
    return R(g, 50, 50, 25, 36)


def ember():
    g = Bgn(); g.bagian(); g.putar([(0, 3.8), (8, 5)], (0, 0, 0), (0, 0, 1), KROM, 14); g.putar([(0, 0), (.01, 4.4)], (0, 0, 7), (0, 0, 1), Bahan(ramp('16384a 215a70 3a8298 6fb2c0 b4dfe0'), datar=True), 14); return R(g, 40, 40, 20, 28)


def keranjang(c='d9742f'):
    g = Bgn(); g.bagian(); g.putar([(0, 5.6), (7, 7.4)], (0, 0, 0), (0, 0, 1), ANYAM, 16); r = random.Random(sum(map(ord, c)))
    for i in range(9): a = i * 2.4; q = 1.9 * math.sqrt(i); g.elips((math.cos(a) * q, math.sin(a) * q, 8), (2.5, 2.5, 2.3), polos(c))
    return R(g, 40, 40, 20, 28)


def pohon_tumbang():
    g = Bentuk(); k = KULITKAYU['coklat']; g.bagian(); g.silinder((-46, 6, 6), (30, -4, 6), 6.6, k, 14, Bahan(ramp('7a5c3a 9c7a4e c09a66 dcbd88 f0dcae'))); b = DAUNB['hutan']; rn = random.Random(4); tajuk(g, [(36 + rn.uniform(-10, 16), rn.uniform(-12, 10), 11 + rn.uniform(-2, 7), 13, .8) for _ in range(6)], b, rn); h = rupa(g, 150, 100, 75, 66, garis=False, tepi=.34); daunkan(h, [b], rn, .14, .5); rapih(h); garis_luar(h.cv, g, h.I, .34); return h.cv


def kerucut():
    g = Bgn(); g.k(-5, 5, -5, 5, 0, 1.6, HITAM); g.bagian(); g.putar([(0, 4), (12, .8)], (0, 0, 1.6), (0, 0, 1), Bahan(kain('e0672a'), lambda u, v, x, y, z: np.where((z > 6) & (z < 9.4), 2.4, 0)), 12); return R(g, 40, 40, 20, 30)


def api(f=0):
    cv = Cv(28, 34); C = [rgb(c) for c in ('a82a1a', 'e0582a', 'f6a03a', 'fde07a', 'fffbe0')]; ys, xs = np.mgrid[0:34, 0:28]; A = cv.arr(); n = vnoise(64, 64, 6, 4); t = f * 5
    for k, (w, h) in enumerate(((11, 30), (8.6, 24), (6, 17), (3.6, 10), (1.8, 5))):
        q = (32 - ys) / h; o = (n[(ys * 1 + t * 3) % 64, xs] - .5) * 9 * np.clip(q, 0, 1); m = (np.abs(xs - 13.5 + o) < w * np.sqrt(np.clip(1 - q, 0, 1)) * np.clip(.55 + q * 1.4, 0, 1)) & (q > 0) & (q < 1); A[m] = (*C[k], 255)
    return cv.setarr(A)


# ------------------------------------------------------------------ satwa (menghadap kanan)
def ayam(f=0, c='a5502f', patuk=0):
    g = Bentuk(); b = Bahan(kain(c), lambda u, v, x, y, z: np.where(np.floor(u * 12 + v * 5).astype(int) % 3 == 0, -.6, .2)); s = math.sin(f * TAU / 4) * 2
    for y, q in ((-1.4, s), (1.4, -s)): g.kapsul((0, y, 4), (q, y, .4), .8, .8, polos('e0a03a'), 5); g.kapsul((q, y, .4), (q + 1.6, y, .4), .8, .6, polos('e0a03a'), 5)
    g.bagian(); g.elips((0, 0, 6.4), (5, 3.2, 3.6), b, ry(-.2)); g.kapsul((-3.6, 0, 8), (-7.4, 0, 12), 2.2, 1.6, Bahan(kain('2c4a44')), 7); h = np.array([4.4, 0, 11.4]) if not patuk else np.array([6.6, 0, 3.4]); g.kapsul((3, 0, 7.6), h, 2.2, 1.8, b, 7); g.elips(h, (2, 1.8, 2), b); g.elips(h + (0, 0, 2.2), (1.7, .9, 1.4), polos('d0302c')); g.kapsul(h + (1.6, 0, 0), h + (3.4, 0, -.4), .9, .6, polos('e8b04a'), 5)
    return rupa(g, 40, 36, 20, 28, -.25).cv


def kaki4(g, L, W_, H, b, s, r=1.3, k=None):
    for x, y, q in ((L, -W_, 1), (L, W_, -1), (-L, -W_, -1), (-L, W_, 1)): d = s * q; g.bagian(); g.kapsul((x, y, H), (x + d * .4, y, H * .5), r * 1.2, r, b, 6); g.kapsul((x + d * .4, y, H * .5), (x + d, y, .9), r, r * .9, k or b, 6)


def sapi(f=0, makan=0):
    g = Bentuk(); b = Bahan(ramp('4a2c1c 70452b 9a643f bf8759 deb084')); s = math.sin(f * TAU / 4) * 4; kaki4(g, 12, 4, 14, b, s, 1.9, Bahan(ramp('8f7f6a b0a088 cfc0a6 e6dac2 f6eedc'))); g.bagian(); g.elips((0, 0, 19), (17, 7.4, 8), b); g.elips((-9, 0, 20), (8, 7, 7.4), b); g.elips((9, 0, 22), (7.6, 6.4, 7), b)
    h = np.array([22, 0, 27]) if not makan else np.array([23, 0, 8]); g.kapsul((12, 0, 23), h, 5, 3.6, b, 9); g.bagian(); g.kapsul(h, h + ((7, 0, -3) if not makan else (4, 0, -5)), 3.8, 2.6, b, 9); g.elips(h + ((8, 0, -3.6) if not makan else (4.6, 0, -6)), (2.2, 2.2, 2), polos('e0c8b0')); g.kapsul((-16, 0, 23), (-19 - s * .3, 0, 10), .9, .8, b, 5); g.elips((-19 - s * .3, 0, 9), (1.4, 1.4, 2.4), HITAM)
    for y in (-3, 3): g.kapsul(h + (0, y, 2.6), h + (1.4, y * 1.7, 6.4), 1, .7, polos('e8dfc8'), 5); g.elips(h + (-1, y * 1.7, 1.6), (1.2, 2.6, 1.4), b)
    return rupa(g, 90, 70, 40, 56, -.18).cv


def kucing(f=0, duduk=0, c='d9883f'):
    g = Bentuk(); b = Bahan(kain(c), lambda u, v, x, y, z: np.where(np.mod(x + np.sin(z) * .6, 4) < 1.3, -.9, .2)); s = math.sin(f * TAU / 4) * 2.4
    if duduk: g.bagian(); g.elips((0, 0, 4.4), (3.6, 3, 4.6), b, ry(-.3)); g.kapsul((3, -1.2, 5), (3.4, -1.2, .6), 1, .9, b, 6); g.kapsul((-3, 0, 1.4), (-5, -4, 1.2), 1, .8, b, 5); h = np.array([3, 0, 10.6])
    else: kaki4(g, 4.4, 1.4, 4.6, b, s, .9); g.bagian(); g.elips((0, 0, 6), (6.4, 2.6, 2.8), b); g.kapsul((-6, 0, 6.6), (-10, 0, 11 + s * .4), 1, .8, b, 5); h = np.array([7.6, 0, 8.6])
    g.bagian(); g.elips(h, (2.8, 2.6, 2.6), b); [g.putar([(0, 1), (2.2, .2)], h + (0, y, 1.8), (0, 0, 1), b, 5) for y in (-1.5, 1.5)]; return rupa(g, 40, 36, 20, 28, -.3).cv


def bangau(f=0, terbang=0):
    g = Bentuk(); b = PUTIH
    if terbang:
        w = math.sin(f * TAU / 4); g.elips((0, 0, 12), (6, 2.2, 2.4), b); g.kapsul((5, 0, 13), (11, 0, 14.4), 1.2, 1, b, 6); g.kapsul((11, 0, 14.4), (15, 0, 14), .9, .6, polos('e0a03a'), 5); g.kapsul((-6, 0, 12), (-13, 0, 12.4), .8, .7, HITAM, 5)
        for y in (-1, 1): g.bagian(); g.segi([(3, y * 1.6, 13), (-3, y * 1.6, 13), (-4, y * 8, 13 + w * 5), (2, y * 8, 13 + w * 5)], b, n=(0, 0, 1)); g.segi([(2, y * 8, 13 + w * 5), (-4, y * 8, 13 + w * 5), (-5, y * 15, 13 + w * 8)], Bahan(b.ramp, dasar=-.6), n=(0, 0, 1))
    else:
        for y in (-1, 1): g.kapsul((0, y, 9), (y * .6, y, .5), .8, .8, HITAM, 5)
        g.bagian(); g.elips((-1, 0, 12), (6, 2.6, 3), b, ry(.15)); P = [(3.6, 0, 13), (6, 0, 17), (4.6, 0, 21), (6.4, 0, 24)] if f % 4 < 3 else [(3.6, 0, 13), (8, 0, 13), (11, 0, 9), (13, 0, 5)]
        for i in range(3): g.kapsul(P[i], P[i + 1], 1.3, 1.1, b, 6)
        g.kapsul(P[3], np.array(P[3]) + ((5, 0, -.6) if f % 4 < 3 else (2, 0, -4)), 1, .6, polos('e0a03a'), 5)
    return rupa(g, 60, 50, 28, 40, -.2).cv


def enggang(f=0):
    g = Bentuk(); w = math.sin(f * TAU / 4); g.elips((0, 0, 14), (8, 3, 3.2), HITAM); g.kapsul((-7, 0, 14), (-18, 0, 13.6), 2.6, 2.4, PUTIH, 8); g.kapsul((-11, 0, 14), (-14, 0, 13.8), 2.8, 2.7, HITAM, 8); g.kapsul((7, 0, 15), (11, 0, 16), 2.2, 2.2, HITAM, 7); g.bagian(); g.kapsul((12, 0, 16), (18, 0, 14.4), 1.6, .7, polos('e8a83a'), 6); g.kapsul((11, 0, 18.4), (15, 0, 18.8), 1.4, 1, polos('d8502c'), 6)
    for y in (-1, 1): g.bagian(); g.segi([(5, y * 2, 15), (-4, y * 2, 15), (-6, y * 13, 15 + w * 8), (3, y * 13, 15 + w * 8)], HITAM, n=(0, 0, 1)); g.segi([(3, y * 13, 15 + w * 8), (-6, y * 13, 15 + w * 8), (-7, y * 22, 15 + w * 12), (-2, y * 22, 15 + w * 12)], PUTIH, n=(0, 0, 1))
    return rupa(g, 70, 70, 35, 48, -.2).cv


def bekantan(f=0):
    g = Bentuk(); b = Bahan(ramp('5a2f1a 8a4d2a b87440 d99c62 f0c694')); p = Bahan(ramp('6a6258 8f867a b3aa9c d2cabb eae4d8')); g.elips((0, 0, 7), (5, 4.4, 6.4), b); g.elips((2.4, 0, 6), (3.6, 3.6, 4.6), polos('e0c8a0')); g.kapsul((1, -3.6, 4), (7, -4, 2), 1.6, 1.3, p, 6); g.kapsul((1, 3.6, 4), (7, 4, 2), 1.6, 1.3, p, 6); a = math.sin(f * TAU / 4); g.kapsul((2, -4, 11), (7, -4, 8 + a * 2.4), 1.4, 1.1, p, 6); g.kapsul((2, 4, 11), (6, 3.6, 6), 1.4, 1.1, p, 6); g.kapsul((-4, 0, 3), (-9, 2, 0), 1, .9, p, 5); g.bagian(); g.elips((1.4, 0, 16), (4, 3.8, 3.8), b); g.elips((4, 0, 15.4), (2, 2.6, 2.8), polos('d99a78')); g.kapsul((5.6, 0, 15.6), (7, 0, 12.6), 1.2, 1.5, polos('d08a68'), 6); return rupa(g, 44, 40, 20, 30, -.45).cv


def ikan(f=0): cv = Cv(16, 10); cv.ell(7, 5, 4.4, 2.2, rgb('1d4a5a')); cv.poly([(3, 5), (0, 2 + f % 2), (0, 7 + f % 2)], rgb('1d4a5a')); return cv


def perabot():
    o = {}; S = (40, 66); A = lambda n, c, a=S: o.__setitem__(n, (c, a))
    for n in ('pagar_h', 'pagar_v', 'pagar_bambu', 'petunjuk', 'papan_info', 'obor', 'peti', 'karung', 'gerobak', 'jemuran', 'bangku', 'palang', 'tph'): A(n, globals()[n]())
    A('rel_jembatan', rel_jembatan()); A('rel_besi', rel_jembatan(True)); A('rangka_jembatan', rangka_jembatan(), (50, 66)); A('papan_hutan', papan_hutan(), (50, 66)); A('lampu', lampu(), (30, 80)); A('sumur', sumur(), (40, 76)); A('drum', drum()); A('drum_merah', drum('b8402c')); A('tumpuk_tbs', tumpuk_tbs(), (55, 66)); A('tumpuk_tbs_besar', tumpuk_tbs(2), (55, 66))
    for f in range(4): A(f'bendera/{f}', bendera(f), (30, 92)); A(f'api/{f}', api(f), (14, 32))
    A('papan_jembatan', papan_jembatan(), (0, 0)); A('papan_rusak', papan_jembatan(True), (0, 0)); A('papan_dermaga', papan_jembatan(False, 'v'), (0, 0)); A('klotok', klotok(), (65, 60)); A('teratai0', teratai(0), (20, 12)); A('teratai1', teratai(1), (20, 12)); A('teratai2', teratai(2), (20, 12))
    A('lubang', lubang(), (25, 30)); A('hama', hama(), (25, 30)); A('tikus', tikus(), (25, 26)); A('sampah', sampah(), (25, 28)); A('madu', madu(), (25, 36)); A('damar', damar(), (25, 36)); A('rotan', rotan(), (30, 34)); A('jamur', jamur(), (25, 36)); A('ember', ember(), (20, 28)); A('keranjang0', keranjang(), (20, 28)); A('keranjang1', keranjang('6f9f48'), (20, 28)); A('keranjang2', keranjang('c8503c'), (20, 28)); A('pohon_tumbang', pohon_tumbang(), (75, 66)); A('kerucut', kerucut(), (20, 30)); A('tunggul_sawit', tunggul_sawit(), (60, 70))
    for i, c in enumerate(('a5502f', 'e6e0d0', '4a3a34')):
        for f in range(4): A(f'ayam{i}/jalan/{f}', ayam(f, c), (20, 28))
        A(f'ayam{i}/patuk/0', ayam(0, c), (20, 28)); A(f'ayam{i}/patuk/1', ayam(0, c, 1), (20, 28))
    for f in range(4): A(f'sapi/jalan/{f}', sapi(f), (40, 56)); A(f'kucing/jalan/{f}', kucing(f), (20, 28)); A(f'bangau/terbang/{f}', bangau(f, 1), (28, 40)); A(f'bangau/diam/{f}', bangau(f), (28, 40)); A(f'enggang/terbang/{f}', enggang(f), (35, 48)); A(f'bekantan/diam/{f}', bekantan(f), (20, 30))
    A('sapi/makan/0', sapi(0, 1), (40, 56)); A('sapi/makan/1', sapi(1, 1), (40, 56)); A('kucing/duduk/0', kucing(0, 1), (20, 28)); A('ikan/0', ikan(0), (8, 5)); A('ikan/1', ikan(1), (8, 5)); return o
