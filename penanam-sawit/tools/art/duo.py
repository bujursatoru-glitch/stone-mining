"""Reza Auditore dan Ladesh Gimank: dua tokoh parodi fiksi untuk sistem dramok. Dimuat otomatis oleh orang.py.

Sosoknya kartun yang ramah. Gambar di kaus rekaan sendiri, bukan salinan merek atau karya orang lain.
Semua gambarnya ada di satu lembar tersendiri (game/art/skin/duo.png), dirakit oleh susun_duo.py.
"""
from skin import *

DUO = ('auditore', 'ladesh')


def gondrong(g, sp, b, at, Rh, hs, mw):
    """Rambut ikal terurai sampai bahu, belah samping, acak-acakan, ujungnya mengembang."""
    r = b['rambut']; g.elips(at(-1.6, -1.6, 5.0), np.array([4.0 * mw, 3.5, 2.0]) * hs, r, Rh @ ry(-.28)); g.elips(at(2.9, -2.3, 4.4), np.array([2.7 * mw, 2.3, 1.9]) * hs, r, Rh @ ry(.45)); g.elips(at(0, 1.6, 5.2), np.array([5.2 * mw, 4.4, 2.8]) * hs, r, Rh)
    for s in (-1, 1):
        for i in range(15):                       # helai kecil bertumpuk supaya terbaca ikal, bukan kepang
            t = i / 14; q = math.sin(i * 2.4 + s) * .7; g.elips(at(s * (5.0 + 1.9 * t + .5 * q) * mw, 1.7 + 1.0 * math.cos(i * 1.9), 2.4 - 11.8 * t), np.array([1.5 + .5 * math.sin(i * 1.3), 1.9, 1.35]) * hs, r, Rh @ ry(s * (.5 + .4 * q)), 9, 6)
        for d, z0, z1 in ((6.6, -7.6, -11.6), (7.3, -5.8, -9.4), (5.4, -9.0, -12.2)): g.kapsul(at(s * d * mw, .9, z0), at(s * (d + 1.0) * mw, .5, z1), .95 * hs, .35 * hs, r, 6)
    for z, w, y in ((1, 5.4, 3.4), (-3.4, 5.8, 3.9), (-6.8, 5.7, 4.0), (-9.2, 4.6, 3.9)): g.elips(at(.5 * math.sin(z), y, z), np.array([w * mw, 2.9, 3.0]) * hs, r, Rh)


def cepol(g, sp, b, at, Rh, hs, mw):
    """Rambut ditarik ke belakang lalu dicepol tinggi, beberapa helai lepas di pelipis."""
    r = b['rambut']; g.elips(at(0, -1.6, 4.5), np.array([4.9 * mw, 3.6, 1.9]) * hs, r, Rh); g.elips(at(0, 2.6, 4.0), np.array([4.6 * mw, 3.4, 3.4]) * hs, r, Rh)
    g.bagian(); g.elips(at(0, 4.4, 6.6), np.array([1.7, 1.5, 1.5]) * hs, Bahan(kain('3a3f4c')), Rh); g.bagian(); g.elips(at(0, 5.2, 8.6), np.array([3.3, 3.0, 2.9]) * hs, r, Rh); g.elips(at(1.6, 6.2, 10.0), np.array([1.7, 1.6, 1.5]) * hs, r, Rh)
    for s in (-1, 1): g.kapsul(at(s * 5.0 * mw, -1.6, 1.8), at(s * 5.6 * mw, -2.0, -2.8), .7 * hs, .35 * hs, r, 6)


KEPALA.update(gondrong=gondrong, cepol=cepol)


def sablon(cap, sp, J, dep):
    """Gambar kaus rekaan: 'mata' = dua mata komik dan strip tulisan merah, 'kotak' = panel hitam putih."""
    if dep <= .2 or 'sablon' not in sp: return
    Rc, C = J['Rc'], J['C']; pr = sp['perut']; HT, MR = (30, 30, 36), rgb('c8372f')
    P = lambda x, z: C + Rc @ np.array([x, -4.3 - pr * .35 + abs(x) * .16, z])
    if sp['sablon'] == 'mata':
        for x, z in ((-4.4, -5.0), (-3.6, -5.5), (-2.8, -5.8), (-2.0, -5.6), (-3.4, -4.3), (-2.6, -4.4), (1.8, -4.4), (2.6, -4.0), (3.4, -3.5), (4.2, -3.0), (2.4, -5.4), (3.2, -5.1), (3.9, -4.4)): cap(P(x, z), HT, 4.4)
        for z in (-2.6, -3.5, -4.4, -5.3, -6.2): cap(P(.2, z), MR if int(z * 10) % 2 == 0 or z in (-3.5, -5.3) else rgb('e9a39c'), 4.4)
    else:
        for z in np.arange(-5.4, -2.6, .55):
            for x in np.arange(-4.2, 4.3, .55): cap(P(x, z), HT if not (-1.9 < x - z * .3 - 1.1 < -.5 or (1.6 < x < 3.4 and -4.4 < z < -3.7)) else rgb('e9e6de'), 4.4)
        for x in (-2.0, -1.2, .4, 1.2, 2.0): cap(P(x, -6.5), rgb('8d8a88'), 4.4)


