"""Musik LAST GREEN. Tema utama 'tunas': D-F-A-G. Lapisan eksplorasi dan combat panjangnya sama agar bisa ditumpuk."""
from synth import *

CH = {"Dm9": ["D2", "A2", "F3", "C4", "E4"], "Bbmaj7": ["Bb1", "F2", "D3", "A3", "D4"], "Fmaj7": ["F2", "C3", "A3", "E4", "G4"], "Cadd9": ["C2", "G2", "E3", "D4", "G4"], "Gm9": ["G2", "D3", "Bb3", "F4", "A4"], "Dm/F": ["F2", "D3", "A3", "D4", "F4"], "A7sus": ["A1", "E2", "D3", "G3", "E4"], "A7": ["A1", "E2", "C#3", "G3", "E4"],
      "F": ["F2", "C3", "F3", "A3", "C4"], "C/E": ["E2", "C3", "G3", "C4", "E4"], "Dm7": ["D2", "A2", "F3", "A3", "C4"], "Bb": ["Bb1", "F2", "D3", "F3", "Bb3"], "Gm7": ["G2", "D3", "F3", "Bb3", "D4"], "C": ["C2", "G2", "E3", "G3", "C4"], "Bbm6": ["Bb1", "F2", "Db3", "G3", "Bb3"]}


def mel(m, ins, notes, b, t0=0, **kw):
    """notes: 'nada:ketuk' dipisah spasi; '-' jeda."""
    v = kw.pop("v", .7); t = t0
    for q in notes.split():
        n, d = q.split(":"); d = float(d) * b
        if n != "-": m.add(ins(hz(n), d, v * rng.uniform(.88, 1.04)), t + rng.uniform(0, .012), **kw)
        t += d
    return t


def eksplorasi():
    b = 60 / 72; m = Mix(64 * b); seq = ["Dm9", "Bbmaj7", "Fmaj7", "Cadd9", "Gm9", "Dm/F", "Bbmaj7", "A7sus"]
    for i, c in enumerate(seq):
        t = i * 8 * b; n = CH[c]
        for k, q in enumerate(n): m.add(pad(hz(q), 8 * b, .34 if k else .5, 760), t, (k - 2) * .35, .5)
        for k, j in enumerate([1, 3, 2, 4, 3, 2, 4, 1]):
            if (i * 8 + k) % 5 != 3: m.add(kalimba(hz(n[j]) * 2, b, .26), t + k * b + .5 * b * (k % 2), .5 if k % 2 else -.45, .75)
        m.add(piano(hz(n[0]), 6 * b, .55), t, -.1, .45); m.add(piano(hz(n[2]), 5 * b, .30), t + .02, 0, .45)
    mel(m, piano, "-:2 D5:1 F5:1 A5:3 G5:1 F5:2 D5:4 -:2 -:1 C5:1 E5:1 G5:1 A5:2 G5:2 E5:4 D5:4 -:2 D5:1 F5:1 A5:2 Bb5:1 A5:1 F5:3 G5:1 A5:4 -:2 F5:1 E5:1 D5:4 -:2 E5:1 D5:1 E5:4 -:4", b, v=.52, pan=.12, send=.7); return m.out(3.4, .85)


