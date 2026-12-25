"""Bedengan sayur dengan empat tahap tumbuh, pojok baca, dan perlengkapan acara warga."""
from perabot_acara import *
from kota import _bising

TANAH = Bahan(ramp('3a2620 4f342a 684536 80573f 9a6e4e'), lambda u, v, x, y, z: _bising(x * .7, y * .7, .7) * 1.6)
BASAH = Bahan(ramp('241812 34221b 452e24 573b2c 6a4a36'), lambda u, v, x, y, z: _bising(x * .7, y * .7, .7) * 1.5)
PAPAN_ = Bahan(ramp('4d3221 6b4730 87603e a47a50 bd9666'), lambda u, v, x, y, z: np.where(np.mod(x * .32, 7) < .4, -1.4, .2))
HJ1, HJ2, HJ3 = polos('4c8f3e'), polos('6fb14c'), polos('3a7a3c')
SX, SY = (-15.5, -9, -2.6, 3.8, 10.2, 16), (-2.6, 2.2)


def bedeng(basah):
    g = Bgn(); g.k(-22, 22, -9, 9, 0, 5, PAPAN_); g.k(-20, 20, -7.4, 7.4, 4, 5.8, BASAH if basah else TANAH); r = random.Random(3)
    for i in range(18): x, y = r.uniform(-18, 18), r.uniform(-6, 6); g.bagian(); g.elips((x, y, 5.8), (r.uniform(1.4, 2.6), 1.4, .8), BASAH if basah else TANAH)
    for x in (-21, 21): g.k(x - 1, x + 1, -10, -8, 0, 7, polos('6b4730'))
    return R(g, 60, 60, 30, 40)


def _daun(g, a, dx, dy, dz, w, b): g.bagian(); g.elips((a[0] + dx * .5, a[1] + dy * .5, a[2] + dz * .5), (max(.7, abs(dx) * .62 + w * .3), max(.7, abs(dy) * .62 + w * .3), max(.6, dz * .5)), b)


def bayam(t):
    g = Bgn(); r = random.Random(11)
    for y in SY:
        for x in SX:
            x_, y_, k = x + r.uniform(-.8, .8), y + r.uniform(-.6, .6), (1.0, 1.6, 2.3, 3.1)[t - 1]
            for i in range((2, 4, 6, 7)[t - 1]):
                a = i * 2.4 + x; g.bagian(); g.elips((x_ + math.cos(a) * k * .9, y_ + math.sin(a) * k * .7, 6 + k * (.8 + .5 * (i % 3))), (k * .8 + .3, k * .7 + .3, k * .55 + .3), (HJ1, HJ2, HJ3)[i % 3])
            if t == 4: g.bagian(); g.elips((x_, y_, 6 + k * 2.1), (1.5, 1.4, 1.3), polos('9ad05c'))
    return R(g, 60, 60, 30, 40)


def kacang(t):
    g = Bgn(); r = random.Random(5); tinggi = (3, 11, 20, 24)[t - 1]
    if t > 1:
        for x in (-15, -5, 5, 15): g.bagian(); g.kapsul((x, -4, 5), (x + 2.4, 0, 27), .6, .5, BAMBU(), 5); g.bagian(); g.kapsul((x + 4.8, 4, 5), (x + 2.4, 0, 27), .6, .5, BAMBU(), 5)
        g.bagian(); g.kapsul((-14, 0, 26.6), (18.6, 0, 26.6), .6, .6, BAMBU(), 5)
    for x in (-13, -3, 7, 17):
        n = (2, 9, 20, 24)[t - 1]
        for i in range(n):
            z = 6 + tinggi * (i + .4) / n; s = 1.3 if t == 1 else 2.3; g.bagian(); g.elips((x + r.uniform(-3.4, 3.4) * min(1, z / 14), r.uniform(-3.4, 2), z), (s, s * .7, s * .8), (HJ1, HJ2, HJ3)[i % 3])
        if t == 4:
            for i in range(5): z = r.uniform(12, 24); q = x + r.uniform(-4, 4); g.bagian(); g.kapsul((q, -4, z), (q + .5, -4.4, z - 6.6), .75, .6, polos('b6d66a'), 5)
        if t == 3:
            for i in range(3): g.bagian(); g.elips((x + r.uniform(-3, 3), -3.8, r.uniform(12, 24)), (1, .8, 1), polos('e9d9f2'))
    return R(g, 60, 60, 30, 40)


