"""Gerak kehidupan sehari-hari: ngemil, ngopi, mandi, cuci tangan, tergelincir, lelah, batuk, berjoget, merekam video,
menangis, mengolok, menenangkan anak, dan mengambil barang dari rak. Dimuat otomatis oleh gerak.py.
"""
import gerak
from gerak import *

KOPI = Bahan(ramp('6f3b1c 9a5a2a c98a48 e6b67a f6dcae'), dasar=.2)
AIR_ = tuple(rgb(c) for c in ('8fd0e2', 'c4ecf2', '5fa9c6', 'eaf9fb'))


def _cangkir(g, t, D, c='f4f1ea'):
    k = polos_(c); g.bagian(); g.kapsul(t - D * .9 + (.9, -1.3, 0), t + D * 1.5 + (.9, -1.3, 0), 1.5, 1.75, k, 10); g.elips(t + D * 1.9 + (.9, -1.3, 0), (1.3, 1.3, .5), KOPI)


def f_ngemil(u):
    """Makan sambil berdiri: bungkusan di tangan, disuap, lalu dikunyah."""
    a = float(kunci([(0, 0), (.25, 1), (.45, 1), (.7, 0), (1, 0)], u)); p = diam(u)
    p['tk'] = ('ik', np.array([-3.6, -8.8, 28]) * (1 - a) + np.array([-1.1, -8.8, 36.4]) * a, (-1, .4, -.7)); p['tl'] = ('ik', (3.0, -8.6, 26.5), (1, .5, -.6)); p['hr'] = (0, .10 - .16 * a, 0); p['mulut'] = 2 if .15 < u < .4 else (1 if u > .5 and int(u * 6) % 2 else 0)
    def al(g, J, b):
        t = J['tK'] + np.array([.6, -1.4, 1.0]); g.bagian(); g.elips(t, (1.9, 1.5, 1.8), polos_('e0b268')); g.kapsul(t + (0, 0, -1.6), t + (0, 0, -.2), 1.7, 1.9, polos_('6f9a4a'), 8)
        q = J['tL'] + np.array([0, -1.6, .8]); g.bagian(); g.kotak(q, (4.4, 2.4, 3.2), polos_('d9cba6'))
    return p, al


def f_ngopi(u):
    """Duduk santai menyeruput minuman hangat; uapnya naik."""
    a = float(kunci([(0, 0), (.3, 1), (.55, 1), (.85, 0), (1, 0)], u)); p, _ = f_duduk(u); p['tk'] = ('ik', np.array([-3.4, -9.6, 21.8]) * (1 - a) + np.array([-1.3, -8.8, 30.6]) * a, (-1, .5, -.6)); p['hr'] = (.10 * math.sin(TAU * u), .06 - .14 * a, 0); p['mata'] = 'tutup' if a > .85 else 'buka'
    def al(g, J, b):
        D = np.array([.2 * a, .35 * a, 1.]); D /= np.linalg.norm(D); _cangkir(g, J['tK'], D); o = J['tK'] + D * 3 + (.9, -1.3, 0)
        J['butir'] = [(o + (math.sin(u * TAU + k * 1.7) * 1.2, 0, 1.5 + ((k / 5 + u) % 1) * 7), rgb('eef2ee')) for k in range(5)] if a < .7 else []
    return p, al


def f_mandi(u):
    """Mengguyur badan dengan gayung."""
    a = float(kunci([(0, 0), (.28, .1), (.5, 1), (.72, 1), (1, 0)], u)); p = diam(u); p['tk'] = ('ik', np.array([-8.5, -7, 15]) * (1 - a) + np.array([-7.0, -2.0, 51.5]) * a, (-1, .3, -.3)); p['tl'] = ('ik', (3.5 + 1.8 * math.sin(TAU * u * 2), -8.0, 31 + 2 * math.sin(TAU * u * 2)), (1, .4, -.8))
    p['mata'] = 'tutup' if a > .4 else 'buka'; p['mulut'] = 1 if a > .4 else 0; p['h'] = (0, 0, -1.2 + .8 * a)
    def al(g, J, b):
        t = J['tK']; m = rx(1.6 * max(0, a - .55) / .45); g.bagian(); g.kapsul(t, t + (0, 3.5, 0), .7, .7, polos_('d9506a'), 6); c = t + np.array([0, -2.4, .6]); g.putar([(0, 1.9), (2.6, 2.7)], c, m, polos_('e2607a'), 12)
        if .45 < u < .95:
            J['butir'] = []
            for k in range(64):
                q = ((k * .137 + u * 2.2) % 1); x = ((k * 7) % 13 - 6) * (.35 + .5 * q); J['butir'].append((np.array([x, -5.4 - (k % 3), 49 - q * 44]), AIR_[k % 4]))
    return p, al


