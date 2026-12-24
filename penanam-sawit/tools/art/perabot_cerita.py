"""Benda yang menetap di dunia sesudah sebuah cerita tuntas: papan kabar, timbangan bersama, rak helm, pohon muda, pondok sopir, dan papan tanam."""
import math
import random

from PIL import Image

from alam import DAUNB, KULITKAYU, tajuk
from pahat import Bentuk, rupa as _rupa
from perabot_acara import *
from perabot_kota import spanduk


def papan_kabar():
    """Papan kabar beratap kecil dengan kertas berjepit, dan stempel hijau pada berita yang sudah dicek."""
    g = Bgn(); r = random.Random(8)
    for x in (-21, 21): g.k(x - 1.7, x + 1.7, -1.7, 1.7, 0, 38, TIANG)
    g.k(-24, 24, -2.6, -1, 11, 35, polos('8a5a34')); g.k(-22, 22, -3, -2.6, 13, 33, polos('c9a46a'))
    for i, (c, w, h) in enumerate((('f6f1e0', 9, 13), ('f2e3a4', 8, 10), ('f6f1e0', 9, 15), ('d7e6ea', 8, 11))):
        x = -16 + i * 10.6; z = 31 - r.uniform(0, 2); g.bagian(); g.k(x - w / 2, x + w / 2, -3.5, -3, z - h, z, polos(c))
        for k in range(3): g.k(x - w / 2 + 1.4, x + w / 2 - 1.4 - (k == 2) * 2.4, -3.8, -3.5, z - 4 - k * 2.6, z - 3.2 - k * 2.6, polos('6a6256'))
        g.k(x + w / 2 - 3.2, x + w / 2 - .8, -3.8, -3.5, z - h + .8, z - h + 2.8, polos('3f8f4a' if i != 1 else 'c5342e')); g.elips((x, -3.6, z - .8), (.9, .6, .9), polos('c5342e'))
    g.pelana(-29, 29, -9, 8, 38, 9, genteng('3f7a5a')); return R(g)


def timbangan():
    """Timbangan duduk milik bersama: lantai besi, tiang jarum, dan tiga gembok berwarna."""
    g = Bgn(); g.k(-20, 20, -11, 11, 0, 3, HITAM); g.k(-18, 18, -9.6, 9.6, 3, 5, polos('8d979c')); g.k(-18, 18, -9.9, -9.6, 3, 5, polos('b9c2c5'))
    g.bagian(); g.k(-2, 2, 9, 12, 5, 32, polos('3f6f9a')); g.bagian(); g.silinder((0, 11, 36), (0, 7, 36), 9.4, polos('2c4f72'), 18, polos('f4efdd'))
    g.bagian(); g.kapsul((0, 6.6, 36), (3.6, 6.6, 41), .55, .4, polos('c5342e'), 5); g.elips((0, 6.4, 36), (1.1, .8, 1.1), HITAM)
    for x, c in ((-13, 'c5342e'), (-9, '3568a8'), (13, 'd8a840')): g.bagian(); g.k(x - 1.7, x + 1.7, -12, -10.8, .2, 3, polos(c)); g.kapsul((x, -11.2, 3), (x, -11.2, 4.8), 1, 1, KROM, 6)
    return R(g)


