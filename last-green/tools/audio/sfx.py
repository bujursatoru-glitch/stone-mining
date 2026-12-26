"""Efek suara dan suasana."""
from synth import *
O = {}
def fx(peak=.8):
    def d(f): O[f.__name__] = (f, peak); return f
    return d
E = lambda t, k: np.exp(-t * k)
sw = lambda t, f0, f1, k=1.0: np.sin(2 * np.pi * np.cumsum(f0 + (f1 - f0) * np.clip(t / t[-1], 0, 1) ** k) / SR)
def pad0(x, d): o = np.zeros(int(d * SR)); o[:len(x)] = x[:len(o)]; return o
def seq(*a): o = np.zeros(int(max(t + len(x) / SR for t, x in a) * SR) + 1); [o.__setitem__(slice(int(t * SR), int(t * SR) + len(x)), o[int(t * SR):int(t * SR) + len(x)] + x) for t, x in a]; return o
def add(*xs): return seq(*[(0, x) for x in xs])
def bell(f, d, v=1, k=5): t = tt(d); return (np.sin(2 * np.pi * f * t) * E(t, k) + .3 * np.sin(4 * np.pi * f * t) * E(t, k * 2) + .12 * np.sin(2 * np.pi * f * 3.01 * t) * E(t, k * 3)) * np.minimum(1, t / .003) * v
def crunch(d, k, lo, hi, dens=1.0): t = tt(d); return filt(noise(d) * (rng.random(len(t)) < dens), lo, hi) * E(t, k) * np.minimum(1, t / .002)
for i in range(3):
    fx(.34)(type(lambda: 0)((lambda i=i: crunch(.13, 38, 160, 1500 + i * 300) + .5 * np.sin(2 * np.pi * (88 + i * 9) * tt(.13)) * E(tt(.13), 40)).__code__, globals(), f"langkah_beton{i + 1}", (i,)))
    fx(.30)(type(lambda: 0)((lambda i=i: crunch(.17, 24, 900, 4200 + i * 500, .25)).__code__, globals(), f"langkah_rumput{i + 1}", (i,)))
    fx(.32)(type(lambda: 0)((lambda i=i: .8 * np.sin(2 * np.pi * (120 + i * 16) * tt(.12)) * E(tt(.12), 34) + crunch(.12, 50, 300, 2400) * .6).__code__, globals(), f"langkah_lantai{i + 1}", (i,)))
