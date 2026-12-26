"""Bangunan Distrik Perumahan. Titik asal = tengah garis depan bangunan di permukaan tanah."""
from env_kit import *


def _b(m, foot, **k): return dict(mesh=m, foot=foot, **k)


def rusun(r):
    m = Mesh(); W, D, F = 304, 96, 3; fh = 62; H = F * fh + 6
    B(m, "wallA", 0, -D / 2, 0, W, D, H); B(m, "concL", 0, .6, 0, W + 2, 2, 7)
    for f in range(1, F + 1): B(m, "conc", 0, .8, f * fh - 1, W + 4, 4, 5)
    for x in (-W / 2 + 5, -52, 52, W / 2 - 5): B(m, "concL", x, 1, 0, 9, 4, H)
    for f in range(F):
        z = f * fh
        for x in (-124, -80, 80, 124):
            if f: balcony(m, x, z + 6, 38)
            window(m, r, x - (8 if f else 0), z + 24, 18 if f else 22, 24, state=None, bars=f == 0, sill=not f, lit=(f == 1 and x == -124))
            if f: B(m, "plankv", x + 11, 1.2, z + 6, 12, 2, 36); B(m, "void", x + 11, 2.0, z + 26, 7, 1, 12)
            if f and r.random() < .7: ac(m, x + (15 if r.random() < .5 else -15), z + 44)
        if f:
            for x in (-20, 20): window(m, r, x, z + 22, 20, 26)
    # pintu masuk utama + kanopi
    door(m, 0, 40, 50, glass=True); B(m, "concL", 0, 12, 58, 70, 24, 5); tb(m, "frame", [(-30, 21, 0), (-30, 21, 58)], 1.5); tb(m, "frame", [(30, 21, 0), (30, 21, 58)], 1.5)
    B(m, "blueC", 0, 24.6, 58.4, 62, 1, 11)
    flat_roof(m, W, D, H, r, "wallA"); toren(m, -108, -44, H); toren(m, -82, -56, H, "blue"); toren(m, 104, -50, H)
    B(m, "wallA", 30, -58, H, 56, 34, 34); B(m, "conc", 30, -58, H + 34, 60, 38, 4); B(m, "plankv", 24, -40.6, H, 16, 2, 26)
    for x in (-40, 70): tb(m, "frame", [(x, -14, H + 6), (x, -14, H + 36)], .8); tb(m, "frame", [(x - 9, -14, H + 34), (x + 9, -14, H + 34)], .6); tb(m, "frame", [(x - 6, -14, H + 28), (x + 6, -14, H + 28)], .6)
    for bx in range(8): bush(m, r, r.uniform(-W / 2 + 8, W / 2 - 8), r.uniform(-D + 8, -8), H + 3, r.uniform(4, 9), "leafB")
    ivy(m, r, -W / 2, -W / 2 + 74, 30, H, 1.2, 1.1); ivy(m, r, W / 2 - 60, W / 2, 60, H, 1.2, 1.0); ivy(m, r, -40, 46, 126, H, 1.2, .7)
    return _b(m, (W, D), texts=[("RUSUN MELATI", 0, 25.2, 63.4, "#fbf6e8", dict(size=10, wear=.03, seed=3))])


