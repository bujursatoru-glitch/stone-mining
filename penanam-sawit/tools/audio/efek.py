"""Efek suara dan suara latar."""
import sys
from synth import *


def mix(*parts):
    n = max(int(a * SR) + len(x) for a, x in parts)
    o = np.zeros(n)
    for a, x in parts:
        i = int(a * SR)
        o[i:i + len(x)] += x
    return o


def fade(x, k):
    return x * np.exp(-np.arange(len(x)) / SR * k)


def sweep(a, b, d, k=8, shape=1.0):
    t = t_(d)
    f = a + (b - a) * (t / d) ** shape
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * k) * env(len(t), 0.003, 0.02)


def chime(notes, gap=0.08, d=0.5, v=None, inst=bilah):
    return mix(*[(i * gap, inst(hz(n), d) * (v[i] if v else 1)) for i, n in enumerate(notes.split())])


def grit(d, lo, hi, k, a=0.004):
    x = band(noise(d), lo, hi)
    return fade(x, k) * env(len(x), a, 0.02)


def denyut(d, f0, res, acak=0.0, desis=0.0, keras=1.0):
    """Mesin sebagai rentetan ledakan kecil. f0 kali d harus bulat supaya putarannya menyambung."""
    n = int(d * SR)
    k = int(round(f0 * d))
    g = np.random.default_rng(int(f0 * 7))
    o = np.zeros(n)
    t = np.arange(int(.12 * SR)) / SR
    for i in range(k):
        a = int((i / k) * n + g.uniform(-acak, acak) * SR / f0) % n
        x = sum(m * np.sin(2 * np.pi * f * t) * np.exp(-t * q) for f, m, q in res) * g.uniform(.82, 1.05)
        np.add.at(o, (np.arange(len(x)) + a) % n, x)
    if desis:
        o = o + band(g.standard_normal(n), 900, 5200) * desis * (.6 + .4 * np.sin(np.arange(n) / n * 2 * np.pi * k))
    return np.tanh(o * keras)


MOTOR = [(118, 1, 26), (236, .6, 38), (610, .28, 70), (1350, .12, 110)]
MOBIL = [(74, 1, 20), (148, .55, 30), (320, .2, 60)]
DIESEL = [(58, 1.1, 15), (116, .7, 24), (840, .3, 120), (1900, .16, 170)]
PERAHU = [(96, 1, 22), (290, .8, 42), (760, .4, 80), (1700, .16, 130)]


def nyala(res, f0, f1, d=1.0, starter=.35, desis=.05):
    """Suara menghidupkan mesin: engkol, lalu putaran naik dan turun ke langsam."""
    n = int(d * SR)
    t = np.arange(n) / SR
    f = f0 + (f1 - f0) * np.exp(-((t - .22) / .2) ** 2)
    ph = np.cumsum(f) / SR
    o = np.zeros(n + SR)
    last = -1
    u = np.arange(int(.12 * SR)) / SR
    for i in range(n):
        if int(ph[i]) != last:
            last = int(ph[i])
            x = sum(m * np.sin(2 * np.pi * fr * u) * np.exp(-u * q) for fr, m, q in res)
            o[i:i + len(x)] += x
    x = np.tanh(o[:n]) * env(n, .02, .35) + band(noise(d), 900, 5000) * desis * env(n, .02, .4)
    s = band(noise(starter), 500, 3000) * (1 + np.sin(2 * np.pi * 17 * t_(starter))) * .35 * env(int(starter * SR), .02, .04)
    return mix((0, s), (starter * .8, x))


def ayam():
    """Kokok ayam pagi: empat suku nada dengan harmonik tebal."""
    def suku(a, b, d):
        t = t_(d)
        f = a + (b - a) * np.sin(np.pi * t / d) ** 1.2
        ph = 2 * np.pi * np.cumsum(f * (1 + .012 * np.sin(2 * np.pi * 31 * t))) / SR
        return band(sum(np.sin(ph * h) / h ** .7 for h in range(1, 7)), 500, 5200) * env(len(t), .015, .05)
    return mix((0, suku(560, 760, .14)), (.2, suku(700, 980, .15)), (.4, suku(820, 1180, .26)), (.7, suku(980, 760, .75) * np.linspace(1, .3, int(.75 * SR))))


