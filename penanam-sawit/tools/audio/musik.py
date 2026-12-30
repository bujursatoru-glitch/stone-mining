"""Delapan lagu. Tangga nadanya pentatonis, dengan sape', suling, saron, dan kendang."""
import sys
from synth import *

CH = {"C": "C3 E3 G3 C4", "G": "G2 D3 G3 B3", "Am": "A2 E3 A3 C4", "F": "F2 C3 F3 A3", "Dm": "D3 F3 A3 D4", "Em": "E2 B2 G3 B3", "D": "D3 F#3 A3 D4", "A": "A2 E3 A3 C#4",
      "Bm": "B2 F#3 B3 D4", "Bb": "A#2 D3 F3 A#3", "Gm": "G2 D3 G3 A#3"}


def root(c):
    return CH[c].split()[0]


def low(n):
    return n[:-1] + str(int(n[-1]) - 1) if int(n[-1]) > 2 or n[0] in "D" else n


def arp(s, chords, pat, vol=0.2, pan=-0.35, inst=petik, step=0.5, **kw):
    for i, c in enumerate(chords):
        ns = CH[c].split()
        for k, p in enumerate(pat):
            if p >= 0:
                s.put(inst(hz(ns[p]), step * 3 * s.b, **kw), i * 4 + k * step + rng.uniform(-.008, .008), vol * (1.15 if k % 4 == 0 else 0.85), pan, 0.2)


def bassline(s, chords, hits, vol=0.42):
    for i, c in enumerate(chords):
        for at, d in hits:
            s.put(bas(hz(low(root(c))), d * s.b), i * 4 + at, vol, 0, 0.03)


def desa():
    s = Lagu(96, 64)
    ch = "C C F C Am F G G F C Dm G Am F G C".split()
    arp(s, ch, [0, 2, 1, 3, 2, 1, 3, 2])
    bassline(s, ch, [(0, 1.6), (2, 1), (3.5, .5)])
    a = "E5 1 G5 .5 A5 .5 G5 1 E5 1 D5 .5 E5 .5 G5 1 C5 2 A4 1 C5 .5 D5 .5 C5 1 A4 1 G4 .5 A4 .5 C5 1 E5 2 E5 1 A5 .5 G5 .5 E5 1 D5 1 C5 .5 D5 .5 C5 .5 A4 .5 C5 2 D5 1 G5 .5 E5 .5 D5 1 B4 1 D5 3 r 1"
    s.tune(petik, a, 0, 0.42, 0.15, ring=2.2, bright=0.8, damp=0.998)
    s.tune(suling, "A5 1.5 G5 .5 A5 1 C6 1 G5 1.5 E5 .5 G5 2 F5 1 A5 .5 G5 .5 F5 1 D5 1 E5 .5 F5 .5 E5 .5 D5 .5 D5 2 E5 1 A5 .5 G5 .5 E5 1 C5 1 D5 .5 C5 .5 A4 1 C5 2 D5 1 E5 .5 G5 .5 A5 .5 G5 .5 D5 1 C5 3 r 1", 32, 0.2, 0.2, 0.45)
    s.tune(bilah, "C6 1 r 3 r 4 A5 1 r 3 r 4 E6 1 r 3 r 4 D6 1 r 3 r 4 " * 2, 0, 0.07, 0.5, 0.6, ring=2, soft=True)
    for i in range(64):
        s.put(kocok(), i + 0.5, 0.1, 0.45, 0.05)
        if i % 4 == 0: s.put(dut(up=False), i, 0.32, -0.1, 0.05)
        if i % 4 == 2: s.put(tak(), i, 0.09, 0.2, 0.12)
        if i % 8 == 7: s.put(dut(), i + 0.5, 0.2, -0.15, 0.05)
    return s.done()


