"""Gerak: setiap animasi adalah pose yang dihitung per frame, bukan salinan frame lain.

Jalan dan lari memakai telapak yang menapak lalu mundur dengan laju tetap, jadi permainan bisa
memajukan frame menurut jarak tempuh dan kaki tidak meluncur. JARAK mencatat panjang satu putaran.
"""
from orang import *
import seragam

JARAK = {'jalan': 34., 'lari': 62., 'bawa': 30., 'dorong': 30.}     # pixel per putaran


def kunci(ks, u):
    """Interpolasi halus antar kunci [(waktu, nilai)] pada u 0..1."""
    for (a, x), (b, y) in zip(ks, ks[1:]):
        if u <= b:
            t = (u - a) / max(1e-6, b - a); t = t * t * (3 - 2 * t)
            return np.asarray(x, float) * (1 - t) + np.asarray(y, float) * t
    return np.asarray(ks[-1][1], float)


def telapak(ph, S, angkat, tumpu=.5, x=3.1):
    """Kedudukan satu telapak pada fase ph: menapak lalu mengayun."""
    ph %= 1.
    if ph < tumpu:
        q = ph / tumpu; y = -S / 2 + S * q
        a = -.34 * (1 - q / .22) if q < .22 else (0 if q < .62 else .75 * (q - .62) / .38)
        z = 4.2 * math.sin(max(0, a)) * 1.0
        return (x, y, z, a)
    q = (ph - tumpu) / (1 - tumpu); e = q * q * (3 - 2 * q)
    return (x, S / 2 - S * e, 3.0 * (1 - q) + angkat * math.sin(math.pi * q), .75 * (1 - q) - .34 * q)


def langkah(u, S=17., angkat=3.2, ayun=.56, condong=.04, turun=1.7, bawa=False, siku=.28):
    c = math.cos(TAU * u); s = math.sin(TAU * u)
    # kaki kiri maju pada u=0; berat badan pindah ke kaki yang menapak
    k = dict(kl=telapak(u, S, angkat), kk=telapak(u + .5, S, angkat, x=-3.1),
             h=(.8 * s, 0, -turun * abs(c) ** 1.3), pr=(-.10 * c, condong, .035 * s), cr=(.20 * c, .02, -.05 * s), hr=(-.06 * c, .02 - .03 * abs(c), 0))
    k['tl'] = ('fk', -ayun * c, .10, siku + .22 * max(0, -c)); k['tk'] = ('fk', ayun * c, .10, siku + .22 * max(0, c))
    return pose(**k)


def diam(u, **k):
    b = .5 - .5 * math.cos(TAU * u)          # napas
    s = math.sin(TAU * u)
    p = pose(h=(.55 * s, 0, -.55 * b), cr=(.02 * s, -.02 * b, -.02 * s), hr=(.05 * s, .03 * b, 0), kl=(3.4, -.6, 0, 0), kk=(-3.3, .8, 0, 0),
             tl=('fk', .10 + .03 * b, .13 + .05 * b, .26), tk=('fk', .04 + .04 * b, .13 + .05 * b, .30))
    p.update(k); return p


# ------------------------------------------------------------------ alat
def tongkat(g, b, a, c, r, m='kayu'):
    g.bagian(); g.kapsul(a, c, r, r, b[m], 8)


def cangkul(P, D, g, b):
    """P = titik tengah genggaman, D = arah gagang ke mata cangkul."""
    a = P - D * 9; c = P + D * 17
    tongkat(g, b, a, c, .8)
    n = np.cross(D, [1., 0, 0]); n /= np.linalg.norm(n) + 1e-9
    if n[2] > 0: n = -n
    g.bagian(); q = c + D * .4
    g.segi([q + np.array([-3.4, 0, 0]) - n * -.5, q + np.array([3.4, 0, 0]) - n * -.5, q + np.array([2.9, 0, 0]) + n * 7.5 - D * 1.6, q + np.array([-2.9, 0, 0]) + n * 7.5 - D * 1.6], b['besi'])
    g.kapsul(q - D * .5, q + n * 1.2, 1.2, 1.1, b['gelap'], 8)


def f_cangkul(u):
    a = kunci([(0, 60), (.30, 118), (.42, 112), (.56, -30), (.72, -34), (.86, 8), (1, 60)], u); a = math.radians(float(a))
    P = kunci([(0, (0, -9, 28)), (.30, (0, -5, 41)), (.42, (0, -6, 41)), (.56, (0, -13.5, 20)), (.72, (0, -10.5, 18.5)), (.86, (0, -9, 22)), (1, (0, -9, 28))], u)
    ln = float(kunci([(0, .10), (.30, -.12), (.42, -.10), (.56, .62), (.72, .58), (1, .10)], u)); dz = float(kunci([(0, -1), (.30, .2), (.42, 0), (.56, -4.2), (.72, -4.4), (1, -1)], u))
    D = np.array([0, -math.cos(a), math.sin(a)])
    p = pose(h=(0, 1.5 * ln, dz), pr=(0, ln * .55, 0), cr=(0, ln * .55, 0), hr=(0, -.1 + (.1 if ln > .4 else 0), 0), kl=(4.2, -5, 0, 0), kk=(-4.0, 4.5, 1.0 if ln > .3 else 0, .25 if ln > .3 else 0),
             tk=('ik', P - D * 4.5), tl=('ik', P + D * 5), sarung_tangan=True, mata='tutup' if .5 < u < .62 else 'buka')
    return p, lambda g, J, b: cangkul(P, D, g, b)


def f_tanam(u):
    dz = float(kunci([(0, 0), (.22, -9.5), (.80, -10), (1, 0)], u)); ln = float(kunci([(0, .06), (.22, .72), (.8, .78), (1, .06)], u))
    tek = math.sin(max(0, min(1, (u - .42) / .36)) * TAU * 1.5) if .42 < u < .78 else 0
    y, z = (-10.5, 23) if u < .02 else kunci([(0, (-8, 24)), (.24, (-14, 7)), (.40, (-14, 5.6)), (.80, (-14, 4.4)), (1, (-8, 24))], u)
    sep = float(kunci([(0, 3.0), (.36, 3.0), (.46, 5.0), (1, 5.0)], u))
    p = pose(h=(0, 3.2 * ln, dz), pr=(0, ln * .55, 0), cr=(0, ln * .50, 0), hr=(0, .12 * ln, 0), kl=(4.4, -4.5, 0, 0, .5), kk=(-4.2, 4.5, 2.2 * min(1, -dz / 8), .7 * min(1, -dz / 8), -.5),
             tl=('ik', (sep, y, z + (1.4 * tek if tek > 0 else 0)), (1, .6, -.2)), tk=('ik', (-sep, y, z + (-1.4 * tek if tek < 0 else 0)), (-1, .6, -.2)), sarung_tangan=True)
    def al(g, J, b):
        yy = -14.5; zz = max(0, z - 5.6) if u < .40 else 0
        if u > .92: return
        base = np.array([0, y if u < .3 else yy, zz])
        g.bagian()
        if u < .34: g.silinder(base, base + (0, 0, 5), 2.8, b['gelap'], 10, Bahan(RP['soil'], datar=True, dasar=-.6))
        else: g.elips(base + (0, 0, .4), (5.2, 3.8, 1.8), Bahan(RP['soil'], dasar=-.3))
        g.bagian(); o = base + np.array([0, 0, 4.5 if u < .34 else 1])
        for a, l in ((-.7, 9), (0, 12), (.75, 9), (.3, 10)):
            g.kapsul(o, o + np.array([math.sin(a) * l * .8, -.6, math.cos(a) * l]), .75, .35, b['pelepah'], 6)
    return p, al


def f_sabit(u):
    a = float(kunci([(0, .9), (.25, 1.35), (.55, -.9), (.75, -.75), (1, .9)], u)); dz = float(kunci([(0, -5), (.25, -5), (.55, -7.4), (1, -5)], u))
    hk = np.array([-3.5 - math.sin(a) * 9.5, -8 - math.cos(a) * 5.5, 9.5 + abs(a) * 1.2])
    p = pose(h=(-.8 * a, 2.5, dz), pr=(-.16 * a, .38, 0), cr=(-.30 * a, .46, 0), hr=(.2 * a, .10, 0), kl=(4.8, -5, 0, 0, .4), kk=(-4.6, 4.2, .8, .2, -.4),
             tk=('ik', hk, (-1, .5, .1)), tl=('ik', (5.5, -9, 13), (1, .5, 0)), sarung_tangan=True)
    def al(g, J, b):
        d = np.array([-math.sin(a), -math.cos(a) * .8, -.25]); d /= np.linalg.norm(d); h = J['tK']; g.bagian(); g.kapsul(h - d, h + d * 4.5, .8, .8, b['kayu'], 8); s = np.array([d[1], -d[0], 0]); s = -s
        q = h + d * 4.5; pr = q
        g.bagian()
        for i in range(1, 7):
            t = i / 6 * 2.5; c = q + d * math.sin(t) * 5.2 + s * (1 - math.cos(t)) * 3.4; g.kapsul(pr, c, .95 - i * .08, .87 - i * .08, b['besi'], 6); pr = c
    return p, al


def f_siram(u):
    s = math.sin(TAU * u); tl = float(kunci([(0, .15), (.2, .55), (.8, .55), (1, .15)], u))
    P = np.array([1.2 * s, -11.5, 23 + .4 * s])
    p = pose(h=(.5 * s, .8, -1.2), pr=(.03 * s, .10, 0), cr=(.05 * s, .14, 0), hr=(0, .16, 0), kl=(4, -3, 0, 0), kk=(-3.8, 3, 0, 0), tk=('ik', P + (-1.5, 3.6, 6.4 + tl * 2), (-1, .6, -.3)), tl=('ik', P + (2.6, 3.0, 3 + tl * 2), (1, .5, -.5)), sarung_tangan=True)
    def al(g, J, b):
        R = rx(tl); at = lambda v: P + R @ np.array(v, float)
        g.bagian(); g.putar([(0, 3.9), (6.5, 3.5)], at((0, 0, -2)), R, b['gembor'], 14); g.segi([at((3.5 * math.cos(k), 3.5 * math.sin(k), 4.4)) for k in np.linspace(0, TAU, 12)[:-1]], b['gelap'], n=R @ np.array([0, 0, 1.]))
        g.bagian(); g.kapsul(at((0, -3, -.6)), at((0, -10.5, 5.4)), 1.0, .8, b['gembor'], 8); g.elips(at((0, -10.9, 5.6)), (1.9, 1.5, 1.3), b['gembor'])
        pr = at((0, 3.2, 3))
        for k in range(1, 6): c = at((0, 3.2 - math.sin(k / 5 * math.pi) * -2.4 - k * .7, 3 + k * 1.3)); g.kapsul(pr, c, .6, .6, b['gembor'], 6); pr = c
        if .12 < u < .92:
            o = at((0, -12.2, 5.4)); J['butir'] = []
            for k in range(26):
                t = ((k * .37 + u * 2) % 1); x = ((k * 5) % 7 - 3) * .85
                q = o + np.array([x * (1 + t * .9), -t * 6.5, -t * t * (o[2] - 1) - t * 1.0]); J['butir'].append((q, rgb(('8fd0e2', 'c4ecf2', '5fa9c6')[k % 3]))); k % 2 or J['butir'].append((q + (0, .2, 1.1), rgb('6db4cc')))
    return p, al


