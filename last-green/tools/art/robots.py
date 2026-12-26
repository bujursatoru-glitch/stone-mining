"""Unit HELIX: drone pengintai, crawler, sentinel, dan brute penjaga gerbang.

Mata memakai ramp 'glow' (sian). Di dalam game shader robot.gdshader menukarnya menjadi kuning (curiga) atau merah
(mengejar), jadi satu set frame cukup untuk semua keadaan.
"""
import numpy as np
from render import *
import chars  # palet bersama

mat("ceram", ["#3a3d52", "#626a80", "#97a3ae", "#c9d3d2", "#f3f6ea"], rust=.34, moss=.20, noise=.10, line="#191a29", spec=.1, gain=.90)
mat("ceramB", ["#33364a", "#565e75", "#868f9e", "#b3bcbf", "#dde1d6"], rust=.38, moss=.30, noise=.14, line="#171826", pattern="concrete")
mat("joint", ["#14151f", "#232533", "#363a4c", "#525869", "#767e8d"], line="#0b0b13", spec=.4)
mat("hazard", ["#54301a", "#94591f", "#d08e2a", "#f2bd45", "#ffe08a"], rust=.32, line="#24140f")
mat("core", ["#1c7f8f", "#36c5c9", "#86f5e4", "#dcfff6"], emit=True, line="#0f3a49")
mat("rotor", ["#2a2d3d", "#50586b", "#8791a0", "#c4ccd0"], line="#1a1b28")

C = lambda t: np.cos(t)
Sn = lambda t: np.sin(t)
PI2 = 2 * np.pi


def leg2(m, M, hip, knee, foot, r, mts=("joint", "ceram")):
    """Kaki dua ruas dari titik ke titik."""
    m.add(tube([hip, knee], [r * .8, r * .7], 8), mts[0], M); m.add(ball(), "joint", M @ T(*knee) @ S(r * .95), m.new_part())
    mid = [(knee[i] * .55 + foot[i] * .45) for i in range(3)]
    m.add(tube([knee, mid, foot], [r * .9, r * 1.05, r * .35], 8), mts[1], M)


def drone(p):
    m = Mesh(); B = T(0, 0, 22 + p.get("z", 0)) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0)); bp = m.new_part()
    m.add(ball(), "ceram", B @ S(7.2, 6.6, 4.6), bp)
    m.add(lathe([(7.4, -.8), (7.9, 0), (7.4, .9)], 20), "joint", B, m.new_part())
    m.add(ball(), "joint", B @ T(0, 4.6, -.8) @ S(4.4, 3.4, 3.8), m.new_part()); m.add(ball(), "glow", B @ T(0, 6.6, -1.0) @ S(2.9, 2.0, 2.6), m.new_part())
    m.add(tube([(0, -2, 4), (0, -3.5, 9.5)], [.5, .3], 6), "joint", B); m.add(ball(), "glow", B @ T(0, -3.5, 10) @ S(.9), m.new_part())
    m.add(tube([(0, 0, -4), (0, .5, -7)], [1.5, .9], 8), "joint", B)
    for k in range(4):
        a = np.pi / 4 + k * np.pi / 2; x, y = C(a) * 11.5, Sn(a) * 10.5
        m.add(tube([(C(a) * 5, Sn(a) * 5, .5), (x, y, 2.4)], [1.1, .8], 7), "joint", B)
        m.add(lathe([(4.3, 0), (4.7, .8), (4.3, 1.7)], 16), "ceram", B @ T(x, y, 2.4), m.new_part())
        ang = p.get("rot", 0) + k * 40; rp = m.new_part()
        for q in (0, 90): m.add(box(), "rotor", B @ T(x, y, 3.0) @ R("z", ang + q) @ S(8.0, 1.0, .4), rp)
    return m