SFX = {
    "langkah_becek": lambda: mix((0, grit(.1, 180, 1200, 34)), (.02, sweep(520, 260, .05, 40) * .35), (.03, grit(.08, 1800, 6500, 50) * .4)),
    "langkah_rumput": lambda: mix((0, grit(.12, 1800, 7500, 34, .02) * .8), (.01, grit(.07, 200, 900, 50) * .6)),
    "langkah_keras": lambda: mix((0, grit(.05, 500, 3200, 80)), (0, kayu(hz("D4"), .06) * .5)),
    "klakson": lambda: sum(np.tanh(2.2 * np.sin(2 * np.pi * f * t_(.34))) for f in (415, 523)) * env(int(.34 * SR), .01, .05),
    "kepak": lambda: mix(*[(i * .13, grit(.11, 250, 1700, 26, .03) * (1 - i * .16)) for i in range(5)]),
    "enggang": lambda: mix(*[(a, band(sum(np.sin(2 * np.pi * np.cumsum(np.linspace(560, 400, int(.13 * SR)) * h) / SR) / h ** .6 for h in range(1, 8)), 350, 3600) * env(int(.13 * SR), .01, .05) * v) for a, v in ((0, .6), (.34, .7), (.62, .8), (.86, .9), (1.05, 1), (1.22, .8))]),
    "cipak": lambda: mix((0, band(noise(.4), 500, 7000) * env(int(.4 * SR), .01, .3)), (.06, sweep(700, 300, .1, 18) * .5), (.16, sweep(900, 420, .08, 22) * .4)),
    "bentur": lambda: mix((0, sweep(140, 45, .22, 14) * 1.2), (0, grit(.16, 300, 3800, 26)), (.03, bilah(311, .3) * .25), (.05, bilah(467, .24) * .18)),
    "mogok": lambda: mix(*[(a, np.tanh(sum(m * np.sin(2 * np.pi * f * t_(.12)) * np.exp(-t_(.12) * q) for f, m, q in MOTOR) * 1.6) * v) for a, v in ((0, 1), (.07, .9), (.16, .8), (.29, .8), (.47, .6), (.72, .5))], (.8, band(noise(.7), 2500, 9000) * env(int(.7 * SR), .05, .5) * .3)),
    "pintu": lambda: mix((0, grit(.05, 700, 4000, 60) * .5), (.09, sweep(130, 60, .16, 20) * 1.2), (.09, grit(.1, 300, 2200, 34) * .9)),
    "hidup_motor": lambda: nyala(MOTOR, 26, 88, 1.1, .2),
    "hidup_mobil": lambda: nyala(MOBIL, 30, 84, 1.2, .5),
    "hidup_diesel": lambda: nyala(DIESEL, 15, 40, 1.4, .55, .1),
    "hidup_perahu": lambda: nyala(PERAHU, 20, 70, 1.2, .25, .08),
    "ayam": ayam,
    "langkah": lambda: mix((0, grit(.09, 200, 1500, 45)), (.012, grit(.06, 1500, 5000, 70) * .35)),
    "cangkul": lambda: mix((0, sweep(190, 60, .16, 20)), (0, grit(.2, 250, 2600, 22) * .9), (.1, grit(.16, 800, 4500, 26) * .35)),
    "tanam": lambda: mix((0, grit(.16, 200, 1800, 22)), (.1, sweep(110, 70, .16, 16) * .9), (.19, bilah(hz("G5"), .3, True) * .35), (.27, bilah(hz("C6"), .4, True) * .35)),
    "sabit": lambda: mix((0, grit(.16, 2500, 11000, 24, .03)), (.07, grit(.1, 700, 4200, 34) * .8)),
    "siram": lambda: band(noise(.6), 900, 6500) * env(int(.6 * SR), .06, .3) * (1 + .5 * np.sin(np.cumsum(rng.uniform(20, 90, int(.6 * SR))) * 2 * np.pi / SR)),
    "tabur": lambda: mix(*[(i * .028 + rng.uniform(0, .015), grit(.05, 2200, 9000, 75) * rng.uniform(.4, 1)) for i in range(11)]),
    "semprot": lambda: band(noise(.42), 3200, 12000) * env(int(.42 * SR), .03, .16),
    "panen": lambda: mix((0, grit(.08, 900, 6000, 50)), (.05, sweep(300, 90, .12, 26)), (.2, sweep(130, 48, .22, 14) * 1.3), (.2, grit(.18, 150, 1500, 24) * .7), (.28, bilah(hz("E5"), .35, True) * .28), (.35, bilah(hz("A5"), .4, True) * .28)),
    "mutasi": lambda: chime("C6 E6 G6 B6 E7", .06, .7, [.6, .7, .8, .8, 1]),
    "temuan": lambda: mix((0, chime("G4 C5 E5 G5 C6", .11, .9)), (.55, chime("E6 G6 C7", .07, 1.1) * .8), (.55, fade(pad(hz("C4"), 1.4) + pad(hz("G4"), 1.4), 1.2) * .7)),
    "ambil": lambda: mix((0, sweep(420, 760, .09, 14)), (.07, bilah(hz("D6"), .25, True) * .5)),
    "angkat": lambda: mix((0, grit(.1, 200, 1200, 30)), (.05, sweep(200, 320, .12, 18) * .7)),
    "tolak": lambda: mix((0, sweep(220, 180, .1, 14)), (.1, sweep(170, 130, .15, 12))),
    "mesin": lambda: mix((0, _engine(.9, 28, 55)), ),
    "naik": lambda: mix((0, sweep(180, 330, .13, 12)), (.1, grit(.1, 300, 2000, 30) * .6)),
    "petir": lambda: fade(band(noise(2.6), 30, 420), 1.5) * env(int(2.6 * SR), .02, .8) * (1 + .6 * np.sin(np.cumsum(rng.uniform(1, 9, int(2.6 * SR))) * 2 * np.pi / SR)),
    "klik": lambda: mix((0, kayu(hz("A5"), .07)), (0, grit(.02, 2500, 9000, 200) * .3)),
    "buka": lambda: mix((0, grit(.12, 1000, 5000, 28, .02) * .6), (.04, kayu(hz("E5"), .12)), (.09, kayu(hz("A5"), .14))),
    "ketik": lambda: kayu(hz("E5"), .035) * .8,
    "koin": lambda: mix((0, bilah(hz("B5"), .16)), (.07, bilah(hz("E6"), .5))),
    "makan": lambda: mix(*[(i * .13, grit(.08, 500, 3800, 38) * (1 - i * .15)) for i in range(3)]),
    "stempel": lambda: mix((0, sweep(160, 60, .14, 24)), (0, grit(.08, 300, 2400, 40))),
    "bangun": lambda: mix(*[(i * .17, mix((0, kayu(hz("D4"), .14)), (0, grit(.05, 900, 5000, 60) * .8))) for i in range(3)], (.55, chime("G5 D6", .08, .5) * .5)),
    "naik_level": lambda: mix((0, chime("C5 E5 G5 C6", .09, .8)), (.36, chime("E6 G6", .09, 1.0) * .8), (.36, tiup(hz("C5"), .7) * .4 + tiup(hz("G4"), .7) * .3)),
    "misi": lambda: chime("G5 B5 D6 G6", .08, .7),
    "bola": lambda: mix((0, sweep(210, 74, .13, 26) * 1.1), (0, grit(.04, 500, 3200, 90) * .5)),
    "lonceng": lambda: mix(*[(i * .19, sum(np.sin(2 * np.pi * f * t_(.5)) * m for f, m in ((2090, 1), (3140, .6), (4470, .35), (1050, .3))) * np.exp(-t_(.5) * 7)) for i in range(7)]),
    "peluit": lambda: mix(*[(a, (np.sin(2 * np.pi * np.cumsum(2850 + 130 * np.sin(2 * np.pi * 34 * t_(d))) / SR) + band(noise(d), 2200, 5200) * .3) * env(int(d * SR), .01, .05)) for a, d in ((0, .16), (.24, .42))]),
    "kamera": lambda: mix((0, grit(.03, 1800, 9000, 120)), (.07, grit(.04, 1200, 7000, 90) * .8), (.03, kayu(hz("E6"), .04) * .4)),
    "palu": lambda: mix((0, bilah(940, .16) * .5), (0, grit(.05, 700, 5200, 80)), (0, sweep(260, 150, .06, 40) * .7)),
    "tinju": lambda: mix((0, sweep(170, 58, .15, 24) * 1.2), (0, grit(.09, 250, 2200, 48) * .9)),
    "tepuk": lambda: mix(*[(rng.uniform(0, 1.7), grit(.03, 900, 4800, 120) * rng.uniform(.3, 1)) for i in range(90)]),
    "gong": lambda: gong(3.2, 96),
    "pesan": lambda: chime("B5 E6", .09, .5),
    "bel": lambda: chime("E6 C6", .28, .9),
    "kotak": lambda: mix((0, grit(.07, 200, 1700, 46)), (.03, sweep(150, 80, .1, 26) * .8)),
    "salah": lambda: mix((0, sweep(330, 300, .12, 10) * .8), (.13, sweep(250, 215, .2, 9) * .8)),
    "betul": lambda: chime("A5 E6", .07, .4),
    "sapu": lambda: mix(*[(i * .24, band(noise(.2), 2200, 8800) * env(int(.2 * SR), .05, .1) * .8) for i in range(2)]),
    "pancing": lambda: mix((0, sweep(500, 1500, .22, 6) * .25), (.2, band(noise(.3), 600, 6500) * env(int(.3 * SR), .01, .24)), (.24, sweep(760, 320, .1, 20) * .5)),
    "hati": lambda: chime("E5 A5 C#6", .1, .5, inst=lambda f, d: bilah(f, d, True)),
    "nangis": lambda: nangis(),
    "tawa": lambda: tawa(),
    "cangkir": lambda: mix((0, bilah(2350, .3) * .5), (.03, bilah(3120, .22) * .3), (0, grit(.03, 1800, 7000, 130) * .3)),
    "tidur": lambda: mix((0, chime("E5 C5 A4 E4", .22, 1.1, inst=lambda f, d: bilah(f, d, True)))),
}