def f_pupuk(u):
    a = float(kunci([(0, 0), (.28, 0), (.42, -.6), (.68, 1.3), (.84, 1.2), (1, 0)], u))
    amb = u < .28 or u > .92
    hk = np.array([3.5, -6.0, 23]) if amb else np.array([-2.5 - 9.5 * math.sin(a), -7 - 7.5 * math.cos(a), 25.5 + 1.5 * math.sin(a)])
    if u >= .28: hk = hk * min(1, (u - .2) / .16) + np.array([3.5, -6, 23]) * (1 - min(1, (u - .2) / .16))
    p = pose(h=(-.5 * a, 0, -.8 - .5 * abs(a)), pr=(-.08 * a, .06, 0), cr=(-.26 * a, .10, 0), hr=(-.12 * a, .12, 0), kl=(4, -3.2, 0, 0), kk=(-3.6, 3, 0, 0), tk=('ik', hk, (-1, .5, -.4)), tl=('ik', (8.0, -5.0, 22), (1, .7, -.2)), sarung_tangan=True)
    def al(g, J, b):
        c = np.array([6.3, -6.8, 14.8]); m = Bahan(kain('c9583c')); g.bagian(); g.putar([(0, 3.1), (6.8, 4.2)], c, np.eye(3), m, 14); g.segi([c + (4.1 * math.cos(k), 4.1 * math.sin(k), 6.5) for k in np.linspace(0, TAU, 14)[:-1]], b['karung'], n=(0, 0, 1)); g.kapsul(c + (-4, 0, 6.6), J['tL'] + (-1.5, 0, -.5), .4, .4, b['gelap'], 5); g.kapsul(c + (4, 0, 6.6), J['tL'] + (.5, 0, -.5), .4, .4, b['gelap'], 5)
        if .46 < u < .90:
            t = (u - .46) / .44; h = J['tK']
            for k in range(22):
                q = -.6 + 1.9 * min(1, t * 1.3) - k * .07; r = 11 + t * 9 + (k % 4) * 1.4; z = max(.5, 25 * (1 - t * 1.05) - (k % 3))
                J.setdefault('butir', []).append((np.array([-2.5 - r * math.sin(q), -7 - r * math.cos(q) * .8, z]), rgb(('f3e9c9', 'dccba2', 'e88f6a')[k % 3])))
    return p, al


def f_semprot(u):
    s = math.sin(TAU * u); pm = math.sin(TAU * u * 2)
    hk = np.array([-3.5 + 4 * s, -10.5, 26])
    D = np.array([.55 * s, -1, .12]); D /= np.linalg.norm(D)
    p = pose(h=(.5 * s, 0, -.6), pr=(.05 * s, .04, 0), cr=(.12 * s, .08, 0), hr=(.10 * s, .05, 0), kl=(4, -3, 0, 0), kk=(-3.8, 2.6, 0, 0), tk=('ik', hk, (-1, .6, -.5)), tl=('ik', (8.5, -2.5 + pm * .8, 23.5 + pm * 1.8), (1, .8, -.2)), sarung_tangan=True, alat='semprot')
    def al(g, J, b):
        h = J['tK']; tongkat(g, b, h - D * 2, h + D * 14, .6, 'besi'); g.bagian(); g.kapsul(h - D * 2, h + D * 2.2, 1.1, 1.0, b['gelap'], 8); q = J['C'] + J['Rc'] @ np.array([-3, 5, -8]); g.kapsul(q, h - D * 2, .5, .5, b['gelap'], 6); t = J['tL']; g.kapsul(t + (0, -1, 0), t + (0, 8.5, -1.5), .6, .6, b['besi'], 6)
        J['butir'] = []
        for k in range(34):
            a = ((k * .29 + u * 3) % 1); c = h + D * (14.5 + a * 13) + np.array([((k * 7) % 9 - 4) * a * 1.1, 0, ((k * 5) % 7 - 3) * a * 1.2 - a * a * 4]); J['butir'].append((c, rgb(('eefaf5', 'c6e6e0', 'dcf3ec')[k % 3])))
    return p, al


def f_panen(u):
    """Egrek: kait diletakkan di pangkal tandan lalu ditarik dengan berat badan."""
    tarik = float(kunci([(0, 0), (.18, -.25), (.34, 0), (.52, 1), (.64, .92), (.80, 0), (1, 0)], u)); g_ = float(kunci([(0, 0), (.18, 1), (.34, .2), (.52, 0), (1, 0)], u))
    a = math.radians(80 - 5 * g_ + 1.5 * tarik); D = np.array([.06 * g_, -math.cos(a), math.sin(a)])
    P = np.array([0, -7.5 + .8 * tarik, 31 + 2.5 * g_ - 6.5 * tarik])
    p = pose(h=(0, 1.6 * tarik, -.4 - 4.2 * tarik), pr=(0, -.06 - .10 * tarik, 0), cr=(.10 * g_, -.08 + .16 * tarik, 0), hr=(0, -.42 + .10 * tarik, 0), kl=(4.0, -5.2, 0, 0), kk=(-4.0, 4.6, 0, 0),
             tk=('ik', P - D * 4.0, (-1, .5, -.6)), tl=('ik', P + D * 6.5, (1, .3, -.8)), sarung_tangan=True, mata='tutup' if .46 < u < .6 else 'buka')
    def al(g, J, b):
        c = P + D * 58; tongkat(g, b, P - D * 15, c, .75); g.bagian(); pr = c; n = np.array([.85, -.5, 0.]); n /= np.linalg.norm(n)
        g.kapsul(c - D * 2, c + D * .6, 1.1, 1.0, b['gelap'], 6)
        for i in range(1, 9):
            t = i / 8 * 2.9; q = c + D * math.sin(t) * 6.0 + n * (1 - math.cos(t)) * 3.8; g.kapsul(pr, q, 1.0 - i * .07, .93 - i * .07, b['besi'], 6); pr = q
    return p, al


def tandan(g, b, c, r=5.4, R=None):
    g.bagian(); g.elips(c, (r, r * .86, r * 1.02), b['buah'], R, 16, 10); g.kapsul(np.asarray(c) + (0, 0, r * .8), np.asarray(c) + (.8, 0, r * 1.5), 1.1, .9, b['kayu'], 6)


def bawa(p, lepas=0):
    """Tandan dipanggul di bahu kanan, tangan kanan menahan."""
    p['tk'] = ('ik', (-9.0, -4.2, 42.5 + p['h'][2]), (-1, -.4, -.3)); p['cr'] = (p['cr'][0] * .4, .05, .10 + p['cr'][2]); p['hr'] = (.05, .03, -.12); p['sarung_tangan'] = True
    def al(g, J, b): tandan(g, b, J['SK'] + np.array([-3.2, .9, 6.6]), 5.6)
    return p, al


def f_ambil(u):
    d = float(kunci([(0, 0), (.38, 1), (.56, 1), (1, 0)], u))
    p = pose(h=(0, 3 * d, -9 * d), pr=(0, .42 * d, 0), cr=(.12 * d, .52 * d, 0), hr=(0, .05 * d, 0), kl=(4, -4.5, 0, 0, .4), kk=(-4, 4, 2 * d, .6 * d, -.4), tk=('ik', kunci([(0, (-7.5, -3, 22)), (.38, (-1.5, -13, 3.5)), (.56, (-1, -12, 3.5)), (1, (-3, -9, 27))], u), (-1, .5, -.3)), tl=('ik', kunci([(0, (7.5, -2, 21)), (.38, (6, -8, 13)), (1, (7, -2.5, 22))], u), (1, .6, -.3)))
    return p, None


def f_bicara(u, gaya=0):
    s = math.sin(TAU * u); c = math.cos(TAU * u)
    p = diam(u); p['mulut'] = [1, 0, 2, 0, 1, 1, 0, 2][int(u * 8) % 8]; p['hr'] = (.10 * s, .05 * c, .05 * s)
    if gaya == 0: p['tk'] = ('ik', (-7.5 - 1.8 * s, -8.5 - 1 * c, 29 + 2.4 * s), (-1, .4, -.8)); p['tl'] = ('fk', .1, .16, .35 + .1 * s)
    elif gaya == 1: p['tk'] = ('ik', (-6.5 - 2 * s, -8.5, 27 + 1.5 * c), (-1, .4, -.8)); p['tl'] = ('ik', (6.5 + 2 * s, -8.5, 27 + 1.5 * c), (1, .4, -.8))
    else: p['tk'] = ('ik', (-7.0, -1.0, 23.5), (-1, .9, .3)); p['tl'] = ('ik', (6 + 1.5 * s, -8, 28 + 2.2 * c), (1, .4, -.8))
    return p, None


def f_duduk(u):
    b = .5 - .5 * math.cos(TAU * u)
    p = pose(h=(0, 5.5, -11.2), pr=(0, .02, 0), cr=(0, .06 + .03 * b, 0), hr=(.10 * math.sin(TAU * u), .02 * b, 0), kl=(3.8, -7.0, 0, 0), kk=(-3.8, -6.2, 0, 0), tl=('ik', (4.6, -4.6, 16.4), (1, .8, .2)), tk=('ik', (-4.6, -4.2, 16.4), (-1, .8, .2)), duduk=True)
    return p, None