def cabai(t):
    g = Bgn(); r = random.Random(8); k = (1.1, 2.4, 3.6, 4.2)[t - 1]
    for i, x in enumerate((-15, -7.6, 0, 7.6, 15)):
        y = (-1.6, 1.8)[i % 2]; h = k * 2.2; g.bagian(); g.kapsul((x, y, 5), (x, y, 5 + h), .6, .5, HJ3, 5)
        for j in range((3, 7, 11, 12)[t - 1]): a = j * 2.4 + i; q = k * (.35 + .65 * ((j * 7) % 10) / 10); g.bagian(); g.elips((x + math.cos(a) * q, y + math.sin(a) * q * .7, 5.4 + h + math.sin(j * 1.7) * k * .55), (k * .34 + .6, k * .3 + .5, k * .26 + .5), (HJ3, HJ1, HJ2)[j % 3])
        if t == 3:
            for j in range(3): g.bagian(); g.elips((x + r.uniform(-3, 3), y - 3, 6 + h + r.uniform(-2, 2)), (.9, .8, .9), PUTIH)
        if t == 4:
            for j in range(7): q = x + r.uniform(-3.8, 3.8); z = 5 + h + r.uniform(-3, 2.6); g.bagian(); g.kapsul((q, y - 3.6, z), (q + r.uniform(-.6, .6), y - 4.2, z - 2.8), .8, .45, polos('d8352c' if j % 4 else 'e8862f'), 5)
    return R(g, 60, 60, 30, 40)


def semangka(t):
    g = Bgn(); r = random.Random(14); n = (6, 18, 30, 34)[t - 1]; lebar = (.35, .7, 1, 1)[t - 1]
    for i in range(n):
        x = (-10, 10)[i % 2] + r.uniform(-9.5, 9.5) * lebar; y = r.uniform(-6.4, 6) * lebar; s = (1.1, 1.8, 2.2, 2.2)[t - 1]; g.bagian(); g.elips((x, y, 6.4 + r.uniform(0, .9)), (s, s * .8, .8), (HJ1, HJ3, HJ2)[i % 3])
    if t == 3:
        for x, y in ((-12, -2), (9, -3), (2, 2)): g.bagian(); g.elips((x, y, 8), (1.9, 1.7, 1.7), polos('7dbb58'))
    if t == 4:
        lorek = Bahan(ramp('1c4a2a 2b6a38 3f8a48 69b257 97d077'), lambda u, v, x, y, z: np.where(np.mod(u * 9, 1) < .45, -1.7, .7))
        for x, y in ((-13, -2.6), (2, 1.6), (12.6, -3.4)): g.bagian(); g.elips((x, y, 9.2), (5.3, 4.4, 4.3), lorek, rx(.5))
    return R(g, 60, 60, 30, 40)


def pojok_baca():
    g = Bgn(); r = random.Random(6)
    for x in (-24, 24): g.k(x - 1.4, x + 1.4, 3, 5.6, 0, 46, PAPAN_); g.k(x - 1.2, x + 1.2, -8, -5.8, 0, 40, PAPAN_)
    g.k(-24, 24, 3.4, 5, 5, 34, polos('8f6a44'))
    for z in (5, 15, 25): g.k(-24, 24, -3, 4.4, z - 1.4, z, PAPAN_)
    for z in (5, 15, 25):
        x = -22
        while x < 21:
            w = r.uniform(1.6, 2.8); h = r.uniform(5.6, 7.6)
            if r.random() > .12: g.k(x, x + w, -2.4, 3, z, z + h, polos(r.choice(('c5342e', '3f7fae', 'e8b93a', '3f8f5a', '8a5a9a', 'ece6d2', 'd9742f'))))
            x += w + .25
    g.bagian(); g.segi([(-29, -11, 38), (29, -11, 38), (29, 8, 48), (-29, 8, 48)], seng('b8503a'), n=(0, -.5, .86)); g.k(-24, 24, -12.6, -11.8, 31, 40, polos('2f6a4c')); g.tulis += [(0, -13, 35.6, 'POJOK BACA', rgb('fff4d8'))]
    h = rupa(g, 90, 90, 45, 66); cv = h.cv
    for x, y, z, t, w in g.tulis: a, b, _ = h.titik((x, y, z)); tulis(cv, a, b, t, w)
    return cv