RINCI.append(sablon)
WARGA_DUO = {
    'auditore': O(kulit='sawo', kepala='gondrong', baju='eef0ee', kaos='eef0ee', celana='cfc8b8', pendek=True, lengan='pendek', kaca=True, kumis='hitam', tipis=True, sablon='mata', lebar=1.05, perut=.7, tinggi=1.02, sepatu='sandal', sabuk=False),
    'ladesh': O(kulit='matang', kepala='cepol', baju='f2f1ec', kaos='f2f1ec', celana='8b8f96', pendek=True, lengan='pendek', kaca=True, kumis='hitam', janggut='hitam', sablon='kotak', lebar=1.08, perut=.6, bahu=1.04, tinggi=1.0, sepatu='sandal', sabuk=False),
}
ORANG.update(WARGA_DUO); seragam.BARU |= set(WARGA_DUO)

# ---------------------------------------------------------------- properti
_BNG = dict(isi=None)
PLASTIK = Bahan(ramp('3c7c9c 5b9fc0 86c4dd b6e0ee eefbff'), dasar=.35, kuat=1.15); PLASTIK_T = Bahan(ramp('2f6a8c 4788aa 6fb0cf 9fd2e6 dff5fc'), dasar=.1); TUTUP = Bahan(ramp('16407a 2358a4 3b7acb 6ba4e6 a8ccf6')); LABEL = Bahan(ramp('1f5a34 2f7d47 4aa362 82c98e c4ebc8'))
TV_H = Bahan(ramp('0b0d12 14181f 20262f 333b47 4d5865')); TV_L = Bahan(ramp('1b2a3a 28405a 3c6284 6a94b4 a9cbe0'), dasar=.3)


def galon(g, c, R=None, u=1.):
    """Galon kosong. c = titik tengah, R = putaran, tegaknya sumbu z."""
    R = np.eye(3) if R is None else R; g.bagian()
    p = [(-7.2, .4), (-7.0, 4.3), (-6.2, 5.0), (-4.6, 5.0), (-4.0, 4.6), (-3.3, 5.0), (-1.6, 5.0), (-1.0, 4.6), (-.4, 5.0), (1.6, 5.0), (2.2, 4.6), (2.8, 5.0), (3.8, 4.7), (5.4, 2.6), (6.0, 1.7), (7.0, 1.7)]
    g.putar([(z * u, r * u) for z, r in p], c, R, PLASTIK, 18); g.bagian(); g.putar([(6.7 * u, 2.0 * u), (8.4 * u, 1.9 * u), (8.5 * u, .1)], c, R, TUTUP, 12)
    g.bagian(); g.putar([(-.3 * u, 5.12 * u), (1.5 * u, 5.12 * u)], c, R, LABEL, 18)


def layar(g, c, R=None, belakang=True):
    """TV datar yang siap dibanting. Tidak pernah benar-benar dibanting."""
    R = np.eye(3) if R is None else R; g.bagian(); g.kotak(c, (23, 2.2, 13.4), TV_H, R); g.kotak(c + R @ np.array([0, -1.2, .3]), (21, .5, 11.2), TV_L, R); g.kotak(c + R @ np.array([0, 1.8, -.6]), (12, 1.6, 6), TV_H, R)


