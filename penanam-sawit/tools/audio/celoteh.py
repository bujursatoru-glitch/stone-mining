"""Suara bicara dan bunyi komedi, semuanya dihitung dari nol: python3 celoteh.py <folder game/audio>

Tokoh tidak diberi suara manusia. Tiap golongan orang "berbicara" dengan alat musiknya sendiri, satu alunan pendek per kalimat: trombon
bersumbat untuk Reza, kazu untuk Ladesh, kolintang, suling, lonceng mainan, dan cuk untuk yang lain. Tidak ada rekaman, tiruan, atau kloning
suara siapa pun; kata-katanya dibaca dari balon dan takarir.
"""
import os, sys
import numpy as np
from synth import SR, band, bilah, env, kayu, noise, petik, save, suling, t_

TAU = 2 * np.pi
SLENDRO = (0, 2, 5, 7, 9, 12, 14, 17)          # tangga nada lima nada, jadi alunan apa pun tetap merdu


def campur(p):
    n = max(int(a * SR) + len(x) for a, x in p); o = np.zeros(n)
    for a, x in p: i = int(a * SR); o[i:i + len(x)] += x
    return o


def gesek(f, d, harm, tutup=None, getar=.012, lama=.035):
    """Nada tiup: gelombang kaya harmoni dengan saringan yang membuka dan menutup seperti tangan di corong."""
    t = t_(d); f = np.asarray(f, float) * np.ones(len(t)); ph = TAU * np.cumsum(f * (1 + getar * np.sin(TAU * 5.6 * t) * np.clip((t - .08) * 9, 0, 1))) / SR; w = np.ones(len(t)) if tutup is None else tutup(t / d)
    return sum(a * np.sin(h * ph) * w ** (h * .55) for h, a in harm) * env(len(t), .016, min(lama, d * .4))


def trombon(f, d):
    f = f * .5; t = t_(d); naik = 1 - .10 * np.exp(-t * 26)
    return gesek(f * naik, d, [(h, 1 / h ** .75) for h in range(1, 12)], lambda u: .28 + .72 * np.sin(np.pi * np.clip(u * 1.05, 0, 1)) ** 1.4, .010, .06)


def kazu(f, d):
    x = gesek(f * .75, d, [(h, 1 / h ** .55) for h in range(1, 15)], lambda u: .62 + .38 * np.sin(np.pi * u), .02, .04); n = band(noise(d), 900, 4200)[:len(x)]
    return np.tanh(x * 1.3) * .8 + .10 * n * env(len(x), .02, .04) * np.sign(np.sin(TAU * f * .75 * t_(d)))


ALAT = {
    'trombon': (trombon, 55, .155, .17), 'kazu': (kazu, 60, .125, .13), 'pria': (lambda f, d: kayu(f, d + .10) + .25 * petik(f, d + .10, .4), 55, .12, .11), 'wanita': (lambda f, d: suling(f, d, .10), 69, .125, .125),
    'anak': (lambda f, d: bilah(f, d + .16, True), 76, .105, .10), 'tua': (lambda f, d: petik(f, d + .16, .32, .994) + .3 * kayu(f, d + .16), 48, .17, .15),
}
PANJANG = {'a': 2, 'b': 6, 'c': 10}


def alunan(alat, panjang, ragam):
    """Naik di awal kalimat, turun di akhir, dengan jeda kecil seperti jarak antar kata."""
    f, dasar, jeda, lama = ALAT[alat]; g = np.random.default_rng(hash_(alat + panjang) * 7 + ragam); n = PANJANG[panjang]; k = [3, 2][ragam % 2]; p, at = [], 0.
    for i in range(n):
        k = int(np.clip(k + g.choice((-2, -1, -1, 1, 1, 2)), 0, 7)); k = {0: max(k, 2), n - 1: 0 if ragam % 2 == 0 else 2}.get(i, k); d = lama * g.choice((.8, 1., 1., 1.35)) * (1.5 if i == n - 1 else 1)
        p.append((at, f(440 * 2 ** ((dasar + SLENDRO[k] - 69) / 12), d) * g.uniform(.78, 1.))); at += jeda * g.choice((.9, 1., 1.15)) * (d / lama) ** .6 + (.075 if i % 3 == 2 and i < n - 2 else 0)
    return campur(p)


def hash_(s): return sum((i + 3) * ord(c) for i, c in enumerate(s))


# ---------------------------------------------------------------- bunyi komedi
def luncur(a, b, d, k=1.):
    """Peluit geser."""
    t = t_(d); f = a * (b / a) ** ((t / d) ** k); ph = TAU * np.cumsum(f * (1 + .008 * np.sin(TAU * 7 * t))) / SR; return (np.sin(ph) + .22 * np.sin(2 * ph) + .05 * band(noise(d), 1200, 5000)[:len(t)]) * env(len(t), .02, .07)


