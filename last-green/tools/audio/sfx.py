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
for n, f, w in (("bicara_player", 392, .2), ("bicara_mira", 587, .15), ("bicara_raka", 220, .32), ("bicara_lain", 330, .2), ("bicara_laras", 494, .12), ("bicara_jaya", 185, .4)):
    fx(.24)(type(lambda: 0)((lambda f=f, w=w: (np.sin(2 * np.pi * f * tt(.055)) + w * np.sign(np.sin(2 * np.pi * f * tt(.055)))) * np.sin(np.pi * tt(.055) / .055)).__code__, globals(), n, (f, w)))
@fx(.24)
def bicara_helix(): t = tt(.07); return (np.sign(np.sin(2 * np.pi * 165 * t)) * .5 + np.sin(2 * np.pi * 1240 * t) * .5) * np.sin(np.pi * t / .07)


def loop(x, x2=0.6):
    """Silang-pudar ujung dengan awal agar berulang mulus."""
    n = int(x2 * SR); w = np.linspace(0, 1, n)[:, None] if x.ndim > 1 else np.linspace(0, 1, n); y = x[:-n].copy(); y[:n] = x[:n] * np.sqrt(w) + x[-n:] * np.sqrt(1 - w); return y


# ---------------------------------------------------------------- v2: mutan, hibrida, cuaca
def growl(d, f0, f1, rough=.5, k=2.0, v=1.0):
    """Geraman: dengung rendah yang dirobek derau, dengan formant seperti tenggorokan."""
    t = tt(d); f = f0 + (f1 - f0) * (t / d) + 6 * np.sin(2 * np.pi * 7.3 * t); p = np.cumsum(f) / SR; x = 2 * (p % 1) - 1; r = 1 - rough * (.5 + .5 * np.sin(2 * np.pi * (23 + 9 * np.sin(5 * t)) * t)); x = x * r + noise(d) * .25 * rough
    return (filt(x, 90, 520) + .7 * filt(x, 700, 1300) + .25 * filt(x, 1900, 2700)) * np.sin(np.pi * np.clip(t / d, 0, 1) ** .6) ** k * v