def ruko(r, W=128, wall="wallC", D=80, awn="tarpB", signs=(), floors=2, shut="shutter", door_x=None, open_door=False, signmat="red", lit=False, glass=False):
    m = Mesh(); fh = 60; H = floors * fh + 8; B(m, wall, 0, -D / 2, 0, W, D, H); B(m, "conc", 0, .8, fh, W + 3, 4, 5); B(m, "conc", 0, .8, H - 5, W + 3, 4, 5)
    for x in (-W / 2 + 4, W / 2 - 4): B(m, "concL", x, .8, 0, 8, 3, H)
    dx = W / 4 if door_x is None else door_x
    # lantai dasar: rolling door di satu sisi, pintu di sisi lain
    sx = -dx * .72; sw = W * .46
    B(m, "void", sx, 1.0, 2, sw, 2, 46)
    if glass:
        for k in (-1, 1): B(m, "win", sx + k * sw / 4, 2, 6, sw / 2 - 3, 1.4, 38); B(m, "wframe", sx + k * sw / 4, 1.8, 3, sw / 2 - .5, 1.6, 3.5)
    else: B(m, shut, sx, 2, 2 + (12 if r.random() < .5 else 0), sw, 1.6, 46 - (12 if r.random() < .5 else 0))
    B(m, "frame", sx, 2.4, 47, sw + 5, 4, 5)
    door(m, dx, 26, 46, open_=open_door, glass=False, mt="plankv")
    awning(m, 0, 60, W - 8, 17, awn, 8)
    for f in range(1, floors):
        n = max(2, int(W // 44))
        for k in range(n):
            x = (k + .5) * (W - 16) / n - (W - 16) / 2; window(m, r, x, f * fh + 20, 20, 24, lit=lit and k == 0)
        ac(m, W / 2 - 18, f * fh + 6)
    for s in signs: sign(m, s["x"], s["z"], s["w"], s["h"], s.get("mat", signmat), 3.5)
    flat_roof(m, W, D, H, r, wall); toren(m, -W / 4, -D / 2, H, r.choice(["orange", "blue"]))
    ivy(m, r, -W / 2, -W / 2 + W * .4, 30, H, 1.2, .9); ivy(m, r, W / 2 - W * .25, W / 2, fh, H, 1.2, .9)
    for _ in range(4): bush(m, r, r.uniform(-W / 2 + 8, W / 2 - 8), r.uniform(-D + 8, -8), H + 3, r.uniform(4, 8), "leafB")
    return m, H


def laundry(r):
    m, H = ruko(r, 144, "wallB", 84, "tarpB", [dict(x=0, z=62, w=104, h=15, mat="blueC")], 2, door_x=38, lit=True, glass=True)
    B(m, "winlit", 38, 5.2, 40, 14, .6, 3)
    for k, c in enumerate(("cloth1", "cloth3", "cloth2", "cloth1")): x = -50 + k * 15; m.add(poly([(x, -6, H + 26), (x + 11, -6, H + 26), (x + 10, -5, H + 12), (x + 1, -5, H + 12)], (0, 1, .2)), c)
    tb(m, "frame", [(-56, -6, H + 8), (-56, -6, H + 28)], .8); tb(m, "frame", [(12, -6, H + 8), (12, -6, H + 28)], .8); tb(m, "frame", [(-56, -6, H + 27), (12, -6, H + 27)], .4, 4)
    return _b(m, (144, 84), texts=[("LAUNDRY BU TINI", 0, 5, 69.5, "#fbf6e8", dict(size=10, wear=.03, seed=5))], glow=[(38, 24, 30, "warm")])


def apotek(r):
    m, H = ruko(r, 128, "wallD", 76, "tarpR", [dict(x=-6, z=62, w=84, h=15, mat="whiteC")], 2, door_x=-32)
    B(m, "green", 50, 6, 78, 5, 9, 18); B(m, "green", 50, 6, 84.5, 16, 9, 5)
    return _b(m, (128, 76), texts=[("APOTEK SEHAT", -6, 5, 69.5, "#2f7a5c", dict(size=10, wear=.03, seed=8))])


def bengkel(r):
    m, H = ruko(r, 136, "wallY", 80, "tarpR", [dict(x=0, z=62, w=100, h=15, mat="redC")], 2, door_x=44)
    for k in range(3): m.add(lathe([(6, -2), (8, 0), (6, 2)], 14), "rubber", T(-62 + k * 5, 6 + k * 3, 3 + k * 4), m.new_part())
    return _b(m, (136, 80), texts=[("BENGKEL PAK DUL", 0, 5, 69.5, "#ffe9b0", dict(size=10, wear=.03, seed=12))])


def minimarket(r):
    m = Mesh(); W, D, H = 240, 104, 78; B(m, "wallA", 0, -D / 2, 0, W, D, H); B(m, "concL", 0, 1, 0, W + 2, 3, 8)
    for x in (-W / 2 + 6, -40, 40, W / 2 - 6): B(m, "concL", x, 1.4, 0, 11, 4, H)
    for x in (-77, 77):
        B(m, "void", x, 1.4, 9, 62, 2, 38)
        for k in (-1, 0, 1):
            if r.random() < .62: B(m, "win", x + k * 20.6, 2.4, 9, 19, 1.2, 38)
            B(m, "wframe", x + k * 20.6 - 10.3, 3, 8, 1.6, 1.6, 40)
        B(m, "wframe", x, 3, 46, 64, 2, 2.4); m.add(box(), "wood", T(x + 8, 4, 16) @ R("y", 8) @ S(58, 1.8, 6)); m.add(box(), "wood", T(x - 6, 4, 31) @ R("y", -7) @ S(50, 1.8, 6))
    door(m, 0, 46, 48, glass=True)
    B(m, "red", 0, 9, 54, W + 4, 18, 22); B(m, "whiteC", 0, 18.6, 58, W - 6, 1.4, 14); B(m, "yellow", 0, 18.6, 54, W + 4, 1.4, 3)
    flat_roof(m, W, D, H, r, "wallA"); B(m, "zinc", -60, -50, H + 2, 44, 26, 18); m.add(cyl(), "void", T(-60, -44, H + 20.2) @ S(9, 9, .6)); B(m, "zinc", 40, -56, H + 2, 30, 22, 12)
    # papan nama roboh di atap
    m.add(box(), "red", T(66, -20, H + 8) @ R("y", 9) @ S(74, 5, 26)); tb(m, "frame", [(40, -22, H + 2), (40, -22, H + 22)], 1.4); tb(m, "frame", [(92, -22, H), (92, -22, H + 18)], 1.4)
    ivy(m, r, -W / 2, -W / 2 + 60, 6, H, 19, .9); ivy(m, r, 70, W / 2, 12, H, 19, 1.0)
    for _ in range(9): bush(m, r, r.uniform(-W / 2 + 8, W / 2 - 8), r.uniform(-D + 8, -8), H + 3, r.uniform(4, 9), "leafB")
    return _b(m, (W, D), texts=[("BERKAH MART", 0, 19.4, 65, "#c23a3a", dict(size=20, wear=.03, seed=21))])


def rumah(r, wall="wallC", roof="rooft", W=152, D=84, porch=1, ruin=0, seed=0):
    m = Mesh(); H = 58; B(m, wall, 0, -D / 2, 0, W, D, H); B(m, "conc", 0, .8, 0, W + 2, 3, 8)
    dx = porch * 30
    door(m, dx, 26, 46); window(m, r, -porch * 34, 17, 30, 24, bars=True); window(m, r, dx + porch * 32, 19, 14, 20)
    # atap pelana: bidang depan miring ke arah penonton
    ov = 9; rh = 40; yb = -D - 5; yf = ov; yr = -D * .5
    fr = [(-W / 2 - ov, yf, H - 3), (W / 2 + ov, yf, H - 3), (W / 2 + ov - 6, yr, H + rh), (-W / 2 - ov + 6, yr, H + rh)]
    m.add(poly(fr, (0, .65, .76)), roof); m.add(poly([(-W / 2 - ov + 6, yr, H + rh), (W / 2 + ov - 6, yr, H + rh), (W / 2 + ov, yb, H - 3), (-W / 2 - ov, yb, H - 3)], (0, -.65, .76)), roof)
    m.add(poly([(-W / 2 - ov, yf, H - 3), (W / 2 + ov, yf, H - 3), (W / 2 + ov, yf, H - 8), (-W / 2 - ov, yf, H - 8)], (0, 1, 0)), "wood")
    tb(m, roof, [(-W / 2 - ov + 5, yr, H + rh), (W / 2 + ov - 5, yr, H + rh)], 2.4)
    if ruin:
        for _ in range(3):
            x = r.uniform(-W / 2 + 20, W / 2 - 20); t = r.uniform(.25, .7); s = r.uniform(9, 16); y = yf + (yr - yf) * t; z = H - 3 + (rh + 3) * t; dy, dz = (yr - yf) / 46 * s * .5, (rh + 3) / 46 * s * .5
            m.add(poly([(x - s, y + .8, z + .9), (x - s * .3, y - dy * .9 + .8, z - dz * .9 + .9), (x + s, y + .8, z + .9), (x + s * .4, y + dy + .8, z + dz + .9), (x - s * .5, y + dy * .8 + .8, z + dz * .8 + .9)], (0, .65, .76)), "void")
            for q in (-.4, .3): tb(m, "wood", [(x + q * s, y - dy + 1, z - dz + 1.4), (x + q * s, y + dy + 1, z + dz + 1.4)], .9, 5)
    # teras
    px = dx; B(m, "concL", px, 14, 0, 60, 28, 3)
    for s in (-1, 1): B(m, "wframe", px + s * 27, 25, 0, 4.5, 4.5, 44)
    m.add(poly([(px - 34, 0, 52), (px + 34, 0, 52), (px + 34, 31, 43), (px - 34, 31, 43)], (0, .35, 1)), "zinc" if roof != "roofg" else "rooft"); B(m, "wood", px, 30.6, 39.6, 68, 1.4, 4)
    ivy(m, r, -W / 2, -W / 2 + 50, 2, H - 6, 1.2, 1.0); ivy(m, r, W / 2 - 24, W / 2, 6, H - 6, 1.2, .8)
    for _ in range(7):
        t = r.random(); bush(m, r, r.uniform(-W / 2, W / 2), yf + (yr - yf) * t, H - 2 + (rh + 3) * t, r.uniform(3, 8), "leafB")
    return _b(m, (W, D), porch=(px, 28))


def kos(r):
    m = Mesh(); W, D = 200, 84; fh = 58; H = fh * 2 + 6; B(m, "wallY", 0, -D / 2, 0, W, D, H); B(m, "conc", 0, .8, 0, W + 2, 3, 8)
    for k in range(4):
        x = -75 + k * 50
        for f in (0, 1):
            z = f * fh; B(m, "concL", x + 10, 1, z + (6 if f else 0), 20, 2, 45); B(m, "green", x + 10, 2, z + (6 if f else 0), 17, 1.6, 42); B(m, "void", x + 10, 2.6, z + 30, 11, 1.2, 10); window(m, r, x - 11, z + 21, 16, 20, sill=False)
    balcony(m, 0, fh + 6, W, 18, rail="wframe")
    for k in range(5): tb(m, "wframe", [(-W / 2 + 3 + k * (W - 6) / 4, 16, 0), (-W / 2 + 3 + k * (W - 6) / 4, 16, H - 2)], 1.3)
    m.add(poly([(-W / 2 - 4, 0, H + 1), (W / 2 + 4, 0, H + 1), (W / 2 + 4, 22, H - 6), (-W / 2 - 4, 22, H - 6)], (0, .3, 1)), "zinc")
    m.add(poly([(-W / 2 - 4, 0, H + 1), (W / 2 + 4, 0, H + 1), (W / 2 + 2, -D * .5, H + 26), (-W / 2 - 2, -D * .5, H + 26)], (0, .55, .83)), "rooft"); m.add(poly([(-W / 2 - 2, -D * .5, H + 26), (W / 2 + 2, -D * .5, H + 26), (W / 2 + 4, -D - 3, H), (-W / 2 - 4, -D - 3, H)], (0, -.55, .83)), "rooft")
    for k, c in enumerate(("cloth3", "cloth1", "cloth2")): x = -60 + k * 46; m.add(poly([(x, 17.6, fh + 18), (x + 13, 17.6, fh + 18), (x + 12, 18, fh + 2), (x + 1, 18, fh + 2)], (0, 1, .2)), c)
    sign(m, -W / 2 + 26, 47, 42, 11, "whiteC", 17); ivy(m, r, W / 2 - 60, W / 2, 0, H, 19, .8); ivy(m, r, -W / 2, -W / 2 + 26, 60, H, 19, .8)
    for _ in range(8): t = r.random(); bush(m, r, r.uniform(-W / 2, W / 2), -D * .5 * t, H + 2 + 25 * t, r.uniform(3, 8), "leafB")
    return _b(m, (W, D), texts=[("KOS PUTRI", -W / 2 + 26, 19.4, 52.5, "#3a4663", dict(size=10, wear=.03, seed=4))])


def metro(r):
    m = Mesh(); W, D = 128, 72
    B(m, "conc", 0, -D + 5, 0, W, 10, 52)
    for s in (-1, 1): B(m, "conc", s * (W / 2 - 5), -D / 2, 0, 10, D, 30)
    B(m, "void", 0, -D / 2 + 2, .4, W - 20, D - 14, .4)
    for k in range(7): B(m, "concL", 0, -6 - k * 7.4, 0, W - 20, 7.4, max(.6, 3.2 - k * .5)); B(m, "black", 0, -9.4 - k * 7.4, 0, W - 20, 1.6, max(.9, 3.6 - k * .5))
    B(m, "blue", 0, -D + 12, 34, W + 4, 6, 20); B(m, "whiteC", 0, -D + 15.4, 38, W - 16, 1, 12)
    B(m, "frame", 0, -D + 10.6, 0, 58, 2, 32); B(m, "shutter", 0, -D + 11.8, 0, 54, 2, 31); m.add(box(), "hazard", T(0, -D + 14, 12) @ R("y", 14) @ S(62, 1.6, 5)); m.add(box(), "hazard", T(0, -D + 14.4, 12) @ R("y", -14) @ S(62, 1.6, 5))
    for s in (-1, 1): tb(m, "frame", [(s * (W / 2 - 5), 0, 30), (s * (W / 2 - 5), 0, 40)], 1); tb(m, "frame", [(s * (W / 2 - 5), 0, 40), (s * (W / 2 - 5), -D + 14, 40)], 1)
    ivy(m, r, -W / 2, -W / 2 + 40, 4, 54, -D + 16, .9); ivy(m, r, W / 2 - 30, W / 2, 10, 54, -D + 16, .9)
    return _b(m, (W, D), texts=[("METRO  BLOK C", 0, -D + 16, 44, "#24406e", dict(size=10, wear=.03, seed=6))], openfront=True)


def gapura(r):
    m = Mesh(); W = 150
    for s in (-1, 1):
        x = s * (W / 2 - 10); B(m, "wallB", x, -8, 0, 20, 16, 74); B(m, "concL", x, -8, 74, 25, 21, 4); B(m, "concL", x, -8, 0, 25, 21, 9); m.add(lathe([(9, 0), (9.5, 3), (6, 8), (2, 14), (0, 18)], 12), "rooft", T(x, -8, 78)); B(m, "red", x, .6, 28, 12, 2, 24)
    B(m, "wallB", 0, -8, 76, W - 36, 10, 24); B(m, "concL", 0, -8, 99, W - 28, 14, 4); B(m, "redC", 0, -2.4, 79, W - 48, 1.4, 17)
    ivy(m, r, -W / 2, -30, 62, 100, -1, .7); ivy(m, r, 40, W / 2, 62, 100, -1, .6); ivy(m, r, -W / 2, -W / 2 + 20, 0, 74, 1, 1.1)
    return _b(m, (W, 16), posts=[(-W / 2 + 10, 24), (W / 2 - 10, 24)], texts=[("BLOK C  RW 07", 0, -1.4, 87.5, "#fff0c0", dict(size=10, wear=.03, seed=2))])


def pos_ronda(r):
    m = Mesh(); W, D = 72, 52; B(m, "concL", 0, -D / 2, 0, W, D, 12); B(m, "plankv", 0, -D + 3, 12, W - 4, 4, 36); B(m, "plankv", -W / 2 + 4, -D / 2, 12, 4, D - 4, 20); B(m, "plankv", W / 2 - 4, -D / 2, 12, 4, D - 4, 20)
    for a in (-1, 1):
        for b in (-4, -D + 4): B(m, "wood", a * (W / 2 - 4), b, 12, 4, 4, 44)
    m.add(poly([(-W / 2 - 9, 9, 52), (W / 2 + 9, 9, 52), (W / 2 - 6, -D / 2, 76), (-W / 2 + 6, -D / 2, 76)], (0, .6, .8)), "rooft"); m.add(poly([(-W / 2 + 6, -D / 2, 76), (W / 2 - 6, -D / 2, 76), (W / 2 + 9, -D - 8, 52), (-W / 2 - 9, -D - 8, 52)], (0, -.6, .8)), "rooft")
    B(m, "wood", 0, 9.4, 48, W + 18, 1.6, 5); B(m, "woodL", 0, -D / 2 + 2, 12, W - 14, D - 18, 5); tb(m, "wood", [(25, 6, 48), (25, 6, 40)], .4, 4); tb(m, "wood", [(25, 6, 40), (25, 6, 26)], 3.4, 10)
    bush(m, r, -20, -14, 66, 8, "leafB"); bush(m, r, 14, -20, 72, 9, "leafB")
    return _b(m, (W, D), texts=[("POS RONDA", 0, 10.6, 50.5, "#ffe6b0", dict(size=10, wear=.03, seed=2))])


def reruntuhan(r):
    m = Mesh(); W, D = 160, 84
    B(m, "brick", -W / 2 + 6, -D / 2, 0, 12, D, 50); B(m, "brick", 0, -D + 6, 0, W, 12, 42); B(m, "wallC", -W / 2 + 34, -4, 0, 56, 9, 46); B(m, "wallC", W / 2 - 16, -4, 0, 32, 9, 24); B(m, "brick", W / 2 - 6, -D / 2, 0, 12, D, 28)
    for k in range(7): B(m, "brick", -W / 2 + 8 + k * 9, -4, 46 - (k % 3) * 3 - k, 9, 9, 5 + (k % 2) * 4)
    window(m, r, -W / 2 + 34, 16, 20, 20, y=.6, state="broken"); B(m, "tileW", 8, -D / 2, 0, W - 40, D - 24, 1.4)
    for _ in range(46):
        x, y = r.normal(20, 32), r.uniform(-D + 16, 6); s = r.uniform(3, 11); m.add(box(), r.choice(["brick", "conc", "wallC", "rooft"]), T(x, y, max(0, 12 - abs(x - 20) * .3) * r.random()) @ R("z", r.uniform(0, 90)) @ R("x", r.uniform(-30, 30)) @ S(s * 1.4, s, s * .7))
    for k in range(4): x = r.uniform(-30, 60); tb(m, "wood", [(x, -D + 14, 40), (x + r.uniform(-20, 20), r.uniform(-20, 0), 6)], 1.9, 6)
    for _ in range(12): bush(m, r, r.uniform(-60, 70), r.uniform(-D + 16, 2), 5, r.uniform(4, 10), "leafB")
    ivy(m, r, -W / 2, -W / 2 + 60, 0, 46, 1.4, 1.2)
    return _b(m, (W, D))


BUILD = dict(
    rusun=lambda r: rusun(r), laundry=laundry, apotek=apotek, bengkel=bengkel, minimarket=minimarket, kos=kos, metro=metro, gapura=gapura, pos_ronda=pos_ronda, reruntuhan=reruntuhan,
    rumah1=lambda r: rumah(r, "wallC", "rooft", 152, 84, 1), rumah2=lambda r: rumah(r, "wallB", "rooft", 160, 80, -1, 1), rumah3=lambda r: rumah(r, "wallD", "roofg", 144, 84, 1), rumah4=lambda r: rumah(r, "wallA", "rooft", 168, 88, -1, 1))


def make(name):
    seed = sum(map(ord, name)); d = BUILD[name](np.random.default_rng(seed)); img, ax, ay = shot(d.pop("mesh"), seed=seed % 97, texts=d.pop("texts", ()), max_shadow=56); return img, ax, ay, d


if __name__ == "__main__":
    import sys
    for n in (sys.argv[2].split(",") if len(sys.argv) > 2 else BUILD): im, ax, ay, d = make(n); Image.fromarray(im, "RGBA").save(f"{sys.argv[1]}/b_{n}.png"); print(n, im.shape)