def pengeras():
    g = Bgn(); H = polos('2b2f36'); jr = Bahan(ramp('14161a 22262c 343a42 4a525c 66707a'), lambda u, v, x, y, z: np.where((np.floor(x) + np.floor(z)) % 2 == 0, .8, -.8))
    for z in (0, 17): g.k(-9, 9, -6, 6, z, z + 16, H); g.bagian(); g.silinder((0, -6, z + 6), (0, -6.8, z + 6), 5, jr, 16); g.bagian(); g.silinder((0, -6, z + 13), (0, -6.7, z + 13), 2.2, KROM, 12)
    return R(g)


def panggung_kecil():
    g = Bgn(); g.k(-54, 54, -20, 20, 0, 9, polos('5a3f2c')); g.k(-55, 55, -21, 21, 9, 11, PAPAN_); [g.k(x - 5, x + 5, -21.4, -20.8, 2, 8, polos(c)) for x, c in zip(range(-45, 50, 15), ('c5342e', 'ece6d2') * 4)]; g.k(-10, 10, -29, -21, 0, 5, PAPAN_)
    return rupa(g, 130, 90, 65, 66).cv


def tenda_darurat():
    g = Bgn(); o = Bahan(ramp('8f3f12 b9581c dc7a2a f09a48 fbbd78'), lambda u, v, x, y, z: np.where(np.mod(x, 18) < .8, -1.2, .1))
    g.bagian(); g.segi([(-36, -20, 0), (36, -20, 0), (36, 0, 34), (-36, 0, 34)], o, n=(0, -.86, .5)); g.bagian(); g.segi([(-36, 20, 0), (36, 20, 0), (36, 0, 34), (-36, 0, 34)], o, n=(0, .86, .5))
    g.bagian(); g.segi([(-9, -20.4, 0), (9, -20.4, 0), (5, -8, 20), (-5, -8, 20)], polos('3a2a22'), n=(0, -.86, .5)); g.k(-7, 7, -15, -14.4, 21, 28, PUTIH); g.k(-1.4, 1.4, -15.6, -15, 21.6, 27.4, MERAH); g.k(-4, 4, -15.6, -15, 23.6, 25.6, MERAH)
    return rupa(g, 100, 80, 50, 58).cv


def meja_hidang():
    g = Bgn(); [g.k(x - 1, x + 1, y - 1, y + 1, 0, 12, TIANG) for x in (-26, 26) for y in (-6, 6)]; g.k(-30, 30, -8.4, 8.4, 12, 13.6, polos('ece6d2')); g.k(-30, 30, -8.6, -8.2, 6, 13, polos('c5342e'))
    for x, c, t in ((-21, 'e8b93a', 3), (-9, '6fb14c', 2.4), (3, 'd9742f', 2.6), (14, 'f3eee0', 3.4)): g.bagian(); g.putar([(0, 2.6), (2, 4.6), (2.6, 4.2)], (x, 0, 13.6), (0, 0, 1), KROM, 14); g.bagian(); g.elips((x, 0, 15.6), (4, 3.8, t), polos(c))
    for x in (22, 25.4): g.bagian(); g.silinder((x, -3, 13.6), (x, -3, 18), 1.5, polos('b8dce8'), 10)
    return R(g)


def topi():
    g = Bgn(); g.bagian(); g.elips((0, 0, 2.6), (4.6, 4.4, 3), polos('c5342e')); g.k(-3.4, 3.4, -8, -3, 1, 2, polos('9e2622')); g.k(-1.6, 1.6, -4.8, -4, 2.6, 4.6, PUTIH); return R(g, 30, 24, 15, 16)


def tas_sekolah():
    g = Bgn(); b = polos('3f7fae'); g.k(-6, 6, -3, 3, 0, 11, b); g.k(-5, 5, -4.6, -3, 1, 6, polos('2f5f8a')); g.bagian(); g.kapsul((-3, 3, 9), (-3, 5, 2), .8, .8, HITAM, 5); g.kapsul((3, 3, 9), (3, 5, 2), .8, .8, HITAM, 5); g.k(-6.2, 6.2, -3.4, 0, 9, 11.6, KUNING); return R(g, 30, 32, 15, 22)