def tempur():
    """Lapisan combat; dimainkan di atas eksplorasi."""
    b = 60 / 72; h = b / 2; m = Mix(64 * b); seq = ["Dm9", "Bbmaj7", "Fmaj7", "Cadd9", "Gm9", "Dm/F", "Bbmaj7", "A7"]
    for bar in range(32):  # hitungan ganda: 144 BPM
        t = bar * 4 * h; c = CH[seq[bar // 4]]
        for s, v in ((0, 1), (1.5, .7), (2, .85), (3.25, .5)): m.add(kick(v), t + s * h, 0, .06)
        for s in (1, 3): m.add(snare(.62), t + s * h, .06, .25)
        for s in range(8): m.add(hat(.16 if s % 2 else .24, s == 7 and bar % 2), t + s * h / 2, .3, .08)
        r = hz(c[0]); r = r * 2 if r < 50 else r
        for s, k in enumerate([1, 1, 2, 1, 1, 2, 1.4983, 2]): m.add(bass(r * k, h * .42, .75), t + s * h / 2, 0, .06)
        if bar % 4 == 3: [m.add(tom(f, .7), t + (2 + k * .5) * h, p, .3) for k, (f, p) in enumerate(((150, -.4), (120, 0), (92, .4), (78, .2)))]
        if bar % 2 == 0: m.add(metal(.34, 260), t + 1.5 * h, -.5, .5)
        for s in (0, .75, 1.5, 2.5, 3.25): m.add(strings(hz(c[2]) * 2, h * .3, .32), t + s * h, -.35, .35); m.add(strings(hz(c[3]), h * .3, .32), t + s * h, .35, .35)
    return m.out(1.5, .5, drive=.95)


def judul():
    b = 60 / 66; m = Mix(64 * b); seq = ["Dm9", "Bbmaj7", "F", "C/E", "Gm7", "Dm/F", "Bb", "A7", "Dm9", "Bbmaj7", "F", "C", "Bb", "Bbm6", "F", "F"]
    for i, c in enumerate(seq):
        t = i * 4 * b; n = CH[c]
        for k, q in enumerate(n): m.add(pad(hz(q), 4 * b, .42, 900 + i * 50), t, (k - 2) * .35, .5)
        for k, j in enumerate([0, 2, 3, 4, 3, 2, 4, 3]): m.add(piano(hz(n[j]), b * .9, .30 + .08 * (k == 0)), t + k * b / 2, -.25 + .06 * k, .4)
        if i >= 8: m.add(choir(hz(n[3]) * 2, 4 * b, .55), t, .2, .8); m.add(choir(hz(n[2]) * 2, 4 * b, .5), t, -.3, .8)
    p = "D5:1 F5:1 A5:1.5 G5:.5 F5:2 D5:2 C5:1 F5:1 A5:1.5 C6:.5 G5:4 "; q = "Bb5:1 A5:1 G5:1 F5:1 A5:1.5 F5:.5 D5:2 "
    e = mel(m, piano, p + q + "D5:1 F5:1 Bb5:1 D6:1 C#6:2 A5:2", b, v=.72, send=.6, pan=.1); mel(m, strings, p + "Bb5:1 A5:1 G5:1 F5:1 G5:1.5 F5:.5 Db5:2 F5:4 C5:2 A4:2", b, e, v=.34, send=.8, pan=-.1); mel(m, piano, "D6:1 F6:1 A6:1.5 G6:.5 F6:2 D6:2 C6:1 F6:1 A6:1.5 G6:.5 G6:4 -:8 C6:4", b, e, v=.34, send=.8, pan=.3); return m.out(3.6, .8)


def cerita():
    b = 60 / 63; m = Mix(48 * b); seq = ["F", "C/E", "Dm7", "Bb", "Gm7", "Bbm6", "F", "C", "Dm7", "Bb", "Gm7", "C"]
    for i, c in enumerate(seq):
        t = i * 4 * b; n = CH[c]
        for k, j in enumerate([0, 2, 4, 3]): m.add(piano(hz(n[j]), b * 1.6, .36), t + k * b, -.2 + .12 * k, .5)
        for q in n[1:4]: m.add(pad(hz(q), 4 * b, .22, 600), t, 0, .6)
    mel(m, piano, "-:2 C5:1 D5:1 E5:3 G5:1 F5:2 A5:1 G5:1 F5:4 -:1 D5:1 F5:1 A5:1 G5:3 F5:1 F5:2 C5:2 E5:4 -:1 D5:1 F5:1 C6:1 Bb5:2 A5:1 G5:1 A5:2 G5:1 F5:1 G5:4", b, v=.48, send=.75, pan=.1); return m.out(3.2, .8)


def rumah():
    b = 60 / 84; m = Mix(64 * b); seq = ["F", "C/E", "Dm7", "Bb", "F", "C/E", "Gm7", "C", "Dm7", "Bb", "F", "C", "Bb", "C/E", "F", "F"]
    for i, c in enumerate(seq):
        t = i * 4 * b; n = CH[c]
        for s, j, v in ((0, 0, .7), (.5, 2, .4), (1, 3, .45), (1.5, 4, .4), (2, 1, .5), (2.5, 3, .4), (3, 2, .45), (3.5, 4, .38)): m.add(pluck(hz(n[j]), b * .8, v * .8), t + s * b + rng.uniform(0, .012), -.3 + .1 * j, .3)
        for q in n[2:]: m.add(pad(hz(q), 4 * b, .16, 700), t, .2, .5)
        for s in (1, 3): m.add(filt(noise(.09), 2500, 7000) * np.exp(-tt(.09) * 40) * .16, t + s * b, .4, .3)
    mel(m, kalimba, "-:4 C5:1 E5:1 G5:2 A5:1.5 G5:.5 F5:2 D5:4 -:2 C5:1 F5:1 G5:1 E5:1 C5:2 D5:1 F5:1 A5:1 Bb5:1 G5:4 F5:1 A5:1 C6:2 Bb5:1 A5:1 F5:2 A5:1.5 G5:.5 F5:1 C5:1 E5:4 D5:1 F5:1 Bb5:2 G5:1 E5:1 C5:2 F5:4", b, v=.62, send=.5, pan=.15); return m.out(2.0, .55)


def bos():
    b = 60 / 138; m = Mix(128 * b); A = {"Cm": (36, [48, 51, 55, 60]), "Ab": (32, [48, 51, 56, 60]), "Fm": (29, [48, 53, 56, 60]), "G": (31, [47, 50, 55, 59]), "Bb": (34, [46, 50, 53, 58]), "Eb": (39, [46, 51, 55, 58])}
    seq = ["Cm", "Cm", "Ab", "G"] * 2 + ["Cm", "Eb", "Bb", "Fm", "Ab", "Ab", "G", "G"] + ["Cm", "Cm", "Ab", "Bb", "Cm", "Fm", "G", "G"] + ["Ab", "Bb", "Cm", "Eb", "Ab", "Fm", "G", "G"]
    for i, c in enumerate(seq):
        t = i * 4 * b; r, n = A[c]; big = i >= 8
        for s, v in ((0, 1), (.75, .6), (1.5, .8), (2, .9), (2.75, .6), (3.5, .7)): m.add(kick(v), t + s * b, 0, .06)
        for s in (1, 3): m.add(snare(.75), t + s * b, 0, .3)
        for s in range(8): m.add(hat(.24 if s % 2 == 0 else .15), t + s * b / 2, .35, .1)
        for s, o in enumerate([0, 0, 12, 0, 0, 12, 0, 10, 0, 0, 12, 0, 7, 12, 10, 7]): m.add(bass(hz(r + o + (12 if r < 33 else 0)), b * .22, .72), t + s * b / 4, 0, .05)
        for s in range(16):
            if s % 4 != 3 or big: m.add(strings(hz(n[[0, 2, 1, 3][s % 4]] + 12), b * .17, .34), t + s * b / 4, -.4 if s % 2 else .4, .3)
        if i % 4 == 3: [m.add(tom(f, .8), t + (2 + k * .25) * b, p, .35) for k, (f, p) in enumerate(((170, -.5), (150, -.3), (130, -.1), (112, .1), (96, .3), (84, .4), (74, .3), (66, .1)))]
        if i % 8 == 0: m.add(metal(.8, 180, 1.6), t, 0, .7)
        if i >= 16: [m.add(choir(hz(q + 12), 4 * b, .5), t, (k - 1) * .4, .6) for k, q in enumerate(n[1:])]
    mel(m, brass, "C4:3 G4:1 Eb4:3 D4:1 C4:3 Ab3:1 B3:4 C4:3 G4:1 Bb4:2 G4:2 Ab4:3 F4:1 G4:4", b, v=.55, send=.4)
    l = "G4:1.5 C5:1.5 D5:1 Eb5:3 D5:1 D5:1.5 Bb4:1.5 F4:1 Ab4:4 C5:1.5 Eb5:1.5 C5:1 Ab4:3 C5:1 B4:4 D5:4 "; e = mel(m, brass, l, b, 32 * b, v=.62, send=.4); e = mel(m, strings, "C5:.5 D5:.5 Eb5:1 G5:2 Eb5:.5 D5:.5 C5:1 G4:2 Ab4:1 C5:1 Eb5:2 D5:1 F5:1 Bb5:2 G5:3 Eb5:1 F5:2 Ab5:2 G5:4 D5:4", b, e, v=.5, send=.45, pan=.1); mel(m, brass, "Eb5:3 C5:1 D5:3 F5:1 Eb5:2 G5:2 G5:3 Bb5:1 Ab5:2 Eb5:2 F5:2 C5:2 D5:4 B4:2 G4:2", b, e, v=.66, send=.45); return m.out(1.7, .5, drive=1.0)


SEQ = ["Dm9", "Bbmaj7", "Fmaj7", "Cadd9", "Gm9", "Dm/F", "Bbmaj7", "A7sus"]  # sama dengan eksplorasi, supaya lapisan tempur selalu cocok


def metro():
    """Bawah tanah: dengung, tetes piano jauh, denting rel."""
    b = 60 / 72; m = Mix(64 * b)
    for i, c in enumerate(SEQ):
        t = i * 8 * b; n = CH[c]; m.add(bass(hz(n[0]), 7 * b, .5), t, 0, .2)
        for k, q in enumerate(n[1:4]): m.add(pad(hz(q), 8 * b, .30, 420), t, (k - 1) * .5, .8)
        m.add(choir(hz(n[2]), 8 * b, .26), t, .3, .9)
        for k, (s, j) in enumerate(((0, 4), (3, 2), (5.5, 3))): m.add(piano(hz(n[j]) * (2 if k == 0 else 1), 4 * b, .32), t + s * b, (-.5, .4, 0)[k], .95)
        for s in (2, 6.5): m.add(metal(.13, 520 + 90 * (i % 3), 1.2), t + s * b, .6 if s == 2 else -.6, .95)
    mel(m, piano, "-:8 A4:3 G4:1 F4:4 -:8 E4:2 G4:2 D4:4 -:8 F4:3 E4:1 D4:4 -:4 C#4:4 D4:8", b, v=.40, send=.9); return m.out(3.4, .95)


def taman():
    """Kebun di atas beton: petikan hangat, tetapi nadanya tidak pernah benar-benar tenang."""
    b = 60 / 72; m = Mix(64 * b)
    for i, c in enumerate(SEQ):
        t = i * 8 * b; n = CH[c]
        for k, q in enumerate(n[1:]): m.add(pad(hz(q), 8 * b, .24, 900), t, (k - 2) * .35, .6)
        for k in range(16):
            j = [0, 2, 3, 4, 3, 2, 4, 3, 1, 3, 4, 2, 4, 3, 2, 3][k]
            if (i + k) % 7 != 6: m.add(pluck(hz(n[j]) * (2 if j else 1), b, .34 if k % 4 else .5), t + k * b / 2, -.4 + .055 * k, .4)
        m.add(kalimba(hz(n[4]) * 2, 2 * b, .24), t + 3.5 * b, .5, .8)
    mel(m, strings, "-:4 A4:2 D5:2 F5:4 E5:4 -:2 C5:2 A4:4 -:4 G4:4 Bb4:4 A4:4 -:2 D5:2 F5:4 E5:4 D5:4 C#5:8", b, v=.26, send=.8); return m.out(3.0, .8)


def helix():
    """Jantung HELIX: denyut mesin, arpeggio dingin, suara manusia yang tertinggal di dalamnya."""
    b = 60 / 72; m = Mix(64 * b)
    for i, c in enumerate(SEQ):
        t = i * 8 * b; n = CH[c]
        for s in range(8): m.add(bass(hz(n[0]) * (2 if s % 4 == 3 else 1), b * .5, .5), t + s * b, 0, .1); m.add(hat(.10, False), t + (s + .5) * b, .4, .3)
        for s in range(32): m.add(kalimba(hz(n[[1, 3, 4, 2, 4, 3][s % 6]]) * 2, b * .3, .15 + .06 * (s % 8 == 0)), t + s * b / 4, -.6 if s % 2 else .6, .5)
        for k, q in enumerate(n[2:]): m.add(strings(hz(q), 8 * b, .20), t, (k - 1) * .5, .7)
        m.add(choir(hz(n[3]) * 2, 8 * b, .22), t, 0, .95)
        if i % 2: m.add(metal(.24, 210, 1.8), t, 0, .8)
    return m.out(2.6, .7)


def bos_mutan():
    """Bos mutan: tabuhan 6/8 berat, senar rendah, paduan suara."""
    b = 60 / 104; m = Mix(96 * b); A = {"Dm": (38, [50, 53, 57, 62]), "Bb": (34, [50, 53, 58, 62]), "Gm": (31, [50, 55, 58, 62]), "A": (33, [49, 52, 57, 61]), "Eb": (39, [51, 55, 58, 63]), "F": (29, [48, 53, 57, 60])}
    for i, c in enumerate(["Dm", "Dm", "Bb", "A", "Dm", "Gm", "Eb", "A"] * 2 + ["Gm", "Dm", "Eb", "Bb", "Gm", "F", "Eb", "A"]):
        t = i * 4 * b; r, n = A[c]; th = b * 4 / 12
        for s, f, v in ((0, 74, 1), (3, 96, .6), (4, 96, .5), (6, 74, .9), (8, 110, .5), (9, 96, .7), (11, 130, .5)): m.add(tom(f, v), t + s * th, (-.2, .3)[s % 2], .3)
        for s in (0, 6): m.add(kick(.95), t + s * th, 0, .08)
        if i >= 4: [m.add(snare(.5), t + s * th, 0, .4) for s in (3, 9)]
        for s in range(12):
            if s % 3 != 1 or i >= 8: m.add(strings(hz(n[(0, 1, 0, 2, 1, 0, 0, 2, 1, 3, 2, 1)[s]]), th * .8, .40), t + s * th, -.35 if s % 2 else .35, .3)
        m.add(bass(hz(r + (12 if r < 33 else 0)), 4 * b, .75), t, 0, .05)
        if i >= 8: [m.add(choir(hz(q + 12), 4 * b, .46), t, (k - 1) * .5, .7) for k, q in enumerate(n[1:])]
        if i % 8 == 7: m.add(metal(.6, 150, 1.6), t + 2 * b, 0, .8)
    e = mel(m, brass, "D4:3 F4:1 E4:2 C#4:2 D4:3 A4:1 Bb4:2 A4:2 F4:3 G4:1 A4:4 Bb4:2 G4:2 E4:2 C#4:2 ", b, v=.55, send=.4); mel(m, brass, "D5:3 C5:1 Bb4:4 A4:3 G4:1 Bb4:2 A4:2 D5:3 Eb5:1 D5:2 Bb4:2 G4:2 Bb4:2 C#5:2 E5:2 G5:3 F5:1 D5:4 Eb5:3 D5:1 Bb4:4 D5:4 C5:4 Bb4:4 A4:4", b, e, v=.5, send=.5); return m.out(2.0, .6, drive=.95)


def avatar():
    """HELIX AVATAR: tema utama 'tunas' dalam minor yang dipercepat; lagu yang sama dengan suara Ibu."""
    b = 60 / 126; m = Mix(128 * b); seq = ["Dm7", "Bb", "Gm7", "A7", "Dm7", "C", "Bbm6", "A7"] * 2 + ["Bb", "C", "Dm7", "F", "Gm7", "Bb", "A7sus", "A7"] + ["Dm7", "Bb", "F", "C", "Gm7", "Dm/F", "Bb", "A7"]
    for i, c in enumerate(seq):
        t = i * 4 * b; n = CH[c]; soft = 16 <= i < 20
        if not soft:
            for s, v in ((0, 1), (1, .5), (1.75, .5), (2, .9), (3, .5), (3.5, .6)): m.add(kick(v), t + s * b, 0, .06)
            for s in (1, 3): m.add(snare(.65), t + s * b, 0, .3)
            for s in range(8): m.add(hat(.2 if s % 2 == 0 else .13), t + s * b / 2, .35, .1)
            for s in range(8): m.add(bass(max(hz(n[0]), 50) if hz(n[0]) > 50 else hz(n[0]) * 2, b * .42, .66), t + s * b / 2, 0, .05)
        for s in range(16): m.add(strings(hz(n[[1, 3, 2, 4][s % 4]]) * 2, b * .2, .26), t + s * b / 4, -.45 if s % 2 else .45, .35)
        for k, q in enumerate(n[2:]): m.add(choir(hz(q) * 2, 4 * b, .40 if i >= 8 else .24), t, (k - 1) * .5, .75)
        if i % 4 == 3 and not soft: [m.add(tom(f, .7), t + (3 + k * .25) * b, p, .3) for k, (f, p) in enumerate(((150, -.4), (120, 0), (92, .3), (76, .4)))]
        if i % 8 == 0: m.add(metal(.7, 170, 1.8), t, 0, .8)
    tm = "D5:2 F5:2 A5:3 G5:1 F5:4 D5:4 "; e = mel(m, brass, tm + "Bb4:2 D5:2 F5:3 E5:1 E5:4 C#5:4 ", b, v=.45, send=.5); e = mel(m, brass, tm + "C5:2 F5:2 Db5:3 F5:1 E5:8 ", b, e, v=.5, send=.5)
    e = mel(m, piano, "D5:2 F5:2 A5:3 G5:1 F5:4 D5:4 -:16 ", b, e, v=.6, send=.8); mel(m, strings, "D5:2 F5:2 A5:3 G5:1 F5:4 G5:4 Bb5:3 A5:1 F5:4 D5:4 C#5:4", b, e, v=.5, send=.6); return m.out(2.2, .6, drive=.95)


def duka():
    """Kursi kosong: piano sendirian, lalu cello yang datang terlambat."""
    b = 60 / 54; m = Mix(40 * b); seq = ["Dm7", "Bb", "F", "C/E", "Gm7", "Dm/F", "Bbm6", "F", "Bb", "C"]
    for i, c in enumerate(seq):
        t = i * 4 * b; n = CH[c]; m.add(piano(hz(n[0]), 4 * b, .40), t, -.1, .7); m.add(piano(hz(n[2]), 3 * b, .26), t + b, .1, .7); m.add(piano(hz(n[3]), 3 * b, .22), t + 2 * b, .1, .7)
        if i >= 4: [m.add(strings(hz(q), 4 * b, .16), t, (k - 1) * .4, .8) for k, q in enumerate(n[1:4])]
    mel(m, piano, "D5:1 F5:1 A5:2 G5:1.5 F5:.5 D5:2 -:1 C5:1 F5:2 E5:1 D5:1 C5:2 -:1 Bb4:1 D5:1 G5:1 F5:3 E5:1 F5:2 Db5:2 C5:4 D5:2 F5:2 E5:4", b, v=.55, send=.8); mel(m, strings, "D4:4 C4:4 F4:4 C4:4 D4:4 G4:4", b, 16 * b, v=.30, send=.8, pan=-.2); return m.out(3.8, .95)


def akhir():
    """Sisa Cahaya: tema 'tunas' dalam mayor, dengan melodi yang tidak pernah selesai."""
    b = 60 / 63; m = Mix(80 * b); seq = ["F", "C/E", "Dm7", "Bb", "F", "C/E", "Bb", "C"] + ["Dm7", "Bb", "F", "C", "Gm7", "Bbm6", "F", "C"] + ["Bb", "Bbm6", "F", "F"]
    for i, c in enumerate(seq):
        t = i * 4 * b; n = CH[c]
        for k, j in enumerate([0, 2, 3, 4, 3, 2, 4, 3]): m.add(piano(hz(n[j]), b, .28 + .08 * (k == 0)), t + k * b / 2, -.25 + .06 * k, .5)
        for k, q in enumerate(n[1:]): m.add(pad(hz(q), 4 * b, .22 + .08 * (i >= 8), 700 + 30 * i), t, (k - 1.5) * .4, .6)
        if 8 <= i < 18: [m.add(choir(hz(q) * 2, 4 * b, .34), t, (k - .5) * .7, .85) for k, q in enumerate(n[2:4])]
    p = "C5:1 F5:1 A5:1.5 G5:.5 F5:2 E5:2 D5:1 F5:1 A5:1.5 C6:.5 Bb5:4 "; e = mel(m, piano, p + "C5:1 F5:1 A5:2 G5:2 E5:2 F5:3 D5:1 E5:4 ", b, v=.58, send=.7); e = mel(m, strings, "D5:1 F5:1 A5:1.5 G5:.5 F5:2 D5:2 C5:1 F5:1 A5:2 G5:4 Bb5:2 A5:1 G5:1 F5:2 Db5:2 C5:4 E5:4 ", b, e, v=.5, send=.7); mel(m, piano, "D5:2 F5:2 Db5:2 F5:2 A4:1 C5:1 F5:5", b, e, v=.42, send=.9); return m.out(3.6, .9)


def judul_abyss():
    """Bulan darah: tema 'tunas' yang sama, minor dan pecah, di atas dengung rendah dan detak jantung."""
    b = 60 / 58; m = Mix(56 * b); seq = ["Dm9", "Bbmaj7", "Gm7", "A7", "Dm9", "Bb", "Gm7", "Bbm6", "Dm9", "Bbmaj7", "Gm7", "A7", "Bb", "Bbm6"]
    for i, c in enumerate(seq):
        t = i * 4 * b; n = CH[c]; m.add(strings(hz(26), 4 * b, .5, 320), t, 0, .3); [m.add(pad(hz(q) / 2, 4 * b, .34, 520 + i * 26), t, (k - 1.5) * .45, .7) for k, q in enumerate(n[:4])]
        m.add(tom(44, .55), t, 0, .5); m.add(tom(40, .4), t + .3, 0, .5)
        if i % 4 == 3: m.add(metal(.22, 92, 2.6), t + 2 * b, .3, .95)
        if i >= 6: [m.add(choir(hz(n[k]) * 2, 4 * b, .5), t, (k - 2.5) * .6, .95) for k in (2, 3)]
    p = "D5:1 F5:1 A5:2 G5:1 F5:3 -:2 C5:1 F5:1 A5:1.5 Bb5:.5 A5:4 -:4 "; e = mel(m, piano, p, b, v=.62, send=.85, pan=.1); e = mel(m, piano, "D5:1 F5:1 A5:2 G#5:4 F5:2 E5:2 Db5:4 ", b, e, v=.5, send=.9); mel(m, strings, p, b, e, v=.36, send=.8, pan=-.15); mel(m, piano, "D6:1 F6:1 A6:2 G#6:4 -:4 D6:4", b, e + 2 * b, v=.24, send=.95, pan=.35); return m.out(4.0, .75)


def runtuh():
    """Rumah yang hilang: kotak musik yang nadanya tertinggal, angin, dan nada rendah yang tidak selesai."""
    b = 60 / 50; m = Mix(40 * b); seq = ["Dm7", "Bb", "Gm7", "Dm/F", "Bbm6", "F", "Gm7", "Dm7", "Bb", "Bbm6"]
    for i, c in enumerate(seq): t = i * 4 * b; n = CH[c]; m.add(pad(hz(n[0]) / 2, 4 * b, .34, 380), t, -.2, .8); m.add(pad(hz(n[2]) / 2, 4 * b, .2, 380), t, .3, .8)
    mel(m, kalimba, "D6:1.1 F6:1.2 A6:2.7 -:3 C6:1 F6:1.2 E6:3.8 -:2 D6:1.2 F6:1.4 G6:3.4 -:4 A5:1.3 D6:3.7 -:4 F6:1.4 Db6:4 -:4", b, b, v=.5, send=.95, pan=.2); mel(m, piano, "D4:4 -:4 C4:4 -:4 Bb3:4 -:4 A3:4", b, 8 * b, v=.3, send=.9); return m.out(4.2, .5)


def abyss():
    """Inang Pertama: 5/4 berat, senar rendah merayap, paduan suara yang menyebut tema 'tunas' terbalik."""
    b = 60 / 96; m = Mix(100 * b); A = {"Dm": (38, [50, 53, 57, 62]), "Eb": (39, [51, 55, 58, 63]), "Bb": (34, [50, 53, 58, 62]), "A": (33, [49, 52, 57, 61]), "Gm": (31, [50, 55, 58, 62]), "Ab": (32, [48, 51, 56, 60])}
    for i, c in enumerate(["Dm", "Dm", "Eb", "Dm", "Bb", "Ab", "Gm", "A", "Dm", "Eb", "Dm", "Ab", "Gm", "Eb", "Bb", "A", "Dm", "Eb", "Gm", "A"]):
        t = i * 5 * b; r, n = A[c]
        for s, f, v in ((0, 62, 1.1), (1.5, 80, .7), (3, 62, 1), (4, 96, .7), (4.5, 110, .6)): m.add(tom(f, v), t + s * b, (-.2, .25)[int(s) % 2], .35)
        for s in (0, 3): m.add(kick(1.0), t + s * b, 0, .08)
        if i >= 4: m.add(metal(.34, 140, 1.4), t + 4 * b, .2, .7); m.add(snare(.45), t + 3 * b, 0, .5)
        for s in range(10): m.add(strings(hz(n[(0, 0, 1, 0, 2, 0, 1, 3, 2, 1)[s]] - 12), b * .42, .5, 1500), t + s * b / 2, -.35 if s % 2 else .35, .3)
        m.add(bass(hz(r + (12 if r < 33 else 0)), 5 * b, .8), t, 0, .05)
        if i >= 8: [m.add(choir(hz(q + 12), 5 * b, .5), t, (k - 1) * .5, .75) for k, q in enumerate(n[1:])]
    e = mel(m, brass, "F4:2 G4:.5 A4:2.5 F4:1 D4:4 Eb4:2 G4:3 F4:5 D4:2 Bb3:3 C4:5 Bb3:2 D4:3 C#4:5 ", b, v=.55, send=.45); mel(m, choir, "F5:2 G5:.5 A5:2.5 G5:5 F5:5 Eb5:5 D5:5 Eb5:5 F5:5 E5:5 A5:5 Bb5:5 D5:5 C#5:5", b, e, v=.6, send=.8); mel(m, brass, "D5:2 A4:3 Bb4:5 A4:2 F4:3 Eb4:5 G4:2 Bb4:3 G4:5 F4:5 E4:5 D5:5 Eb5:5 G4:5 A4:5", b, e, v=.42, send=.5); return m.out(2.2, .6, drive=.95)


def karantina():
    """Rumah sakit: dengung lampu, nada piano jauh yang salah satu setengah laras."""
    b = 60 / 52; m = Mix(48 * b)
    for i, (r, q) in enumerate([(38, 45), (38, 46), (36, 43), (38, 45), (34, 41), (33, 40), (38, 45), (37, 44), (38, 46), (34, 41), (33, 40), (38, 45)]): t = i * 4 * b; m.add(pad(hz(r), 4 * b, .46, 300), t, -.3, .7); m.add(pad(hz(q), 4 * b, .3, 420), t, .3, .7); m.add(pad(hz(q + 18), 4 * b, .06, 1500), t, 0, .9)
    mel(m, piano, "D5:3 Eb5:5 -:4 A5:2 G#5:6 -:6 D5:2 F5:2 E5:4 -:6 Bb4:3 A4:5", b, 2 * b, v=.34, send=.95, pan=.3); mel(m, kalimba, "D6:.5 -:7.5 G#5:.5 -:11.5 Eb6:.5 -:9.5 D6:.5 -:9 A5:.5", b, 4 * b, v=.26, send=.95, pan=-.4); [m.add(metal(.13, f, 2.4), t * b, p, .95) for t, f, p in ((9, 120, -.5), (21, 98, .5), (33, 131, -.3), (43, 110, .4))]; return m.out(3.6, .6)


ALL = {"musik_abyss": abyss, "musik_runtuh": runtuh, "musik_karantina": karantina, "musik_eksplorasi": eksplorasi, "musik_tempur": tempur, "musik_judul": judul_abyss, "musik_cerita": cerita, "musik_rumah": rumah, "musik_bos": bos, "musik_metro": metro, "musik_taman": taman, "musik_helix": helix, "musik_bos_mutan": bos_mutan, "musik_avatar": avatar, "musik_duka": duka, "musik_akhir": akhir}