def crawler(p):
    m = Mesh(); z = 6.4 + p.get("z", 0); B = T(0, p.get("dy", 0), z) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0)); bp = m.new_part()
    m.add(ball(), "ceram", B @ T(0, -1, 1.2) @ S(6.4, 7.6, 4.2), bp); m.add(ball(), "joint", B @ T(0, 0, -1.2) @ S(5.4, 7.2, 2.4), m.new_part())
    m.add(tube([(0, -7, 4.6), (0, 0, 5.8), (0, 4.5, 4.2)], [1.0, 1.4, .8], 8), "hazard", B, m.new_part())
    hd = B @ T(0, 6.8, .4); m.add(ball(), "joint", hd @ S(4.2, 3.4, 3.0), m.new_part())
    for sx in (-1, 1): m.add(ball(), "glow", hd @ T(sx * 1.8, 2.5, .8) @ S(1.25, 1.1, 1.1), m.new_part())
    j = p.get("jaw", 0)
    for sx in (-1, 1): m.add(tube([(sx * 2.6, 2.0, -1.2), (sx * (3.6 + j), 5.0, -1.6), (sx * (1.0 + j * .8), 7.2, -1.8)], [1.0, .9, .3], 7), "metal", hd, m.new_part())
    ph = p.get("ph", 0); amp = p.get("amp", 0); G = T(0, p.get("dy", 0) * .3, 0)
    for k, (ay, sp) in enumerate(((5, 7), (0, 0), (-5, -7))):
        for sx in (-1, 1):
            t = ph + (np.pi if (k + (sx > 0)) % 2 else 0); st = Sn(t) * 3.6 * amp; up = max(0, C(t)) * 3.2 * amp + p.get("legup", 0)
            leg2(m, G, (sx * 4.4, ay * .8 + p.get("dy", 0) * .7, z), (sx * 10.2, ay + sp * .35 + st * .5, z + 5.6 + up * .6), (sx * (13.6 + p.get("spl", 0)), ay + sp + st, .6 + up), 1.45)
    return m


def sentinel(p):
    m = Mesh(); H = p["hip"]; le = p.get("lean", 0)
    def lp(h, k): A = R("x", h); q = A @ T(0, 0, -9) @ R("x", -k) @ np.array([0, 0, -10, 1]); return q[2]
    hz = -min(lp(H, p["kL"]), lp(p["hipR"], p["kR"])) + 2.2; root = T(0, p.get("dy", 0), hz + p.get("dz", 0))
    for sx, h, k in ((-1, H, p["kL"]), (1, p["hipR"], p["kR"])):
        A = root @ T(sx * 4.2, 0, 0) @ R("x", h); m.add(limb(2.0, 1.6, 9), "joint", A); m.add(box(), "ceram", A @ T(0, .8, -7.5) @ S(4.4, 4.0, 6.0), m.new_part())
        B = A @ T(0, 0, -9) @ R("x", -k); m.add(ball(), "joint", B @ S(2.2), m.new_part()); m.add(tube([(0, .4, -1), (0, .8, -4), (0, 0, -9.6)], [2.4, 2.8, 1.7], 9), "ceram", B)
        m.add(box(), "joint", B @ T(0, 1.4, -11.4) @ R("x", k - h) @ S(4.6, 7.2, 2.0), m.new_part())
    sp = root @ R("x", -le) @ R("z", p.get("tw", 0)); m.add(ball(), "joint", sp @ T(0, 0, 1) @ S(4.6, 3.6, 3.2)); m.add(tube([(0, 0, 2), (0, 0, 7)], [2.4, 2.8], 9), "joint", sp)
    ch = m.new_part(); m.add(lathe([(0, 5), (4.2, 5.4), (7.2, 9), (8.2, 14), (6.6, 17.4), (0, 18.2)], 14, .78), "ceram", sp, ch)
    m.add(box(), "hazard", sp @ T(0, 5.2, 8.2) @ R("x", 14) @ S(6.4, 1.6, 2.2), m.new_part()); m.add(ball(), "glow", sp @ T(0, 6.2, 12.8) @ S(1.5, .9, 1.5), m.new_part())
    hd = sp @ T(0, .8, 19.6) @ R("z", p.get("hz", 0)) @ R("x", -p.get("hx", 0)); hp = m.new_part()
    m.add(tube([(0, 0, -2), (0, 0, 1)], [1.8, 1.8], 8), "joint", hd); m.add(lathe([(0, 0), (4.4, .6), (5.4, 3.4), (4.8, 6.6), (2.6, 8.4), (0, 8.8)], 14, .95), "ceram", hd, hp)
    m.add(box(), "joint", hd @ T(0, 4.0, 2.2) @ S(8.4, 2.8, 3.4), m.new_part()); m.add(box(), "glow", hd @ T(p.get("eye", 0), 5.2, 3.2) @ S(3.0, 1.2, 1.7), m.new_part())
    m.add(tube([(4.2, -1, 5), (5.2, -2.4, 12)], [.5, .3], 6), "joint", hd)
    # lengan kiri manusiawi, lengan kanan pemancar
    A = sp @ T(-9.0, 0, 14.6) @ R("x", p.get("shL", 5)) @ R("y", 10); m.add(ball(), "ceram", A @ S(3.9, 3.7, 3.7), m.new_part()); m.add(limb(1.7, 1.5, 7), "joint", A)
    B = A @ T(0, 0, -7) @ R("x", p.get("elL", 24)); m.add(tube([(0, 0, 0), (0, 0, -3), (0, 0, -8)], [2.0, 2.6, 2.0], 9), "ceram", B); m.add(ball(), "joint", B @ T(0, 0, -9.4) @ S(2.0), m.new_part())
    A = sp @ T(9.0, 0, 14.6) @ R("x", p.get("shR", 5)) @ R("y", -10); m.add(ball(), "ceram", A @ S(4.2, 4.0, 4.0), m.new_part()); m.add(limb(1.9, 1.7, 6.4), "joint", A)
    B = A @ T(0, 0, -6.4) @ R("x", p.get("elR", 30)); m.add(tube([(0, 0, 1), (0, 0, -2), (0, 0, -7), (0, 0, -8.6)], [2.4, 3.3, 3.1, 2.4], 10), "ceram", B)
    rc = p.get("rec", 0); m.add(tube([(0, 0, -8 + rc), (0, 0, -14 + rc)], [1.7, 1.5], 9), "joint", B, m.new_part()); m.add(tube([(0, 0, -13.2 + rc), (0, 0, -14.6 + rc)], [2.0, 2.0], 9), "glow" if p.get("chg") else "metal", B, m.new_part())
    if p.get("chg"): m.add(ball(), "glow", B @ T(0, 0, -16.4) @ S(p["chg"]), m.new_part())
    return m