def _jejak(A, x, y, r):
    """Tapak kaki berselang-seling: telapak, tumit, dan tepi tanah yang terangkat."""
    for k in range(5):
        cx, cy = -r + 9 + k * (2 * r - 18) / 4, (5 if k % 2 else -5)
        q = np.hypot((x - cx) / 4.6, (y - cy) / 5.8); h = np.hypot((x - cx + 5.8) / 2.6, (y - cy) / 4.0)
        A[(np.minimum(q, h) < 1.28)] = (*rgb('b98a5c'), 120); A[np.minimum(q, h) < 1] = (*rgb('3a261b'), 205)


def _ban(A, x, y, r):
    """Dua jalur ban berkembang: tepi tanah yang terangkat, dasar gelap, lalu motif tapaknya."""
    for s in (-9, 9):
        q = np.abs(y - s); A[q < 5.6] = (*rgb('b98a5c'), 95); A[q < 4.5] = (*rgb('3a261b'), 130); A[(q < 4.0) & ((x + q * 1.2).astype(int) % 5 < 3)] = (*rgb('2a1b14'), 215)


def terpal():
    """Terpal biru menutupi tumpukan dagangan, diikat dan ditindih batu."""
    g = Bgn(); b = Bahan(ramp('173a5e 1f5485 2c74ad 4796cd 82bfe6'), lambda u, v, x, y, z: _bising(x * .5, z * .5 + y * .3, 1.2) * 1.4 + np.where(np.mod(x + y * .4, 9) < .8, -.8, .1))
    g.bagian(); g.elips((-5, 0, 5), (13, 9, 11), b); g.bagian(); g.elips((8, 1, 4), (11, 8.4, 8), b); g.k(-19, 20, -10, 9, 0, 1.2, b)
    for x, y in ((-17, -9), (18, -8), (0, -10)): g.bagian(); g.elips((x, y, 2), (2.6, 2.2, 2), polos('8b8f94'))
    return R(g)


def lampu_hias():
    g = Bgn(); [g.k(x - 1, x + 1, -1, 1, 0, 52, TIANG) for x in (-60, 60)]; r = random.Random(2); q = lambda t: (-60 + 120 * t, 0, 50 - 13 * (1 - (2 * t - 1) ** 2))
    for i in range(16): g.bagian(); g.kapsul(q(i / 16), q((i + 1) / 16), .35, .35, HITAM, 4)
    for i in range(1, 16): a = q(i / 16); g.bagian(); g.elips((a[0], 0, a[2] - 2.4), (1.8, 1.8, 2.2), polos(('ffd75e', 'ff8a5e', '8ad0ff', 'a6e87a')[i % 4], .5))
    return rupa(g, 140, 100, 70, 70).cv


def perabot_desa():
    o = {}; S = (40, 66); A = lambda n, c, a=S: o.__setitem__(n, (c, a)); K = (30, 40)
    A('bedeng0', bedeng(0), K); A('bedeng1', bedeng(1), K)
    for t in range(1, 5):
        for f in (bayam, kacang, cabai, semangka): A(f'{f.__name__}{t}', f(t), K)
    A('pojok_baca', pojok_baca(), (45, 66)); A('pengeras', pengeras()); A('panggung_kecil', panggung_kecil(), (65, 66)); A('tenda_darurat', tenda_darurat(), (50, 58)); A('meja_hidang', meja_hidang()); A('terpal', terpal()); A('topi', topi(), (15, 16)); A('tas_sekolah', tas_sekolah(), (15, 22))
    A('jejak', datar(64, 28, _jejak), (32, 14)); A('jejak_ban', datar(96, 34, _ban), (48, 17)); A('lampu_hias', lampu_hias(), (70, 70))
    return o


if __name__ == '__main__':
    import sys
    from PIL import Image
    o = perabot_desa(); x = y = 0; h = 0; im = Image.new('RGBA', (780, 520), (122, 150, 86, 255))
    for n, (c, a) in o.items():
        if x + c.im.width > 780: x = 0; y += h; h = 0
        im.alpha_composite(c.im, (x, y)); x += c.im.width; h = max(h, c.im.height)
    im.resize((1560, 1040), 0).save(sys.argv[1])
