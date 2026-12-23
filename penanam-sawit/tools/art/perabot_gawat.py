"""Benda untuk kejadian dan acara besar: motor terjatuh, ember air, ring tinju, dan tenda tamu."""
from PIL import Image

from perabot import api, drum
from perabot_acara import *
from kendaraan import motor_b, MIRING_K
from pahat import Bentuk, rupa as _rupa

TALI = {'m': polos('c5342e'), 'p': polos('f2ead6'), 'b': polos('3568a8')}


def motor_rebah(yaw=1.05):
    """Motor yang sama dengan di jalan, direbahkan ke samping lalu diangkat sampai menyentuh tanah."""
    g = Bentuk(); motor_b(g, 0); a = math.radians(74); c, s = math.cos(a), math.sin(a); R_ = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], float)
    T = [t.copy().reshape(-1, 8) for t in g.t]
    for q in T: q[:, :3] = q[:, :3] @ R_.T; q[:, 3:6] = q[:, 3:6] @ R_.T
    dasar = min(q[:, 2].min() for q in T); tengah = np.concatenate([q[:, 0] for q in T]).mean()
    for q in T: q[:, 2] -= dasar; q[:, 0] -= tengah
    g.t = [q.reshape(-1, 24) for q in T]
    return _rupa(g, 80, 70, 40, 44, yaw, pitch=MIRING_K).cv


def ember():
    g = Bgn()
    for x, y, w in ((-10, 0, '3f7fae'), (0, 3, 'c5342e'), (10, -1, '3f7fae')):
        g.bagian(); g.putar([(0, 3.4), (4, 4.0), (8.6, 4.8)], (x, y, 0), (0, 0, 1), polos(w), 14); g.bagian(); g.elips((x, y, 8.4), (4.2, 4.2, .8), polos('8fc6d6')); g.bagian(); g.kapsul((x - 4.4, y, 8.6), (x, y - 2.4, 5.2), .5, .5, KROM, 5); g.kapsul((x, y - 2.4, 5.2), (x + 4.4, y, 8.6), .5, .5, KROM, 5)
    return R(g, 60, 50, 30, 34)


def ring_tinju(depan=False):
    """Lantai ring dengan tali belakang dan samping. `depan` hanya tali dan tiang terdepan, digambar sesudah petinjunya."""
    g = Bgn(); sisi = -27 if depan else 27
    if not depan: g.k(-46, 46, -30, 30, 0, 9, polos('2c3f63')); g.k(-44, 44, -28, 28, 9, 10, polos('d9d3bf')); g.k(-46, 46, -30.6, -30, 2, 7, polos('c5342e'))
    for x, y, w in ((-43, -27, 'm'), (43, -27, 'b'), (-43, 27, 'b'), (43, 27, 'm')):
        if y == sisi: g.bagian(); g.k(x - 1.6, x + 1.6, y - 1.6, y + 1.6, 9, 30, TALI[w])
    for z, w in ((16, 'm'), (21, 'p'), (26, 'b')):
        g.bagian(); g.kapsul((-43, sisi, z), (43, sisi, z), .55, .55, TALI[w], 5)
        if not depan:
            for x in (-43, 43): g.bagian(); g.kapsul((x, -27, z), (x, 27, z), .55, .55, TALI[w], 5)
    return R(g, 130, 110, 65, 74)


def tenda_acara():
    g = Bgn()
    for x in (-52, 52):
        for y in (-16, 16): g.bagian(); g.k(x - 1.3, x + 1.3, y - 1.3, y + 1.3, 0, 50, polos('d8dcd6'))
    n = 8
    for i in range(n):
        a, b = -54 + i * 108 / n, -54 + (i + 1) * 108 / n; w = polos(('c5342e', 'f2ead6')[i % 2]); g.bagian()
        g.segi([(a, -18, 50), (b, -18, 50), (b, 0, 62), (a, 0, 62)], w, n=(0, -.55, .83)); g.segi([(a, 0, 62), (b, 0, 62), (b, 18, 50), (a, 18, 50)], w, n=(0, .55, .83)); g.k(a, b, -18.6, -18, 44, 50, w)
    return R(g, 150, 130, 75, 92)