def f_seka(u):
    """Mengangkat caping sedikit dan menyeka keringat."""
    a = float(kunci([(0, 0), (.25, 1), (.72, 1), (1, 0)], u)); s = math.sin(TAU * u * 2) * a
    p = diam(u); p['tk'] = ('ik', np.array([-7.2, -2, 20]) * (1 - a) + np.array([-2.5 + 2.4 * s, -7.0, 43]) * a, (-1, -.2, -.4)); p['hr'] = (0, .10 * a, .06 * s); p['mata'] = 'tutup' if .25 < u < .75 else 'buka'
    return p, None


def f_lambai(u):
    s = math.sin(TAU * u); p = diam(u); p['tk'] = ('ik', (-11 + 2.6 * s, -3, 46), (-1, .2, -.5)); p['mulut'] = 1; p['cr'] = (0, 0, .05)
    return p, None


def f_putar(u):
    s = 1 if u < .5 else -1
    return pose(h=(.6 * s, 0, -1.4), pr=(.22 * s, .02, 0), cr=(-.16 * s, .03, 0), hr=(-.20 * s, 0, 0), kl=(3.4, -3.0 * s, 1.8 if s > 0 else 0, .3 if s > 0 else 0), kk=(-3.4, 3.0 * s, 0 if s > 0 else 1.8, 0 if s > 0 else .3), tl=('fk', .30 * s, .22, .4), tk=('fk', -.30 * s, .22, .4)), None


def f_naik(u):
    a = float(kunci([(0, 0), (.45, 1), (.8, .5), (1, 0)], u))
    p = pose(h=(1.5 * a, 0, 1.2 * a), pr=(0, .10, .16 * a), cr=(0, .12, -.12 * a), kl=(3.0, 0, 0, 0), kk=(-6.5 * a - 3, 3.5 * a, 12 * a, .3 * a, -1.2 * a), tl=('ik', (6, -9, 27), (1, .5, -.6)), tk=('ik', (-6, -9, 27), (-1, .5, -.6)))
    return p, None


def f_sapu(u):
    s = math.sin(TAU * u); P = np.array([2.5 * s, -8, 24]); D = np.array([.42 * s, -.42, -1]); D /= np.linalg.norm(D)
    p = pose(h=(.8 * s, .5, -1.6), pr=(.08 * s, .14, 0), cr=(.16 * s, .22, 0), hr=(0, .12, 0), kl=(4, -3, 0, 0), kk=(-4, 3, 0, 0), tk=('ik', P - D * 5, (-1, .5, -.2)), tl=('ik', P + D * 5.5, (1, .5, -.2)))
    def al(g, J, b):
        c = P + D * 16; tongkat(g, b, P - D * 9, c, .65); g.bagian(); g.putar([(0, .9), (2, 1.8), (8, 4.2)], c, D, Bahan(ramp('4d3a1e 7a5f2f a88847 cdb06b e8d49a'), lambda u, v, x, y, z: np.where(np.floor(u * 18).astype(int) % 2 == 0, .7, -.6)), 12, .6)
    return p, al


def f_catat(u):
    s = math.sin(TAU * u * 2); q = u > .7
    p = diam(u); p['hr'] = (0, -.08 if q else .24, 0); p['tl'] = ('ik', (3.6, -8.2, 28), (1, .6, -.6)); p['tk'] = ('ik', (-1.0 + (1.2 * s if not q else -1), -8.6, 30.5 + (.6 * s if not q else -2)), (-1, .6, -.5))
    def al(g, J, b):
        g.bagian(); R = rx(-.75); c = np.array([1.6, -9.4, 29.6]); g.kotak(c, (7.5, 9.5, .6), b['kayu'], R); g.kotak(c + R @ np.array([0, -.3, .5]), (6.3, 7.8, .3), Bahan(ramp('8a8f94 b5b9ba d9dad5 f1f0e8 ffffff'), dasar=.4), R); g.kapsul(J['tK'], J['tK'] + (1.4, -1.0, -1.8), .4, .3, b['gelap'], 5)
    return p, al


def f_periksa(u):
    """Memeriksa pasien: kepala stetoskop ditempelkan ke depan, didengarkan, lalu digeser ke titik kedua."""
    q = float(kunci([(0, 0), (.38, 0), (.5, 1), (.88, 1), (1, 0)], u)); s = math.sin(TAU * u * 2)
    p = pose(h=(0, .3, -.5), pr=(0, .06, 0), cr=(0, .12, 0), hr=(.10 * q - .05, .16 + .05 * s, 0), kl=(3.6, -2.2, 0, 0), kk=(-3.4, 1.6, 0, 0),
             tk=('ik', (-1.4 + 2.6 * q, -13.2, 28.6 - 2.2 * q + .25 * s), (-1, .5, -.3)), tl=('ik', (3.8, -7.6, 26.5), (1, .6, -.6)))
    def al(g, J, b):
        c = J['tK'] + np.array([0, -1.5, 0]); m = J['K'] + np.array([0, -5.2, -9.5]); hs = J['hs']
        g.bagian(); g.kapsul(c, c + np.array([0, -1.1, 0]), 1.35, 1.35, b['besi'], 8)
        J['butir'] = [(m + (c - m) * k / 26 + np.array([0, 0, -3.2 * math.sin(math.pi * k / 26)]), rgb('23272e')) for k in range(27)]
        for x in (-1, 1):                            # selangnya menyusuri rahang, tidak melintasi wajah
            r = J['K'] + np.array([4.9 * hs * x, -1.6, -7.2]); J['butir'] += [(m + (r - m) * k / 8, rgb('23272e')) for k in range(9)]
    return p, al


def f_palu(u):
    a = float(kunci([(0, .2), (.35, 1.0), (.5, -.2), (.62, .1), (1, .2)], u))
    p = pose(h=(0, 2.5, -9.4), pr=(0, .22, 0), cr=(-.16, .34, 0), hr=(0, .16, 0), kl=(4.6, -6.5, 0, 0, .5), kk=(-3.6, 4.5, 2.6, .85, -.4), tk=('ik', (-3.5, -10.5, 13.5 + 8 * a), (-1, .5, -.1)), tl=('ik', (3.5, -11.5, 10), (1, .5, -.2)), sarung_tangan=True, mata='tutup' if .45 < u < .58 else 'buka')
    def al(g, J, b):
        h = J['tK']; an = .3 + a; D = np.array([.1, -math.cos(an), math.sin(an)]); tongkat(g, b, h - D * 1.5, h + D * 6.5, .7); g.bagian(); n = np.array([0, -math.sin(an), -math.cos(an)]); g.kapsul(h + D * 6.5 - n * 1.4, h + D * 6.5 + n * 2.2, 1.3, 1.3, b['besi'], 8)
    return p, al


def f_pancing(u):
    s = math.sin(TAU * u); p, _ = f_duduk(u); p['tk'] = ('ik', (-3, -9, 21 + .5 * s), (-1, .7, -.2)); p['tl'] = ('ik', (1.5, -10.5, 22 + .5 * s), (1, .7, -.2))
    def al(g, J, b):
        a = J['tK'] + (0, 3, -2); D = np.array([.04, -1, .62 + .03 * s]); D /= np.linalg.norm(D); c = a + D * 40; tongkat(g, b, a, c, .85)
        e = c + np.array([0, -5, -c[2] + 1 + .6 * s]); J['butir'] = [(c + (e - c) * k / 60, rgb('d5e2e2')) for k in range(0, 60)] + [(e + (x, 0, z), rgb('d4402f')) for x in (0, 1) for z in (0, 1)]
    return p, al


def f_dorong(u):
    p = langkah(u, 15., 2.8, 0, .16, 1.4); p['tl'] = ('ik', (6.2, -8.5, 20), (1, .8, -.3)); p['tk'] = ('ik', (-6.2, -8.5, 20), (-1, .8, -.3)); p['sarung_tangan'] = True
    def al(g, J, b):
        m = Bahan(kain('3f7a58')); g.bagian()
        for s in (-1, 1): g.kapsul((6.2 * s, -8, 20), (5 * s, -20, 13), .7, .7, b['besi'], 6); g.kapsul((5 * s, -20, 13), (1.5 * s, -36, 6), .7, .7, b['besi'], 6); g.kapsul((5 * s, -19, 13), (5.4 * s, -17, 3), .7, .7, b['besi'], 6)
        g.loft([(np.array([0, -25, 11.]), np.eye(3), 5.2, 6.2), (np.array([0, -25, 18.]), np.eye(3), 7.8, 9.6)], m, 12)
        g.bagian(); roda(g, (0, -36.5, 4.6), 4.6, 1.4, u)
        for x, y, z in ((-3.2, -22, 19), (3.4, -23, 19.6), (0, -28, 20), (-.4, -23, 23.6)): tandan(g, b, (x, y, z), 4.3)
    return p, al


KARET = Bahan(ramp('0c0d10 16181c 25282e 3a3e45 565b62')); PELEK = Bahan(ramp('4a5056 737b81 9aa2a6 c0c7c8 e6eaea'))


def roda(g, c, r, w, u=0., pelek=None, jari=0):
    """Roda bersumbu x: ban, pelek, dan tanda putaran."""
    c = np.asarray(c, float); X = np.array([1., 0, 0]); B = basis(X); pelek = pelek or PELEK
    g.putar([(-w / 2, r * .82), (-w / 2 * .7, r * .97), (0, r), (w / 2 * .7, r * .97), (w / 2, r * .82)], c, B, KARET, 18)
    for s in (-1, 1):
        th = np.linspace(0, TAU, 17)[:-1]; o = c + X * s * w * .5
        g.segi([o + r * .84 * np.array([0, math.cos(k), math.sin(k)]) for k in th], KARET, n=X * s)
        if jari:
            for k in range(jari):
                a = TAU * (k / jari + u); q = np.array([0, math.cos(a), math.sin(a)]); g.kapsul(o + X * s * .2, o + X * s * .2 + q * r * .8, .28, .28, pelek, 4)
        else:
            g.segi([o + X * s * .25 + r * .56 * np.array([0, math.cos(k), math.sin(k)]) for k in th], pelek, n=X * s)
            for k in range(4):
                a = TAU * (k / 4 + u); q = np.array([0, math.cos(a), math.sin(a)]); g.elips(o + X * s * .4 + q * r * .34, (.25, .7, .7), KARET, seg=6, m=4)


