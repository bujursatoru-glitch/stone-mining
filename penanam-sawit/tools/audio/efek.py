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


SFX = {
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
    "hati": lambda: chime("E5 A5 C#6", .1, .5, inst=lambda f, d: bilah(f, d, True)),
    "tidur": lambda: mix((0, chime("E5 C5 A4 E4", .22, 1.1, inst=lambda f, d: bilah(f, d, True)))),
}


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


def mesin():
    d = 2.0
    t = t_(d)
    x = sum(np.sin(2 * np.pi * 46 * h * t + h) / h ** .8 for h in range(1, 14)) * (1 + .3 * np.sin(2 * np.pi * 23 * t))
    return band(x + noise(d) * .5, 40, 700)


if __name__ == "__main__":
    out = sys.argv[1]
    for n, f in SFX.items():
        save(f"{out}/{n}.ogg", f(), 0.7, 3)
    for n in ("hujan", "sungai", "burung", "jangkrik", "mesin"):
        save(f"{out}/latar_{n}.ogg", globals()[n](), 0.6, 2)
    print(len(SFX), "efek, 5 latar")
