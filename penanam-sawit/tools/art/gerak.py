"""Gerak: setiap animasi adalah pose yang dihitung per frame, bukan salinan frame lain.

Jalan dan lari memakai telapak yang menapak lalu mundur dengan laju tetap, jadi permainan bisa
memajukan frame menurut jarak tempuh dan kaki tidak meluncur. JARAK mencatat panjang satu putaran.
"""
from orang import *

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
TAMBAH = {'sapu': (lambda: seri(f_sapu, 6), DUA), 'catat': (lambda: seri(f_catat, 6), DUA), 'palu': (lambda: seri(f_palu, 6), DUA), 'pancing': (lambda: seri(f_pancing, 4), DUA), 'dorong': (lambda: seri(f_dorong, 8), TIGA)}


def semua(nama):
    """(kunci gambar, fungsi gambar) untuk satu orang."""
    if nama == 'petani': an = dict(PEMAIN)
    else:
        an = dict(WARGA); gy = sum(map(ord, nama)) % 3; an['bicara'] = (lambda: seri(f_bicara, 6, gaya=gy), DUA)
        for k in KEGIATAN.get(nama, ()):
            f, ar = TAMBAH[k] if k in TAMBAH else PEMAIN[k]
            an[k] = (f, DUA if k not in ('lambai', 'dorong', 'lari', 'bawa', 'panen') else tuple(a for a in ar if a in TIGA))
    for k, (f, ar) in an.items():
        for i, (p, al) in enumerate(f()):
            for a in ar: yield f'{nama}/{k}/{a}/{i}', p, a, al