def f_cuci_tangan(u):
    """Membungkuk dan menggosok tangan di bawah air."""
    s = math.sin(TAU * u * 2); p = pose(h=(0, 1.6, -2.4), pr=(0, .16, 0), cr=(0, .26, 0), hr=(0, .14, 0), kl=(4, -2, 0, 0), kk=(-4, 2.4, 0, 0), tl=('ik', (1.4 + .8 * s, -11.6 + .5 * s, 21.5), (1, .6, -.5)), tk=('ik', (-1.4 - .8 * s, -11.6 - .5 * s, 21.9), (-1, .6, -.5)))
    def al(g, J, b): o = (J['tL'] + J['tK']) / 2; J['butir'] = [(o + np.array([((k * 5) % 7 - 3) * .7, -1.2 - (k % 2), -((k * .19 + u * 2) % 1) * 15]), AIR_[k % 4]) for k in range(26)] + [(o + (((k * 3) % 5 - 2) * 1.1, -1.6, .6 + k % 2), (255, 255, 255)) for k in range(6)]
    return p, al


def f_tergelincir(u):
    """Kaki terpeleset ke depan, tangan menggapai udara, jatuh terduduk, meringis, lalu bangkit."""
    t = float(kunci([(0, 0), (.14, .35), (.34, 1), (.66, 1), (1, 0)], u)); ln = float(kunci([(0, -.1), (.14, -.42), (.30, -.52), (.42, -.12), (.66, .12), (.84, .46), (1, .06)], u)); w = math.sin(u * 40) * max(0, .34 - u) * 3
    p = pose(h=(0, 6.0 * t, -14.6 * t), pr=(0, ln * .7, .10 * w), cr=(0, ln * .5, .08 * w), hr=(0, -.25 * ln + (.10 if u > .36 else 0), .10 * math.sin(u * 22) * (1 if .36 < u < .6 else 0)), kl=(4.2, -2.0 - 9.5 * t, 3.4 * max(0, 1 - abs(u - .2) * 7), -.55 * t, .3), kk=(-4.0, 1.5 - 9.5 * t, 5.6 * max(0, 1 - abs(u - .17) * 7), -.45 * t, -.3), mata='kaget' if u < .32 else ('tutup' if u < .58 else 'buka'), mulut=2 if u < .4 else 1, duduk=False)
    a = max(0., 1 - u / .34); A = np.array([12.5, -5 + 3 * w, 36.]); B = np.array([7.4, 4.6, 5.0]); C = np.array([6., -4, 20.]); q = float(kunci([(0, 0), (.34, 1), (1, 1)], u)); r = float(kunci([(0, 0), (.66, 0), (1, 1)], u))
    L = (A * (1 - q) + B * q) * (1 - r) + C * r; p['tl'] = ('ik', L, (1, .6, -.1))
    usap = 1. if .42 < u < .66 else 0.; K = L * (-1, 1, 1); p['tk'] = ('ik', K if not usap else np.array([-5.4 + 1.2 * math.sin(u * 40), 8.6, 9.5]), (-1, .8, .1)); return p, None


def f_lelah(u):
    """Membungkuk, tangan bertumpu di lutut, napas memburu."""
    b = .5 - .5 * math.cos(TAU * u); return pose(h=(0, 3.6, -3.6), pr=(0, .30 - .03 * b, 0), cr=(0, .48 - .10 * b, 0), hr=(0, -.34 + .06 * b, 0), kl=(5.0, -1.6, 0, 0, .3), kk=(-5.0, -1.0, 0, 0, -.3), tl=('ik', (5.4, -7.0, 14.8), (1, .7, .3)), tk=('ik', (-5.4, -6.6, 14.8), (-1, .7, .3)), mulut=2 if b > .4 else 1, mata='tutup' if b > .7 else 'buka'), None