def desir(d, lo, hi, puncak=.5):
    t = t_(d); u = t / d; return band(noise(d), lo, hi) * np.where(u < puncak, (u / puncak) ** 2, ((1 - u) / (1 - puncak)) ** 1.6)


def ketuk(): return campur([(q, (np.sin(TAU * 190 * t_(.12)) * np.exp(-t_(.12) * 42) + .7 * band(noise(.12), 300, 2200) * np.exp(-t_(.12) * 80)) * a) for q, a in ((0, .9), (.17, 1.), (.34, .85))])
def jepret(): return campur([(0, band(noise(.03), 1800, 9000) * np.exp(-t_(.03) * 130)), (.075, band(noise(.05), 1200, 7000) * np.exp(-t_(.05) * 90) * .8)])
def sst(): return desir(.42, 2600, 9000, .25)
def lempar(): return desir(.34, 500, 3600, .35)
def mentok(): return campur([(0, np.sin(TAU * np.cumsum(330 * np.exp(-t_(.2) * 6) + 90) / SR) * np.exp(-t_(.2) * 22)), (0, band(noise(.1), 500, 3000) * np.exp(-t_(.1) * 60) * .5)])
def karet(): t = t_(.85); return np.sin(TAU * np.cumsum(190 + 150 * np.exp(-t * 3.4) * np.sin(TAU * 9.5 * t) + 60 * t) / SR) * np.exp(-t * 3.6) + .35 * np.sin(2 * TAU * np.cumsum(190 + 150 * np.exp(-t * 3.4) * np.sin(TAU * 9.5 * t) + 60 * t) / SR) * np.exp(-t * 6)
def tegang(): t = t_(.8); return band(noise(.8), 300, 1800) * (.4 + .6 * np.abs(np.sin(TAU * (6 + 9 * t) * t))) * np.clip(t * 3, 0, 1) * env(len(t), .05, .06) * .6 + luncur(160, 330, .8) * .35
def jerami(): t = t_(.7); return campur([(0, np.sin(TAU * np.cumsum(95 * np.exp(-t_(.25) * 7) + 48) / SR) * np.exp(-t_(.25) * 15) * 1.3), (0, band(noise(.7), 900, 6500) * np.exp(-t * 6.5) * (.55 + .45 * np.abs(np.sin(TAU * 17 * t))))])
def putaran(): return campur([(i * .155, desir(.15, 600 + 90 * i, 2800 + 260 * i, .5) * (1 - .07 * i)) for i in range(8)])
def turun(): return luncur(1500, 280, .75, .8)
def naik(): return luncur(330, 1500, .5, 1.3)


def siul():
    """Siulan pura-pura tidak tahu."""
    def s(n, d): f = 440 * 2 ** ((n - 69) / 12); t = t_(d); ph = TAU * np.cumsum(f * (1 + .010 * np.sin(TAU * 5.5 * t) - .05 * np.exp(-t * 40))) / SR; return (np.sin(ph) + .04 * band(noise(d), 1500, 5000)[:len(t)]) * env(len(t), .03, .05)
    return campur([(a, s(n, d)) for a, n, d in ((0, 79, .18), (.20, 81, .18), (.40, 84, .34), (.80, 81, .16), (.98, 79, .16), (1.16, 76, .46))])


def hah():
    """Semua orang menarik napas bersamaan: hanya desir udara, tanpa suara orang."""
    return campur([(q, desir(.30, lo, hi, .72)) for q, lo, hi in ((0, 700, 3000), (.03, 1000, 4200), (.07, 500, 2400))])


def tepuk_ramai():
    """Tepuk tangan belasan orang yang makin rapat lalu reda."""
    g = np.random.default_rng(5); p = []
    for o in range(13):
        at, j, f = g.uniform(0, .25), g.uniform(.19, .27), g.uniform(900, 1700)
        while at < 2.1: d = .05; p.append((at, band(noise(d), f * .6, f * 2.6) * np.exp(-t_(d) * 95) * g.uniform(.4, 1) * min(1, (2.3 - at) / .8))); at += j * g.uniform(.9, 1.12)
    return campur(p)


def tepuk_kecil(): return campur([(0, band(noise(.07), 500, 2400) * np.exp(-t_(.07) * 75)), (0, np.sin(TAU * 260 * t_(.06)) * np.exp(-t_(.06) * 70) * .4)])


