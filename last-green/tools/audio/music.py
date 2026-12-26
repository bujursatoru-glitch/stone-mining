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


ALL = {"musik_eksplorasi": eksplorasi, "musik_tempur": tempur, "musik_judul": judul, "musik_cerita": cerita, "musik_rumah": rumah, "musik_bos": bos}