def f_batuk(u):
    """Batuk: kepalan di depan mulut dan badan tersentak."""
    s = max(0., math.sin(TAU * u * 1.)) ** 2; p = diam(0); p['tk'] = ('kep', (-1.0, -7.0, -3.2), (-1, .3, -.8)); p['tl'] = ('dad', (1.6, -5.4, -6.0), (1, .4, -.4)); p['cr'] = (0, .10 + .22 * s, 0); p['hr'] = (0, .10 + .20 * s, 0); p['mata'] = 'tutup' if s > .3 else 'buka'; p['h'] = (0, .6 * s, -1.0 - .8 * s); return p, None


def f_joget(u):
    """Joget santai: pinggul mengayun, kedua kepalan bergantian maju di depan dada, lutut mentul."""
    s, c = math.sin(TAU * u), math.cos(TAU * u); b = abs(math.sin(TAU * u))
    return pose(h=(2.6 * s, 0, -2.4 - 1.2 * b), pr=(.10 * c, .02, -.07 * s), cr=(-.18 * c, -.02, .12 * s), hr=(.06 * s, .02, -.14 * s), kl=(4.6, -1.0 - 1.4 * max(0, -s), 1.4 * max(0, -s), 0, .3), kk=(-4.6, -1.0 - 1.4 * max(0, s), 1.4 * max(0, s), 0, -.3),
                tk=('dad', (-5.4 - 1.2 * c, -8.2 - 2.4 * c, -2.6 + 3.2 * c), (-1, .5, -.4)), tl=('dad', (5.4 - 1.2 * c, -8.2 + 2.4 * c, -2.6 - 3.2 * c), (1, .5, -.4)), mata='tutup' if b > .8 else 'buka', mulut=1), None


def _hp(g, t, D, layar='8fd0e2'):
    g.bagian(); g.kotak(t + np.array([0, -.8, 1.4]), (2.8, .9, 4.6), polos_('20262f'), D); g.kotak(t + np.array([0, -.8, 1.4]) + D @ np.array([0, .45, 0]), (2.2, .3, 3.8), Bahan(ramp('4a8aa0 6fb4c8 9ad4e2 c8eef4 f4ffff'), dasar=.6), D)


def f_selfie(u):
    """Merekam video diri: satu tangan terulur memegang HP, tangan lain memberi tanda dua jari."""
    s = math.sin(TAU * u); p = diam(u); p['tl'] = ('ik', (10.5 + .4 * s, -11.5, 40 + .4 * s), (1, .4, -.6)); p['tk'] = ('ik', (-9.2, -5.4, 40 + 1.0 * s), (-1, .3, -.6)); p['hr'] = (-.14, -.04, .10 * s); p['cr'] = (0, 0, .06); p['mulut'] = 1 if s > -.4 else 2
    def al(g, J, b): _hp(g, J['tL'], rz(-.7)); t = J['tK']; g.bagian(); [g.kapsul(t, t + np.array([x, -.4, 3.4]), .55, .5, b['kulit'], 6) for x in (-.9, .9)]
    return p, al


def f_main_hp(u):
    """Berdiri menunduk menggulir layar HP."""
    s = math.sin(TAU * u); p = diam(u); p['tl'] = ('ik', (1.6, -9.2, 28.5), (1, .5, -.6)); p['tk'] = ('ik', (-1.2, -10.4, 28.8 + .9 * s), (-1, .5, -.6)); p['hr'] = (.03 * s, .30, .02); p['cr'] = (0, .08, 0)
    return p, lambda g, J, b: _hp(g, J['tL'] + np.array([-1.2, -.6, 0]), rx(-.75))


def f_nangis(u):
    """Menangis: kedua kepalan mengucek mata, bahu naik turun, air mata jatuh."""
    s = math.sin(TAU * u); b = abs(math.sin(TAU * u)); p = pose(h=(0, .3, -1.0 - .5 * b), cr=(0, .10 + .05 * b, 0), hr=(.05 * s, .10, .05 * s), kl=(2.8, -.6, 0, 0, .3), kk=(-2.8, .2, 0, 0, -.3), tk=('kep', (-3.0 + .4 * s, -6.4, -.2 + .4 * b), (-1, .2, -.6)), tl=('kep', (3.0 + .4 * s, -6.4, -.2 + .4 * b), (1, .2, -.6)), mata='tutup', mulut=2 if b > .3 else 1)
    def al(g, J, b_): J['butir'] = [(J['K'] + J['Rh'] @ np.array([sx * (2.6 + .8 * ((k * .33 + u) % 1)), -6.4, -1.4]) - np.array([0, 0, ((k * .33 + u) % 1) * 9]), AIR_[(k + 1) % 4]) for k in range(3) for sx in (-1, 1)]
    return p, al