# ------------------------------------------------------------------ gerakan orang kota, sekolah, dan aparat
def f_tinju(u):
    """Dua pukulan bergantian dari kuda-kuda; bahu dan pinggul ikut berputar."""
    a = float(kunci([(0, 0), (.16, 1), (.34, 0), (1, 0)], u)); b = float(kunci([(0, 0), (.46, 0), (.64, 1), (.84, 0), (1, 0)], u)); s = math.sin(TAU * u * 2)
    p = pose(h=(.6 * (a - b), -.5 * (a + b), -2.4 - .6 * abs(s)), pr=(.34 * (b - a), .10, 0), cr=(.42 * (b - a), .12, 0), hr=(-.3 * (b - a), .06, 0), kl=(4.6, -4.6, 0, 0), kk=(-4.4, 4.4, .6, .3),
             tl=('dad', (3.4 - 2.4 * a, -6.2 - 9.5 * a, .6 + 1.2 * a), (1, .2, -.9)), tk=('dad', (-3.4 + 2.4 * b, -6.2 - 9.0 * b, .6 + 1.4 * b), (-1, .2, -.9)))
    def al(g, J, b_):
        m = Bahan(kain('d23a34'))
        for k in ('tL', 'tK'): g.bagian(); g.elips(J[k] + (0, -.8, .4), (2.9, 3.2, 2.9), m); g.putar([(0, 1.9), (2.0, 1.9)], J[k] + (0, 1.6, -.4), basis((0, 1, -.2)), Bahan(kain('efe9da')), 10)
    return p, al


def f_hormat(u):
    b = .5 - .5 * math.cos(TAU * u); p = diam(u); p['kl'] = (2.0, 0, 0, 0); p['kk'] = (-2.0, 0, 0, 0); p['tk'] = ('kep', (-4.6, -4.2, 2.6 + .15 * b), (-1, .1, -.35)); p['tl'] = ('fk', .02, .03, .06); p['cr'] = (0, -.05, 0)
    return p, None


def f_tendang(u):
    k = kunci([(0, (-3.1, 0, 0, 0)), (.30, (-3.4, 9.0, 6.5, 1.1)), (.52, (-2.2, -10.0, 4.0, -.5)), (.70, (-2.0, -8.0, 6.0, -.6)), (1, (-3.1, 0, 0, 0))], u); a = float(kunci([(0, 0), (.3, -1), (.55, 1), (1, 0)], u))
    return pose(h=(1.0, -.6 * a, -.8), pr=(.16 * a, -.10 * a, 0), cr=(-.24 * a, .06 - .08 * a, .05), hr=(0, .18, 0), kl=(3.0, -.5, 0, 0), kk=tuple(k), tl=('fk', -.7 * a, .55, .5), tk=('fk', .8 * a, .5, .5)), None


def f_senam(u):
    a = float(kunci([(0, .15), (.28, 1.55), (.5, 2.85), (.72, 1.55), (1, .15)], u)); s = math.sin(TAU * u); j = max(0, math.sin(TAU * u - .6))
    return pose(h=(1.0 * s, 0, -1.0 + 1.2 * j), cr=(0, 0, .12 * s), kl=(3.4 + 1.8 * j, 0, 0, 0), kk=(-3.4 - 1.8 * j, 0, 0, 0), tl=('fk', .05, a, .12), tk=('fk', .05, a, .12), mulut=1 if u > .5 else 0), None


def f_foto(u):
    """Kamera di depan mata; pada satu frame lampu kilatnya menyala."""
    p = diam(u); p['tk'] = ('kep', (-3.0, -8.6, -1.2), (-1, .3, -.8)); p['tl'] = ('kep', (3.0, -8.8, -1.6), (1, .3, -.8)); p['cr'] = (0, .08, 0)
    def al(g, J, b):
        K, R_, hs = J['K'], J['Rh'], J['hs']; at = lambda x, y, z: K + R_ @ (np.array([x, y, z]) * hs)
        g.bagian(); g.kotak(at(0, -8.0, .2), (7.2, 3.2, 4.6), b['gelap'], R_); g.kotak(at(-.4, -8.0, 3.0), (3.0, 2.6, 1.6), b['gelap'], R_); g.bagian(); g.kapsul(at(0, -9.2, 0), at(0, -12.2, -.2), 1.9, 1.7, b['besi'], 12)
        if .55 < u < .75:
            g.bagian(); L = Bahan(ramp('f0e2a0 fff4c8 fffbe6 ffffff ffffff'), datar=True, dasar=2); g.elips(at(2.2, -10.0, 3.4), (3.2, 2.2, 3.2), L)
    return p, al


def f_selang(u):
    """Kuda-kuda menahan nosel; selangnya menjuntai ke belakang dan air menyembur ke depan."""
    s = math.sin(TAU * u); P = np.array([-1.5 + .5 * s, -8.5, 25 + .5 * s]); D = np.array([.05 * s, -1, .22]); D /= np.linalg.norm(D)
    p = pose(h=(0, 1.2, -2.6), pr=(.05, .10, 0), cr=(.05 * s, .10, 0), hr=(0, .02, 0), kl=(4.4, -5.4, 0, 0), kk=(-4.4, 5.4, .6, .3), tk=('ik', P + D * -2, (-1, .7, -.3)), tl=('ik', P + D * 5, (1, .5, -.6)), sarung_tangan=True)
    def al(g, J, b):
        m = Bahan(ramp('6a5a42 94805c bfa97e dccba2 f3e9c9')); g.bagian(); pr = P - D * 3
        for q in ((-4.5, 1.0, 21), (-7.5, 6, 13), (-7.0, 11, 5), (-3.0, 17, 1.4), (4, 21, 1.4)): g.kapsul(pr, q, 1.5, 1.5, m, 8); pr = np.array(q, float)
        g.bagian(); g.kapsul(P - D * 3, P + D * 6, 1.7, 1.5, b['gelap'], 10); g.kapsul(P + D * 6, P + D * 11, 1.5, 2.1, Bahan(EMAS_), 10); J['butir'] = []
        for k in range(70):
            a = ((k * .173 + u * 2) % 1); c = P + D * (12 + a * 30) + np.array([((k * 7) % 9 - 4) * a * .7, 0, ((k * 5) % 7 - 3) * a * .7 - a * a * 6]); J['butir'].append((c, rgb(('eefaf8', 'bfe4ee', 'dcf3f6')[k % 3])))
    return p, al


EMAS_ = ramp('6b4a18 9c7224 d2a53a f0d06a fff0b0')


def f_atur(u):
    """Mengatur lalu lintas: satu tangan menahan, satu tangan mempersilakan."""
    a = float(kunci([(0, 0), (.5, 1), (1, 0)], u)); p = diam(u); p['tl'] = ('dad', (13.0, -3.0, .5), (0, .3, -1)); p['tk'] = ('dad', (-5.5 + 1.0 * a, -9.0 + 6.0 * a, -1.0 + 7.5 * a), (-1, .2, -.7)); p['hr'] = (-.35, 0, 0)
    return p, None


def _tulisan(u, v, x, y, z): return np.where((np.floor(z / 2.1).astype(int) % 2 == 0) & (np.abs(x) < 7.2) & (np.floor(x * 1.3).astype(int) % 5 != 0), -2.6, .4)


def f_poster(u):
    s = math.sin(TAU * u); p = diam(u); p['tk'] = ('dad', (-2.0, -5.6, 2.4 + 1.2 * s), (-1, .3, -.7)); p['tl'] = ('dad', (2.0, -5.6, -3.4 + 1.2 * s), (1, .3, -.7)); p['mulut'] = 2 if s > 0 else 1
    def al(g, J, b):
        a, c = J['tL'], J['tK']; D = np.array([.05 * s, -.02, 1.]); D /= np.linalg.norm(D); q = c + D * 26; tongkat(g, b, a - D * 3, q, .7); g.bagian(); R_ = ry(.05 * s)
        g.kotak(q, (19, 1.0, 12), Bahan(ramp('9a8f78 c4bba4 e4ddc8 f6f1e2 ffffff'), dasar=.3), R_); g.segi([q + R_ @ np.array([x, -.7, z]) for x, z in ((-8.6, 5.2), (8.6, 5.2), (8.6, -5.2), (-8.6, -5.2))], Bahan(ramp('2a2d38 4a4d58 e4ddc8 f6f1e2 ffffff'), _tulisan, dasar=.4), n=R_ @ np.array([0, -1., 0]))
    return p, al


_PL = {}


def polos_(c):
    if c not in _PL: _PL[c] = Bahan(kain(c))
    return _PL[c]


def f_tepuk(u):
    a = abs(math.sin(math.pi * u * 2)); p = diam(u); p['tk'] = ('ik', (-.9 - 3.6 * a, -8.4, 30.5), (-1, .4, -.8)); p['tl'] = ('ik', (.9 + 3.6 * a, -8.4, 30.5), (1, .4, -.8)); p['mulut'] = 1; return p, None


def f_tari(u):
    """Tari pesisir: pinggul mengayun, tangan bergantian naik turun."""
    s, c = math.sin(TAU * u), math.cos(TAU * u); j = max(0, -s)
    return pose(h=(2.0 * s, 0, -1.4 - .6 * abs(c)), pr=(.12 * c, 0, .06 * s), cr=(-.10 * c, 0, -.10 * s), hr=(.12 * s, 0, .10 * s), kl=(3.6, -2.6 * max(0, s), 1.6 * max(0, s), 0), kk=(-3.6, -2.6 * j, 1.6 * j, 0), tk=('ik', (-11.0 + 1.5 * c, -4.5, 33 + 8.5 * s), (-1, .3, -.6)), tl=('ik', (11.0 + 1.5 * c, -4.5, 33 - 8.5 * s), (1, .3, -.6)), mulut=1), None


def f_gendang(u):
    s = math.sin(TAU * u * 2); p, _ = f_duduk(u); p['tk'] = ('ik', (-7.4, -7.6, 20.5 + 3.4 * max(0, s)), (-1, .4, .2)); p['tl'] = ('ik', (7.4, -7.6, 20.5 + 3.4 * max(0, -s)), (1, .4, .2)); p['hr'] = (.06 * s, .10, .04 * s)
    def al(g, J, b): kulit = polos_('e6d6b0'); g.bagian(); g.silinder((-6.4, -8.4, 17.6), (6.4, -8.4, 17.6), 4.7, polos_('8a3f2c'), 14); g.silinder((-6.9, -8.4, 17.6), (-6.4, -8.4, 17.6), 4.5, kulit, 14); g.silinder((6.4, -8.4, 17.6), (6.9, -8.4, 17.6), 4.5, kulit, 14)
    return p, al