def perkebunan():
    s = Lagu(84, 64)
    ch = "G D Em C G D C C Em Bm C G Am C D D".split()
    arp(s, ch, [0, -1, 2, 1, 3, -1, 2, 1], 0.19)
    bassline(s, ch, [(0, 2.2), (2.5, 1.2)], 0.36)
    for i, c in enumerate(ch):
        for n in CH[c].split()[1:]:
            s.put(pad(hz(n), 4.4 * s.b), i * 4, 0.05, rng.uniform(-.5, .5), 0.5)
    s.tune(suling, "D5 2 G5 1 A5 1 B5 1.5 A5 .5 F#5 2 G5 1 E5 1 B4 1 D5 1 E5 3 r 1 D5 2 G5 1 A5 1 B5 1 D6 1 A5 2 G5 1.5 E5 .5 G5 1 A5 1 E5 3 r 1", 0, 0.2, 0.15, 0.55)
    s.tune(petik, "B5 .5 G5 .5 E5 1 G5 1 B5 1 A5 .5 F#5 .5 D5 1 F#5 2 G5 .5 E5 .5 C5 1 E5 1 G5 1 D5 .5 E5 .5 G5 1 B4 2 C5 1 E5 1 A5 1 G5 1 E5 1 G5 .5 A5 .5 G5 2 A5 .5 B5 .5 A5 .5 G5 .5 E5 1 D5 1 A4 1 B4 1 D5 2", 32, 0.36, 0.2, ring=2.4, bright=0.75, damp=0.998)
    s.tune(bilah, ("r 3 D6 .5 B5 .5 " + "r 4 ") * 8, 0, 0.06, -0.5, 0.7, ring=3, soft=True)
    for i in range(128):
        s.put(kocok(), i * 0.5, 0.05 if i % 2 else 0.028, 0.4, 0.05)
    for i in range(0, 64, 4):
        s.put(dut(up=False), i, 0.22, 0, 0.05)
        s.put(kayu(hz("G5"), .2), i + 2.5, 0.05, -0.5, 0.4)
    return s.done(2.2)


def pasar():
    s = Lagu(122, 64)
    ch = "D G A D D G A D Bm G D A G A D D".split()
    for i, c in enumerate(ch):                       # cak-cuk keroncong pada ketukan lemah
        ns = CH[c].split()[1:]
        for k in range(8):
            if k % 2:
                for j, n in enumerate(ns):
                    s.put(petik(hz(n[:-1] + str(int(n[-1]) + 1)), 0.2, 0.9, 0.985), i * 4 + k * .5 + j * .02, 0.1, 0.4, 0.12)
    bassline(s, ch, [(0, .9), (1.5, .5), (2, .9), (3, .7)], 0.42)
    a = "F#5 .5 A5 .5 F#5 .5 E5 .5 D5 1 A4 1 B4 .5 D5 .5 E5 .5 D5 .5 B4 2 C#5 .5 E5 .5 A5 .5 G5 .5 E5 1 C#5 1 D5 .5 E5 .5 F#5 .5 A5 .5 D5 2 "
    s.tune(petik, a + a.replace("D5 2 ", "D6 2 "), 0, 0.38, -0.1, ring=1.8, bright=0.95, damp=0.997)
    s.tune(kayu, "B5 .5 r .5 F#5 .5 B5 .5 D6 1 B5 1 G5 .5 B5 .5 D6 .5 B5 .5 G5 2 A5 .5 F#5 .5 D5 .5 F#5 .5 A5 1 D6 1 C#6 .5 B5 .5 A5 .5 G5 .5 E5 2 G5 .5 B5 .5 D6 1 B5 1 G5 1 A5 .5 C#6 .5 E6 1 C#6 1 A5 1 D6 .5 A5 .5 F#5 .5 A5 .5 D6 1 F#6 1 D6 2 r 2", 32, 0.42, 0.1, 0.3, ring=1.6)
    s.tune(suling, "D5 2 F#5 2 G5 2 B5 2 A5 2 F#5 2 E5 3 r 1 B5 2 D6 2 C#6 2 A5 2 D6 4 r 4", 32, 0.1, 0.3, 0.4)
    for i in range(32):
        b = i * 2
        for at, x, v in [(0, dut(up=False), .34), (.75, tak(), .1), (1, tak(), .12), (1.5, dut(), .34), (1.75, tak(), .08)]:
            s.put(x, b + at, v, -0.1, 0.06)
        for k in range(4):
            s.put(kocok(0.05, 80), b + k * .5, 0.09 if k % 2 else 0.05, 0.5, 0.04)
    return s.done(1.1)