def rak_helm():
    g = Bgn()
    for x in (-19, 19): g.k(x - 1.2, x + 1.2, -4, -2, 0, 24, KAYU_P); g.k(x - 1.2, x + 1.2, 3, 5, 0, 24, KAYU_P)
    for z in (5, 17): g.k(-21, 21, -5, 6, z, z + 1.6, KAYU_P)
    W = ['e8b830', 'c5342e', '3568a8', 'f0ede0', '3f8f4a', 'e8b830', 'd9732e', 'f0ede0']
    for i, c in enumerate(W): x = -14 + (i % 4) * 9.4; z = 6.6 + 12 * (i // 4); g.bagian(); g.elips((x, 0, z + 2.6), (4, 4.3, 4.2), polos(c)); g.k(x - 3.4, x + 3.4, -4.6, -3.6, z + .6, z + 1.8, polos(c)); g.k(x - .7, x + .7, -3.9, 3.9, z + 6.2, z + 7, polos('f4efdd'))
    return R(g)


def papan_tanam():
    """Papan kecil di dekat pohon yang ditanam bersama."""
    g = Bgn(); g.k(-1, 1, -1, 1, 0, 16, TIANG); g.k(-9, 9, -2, -1, 10, 20, polos('f0e6c8')); g.k(-9, 9, -2.2, -2, 19, 20, polos('8a5a34')); g.k(-9, 9, -2.2, -2, 10, 11, polos('8a5a34'))
    g.bagian(); g.kapsul((-4, -2.4, 12), (-4, -2.4, 15), .6, .6, polos('8a5a34'), 5); g.elips((-4, -2.4, 16.4), (2.2, .6, 1.8), polos('4f9a4a')); g.k(0, 6.6, -2.4, -2, 16, 17, polos('5a5348')); g.k(0, 5.4, -2.4, -2, 13.6, 14.6, polos('5a5348')); return R(g)


def pohon_muda(benih=0):
    """Pohon dua atau tiga tahun: batang ramping dengan tajuk kecil, masih ada penyangganya."""
    rn = random.Random(40 + benih); g = Bentuk(); t = 30 + benih * 5; g.bagian(); g.kapsul((0, 0, 0), (1, 0, t), 2, 1.3, KULITKAYU['coklat' if benih == 0 else 'abu'], 8); g.bagian(); g.kapsul((8, -1, 0), (2, 0, 17), .9, .8, KAYU_P, 6)
    b = DAUNB['muda' if benih == 0 else 'hutan']; P = []
    for i in range(7): a = i * 2.4 + rn.uniform(-.2, .2); r = 11 * math.sqrt((i + .4) / 7); P.append((1 + math.cos(a) * r, math.sin(a) * r * .8, t + 6 - r * .4 + rn.uniform(-2, 3), rn.uniform(6.6, 8.6), .84))
    tajuk(g, P + [(1, 0, t + 10, 8, .86)], b, rn); return _rupa(g, 90, 110, 45, 84, pitch=math.radians(26)).cv


def pondok():
    """Pondok istirahat sopir: panggung papan beratap seng, tikar, bantal, dan termos."""
    g = Bgn()
    for x in (-31, 31):
        for y in (-14, 14): g.k(x - 1.7, x + 1.7, y - 1.7, y + 1.7, 0, 41, TIANG)
    g.k(-33, 33, -16, 16, 8, 11, KAYU_P); g.k(-33, 33, -16.6, -16, 7.4, 11, polos('6a4630')); g.k(-31, 31, 13.2, 14.4, 11, 25, polos('b98a56')); g.k(-32, -31, -14, 14, 11, 20, polos('a87a4a')); g.k(31, 32, -14, 14, 11, 20, polos('a87a4a'))
    g.k(-26, 4, -9, 9, 11, 12, polos('c98a3a')); g.k(-26, 4, -5, -3.4, 12, 12.4, polos('8f3b2c')); g.k(-26, 4, 3.4, 5, 12, 12.4, polos('8f3b2c')); g.bagian(); g.elips((-20, 0, 14), (4.6, 7, 2.6), polos('f0ede0'))
    g.bagian(); g.k(12, 24, -5, 5, 11, 15, KAYU_P); g.putar([(0, 2), (6, 2), (7.6, 1.2)], (15, 0, 15), (0, 0, 1), polos('c5342e'), 10); g.putar([(0, 1.3), (3, 1.5)], (21, -1, 15), (0, 0, 1), polos('f4efdd'), 10)
    g.pelana(-38, 38, -21, 21, 41, 13, polos('8d979c')); return R(g, 120, 130, 60, 100)


def kerikil():
    """Segunduk kerikil tambang: tiga gundukan yang saling menimpa, batunya terang di puncak dan gelap di kaki."""
    A = Cv(58, 30); r = random.Random(12)
    for cx, cy, rx, ry in ((17, 16, 14, 8), (41, 16, 14, 8), (29, 12, 17, 11)):
        A.ell(cx, cy + 1, rx, ry, rgb('5d5a57')); A.ell(cx - .5, cy, rx - 1.4, ry - 1.2, rgb('817d78'))
    for _ in range(170):
        a = r.uniform(0, 6.28); d = math.sqrt(r.random()); cx, cy, rx, ry = r.choice(((17, 16, 13, 7), (41, 16, 13, 7), (29, 12, 16, 10), (29, 12, 16, 10)))
        px, py = cx + math.cos(a) * d * rx, cy + math.sin(a) * d * ry; t = (py - 2) / 22
        A.rect(int(px), int(py), r.choice((1, 2, 2)), 1, rgb(r.choice(('c9c4bb', 'aeaaa2', 'b8a892') if t < .45 else ('98938c', '7a766f', '8c8072'))))
        if r.random() < .5: A.rect(int(px), int(py) + 1, 2, 1, rgb('55514c'))
    for _ in range(16): A.rect(int(r.uniform(1, 56)), int(r.uniform(19, 27)), 2, 1, rgb(r.choice(('98938c', '7a766f'))))
    return A


def perabot_cerita():
    o = {}

    def A(n, c, a=None): o[n] = (c, a or (c.im.width // 2, c.im.height * 2 // 3))
    A('papan_kabar', papan_kabar(), (40, 66)); A('timbangan', timbangan(), (40, 66)); A('rak_helm', rak_helm(), (40, 66)); A('papan_tanam', papan_tanam(), (40, 66)); A('pondok', pondok(), (60, 100))
    for i in range(2): A(f'pohon_muda{i}', pohon_muda(i), (45, 84))
    A('kerikil', kerikil(), (29, 22)); A('spanduk_bazar', spanduk('BAZAR WARGA ETAM', '2f6f8f', 'ffe9a8'), (75, 70)); A('spanduk_bebas', spanduk('BEBAS KENDARAAN', 'f0ead8', '2f6a4c'), (75, 70))
    return o


if __name__ == '__main__':
    import sys
    o = perabot_cerita(); x = 0; im = Image.new('RGBA', (sum(c.im.width for c, _ in o.values()), 140), (122, 150, 86, 255))
    for n, (c, a) in o.items(): im.alpha_composite(c.im, (x, 0)); x += c.im.width
    im.resize((im.width * 3, im.height * 3), 0).save(sys.argv[1])