def _jins(A, x, y, r):
    """Sobekan saku jaket jins di tanah: bentuk saku bersudut, jahitan kuning mengikuti tepinya, satu kancing di tutupnya."""
    u, v = x * .97 + y * .24, y * .97 - x * .24
    def saku(t): return (np.abs(u) < 7.5 - t) & (v > -6.5 + t) & (v < 5.5 - t + 2.2 * (1 - np.abs(u) / 7.5))
    A[saku(-1.1)] = (*rgb('1a2536'), 255); A[saku(0)] = (*rgb('3d5f8c'), 255); A[saku(0) & (v < -2.2)] = (*rgb('5a83b6'), 255); A[saku(0) & (np.abs(v + 2.0) < .5)] = (*rgb('24395a'), 255)
    A[saku(1.4) & ~saku(2.3) & (v > -1)] = (*rgb('d8a94a'), 255); A[np.hypot(u, v + 4.2) < 1.3] = (*rgb('e6d9b0'), 255)
    for k in (-6, -2, 3, 6): A[(np.abs(u - k) < .5) & (v > 5) & (v < 8)] = (*rgb('9db8d6'), 255)


def _tali(A, x, y, r):
    """Tali tas selempang yang putus: pita lebar terlipat dua, gespernya logam."""
    def pita(x0, y0, x1, y1, w, c):
        t = np.clip(((x - x0) * (x1 - x0) + (y - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2), 0, 1); A[np.hypot(x - x0 - t * (x1 - x0), y - y0 - t * (y1 - y0)) < w] = (*rgb(c), 255)
    for w, c in ((2.9, '15301f'), (1.9, '3f8a4c')): pita(-12, 5, 3, -5, w, c); pita(3, -5, 12, 4, w, c)
    pita(-12, 5, 3, -5, .5, '7cc27e'); pita(3, -5, 12, 4, .5, '7cc27e')
    k = np.maximum(np.abs(x + 4.5), np.abs(y)); A[k < 3.6] = (*rgb('2a2f33'), 255); A[k < 2.6] = (*rgb('c9d2d4'), 255); A[k < 1.2] = (*rgb('3f8a4c'), 255)


def kentongan():
    """Kentongan bambu tergantung di gawang kayu kecil, pemukulnya terselip di samping."""
    g = Bgn(); K = polos('7a4f2c'); B = polos('c9a24e')
    for x in (-10, 10): g.bagian(); g.k(x - 1.3, x + 1.3, -1.3, 1.3, 0, 38, K)
    g.bagian(); g.k(-13, 13, -1.4, 1.4, 37, 40, K); g.bagian(); g.kapsul((0, 0, 37), (0, 0, 33), .5, .5, polos('d8cdb0'), 5)
    g.bagian(); g.putar([(0, 3.2), (.8, 4.0), (17, 4.0), (17.8, 3.2)], (0, 0, 15), (0, 0, 1), B, 14); g.k(-.9, .9, -4.6, -3.6, 18, 29, polos('3a2415'))
    for z in (18, 28): g.putar([(0, 4.3), (1, 4.3)], (0, 0, z), (0, 0, 1), polos('8f6a30'), 14)
    g.bagian(); g.kapsul((8, -2, 16), (8, -2, 27), .8, .8, polos('5a3a20'), 6)
    return R(g, 60, 70, 30, 56)


def kotak_amal():
    """Kotak donasi kaca di atas meja kecil."""
    g = Bgn()
    for x in (-7, 7): g.k(x - 1, x + 1, -4, 4, 0, 14, polos('8a5a34'))
    g.k(-10, 10, -6, 6, 14, 16, polos('a8703f')); g.bagian(); g.k(-7, 7, -4.5, 4.5, 16, 28, polos('bfe0e4')); g.k(-6, 6, -4.7, -4.4, 16.6, 21, polos('6fae5a')); g.k(-7.6, 7.6, -5, 5, 28, 30, polos('c5342e')); g.k(-3, 3, -.6, .6, 30, 30.4, HITAM); g.k(-5, 5, -4.9, -4.6, 22, 26, PUTIH)
    return R(g, 50, 60, 25, 46)


def apar():
    """Tabung pemadam ringan dengan selang pendek."""
    g = Bgn(); M = polos('c8281f'); g.bagian(); g.putar([(0, 3.6), (.8, 4.2), (13, 4.2), (15.4, 2.2), (17, 1.6)], (0, 0, 0), (0, 0, 1), M, 14); g.k(-2.4, 2.4, -4.6, -4, 5, 10, PUTIH)
    g.bagian(); g.k(-1.2, 1.2, -1.2, 1.2, 17, 19, HITAM); g.k(-1, 6, -.9, .9, 19, 20.4, HITAM); g.bagian(); g.kapsul((-2, 0, 18), (-6, -1, 14), .8, .8, HITAM, 6); g.kapsul((-6, -1, 14), (-6, -1, 6), .8, 1.1, HITAM, 6)
    return R(g, 40, 50, 20, 38)


def gergaji_mesin():
    """Gergaji mesin tergeletak di tanah."""
    g = Bgn(); J = polos('d9742f'); g.k(-10, 1, -4, 4, 1, 8, J); g.k(-9, -1, -4.6, -4, 2, 6, HITAM); g.bagian(); g.kapsul((-10, 0, 9), (-3, 0, 11), .9, .9, HITAM, 6); g.kapsul((-3, 0, 11), (2, 0, 7), .9, .9, HITAM, 6)
    g.bagian(); g.k(1, 20, -.8, .8, 2.4, 6.4, KROM); g.k(1, 21, -1, 1, 6.2, 7, HITAM); g.k(1, 21, -1, 1, 1.8, 2.6, HITAM)
    return R(g, 60, 44, 28, 30, yaw=.3)


def drum_api(f):
    """Drum latihan pemadam dengan api kecil yang terkendali di dalamnya."""
    c = drum('b03a2c').im.copy(); a = api(f).im; w = Image.new('RGBA', c.size); w.alpha_composite(a, (26, 21)); depan = c.crop((0, 51, 80, 90)); c.alpha_composite(w); c.alpha_composite(depan, (0, 51)); return Cv_dari(c)


def perabot_gawat():
    o = {}

    def A(n, c, a=None): o[n] = (c, a or (c.im.width // 2, c.im.height * 2 // 3))
    A('motor_rebah', motor_rebah(), (40, 44)); A('ember', ember(), (30, 34)); A('ring_tinju', ring_tinju(), (65, 74)); A('ring_tali', ring_tinju(True), (65, 99)); A('tenda_acara', tenda_acara(), (75, 92))
    A('kain_jins', datar(28, 20, _jins), (14, 10)); A('tali_tas', datar(34, 20, _tali), (17, 10)); A('kentongan', kentongan(), (30, 56)); A('kotak_amal', kotak_amal(), (25, 46)); A('apar', apar(), (20, 38)); A('gergaji_mesin', gergaji_mesin(), (28, 30))
    for f in range(4): A(f'drum_api/{f}', drum_api(f), (40, 66))
    return o


if __name__ == '__main__':
    import sys
    o = perabot_gawat(); x = 0; im = Image.new('RGBA', (760, 140), (122, 150, 86, 255))
    for n, (c, a) in o.items(): im.alpha_composite(c.im, (x, 0)); x += c.im.width
    im.resize((2280, 420), 0).save(sys.argv[1])