def wet(d, k, n=7): return seq((0, crunch(d, k, 180, 1300) * 1.1), *[(rng.uniform(0, d * .5), sw(tt(.05), rng.uniform(300, 700), rng.uniform(120, 260)) * E(tt(.05), 50) * .6) for _ in range(n)])
@fx(.7)
def kena_daging1(): return np.tanh(add(wet(.22, 22), np.sin(2 * np.pi * 92 * tt(.2)) * E(tt(.2), 22)) * 1.4)
@fx(.7)
def kena_daging2(): return np.tanh(add(wet(.24, 20), np.sin(2 * np.pi * 78 * tt(.22)) * E(tt(.22), 19)) * 1.4)
@fx(.62)
def mutan_geram(): return growl(.75, 78, 118, .7)
@fx(.6)
def mutan_sakit(): return add(growl(.42, 240, 130, .5, 1.2), wet(.3, 16, 4) * .5)
@fx(.7)
def mutan_mati(): return add(growl(1.1, 190, 48, .8, 1.0), seq((.35, wet(.5, 9, 14))), seq((.5, _whoosh(.7, 900, 300) * .5)))
@fx(.65)
def anjing(): return seq((0, np.tanh(growl(.26, 150, 90, .4, 1.0) * 2) + .3 * _clang(420, .26, 18)[:len(tt(.26))]), (.24, np.tanh(growl(.2, 170, 100, .4, 1.0) * 2) * .7))
@fx(.42)
def gemerisik(): return seq(*[(k * rng.uniform(.05, .09), crunch(.12, 22, 1800, 6500, .35) * rng.uniform(.5, 1)) for k in range(6)])
@fx(.5)
def desis(): t = tt(.6); return filt(noise(.6), 2600, 7000) * np.sin(np.pi * t / .6) ** .7 * (.7 + .3 * np.sin(2 * np.pi * 31 * t)) + growl(.6, 90, 130, .6) * .4
@fx(.42)
def garuk(): return seq(*[(k * .11, filt(noise(.08), 1400, 4200) * E(tt(.08), 32) * (1 - k * .15)) for k in range(4)])
@fx(.62)
def lolong(): t = tt(2.0); f = 170 + 150 * np.sin(np.pi * np.clip(t / 2.0, 0, 1)) ** .8 + 5 * np.sin(2 * np.pi * 5.2 * t); p = np.cumsum(f) / SR; x = np.sin(2 * np.pi * p) + .5 * np.sin(4 * np.pi * p) + .3 * np.sin(6 * np.pi * p + .5); return (x * .7 + filt(noise(2.0), 300, 1400) * .25) * np.sin(np.pi * t / 2.0) ** .8
@fx(.38)
def cicit(): return seq((0, sw(tt(.09), 1100, 1900) * E(tt(.09), 16)), (.1, sw(tt(.12), 1500, 900) * E(tt(.12), 14)))
@fx(.8)
def rahang(): return add(growl(.6, 60, 95, .9) * 1.2, seq((.42, _clang(210, .4, 11) * 1.1)))
@fx(.55)
def kelopak(): return seq((0, _whoosh(.3, 300, 1200) * .7), (.12, _clang(480, .3, 16) * .6), (.2, _clang(640, .25, 20) * .4))
@fx(.5)
def paduan(): t = tt(1.4); return sum(np.sin(2 * np.pi * f * (1 + .004 * np.sin(2 * np.pi * 5 * t + i)) * t) * v for i, (f, v) in enumerate(((220, .5), (261.6, .45), (311.1, .4), (440, .25), (466.2, .2)))) * np.sin(np.pi * t / 1.4) ** .7
@fx(.5)
def sirene(): t = tt(1.8); f = 420 + 150 * np.sin(2 * np.pi * .9 * t - 1.2); x = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)); return filt(x, 300, 1500) * np.sin(np.pi * t / 1.8) ** .5
@fx(.45)
def jerat(): return seq((0, sw(tt(.16), 2600, 700) * E(tt(.16), 14) * .6), (.04, _clang(1300, .16, 26) * .5))
@fx(.6)
def akar(): return seq(*[(k * .07, crunch(.16, 18, 120, 900 + 300 * k) * (.6 + .15 * k)) for k in range(5)])
@fx(.45)
def spora(): return add(_whoosh(.6, 700, 250, .4), wet(.2, 20, 5) * .4)
@fx(.75)
def guntur(): d = 3.2; t = tt(d); return add(filt(noise(d), 30, 190) * (E(t, 1.3) + .5 * np.exp(-((t - .7) / .25) ** 2) + .35 * np.exp(-((t - 1.5) / .3) ** 2)) * 2.4, crunch(.5, 9, 300, 3800) * .5)
@fx(.5)
def hindar(): return add(_whoosh(.35, 1200, 400), bell(1568, .5, .35, 8))
@fx(.55)
def suar(): d = 1.1; t = tt(d); return filt(noise(d), 1200, 6000) * (E(t, 3) + .2) * np.minimum(1, t / .01) + _whoosh(d, 300, 900) * .5
@fx(.6)
def pintu_besi(): return add(filt(noise(.9), 200, 1200) * np.sin(np.pi * tt(.9) / .9) * .5, seq((.6, _clang(180, .5, 9) * 1.2)))
@fx(.55)
def pompa(): return seq(*[(k * .32, add(crunch(.24, 12, 80, 600) * 1.2, np.sin(2 * np.pi * 58 * tt(.24)) * E(tt(.24), 10))) for k in range(4)])
@fx(.4)
def radio(): t = tt(1.1); return filt(noise(1.1), 900, 5200) * (.35 + .3 * (np.sin(2 * np.pi * 7 * t) > .2)) * np.exp(-1.6 * t) + np.sin(2 * np.pi * 740 * t) * ((t % .22) < .08) * (t < .8) * .35
@fx(.24)
def bicara_ibu(): t = tt(.10); return (np.sin(2 * np.pi * 392 * t) + .35 * np.sin(2 * np.pi * 784 * t)) * np.sin(np.pi * t / .10) ** .8
@fx(.35)
def detak(): t = tt(.18); return seq((0, np.sin(2 * np.pi * 55 * t) * E(t, 22)), (.24, np.sin(2 * np.pi * 48 * t) * E(t, 20) * .8))