def properti():
    """nama -> (kanvas, jangkar). Galon punya putaran penuh supaya bisa menggelinding dan melayang."""
    from pahat import Bentuk, rupa
    o = {}
    def R_(g, w, h, ox, oy): return rupa(g, w, h, ox, oy, 0, pitch=math.radians(24)).cv, (ox, oy)
    for i in range(8): g = Bentuk(); galon(g, np.array([0, 0, 0.]), ry(i * math.tau / 8)); o[f'galon/putar/{i}'] = R_(g, 40, 40, 20, 20)
    g = Bentuk(); galon(g, np.array([0, 0, 7.2])); o['galon/tegak'] = R_(g, 40, 40, 20, 32)
    g = Bentuk(); galon(g, np.array([0, 0, 5.0]), rz(.35) @ ry(math.pi / 2)); o['galon/rebah'] = R_(g, 40, 40, 20, 28)
    g = Bentuk(); [galon(g, np.array([x, y, z + 7.2])) for x, y, z in ((-11, 0, 0), (0, 0, 0), (11, 0, 0), (-5.5, 1, 15.2), (5.5, 1, 15.2), (0, 2, 30.4))]; o['galon/susun'] = R_(g, 64, 80, 32, 68)
    g = Bentuk(); layar(g, np.array([0, 0, 9.0])); g.bagian(); g.kotak(np.array([0, 0, 1.]), (9, 5, 1.6), TV_H); g.kotak(np.array([0, .4, 2.4]), (2, 1.4, 3), TV_H); o['tv'] = R_(g, 48, 40, 24, 32)
    KP = Bahan(ramp('14171d 22262e 343a45 4d5663 717c8a')); bsi = Bahan(ramp('3a4048 5d666f 8a949d b7c0c6 e6ecee'))
    for i, a in enumerate((0, .8, 1.6, 2.4, math.pi, -2.4, -1.6, -.8)):          # kursi kantor beroda, delapan arah
        g = Bentuk(); Q = rz(a); T_ = lambda x, y, z: Q @ np.array([x, y, z], float)
        for k in range(5): q = k * math.tau / 5; g.bagian(); g.kapsul(T_(0, 0, 2.6), T_(6 * math.cos(q), 6 * math.sin(q), 1.6), .8, .6, bsi, 6); g.elips(T_(6.2 * math.cos(q), 6.2 * math.sin(q), 1.1), (1.1, 1.1, 1.1), KP)
        g.bagian(); g.kapsul(T_(0, 0, 2.6), T_(0, 0, 9), 1.0, 1.0, bsi, 6); g.bagian(); g.kotak(T_(0, 0, 10.2), (12.5, 11.5, 2.4), KP, Q); g.bagian(); g.kotak(T_(0, 6.2, 19.5), (12, 1.8, 15), KP, Q @ rx(-.12))
        for s in (-1, 1): g.bagian(); g.kapsul(T_(s * 7, 2, 10), T_(s * 7, 1, 15), .6, .6, bsi, 5); g.kapsul(T_(s * 7, 3.4, 15.4), T_(s * 7, -3.6, 15.4), .9, .9, KP, 6)
        o[f'kursi_roda/{i}'] = R_(g, 44, 56, 22, 46)
    AB = Bahan(ramp('3c4048 565b65 767c87 9aa0a9 c2c6cc')); BT = Bahan(ramp('1c222c 2b3340 3f4a5a 5c6a7c 8393a4'))
    g = Bentuk(); g.bagian(); g.kotak(np.array([0, 1, 5.]), (42, 13, 7), AB); g.bagian(); g.kotak(np.array([0, 6.5, 12]), (42, 5, 13), AB, rx(-.14))
    for s in (-1, 1): g.bagian(); g.kotak(np.array([s * 21.5, 0, 7.5]), (5, 15, 12), AB); g.bagian(); g.kotak(np.array([s * 9.3, -.6, 9.6]), (17.5, 11.5, 3), AB)
    g.bagian(); g.kotak(np.array([-14, 2.4, 14]), (8, 3, 8), BT, ry(.4) @ rx(-.3)); o['sofa_abu'] = R_(g, 72, 60, 36, 46)
    # pecahan komedi: baut, serpih plastik biru, dan sandal terbang
    g = Bentuk(); g.kotak(np.array([0, 0, 1.0]), (3.4, 7.2, 1.2), Bahan(ramp('241710 3e281a 5e3f29 81593a a57a52'))); g.bagian(); g.kapsul((-1.4, -.4, 1.8), (0, -2.6, 2.6), .45, .45, polos_('d9506a'), 5); g.kapsul((1.4, -.4, 1.8), (0, -2.6, 2.6), .45, .45, polos_('d9506a'), 5); o['sandal'] = R_(g, 20, 20, 10, 12)
    g = Bentuk(); g.bagian(); g.kotak(np.array([0, 0, 9.0]), (22, 1.6, 9), Bahan(ramp('6f5a34 93794a c0a267 e2c98f f7e9bd'))); [g.kapsul((x, .8, 0), (x, .8, 12), .7, .6, polos_('7a5236'), 6) for x in (-9, 9)]
    for i, (z, w) in enumerate(((11.0, 16), (9.0, 12), (7.2, 14))): g.bagian(); g.kotak(np.array([-9 + w / 2 + (18 - w) / 2, -1.0, z]), (w, .4, .9), polos_('b03a34' if i == 0 else '3a3230'))
    o['papan_duo'] = R_(g, 44, 40, 22, 32)
    return o


_PLD = {}


def polos_(c):
    if c not in _PLD: _PLD[c] = Bahan(kain(c))
    return _PLD[c]