def malam():
    s = Lagu(63, 48)
    ch = "Am Am F C Dm Am Em Em F C Dm Am".split()
    for i, c in enumerate(ch):
        for j, n in enumerate(CH[c].split()):
            s.put(pad(hz(n), 4.8 * s.b, 4), i * 4, 0.13, (j - 1.5) * 0.35, 0.6)
        s.put(bas(hz(low(root(c))), 3.4 * s.b), i * 4, 0.22, 0, 0.1)
    s.tune(bilah, "A5 1 r .5 E5 .5 G5 2 r 1 C6 1 B5 1 G5 1 A5 1.5 F5 .5 C5 2 r 1 E5 1 G5 2 F5 1 A5 1 D6 2 C6 1 A5 1 E5 2 r 1 G5 1 B5 2 E5 3 r 1 C6 1 A5 1 F5 2 G5 1 E5 1 C5 2 D5 1 F5 1 A5 1 G5 1 E5 3 r 1", 0, 0.2, 0.15, 0.7, ring=3.2, soft=True)
    s.tune(suling, "r 16 A4 2 C5 1 D5 1 E5 4 G5 2 E5 1 D5 1 B4 4 r 16", 0, 0.1, -0.25, 0.8, breath=0.2)
    for i in range(0, 48, 8):
        s.put(gong(5, 65), i, 0.1, 0, 0.5)
    return s.done(3.4)


def event():
    s = Lagu(132, 64)
    ch = "C C G G Am Am F G C C G G F G C C".split()
    bassline(s, ch, [(0, .9), (1, .5), (2, .9), (3, .5), (3.5, .5)], 0.4)
    arp(s, ch, [3, 1, 2, 3, 1, 2, 3, 2], 0.12, 0.45, kayu)
    a = "C6 .5 C6 .5 G5 .5 A5 .5 C6 1 E6 1 D6 .5 C6 .5 A5 .5 C6 .5 G5 2 B5 .5 B5 .5 G5 .5 B5 .5 D6 1 G6 1 E6 .5 D6 .5 B5 .5 A5 .5 G5 2 A5 .5 C6 .5 E6 .5 C6 .5 A5 1 E5 1 G5 .5 A5 .5 C6 .5 D6 .5 E6 2 F5 .5 A5 .5 C6 1 A5 .5 C6 .5 D6 1 D6 .5 E6 .5 D6 .5 C6 .5 B5 1 G5 1 "
    s.tune(bilah, a, 0, 0.2, -0.15, 0.3, ring=2)
    s.tune(bilah, a[: a.index("A5 .5 C6 .5 E6")] + "F5 .5 A5 .5 C6 .5 F6 .5 E6 1 C6 1 D6 .5 E6 .5 G6 .5 E6 .5 D6 2 C6 1 G5 .5 C6 .5 E6 1 G6 1 C6 1 C6 .5 C6 .5 C6 1 r 1", 32, 0.2, -0.15, 0.3, ring=2)
    s.tune(suling, "E5 2 G5 2 E5 3 r 1 D5 2 G5 2 D5 3 r 1 F5 2 A5 2 G5 2 B5 2 C6 4 G5 2 r 2", 32, 0.15, 0.3, 0.35)
    for i in range(64):
        s.put(dut(.24, False), i, 0.4 if i % 2 == 0 else 0.24, 0, 0.05)
        s.put(kocok(), i + .5, 0.12, 0.4, 0.05)
        if i % 2: s.put(tak(), i, 0.2, 0.1, 0.12)
        if i % 4 == 3:
            for k in (.25, .5, .75): s.put(tak(), i + k, 0.11, -0.3, 0.1)
    for i in (0, 32): s.put(gong(4, 98), i, 0.24, 0, 0.3)
    return s.done(1.4)


def penghargaan():
    s = Lagu(88, 48)
    ch = "F C Dm Bb F C Bb C Dm Bb C F".split()
    for i, c in enumerate(ch):
        for j, n in enumerate(CH[c].split()):
            s.put(pad(hz(n), 4.5 * s.b, 6), i * 4, 0.12, (j - 1.5) * 0.4, 0.45)
        s.put(bas(hz(low(root(c))), 3 * s.b), i * 4, 0.34, 0, 0.1)
        s.put(dut(.6, False), i * 4, 0.35, 0, 0.35)
        s.put(dut(.4, False), i * 4 + 3, 0.18, 0, 0.35)
        s.put(dut(.4, False), i * 4 + 3.5, 0.24, 0, 0.35)
    s.tune(tiup, "C5 1.5 C5 .5 F5 2 E5 1 D5 1 C5 2 D5 1.5 E5 .5 F5 1 A5 1 A#5 1 A5 1 F5 2 C5 1.5 C5 .5 A5 2 G5 1 F5 1 E5 2 D5 1 F5 1 A#5 1 A5 1 G5 3 r 1 A5 1.5 G5 .5 F5 2 D5 1 F5 1 A#5 2 A5 1 G5 1 E5 1 G5 1 F5 3 r 1", 0, 0.2, 0, 0.45)
    s.tune(bilah, "F6 .5 C6 .5 A5 .5 C6 .5 F6 1 r 1 E6 .5 C6 .5 G5 .5 C6 .5 E6 1 r 1 D6 .5 A5 .5 F5 .5 A5 .5 D6 1 r 1 D6 .5 A#5 .5 F5 .5 A#5 .5 D6 1 r 1 " * 3, 0, 0.09, 0.4, 0.5, ring=2.4)
    for i in (0, 16, 32): s.put(gong(5, 87), i, 0.26, 0, 0.4)
    return s.done(2.6)