def f_gambus(u):
    s = math.sin(TAU * u * 2); p, _ = f_duduk(u); p['tk'] = ('ik', (-3.4 + 1.0 * s, -8.8, 21.5 + 1.8 * s), (-1, .4, .1)); p['tl'] = ('ik', (11.4, -7.2, 27.5 + .5 * s), (1, .5, -.2)); p['hr'] = (-.10, .14, .03 * s); p['mulut'] = 1 if u < .5 else 0
    def al(g, J, b): k = polos_('b9793a'); g.bagian(); g.elips((-3.4, -7.4, 20.6), (5.0, 2.4, 4.2), k); g.elips((-2.6, -9.6, 21), (1.3, .5, 1.3), b['gelap']); g.kapsul((0, -7.6, 22), (15.4, -7.4, 29.4), .95, .7, polos_('6b4226'), 6); g.kapsul((15.4, -7.4, 29.4), (17.2, -6.4, 28), .9, .8, b['gelap'], 5)
    return p, al


def f_pidato(u):
    s, c = math.sin(TAU * u), math.cos(TAU * u); p = diam(u); p['mulut'] = [1, 2, 0, 1, 2, 1][int(u * 6) % 6]; p['tk'] = ('kep', (-1.4, -7.4, -5.6), (-1, .3, -.8)); p['tl'] = ('ik', (7.6 + 2 * s, -7.4, 27.5 + 3 * c), (1, .4, -.8)); p['hr'] = (.10 * s, .02, 0)
    def al(g, J, b): a = J['tK']; g.bagian(); g.kapsul(a + (0, 0, -2.2), a + (.4, .6, 2.2), .6, .6, b['gelap'], 6); g.elips(a + (.5, .8, 3.2), (1.2, 1.2, 1.3), polos_('6a7078'))
    return p, al


def f_salam(u):
    b = .5 - .5 * math.cos(TAU * u); p = diam(u); p['tk'] = ('ik', (-.8, -8.2, 31.5 + .5 * b), (-1, .4, -.7)); p['tl'] = ('ik', (.8, -8.2, 31.5 + .5 * b), (1, .4, -.7)); p['cr'] = (0, .08 + .16 * b, 0); p['hr'] = (0, .10 * b, 0); p['mulut'] = 1; return p, None


def f_bendera(u):
    s = math.sin(TAU * u); p = diam(u); p['tk'] = ('kep', (-8.5 + 1.8 * s, -3.5, 4.0), (-1, .2, -.6)); p['mulut'] = 1
    def al(g, J, b):
        h = J['tK']; D = np.array([-.10 + .30 * s, -.15, 1.]); D /= np.linalg.norm(D); tongkat(g, b, h - D * 2.5, h + D * 12, .5); n = np.array([-1., .25, 0]); n /= np.linalg.norm(n)
        for i, c in enumerate(('d0322c', 'f4f1e6')):
            g.bagian(); a = h + D * (12 - i * 3.2); d = h + D * (8.8 - i * 3.2); w = [n * k * 2.8 + np.array([0, 0, .7 * math.sin(k * 1.3 + TAU * u)]) for k in range(4)]
            for k in range(3): g.segi([a + w[k], a + w[k + 1], d + w[k + 1], d + w[k]], Bahan(kain(c), dasar=.5), n=(0, -1, .2)); g.segi([a + w[k], d + w[k], d + w[k + 1], a + w[k + 1]], Bahan(kain(c), dasar=.2), n=(0, 1, .2))
    return p, al


def f_kelereng(u):
    a = float(kunci([(0, 0), (.4, 0), (.52, 1), (.7, .6), (1, 0)], u))
    p = pose(h=(0, 3.0, -9.0), pr=(0, .34, 0), cr=(0, .40, 0), hr=(0, .02, 0), kl=(4.6, -3.5, 0, 0, .6), kk=(-4.4, 2.6, 1.6, .7, -.6), tk=('ik', (-1.8, -10.5 - 1.6 * a, 3.0 + 1.0 * a), (-1, .5, .2)), tl=('ik', (4.8, -5.5, 9), (1, .6, 0)))
    def al(g, J, b):
        J['butir'] = []
        for k, (x, y, c) in enumerate(((3, -16, '3f8fd0'), (-2, -19, 'd2a53a'), (1, -21.5, '4fa05a'), (-1.8, -13 - 9 * max(0, u - .5) * 2, 'd23a34'))):
            for dx in (0, 1): J['butir'] += [(np.array([x + dx, y, .6]), rgb(c)), (np.array([x + dx, y, 1.6]), mix(rgb(c), (255, 255, 255), .5 if dx == 0 else .1))]
    return p, al


def kardus(g, b, c, s=(12.5, 9.5, 9.0), warna='b98c57'):
    m = Bahan(kain(warna)); g.bagian(); g.kotak(c, s, m); g.kotak(np.asarray(c) + (0, 0, .1), (s[0] * .18, s[1] + .3, s[2] + .3), Bahan(kain('e4d3a4')))


def f_ember(u):
    """Mengayun ember lalu menyiramkan airnya ke depan."""
    y = float(kunci([(0, -8.5), (.28, -5.5), (.5, -15.0), (.72, -14.0), (1, -8.5)], u)); z = float(kunci([(0, 18), (.28, 16), (.5, 26.5), (.72, 24), (1, 18)], u))
    tl = float(kunci([(0, 0), (.28, -.2), (.5, 1.2), (.72, 1.45), (1, 0)], u)); m = float(kunci([(0, .12), (.28, .02), (.5, .26), (.72, .22), (1, .12)], u)); P = np.array([0, y, z])
    p = pose(h=(0, .8, -1.4), pr=(0, m, 0), cr=(0, m * 1.2, 0), hr=(0, .14, 0), kl=(4.2, -3.6, 0, 0), kk=(-4.2, 3.2, 0, 0), tk=('ik', P + (-4.3, .6, 1.2), (-1, .6, -.3)), tl=('ik', P + (4.3, .6, 1.2), (1, .6, -.3)))
    def al(g, J, b):
        R = rx(tl); at = lambda v: P + R @ np.array(v, float)
        g.bagian(); g.putar([(0, 3.1), (4, 3.8), (8, 4.5)], at((0, 0, -4)), R, b['gembor'], 14); g.segi([at((3.9 * math.cos(k), 3.9 * math.sin(k), 3.2)) for k in np.linspace(0, TAU, 12)[:-1]], b['gelap'], n=R @ np.array([0, 0, 1.]))
        if .4 < u < .9:
            o = at((0, 0, 4.5)); J['butir'] = []; a = (u - .4) / .5
            for k in range(34):
                t = max(0., min(1., a * 1.25 - (k % 9) * .045)); x = ((k * 5) % 9 - 4) * .8
                if t <= 0 or t >= 1: continue
                q = o + np.array([x * (.7 + t), -t * 17 - (k % 3), 5.5 * t - 15 * t * t]); J['butir'].append((q, rgb(('8fd0e2', 'c4ecf2', '5fa9c6')[k % 3]))); J['butir'].append((q + (0, 1.0, .9), rgb('8fd0e2')))
    return p, al


def f_kotak(u):
    p = langkah(u, 15., 2.8, 0, -.04, 1.4); p['tl'] = ('dad', (5.8, -8.4, -8.0), (1, .7, -.4)); p['tk'] = ('dad', (-5.8, -8.4, -8.0), (-1, .7, -.4))
    def al(g, J, b): kardus(g, b, (J['tL'] + J['tK']) / 2 + np.array([0, -2.6, 2.4]))
    return p, al


def f_kotak_diam(u):
    p = diam(u); p['tl'] = ('dad', (5.8, -8.4, -8.0), (1, .7, -.4)); p['tk'] = ('dad', (-5.8, -8.4, -8.0), (-1, .7, -.4))
    def al(g, J, b): kardus(g, b, (J['tL'] + J['tK']) / 2 + np.array([0, -2.6, 2.4]))
    return p, al


def f_aduk(u):
    s, c = math.sin(TAU * u), math.cos(TAU * u); q = np.array([2.6 * s, -15 + 2.0 * c, 12.5]); P = np.array([1.2 * s, -8.5 + .8 * c, 24.0]); D = P - q; D /= np.linalg.norm(D)
    p = pose(h=(.4 * s, .8, -.8), pr=(.05 * s, .10, 0), cr=(.08 * s, .16, 0), hr=(0, .16, 0), kl=(4, -2.4, 0, 0), kk=(-3.8, 2.4, 0, 0), tk=('ik', P + D * 4, (-1, .5, -.4)), tl=('ik', P - D * 1.5, (1, .5, -.4)))
    def al(g, J, b):
        g.bagian(); g.putar([(0, 5.0), (.6, 7.0), (9.5, 7.8), (10.0, 8.4), (10.4, 8.4)], (0, -15, 2.2), np.eye(3), b['besi'], 20); g.segi([(7.4 * math.cos(k), -15 + 7.4 * math.sin(k), 11.6) for k in np.linspace(0, TAU, 18)[:-1]], Bahan(ramp('8a4a1c b8702a dc9a3e f0c060 fbe39a')), n=(0, 0, 1))
        for x in (-8.6, 8.6): g.kapsul((x, -16.5, 9), (x, -13.5, 9), .7, .7, b['gelap'], 6)
        g.bagian(); g.kotak((0, -15, 1.2), (13, 12, 2.4), Bahan(ramp('3a2f2c 5e4c44 84695a a98a72 c9ad92'))); tongkat(g, b, q - D * 1, P + D * 8, .75); J['butir'] = [(np.array([((k * 7) % 11 - 5) * .8 + math.sin(u * TAU + k), -15, 14 + ((k * .21 + u) % 1) * 17]), rgb('e6ebe6')) for k in range(9)]
    return p, al


GEROBAK = {'bakso': ('3f8f86', 'd2473c'), 'es': ('4f86b8', '3a78b0'), 'siomay': ('c98a3c', 'e07f2a'), 'sayur': ('5f8a48', '4c8a46'), 'buah': ('d9a03a', 'e2b02e'), 'perabot': ('8a5a3a', None)}      # warna badan, warna garis atap