def suara(f0, f1, d, v0, v1, serak=.05, getar=6.0):
    """Suku kata: nada pita suara yang disaring dua rongga mulut (v0 ke v1), jadi terdengar seperti suara orang."""
    t = t_(d)
    f = np.linspace(f0, f1, len(t)) * (1 + .025 * np.sin(2 * np.pi * getar * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(ph * h) / h ** 1.1 for h in range(1, 14)) + noise(d) * serak * 4
    a = band(x, v0[0] * .8, v0[0] * 1.25) + band(x, v0[1] * .85, v0[1] * 1.18) * .5
    b = band(x, v1[0] * .8, v1[0] * 1.25) + band(x, v1[1] * .85, v1[1] * 1.18) * .5
    k = np.linspace(0, 1, len(t))
    return (a * (1 - k) + b * k) * env(len(t), min(.04, d * .2), min(.12, d * .4))


def nangis():
    """Anak menangis: dua rengekan panjang yang menurun, tarikan napas, lalu sesenggukan."""
    a, e = (850, 1500), (560, 2100)
    isak = lambda f: suara(f, f * .86, .13, a, e, .12, 9)
    return mix((0, suara(520, 390, .62, a, e, .06, 7.5)), (.70, band(noise(.16), 1500, 6000) * env(int(.16 * SR), .05, .08) * .25), (.92, suara(560, 360, .74, a, e, .07, 7)), (1.78, isak(430) * .7), (1.98, isak(415) * .6), (2.22, isak(390) * .5))


def tawa():
    """Tertawa kecil: suku kata pendek yang makin rendah."""
    return mix(*[(i * .15, suara(330 - i * 17, 285 - i * 17, .1, (720, 1350), (640, 1250), .16, 4) * (1 - i * .13)) for i in range(5)])


def _engine(d, a, b):
    t = t_(d)
    f = a + (b - a) * np.clip(t / d * 1.6, 0, 1)
    ph = np.cumsum(f) / SR
    x = 2 * (ph % 1) - 1 + .5 * (2 * ((ph * 2.01) % 1) - 1)
    return band(x + noise(d) * .15, 40, 900) * env(len(t), .04, .25)


def drops(n, count, lo, hi, d, v):
    o = np.zeros(n)
    for _ in range(count):
        x = sweep(rng.uniform(lo, hi), rng.uniform(lo, hi) * 1.3, d, 60) * v * rng.uniform(.2, 1)
        i = rng.integers(0, n)
        np.add.at(o, (np.arange(len(x)) + i) % n, x)
    return o


def ring(n, parts):
    o = np.zeros(n)
    for a, x in parts:
        np.add.at(o, (np.arange(len(x)) + int(a * SR)) % n, x)
    return o


def slow(n, cyc, depth):
    """Naik turun pelan yang menyambung di ujung putaran."""
    p = np.arange(n) / n * 2 * np.pi
    return 1 + depth * sum(np.sin(p * c + c * 1.7) for c in cyc) / len(cyc)


def bird(kind):
    if kind == 0:
        return mix(*[(i * .11, sweep(3300, 2500, .08, 12)) for i in range(4)])
    if kind == 1:
        return mix((0, sweep(1900, 2700, .2, 5)), (.24, sweep(2600, 1700, .3, 5)))
    if kind == 2:
        return mix(*[(i * .07, sweep(4200 - i * 130, 4700 - i * 130, .05, 18)) for i in range(7)])
    t = t_(.5)                                     # tekukur
    return mix((0, np.sin(2 * np.pi * 620 * t) * env(len(t), .06, .3) * .7), (.55, np.sin(2 * np.pi * 560 * t) * env(len(t), .06, .3)))


def hujan():
    n = 9 * SR
    return band(noise(9), 500, 9000) * slow(n, (1, 3, 5), .16) * .5 + band(noise(9), 90, 500) * .35 + drops(n, 520, 1200, 4200, .035, .8)


def sungai():
    n = 10 * SR
    return band(noise(10), 180, 1300) * slow(n, (2, 5, 9), .3) + band(noise(10), 1300, 5200) * slow(n, (3, 7, 11), .45) * .3 + drops(n, 240, 380, 1100, .06, .5)


def burung():
    n = 22 * SR
    parts = [(rng.uniform(0, 22), bird(int(k)) * rng.uniform(.15, .8)) for k in rng.integers(0, 4, 20)]
    return ring(n, parts) + band(noise(22), 300, 1800) * slow(n, (1, 2, 4), .5) * .02


def jangkrik():
    n = 8 * SR
    t = np.arange(n) / SR
    a = np.sin(2 * np.pi * 4300 * t) * np.clip(np.sin(2 * np.pi * 32 * t), 0, 1) * (np.sin(2 * np.pi * 1.5 * t) > -.2)
    b = np.sin(2 * np.pi * 3650 * t) * np.clip(np.sin(2 * np.pi * 25 * t), 0, 1) * (np.sin(2 * np.pi * .75 * t + 1) > .1)
    frog = ring(n, [(x, mix(*[(i * .05, sweep(330, 260, .04, 20)) for i in range(5)]) * .8) for x in (1.2, 1.9, 5.1, 6.4)])
    return band(a, 2000, 9000) * .5 + band(b, 2000, 9000) * .4 + frog * .5


def angin():
    n = 12 * SR
    return band(noise(12), 120, 700) * slow(n, (1, 2, 5), .7) + band(noise(12), 700, 2600) * slow(n, (2, 3, 7), .8) * .28


def pasar():
    """Gumam orang banyak: puluhan suara samar dengan irama suku kata, ditambah denting timbangan."""
    d = 14
    n = d * SR
    g = np.random.default_rng(77)
    o = np.zeros(n)
    for v in range(26):
        f0 = g.uniform(105, 175) if v % 2 else g.uniform(190, 270)
        a = g.uniform(0, d)
        while a < d + .5:
            for _ in range(int(g.integers(2, 7))):
                k = g.uniform(.09, .2)
                t = t_(k)
                x = sum(np.sin(2 * np.pi * f0 * g.uniform(.96, 1.06) * h * t) / h ** .9 for h in range(1, 9))
                x = band(x, g.uniform(280, 700), g.uniform(900, 2400)) * env(len(t), .02, .05) * g.uniform(.2, .7)
                np.add.at(o, (np.arange(len(x)) + int(a * SR)) % n, x)
                a += k * g.uniform(.9, 1.2)
            a += g.uniform(1.2, 4.5)
    return o / 3 + ring(n, [(g.uniform(0, d), bilah(g.choice([1400, 1750, 2100]), .4) * .12) for _ in range(7)]) + band(noise(d), 250, 1400) * .05


def gumam(d, orang, benih, lo, hi, ramai=1.0):
    """Percakapan samar beberapa orang yang bersahutan, menyambung di ujung putaran."""
    n = d * SR
    g = np.random.default_rng(benih)
    o = np.zeros(n)
    for v in range(orang):
        f0 = g.uniform(lo, hi)
        a = g.uniform(0, d)
        while a < d + .5:
            for _ in range(int(g.integers(3, 8))):
                k = g.uniform(.1, .21)
                t = t_(k)
                x = sum(np.sin(2 * np.pi * f0 * g.uniform(.95, 1.07) * h * t) / h ** .9 for h in range(1, 9))
                x = band(x, g.uniform(300, 650), g.uniform(900, 2100)) * env(len(t), .02, .06) * g.uniform(.2, .7)
                np.add.at(o, (np.arange(len(x)) + int(a * SR)) % n, x)
                a += k * g.uniform(.9, 1.2)
            a += g.uniform(1.5, 6.0) / ramai
    return o


def kafe():
    """Kafe: obrolan pelan, denting cangkir, dan desis mesin kopi sesekali."""
    d = 16
    n = d * SR
    g = np.random.default_rng(5)
    cangkir = ring(n, [(g.uniform(0, d), bilah(g.choice([2100, 2350, 2800, 3150]), .3) * g.uniform(.06, .16)) for _ in range(11)])
    kopi = ring(n, [(a, band(noise(1.5), 2400, 9000) * env(int(1.5 * SR), .25, .7) * .045) for a in (3.2, 11.0)])
    return gumam(d, 9, 3, 110, 240) / 3 + cangkir + kopi + band(noise(d), 200, 900) * .025


def sekolah():
    """Halaman sekolah: anak bermain, tertawa, dan bola yang memantul."""
    d = 14
    n = d * SR
    g = np.random.default_rng(8)
    seru = ring(n, [(g.uniform(0, d), suara(g.uniform(360, 520), g.uniform(330, 620), g.uniform(.18, .42), (800, 1500), (600, 1900), .05, 6) * g.uniform(.08, .3)) for _ in range(20)])
    bola = ring(n, [(a + b, mix((0, sweep(210, 74, .13, 26))) * v) for a in (1.5, 6.2, 10.4) for b, v in ((0, .3), (.42, .2), (.7, .12))])
    return gumam(d, 20, 12, 250, 390, 1.6) / 4 + seru + bola + band(noise(d), 300, 1600) * .03


def dapur():
    """Dapur besar: tumisan mendesis, kuali beradu, pisau di talenan."""
    d = 12
    n = d * SR
    g = np.random.default_rng(14)
    kuali = ring(n, [(g.uniform(0, d), bilah(g.choice([620, 780, 940]), .35) * g.uniform(.08, .22)) for _ in range(8)])
    pisau = ring(n, [(a + i * .17, mix((0, kayu(310, .08)), (0, grit(.03, 900, 5000, 120) * .5)) * .22) for a in (.8, 4.6, 8.9) for i in range(7)])
    return band(noise(d), 2600, 9500) * slow(n, (2, 3, 7), .5) * .09 + band(noise(d), 90, 400) * .12 + kuali + pisau


def bengkel():
    """Bengkel: ketukan logam, kunci roda, dan kompresor di belakang."""
    d = 13
    n = d * SR
    g = np.random.default_rng(21)
    ketuk = ring(n, [(a + i * .38, mix((0, bilah(g.uniform(880, 1010), .22) * .4), (0, grit(.05, 700, 5200, 80) * .5))) for a in (.4, 5.2, 9.6) for i in range(4)])
    kunci = ring(n, [(a + i * .045, grit(.02, 2200, 8000, 160) * .22) for a in (3.0, 3.7, 8.1) for i in range(9)])
    return ketuk + kunci + denyut(d, 14, [(70, 1, 20), (140, .5, 30)], .02, .02) * .14


def ombak():
    """Ombak pantai: naik, pecah, lalu surut menyeret pasir."""
    d = 18
    n = d * SR
    p = np.arange(n) / n * d
    buih = sum(np.exp(-(((p - a + d / 2) % d - d / 2) / 1.25) ** 2) for a in (2.0, 8.2, 14.0))
    surut = sum(np.exp(-(((p - a - 2.1 + d / 2) % d - d / 2) / 1.5) ** 2) for a in (2.0, 8.2, 14.0))
    return band(noise(d), 120, 1500) * (.16 + buih) * .8 + band(noise(d), 1500, 7000) * (.04 + buih * .5 + surut * .4) * .55


def cuci():
    """Mesin cuci berputar bolak-balik dan air berkecipak di tabungnya."""
    d = 8
    n = d * SR
    p = np.arange(n) / SR
    putar = np.abs(np.sin(2 * np.pi * p / 4)) ** .5
    return denyut(d, 17, [(62, 1, 18), (124, .5, 26)], .03, .02) * (.2 + .3 * putar) + band(noise(d), 350, 2400) * putar * slow(n, (9, 14, 23), .7) * .32


def pabrik():
    """Pabrik kelapa sawit: dengung ketel, uap berkala, dan ketukan mesin pres."""
    d = 8
    n = d * SR
    t = np.arange(n) / SR
    dengung = sum(np.sin(2 * np.pi * f * t + f) * a for f, a in ((50, 1), (100, .6), (150, .34), (225, .2)))
    uap = band(noise(d), 2200, 9000) * np.clip(np.sin(2 * np.pi * t / 4), 0, 1) ** 3 * .5
    ketuk = ring(n, [(i * .5, mix((0, sweep(120, 52, .16, 20)), (0, grit(.09, 700, 4200, 44) * .5), (.02, bilah(236, .3) * .16)) * (1 if i % 2 == 0 else .6)) for i in range(16)])
    return dengung * .22 + band(noise(d), 60, 500) * .16 + uap + ketuk * .7


def sirene(f0, f1, putar, d=4.0, keras=1.6):
    """Sirene kendaraan darurat. `putar` kali per detik harus menghasilkan putaran bulat supaya menyambung."""
    n = int(d * SR)
    t = np.arange(n) / SR
    f = f0 + (f1 - f0) * (.5 - .5 * np.cos(2 * np.pi * putar * t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    ph = ph * (np.round(ph[-1] / (2 * np.pi)) * 2 * np.pi / ph[-1])
    return band(np.tanh(keras * (np.sin(ph) + .35 * np.sin(2 * ph) + .2 * np.sin(3 * ph))), 300, 5200)


def dua_nada(a, b, d=2.0):
    n = int(d * SR)
    t = np.arange(n) / SR
    f = np.where((t % 1.0) < .5, a, b)
    ph = 2 * np.pi * np.cumsum(f) / SR
    ph = ph * (np.round(ph[-1] / (2 * np.pi)) * 2 * np.pi / ph[-1])
    return band(np.tanh(1.5 * (np.sin(ph) + .4 * np.sin(2 * ph))), 280, 4600)


def api():
    """Kobaran api: desis rendah yang bergolak dan letupan kayu."""
    d = 8
    n = d * SR
    g = np.random.default_rng(31)
    letup = ring(n, [(g.uniform(0, d), grit(.05, 900, 7000, 90) * g.uniform(.3, 1.2)) for _ in range(58)])
    return band(noise(d), 70, 620) * slow(n, (2, 3, 7, 11), .6) * 1.1 + band(noise(d), 1200, 6500) * slow(n, (3, 5, 9), .7) * .2 + letup * .55


def selang():
    d = 4
    n = d * SR
    return band(noise(d), 700, 7500) * slow(n, (3, 5, 9), .25) + band(noise(d), 120, 700) * .3


def massa():
    """Orang banyak berseru bersama di kejauhan."""
    d = 12
    n = d * SR
    g = np.random.default_rng(19)
    o = np.zeros(n)
    for k in range(6):                                  # enam seruan berirama
        a0 = k * 2.0 + .2
        for v in range(22):
            f0 = g.uniform(130, 300)
            a = a0 + g.uniform(-.05, .09)
            for s in (.32, .2, .46):
                t = t_(s)
                x = sum(np.sin(2 * np.pi * f0 * h * t * (1 + .01 * np.sin(2 * np.pi * 5 * t))) / h for h in range(1, 8))
                x = band(x, 320, 2100) * env(len(t), .03, .09) * g.uniform(.3, .8)
                np.add.at(o, (np.arange(len(x)) + int(a * SR)) % n, x)
                a += s + .05
    return o / 4 + band(noise(d), 260, 1500) * .06


LATAR = {
    "sirene_polisi": lambda: sirene(620, 1180, .25), "sirene_ambulans": lambda: sirene(700, 1080, 1.0, 4.0), "sirene_damkar": lambda: dua_nada(435, 580), "api": api, "selang": selang, "massa": massa,
    "hujan": hujan, "sungai": sungai, "burung": burung, "jangkrik": jangkrik, "angin": angin, "pasar": pasar, "pabrik": pabrik,
    "kafe": kafe, "sekolah": sekolah, "dapur": dapur, "bengkel": bengkel, "ombak": ombak, "cuci": cuci,
    "mesin_motor": lambda: denyut(2.0, 34, MOTOR, .05, .04, 1.4), "mesin_mobil": lambda: denyut(2.0, 58, MOBIL, .02, .03, 1.1),
    "mesin_diesel": lambda: denyut(2.0, 23, DIESEL, .04, .10, 1.5), "mesin_perahu": lambda: denyut(2.0, 30, PERAHU, .08, .08, 1.6),
}

if __name__ == "__main__":
    # efek.py folder [nama...]   tanpa nama berarti semuanya
    out, which = sys.argv[1], sys.argv[2:]
    for n, f in SFX.items():
        if not which or n in which: save(f"{out}/{n}.ogg", f(), 0.7, 3)
    for n, f in LATAR.items():
        if not which or "latar_" + n in which: save(f"{out}/latar_{n}.ogg", f(), 0.6, 2)
    print(len(SFX), "efek,", len(LATAR), "latar")