def brute(p):
    m = Mesh(); K = 1.0
    def lp(h, k): return (R("x", h) @ T(0, 0, -12) @ R("x", -k) @ np.array([0, 0, -12, 1]))[2]
    hz = -min(lp(p["hip"], p["kL"]), lp(p["hipR"], p["kR"])) + 3.6; root = T(0, p.get("dy", 0), hz + p.get("dz", 0)) @ R("y", p.get("side", 0))
    for sx, h, k in ((-1, p["hip"], p["kL"]), (1, p["hipR"], p["kR"])):
        A = root @ T(sx * 9.5, -1, 0) @ R("x", h) @ R("y", -sx * 6); m.add(limb(4.4, 3.8, 12), "joint", A); m.add(box(), "ceramB", A @ T(0, 2, -11) @ S(9.6, 8.6, 10), m.new_part())
        B = A @ T(0, 0, -12) @ R("x", -k); m.add(ball(), "joint", B @ S(4.4), m.new_part()); m.add(tube([(0, 0, 1), (0, 1, -4), (0, 0, -10.5)], [4.6, 6.4, 5.6], 10), "ceramB", B)
        F = B @ T(0, 2.6, -14.6) @ R("x", k - h); m.add(box(), "joint", F @ S(12, 16, 3.6), m.new_part()); m.add(box(), "hazard", F @ T(0, 6, .4) @ S(12.6, 5, 4.2), m.new_part())
    sp = root @ R("x", -p.get("lean", 6)) @ R("z", p.get("tw", 0)); m.add(lathe([(0, -4), (8, -3), (9.4, 1), (8, 6), (0, 7)], 14, .8), "joint", sp)
    ch = m.new_part(); m.add(lathe([(0, 5), (9, 6), (17, 14), (19.5, 25), (16, 33), (8, 37), (0, 37.5)], 16, .72), "ceramB", sp, ch)
    for sx in (-1, 1): m.add(box(), "hazard", sp @ T(sx * 9.6, 11.6, 23) @ R("z", -sx * 28) @ R("x", 8) @ S(6, 2.4, 9), m.new_part())
    op = p.get("open", 0)  # inti dada: titik lemah saat terbuka
    m.add(lathe([(0, 0), (6.4, 0), (7.2, 1.4), (5.6, 2.8), (0, 2.8)], 16), "joint", sp @ T(0, 11.8, 20) @ R("x", -84), m.new_part()); m.add(ball(), "core", sp @ T(0, 14.0 + op, 20) @ S(4.0 + op, 1.6 + op * .6, 4.0 + op), m.new_part())
    for sx in (-1, 1): m.add(box(), "ceramB", sp @ T(sx * (3.6 + op * 4.4), 15.0 - op * 1.2, 14.4) @ R("z", -sx * op * 38) @ S(6.8, 2.0, 11.4), m.new_part())
    for sx in (-1, 1): m.add(tube([(sx * 8, -12, 26), (sx * 9, -14, 34), (sx * 9, -13, 42)], [3.0, 2.8, 3.3], 10), "joint", sp, m.new_part())
    m.add(box(), "ceramB", sp @ T(0, -12, 15) @ S(20, 8, 16), m.new_part())
    hd = sp @ T(0, 8.4, 34) @ R("x", -p.get("hx", 0)) @ R("z", p.get("hz", 0)); m.add(lathe([(0, -1), (6.4, 0), (7.4, 4), (6, 8.4), (0, 9.6)], 14, .95), "ceramB", hd, m.new_part()); m.add(box(), "joint", hd @ T(0, 5.4, 2) @ S(11, 4, 4), m.new_part())
    for x in (-3.2, 0, 3.2): m.add(ball(), "glow", hd @ T(x, 7.6, 4) @ S(1.35, .9, 1.35), m.new_part())
    for sx, sh, el, ro in ((-1, p.get("shL", 8), p.get("elL", 26), p.get("roL", 14)), (1, p.get("shR", 8), p.get("elR", 26), p.get("roR", 14))):
        A = sp @ T(sx * 21, 0, 28) @ R("x", sh) @ R("y", -sx * ro); m.add(ball(), "ceramB", A @ T(sx * 1.5, 0, 1.5) @ S(9.4, 9.2, 8.6), m.new_part()); m.add(ball(), "hazard", A @ T(sx * 4.8, 0, 6.6) @ S(4.6, 6.4, 3.0), m.new_part())
        m.add(limb(4.2, 3.8, 14), "joint", A); B = A @ T(0, 0, -14) @ R("x", el); m.add(ball(), "joint", B @ S(4.4), m.new_part())
        m.add(tube([(0, 0, 0), (0, 0, -4), (0, 0, -14), (0, 0, -16)], [4.6, 7.6, 7.8, 6.4], 12), "ceramB", B); F = B @ T(0, 0, -20); fp = m.new_part(); m.add(ball(), "joint", F @ S(7.2, 7.2, 6.4), fp)
        for q in (-1, 0, 1): m.add(ball(), "steelD", F @ T(q * 4.2, 3.6, -3.4) @ S(2.2, 3.0, 3.6), m.new_part())
    return m