def meong(tinggi=1., lama=.62, naik_=.0):
    """Mengeong: dawai gesek yang nadanya naik lalu melorot, saringannya membuka di tengah."""
    t = t_(lama); u = t / lama; f = tinggi * (560 + 260 * np.sin(np.pi * np.clip(u * 1.15, 0, 1)) ** .8 - 150 * u + naik_ * 300 * u); ph = TAU * np.cumsum(f * (1 + .012 * np.sin(TAU * 7 * t))) / SR; w = .25 + .75 * np.sin(np.pi * u) ** .9
    return sum(np.sin(h * ph) / h ** .7 * w ** (h * .42) for h in range(1, 13)) * env(len(t), .05, .14)


def dengkur(): t = t_(1.5); return band(noise(1.5), 50, 420) * (.25 + np.maximum(0, np.sin(TAU * 24 * t)) ** 2) * (.45 + .55 * np.abs(np.sin(TAU * .67 * t))) * env(len(t), .1, .25)


def kera(pola):
    """Seruan monyet kecil: peluit pendek yang melengkung."""
    def uk(f0, f1, d): t = t_(d); ph = TAU * np.cumsum(f0 + (f1 - f0) * np.sin(np.pi * t / d * .62)) / SR; return (np.sin(ph) + .45 * np.sin(2 * ph) + .18 * np.sin(3 * ph)) * env(len(t), .012, .05)
    return campur([(a, uk(f0, f1, d)) for a, f0, f1, d in pola])


def jingle():
    """Lagu pembuka Kebun Jodoh: petikan cuk, kolintang, dan suling."""
    N = lambda s: 440 * 2 ** ((s - 69) / 12); p = []
    for i, s in enumerate((72, 76, 79, 76, 81, 79, 76, 72)): p.append((i * .16, kayu(N(s), .3) * .8)); p.append((i * .16, petik(N(s - 12), .35, .5) * .5))
    for i, b in enumerate((48, 53, 55, 48)): p.append((i * .32, petik(N(b), .6, .4) * .8))
    return campur(p + [(1.30, suling(N(84), .5) * .6), (1.30, petik(N(60), .9) * .7), (1.30, petik(N(64), .9) * .6), (1.30, petik(N(67), .9) * .6), (1.30, kayu(N(84), .4) * .6)])


def sedih_kecil(): N = lambda s: 440 * 2 ** ((s - 69) / 12); return campur([(i * .30, kazu(N(s), .30 if i < 3 else .75) * .7) for i, s in enumerate((70, 69, 68, 67))])
def cling(): return campur([(i * .07, bilah(440 * 2 ** ((s - 69) / 12), .7, True) * (1 - .12 * i)) for i, s in enumerate((84, 88, 91, 96))])
def gigit(): return campur([(q, band(noise(.07), 900, 6000) * np.exp(-t_(.07) * 60) * a) for q, a in ((0, 1), (.16, .7), (.30, .6))])


KOMEDI = dict(ketuk=ketuk, jepret=jepret, sst=sst, lempar=lempar, mentok=mentok, karet=karet, tegang=tegang, jerami=jerami, putaran=putaran, turun=turun, naik=naik, siul=siul, hah=hah, tepuk_ramai=tepuk_ramai, tepuk_kecil=tepuk_kecil, meong=meong, meong_senang=lambda: meong(1.25, .34, .8),
    meong_kaget=lambda: meong(1.5, .26, -.6), dengkur=dengkur, kera_senang=lambda: kera([(0, 520, 980, .13), (.17, 560, 1060, .13), (.34, 620, 1250, .20)]), kera_sedih=lambda: kera([(0, 760, 520, .42), (.50, 690, 430, .55)]), kera_tanya=lambda: kera([(0, 480, 820, .22)]), jingle=jingle, sedih=sedih_kecil, cling=cling, gigit=gigit)


def _tulis(a):
    out, gol, n = a
    if gol == 'celoteh': alat, sisa = n.split('_'); save(f'{out}/celoteh/{n}.ogg', alunan(alat, sisa[0], int(sisa[1])), .62, 2, loud=.13)
    else: save(f'{out}/komedi/{n}.ogg', KOMEDI[n](), .72, 3, loud=None)


if __name__ == '__main__':
    from multiprocessing import Pool
    out = sys.argv[1]; [os.makedirs(f'{out}/{d}', exist_ok=True) for d in ('celoteh', 'komedi')]
    T = [(out, 'celoteh', f'{a}_{p}{r}') for a in ALAT for p in PANJANG for r in range(2)] + [(out, 'komedi', n) for n in KOMEDI]
    with Pool(4) as p: p.map(_tulis, T)
    print(len(T), 'berkas')