def sungai():
    """Menyusuri sungai: sape' mengalir tanpa putus, suling menyahut dari seberang."""
    s = Lagu(76, 64)
    ch = "Am F C G Am F C G Dm Am F C Dm Em F G".split()
    for i, c in enumerate(ch):
        ns = CH[c].split()
        for k, p in enumerate([0, 1, 2, 3, 2, 3, 1, 2]):
            s.put(petik(hz(ns[p]), 1.9 * s.b, 0.6, 0.997), i * 4 + k * .5 + rng.uniform(-.01, .01), 0.2 if k % 4 == 0 else 0.13, -0.3 + .08 * p, 0.35)
        for n in ns[1:]: s.put(pad(hz(n), 4.6 * s.b), i * 4, 0.045, rng.uniform(-.6, .6), 0.6)
    bassline(s, ch, [(0, 3.0)], 0.3)
    s.tune(petik, "r 4 E5 1.5 D5 .5 C5 1 A4 1 C5 2 E5 1 G5 1 D5 3 r 1 E5 1 A5 1 G5 .5 E5 .5 C5 1 D5 2 E5 1 C5 1 A4 1 C5 1 D5 2 E5 1 D5 .5 C5 .5 D5 2", 0, 0.34, 0.2, 0.3, ring=2.6, bright=0.75, damp=0.998)
    s.tune(suling, "A5 3 G5 .5 A5 .5 E5 3 r 1 F5 1.5 A5 .5 G5 1 F5 1 E5 2 G5 1 E5 1 D5 1.5 F5 .5 A5 1 F5 1 G5 2 E5 1 D5 1 C5 2 A4 1 C5 1 D5 3 r 1", 32, 0.17, 0.3, 0.7)
    s.tune(bilah, "E6 1 r 3 r 2 C6 1 r 1 G6 1 r 3 r 2 D6 1 r 1 " * 4, 0, 0.05, 0.55, 0.8, ring=3, soft=True)
    for i in range(0, 64, 2): s.put(kocok(.09, 38), i + 1, 0.05, 0.4, 0.15)
    return s.done(2.6)


def hutan():
    """Hutan lindung: jarang, lapang, dan pelan. Kayu berongga dan suling rendah."""
    s = Lagu(60, 48)
    ch = "Am Em F C Dm Am F Em Am C F G".split()
    for i, c in enumerate(ch):
        for n in CH[c].split(): s.put(pad(hz(n), 4.9 * s.b, 4), i * 4, 0.06, rng.uniform(-.7, .7), 0.7)
        ns = CH[c].split()
        for k, p in ((0, 0), (1.5, 2), (2.5, 3)): s.put(petik(hz(ns[p]), 3.4 * s.b, 0.42, 0.998), i * 4 + k + rng.uniform(-.02, .02), 0.17, -0.2 + .15 * p, 0.55)
    s.tune(suling, "r 4 E5 3 G5 1 A5 3 r 1 G5 1.5 E5 .5 D5 2 F5 3 E5 1 C5 3 r 1 A4 2 C5 1 E5 1 D5 3 r 1 E5 2 A5 2 G5 3 E5 1 F5 2 E5 1 D5 1 B4 3 r 1", 0, 0.15, 0.15, 0.85)
    s.tune(bilah, "r 2 A5 .5 E6 .5 r 1 r 3 C6 1 r 4 r 1 G5 .5 D6 .5 r 2 " * 3, 0, 0.055, -0.45, 0.9, ring=4, soft=True)
    for i in range(0, 48, 8):
        for k, f in ((0, "A3"), (.75, "E4"), (1.5, "A3"), (5, "C4")): s.put(kayu(hz(f), .3), i + k, 0.1, 0.45, 0.6)
    s.put(gong(6, 65), 0, 0.12, 0, 0.7)
    return s.done(3.2)