def tumble(mesh, f, side=1, drop=0):
    X = T(0, 0, 3 * f) @ R("y", side * 74 * f) @ T(0, 0, -drop * f)
    for i in range(len(mesh.v)):
        mesh.v[i] = mesh.v[i] @ X[:3, :3].T + X[:3, 3]; mesh.n[i] = mesh.n[i] @ X[:3, :3].T
        mesh.v[i][:, 2] = np.maximum(mesh.v[i][:, 2], .2)
    return mesh


def lp(a, b, t): return {k: a.get(k, 0) + (b.get(k, a.get(k, 0)) - a.get(k, 0)) * t for k in set(a) | set(b)}


def sets():
    o = {}
    D = {}
    hov = lambda i, n, **k: dict(z=1.3 * Sn(PI2 * i / n), rot=i * 33, **k)
    D["idle"] = [drone(hov(i, 4)) for i in range(4)]; D["move"] = [drone(hov(i, 4, tilt=16)) for i in range(4)]
    D["attack"] = [drone(dict(z=(0, 1, 2, 1)[i], rot=i * 45, tilt=(-6, -10, -12, -6)[i])) for i in range(4)]
    D["hurt"] = [drone(dict(z=-1, rot=20, tilt=-22, roll=14)), drone(dict(z=1, rot=60, tilt=-10, roll=-10))]
    D["disabled"] = [drone(dict(z=-4, rot=10, tilt=10, roll=24)), drone(dict(z=-11, rot=30, tilt=20, roll=48)), drone(dict(z=-17.5, rot=30, tilt=14, roll=34)), drone(dict(z=-18.2, rot=30, tilt=10, roll=22))]
    o["drone"] = (D, 48, 56, 24, 46)
    K = {}
    K["idle"] = [crawler(dict(z=.5 * Sn(PI2 * i / 4), tilt=1.5 * Sn(PI2 * i / 4))) for i in range(4)]
    K["move"] = [crawler(dict(ph=PI2 * i / 6, amp=1, z=.7 * abs(Sn(PI2 * i / 6)), roll=2 * Sn(PI2 * i / 6))) for i in range(6)]
    w = dict(z=-2.4, tilt=-14, dy=-3, jaw=2.2, spl=1.5); a = dict(z=5, tilt=12, dy=8, jaw=.4, legup=3.5, spl=-2)
    K["windup"] = [crawler(lp({}, w, t)) for t in (.45, .85, 1)]; K["attack"] = [crawler(lp(w, a, .6)), crawler(a), crawler(dict(z=-1, tilt=10, dy=5, jaw=0, spl=2))]
    K["hurt"] = [crawler(dict(z=2, tilt=-20, dy=-4, spl=1)), crawler(dict(z=-1, tilt=-6, dy=-2, spl=2))]
    K["disabled"] = [crawler(dict(z=-1, roll=16, spl=1)), crawler(dict(z=-3, roll=24, spl=3)), crawler(dict(z=-4.6, roll=10, tilt=8, spl=4.5, jaw=2))]
    o["crawler"] = (K, 56, 48, 28, 32)
    N = {}; st = dict(hip=6, hipR=-4, kL=10, kR=8)
    N["idle"] = [sentinel(dict(st, dz=0, lean=2, hz=(0, 0, 0, 0)[i], shL=5 + Sn(PI2 * i / 4) * 2, shR=5 - Sn(PI2 * i / 4) * 2, eye=(-1.6, 0, 1.6, 0)[i])) for i in range(4)]
    wk = []
    for i in range(8):
        a = PI2 * i / 8; k = lambda t: 8 + 40 * max(0, C(t)); wk.append(sentinel(dict(hip=24 * Sn(a), hipR=-24 * Sn(a), kL=k(a), kR=k(a + np.pi), shL=-18 * Sn(a), shR=14 * Sn(a), lean=6, tw=5 * Sn(a), hz=-5 * Sn(a))))
    N["move"] = wk; am = dict(st, hip=16, hipR=-14, kL=20, kR=8, shR=78, elR=10, shL=40, elL=80, lean=4, tw=6, hz=-6)
    N["windup"] = [sentinel(lp(dict(st, shR=5, elR=30, shL=5, elL=24), am, .5)), sentinel(dict(am, chg=1.6)), sentinel(dict(am, chg=2.6))]
    N["attack"] = [sentinel(dict(am, rec=4, lean=-4, chg=.6)), sentinel(dict(am, rec=2.5, lean=-2)), sentinel(am)]
    N["hurt"] = [sentinel(dict(st, lean=-16, hx=-14, shL=-20, shR=-14, dy=-2)), sentinel(dict(st, lean=-6, hx=-4, kL=20, kR=20))]
    dn = dict(hip=40, hipR=34, kL=88, kR=80, lean=24, hx=26, shL=10, shR=14)
    N["disabled"] = [sentinel(lp(st, dn, .5)), sentinel(dn), sentinel(dict(dn, lean=36, hx=34)), tumble(sentinel(dict(dn, lean=30, hx=30)), .55, 1, 2), tumble(sentinel(dict(dn, lean=20, hx=20)), 1, 1, 4)]
    o["sentinel"] = (N, 80, 80, 40, 60)
    U = {}; st = dict(hip=8, hipR=-4, kL=14, kR=12, lean=8)
    U["idle"] = [brute(dict(st, dz=.6 * Sn(PI2 * i / 4), shL=8 + 2 * Sn(PI2 * i / 4), shR=8 + 2 * Sn(PI2 * i / 4), hz=(0, 8, 0, -8)[i])) for i in range(4)]
    wk = []
    for i in range(8):
        a = PI2 * i / 8; k = lambda t: 10 + 36 * max(0, C(t)); wk.append(brute(dict(hip=22 * Sn(a), hipR=-22 * Sn(a), kL=k(a), kR=k(a + np.pi), shL=8 - 20 * Sn(a), shR=8 + 20 * Sn(a), lean=12, side=4 * Sn(a), tw=6 * Sn(a), hz=-6 * Sn(a))))
    U["move"] = wk
    up = dict(hip=10, hipR=-10, kL=16, kR=16, lean=-10, shL=150, shR=150, elL=30, elR=30, roL=4, roR=4, hx=-6); dw = dict(hip=34, hipR=20, kL=52, kR=44, lean=34, shL=58, shR=58, elL=8, elR=8, roL=2, roR=2, dy=3)
    U["windup"] = [brute(lp(dict(st, shL=8, shR=8, elL=26, elR=26, roL=14, roR=14), up, t)) for t in (.35, .7, 1, 1.04)]
    U["attack"] = [brute(lp(up, dw, .6)), brute(dw), brute(dict(dw, lean=32)), brute(lp(dw, dict(st, shL=8, shR=8, elL=26, elR=26), .5))]
    cg = dict(hip=20, hipR=-16, kL=34, kR=20, lean=34, shL=-30, shR=-30, elL=70, elR=70, roL=26, roR=26, hx=-22)
    U["crouch"] = [brute(lp(dict(st, shL=8, shR=8, elL=26, elR=26, roL=14, roR=14), cg, .6)), brute(cg)]
    U["charge"] = [brute(dict(cg, hip=34 * Sn(a), hipR=-34 * Sn(a), kL=12 + 46 * max(0, C(a)), kR=12 + 46 * max(0, C(a + np.pi)), side=3 * Sn(a))) for a in (0, np.pi / 2, np.pi, 3 * np.pi / 2)]
    sn = dict(hip=30, hipR=24, kL=58, kR=50, lean=16, shL=-6, shR=-6, elL=20, elR=20, roL=22, roR=22, hx=16)
    U["stun"] = [brute(dict(sn, open=(.4, 1, 1, 1)[i], side=(3, 1.5, -1.5, 0)[i], hz=(0, 8, 0, -8)[i])) for i in range(4)]
    U["hurt"] = [brute(dict(st, lean=-6, hx=-12, open=.0)), brute(dict(st, lean=2, hx=-4))]
    dn = dict(hip=52, hipR=46, kL=104, kR=98, lean=26, shL=6, shR=2, elL=18, elR=14, roL=26, roR=26, hx=30, open=1)
    U["disabled"] = [brute(dict(sn, open=1, lean=-8, hx=-20)), brute(lp(sn, dn, .5)), brute(dn), brute(dict(dn, lean=40, hx=40)), brute(dict(dn, lean=50, hx=46, dy=2)), brute(dict(dn, lean=52, hx=48, dy=2, dz=-.6))]
    o["brute"] = (U, 144, 128, 72, 100)
    return o


def rframe(mesh, d, w, h, ox, oy, seed=3):
    X = R("z", -45 * d); c = Mesh(); c.merge(mesh, X)
    return render(c, w, h, ox, oy, "char", space="object", min_cov=7, inner=1.7, soft=1.3, ambient=.32, seed=seed)


if __name__ == "__main__":
    import sys
    for n, (A, w, h, ox, oy) in sets().items():
        contact([rframe(A["idle"][0], d, w, h, ox, oy) for d in range(8)], f"{sys.argv[1]}/{n}.png", 3, 8)
        fr = [f for a in A.values() for f in a]
        contact([rframe(f, 1, w, h, ox, oy) for f in fr], f"{sys.argv[1]}/{n}_an.png", 3 if n != "brute" else 2, 12)