# ---------------------------------------------------------------- v3: ABYSS dan penghuni baru
def wet(d, lo, hi, k, dens=.35): t = tt(d); g = filt(noise(d), lo, hi) * E(t, k); return g * (.4 + .6 * (np.sin(2 * np.pi * (17 + 26 * t / d) * t) > dens - .5)) * np.minimum(1, t / .01)
@fx(.85)
def abs_ubah(): return np.tanh(add(growl(.95, 46, 92, .7, 1.6), wet(.75, 200, 2600, 4) * 1.6, seq((.42, sw(tt(.6), 150, 30, .5) * E(tt(.6), 5) * 1.6), (.42, crunch(.35, 12, 300, 5000) * 1.2))) * 1.2)
@fx(.6)
def abs_kembali(): d = .7; t = tt(d); return add((wet(d, 200, 1800, 3) * 1.2)[::-1], sw(t, 90, 210, 1.6) * np.sin(np.pi * t / d) * .5, seq((.5, filt(noise(.35), 300, 900) * np.sin(np.pi * tt(.35) / .35) * .5)))
@fx(.62)
def abs_sabet1(): return add(_whoosh(.24, 380, 2400, .6) * 1.1, wet(.2, 700, 5200, 13) * .5, np.sin(2 * np.pi * 70 * tt(.2)) * E(tt(.2), 18) * .4)
@fx(.62)
def abs_sabet2(): return add(_whoosh(.26, 300, 2000, .6) * 1.1, wet(.22, 600, 4600, 12) * .5, np.sin(2 * np.pi * 62 * tt(.22)) * E(tt(.22), 16) * .4)
@fx(.6)
def abs_cambuk(): return seq((0, _whoosh(.2, 240, 1500, .7)), (.13, crunch(.12, 34, 1200, 9000) * 1.1), (.14, wet(.22, 300, 2200, 9) * .7))
@fx(.78)
def abs_kena(): t = tt(.3); return np.tanh((sw(t, 170, 46, .5) * E(t, 11) * 1.3 + wet(.3, 250, 3600, 10) * 1.3 + crunch(.3, 30, 900, 7000) * .7) * 1.4)
@fx(.6)
def abs_rift(): d = .42; t = tt(d); return _whoosh(d, 1800, 180, .5) + sw(t, 260, 60, .4) * E(t, 7) * .6 + (wet(d, 500, 3000, 6) * .5)[::-1]
@fx(.5)
def abs_perisai(): return add(wet(.34, 180, 1400, 7) * 1.2, sw(tt(.34), 70, 130) * np.sin(np.pi * tt(.34) / .34) * .7)
@fx(.7)
def abs_tahan(): t = tt(.5); return add(_clang(210, .5, 9) * .6, sw(t, 120, 52, .5) * E(t, 7), wet(.3, 200, 1500, 9) * .8)
@fx(.6)
def abs_indra(): d = 1.3; t = tt(d); return sw(t, 58, 44) * np.sin(np.pi * np.minimum(1, t / .5) / 2) * E(t, 1.8) + np.sin(2 * np.pi * np.cumsum(520 + 240 * np.sin(2 * np.pi * 3.1 * t)) / SR) * E(t, 3.4) * .22 + growl(d, 40, 34, .5, 2, .5)
@fx(.95)
def abs_ledak(): d = 1.4; return np.tanh(add(growl(d, 74, 38, .85, 1.7, 1.5), sw(tt(.8), 170, 26, .4) * E(tt(.8), 4) * 1.6, crunch(.6, 7, 80, 3200) * 1.1) * 1.5)
@fx(.34)
def abs_bisik(): d = 1.7; t = tt(d); v = filt(noise(d), 1700, 4200) * (np.sin(2 * np.pi * 5.3 * t + 2 * np.sin(2 * np.pi * 1.7 * t)) > .1) + filt(noise(d), 700, 1300) * .6; return v * np.sin(np.pi * t / d) ** 1.5
@fx(.8)
def abs_detak(): b = lambda f: np.tanh(sw(tt(.22), f, 38, .4) * E(tt(.22), 13) * 2); return seq((0, b(96)), (.24, b(80) * .8), (.72, b(100)), (.95, b(84) * .8))
@fx(.55)
def abs_tahap(): d = 1.6; t = tt(d); return (np.sin(2 * np.pi * 73.4 * t) + np.sin(2 * np.pi * 77.8 * t) + .5 * np.sin(2 * np.pi * 311 * t) * E(t, 4)) * np.minimum(1, t / .05) * E(t, 1.8) * .5 + (wet(d, 400, 2400, 3) * .3)[::-1]
@fx(.5)
def bicara_abyss(): t = tt(.12); return np.tanh((2 * ((t * 74) % 1) - 1) * 1.4 + filt(noise(.12), 300, 1200) * .6) * np.sin(np.pi * t / .12)
@fx(.6)
def kaca_retak(): return add(*[seq((k * .035, bell(f, .4, .4, 17))) for k, f in enumerate((2100, 3300, 2700, 4100, 1700))], crunch(.3, 16, 2500, 11000, .25) * 1.2)
@fx(.6)
def kaca_geser(): d = .6; t = tt(d); return (np.sin(2 * np.pi * np.cumsum(880 + 260 * np.sin(2 * np.pi * 9 * t)) / SR) * .4 + filt(noise(d), 2400, 5200) * .5) * np.sin(np.pi * t / d)
@fx(.7)
def isap_daya(): d = 1.1; t = tt(d); return (np.sign(np.sin(2 * np.pi * np.cumsum(160 - 120 * t / d) / SR)) * .3 + sw(t, 900, 60, .5) * .5) * np.sin(np.pi * t / d) + crunch(d, 3, 2500, 9000, .03) * 1.4
@fx(.75)
def rel_jerit(): d = .9; t = tt(d); return np.tanh((np.sin(2 * np.pi * np.cumsum(1500 + 320 * np.sin(2 * np.pi * 13 * t) + 500 * t) / SR) * .5 + filt(noise(d), 1800, 7000) * .8) * np.sin(np.pi * np.minimum(1, t / d) ** .5) * 1.3)
@fx(.95)
def inang_raung(): d = 2.4; t = tt(d); return np.tanh((growl(d, 58, 30, .8, 1.2, 1.3) + filt(saws(311, t, (-.2, 0, .24), 3000), 500, 2600) * np.sin(np.pi * t / d) ** 2 * .7 + filt(saws(233, t, (-.2, .2), 2200), 300, 1500) * np.sin(np.pi * t / d) * .5) * 1.3)
@fx(.95)
def runtuh(): d = 2.8; t = tt(d); return np.tanh(filt(noise(d), 24, 420) * E(t, 1.4) * 2.4 + pad0(seq(*[(q, crunch(.5, 9, 60, 2200) * v) for q, v in ((0, 1.6), (.25, 1.1), (.55, 1.3), (1.0, .8), (1.5, .6))]), d))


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
    r1, r2 = (np.random.default_rng(q).normal(0, 1, len(t)) for q in (41, 42)); k = np.stack([filt(r1, 900, 6500) * .5 + filt(r1, 200, 700) * .5, filt(r2, 900, 6500) * .5 + filt(r2, 200, 700) * .5], 1)
    for a in g.uniform(.5, d - 1, 60): x = sw(tt(.05), g.uniform(900, 1800), g.uniform(500, 800)) * E(tt(.05), 60) * g.uniform(.1, .3); i = int(a * SR); k[i:i + len(x)] += x[:, None] * [[g.uniform(.2, 1), g.uniform(.2, 1)]]
    R["suasana_hujan"] = loop(k, 1.5)
    k = np.stack([wind(40, 160, 21) * 1.2 + wind(300, 700, 23) * .12, wind(40, 160, 22) * 1.2 + wind(300, 700, 24) * .12], 1)
    for a in g.uniform(1, d - 2, 26): x = add(sw(tt(.09), g.uniform(700, 1500), g.uniform(300, 500)) * E(tt(.09), 40), seq((.11, sw(tt(.09), 900, 400) * E(tt(.09), 40) * .35), (.24, sw(tt(.09), 800, 380) * E(tt(.09), 40) * .15))) * g.uniform(.08, .2); i = int(a * SR); k[i:i + len(x)] += x[:, None] * [[g.uniform(.2, 1), g.uniform(.2, 1)]]
    for a, f in ((9, 70), (22, 58)): c = tt(3.2); x = np.sin(2 * np.pi * np.cumsum(f + 5 * np.sin(c * 1.3)) / SR) * np.sin(np.pi * c / 3.2) ** 2 * .14; i = int(a * SR); k[i:i + len(x)] += x[:, None]
    R["suasana_metro"] = loop(k, 1.5)
    k = np.stack([wind(150, 600, 31) * .6 + wind(2500, 6000, 33) * .16, wind(150, 600, 32) * .6 + wind(2500, 6000, 34) * .16], 1)
    for _ in range(34): a = g.uniform(.5, d - 2); f = g.uniform(3600, 4600); c = tt(.5); x = np.sin(2 * np.pi * f * c) * (np.sin(2 * np.pi * g.uniform(18, 28) * c) > 0) * np.sin(np.pi * c / .5) * g.uniform(.02, .06); i = int(a * SR); k[i:i + len(x)] += x[:, None] * [[g.uniform(.2, 1), g.uniform(.2, 1)]]
    R["suasana_taman"] = loop(k, 1.5)
    h2 = sum(np.sin(2 * np.pi * f * t + f) * v for f, v in ((60, .5), (120, .32), (180, .1), (361, .05), (722, .025))); k = np.stack([h2 * .3 + wind(80, 300, 51) * .4, h2 * .3 + wind(80, 300, 52) * .4], 1)
    for a in g.uniform(1, d - 2, 14): x = seq(*[(q * .07, np.sin(2 * np.pi * f * tt(.05)) * E(tt(.05), 40)) for q, f in enumerate(g.choice([880, 1175, 1320, 1760], 3))]) * g.uniform(.03, .07); i = int(a * SR); k[i:i + len(x)] += x[:, None] * [[g.uniform(.2, 1), g.uniform(.2, 1)]]
    R["suasana_helix"] = loop(k, 1.5)
    c = tt(2.6); e = np.abs(np.sin(2 * np.pi * 11 * c)) ** 3; x = (filt(noise(2.6), 60, 700) * (.4 + .6 * e) + np.sin(2 * np.pi * 55 * c) * .5 + .3 * np.sign(np.sin(2 * np.pi * 110 * c)) * .3); R["generator"] = loop(x * .5, .4)
    x = sum(np.sin(2 * np.pi * np.cumsum(f * (1 + .012 * np.sin(2 * np.pi * 1.25 * c * q))) / SR) * v for f, v, q in ((172, .5, 1), (344, .3, 1), (517, .16, 2), (1210, .05, 2))) + filt(noise(2.6), 1500, 4500) * .10; R["drone_dengung"] = loop(x * .5, .4); return R