def f_olok(u):
    """Mengolok: kedua tangan melambai di samping telinga dan lidah menjulur."""
    s = math.sin(TAU * u); p = diam(u); p['tk'] = ('kep', (-7.4 - .8 * s, -1.6, 1.5), (-1, .2, -.5)); p['tl'] = ('kep', (7.4 - .8 * s, -1.6, 1.5), (1, .2, -.5)); p['hr'] = (.08 * s, -.06, .16 * s); p['h'] = (.8 * s, 0, -1.0 - .6 * abs(s)); p['mulut'] = 2
    def al(g, J, b): q = J['K'] + J['Rh'] @ (np.array([0, -5.6, -4.6]) * J['hs']); g.bagian(); g.elips(q, (.9, .8, 1.3), polos_('d9566a'))
    return p, al


def f_elus(u):
    """Orang dewasa berlutut dan mengusap kepala anak di depannya."""
    s = math.sin(TAU * u); return pose(h=(0, 2.4, -10.0), pr=(0, .12, 0), cr=(0, .10, 0), hr=(0, .05, .05 * s), kl=(4.4, -6.0, 0, 0, .3), kk=(-4.0, 6.4, 1.2, .8, -.3), tk=('ik', (-3.2, -13.5 + 1.0 * s, 27.5 + .4 * abs(s)), (-1, .4, -.6)), tl=('ik', (4.2, -11.5, 18.5), (1, .5, -.6)), mulut=1 if s > 0 else 0), None


def f_raih(u):
    """Mengambil barang dari rak: menjangkau, menurunkan, melihatnya, lalu memasukkan ke keranjang di lengan."""
    k = [(0, (-6, -8, 27)), (.25, (-3.5, -13, 40)), (.42, (-3.5, -13.5, 39)), (.62, (-1.5, -9.5, 30)), (.8, (4.5, -8.5, 21)), (1, (-6, -8, 27))]; q = kunci(k, u); a = 1. if .3 < u < .85 else 0.; p = diam(0); p['tk'] = ('ik', q, (-1, .4, -.6)); p['tl'] = ('ik', (7.4, -5.0, 22.5), (1, .7, -.2)); p['hr'] = (0, -.14 if u < .45 else .16, 0); p['cr'] = (0, .06 if u < .45 else 0, 0)
    def al(g, J, b):
        t = J['tL'] + np.array([0, -1.0, -4.6]); g.bagian(); g.kotak(t, (7.4, 5.4, 4.6), polos_('c8413a')); g.kapsul(t + (-3.4, 0, 2.2), J['tL'], .5, .5, polos_('8f2a28'), 6); g.kapsul(t + (3.4, 0, 2.2), J['tL'], .5, .5, polos_('8f2a28'), 6)
        if a: g.bagian(); g.kotak(J['tK'] + np.array([0, -1.6, 1.0]), (3.0, 2.4, 3.8), polos_('e0a840'))
    return p, al


def f_tunjuk(u):
    """Menunjuk ke depan sambil menoleh."""
    s = math.sin(TAU * u); p = diam(u); p['tk'] = ('ik', (-4.0, -13.6, 33 + .8 * s), (-1, .4, -.6)); p['hr'] = (.10 * s, 0, 0); p['mulut'] = 2 if s > 0 else 1
    def al(g, J, b): t = J['tK']; g.bagian(); g.kapsul(t, t + (0, -3.0, .4), .6, .5, b['kulit'], 6)
    return p, al


def f_semangat(u):
    """Mengepalkan tangan ke atas tiga kali."""
    a = abs(math.sin(math.pi * u * 2)); p = diam(0); p['tk'] = ('ik', (-8.2, -3.0, 37 + 14 * a), (-1, .2, -.5)); p['tl'] = ('ik', (6.8, -5.4, 27 + 2 * a), (1, .5, -.4)); p['h'] = (0, 0, -1.6 + 1.6 * a); p['mulut'] = 2 if a > .4 else 1; p['hr'] = (0, -.08 * a, 0); return p, None