def _whoosh(d, f0, f1, q=.5): t = tt(d); x = noise(d); a, b = filt(x, f0, f0 * 2.2), filt(x, f1, f1 * 2.2); m = t / d; return (a * (1 - m) + b * m) * np.sin(np.pi * m ** q) ** 2
@fx(.42)
def ayun1(): return _whoosh(.2, 500, 1500)
@fx(.42)
def ayun2(): return _whoosh(.2, 700, 1900)
@fx(.55)
def ayun_kuat(): return _whoosh(.36, 220, 1100, .8)
@fx(.5)
def guling(): return _whoosh(.28, 260, 700, .6) + pad0(crunch(.16, 20, 150, 900) * .5, .28)
def _clang(f, d, k): t = tt(d); return sum(np.sin(2 * np.pi * f * r * t) * E(t, k * (1 + r * .3)) / r ** .4 for r in (1, 1.51, 2.32, 2.93, 4.1)) * .4 + crunch(d, 45, 400, 6000) + np.sin(2 * np.pi * 95 * t) * E(t, 28)
@fx(.72)
def kena1(): return _clang(520, .26, 14)
@fx(.72)
def kena2(): return _clang(610, .26, 15)
@fx(.88)
def kena_kuat(): return np.tanh(_clang(290, .5, 8) * 1.5 + np.sin(2 * np.pi * 60 * tt(.5)) * E(tt(.5), 10) * 1.4)
@fx(.4)
def tangkis(): return _clang(900, .22, 20)
@fx(.7)
def pemain_kena(): t = tt(.32); return np.tanh((sw(t, 210, 80) * E(t, 9) + crunch(.32, 26, 200, 2400) * 1.2) * 1.4)
@fx(.8)
def pemain_jatuh(): t = tt(1.4); return add(sw(t, 260, 50, .6) * E(t, 2.6) * .7, seq((.34, crunch(.4, 14, 60, 700) * 1.6)))
@fx(.5)
def ambil(): return seq((0, bell(784, .2, .8, 16)), (.07, bell(1175, .34, .9, 11)))
@fx(.55)
def ambil_penting(): return seq((0, bell(587, .5, .7, 7)), (.09, bell(880, .5, .7, 7)), (.18, bell(1175, .5, .7, 6)), (.27, bell(1760, .9, .6, 4.5)))
@fx(.22)
def ui_geser(): return bell(660, .07, 1, 50)
@fx(.36)
def ui_ok(): return seq((0, bell(660, .1, .8, 30)), (.045, bell(990, .16, .8, 22)))
@fx(.34)
def ui_batal(): return seq((0, bell(660, .09, .8, 30)), (.05, bell(440, .16, .8, 22)))
@fx(.4)
def ui_gagal(): t = tt(.2); return np.sign(np.sin(2 * np.pi * 150 * t)) * E(t, 14) * .4 + np.sin(2 * np.pi * 140 * t) * E(t, 12)
@fx(.6)
def rakit(): return seq((0, _clang(700, .14, 26) * .7), (.16, _clang(820, .14, 26) * .6), (.31, _clang(620, .2, 18) * .8), (.44, bell(1047, .5, .5, 7)))
@fx(.45)
def makan(): return seq(*[(k * .15, crunch(.1, 30, 500, 3000, .5)) for k in range(3)])
@fx(.45)
def minum(): return seq(*[(k * .19, sw(tt(.11), 280, 620) * np.sin(np.pi * tt(.11) / .11)) for k in range(3)])
@fx(.5)
def pulih(): return seq(*[(k * .07, bell(f, .6, .5, 6)) for k, f in enumerate((523, 659, 784, 1047))])
@fx(.55)
def pintu(): t = tt(.5); x = filt(np.sign(np.sin(2 * np.pi * np.cumsum(70 + 40 * np.sin(t * 9)) / SR)), 300, 1500) * np.sin(np.pi * t / .5) * .25; return add(x, seq((.34, crunch(.16, 30, 80, 900) * 1.4)))
@fx(.5)
def terkunci(): return seq((0, _clang(420, .1, 40) * .7), (.12, _clang(400, .14, 34) * .7))
@fx(.5)
def buka_wadah(): return seq((0, crunch(.12, 20, 200, 1500)), (.09, crunch(.2, 16, 300, 2600) * .7))
@fx(.6)
def saklar(): return seq((0, _clang(1000, .06, 60)), (.05, pad0(np.sin(2 * np.pi * 60 * tt(.4)) * E(tt(.4), 8), .4)))
@fx(.7)
def daya_nyala(): t = tt(1.7); return (sw(t, 40, 170, .6) + .5 * sw(t, 80, 340, .6) + .3 * sw(t, 160, 1020, .7)) * np.minimum(1, t / .3) * np.where(t > 1.2, E(t - 1.2, 6), 1) * .6 + pad0(crunch(.2, 20, 1000, 8000, .1), 1.7)
@fx(.55)
def simpan(): return seq(*[(k * .11, bell(f, .9, .5, 5)) for k, f in enumerate((587, 880, 1319))])
@fx(.6)
def misi_baru(): return seq(*[(k * .12, bell(f, .9, .55, 4.5)) for k, f in enumerate((440, 587, 698, 880))])
@fx(.5)
def misi_maju(): return seq((0, bell(698, .4, .6, 8)), (.1, bell(880, .7, .6, 6)))
@fx(.68)
def misi_selesai(): return seq(*[(t, bell(f, d, .5, 3.4)) for t, f, d in ((0, 587, .8), (.13, 740, .8), (.26, 880, .8), (.42, 1175, 1.6), (.42, 880, 1.6), (.42, 587, 1.6))])
@fx(.55)
def waspada(): return seq((0, np.tanh(sw(tt(.11), 700, 1100) * 3) * E(tt(.11), 6) * .5), (.13, np.tanh(sw(tt(.2), 1100, 1650) * 3) * E(tt(.2), 8) * .5))
@fx(.4)
def hilang_target(): return seq((0, np.tanh(sw(tt(.14), 900, 640) * 2) * E(tt(.14), 9) * .5), (.16, np.tanh(sw(tt(.24), 640, 380) * 2) * E(tt(.24), 9) * .5))
@fx(.4)
def pindai(): t = tt(.7); return np.sin(2 * np.pi * np.cumsum(900 + 500 * np.sin(2 * np.pi * 7 * t)) / SR) * np.sin(np.pi * t / .7) * .5 + bell(1800, .7, .3, 8)
@fx(.45)
def crawler(): return seq(*[(k * .045, _clang(1300 + 260 * (k % 3), .05, 70) * (.6 + .4 * (k % 2))) for k in range(6)])
@fx(.6)
def isi_tembak(): t = tt(.62); return sw(t, 180, 1500, 2) * (t / .62) ** 1.4 * .6 + filt(noise(.62), 2000, 6000) * (t / .62) ** 3 * .3
@fx(.68)
def tembak(): t = tt(.34); return np.tanh(sw(t, 1600, 130, .35) * E(t, 9) * 2) * .7 + crunch(.34, 24, 600, 7000)
@fx(.95)
def bos_hentak(): t = tt(.9); return np.tanh((np.sin(2 * np.pi * (34 * t + 70 / 16 * (1 - E(t, 16)))) * E(t, 4.2) * 1.5 + crunch(.9, 9, 40, 900) * 1.5 + _clang(140, .9, 7) * .5) * 1.4)
@fx(.85)
def bos_raung(): t = tt(1.5); f = 62 + 30 * np.sin(np.pi * t / 1.5) + 5 * np.sin(2 * np.pi * 21 * t); x = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) + .6 * np.sign(np.sin(2 * np.pi * np.cumsum(f * 1.505) / SR)); return np.tanh(filt(x, 90, 1300) * 1.4) * np.sin(np.pi * np.clip(t / 1.5, 0, 1) ** .6) + filt(noise(1.5), 300, 2400) * np.sin(np.pi * t / 1.5) * .3
@fx(.8)
def bos_serbu(): t = tt(1.0); return np.tanh(filt(np.sign(np.sin(2 * np.pi * np.cumsum(50 + 90 * t) / SR)), 60, 1400) * 1.3) * np.minimum(1, t / .1) * .7 + _whoosh(1.0, 150, 700) * .8
@fx(.75)
def bos_pusing(): t = tt(1.2); return sw(t, 420, 40, .5) * E(t, 2.2) + crunch(1.2, 4, 2000, 9000, .02) * 2.0
@fx(.9)
def meledak(): t = tt(.95); return np.tanh((filt(noise(.95), 30, 1500) * E(t, 6) * 2.2 + np.sin(2 * np.pi * (40 * t + 90 / 14 * (1 - E(t, 14)))) * E(t, 5) + crunch(.95, 7, 3000, 9000, .04) * 1.2) * 1.5)
@fx(.75)
def emp(): t = tt(.9); return sw(t, 2400, 60, .3) * E(t, 3.4) * .8 + filt(noise(.9), 1500, 8000) * E(t, 7) * .7 + np.sin(2 * np.pi * 48 * t) * E(t, 4)
@fx(.5)
def umpan(): return seq(*[(k * .16, np.sign(np.sin(2 * np.pi * (1320 if k % 2 else 990) * tt(.09))) * .4 * E(tt(.09), 8)) for k in range(4)])
@fx(.55)
def setrum(): t = tt(.36); return np.sign(np.sin(2 * np.pi * 118 * t + 4 * np.sin(2 * np.pi * 57 * t))) * E(t, 9) * .4 * (rng.random(len(t)) > .3) + crunch(.36, 11, 2500, 11000, .15) * 1.6
for n, f, w in (("bicara_player", 392, .2), ("bicara_mira", 587, .15), ("bicara_raka", 220, .32), ("bicara_lain", 330, .2)):
    fx(.24)(type(lambda: 0)((lambda f=f, w=w: (np.sin(2 * np.pi * f * tt(.055)) + w * np.sign(np.sin(2 * np.pi * f * tt(.055)))) * np.sin(np.pi * tt(.055) / .055)).__code__, globals(), n, (f, w)))