def kafe():
    """Kafe: gitar petik santai, ketukan malas, akor yang hangat."""
    s = Lagu(74, 48)
    ch = "F Em Dm C F G Em Am Dm G C C".split()
    for i, c in enumerate(ch):
        ns = CH[c].split()
        for n in ns[1:]: s.put(pad(hz(n), 4.4 * s.b, 3), i * 4, 0.05, rng.uniform(-.5, .5), 0.5)
        for k, p, v in ((0, 0, .2), (.75, 2, .13), (1.5, 3, .15), (2.5, 1, .13), (3.25, 3, .12)): s.put(petik(hz(ns[p]), 2.2 * s.b, 0.45, 0.997), i * 4 + k + rng.uniform(-.012, .012), v, -0.25, 0.25)
    bassline(s, ch, [(0, 1.7), (2.5, 1.0)], 0.36)
    s.tune(petik, "A4 1 C5 .5 E5 .5 G5 1.5 E5 .5 D5 1 B4 1 G4 2 F4 .5 A4 .5 D5 1 C5 1 A4 1 G4 3 r 1 C5 .5 D5 .5 A5 1 G5 1 E5 1 D5 1.5 B4 .5 G4 2 E5 1 D5 .5 B4 .5 G4 1 B4 1 C5 3 r 1 D5 .5 E5 .5 F5 1 A5 1 F5 1 D5 1 G5 1 E5 .5 D5 .5 B4 1 C5 3 r 1 E5 .5 G5 .5 C5 2 r 1", 0, 0.32, 0.2, 0.3, ring=2.4, bright=0.55, damp=0.997, swing=.09)
    s.tune(bilah, "r 6 E6 .5 G6 .5 r 1 r 6 C6 1 r 1 " * 3, 0, 0.05, 0.5, 0.7, ring=3, soft=True)
    for i in range(48):
        s.put(kocok(.06, 60), i + .59, 0.055, 0.4, 0.1)
        if i % 4 == 0: s.put(dut(up=False), i, 0.3, -0.05, 0.05)
        if i % 4 == 2: s.put(tak() * .8, i + .02, 0.1, 0.15, 0.3)
    return s.done(1.9)


def senja():
    """Matahari turun: suling panjang di atas akor hangat, sape' satu-satu."""
    s = Lagu(66, 48)
    ch = "C G Am F C Em F G Am Em F C".split()
    for i, c in enumerate(ch):
        ns = CH[c].split()
        for n in ns: s.put(pad(hz(n), 4.8 * s.b, 4), i * 4, 0.062, rng.uniform(-.6, .6), 0.65)
        for k, p in ((0, 0), (1, 2), (2, 3), (3, 2)): s.put(petik(hz(ns[p]), 3 * s.b, 0.5, 0.998), i * 4 + k + rng.uniform(-.015, .015), 0.15, -0.25 + .1 * p, 0.45)
    bassline(s, ch, [(0, 3.4)], 0.28)
    s.tune(suling, "G5 2 E5 1 G5 1 D5 3 r 1 C5 1 D5 1 E5 1.5 C5 .5 A4 3 r 1 G5 2 C6 1 G5 1 E5 1.5 D5 .5 B4 2 C5 1 A4 1 C5 1 F5 1 D5 3 r 1 E5 2 A5 1 G5 1 E5 2 B4 2 A4 1 C5 1 F5 1 E5 1 C5 3 r 1", 0, 0.18, 0.15, 0.75)
    s.tune(bilah, "r 3 G6 1 r 4 r 3 E6 1 r 2 C6 1 r 1 " * 3, 0, 0.05, 0.5, 0.85, ring=4, soft=True)
    for i in range(0, 48, 4): s.put(kocok(.1, 34), i + 2, 0.04, 0.4, 0.25)
    return s.done(2.8)


if __name__ == "__main__":
    out, which = sys.argv[1], sys.argv[2:]
    for n in which or ["desa", "perkebunan", "pasar", "malam", "event", "penghargaan", "sungai", "hutan", "kafe", "senja"]:
        save(f"{out}/musik_{n}.ogg", globals()[n](), loud=0.13 if n not in ("malam", "hutan", "senja", "kafe") else 0.1, peak=0.89)
        print(n)