# ---------------------------------------------------------------- gerak khas skin
def f_orasi(u):
    """Berpidato berapi-api: telunjuk ke langit, tangan lain mengepal di dada."""
    s = math.sin(TAU * u); b = .5 + .5 * s; p = diam(u); p['tk'] = ('ik', (-8.6, -4.0 - 1.5 * b, 46 + 5.0 * b), (-1, .2, -.5)); p['tl'] = ('dad', (3.6, -7.4 - 1.4 * b, -4.4), (1, .5, -.5)); p['cr'] = (.10 * s, -.06, 0); p['hr'] = (-.08 * s, -.10, 0); p['mulut'] = [2, 1, 2, 0, 2, 1][int(u * 6) % 6]
    def al(g, J, b_): t = J['tK']; g.bagian(); g.kapsul(t, t + (0, -.4, 3.4), .6, .5, b_['kulit'], 6)
    return p, al


def f_pesawat(u):
    """Menerbangkan model pesawat dengan tangan, naik turun seperti lepas landas."""
    s, c = math.sin(TAU * u), math.cos(TAU * u); q = np.array([-9.0 - 2.5 * c, -5.0, 46 + 4.0 * s]); p = diam(u); p['tk'] = ('ik', q, (-1, .2, -.5)); p['hr'] = (.22 * c, -.18, 0); p['tl'] = ('ik', (6.8, -3.4, 23.5), (1, .9, .2)); p['mulut'] = 1; p['cr'] = (.08 * c, -.04, 0)
    def al(g, J, b):
        R = ry(-.35 * c) @ rz(1.35); o = J['tK'] + np.array([0, -1.0, 2.6]); P = polos_('eef2f4'); g.bagian(); g.kapsul(o + R @ np.array([0, 7.0, 0]), o + R @ np.array([0, -6.4, 0]), 1.0, 1.6, P, 10); g.kotak(o + R @ np.array([0, -.6, .6]), (17, 2.8, .7), P, R); g.kotak(o + R @ np.array([0, 6.4, 2.0]), (.7, 2.2, 3.8), polos_('c23a30'), R); g.kotak(o + R @ np.array([0, 6.6, 3.6]), (6.0, 1.7, .6), P, R)
        for x in (-4.6, 4.6): g.kapsul(o + R @ np.array([x, .4, .4]), o + R @ np.array([x, -2.8, .4]), .8, .9, polos_('5a6a78'), 8)
    return p, al


def f_gitar(u):
    """Memetik gitar sambil berdiri dan bernyanyi."""
    s = math.sin(TAU * u * 2); p = diam(u); p['tk'] = ('ik', (-3.6 + .8 * s, -9.4, 24.0 + 1.6 * s), (-1, .5, -.4)); p['tl'] = ('ik', (12.4, -7.0, 31.0), (1, .4, -.6)); p['hr'] = (-.06, .06, .06 * math.sin(TAU * u)); p['mulut'] = 1 if u < .6 else 2
    def al(g, J, b):
        k = polos_('c98a42'); g.bagian(); g.elips((-4.4, -7.4, 22.6), (4.6, 1.9, 4.2), k); g.elips((.4, -7.4, 24.4), (3.4, 1.8, 3.2), k); g.elips((-1.6, -9.0, 23.8), (1.4, .5, 1.4), b['gelap']); g.bagian(); g.kapsul((2.6, -7.8, 25.6), (15.4, -7.2, 32.4), .85, .75, polos_('5a3822'), 6); g.kapsul((15.4, -7.2, 32.4), (18.0, -6.8, 33.8), 1.2, 1.1, b['gelap'], 6)
    return p, al