def f_gerobak(u, isi='bakso'):
    """Gerobak dagangan: badan kayu, dua roda besar di samping, dan isi yang berbeda menurut dagangannya."""
    p = langkah(u, 14., 2.6, 0, .10, 1.4); p['tl'] = ('ik', (5.6, -8.0, 21), (1, .8, -.3)); p['tk'] = ('ik', (-5.6, -8.0, 21), (-1, .8, -.3))
    def al(g, J, b):
        badan, atap = GEROBAK[isi]; k = Bahan(kain(badan)); y = -23.0; W = lambda c: Bahan(kain(c)); g.bagian()
        for s in (-1, 1): g.kapsul((5.6 * s, -8, 21), (5.6 * s, -15, 19), .7, .7, b['besi'], 6)
        g.kotak((0, y, 13.5), (15, 16, 10), k); g.kotak((0, y, 19.2), (15.6, 16.6, 1.2), W('e8dfc4')); g.bagian()
        if isi == 'bakso':
            g.kotak((0, y + 1, 25), (13, 12, 10), Bahan(ramp('7a9aa0 a8c4c6 cfe2e0 e6f2ee ffffff'), dasar=.3))
            for x, c in ((-4, 'd98a3c'), (-1.2, 'e8c25a'), (1.8, 'c9574a'), (4.4, '7fa05a')): g.elips((x, y - 5.2, 21.8), (1.5, 1.0, 1.5), W(c))
        elif isi == 'es':
            g.kotak((0, y + 2.4, 22.6), (13, 8, 5.6), W('e6eef0'))
            for n, c in enumerate(('d8465a', '57b36a', 'f0c33c', 'd8465a', '57b36a')):
                for sy in (-5.6, 5.6): g.kapsul((-5.4 + 2.7 * n, y + sy, 20.4), (-5.4 + 2.7 * n, y + sy, 25.4), 1.15, 1.0, W(c), 7); g.kapsul((-5.4 + 2.7 * n, y + sy, 26.2), (-5.4 + 2.7 * n, y + sy, 27.6), .55, .55, W('f2ead6'), 5)
            g.elips((0, y + 1, 26.2), (4.6, 3.4, 2.0), W('f4fafa'))
        elif isi == 'siomay':
            for x in (-3.6, 3.8): g.bagian(); g.putar([(0, 0), (0, 3.5), (6.6, 3.5), (7.2, 3.0), (8.6, .8), (8.6, 0)], (x, y, 19.8), np.eye(3), Bahan(ramp('6f7478 9aa0a2 c0c6c6 dfe4e2 ffffff'), dasar=.35), 16)
            g.kapsul((0, y - 6.4, 20.6), (0, y - 6.4, 23.6), 1.0, .8, W('c9452e'), 7); g.kapsul((3, y - 6.4, 20.6), (3, y - 6.4, 23.6), 1.0, .8, W('8a5226'), 7)
        elif isi in ('sayur', 'buah'):
            warna = {'sayur': (('4f8f3c', 2.3), ('78b04a', 2.6), ('6a3f78', 1.7), ('dd7a2c', 1.6), ('94bf5a', 2.5), ('3f7f3c', 2.3), ('d8483a', 1.5), ('e9e4c8', 1.6)), 'buah': (('ee8d2a', 1.9), ('f0c63a', 2.0), ('d0402f', 1.7), ('7fae3e', 2.1), ('ee8d2a', 1.9), ('3f7a44', 2.7), ('e8b32f', 2.0), ('b8364a', 1.7))}[isi]
            for n in range(20):
                c, r = warna[(n * 5 + n // 8) % 8]; bx, by = (n % 5 - 2) * 2.9, (n // 5 - 1.5) * 3.9
                g.elips((bx + (.7 if n // 5 % 2 else -.4), y + by, 21.0 + (1.7 if n % 5 in (1, 2, 3) else .5) + (1.2 if n // 5 in (1, 2) else 0)), (r, r, r * .95), W(c))
            if isi == 'sayur':
                for x in (-5.6, -2.2, 5.0): g.kapsul((x, y + 5.4, 21.5), (x * 1.15, y + 6.8, 27.4), 1.3, 1.9, W('6aa845'), 7)
            else:
                for n in range(5): g.kapsul((-3.6 + n * 1.0, y + .4, 31.2), (-4.4 + n * 1.45, y - 1.2, 27.2), .75, .6, W('f2cf3e'), 6)
        elif isi == 'perabot':
            for sx in (-6.6, 6.6): g.kapsul((sx, y + 6.6, 19), (sx, y + 6.6, 38), .6, .6, b['kayu'] if 'kayu' in b else W('8a6242'), 6)
            for z in (28.5, 38): g.kapsul((-6.6, y + 6.6, z), (6.6, y + 6.6, z), .5, .5, W('8a6242'), 6)
            for x, c in ((-4.6, 'd8483a'), (0, '3f7fc0'), (4.6, '57a35a')): g.bagian(); g.putar([(0, 0), (0, 1.7), (5, 2.5), (5.4, 2.8), (5.4, 2.2)], (x, y - 3.6, 19.8), np.eye(3), W(c), 14)
            for x in (-4.8, -1.8): g.bagian(); g.kapsul((x, y + 3.4, 20), (x, y + 3.4, 34.5), .5, .5, W('b98a52'), 5); g.kapsul((x, y + 3.4, 34.5), (x, y + 3.0, 41), 1.0, 2.5, W('dcb765'), 7)
            for x, c in ((2.0, 'e8b32f'), (5.0, 'd8483a')): g.bagian(); g.kapsul((x, y + 5.6, 37), (x, y + 5.4, 31), .35, .35, b['besi'], 5); g.elips((x, y + 5.0, 30), (1.9, .8, 1.9), W(c))
        g.bagian()
        if atap:
            for i in range(6): g.kotak((-7.5 + 3.0 * i, y, 33.5), (3.0, 19, 1.4), W(atap if i % 2 else 'f2ead6'))
            for sx in (-7, 7):
                for sy in (-7.5, 7.5): g.kapsul((sx, y + sy, 19), (sx, y + sy, 33), .5, .5, b['besi'], 5)
        for s in (-1, 1): g.bagian(); roda(g, (8.6 * s, y, 6.4), 6.4, 1.3, u, jari=6)
    return p, al


def f_baca(u):
    b = .5 - .5 * math.cos(TAU * u); p, _ = f_duduk(u); p['tl'] = ('ik', (4.2, -9.2, 23 + .3 * b), (1, .7, -.4)); p['tk'] = ('ik', (-4.2, -9.2, 23 + .3 * b), (-1, .7, -.4)); p['hr'] = (.06 * math.sin(TAU * u), .22, 0)
    def al(g, J, b_):
        c = (J['tL'] + J['tK']) / 2 + np.array([0, -1.2, 2.2])
        for s in (-1, 1): g.bagian(); g.kotak(c + (2.9 * s, 0, 0), (5.6, .7, 7.2), Bahan(kain('3f6fa0')), rz(.28 * s) @ rx(-.5)); g.kotak(c + (2.8 * s, .5, .2), (5.0, .6, 6.4), Bahan(ramp('9a958a c9c4b6 e6e2d4 f6f3e8 ffffff'), dasar=.4), rz(.28 * s) @ rx(-.5))
    return p, al


# ------------------------------------------------------------------ perasaan, makan, dan tersandung
def f_tawa(u):
    """Tertawa: badan sedikit melengkung, bahu berguncang, satu tangan memegang perut."""
    s = math.sin(TAU * u * 2); b = abs(s)
    return pose(h=(0, .4, -1.0 - .8 * b), pr=(0, .05, 0), cr=(.03 * s, -.10 + .16 * b, .03 * s), hr=(.05 * s, -.16 + .12 * b, .05 * s), kl=(3.8, -1.4, 0, 0), kk=(-3.6, 1.0, 0, 0),
                tk=('dad', (-1.0, -5.6, -7.6 + .8 * b), (-1, .4, -.4)), tl=('ik', (8.5, -5.0 - b, 27 + 2.2 * b), (1, .5, -.4)), mata='tutup', mulut=2 if b > .4 else 1), None


def f_marah(u):
    """Marah: condong ke depan, satu tangan di pinggang, telunjuk naik turun menegaskan kata."""
    s = math.sin(TAU * u); b = .5 + .5 * s
    return pose(h=(0, -.6, -1.0), pr=(-.04, .08, 0), cr=(.12 * s, .14 + .06 * b, 0), hr=(-.10 * s, .06, .05 * s), kl=(4.4, -2.6, 0, 0), kk=(-4.4, 2.6, 0, 0),
                tk=('ik', (-6.0, -11.0 - 1.5 * b, 28.5 + 5.0 * b), (-1, .3, -.6)), tl=('ik', (6.8, -.6, 22.5), (1, .9, .3)), mulut=2 if s > 0 else 1), None


def f_geleng(u):
    """Menggeleng: kepala ke kiri dan ke kanan, tangan bersedekap longgar."""
    s = math.sin(TAU * u); p = diam(0); p['hr'] = (.42 * s, .04, 0); p['tk'] = ('ik', (-1.6, -8.0, 27.5), (-1, .5, -.3)); p['tl'] = ('ik', (1.8, -8.6, 26.3), (1, .5, -.3)); p['cr'] = (-.06 * s, 0, 0)
    return p, None


def f_kaget(u):
    """Terkejut: badan tersentak ke belakang, kedua tangan terangkat di depan dada."""
    a = float(kunci([(0, 1), (.5, .72), (1, 1)], u))
    return pose(h=(0, 1.6 * a, -1.4 * a), pr=(0, -.05 * a, 0), cr=(0, -.16 * a, 0), hr=(0, -.08 * a, 0), kl=(4.6, -2.4, 0, 0), kk=(-4.6, 2.8, .8 * a, .3 * a),
                tl=('ik', (6.6, -7.6, 31.5 + 2.2 * a), (1, .5, -.6)), tk=('ik', (-6.6, -7.6, 31.5 + 2.2 * a), (-1, .5, -.6)), mata='kaget', mulut=2), None


def f_sedih(u):
    """Sedih: kepala tertunduk dan bahu turun, satu tangan mengusap mata."""
    s = math.sin(TAU * u)
    return pose(h=(0, .4, -1.2), pr=(0, .04, 0), cr=(0, .16 + .03 * s, 0), hr=(0, .24, .05), kl=(3.0, -.4, 0, 0), kk=(-3.0, .6, 0, 0), tk=('kep', (-2.4 + .6 * s, -6.6, .4), (-1, .3, -.8)), tl=('fk', .02, .05, .14), mata='tutup'), None


def f_makan(u):
    """Makan sambil duduk: piring di tangan kiri, tangan kanan menyuap."""
    a = float(kunci([(0, 0), (.36, 1), (.56, 1), (1, 0)], u)); p, _ = f_duduk(0); P = np.array([3.2, -9.6, 22.4])
    p['tl'] = ('ik', P + (1.4, .8, -1.2), (1, .7, -.3)); p['tk'] = ('ik', (P + (-2.6, .6, 2.2)) * (1 - a) + np.array([-1.2, -9.6, 31.5]) * a, (-1, .6, -.5)); p['hr'] = (0, .20 - .14 * a, 0); p['mulut'] = 2 if .2 < u < .5 else 0
    def al(g, J, b):
        g.bagian(); g.putar([(0, 2.6), (1.0, 4.2)], P, np.eye(3), Bahan(kain('e9ece6')), 14); g.elips(P + (0, 0, 1.2), (3.2, 2.8, 1.3), Bahan(kain('f3ecd2'))); g.elips(P + (1.2, -1, 1.9), (1.2, 1.1, .8), Bahan(kain('b9622c')))
        g.bagian(); t = J['tK']; g.kapsul(t, t + (.8, -1.4, .6 - 1.4 * (1 - a)), .5, .7, b['besi'], 6)
    return p, al


def f_minum(u):
    """Minum dari gelas: gelas diangkat ke mulut lalu diturunkan."""
    a = float(kunci([(0, 0), (.4, 1), (.7, 1), (1, 0)], u)); p = diam(0); p['tk'] = ('ik', np.array([-4.6, -8.8, 27]) * (1 - a) + np.array([-1.6, -8.6, 36.2]) * a, (-1, .4, -.7)); p['hr'] = (0, .04 - .20 * a, 0); p['mata'] = 'tutup' if a > .8 else 'buka'
    def al(g, J, b): t = J['tK']; D = np.array([.25 * a, .45 * a, 1.]); D /= np.linalg.norm(D); g.bagian(); g.kapsul(t + D * -.6 + (.9, -1.2, 0), t + D * 2.8 + (.9, -1.2, 0), 1.35, 1.6, Bahan(ramp('6f3b1c 9a5a2a c98a48 e6b67a f6dcae'), dasar=.2), 10)
    return p, al


def f_kantuk(u):
    """Tertidur sambil duduk: kepala terkulai pelan."""
    b = .5 - .5 * math.cos(TAU * u); p, _ = f_duduk(0); p['cr'] = (0, .16 + .04 * b, .05); p['hr'] = (.12, .30 + .08 * b, .14); p['mata'] = 'tutup'
    return p, None


def f_jatuh(u):
    """Tersandung: terhuyung ke depan, jatuh bertumpu tangan dan lutut, terduduk sebentar, lalu bangkit."""
    dz = float(kunci([(0, -1), (.2, -4), (.42, -13), (.62, -13.5), (1, -1)], u)); ln = float(kunci([(0, .34), (.2, .62), (.42, .74), (.62, .40), (1, .10)], u)); t = float(kunci([(0, 0), (.2, .5), (.42, 1), (.62, .75), (1, 0)], u))
    p = pose(h=(0, 3.0 * t, dz), pr=(0, ln * .6, 0), cr=(0, ln * .7, .04), hr=(0, -.30 * ln, 0), kl=(4.6, -7.0 + 1.5 * t, 0, 0, .3), kk=(-4.2, 6.5 + 1.5 * t, 1.4 * t, .7 * t, -.3), mata='tutup' if .3 < u < .5 else 'buka', mulut=2 if u < .3 else 1)
    p['tl'] = ('ik', np.array([9, -10, 26.]) * (1 - t) + np.array([6.4, -13.0, 5.2]) * t, (1, .6, -.1)); p['tk'] = ('ik', np.array([-9, -8, 30.]) * (1 - t) + np.array([-6.2, -13.5, 5.0]) * t, (-1, .6, -.1))
    return p, None


def seri(f, n, **k): return [f(i / n, **k) for i in range(n)]


# nama -> (frame, arah, fps bawaan). Arah: d bawah, sd serong bawah, s samping, su serong atas, u atas
LIMA, TIGA = ('d', 'sd', 's', 'su', 'u'), ('d', 's', 'u')
PEMAIN = {
    'diam': (lambda: [(diam(i / 6), None) for i in range(6)], LIMA), 'kedip': (lambda: [(diam(0, mata='tutup'), None)], ('d', 'sd', 's')),
    'jalan': (lambda: [(langkah(i / 8), None) for i in range(8)], LIMA),
    'lari': (lambda: [(langkah(i / 8, 27., 7.5, .95, .24, 2.6, siku=1.35), None) for i in range(8)], LIMA),
    'putar': (lambda: seri(f_putar, 2), LIMA), 'bawa': (lambda: [bawa(langkah(i / 8, 15., 2.8, .36, .05, 1.5)) for i in range(8)], LIMA), 'bawa_diam': (lambda: [bawa(diam(i / 4)) for i in range(4)], LIMA),
    'cangkul': (lambda: seri(f_cangkul, 9), TIGA), 'tanam': (lambda: seri(f_tanam, 9), TIGA), 'sabit': (lambda: seri(f_sabit, 8), TIGA), 'siram': (lambda: seri(f_siram, 8), TIGA), 'pupuk': (lambda: seri(f_pupuk, 9), TIGA),
    'semprot': (lambda: seri(f_semprot, 8), TIGA), 'panen': (lambda: seri(f_panen, 10), TIGA), 'ambil': (lambda: seri(f_ambil, 7), TIGA), 'bicara': (lambda: seri(f_bicara, 8), TIGA), 'duduk': (lambda: seri(f_duduk, 4), TIGA),
    'seka': (lambda: seri(f_seka, 9), ('d', 's')), 'naik': (lambda: seri(f_naik, 5), TIGA), 'lambai': (lambda: seri(f_lambai, 6), ('d',)),
}
DUA = ('d', 's')
WARGA = {'diam': (lambda: [(diam(i / 4), None) for i in range(4)], TIGA), 'kedip': PEMAIN['kedip'], 'jalan': PEMAIN['jalan']}
KEGIATAN = {
    'pak_tani': ('cangkul', 'duduk'), 'pak_kades': ('catat', 'lambai'), 'bu_sari': ('sapu', 'lambai'), 'pak_joko': ('catat', 'duduk'), 'pak_budi': ('catat', 'lambai'), 'rina': ('siram', 'tanam'), 'andi': ('palu', 'duduk'),
    'pak_rahmat': ('catat',), 'bu_maya': ('catat', 'tanam'), 'dimas': ('ambil', 'duduk'), 'pekerja_a': ('panen', 'dorong', 'duduk'), 'pekerja_b': ('panen', 'bawa', 'ambil'), 'pekerja_c': ('sabit', 'pupuk', 'semprot'),
    'warga_a': ('sapu',), 'warga_b': ('lari', 'lambai'), 'warga_c': ('sapu', 'duduk'), 'warga_d': ('duduk', 'pancing'), 'warga_e': ('duduk', 'ambil'), 'gadis': ('lari', 'lambai'),
}
KEGIATAN.update({
    'vina': ('lambai', 'duduk'), 'tio': ('catat', 'lambai', 'duduk'), 'afan': ('catat', 'lambai'), 'reza': ('lambai', 'catat', 'duduk'), 'ariski': ('hormat', 'atur', 'catat'), 'bian': ('catat', 'lambai', 'duduk'), 'riski': ('catat', 'lambai', 'duduk'), 'geral': ('tinju', 'lambai', 'lari', 'duduk'),
    'polisi_a': ('hormat', 'atur', 'lari'), 'polisi_b': ('hormat', 'catat'), 'damkar_a': ('selang', 'lari', 'duduk'), 'damkar_b': ('selang', 'lari', 'catat'), 'satpam': ('hormat', 'duduk'), 'perawat_a': ('catat', 'lambai'), 'perawat_b': ('catat', 'kotak'),
    'guru_a': ('catat', 'lambai'), 'guru_b': ('catat', 'senam', 'lambai'), 'kepsek': ('lambai', 'catat'), 'murid_sd_l': ('lari', 'hormat', 'tendang', 'kelereng', 'bendera'), 'murid_sd_p': ('lari', 'hormat', 'lambai', 'bendera'), 'murid_sd_q': ('lari', 'hormat', 'kelereng'),
    'murid_smp_l': ('lari', 'tendang', 'hormat'), 'murid_smp_p': ('hormat', 'duduk', 'baca'), 'murid_sma_l': ('lari', 'tendang', 'hormat', 'duduk'), 'murid_sma_p': ('hormat', 'duduk', 'baca'),
    'koki_a': ('kotak', 'aduk'), 'koki_b': ('kotak', 'aduk'), 'kopdes_a': ('catat', 'lambai'), 'kopdes_b': ('catat', 'kotak'), 'sopir_a': ('duduk', 'lambai'), 'sopir_b': ('duduk', 'lambai'), 'pedagang_a': ('duduk', 'lambai'), 'pedagang_b': ('gerobak', 'lambai'),
    'penambang': ('cangkul', 'palu', 'duduk'), 'pabrik': ('kotak', 'catat'), 'nelayan': ('pancing', 'duduk', 'kotak'), 'tukang': ('palu', 'ambil', 'cangkul'), 'kebersihan': ('sapu', 'ambil'), 'jurnalis': ('foto', 'catat'), 'kantor_a': ('duduk', 'catat'), 'kantor_b': ('duduk', 'catat'),
    'ibu_a': ('duduk', 'sapu', 'lambai'), 'ibu_b': ('duduk', 'senam', 'bendera'), 'ibu_c': ('duduk', 'senam', 'poster'), 'bapak_a': ('duduk', 'lambai'), 'bapak_b': ('duduk', 'cangkul', 'poster'), 'nenek': ('duduk',), 'kakek': ('duduk', 'baca'), 'remaja_a': ('duduk', 'lari', 'tendang', 'poster'), 'remaja_b': ('duduk', 'lambai', 'baca', 'poster'),
    'haqi': ('lari', 'lambai', 'duduk', 'panen', 'ambil', 'kotak', 'pancing', 'bawa'), 'bayu': ('catat', 'lambai', 'duduk', 'pidato', 'salam'), 'iky': ('lambai', 'duduk', 'catat', 'pidato', 'salam', 'foto'),
    'presiden': ('lambai',), 'pejabat': ('lambai',), 'pengawal': (),
})
LAGI = {
    'tepuk': 'ibu_a ibu_b ibu_c bapak_a bapak_b nenek kakek remaja_a remaja_b murid_sd_l murid_sd_p murid_sd_q murid_smp_l murid_smp_p murid_sma_l murid_sma_p guru_a guru_b kepsek kopdes_a kopdes_b petani kantor_a kantor_b warga_a warga_b warga_c warga_d warga_e gadis pekerja_a pekerja_b nelayan pedagang_a pedagang_b vina reza pak_kades pak_tani bu_sari tukang',
    'ember': 'petani bapak_a bapak_b remaja_a warga_a pekerja_a tukang kopdes_a kopdes_b nelayan ibu_a pedagang_a sopir_a kebersihan pedagang_b kantor_b guru_a guru_b satpam pekerja_b pekerja_c warga_b warga_c warga_d warga_e koki_a ibu_b ibu_c penambang sopir_b gadis remaja_b pabrik pak_tani pak_joko rina andi vina',
    'tari': 'murid_sd_p murid_smp_p murid_sma_p gadis ibu_b remaja_b vina', 'gendang': 'remaja_a bapak_a', 'gambus': 'kakek bapak_b', 'pidato': 'kepsek pak_kades guru_a guru_b kopdes_a kopdes_b pejabat presiden vina ibu_b bapak_b remaja_b bian riski perawat_a nelayan pak_tani sopir_a damkar_b', 'salam': 'presiden pejabat pak_kades petani ibu_a bapak_a kopdes_a kopdes_b pak_tani', 'cangkul': 'bapak_a remaja_a nelayan',
    'ambil': 'murid_sd_l murid_sd_p murid_sd_q murid_smp_l murid_smp_p murid_sma_l murid_sma_p ibu_a bapak_a remaja_a pedagang_b koki_a ibu_b ibu_c kantor_b guru_a',      # kegiatan tambahan supaya tidak ada jadwal yang hanya berdiri diam
    'duduk': 'damkar_b guru_a guru_b kebersihan koki_a koki_b kopdes_a kopdes_b murid_sd_l murid_sd_p murid_sd_q murid_smp_l pabrik pedagang_b pekerja_b pekerja_c perawat_a tukang warga_a',
    'lambai': 'bapak_b ibu_b ibu_c kantor_a kantor_b koki_a koki_b kopdes_b murid_sd_l murid_sd_q murid_smp_l murid_smp_p murid_sma_l murid_sma_p pekerja_a pekerja_b penambang perawat_b remaja_a warga_a',
    'sapu': 'ibu_b petani ibu_c bapak_a remaja_b murid_sd_l murid_sd_p murid_sd_q murid_smp_l murid_smp_p murid_sma_l murid_sma_p', 'senam': 'ibu_a bapak_a remaja_b petani', 'tanam': 'pedagang_a warga_a murid_smp_l murid_smp_p murid_sma_l murid_sma_p remaja_a remaja_b', 'palu': 'pekerja_a petani', 'pupuk': 'pekerja_b', 'tinju': 'warga_e petani', 'lari': 'warga_e murid_smp_p', 'tendang': 'murid_sd_q petani', 'catat': 'sopir_b polisi_a pejabat petani', 'hormat': 'pengawal petani',
    'kotak': 'petani', 'kotak_diam': 'petani', 'foto': 'petani', 'atur': 'petani', 'aduk': 'petani', 'selang': 'petani', 'pancing': 'petani', 'poster': 'pekerja_a nelayan petani ibu_a ibu_b bapak_a warga_d pedagang_a pedagang_b', 'bendera': 'ibu_a',
}
PELENGKAP = {     # gerak yang dipakai jadwal, acara, dan cerita tetapi belum dipunyai penampilannya
    'duduk': 'afan ariski kepsek', 'hormat': 'bapak_a', 'pancing': 'bapak_a bapak_b dimas remaja_a sopir_a', 'ambil': 'bapak_b guru_b', 'lari': 'bapak_b', 'tepuk': 'dimas jurnalis pak_joko rina', 'lambai': 'pabrik pekerja_c tukang warga_e',
    'cangkul': 'pekerja_a pedagang_a', 'catat': 'pekerja_c koki_a damkar_a', 'tendang': 'remaja_b murid_smp_p', 'tanam': 'warga_b warga_d',
    'gerobak_es': 'pedagang_b', 'gerobak_siomay': 'pedagang_b', 'gerobak_sayur': 'pedagang_b', 'gerobak_perabot': 'pedagang_b', 'gerobak_buah': 'pedagang_a',
    'periksa': 'afan perawat_a perawat_b ibu_b', 'kotak': 'bapak_b pedagang_a', 'kotak_diam': 'bapak_b pedagang_a perawat_b',
    'sapu': 'bapak_b damkar_a damkar_b guru_a kantor_b koki_b remaja_a satpam vina', 'baca': 'nenek', 'bawa': 'pekerja_a',
}
for _k, _v in PELENGKAP.items(): LAGI[_k] = (LAGI.get(_k, '') + ' ' + _v).strip()
for _k, _v in LAGI.items():
    for _n in _v.split():
        if _k not in KEGIATAN.get(_n, ()): KEGIATAN[_n] = KEGIATAN.get(_n, ()) + (_k,)
LENGKAP = {'pak_tani', 'pak_kades', 'bu_sari', 'pak_joko', 'pak_budi', 'rina', 'andi', 'pak_rahmat', 'bu_maya', 'dimas', 'vina', 'tio', 'afan', 'reza', 'ariski', 'bian', 'riski', 'geral', 'haqi', 'bayu', 'iky'}      # tokoh: berjalan dalam lima arah
TAMBAH = {'tepuk': (lambda: seri(f_tepuk, 4), TIGA), 'ember': (lambda: seri(f_ember, 8), TIGA), 'tari': (lambda: seri(f_tari, 8), ('d',)), 'gendang': (lambda: seri(f_gendang, 6), ('d',)), 'gambus': (lambda: seri(f_gambus, 6), ('d',)), 'pidato': (lambda: seri(f_pidato, 6), DUA), 'salam': (lambda: seri(f_salam, 4), DUA),
          'sapu': (lambda: seri(f_sapu, 6), DUA), 'catat': (lambda: seri(f_catat, 6), DUA), 'periksa': (lambda: seri(f_periksa, 8), DUA), 'palu': (lambda: seri(f_palu, 6), DUA), 'pancing': (lambda: seri(f_pancing, 4), DUA), 'dorong': (lambda: seri(f_dorong, 8), TIGA),
          'tinju': (lambda: seri(f_tinju, 8), DUA), 'hormat': (lambda: seri(f_hormat, 2), TIGA), 'tendang': (lambda: seri(f_tendang, 6), DUA), 'senam': (lambda: seri(f_senam, 8), ('d', 'u')), 'foto': (lambda: seri(f_foto, 4), TIGA), 'selang': (lambda: seri(f_selang, 4), TIGA), 'atur': (lambda: seri(f_atur, 4), DUA),
          'poster': (lambda: seri(f_poster, 4), TIGA), 'bendera': (lambda: seri(f_bendera, 6), TIGA), 'kelereng': (lambda: seri(f_kelereng, 6), DUA), 'kotak': (lambda: seri(f_kotak, 8), TIGA), 'kotak_diam': (lambda: seri(f_kotak_diam, 4), TIGA), 'aduk': (lambda: seri(f_aduk, 8), DUA), 'gerobak': (lambda: seri(f_gerobak, 8), TIGA), **{'gerobak_' + k: ((lambda k: lambda: seri(f_gerobak, 8, isi=k))(k), TIGA) for k in ('es', 'siomay', 'sayur', 'buah', 'perabot')}, 'baca': (lambda: seri(f_baca, 3), DUA),
          'tawa': (lambda: [f_tawa(i / 6) for i in range(3)], DUA), 'marah': (lambda: seri(f_marah, 3), DUA), 'geleng': (lambda: [f_geleng(q) for q in (.25, .5, .75, 1.)], ('d',)), 'kaget': (lambda: seri(f_kaget, 2), DUA), 'sedih': (lambda: seri(f_sedih, 2), ('d',)),
          'makan': (lambda: seri(f_makan, 3), ('d',)), 'minum': (lambda: seri(f_minum, 3), ('d',)), 'kantuk': (lambda: seri(f_kantuk, 2), ('d',)), 'jatuh': (lambda: [f_jatuh(q) for q in (.08, .22, .42, .62, .82)], ('s',))}
PERASAAN = ('tawa', 'marah', 'geleng', 'kaget', 'sedih', 'makan', 'minum', 'kantuk', 'jatuh')
import gerak_hidup          # gerak kehidupan sehari-hari menambah TAMBAH dan KEGIATAN
import gerak_duo            # gerak komedi Reza Auditore dan Ladesh Gimank
RESMI = {'presiden': ('tawa',), 'pejabat': ('tawa',), 'pengawal': ()}          # tamu negara tidak diberi gerak yang bisa merendahkan


def semua(nama):
    """(kunci gambar, fungsi gambar) untuk satu orang."""
    if nama == 'petani' or nama.startswith('skin_'): an = dict(PEMAIN); lain = KEGIATAN['petani'] + PERASAAN + tuple(ORANG[nama].get('khas', ()))
    else:
        an = dict(WARGA); gy = sum(map(ord, nama)) % 3
        if nama in seragam.BARU and nama not in LENGKAP: an['jalan'] = (PEMAIN['jalan'][0], TIGA); an['kedip'] = (PEMAIN['kedip'][0], DUA)
        an['bicara'] = (lambda: seri(f_bicara, 6, gaya=gy), DUA)
    for k in lain if nama == 'petani' or nama.startswith('skin_') else KEGIATAN.get(nama, ()) + RESMI.get(nama, PERASAAN):
        if k in an: continue
        f, ar = TAMBAH[k] if k in TAMBAH else PEMAIN[k]
        if k == 'ember' and nama != 'petani' and not nama.startswith('skin_'): ar = ('s', 'u')      # warga selalu menyiram dari samping atau dari bawah api
        an[k] = (f, DUA if k not in ('lambai', 'dorong', 'lari', 'bawa', 'panen') and k not in TAMBAH else tuple(a for a in ar if a in TIGA))
    for k, (f, ar) in an.items():
        for i, (p, al) in enumerate(f()):
            for a in ar: yield f'{nama}/{k}/{a}/{i}', p, a, al