@fx(.24)
def bicara_helix(): t = tt(.07); return (np.sign(np.sin(2 * np.pi * 165 * t)) * .5 + np.sin(2 * np.pi * 1240 * t) * .5) * np.sin(np.pi * t / .07)


def loop(x, x2=0.6):
    """Silang-pudar ujung dengan awal agar berulang mulus."""
    n = int(x2 * SR); w = np.linspace(0, 1, n)[:, None] if x.ndim > 1 else np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = x[:n] * np.sqrt(w) + x[-n:] * np.sqrt(1 - w); return y


def suasana():
    """Angin kota, derit kabel, burung jauh; dengung ruangan; terowongan metro. Stereo berulang."""
    d = 32.6; t = tt(d); R = {}
    def wind(lo, hi, s): g = np.random.default_rng(s); a = np.interp(t, np.linspace(0, d, 26), g.uniform(.25, 1, 26)); return filt(g.normal(0, 1, len(t)), lo, hi) * a
    k = np.stack([wind(120, 480, 1) + .30 * wind(900, 1800, 3), wind(120, 480, 2) + .30 * wind(900, 1800, 4)], 1) * .8; g = np.random.default_rng(8)
    for _ in range(13):
        a = g.uniform(.5, d - 2); f = g.uniform(2300, 3600); p = g.uniform(.2, .8); c = tt(.09); x = seq(*[(q * g.uniform(.11, .16), np.sin(2 * np.pi * np.cumsum(f * (1 + g.uniform(-.1, .1)) + g.uniform(-1400, 1400) * c / .09) / SR) * np.sin(np.pi * c / .09) ** 2) for q in range(int(g.integers(2, 6)))]) * g.uniform(.05, .16); i = int(a * SR); k[i:i + len(x), 0] += x * p; k[i:i + len(x), 1] += x * (1 - p)
    for a, f in ((6, 210), (15.5, 180), (25, 240)): c = tt(1.6); x = filt(np.sign(np.sin(2 * np.pi * np.cumsum(f + 26 * np.sin(c * 5)) / SR)), 200, 700) * np.sin(np.pi * c / 1.6) ** 2 * .05; i = int(a * SR); k[i:i + len(x)] += x[:, None]
    R["suasana_kota"] = loop(k, 1.5)
    h = sum(np.sin(2 * np.pi * f * t + f) * v for f, v in ((50, .5), (100, .3), (150, .14), (200, .06))); k = np.stack([h * .24 + wind(60, 260, 11) * .55, h * .24 + wind(60, 260, 12) * .55], 1)
    for a in g.uniform(1, d - 2, 9): x = bell(g.uniform(700, 1300), .35, g.uniform(.05, .11), 16); i = int(a * SR); k[i:i + len(x)] += x[:, None] * [[g.uniform(.3, 1), g.uniform(.3, 1)]]
    R["suasana_dalam"] = loop(k, 1.5)
    c = tt(2.6); e = np.abs(np.sin(2 * np.pi * 11 * c)) ** 3; x = (filt(noise(2.6), 60, 700) * (.4 + .6 * e) + np.sin(2 * np.pi * 55 * c) * .5 + .3 * np.sign(np.sin(2 * np.pi * 110 * c)) * .3); R["generator"] = loop(x * .5, .4)
    x = sum(np.sin(2 * np.pi * np.cumsum(f * (1 + .012 * np.sin(2 * np.pi * 1.25 * c * q))) / SR) * v for f, v, q in ((172, .5, 1), (344, .3, 1), (517, .16, 2), (1210, .05, 2))) + filt(noise(2.6), 1500, 4500) * .10; R["drone_dengung"] = loop(x * .5, .4); return R