DS = ('d', 's')
TAMBAH.update({
    'ngemil': (lambda: seri(f_ngemil, 6), DS), 'ngopi': (lambda: seri(f_ngopi, 6), DS), 'mandi': (lambda: seri(f_mandi, 8), ('d',)), 'cuci_tangan': (lambda: seri(f_cuci_tangan, 6), DS + ('u',)), 'tergelincir': (lambda: [f_tergelincir(q) for q in (.04, .14, .24, .34, .44, .54, .64, .8, .93)], DS),
    'lelah': (lambda: seri(f_lelah, 4), DS), 'batuk': (lambda: [f_batuk(q) for q in (.0, .12, .25, .38)], DS), 'joget': (lambda: seri(f_joget, 8), DS), 'selfie': (lambda: seri(f_selfie, 4), ('d',)), 'main_hp': (lambda: seri(f_main_hp, 3), DS), 'nangis': (lambda: seri(f_nangis, 4), DS), 'olok': (lambda: seri(f_olok, 4), DS),
    'elus': (lambda: seri(f_elus, 4), ('s',)), 'raih': (lambda: seri(f_raih, 7), ('u', 's')), 'tunjuk': (lambda: seri(f_tunjuk, 3), DS), 'semangat': (lambda: seri(f_semangat, 6), ('d',)), 'orasi': (lambda: seri(f_orasi, 6), ('d',)), 'pesawat': (lambda: seri(f_pesawat, 8), ('d',)), 'gitar': (lambda: seri(f_gitar, 6), ('d',)),
    'makan_s': (lambda: seri(f_makan, 6), DS), 'minum_s': (lambda: seri(f_minum, 5), DS),
})
KEGIATAN['petani'] = KEGIATAN.get('petani', ()) + ('ngemil', 'ngopi', 'mandi', 'cuci_tangan', 'tergelincir', 'lelah', 'batuk', 'joget', 'selfie', 'main_hp', 'raih', 'semangat', 'elus', 'tunjuk', 'makan_s', 'minum_s', 'nangis')
HIDUP = {
    'ngopi': 'remaja_a remaja_b kantor_a kantor_b bapak_a bapak_b ibu_a ibu_b ibu_c warga_a warga_c warga_e vina reza tio iky bayu bian riski dimas rina andi jurnalis sopir_a sopir_b guru_a guru_b pak_kades pak_joko murid_sma_l murid_sma_p lisya barista haqi afan',
    'main_hp': 'remaja_a remaja_b kantor_a kantor_b warga_e warga_a iky vina reza murid_sma_l murid_sma_p murid_smp_p jurnalis dimas sopir_b lisya barista pelayan haqi bapak_b ibu_b satpam',
    'selfie': 'remaja_a remaja_b iky vina gadis murid_sma_p lisya jurnalis haqi ibu_c rina', 'joget': 'remaja_a gadis remaja_b murid_sd_l bapak_a ibu_c lisya iky haqi warga_b bocah_l bocah_p bu_sari dimas',
    'nangis': 'murid_sd_l murid_sd_p murid_sd_q bocah_l bocah_p warga_b gadis', 'olok': 'murid_sd_l murid_sd_q bocah_l bocah_p warga_b murid_smp_l', 'tunjuk': 'murid_sd_p murid_sd_l murid_sd_q bocah_l bocah_p gadis warga_b ibu_a ibu_b ibu_c bapak_a bapak_b guru_a guru_b',
    'elus': 'ibu_a ibu_b ibu_c bapak_a bapak_b guru_a guru_b nenek kakek vina bu_sari pak_tani lisya warga_a warga_c perawat_a',
    'raih': 'ibu_a ibu_b ibu_c bapak_a bapak_b warga_a warga_c remaja_b kantor_b lisya pelayan kopdes_b', 'batuk': 'ibu_a ibu_b ibu_c bapak_a bapak_b nenek kakek warga_a warga_b warga_c warga_d warga_e remaja_a remaja_b pak_tani bu_sari pak_joko dimas rina andi bocah_l bocah_p murid_sd_l murid_sd_p murid_sd_q lisya vina haqi pekerja_a pekerja_b gadis',
    'lari': 'bocah_l bocah_p murid_sd_p', 'duduk': 'bocah_l bocah_p lisya barista pelayan', 'lambai': 'bocah_l bocah_p lisya barista pelayan', 'kotak': 'lisya pelayan', 'catat': 'lisya pelayan', 'sapu': 'lisya barista', 'kelereng': 'bocah_l', 'tendang': 'bocah_l', 'ambil': 'lisya barista bocah_p bocah_l', 'tepuk': 'bocah_p bocah_l lisya barista', 'aduk': 'barista', 'kotak_diam': 'lisya pelayan', 'periksa': 'lisya', 'poster': 'lisya',
}
for _k, _v in HIDUP.items():
    for _n in _v.split():
        if _n in ORANG and _k not in KEGIATAN.get(_n, ()): KEGIATAN[_n] = KEGIATAN.get(_n, ()) + (_k,)
gerak.LENGKAP |= {'lisya'}
