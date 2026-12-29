"""Ekosistem musuh v2: mesin pemburu HELIX, mutan VERDANT, hibrida, dan bos.

Aturan rupa: mesin = keramik retak + sambungan gelap; mutan = kulit kayu, lumut, tulang, spora; hibrida = zirah mesin yang dibelah akar.
Mata selalu ramp 'glow' (sian) supaya shader di dalam game bisa menukarnya (tenang, curiga, memburu).
"""
from functools import lru_cache
import numpy as np
from render import *
from robots import C, Sn, PI2, leg2, lp, tumble, sentinel, brute
import env_kit  # palet lingkungan

mat("flesh", ["#2a1c2c", "#4a2f41", "#6e4853", "#946a66", "#bd9580"], noise=.16, line="#170f1a", moss=.12, spec=.12)
mat("fleshD", ["#1c1523", "#33243a", "#4f384c", "#6d505c", "#8d6d6c"], noise=.18, line="#120c17", moss=.22)
mat("barkM", ["#221a20", "#3a2b2a", "#584234", "#7a5f45", "#a08463"], noise=.24, moss=.30, line="#140f14", pattern="plank")
mat("root", ["#251b22", "#45312d", "#684a38", "#8d6a49", "#b48f63"], noise=.18, moss=.22, line="#150e14")
mat("mossM", ["#14272a", "#21423a", "#35633f", "#558a45", "#8bb552"], noise=.10, pattern="leaf", line="#0d191c")
mat("mossL", ["#1f3f36", "#3a6a3f", "#62994a", "#97c559", "#d2e880"], pattern="leaf", line="#12261f")
mat("boneM", ["#4d4350", "#857a78", "#b8ad9b", "#e0d8bf", "#f8f3df"], noise=.10, line="#241d28", spec=.06)
mat("spore", ["#7a8f2a", "#b7d440", "#e6f57c", "#fbffd0"], emit=True, line="#37441a")
mat("capR", ["#3c1a35", "#6b2a4d", "#9e4262", "#cd6c74", "#efa98f"], noise=.12, line="#1f0e1f", spec=.1)
mat("petalI", ["#5b1f3f", "#92324f", "#c9555c", "#ee8b72", "#ffc79a"], noise=.1, line="#2c0f22")
mat("steelM", ["#23293a", "#3f4a60", "#667488", "#97a5ae", "#cdd8d6"], rust=.30, moss=.16, noise=.12, line="#121624", spec=.2)
mat("cable", ["#12131d", "#20222f", "#34374a", "#4d5267"], line="#090a11", spec=.3)
mat("saintW", ["#4a4358", "#83798a", "#b9afae", "#e6dfcd", "#fffbe9"], rust=.12, noise=.08, line="#221d2e", spec=.12)
mat("goldM", ["#5a3520", "#93602a", "#cf9a3b", "#f2cb62", "#fff0a8"], line="#2a1812", spec=.25, rust=.14)
mat("veilM", ["#1b2547", "#2c4170", "#47679a", "#74a0c4", "#b4d8e4"], line="#0f1530", noise=.06)


def tuft(m, M, r, n=7, seed=0, mt="mossM", flat=.7):
    """Gumpalan lumut dari bola-bola kecil."""
    g = np.random.default_rng(seed); part = m.new_part()
    m.add(ball(), mt, M @ S(r, r, r * flat), part)
    for k in range(n):
        a = k / n * PI2 + g.uniform(-.3, .3); q = r * g.uniform(.6, .95)
        m.add(ball(8, 10), "mossL" if k % 3 == 0 else mt, M @ T(C(a) * q, Sn(a) * q, g.uniform(-.1, .45) * r) @ S(r * g.uniform(.3, .5)), m.new_part() if k % 3 == 0 else part)


def shroom(m, M, h, r, mt="capR", stem="boneM"):
    m.add(tube([(0, 0, 0), (0, 0, h)], [r * .34, r * .26], 7), stem, M); p = m.new_part()
    m.add(lathe([(0, r * .75), (r * .55, r * .6), (r, .1), (r * .9, -.4), (0, -.2)], 12), mt, M @ T(0, 0, h), p)


def vine(m, M, pts, r0, r1=.4, mt="root"):
    n = len(pts); m.add(tube(pts, list(np.linspace(r0, r1, n)), 8), mt, M)


def quad(m, B, hips, z, ph, amp, r, mts, reach=(3.4, 0), lift=4.0, spl=0, knee=.55, back=2.2, gait=(0, np.pi, np.pi, 0), claw=None):
    """Empat kaki: hips = [(x, y)] depan kiri, depan kanan, belakang kiri, belakang kanan."""
    for k, (x, y) in enumerate(hips):
        t = ph + gait[k]; sx = 1 if x > 0 else -1; st = Sn(t) * reach[0] * amp; up = max(0, C(t)) * lift * amp
        front = y > 0; foot = (x + sx * (1.2 + spl), y + st + reach[1], .8 + up); bend = -back if front else back * 1.5
        leg2(m, T(0, 0, 0), (x, y, z), (x + sx * (1.6 + spl * .6), y + st * .4 + bend, z * knee + up * .7), foot, r, mts)
        if claw: m.add(ball(8, 10), claw, T(foot[0], foot[1] + 1.4, .9 + up) @ S(r * 1.15, r * 1.7, r * .7), m.new_part())


# ---------------------------------------------------------------- mesin HELIX
def hound(p):
    m = Mesh(); z = 13 + p.get("z", 0); dy = p.get("dy", 0); B = T(0, dy, z) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0))
    m.add(tube([(0, -10, -.5), (0, -4, 1.5), (0, 3, 1.2), (0, 8, .4)], [2.8, 3.4, 4.6, 3.2], 10), "joint", B)
    bp = m.new_part(); m.add(ball(), "ceram", B @ T(0, 4.4, 2.2) @ S(5.8, 6.4, 5.0), bp)
    m.add(ball(), "steelM", B @ T(0, -8, 1.8) @ S(4.8, 5.2, 4.2), m.new_part())
    for k in range(4): m.add(box(), "hazard", B @ T(0, 4 - k * 4.6, 5.4 - k * .5) @ R("x", -28) @ S(2.0, 2.6, 3.6), m.new_part())
    nk = B @ T(0, 9.5, 3.2) @ R("x", p.get("hx", 0)); m.add(tube([(0, -3, -1), (0, 3, 2.2)], [2.8, 2.2], 8), "cable", nk)
    hd = nk @ T(0, 5.0, 2.8); hp = m.new_part(); m.add(ball(), "ceram", hd @ S(3.7, 4.4, 3.2), hp); m.add(box(), "joint", hd @ T(0, 4.6, -1.6) @ S(4.2, 5.2, 2.0), m.new_part())
    j = p.get("jaw", 0); m.add(box(), "metal", hd @ T(0, 4.4, -2.6 - j) @ R("x", j * 9) @ S(3.6, 5.6, 1.4), m.new_part())
    m.add(box(), "glow", hd @ T(0, 3.2, .8) @ S(5.2, 1.8, 1.4), m.new_part())
    for sx in (-1, 1): m.add(tube([(sx * 2.4, -1.4, 2.2), (sx * 3.6, -4.4, 6.4)], [1.0, .3], 6), "joint", hd, m.new_part())
    w = p.get("tail", 0); vine(m, B, [(0, -12, 2), (w * .5, -16, 5), (w, -20, 7.5), (w * 1.4, -23, 7)], 1.1, .5, "cable")
    quad(m, B, [(-4.6, 6 + dy), (4.6, 6 + dy), (-4.2, -8 + dy), (4.2, -8 + dy)], z, p.get("ph", 0), p.get("amp", 0), 1.7, ("joint", "steelM"), (5.4, p.get("rc", 0)), 4.4, p.get("spl", 0), .52, 2.4,
         p.get("gait", (0, .6, np.pi, np.pi + .6)), "joint")
    return m


def bulwark(p):
    m = Mesh(); H = p.get("hip", 8); le = p.get("lean", 6)
    hz = 15.5 + p.get("dz", 0); root = T(0, p.get("dy", 0), hz)
    for sx, h, k in ((-1, H, p.get("kL", 16)), (1, p.get("hipR", -6), p.get("kR", 14))):
        A = root @ T(sx * 6.4, 0, 0) @ R("x", h); m.add(limb(2.9, 2.4, 7), "joint", A); m.add(box(), "ceramB", A @ T(0, 1.2, -6.6) @ S(6.6, 6.2, 6), m.new_part())
        K = A @ T(0, 0, -7) @ R("x", -k); m.add(tube([(0, 0, 1), (0, 1, -3), (0, 0, -6.8)], [3.2, 4.2, 3.6], 9), "ceramB", K); m.add(box(), "hazard", K @ T(0, 2.4, -8.6) @ R("x", k - h) @ S(7.4, 10.4, 2.6), m.new_part())
    sp = root @ R("x", -le) @ R("z", p.get("tw", 0)); m.add(lathe([(0, -2), (6, -1.4), (7, 2), (0, 4)], 12, .8), "joint", sp)
    m.add(lathe([(0, 2), (7.6, 3), (12.4, 9), (12.8, 15), (9, 20), (0, 21)], 14, .74), "ceramB", sp, m.new_part())
    m.add(box(), "joint", sp @ T(0, -9.6, 7) @ S(12, 6, 9), m.new_part())
    for sx in (-1, 1): m.add(tube([(sx * 3.4, -11, 14), (sx * 3.8, -12.6, 21)], [1.7, 1.9], 8), "joint", sp, m.new_part())
    m.add(ball(), "glow", sp @ T(0, -12.6, 11) @ S(2.6, 1.4, 2.6), m.new_part())  # inti di punggung: titik lemah
    hd = sp @ T(0, 4.6, 19) @ R("z", p.get("hz", 0)) @ R("x", -p.get("hx", 0)); m.add(lathe([(0, -1), (4.4, 0), (4.8, 3), (3.4, 5.4), (0, 6)], 12, .95), "ceramB", hd, m.new_part()); m.add(box(), "glow", hd @ T(0, 4.0, 1.8) @ S(5.8, 1.5, 1.4), m.new_part())
    # lengan kanan: palu
    A = sp @ T(13.4, 0, 15) @ R("x", p.get("shR", 10)) @ R("y", -12); m.add(ball(), "ceramB", A @ S(5.4, 5.2, 5), m.new_part()); m.add(limb(2.6, 2.4, 8), "joint", A); E = A @ T(0, 0, -8) @ R("x", p.get("elR", 30))
    m.add(tube([(0, 0, 0), (0, 0, -4), (0, 0, -9)], [3.0, 4.4, 4.0], 10), "ceramB", E); m.add(box(), "steelD", E @ T(0, 0, -14.4) @ S(8.6, 8.6, 6.4), m.new_part())
    # lengan kiri + perisai
    s = p.get("sh", 0)  # 0 = terangkat menutup badan, 1 = turun ke samping
    A = sp @ T(-13.0, 0, 15) @ R("x", 46 - s * 40) @ R("y", 6); m.add(ball(), "ceramB", A @ S(5.0, 5, 4.8), m.new_part()); m.add(limb(2.6, 2.4, 8), "joint", A)
    Sg = sp @ T(-3.2 - s * 13, 14.5 - s * 7.5, 4 - s * 7) @ R("z", s * 62) @ R("x", -6 + s * 10); part = m.new_part()
    rows = []
    for zz in np.linspace(-13, 17, 9):
        half = 12.6 - max(0, abs(zz - 2) - 10) * .75; rows.append([(x, 3.4 - (x / 13) ** 2 * 5.4, zz) for x in np.linspace(-half, half, 9)])
    m.add(sheet(rows), "ceram", Sg, part); m.add(sheet([[(x, y - 1.6, z_) for x, y, z_ in r] for r in rows]), "joint", Sg, m.new_part())
    m.add(box(), "hazard", Sg @ T(0, 3.2, -9.6) @ S(13, 1.6, 3.2), m.new_part()); m.add(box(), "steelM", Sg @ T(0, 3.6, -3) @ S(3.4, 1.4, 15), m.new_part()); m.add(ball(), "glow", Sg @ T(0, 4.6, 8.4) @ S(1.7, .9, 1.7), m.new_part())
    return m


def weaver(p):
    m = Mesh(); z = 20 + p.get("z", 0); B = T(0, 0, z) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0))
    m.add(ball(), "ceram", B @ S(5.6, 6.2, 4.6), m.new_part()); m.add(ball(), "joint", B @ T(0, 0, -2) @ S(4.6, 5.2, 3.2), m.new_part())
    D = B @ T(0, -8.4, 1.5) @ R("y", 90) @ R("z", p.get("spin", 0)); m.add(cyl(), "steelM", D @ T(0, 0, -4.6) @ S(5.2, 5.2, 9.2), m.new_part())
    for q in (-5.4, 4.2): m.add(cyl(), "hazard", D @ T(0, 0, q) @ S(6.4, 6.4, 1.3), m.new_part())
    m.add(tube([(0, -4, 1), (0, -8, 1.5)], [1.6, 1.4], 7), "joint", B)
    hd = B @ T(0, 6.4, .6); m.add(ball(), "joint", hd @ S(3.8, 3.0, 2.8), m.new_part())
    for x, r in ((-2.0, 1.2), (0, 1.6), (2.0, 1.2)): m.add(ball(), "glow", hd @ T(x, 2.4, .6) @ S(r, 1.0, r), m.new_part())
    a = p.get("arm", 0)
    for sx in (-1, 1): m.add(tube([(sx * 3.4, 4, -1), (sx * 5.4, 9, -2 + a * 5), (sx * (2.0 + a * 2.4), 13 + a * 2, -5 + a * 10)], [1.2, 1.0, .4], 7), "metal", B, m.new_part())
    if p.get("wire"): m.add(tube([(-4, 14, 4), (0, 15, 2.2), (4, 14, 4)], [.5, .5, .5], 6), "glow", B)
    ph, amp, spl = p.get("ph", 0), p.get("amp", 0), p.get("spl", 0)
    for k, (sx, sy) in enumerate(((-1, 1), (1, 1), (-1, -1), (1, -1))):
        t = ph + (0, np.pi, np.pi, 0)[k]; st = Sn(t) * 4.4 * amp; up = max(0, C(t)) * 4.4 * amp
        leg2(m, T(0, 0, 0), (sx * 4, sy * 3.4, z - .6), (sx * (12.4 + spl), sy * 8.4 + st * .5, z + 8.6 + up * .6 - spl * .8), (sx * (16.4 + spl * 1.4), sy * 11.8 + st, .5 + up), 1.35, ("joint", "steelM"))
    return m


def reclaimer(p):
    m = Mesh(); z = 9 + p.get("z", 0); B = T(0, 0, z) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0)); tr = p.get("tr", 0)
    for sx in (-1, 1):
        m.add(box(), "joint", T(sx * 7.6, 0, .4) @ S(4.6, 17, 7.4), m.new_part())
        for k in range(5): m.add(box(), "steelM", T(sx * 7.6, -7.4 + ((k * 3.6 + tr) % 18), 7.6) @ S(5.2, 1.5, .9), m.new_part())
        for y in (-5, 0, 5): m.add(cyl(), "steelM", T(sx * 9.8, y, 3.8) @ R("y", 90) @ S(2.4, 2.4, .9), m.new_part())
    m.add(lathe([(0, -2), (7.4, -1.2), (8.6, 3), (7.6, 8.6), (4.8, 11.6), (0, 12.4)], 14, .95), "ceram", B, m.new_part())
    m.add(box(), "mossL", B @ T(0, 7.2, 2.4) @ S(2.0, 1.8, 6.0), m.new_part()); m.add(box(), "mossL", B @ T(0, 7.2, 4.4) @ S(6.0, 1.8, 2.0), m.new_part())
    hd = B @ T(0, 1.4, 13) @ R("z", p.get("hz", 0)); m.add(tube([(0, 0, -2), (0, 0, 2)], [1.5, 1.5], 8), "joint", hd); m.add(ball(), "ceram", hd @ T(0, 0, 4) @ S(4.4, 4.0, 3.2), m.new_part()); m.add(ball(), "glow", hd @ T(0, 3.2, 4.2) @ S(2.4, 1.4, 2.0), m.new_part())
    a = p.get("arm", 0)
    for sx in (-1, 1):
        A = B @ T(sx * 8.4, 1, 7) @ R("x", 28 + a * 46) @ R("y", -sx * 10); m.add(ball(), "hazard", A @ S(2.7), m.new_part()); m.add(limb(1.4, 1.2, 6), "joint", A); E = A @ T(0, 0, -6) @ R("x", 42 - a * 20); m.add(tube([(0, 0, 0), (0, 0, -6)], [1.4, 1.8], 8), "steelM", E)
        m.add(tube([(-1.4, 0, -6), (-2.2, 1, -9)], [.8, .4], 6), "metal", E); m.add(tube([(1.4, 0, -6), (2.2, 1, -9)], [.8, .4], 6), "metal", E)
        if a > .6: m.add(ball(), "glow", E @ T(0, .5, -9.6) @ S(1.5), m.new_part())
    m.add(tube([(0, -6, 9), (0, -8.4, 18)], [.7, .5], 6), "joint", B); m.add(ball(), "spore", B @ T(0, -8.4, 18.6) @ S(1.4), m.new_part())
    return m


# ---------------------------------------------------------------- mutan
def stalker(p):
    m = Mesh(); z = 14 + p.get("z", 0); dy = p.get("dy", 0); B = T(0, dy, z) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0))
    m.add(tube([(0, -11, -1.5), (0, -5, 1.4), (0, 2, 1.8), (0, 8, 0)], [2.6, 3.6, 4.8, 3.0], 11), "fleshD", B)
    for k in range(4): m.add(tube([(-4.4, 4 - k * 3.2, -1.5), (0, 3 - k * 3.2, -4.4), (4.4, 4 - k * 3.2, -1.5)], [.6, .7, .6], 6), "boneM", B, m.new_part())
    for k, (x, y, r) in enumerate(((0, 5, 5.6), (-2.6, -1, 4.6), (2.4, -5, 4.4), (0, -10, 3.6))): tuft(m, B @ T(x, y, 3.4), r, 7, k + 3)
    nk = B @ T(0, 9, 1.4) @ R("x", p.get("hx", 0)); m.add(tube([(0, -3, 0), (0, 4, 1.0)], [2.8, 2.0], 8), "flesh", nk)
    hd = nk @ T(0, 6.6, 1.4); hp = m.new_part(); m.add(tube([(0, -3.4, .8), (0, 0, 1.2), (0, 5.4, -1.0)], [2.6, 3.3, 1.3], 10), "boneM", hd, hp)
    j = p.get("jaw", 0); m.add(tube([(0, 0, -1.2 - j * .4), (0, 5.2, -2.8 - j)], [1.7, .8], 8), "boneM", hd, m.new_part())
    for sx in (-1, 1):
        m.add(ball(), "glow", hd @ T(sx * 2.0, 1.6, 1.8) @ S(1.1, 1.2, 1.0), m.new_part()); vine(m, hd, [(sx * 2, -2, 2.6), (sx * 5.0, -4, 7), (sx * 5.6, -7, 11)], 1.0, .3)
        m.add(ball(8, 10), "mossL", hd @ T(sx * 5.2, -5, 8.4) @ S(1.7), m.new_part())
    w = p.get("tail", 0); vine(m, B, [(0, -12, 0), (w * .6, -17, 1), (w * 1.2, -22, 4), (w, -26, 8)], 1.7, .5); m.add(ball(8, 10), "mossL", B @ T(w, -26, 8) @ S(1.9), m.new_part())
    quad(m, B, [(-4.8, 6 + dy), (4.8, 6 + dy), (-4.2, -9 + dy), (4.2, -9 + dy)], z, p.get("ph", 0), p.get("amp", 0), 1.8, ("fleshD", "barkM"), (6.0, p.get("rc", 0)), 4.6, p.get("spl", 0), .62, 3.0, claw="boneM")
    return m


def stalker_bush(k):
    """Menyamar: gundukan semak dengan mata yang sesekali mengintip."""
    m = Mesh(); s = 1 + .03 * Sn(k * 1.6)
    for i, (x, y, z, r) in enumerate(((0, 0, 5, 9.4), (-8, 1, 4, 6.6), (8, -1, 4.4, 7), (-2, 5, 3.4, 6.4), (4, 5, 3.4, 5.6), (0, -4, 10, 6.4))): tuft(m, T(x * s, y, z * s), r * s, 9, i + 11, "mossM", .82)
    for x, y, z in ((-9, 4, 9), (7, 5, 10), (1, 8, 6)): shroom(m, T(x, y, z - 4), 4, 1.8)
    vine(m, T(0, 0, 0), [(-3, -2, 12), (-6, -3, 18), (-5, -4, 22)], .9, .3)
    if k in (2, 3):
        for sx in (-1, 1): m.add(ball(), "glow", T(sx * 2.4, 11.4, 6.4) @ S(1.3, .9, 1.0 if k == 2 else .5), m.new_part())
    return m


def grazer(p):
    m = Mesh(); z = 27 + p.get("z", 0); dy = p.get("dy", 0); B = T(0, dy, z) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0))
    m.add(tube([(0, -18, -1), (0, -9, 3), (0, 2, 4.6), (0, 12, 2)], [5.4, 7.6, 9.4, 6.4], 13), "fleshD", B)
    # rongga dada: tulang rusuk di atas cahaya spora
    m.add(ball(), "spore", B @ T(0, 2, -3.0) @ S(6.4, 7.4, 4.4), m.new_part())
    for k in range(5):
        y = 9 - k * 4.0
        for sx in (-1, 1): m.add(tube([(sx * 7.8, y, 4), (sx * 9.6, y + .8, -2), (sx * 5.0, y + 1.2, -7.6)], [1.3, 1.3, .7], 7), "boneM", B, m.new_part())
    for k, (x, y, r) in enumerate(((0, 6, 9.4), (-4, -4, 7.6), (4, -10, 7), (0, -17, 5.4))): tuft(m, B @ T(x, y, 9.4 - k * .9), r, 9, k + 31, "mossM", .55)
    for x, y, h, r in ((-6, 0, 5, 3), (5, -6, 6, 3.6), (2, 9, 4, 2.6)): shroom(m, B @ T(x, y, 10), h, r)
    nk = B @ T(0, 13, 4) @ R("x", p.get("hx", 0)); m.add(tube([(0, -4, -1), (0, 4, 2.6), (0, 9, 4)], [6.0, 4.8, 3.8], 11), "flesh", nk); tuft(m, nk @ T(0, 3, -3), 5.0, 7, 44)
    hd = nk @ T(0, 11.6, 3.6); m.add(tube([(0, -4, 1.4), (0, 1, 1.6), (0, 8, -2.6), (0, 11.4, -4)], [3.8, 4.6, 3.0, 2.2], 12), "boneM", hd, m.new_part())
    for sx in (-1, 1):
        m.add(ball(), "glow", hd @ T(sx * 3.2, 2.4, 1.8) @ S(1.3, 1.6, 1.2), m.new_part()); m.add(ball(), "joint", hd @ T(sx * 1.2, 11.2, -3.0) @ S(.8), m.new_part())
        an = [(sx * 3, -2, 4), (sx * 9, -4, 9), (sx * 15, -3, 17), (sx * 17, -1, 24)]; vine(m, hd, an, 2.0, .7, "barkM")
        vine(m, hd, [an[1], (sx * 10, 2, 15), (sx * 9, 4, 20)], 1.4, .5, "barkM"); vine(m, hd, [an[2], (sx * 20, 1, 19), (sx * 23, 2, 23)], 1.2, .5, "barkM")
        tuft(m, hd @ T(sx * 13.4, -3, 15), 2.8, 5, 50 + sx, "mossL")
    quad(m, B, [(-7, 9 + dy), (7, 9 + dy), (-6, -14 + dy), (6, -14 + dy)], z, p.get("ph", 0), p.get("amp", 0), 3.0, ("fleshD", "barkM"), (6.4, p.get("rc", 0)), 6.0, p.get("spl", 0), .52, 2.8, claw="joint")
    return m


def sporeling(p):
    m = Mesh(); z = 4.6 + p.get("z", 0); q = p.get("sq", 0); B = T(0, p.get("dy", 0), z) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0))
    m.add(ball(), "boneM", B @ T(0, .6, 3.4) @ S(5.0 + q, 4.8 + q, 5.6 - q), m.new_part())
    for sx in (-1, 1): m.add(ball(), "joint", B @ T(sx * 2.2, 4.2, 3.4) @ S(1.7, 1.2, 2.0), m.new_part()); m.add(ball(), "glow", B @ T(sx * 2.2, 5.0, 3.6) @ S(1.1, .8, 1.3), m.new_part())
    cp = m.new_part(); C0 = B @ T(0, -1.6, 9.4 - q * .8) @ R("x", 14); m.add(lathe([(0, 6.6 - q), (3.4, 5.8 - q), (6.6 + q, 2.6), (7.6 + q, .2), (6.4 + q, -.6), (0, .6)], 16), "capR", C0, cp)
    for a, r, k in ((1.3, 4.2, 1.6), (2.7, 4.8, 1.3), (.1, 5.0, 1.3), (4.4, 4.0, 1.5), (0, 0, 1.7)): m.add(ball(8, 10), "boneM", C0 @ T(C(a) * r, Sn(a) * r, 6.0 - q - r * r * .13) @ S(k, k, .9), m.new_part())
    ph, amp = p.get("ph", 0), p.get("amp", 0)
    for sx in (-1, 1):
        t = ph + (np.pi if sx > 0 else 0); m.add(tube([(sx * 2.4, 0, z), (sx * 3.2, Sn(t) * 2.4 * amp, .6 + max(0, C(t)) * 1.8 * amp)], [1.5, 1.7], 7), "root", T(0, p.get("dy", 0), 0), m.new_part())
    return m


def rift(p):
    m = Mesh(); z = 9 + p.get("z", 0); dy = p.get("dy", 0); B = T(0, dy, z) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0))
    m.add(tube([(0, -10, 0), (0, -4, 2.2), (0, 3, 2.4), (0, 8, 1)], [2.4, 3.6, 4.4, 2.6], 11), "flesh", B)
    for k in range(6): m.add(ball(8, 10), "boneM", B @ T(0, 6 - k * 3.0, 6.2 - abs(k - 2) * .7) @ S(1.2, 1.4, 1.5), m.new_part())
    tuft(m, B @ T(0, -6, 3), 3.4, 6, 71)
    hd = B @ T(0, 10.6, 2.0) @ R("x", p.get("hx", 0)); m.add(ball(), "flesh", hd @ S(3.4, 4.0, 3.2), m.new_part())
    j = p.get("jaw", 0)  # rahang membelah empat seperti kelopak
    for a in (45, 135, 225, 315):
        d = np.radians(a); x, zz = C(d), Sn(d); m.add(tube([(x * 1.4, 2.4, zz * 1.4), (x * (2.2 + j), 5.4, zz * (2.0 + j)), (x * (.6 + j * 1.4), 8.4 - j, zz * (.6 + j * 1.2))], [1.5, 1.2, .3], 7), "petalI" if j > .4 else "flesh", hd, m.new_part())
    if j > .4: m.add(ball(), "spore", hd @ T(0, 3.4, 0) @ S(1.7), m.new_part())
    for sx in (-1, 1): m.add(ball(), "glow", hd @ T(sx * 2.2, 1.4, 2.2) @ S(.9, 1.0, .8), m.new_part())
    ph, amp, spl, cl = p.get("ph", 0), p.get("amp", 0), p.get("spl", 0), p.get("claw", 0)
    for k, (ay, sp) in enumerate(((6, 9), (0, 0), (-6, -9))):
        for sx in (-1, 1):
            t = ph + (np.pi if (k + (sx > 0)) % 2 else 0); st = Sn(t) * 4.4 * amp; up = max(0, C(t)) * 3.6 * amp
            if k == 0 and cl: leg2(m, T(0, 0, 0), (sx * 4, ay + dy, z + 1), (sx * 10, ay + dy + 5, z + 8 * cl), (sx * (6 - cl * 2), ay + dy + 15, 3 + cl * 9), 1.5, ("fleshD", "boneM"))
            else: leg2(m, T(0, 0, 0), (sx * 3.6, ay * .8 + dy, z + .6), (sx * (11 + spl * .5), ay + sp * .4 + st * .5 + dy * .6, z + 7.4 + up * .6 - spl * .7), (sx * (17 + spl), ay + sp + st, .5 + up), 1.5, ("fleshD", "boneM"))
    return m


def matriarch(p):
    m = Mesh(); sw = p.get("sw", 0); op = p.get("op", 0); B = T(0, 0, 0)
    g = np.random.default_rng(5)
    for k in range(11):  # akar menjalar
        a = k / 11 * PI2 + .2; L = 26 + g.uniform(-4, 8); vine(m, B, [(C(a) * 6, Sn(a) * 5, 8), (C(a) * L * .5, Sn(a) * L * .4, 6 + 2 * Sn(k + sw)), (C(a + .2) * L * .85, Sn(a + .2) * L * .6, 1.6), (C(a + .3) * L * 1.1, Sn(a + .3) * L * .72, .8)], 3.4, .7)
    m.add(lathe([(0, 2), (12, 3), (14.5, 10), (10, 19), (5.5, 26), (4.6, 33), (0, 34)], 16, .85), "barkM", B, m.new_part())
    for k in range(9):  # kelopak rok
        a = k / 9 * PI2; q = 13 + op * 4; m.add(sheet([[(C(a + d) * r, Sn(a + d) * r * .8, zz) for d in np.linspace(-.36, .36, 5) * (1 - .55 * u)] for u, r, zz in ((0, 6, 22), (.35, q * .85, 23 + op * 2), (.7, q * 1.15, 17 + op * 5), (1, q * 1.3, 11 + op * 7))]), "petalI" if k % 2 else "capR", B, m.new_part())
    T1 = B @ T(sw * 1.2, 0, 32) @ R("y", sw * 2.2) @ R("x", -p.get("lean", 0)); m.add(tube([(0, 0, -2), (0, 0, 5), (0, .8, 11), (0, 0, 15)], [4.4, 5.0, 6.4, 3.4], 12), "flesh", T1)
    m.add(ball(), "spore", T1 @ T(0, 4.6, 8.4) @ S(2.6 + op * 1.2, 1.8, 2.8 + op * 1.2), m.new_part())
    hd = T1 @ T(0, 1, 19) @ R("x", p.get("hx", 0)); m.add(ball(), "boneM", hd @ S(4.6, 4.4, 5.6), m.new_part()); m.add(box(), "fleshD", hd @ T(0, 3.6, -4.6) @ S(2.8, 2.0, 1.6 + op * 2.2), m.new_part())
    for sx in (-1, 1): m.add(ball(), "glow", hd @ T(sx * 1.9, 3.8, .4) @ S(1.15, .8, 1.5), m.new_part())
    for k in range(9):  # mahkota duri dan daun
        a = np.radians(-100 + k * 25 + 90); vine(m, hd, [(C(a) * 3.6, -1, Sn(a) * 4.4), (C(a) * 8, -2, Sn(a) * 8.6), (C(a) * 12.6, -2, Sn(a) * 13.4 + 1)], 1.6, .3, "barkM")
        m.add(ball(8, 10), "mossL" if k % 2 else "mossM", hd @ T(C(a) * 9.4, -2.6, Sn(a) * 10) @ S(2.8, 1.6, 2.8), m.new_part())
    for sx in (-1, 1):
        u = p.get("armL" if sx < 0 else "armR", 0); vine(m, T1, [(sx * 5, 0, 11), (sx * 13, 2, 9 + u * 9), (sx * 18, 6, 2 + u * 22), (sx * (17 - u * 4), 10 + u * 3, -6 + u * 34)], 2.6, 1.2)
        for q in (-1, 0, 1): vine(m, T1, [(sx * (17 - u * 4), 10 + u * 3, -6 + u * 34), (sx * (17 - u * 4) + q * 2.6, 12 + u * 2, -11 + u * 42)], 1.0, .2, "boneM")
    return m


# ---------------------------------------------------------------- hibrida
def bloom(p):
    m = Mesh(); z = 13 + p.get("z", 0); dy = p.get("dy", 0); op = p.get("op", 0); B = T(0, dy, z) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0))
    ph, amp = p.get("ph", 0), p.get("amp", 0)
    for k in range(3):  # tiga kaki mesin
        a = np.radians((90, 210, 330)[k]); t = ph + k * PI2 / 3; st = Sn(t) * 3.4 * amp; up = max(0, C(t)) * 3.6 * amp
        leg2(m, T(0, dy * .4, 0), (C(a) * 4, Sn(a) * 4, z), (C(a) * 12, Sn(a) * 11 + st * .5, z + 3 + up * .6), (C(a) * 15, Sn(a) * 13 + st, .8 + up), 2.4, ("joint", "steelM"))
    m.add(lathe([(0, -4), (5.4, -3), (7.6, 1), (6.4, 5), (0, 6)], 14), "joint", B, m.new_part()); m.add(lathe([(7.4, 0), (8.6, 1.4), (7.4, 3)], 16), "hazard", B, m.new_part())
    core = B @ T(0, 0, 12); m.add(ball(), "flesh", core @ S(4.6 + op, 4.6 + op, 5.4 + op), m.new_part()); m.add(ball(), "spore", core @ T(0, 2.8 + op, -2.2) @ S(2.6 + op * .8, 2.4, 2.0 + op), m.new_part())
    for sx in (-1, 1): m.add(ball(), "glow", core @ T(sx * 2.0, 4.6 + op * .6, 1.4) @ S(1.2, .9, 1.5), m.new_part())
    for ring, (n, L, off) in enumerate(((5, 20, 0), (5, 16, .628))):
        for k in range(n):
            a = k / n * PI2 + off + np.pi / 2; lean = op * (62 - ring * 12); M = B @ T(C(a) * 5.4, Sn(a) * 5.4, 3.4) @ R("z", np.degrees(a) - 90) @ R("x", -lean); W = 6.6 - ring * .8
            rows = [[(x, 2.6 * Sn(u * np.pi) - (x / W) ** 2 * 2.4 - u * 4.6 * (1 - op), u * L) for x in np.linspace(-1, 1, 5) * W * (.45 + 1.0 * u - 1.35 * u ** 3)] for u in np.linspace(0, 1, 7)]
            m.add(sheet(rows), "steelM", M, m.new_part()); m.add(sheet([[(x * .86, y - .9, z_ * .96) for x, y, z_ in r] for r in rows]), "petalI", M, m.new_part())
    for k in range(4): a = k * 1.6 + .5; vine(m, B, [(C(a) * 7, Sn(a) * 7, 2), (C(a) * 10, Sn(a) * 9, -4), (C(a + .5) * 9, Sn(a + .5) * 9, -10)], 1.3, .4)
    return m


def maw(p):
    m = Mesh(); z = 17 + p.get("z", 0); dy = p.get("dy", 0); j = p.get("jaw", .15); B = T(0, dy, z) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0))
    m.add(ball(), "fleshD", B @ T(0, -8, 1) @ S(11, 12, 10), m.new_part()); m.add(ball(), "steelM", B @ T(0, -11, 4) @ S(11.6, 10, 9.4), m.new_part())
    for k in range(3): m.add(tube([(-6 + k * 6, -14, 10), (-6 + k * 6, -17, 17)], [1.9, 2.3], 8), "joint", B, m.new_part())
    for up in (1, -1):  # rahang atas/bawah baja
        J = B @ T(0, -1, 1) @ R("x", up * j * 46 + (4 if up > 0 else -6)); part = m.new_part()
        m.add(tube([(0, -2, up * 3), (0, 8, up * 3.6), (0, 17, up * 2.6)], [10, 11.4, 6.4], 14, .55 if up > 0 else .5), "ceramB" if up > 0 else "steelM", J, part)
        for q in range(7):
            x = (q - 3) * 2.9; y = 18 - abs(q - 3) * 2.2; m.add(tube([(x, y, up * 1.4), (x * .96, y + .6, up * -3.6)], [1.3, .2], 6), "boneM", J, m.new_part())
        if up > 0:
            m.add(box(), "hazard", J @ T(0, 9, 8.2) @ S(9, 7, 1.6), m.new_part())
            for sx in (-1, 1): m.add(tube([(sx * 5, 3, 8), (sx * 7, 0, 14), (sx * 10, -2, 17)], [1.4, 2.2, 3.4], 9), "joint", J, m.new_part()); m.add(ball(), "glow", J @ T(sx * 10.2, -1.6, 17.6) @ S(1.7, 1.4, 1.2), m.new_part())
    m.add(ball(), "petalI", B @ T(0, 4, .5) @ S(7.6, 9, 2.2 + j * 3), m.new_part()); m.add(ball(), "spore", B @ T(0, -1, 0) @ S(3.4), m.new_part())
    tuft(m, B @ T(0, -13, 12), 6, 8, 88)
    ph, amp = p.get("ph", 0), p.get("amp", 0)
    for sx in (-1, 1):
        t = ph + (np.pi if sx > 0 else 0); st = Sn(t) * 5 * amp; up = max(0, C(t)) * 5 * amp
        leg2(m, T(0, dy, 0), (sx * 9, -9, z), (sx * 15.4, -13 + st * .4, z * .7 + up), (sx * 14, -7 + st, 1.4 + up), 3.6, ("fleshD", "steelM")); m.add(box(), "joint", T(sx * 14, -5 + st + dy, .4 + up) @ S(8, 11, 3), m.new_part())
        t += np.pi; st = Sn(t) * 4 * amp; up = max(0, C(t)) * 4 * amp; leg2(m, T(0, dy, 0), (sx * 10, 0, z - 2), (sx * 17, 3 + st * .5, z * .6 + up), (sx * 15.6, 8 + st, 1 + up), 2.4, ("fleshD", "boneM"))
    return m


def rootbound(p):
    m = Mesh(); z = 24 + p.get("z", 0); dy = p.get("dy", 0); ph, amp = p.get("ph", 0), p.get("amp", 0); B = T(0, dy, z) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0)) @ R("z", p.get("tw", 0))
    for k in range(6):  # kaki akar tebal
        a = np.radians(30 + k * 60); t = ph + (np.pi if k % 2 else 0); st = Sn(t) * 4 * amp; up = max(0, C(t)) * 4 * amp
        vine(m, T(0, dy, 0), [(C(a) * 5, Sn(a) * 4, z), (C(a) * 13, Sn(a) * 11 + st * .3, z * .78 + up), (C(a) * 17, Sn(a) * 14 + st, 5 + up), (C(a) * 21, Sn(a) * 17 + st, .8 + up)], 4.4, 1.3)
    m.add(lathe([(0, -3), (7, -2), (9, 3), (0, 5)], 14, .85), "barkM", B, m.new_part()); m.add(lathe([(0, 2), (9, 3.4), (13, 11), (13.6, 18), (9.6, 24), (0, 25)], 14, .8), "ceramB", B, m.new_part())
    for k in range(5): a = k * 1.3; vine(m, B, [(C(a) * 9, Sn(a) * 7, 0), (C(a + .5) * 14, Sn(a + .5) * 11.4, 10), (C(a + 1.1) * 12.6, Sn(a + 1.1) * 10.4, 19), (C(a + 1.6) * 7, Sn(a + 1.6) * 6, 25)], 2.0, .8)
    m.add(ball(), "spore", B @ T(0, 9.6, 12) @ S(3.4, 1.8, 3.8), m.new_part())
    hd = B @ T(0, 3, 26) @ R("x", -p.get("hx", 0)); m.add(lathe([(0, -1), (5, 0), (6, 3.6), (4.4, 7.4), (0, 8.4)], 12, .95), "ceramB", hd, m.new_part()); m.add(box(), "joint", hd @ T(0, 4.6, 2) @ S(9, 2.6, 3.4), m.new_part()); m.add(box(), "glow", hd @ T(0, 5.6, 2.8) @ S(6, 1.3, 1.6), m.new_part())
    for sx in (-1, 1): vine(m, hd, [(sx * 3, -1, 6), (sx * 8, -3, 12), (sx * 7, -4, 19)], 1.7, .4, "barkM"); tuft(m, hd @ T(sx * 7.6, -3, 14), 2.8, 5, 90 + sx, "mossL")
    A = B @ T(13.5, 1, 19) @ R("x", 78 + p.get("aim", 0)) ; m.add(ball(), "ceramB", B @ T(13.5, 0, 18) @ S(6, 5.6, 5.6), m.new_part()); rc = p.get("rec", 0)
    m.add(tube([(0, 0, 8 - 0), (0, 0, 0), (0, 0, -8), (0, 0, -12)], [3.6, 4.8, 4.6, 3.6], 12), "steelM", A, m.new_part()); m.add(tube([(0, 0, -10 + rc), (0, 0, -20 + rc)], [2.8, 2.6], 10), "joint", A, m.new_part()); m.add(tube([(0, 0, -18 + rc), (0, 0, -21 + rc)], [3.5, 3.5], 10), "hazard", A, m.new_part())
    if p.get("chg"): m.add(ball(), "glow", A @ T(0, 0, -22) @ S(p["chg"]), m.new_part())
    u = p.get("arm", 0); vine(m, B, [(-12, 0, 18), (-19, 3, 13 + u * 10), (-22, 8, 4 + u * 24), (-20, 13, -5 + u * 36)], 4.6, 1.8)
    for q in (-1, 0, 1): vine(m, B, [(-20, 13, -5 + u * 36), (-20 + q * 4, 16, -12 + u * 46)], 1.6, .3, "barkM")
    return m


def grafted(p):
    m = Mesh(); H = p.get("hip", 8); le = p.get("lean", 12); root = T(0, p.get("dy", 0), 17.5 + p.get("dz", 0)); op = p.get("op", 0)
    for sx, h, k in ((-1, H, p.get("kL", 16)), (1, p.get("hipR", -6), p.get("kR", 14))):
        mt = ("fleshD", "flesh") if sx < 0 else ("joint", "ceram")
        A = root @ T(sx * 4.6, 0, 0) @ R("x", h); m.add(limb(2.6, 2.0, 8), mt[0], A); K = A @ T(0, 0, -8) @ R("x", -k); m.add(tube([(0, 0, 1), (0, .8, -3), (0, 0, -8)], [2.6, 3.0, 2.0], 9), mt[1], K); m.add(box(), "joint", K @ T(0, 1.8, -10) @ R("x", k - h) @ S(5, 8.4, 2.2), m.new_part())
    sp = root @ R("x", -le) @ R("z", p.get("tw", 0)); m.add(tube([(0, 0, -1), (0, 0, 7), (0, 1, 14), (0, 0, 18)], [4.4, 5.0, 7.0, 4.0], 12), "flesh", sp)
    m.add(lathe([(0, 6), (6.4, 7), (8.4, 12), (6, 17), (0, 18)], 10, .9), "ceram", sp @ T(2.4, .4, 0), m.new_part())
    m.add(ball(), "capR", sp @ T(-5, -6, 15) @ S(6.4 + op * 1.6, 6 + op, 6.4 + op * 1.6), m.new_part())  # punuk spora
    for x, y, zz in ((-8, -8, 19), (-3, -10, 18), (-9, -5, 13), (-4, -6, 21)): m.add(ball(8, 10), "spore", sp @ T(x, y, zz) @ S(1.5 + op * .8), m.new_part())
    hd = sp @ T(1.4, 3, 20.4) @ R("x", -p.get("hx", 0)) @ R("y", 8); m.add(ball(), "boneM", hd @ T(0, 0, 2) @ S(3.9, 4.2, 4.6), m.new_part()); m.add(box(), "ceram", hd @ T(2.4, .8, -.6) @ S(4.6, 6.4, 6), m.new_part())
    for x in (-1.7, 2.2): m.add(ball(), "glow", hd @ T(x, 4.0, 2.2) @ S(1.25, .8, 1.25), m.new_part())
    for k in range(3): vine(m, hd, [(-2 + k, -2, 5), (-5 + k * 3, -5, 9), (-7 + k * 4, -8, 9)], .9, .3, "cable")
    # kiri bilah, kanan meriam
    A = sp @ T(-8.4, 0, 14.4) @ R("x", p.get("shL", 14)) @ R("y", 14); m.add(limb(2.6, 2.2, 8), "flesh", A); E = A @ T(0, 0, -8) @ R("x", p.get("elL", 40)); m.add(tube([(0, 0, 0), (0, 0, -5)], [2.4, 2.8], 9), "steelM", E)
    m.add(sheet([[(x * w_, y0 + (x * .2), zz) for x in (-1, 0, 1)] for w_, y0, zz in ((1.2, 0, -5), (1.5, 2.6, -10), (1.3, 4.6, -16), (.9, 5.6, -21), (.1, 5.6, -25))]), "metal", E, m.new_part())
    m.add(poly([(0, -2.4, -5), (0, 3.4, -5), (0, 7.4, -14), (0, 5.6, -25), (0, 2.4, -16)]), "metal", E, m.new_part())
    A = sp @ T(9.4, 0, 14.4) @ R("x", p.get("shR", 12)) @ R("y", -12); m.add(ball(), "ceram", A @ S(4.6, 4.4, 4.4), m.new_part()); m.add(limb(2.0, 1.8, 7), "joint", A); E = A @ T(0, 0, -7) @ R("x", p.get("elR", 34)); m.add(tube([(0, 0, 1), (0, 0, -3), (0, 0, -9)], [3.0, 4.0, 3.4], 10), "ceram", E)
    m.add(tube([(0, 0, -8), (0, 0, -14)], [2.0, 1.8], 9), "joint", E, m.new_part())
    if p.get("chg"): m.add(ball(), "glow", E @ T(0, 0, -15.6) @ S(p["chg"]), m.new_part())
    return m


def choir(p):
    m = Mesh(); z = 30 + p.get("z", 0); B = T(0, 0, z) @ R("y", p.get("roll", 0)) @ R("x", -p.get("tilt", 0)); s = p.get("sing", 0)
    m.add(lathe([(0, -10), (3, -8), (8, -2), (9.6, 5), (6, 11), (0, 12)], 16, .9), "ceram", B, m.new_part()); m.add(lathe([(7.4, -6), (8.4, -5), (7.4, -4)], 20), "goldM", B, m.new_part())
    f = B @ T(0, 9.0, 5); m.add(ball(), "saintW", f @ S(5.4, 2.6, 7), m.new_part())
    for sx in (-1, 1): m.add(ball(), "joint", f @ T(sx * 2.2, 2.0, 1.4) @ S(1.9, .9, 1.4), m.new_part()); m.add(ball(), "glow", f @ T(sx * 2.2, 2.9, 1.4) @ S(1.3, .6, .8), m.new_part())
    m.add(ball(), "joint", f @ T(0, 2.2, -3.2) @ S(1.3 + s * .5, .8, 1.0 + s * 2.0), m.new_part())
    for k in range(9):  # pipa organ
        a = np.radians(-80 + k * 20 + 90); L = 16 + 7 * Sn(k / 8 * np.pi); x, zz = C(a), Sn(a)
        m.add(tube([(x * 8, -4, 4 + zz * 5), (x * 12, -5, 8 + zz * 9), (x * 13.5, -5, 8 + zz * 9 + L * (.5 + .1 * s))], [2.0, 2.0, 2.6], 9), "goldM" if k % 2 else "steelM", B, m.new_part())
        m.add(ball(8, 10), "joint", B @ T(x * 13.5, -5, 8.4 + zz * 9 + L * (.5 + .1 * s)) @ S(2.0, 2.0, .9), m.new_part())
    for k in range(6):
        a = k / 6 * PI2 + .3; w = Sn(p.get("ph", 0) + k); vine(m, B, [(C(a) * 5, Sn(a) * 4, -6), (C(a) * 7 + w, Sn(a) * 5, -14), (C(a) * 6 + w * 2, Sn(a) * 5, -21), (C(a) * 8 + w * 3, Sn(a) * 6, -27)], 1.5, .4, "cable" if k % 2 else "root")
    return m


# ---------------------------------------------------------------- bos
def saint(p):
    """IRON SAINT: penjaga perakitan; rangka Brute berjubah kabel dengan lingkaran halo."""
    m = brute(p); q = Mesh(); K = lambda h, k: (R("x", h) @ T(0, 0, -12) @ R("x", -k) @ np.array([0, 0, -12, 1]))[2]
    hz = -min(K(p["hip"], p["kL"]), K(p["hipR"], p["kR"])) + 3.6; sp = T(0, p.get("dy", 0), hz + p.get("dz", 0)) @ R("y", p.get("side", 0)) @ R("x", -p.get("lean", 6)) @ R("z", p.get("tw", 0))
    halo = [(C(a) * 15, -4, 44 + Sn(a) * 15) for a in np.linspace(0, PI2, 25)]; q.add(tube(halo, [1.5] * 25, 8), "goldM", sp, q.new_part())
    for k in range(12): a = k / 12 * PI2; q.add(tube([(C(a) * 15, -4, 44 + Sn(a) * 15), (C(a) * (21 if k % 2 else 18), -4, 44 + Sn(a) * (21 if k % 2 else 18))], [1.5, .3], 6), "goldM", sp, q.new_part())
    rows = [[(x * w, -13 - 3 * abs(Sn(x * 5)) - u * 6, 30 - u * 33) for x in np.linspace(-1, 1, 11)] for u, w in ((0, 14), (.35, 18), (.7, 21), (1, 23))]; q.add(sheet(rows), "veilM", sp, q.new_part())
    q.add(box(), "saintW", sp @ T(0, 15.4, 27) @ S(20, 2.4, 5), q.new_part()); q.add(ball(), "saintW", sp @ T(0, 15.6, 39.4) @ S(5.6, 2.2, 7.0), q.new_part())
    for sx in (-1, 1): q.add(ball(), "glow", sp @ T(sx * 2.2, 17.4, 40) @ S(1.3, .8, .8), q.new_part())
    m.merge(q); return m


def greenmaw(p):
    m = Mesh(); sw = p.get("sw", 0); j = p.get("jaw", .2); rise = p.get("rise", 1); g = np.random.default_rng(8)
    for k in range(13):
        a = k / 13 * PI2 + .15; L = 50 + g.uniform(-6, 12); vine(m, T(), [(C(a) * 10, Sn(a) * 8, 10), (C(a) * L * .45, Sn(a) * L * .36, 11 + 3 * Sn(k * 2 + sw)), (C(a + .2) * L * .8, Sn(a + .2) * L * .55, 3), (C(a + .35) * L, Sn(a + .35) * L * .62, 1)], 6, 1.2)
    for k in range(7): a = k / 7 * PI2; tuft(m, T(C(a) * 22, Sn(a) * 15, 5), 8, 8, k + 120)
    neck = [(0, -4, 6), (sw * 2, -10, 24 * rise), (sw * 4, -4, 44 * rise), (sw * 5, 6, 52 * rise)]; m.add(tube(neck, [13, 10.5, 9, 9.5], 14), "barkM", T(), m.new_part())
    for k in range(5): z = 12 + k * 8; m.add(ball(8, 10), "capR" if k % 2 else "mossL", T(sw * k * .8 + (-9 if k % 2 else 8), -2, z * rise) @ S(4.2), m.new_part())
    hd = T(sw * 5, 8, 54 * rise + p.get("dz", 0)) @ R("x", -p.get("tilt", 0)) @ R("y", sw * 1.6)
    m.add(ball(), "spore", hd @ T(0, 6, 0) @ S(9, 9, 3 + j * 9), m.new_part())
    for up in (1, -1):
        J = hd @ T(0, -6, 0) @ R("x", up * j * 44); part = m.new_part()
        rows = [[(C(a) * W, y, up * (2 + Sn(a) * H)) for a in np.linspace(0, np.pi, 11)] for y, W, H in ((-2, 13, 9), (6, 21, 13), (16, 23, 13), (26, 18, 10), (33, 8, 5))]
        m.add(sheet(rows), "mossM" if up > 0 else "mossL", J, part); m.add(sheet([[(x * .93, y - .6, z * .86) for x, y, z in r] for r in rows]), "petalI", J, m.new_part())
        for q in range(11):
            a = np.radians(8 + q * 16.4); x, y = C(a) * 22, 14 + Sn(a) * 19; m.add(tube([(x, y, up * 2.4), (x * 1.06, y + 1.4, up * -7.4)], [1.9, .3], 6), "boneM", J, m.new_part())
        if up > 0:
            for sx in (-1, 1):
                for q in range(2): m.add(ball(), "glow", J @ T(sx * (8 + q * 5), 19 - q * 6, 14 - q * 1.6) @ S(2.5 - q * .7, 2.2, 2.0 - q * .5), m.new_part())
            for k in range(5): a = np.radians(20 + k * 35); vine(m, J, [(C(a) * 14, 0, 6 + Sn(a) * 6), (C(a) * 20, -6, 12 + Sn(a) * 12), (C(a) * 25, -8, 13 + Sn(a) * 20)], 2.4, .5, "barkM")
    for sx in (-1, 1):
        u = p.get("armL" if sx < 0 else "armR", 0); pts = [(sx * 14, 0, 14), (sx * 34, 2, 18 + u * 22), (sx * 48, 8, 12 + u * 38), (sx * (50 - u * 12), 16 + u * 6, 4 + u * 52)]; vine(m, T(), pts, 6, 2.4)
        for q in (-1, 0, 1): vine(m, T(), [pts[-1], (pts[-1][0] + q * 6, pts[-1][1] + 5, max(1, pts[-1][2] - 7 + u * 16))], 2.2, .3, "boneM")
        tuft(m, T(*pts[2]), 5, 6, 140 + sx, "mossL")
    return m


def motherspore(p):
    m = Mesh(); br = p.get("br", 0); op = p.get("op", 0); sw = p.get("sw", 0); g = np.random.default_rng(3)
    for k in range(12):
        a = k / 12 * PI2; L = 46 + g.uniform(-6, 10); vine(m, T(), [(C(a) * 14, Sn(a) * 10, 10), (C(a) * L * .6, Sn(a) * L * .4, 7 + 2 * Sn(k + sw)), (C(a + .2) * L, Sn(a + .2) * L * .6, 1)], 5, 1)
    m.add(lathe([(0, 1), (27, 2), (31 + br, 12), (25 + br, 26), (17, 40), (12, 58), (0, 66)], 20, .8), "fleshD", T(), m.new_part())
    for k in range(9):  # kantung spora
        a = np.radians(-20 + k * 27); r = 6.4 + (k * 7 % 4) + br * .8; m.add(ball(), "spore" if op > .4 or k % 3 == 0 else "capR", T(C(a) * 24, Sn(a) * 17, 13 + (k * 5 % 13)) @ S(r, r, r * 1.1), m.new_part())
    cap = T(sw * 2, -9, 66) @ R("y", sw * 2.4) @ R("x", -p.get("tilt", 0)); cp = m.new_part(); m.add(lathe([(0, 26 - op * 3), (13, 24 - op * 2), (27, 14), (36 + br, 2), (34 + br, -3), (18, 1), (0, 3)], 24, .8), "capR", cap, cp)
    for a, r, k in ((1.6, 16, 6), (.6, 22, 5), (2.6, 23, 5.4), (4.2, 14, 5), (5.4, 20, 4.4), (1.1, 29, 3.4), (2.1, 30, 3.6)): m.add(ball(), "boneM", cap @ T(C(a) * r, Sn(a) * r * .8, 25.4 - (r / 33) ** 2 * 18) @ S(k, k * .8, 1.6), m.new_part())
    for k in range(14): a = g.uniform(0, PI2); r = g.uniform(8, 29); m.add(ball(8, 10), "boneM" if k % 3 else "spore", cap @ T(C(a) * r, Sn(a) * r * .8, 25.4 - (r / 33) ** 2 * 18) @ S(g.uniform(2, 4), g.uniform(2, 4), 1.8), m.new_part())
    for k in range(15): a = np.radians(k * 24); vine(m, cap, [(C(a) * 31, Sn(a) * 24, -1), (C(a) * 32 + sw, Sn(a) * 25, -8 - k % 4 * 2), (C(a) * 31 + sw * 2, Sn(a) * 25, (-14 - k % 4 * 4) if abs(C(a)) > .45 or Sn(a) < 0 else -9)], 1.5, .4, "boneM")
    f = T(sw * 1.4, 19, 45) @ R("x", -p.get("hx", 0)); m.add(ball(), "saintW", f @ S(10, 4.6, 13), m.new_part())  # topeng pucat
    for sx in (-1, 1): m.add(ball(), "joint", f @ T(sx * 3.6, 3.6, 2) @ S(3.0, 1.4, 2.4), m.new_part()); m.add(ball(), "glow", f @ T(sx * 3.6, 4.9, 2) @ S(1.8, .8, 1.4), m.new_part()); m.add(tube([(sx * 3.6, 4.4, .4), (sx * 4, 4.2, -8)], [.7, .3], 6), "joint", f, m.new_part())
    m.add(ball(), "joint", f @ T(0, 3.8, -6) @ S(2.0 + op * 1.4, 1.2, 1.2 + op * 3.6), m.new_part())
    for sx in (-1, 1):
        u = p.get("armL" if sx < 0 else "armR", 0); pts = [(sx * 22, 6, 28), (sx * 38, 12, 26 + u * 18), (sx * 46, 20, 12 + u * 40), (sx * (44 - u * 10), 27, 3 + u * 56)]; vine(m, T(), pts, 6, 3, "flesh")
        for q in (-1.5, -.5, .5, 1.5): vine(m, T(), [pts[-1], (pts[-1][0] + q * 4, pts[-1][1] + 6, max(1, pts[-1][2] - 5 + u * 14))], 2, .3, "boneM")
    return m


def avatar(p):
    m = Mesh(); z = 40 + p.get("z", 0); sw = p.get("sw", 0); op = p.get("op", 0); B = T(0, 0, z) @ R("y", sw * 1.5) @ R("x", -p.get("tilt", 0))
    for r, w, n in ((40, 1.7, 41), (33, 1.0, 41)):  # halo ganda
        m.add(tube([(C(a) * r, -10, 30 + Sn(a) * r) for a in np.linspace(0, PI2, n)], [w] * n, 7), "goldM" if r > 35 else "ceram", B, m.new_part())
    for k in range(16):
        a = k / 16 * PI2 + p.get("rot", 0); r = 40; m.add(box(), "glow" if k % 4 == 0 else "goldM", B @ T(C(a) * r, -9, 30 + Sn(a) * r) @ R("y", -np.degrees(a)) @ S(5 if k % 4 else 6, 2, 2.4), m.new_part())
    rows = [[(x * w + sw * u * 3, -3 + 4 * C(x * 2.6) * (1 - u * .3) - 3 * abs(Sn(x * 7 + u * 2)), 22 - u * 56) for x in np.linspace(-1, 1, 15)] for u, w in ((0, 9), (.2, 11), (.5, 17), (.8, 22), (1, 25))]; m.add(sheet(rows), "veilM", B, m.new_part())  # jubah kabel
    for k in range(9): x = -16 + k * 4; vine(m, B, [(x * .4, 3, 4), (x * .8, 5, -12), (x * 1.1 + sw * 2, 4, -26), (x * 1.3 + sw * 4, 3, -36 - (k % 3) * 3)], 1.7, .5, "cable" if k % 2 else "root")
    m.add(lathe([(0, 0), (6, 1), (7.4, 8), (11, 18), (10, 25), (0, 27)], 16, .7), "saintW", B, m.new_part()); m.add(box(), "goldM", B @ T(0, 6.6, 17) @ S(15, 2, 2.4), m.new_part())
    m.add(ball(), "core", B @ T(0, 7.4 + op, 12) @ S(3.4 + op * 1.6, 1.8 + op, 3.8 + op * 1.6), m.new_part())
    for sx in (-1, 1): m.add(box(), "saintW", B @ T(sx * (2.6 + op * 5), 8.0, 7) @ R("z", -sx * op * 30) @ S(5, 1.4, 11), m.new_part())
    hd = B @ T(0, 1.5, 33) @ R("x", -p.get("hx", 0)); m.add(tube([(0, 0, -7), (0, 0, 0)], [2.6, 2.8], 9), "joint", hd); m.add(ball(), "joint", hd @ T(0, -1, 5) @ S(7.4, 7, 8.4), m.new_part()); m.add(ball(), "saintW", hd @ T(0, 2.4, 4) @ S(6.4, 5, 8), m.new_part())
    for sx in (-1, 1): m.add(ball(), "joint", hd @ T(sx * 2.8, 6.0, 4.6) @ S(2.3, 1.2, 1.5), m.new_part()); m.add(ball(), "glow", hd @ T(sx * 2.8, 7.2, 4.6) @ S(1.6, .7, .95), m.new_part())
    m.add(tube([(0, 7.4, 8), (0, 7.8, 1)], [.35, .5], 5), "goldM", hd, m.new_part())
    for k in range(9): a = np.radians(15 + k * 18.75); vine(m, hd, [(C(a) * 6, -3, 6 + Sn(a) * 6), (C(a) * 12, -6, 6 + Sn(a) * 13), (C(a) * 15, -7, 6 + Sn(a) * 19)], 1.5, .4, "goldM" if k % 2 == 0 else "root")
    for sx in (-1, 1):
        u = p.get("armL" if sx < 0 else "armR", 0); a0 = (sx * 11, 0, 23); a1 = (sx * (23 + u * 3), 2, 14 + u * 14); a2 = (sx * (27 + u * 8), 10 + u * 2, 4 + u * 40)
        m.add(ball(), "goldM", B @ T(*a0) @ S(4.6), m.new_part()); leg2(m, B, a0, a1, a2, 2.7, ("joint", "saintW"))
        for q in range(4): m.add(tube([a2, (a2[0] + (q - 1.5) * 2.4, a2[1] + 3, a2[2] + (7 if u > .4 else -6))], [1.0, .3], 6), "saintW", B, m.new_part())
        for q in range(3): a = np.radians(100 + sx * (38 + q * 24)); vine(m, B, [(sx * 6, -8, 22), (C(a) * 26 * 1.0, -12, 26 + Sn(a) * 16), (C(a) * 46, -12 + q, 22 + Sn(a) * 30 - q * 8)], 2.4, .6, "cable")
    return m


# ---------------------------------------------------------------- v3: Glassback, Pulse Eater, Rail Stalker, The Last Host
mat("glassC", ["#1d3340", "#356072", "#63a0a8", "#a9dcd6", "#effffb"], spec=.8, line="#0e1b26", bias=.04)
mat("glassD", ["#1a2230", "#2c4253", "#476a78", "#74a0a4", "#b4d8d2"], spec=.7, line="#0c121c")
mat("abyss", ["#050509", "#0c0b12", "#15131d", "#242030", "#4b4358"], spec=.55, noise=.10, line="#040408", gain=.92)
mat("abyssP", ["#0b0a11", "#171420", "#262130", "#3d3649", "#6d6379"], spec=.45, noise=.12, line="#07060c")
mat("fang", ["#6b5a62", "#a9988f", "#d9cbb6", "#f3e9d2", "#fffaea"], line="#1d141c", spec=.1)
mat("vein", ["#5a0a18", "#96121f", "#d1252c", "#ff5444"], emit=True, line="#1c0409")
mat("labcoat", ["#3c3844", "#6c6670", "#a39b9c", "#d5ccc2", "#f4ecdf"], line="#1a1620", noise=.10)
mat("pale", ["#54414e", "#8b7078", "#c0a29d", "#e6cdbd", "#fbeadb"], line="#22151f", soft=1)


def shard(m, M, h, r, mt="glassC", tw=0):
    """Lempeng kristal bersisi: prisma lancip."""
    rows = [[(C(a + tw) * r * q, Sn(a + tw) * r * .55 * q, z) for a in np.linspace(0, PI2, 6)] for z, q in ((0, .8), (h * .45, 1.0), (h, .06))]
    m.add(sheet(rows), mt, M, m.new_part())


def glassback(p):
    m = Mesh(); z = 9 + p.get("z", 0); dy = p.get("dy", 0); B = T(0, dy, z) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0)); op = p.get("op", 0)
    m.add(ball(), "fleshD", B @ T(0, -1, 0) @ S(9.4, 12.4, 5.6), m.new_part()); m.add(ball(), "flesh", B @ T(0, -1, -2.4) @ S(7.8, 10.6, 3.6), m.new_part())
    for r, y, z_, n in ((9.6, -1, 1.6, 9), (6.2, -2, 4.6, 6), (2.4, -2.4, 6.6, 3)):
        for k in range(n):
            a = k / n * PI2 + r; q = r * (1 + op * .25); shard(m, B @ T(C(a) * q, y + Sn(a) * q * 1.18, z_) @ R("z", np.degrees(a)) @ R("y", 48 - r * 2.4 + op * 18), 9.5 + (k % 3) * 1.8, 3.6 + (k % 2) * .8, "glassC" if (k + n) % 3 else "glassD", k)
    hd = B @ T(0, 12.4, .2) @ R("x", p.get("hx", 0)); m.add(tube([(0, -4, 0), (0, 0, .4), (0, 4.6, -.8)], [3.4, 3.6, 1.9], 10), "fleshD", hd, m.new_part()); m.add(ball(), "glassD", hd @ T(0, -.4, 2.0) @ S(3.4, 3.6, 2.0), m.new_part())
    j = p.get("jaw", 0)
    for sx in (-1, 1):
        m.add(ball(), "glow", hd @ T(sx * 2.4, 2.4, .8) @ S(1.0, 1.0, .8), m.new_part()); m.add(tube([(sx * 1.8, 3.4, -1), (sx * (3.6 + j * 2), 7, -1.2), (sx * (.8 + j * 2.4), 9.6, -1.4)], [1.1, 1.0, .2], 6), "boneM", hd, m.new_part())
    ph, amp = p.get("ph", 0), p.get("amp", 0)
    for k in range(6):
        sx = -1 if k % 2 else 1; y = 7 - (k // 2) * 7.4; t = ph + (0 if (k // 2 + k) % 2 else np.pi); st = Sn(t) * 3.4 * amp; up = max(0, C(t)) * 3 * amp; sp = p.get("spl", 0)
        leg2(m, T(0, dy, 0), (sx * 7, y, z - 1), (sx * (13 + sp), y + st * .5, z + 2.4 + up * .5 - sp), (sx * (15.4 + sp), y + st + 1, .8 + up), 1.7, ("fleshD", "boneM"))
    return m


def pulse(p):
    m = Mesh(); z = 20 + p.get("z", 0); B = T(0, p.get("dy", 0), z) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0)); g = p.get("chg", .5); op = p.get("op", 0)
    m.add(ball(), "glow", B @ S(3.4 + g * 2.2), m.new_part())  # jantung listrik di dalam sangkar tulang dan kabel
    for k in range(7):
        a = k / 7 * PI2; r = 6.6 + op * 2.6
        m.add(tube([(0, 0, 8.4), (C(a) * r, Sn(a) * r, 4.2), (C(a) * (r + 1), Sn(a) * (r + 1), -2), (C(a) * 2.0, Sn(a) * 2.0, -8.4)], [1.2, 1.5, 1.5, .8], 7), "boneM" if k % 2 else "steelM", B, m.new_part())
    m.add(ball(), "ceram", B @ T(0, 0, 8.0) @ S(5.4, 5.4, 2.8), m.new_part()); m.add(ball(), "fleshD", B @ T(0, 0, -8.0) @ S(4.2, 4.2, 3.0), m.new_part())
    m.add(tube([(0, -1, 10), (0, -2, 16)], [.7, .4], 6), "joint", B); m.add(ball(), "glow", B @ T(0, -2, 16.6) @ S(1.2), m.new_part())
    ph, amp = p.get("ph", 0), p.get("amp", 1)
    for k in range(6):  # kabel pengisap: menjuntai, terangkat saat mengisap daya
        a = k / 6 * PI2 + .4; w = Sn(ph + k * 1.4) * 2.6 * amp; L = p.get("reach", 0)
        e = np.array([C(a) * (9 + 5 * L), Sn(a) * (9 + 5 * L), -17 + 12 * L]); e[1] += L * 9
        m.add(tube([(C(a) * 2.4, Sn(a) * 2.4, -8), (C(a) * 7 + w * .5, Sn(a) * 7, -9 + 3 * L), (e[0] + w, e[1], e[2] + abs(w) * .4)], [1.3, 1.0, .6], 7), "cable" if k % 2 else "root", B, m.new_part()); m.add(ball(8, 10), "glow", B @ T(e[0] + w, e[1], e[2] + abs(w) * .4) @ S(1.0 + g * .5), m.new_part())
    return m


def railstalk(p):
    m = Mesh(); z = 6.5 + p.get("z", 0); dy = p.get("dy", 0); w = p.get("w", 0); ph = p.get("ph", 0); cr = p.get("curl", 0)
    seg = [(Sn(ph + i * .8) * w * i * .5, 13 - i * 6.4, z + 1.2 * Sn(ph * 1 + i) * p.get("amp", 0) + cr * max(0, 3 - i) * 4) for i in range(6)]
    B = T(0, dy, 0) @ R("x", -p.get("tilt", 0)) @ R("y", p.get("roll", 0)); m.add(tube(seg, [3.2, 3.6, 3.6, 3.2, 2.6, 1.6], 9), "fleshD", B)
    for i, (x, y, q) in enumerate(seg):
        k = 1 - i * .09; m.add(ball(), "ceram" if i % 2 == 0 else "steelM", B @ T(x, y, q + 2.0) @ S(5.6 * k, 4.0 * k, 3.2 * k), m.new_part())
        if i < 5: m.add(tube([(x, y - 1, q + 4 * k), (x, y - 4, q + 8.4 * k)], [1.2, .15], 6), "boneM", B, m.new_part())
        if i in (0, 2, 4):
            for sx in (-1, 1):  # sepatu rel: roda bermagnet yang menjepit rel
                m.add(tube([(x + sx * 3, y, q), (x + sx * 8.4 * k, y + .6, q - 1.4), (x + sx * 9.0 * k, y + 1, 2.4)], [1.3, 1.2, 1.0], 7), "joint", B, m.new_part()); m.add(cyl(), "steelD", B @ T(x + sx * 9.4 * k, y + 1, 2.2) @ R("y", 90) @ S(2.6, 2.6, 1.6), m.new_part())
                if p.get("spark"): m.add(ball(8, 10), "glow", B @ T(x + sx * 9.6 * k, y - 2.4, 1.0) @ S(1.1), m.new_part())
    x, y, q = seg[0]; hd = B @ T(x, y + 4.4, q + 1.0) @ R("x", p.get("hx", 0)); m.add(tube([(0, -2, 1.0), (0, 3, .6), (0, 7.6, -1)], [3.6, 3.0, 1.0], 10), "ceram", hd, m.new_part()); j = p.get("jaw", 0)
    m.add(box(), "glow", hd @ T(0, 3.4, 2.6) @ S(5.4, 1.4, 1.2), m.new_part())
    for sx in (-1, 1): m.add(tube([(sx * 2.4, 2, -1.4), (sx * (4.6 + j * 3), 7, -1.6), (sx * (1.0 + j * 3.4), 12, -1.8)], [1.3, 1.2, .2], 7), "metal", hd, m.new_part())
    return m


def lasthost(p):
    """Inang pertama ABYSS: gunungan jaringan hitam memenuhi reaktor; di dadanya masih ada seorang perempuan berjas laboratorium."""
    m = Mesh(); z = 34 + p.get("z", 0); sw = p.get("sw", 0); jaw = p.get("jaw", .15); op = p.get("op", 0); ph = p.get("ph", 0); B = T(0, p.get("dy", 0), z) @ R("y", sw * 1.6) @ R("x", -p.get("tilt", 0))
    m.add(lathe([(0, -34), (30, -33), (27, -24), (19, -10), (17, 4), (20, 18), (15, 30), (0, 36)], 18, .62), "abyss", B, m.new_part())
    for k in range(15):  # akar jaringan mencengkeram lantai
        a = np.radians(-12 + k * 14.6); r = 38 + (k % 3) * 7; vine(m, T(0, 0, 0), [(C(a) * 16, Sn(a) * 10, 16), (C(a) * 26, Sn(a) * 17, 8), (C(a) * r, Sn(a) * r * .5 + 4, 1.4 + Sn(ph + k) * .8)], 4.4, .8, "abyss" if k % 2 else "abyssP")
    for k in range(7):  # pelat rusuk besar terbuka seperti pintu
        zz = -16 + k * 6.4
        for sx in (-1, 1): m.add(tube([(sx * 17, 1, zz + 3), (sx * (13 + op * 5), 10.5, zz + 1), (sx * (5.2 + op * 7), 13.5 - op * 2, zz - 1.4)], [1.3, 2.3, .5], 7), "abyssP", B, m.new_part())
    # perempuan di dalamnya
    F = B @ T(0, 9.6 + op * 3, 2); m.add(lathe([(0, -17), (5.2, -16), (4.4, -6), (4.0, 2), (5.0, 8), (3.4, 11), (0, 12)], 14, .66), "labcoat", F, m.new_part()); m.add(ball(), "pale", F @ T(0, 1.0, 15.6) @ R("x", -p.get("bow", 18)) @ S(4.2, 4.0, 4.8), m.new_part())
    hr = m.new_part(); m.add(ball(), "abyss", F @ T(0, -.9, 17.8) @ S(5.3, 4.8, 5.0), hr)
    for sx in (-1, 1): m.add(tube([(sx * 3.6, 1.6, 17), (sx * 4.8, 2.0, 12), (sx * 4.4, 2.0, 4)], [1.5, 1.4, .3], 7), "abyss", F, hr); m.add(tube([(sx * 4.6, 0, 8), (sx * 9, 1, 10 + op * 3), (sx * 14, 0, 13 + op * 5)], [1.7, 1.4, 1.0], 8), "labcoat", F, m.new_part())
    m.add(ball(), "glow", F @ T(0, 3.8, 6) @ S(1.6 + op * 1.4, 1.0, 1.9 + op * 1.4), m.new_part())
    for sx in (-1, 1):
        for k in range(3): m.add(tube([(sx * 1.4, 4.2, 6 - k), (sx * (7 + k * 2), 5, 9 - k * 7), (sx * 14, 3, 12 - k * 12)], [.6, .55, .3], 5), "vein", F, m.new_part())
    # kepala ABYSS: rahang tegak di atasnya
    hd = B @ T(0, 7, 34) @ R("x", -p.get("hx", 0)) @ R("z", p.get("hz", 0)); m.add(ball(16, 20), "abyss", hd @ T(0, -2, 6) @ S(13, 11, 11), m.new_part())
    for i in range(9):
        a = np.radians(-12 + i * 25.5); L = 1.35 if i in (1, 3, 5, 7) else .9; m.add(tube([(C(a) * 11, 6, 6 + Sn(a) * 9), (C(a) * 15, 0, 7 + Sn(a) * 13), (C(a) * 25 * L, -9, 8 + Sn(a) * 21 * L)], [2.6, 4.4, .4], 8, .7), "abyssP" if i % 2 else "abyss", hd, m.new_part())
    m.add(tube([(-9, 4, 1 - jaw * 7), (0, 11, -3 - jaw * 9), (9, 4, 1 - jaw * 7)], [2.6, 3.4, 2.6], 9), "abyss", hd, m.new_part())
    for i in range(9): a = (i - 4) * .3; m.add(tube([(Sn(a) * 11, 9 * C(a), 3.4), (Sn(a) * 10.6, 9.8 * C(a), -2.2 + abs(i - 4) * .5)], [1.3, .1], 5), "fang", hd, m.new_part()); m.add(tube([(Sn(a) * 9.6, 9.4 * C(a), -2 - jaw * 8), (Sn(a) * 9.4, 10 * C(a), 2.6 - jaw * 7)], [1.2, .1], 5), "fang", hd, m.new_part())
    for sx in (-1, 1):
        for k, (x, z_, r) in enumerate(((4.6, 9.4, 2.7), (8.4, 11.6, 1.6), (3.4, 14.2, 1.3))): m.add(ball(), "glow", hd @ T(sx * x, 8.6 - k * 1.0, z_) @ R("y", sx * 24) @ S(r, 1.0, r * .56), m.new_part())
    # lengan tentakel
    for sx in (-1, 1):
        for k in range(4):
            u = p.get("armL" if sx < 0 else "armR", .1); a = np.radians(-28 + k * 32); s_ = np.linspace(0, 1, 9); r = 40 + 8 * (k % 2)
            e = np.array([sx * C(a) * r * (1 - u * .25), -4 + u * 16, 14 + Sn(a) * 34 + u * (26 - k * 6)]); b = np.array([sx * 13, -3, 6 + k * 7.0]); mid = (b + e) / 2 + np.array([sx * 6, -4, 13])
            pt = (1 - s_)[:, None] ** 2 * b + 2 * (s_ * (1 - s_))[:, None] * mid + s_[:, None] ** 2 * e; pt[:, 0] += Sn(ph + k * 1.7 + s_ * 4) * 3.6 * s_; pt[:, 2] += C(ph + k + s_ * 3) * 3 * s_
            m.add(tube(pt, list(4.0 * (1 - s_ * .66)), 9), "abyss" if k % 2 else "abyssP", B, m.new_part()); d = pt[-1] - pt[-3]; d = d / np.linalg.norm(d); m.add(tube([pt[-1] - d, pt[-1] + d * 5, pt[-1] + d * 13 + np.array([0, 0, -3])], [2.0, 2.0, .15], 7, .55), "fang", B, m.new_part())
    return m


# ---------------------------------------------------------------- set animasi
def wave(n, f): return [f(PI2 * i / n) for i in range(n)]


def _hound():
    w = dict(z=-4, tilt=-10, dy=-4, jaw=1.4, rc=1, hx=-6, spl=1); a = dict(z=3, tilt=8, dy=7, jaw=2, spl=0, hx=4, amp=1)
    return dict(idle=wave(4, lambda a_: hound(dict(z=.6 * Sn(a_), tail=3 * Sn(a_), hx=4 * Sn(a_ + 1)))), move=wave(8, lambda a_: hound(dict(ph=a_, amp=1.1, z=1.6 * Sn(2 * a_), tilt=5 * Sn(a_ + .6), tail=4 * Sn(a_), jaw=.5))),
                windup=[hound(lp({}, w, t)) for t in (.5, .9, 1)], attack=[hound(dict(a, ph=.6)), hound(dict(a, ph=1.2, z=4)), hound(dict(z=-1, tilt=6, dy=4, jaw=.2))],
                hurt=[hound(dict(tilt=-14, dy=-3, hx=-16, roll=8)), hound(dict(tilt=-5, dy=-1, hx=-6, z=-1))],
                disabled=[hound(dict(z=-3, roll=14, hx=-10)), tumble(hound(dict(z=-3, hx=8)), .5, 1, 4), tumble(hound(dict(z=-4, hx=12)), 1, 1, 6)]), 80, 64, 40, 44


def _bulwark():
    wk = wave(8, lambda a: bulwark(dict(hip=20 * Sn(a), hipR=-20 * Sn(a), kL=10 + 30 * max(0, C(a)), kR=10 + 30 * max(0, C(a + np.pi)), lean=8, tw=4 * Sn(a), dz=.8 * abs(C(a)))))
    w = dict(shR=150, elR=30, lean=-6, sh=.1, tw=-10); a = dict(shR=62, elR=8, lean=26, sh=.8, tw=12, hip=26, kL=34, dz=-2)
    return dict(idle=wave(4, lambda a_: bulwark(dict(dz=.5 * Sn(a_), hz=6 * Sn(a_), shR=10 + 2 * Sn(a_)))), move=wk, windup=[bulwark(lp({}, w, t)) for t in (.4, .8, 1)],
                attack=[bulwark(lp(w, a, .7)), bulwark(a), bulwark(dict(a, lean=22, sh=1)), bulwark(dict(a, lean=16, sh=1, shR=40))], hurt=[bulwark(dict(lean=-12, hx=-10, sh=.6)), bulwark(dict(lean=-2, sh=.4))],
                disabled=[bulwark(dict(lean=16, hx=20, sh=1, dz=-2, kL=40, kR=40)), bulwark(dict(lean=30, hx=30, sh=1, dz=-5, hip=30, hipR=24, kL=66, kR=60)), tumble(bulwark(dict(lean=30, hx=30, sh=1, dz=-5)), .5, 1, 3), tumble(bulwark(dict(lean=22, hx=26, sh=1, dz=-5)), 1, 1, 6)],
                stun=[bulwark(dict(lean=20 + 2 * Sn(a_), hx=20, sh=1, dz=-2, kL=36, kR=34)) for a_ in (0, 1.6, 3.1, 4.7)]), 96, 88, 48, 64


def _weaver():
    return dict(idle=wave(4, lambda a: weaver(dict(z=.8 * Sn(a), arm=.1 + .1 * Sn(a)))), move=wave(8, lambda a: weaver(dict(ph=a, amp=1, z=.8 * Sn(2 * a), spin=a * 40))), windup=[weaver(dict(arm=t, z=-2 * t, spin=t * 90, wire=t > .6)) for t in (.4, .8, 1)],
                attack=[weaver(dict(arm=.5, tilt=10, z=1, wire=1)), weaver(dict(arm=0, tilt=14, spin=60)), weaver(dict(arm=.1, tilt=4, spin=120))], hurt=[weaver(dict(tilt=-16, z=-3, roll=10)), weaver(dict(tilt=-6, z=-1))],
                disabled=[weaver(dict(z=-6, roll=14, spl=3)), weaver(dict(z=-12, roll=20, spl=6)), weaver(dict(z=-15.5, roll=8, tilt=8, spl=8))]), 80, 80, 40, 58


def _reclaimer():
    return dict(idle=wave(4, lambda a: reclaimer(dict(z=.5 * Sn(a), hz=14 * Sn(a)))), move=[reclaimer(dict(z=.5 * (i % 2), tr=i * .9, tilt=2)) for i in range(4)], windup=wave(4, lambda a: reclaimer(dict(arm=.9 + .1 * Sn(a), z=.4 * Sn(a)))),
                hurt=[reclaimer(dict(tilt=-12, roll=8)), reclaimer(dict(tilt=-4))], disabled=[reclaimer(dict(z=-1, roll=10)), reclaimer(dict(z=-2, roll=16, tilt=14)), reclaimer(dict(z=-3, roll=20, tilt=20))]), 64, 64, 32, 46


def _stalker():
    w = dict(z=-5, tilt=-8, dy=-5, jaw=2, spl=2, hx=8); a = dict(z=5, tilt=14, dy=9, jaw=3, hx=-4, amp=1)
    return dict(idle=wave(4, lambda a_: stalker(dict(z=.7 * Sn(a_), tail=4 * Sn(a_), hx=-6 + 4 * Sn(a_ + 1)))), move=wave(8, lambda a_: stalker(dict(ph=a_, amp=1.15, z=1.8 * Sn(2 * a_), tilt=6 * Sn(a_ + .6), tail=5 * Sn(a_)))),
                hide=[stalker_bush(k) for k in (0, 1, 2, 3, 1)], windup=[stalker(lp({}, w, t)) for t in (.5, .9, 1)], attack=[stalker(dict(a, ph=.4)), stalker(dict(a, ph=1.1, z=6)), stalker(dict(z=-2, tilt=8, dy=5, jaw=.4))],
                hurt=[stalker(dict(tilt=-16, dy=-4, hx=-20, roll=10, jaw=2)), stalker(dict(tilt=-6, dy=-1, hx=-8))], disabled=[stalker(dict(z=-4, roll=12, hx=10)), tumble(stalker(dict(z=-4, hx=14)), .5, 1, 4), tumble(stalker(dict(z=-5, hx=20)), 1, 1, 7)]), 88, 72, 44, 50


def _grazer():
    w = dict(z=-3, tilt=8, hx=-30, dy=-5); a = dict(tilt=12, hx=-34, dy=7, amp=1.2)
    return dict(idle=wave(4, lambda a_: grazer(dict(z=.7 * Sn(a_), hx=-10 + 6 * Sn(a_)))), move=wave(8, lambda a_: grazer(dict(ph=a_, amp=1, z=1.0 * Sn(2 * a_), hx=-6 + 4 * Sn(2 * a_), roll=1.5 * Sn(a_)))),
                crouch=[grazer(dict(tilt=-4, hx=16 + 4 * Sn(k * 1.6), z=1, ph=.3, amp=.6 * (k % 2))) for k in range(4)], windup=[grazer(lp(dict(hx=8), w, t)) for t in (.4, .8, 1)], attack=[grazer(dict(a, ph=t, z=1.6 * Sn(2 * t))) for t in (0, 1.57, 3.14, 4.71)],
                hurt=[grazer(dict(tilt=-8, hx=22, dy=-3)), grazer(dict(tilt=-3, hx=6, dy=-1))], disabled=[grazer(dict(z=-6, hx=20, roll=6, spl=2)), grazer(dict(z=-13, hx=-20, roll=10, spl=5)), grazer(dict(z=-18, hx=-34, roll=14, spl=8)), grazer(dict(z=-19.5, hx=-42, roll=16, spl=9))]), 136, 120, 68, 84


def _sporeling():
    return dict(idle=wave(4, lambda a: sporeling(dict(sq=.35 * Sn(a)))), move=wave(6, lambda a: sporeling(dict(ph=a, amp=1, z=1.4 * abs(Sn(a)), roll=6 * Sn(a)))), windup=[sporeling(dict(sq=t, z=-t)) for t in (.7, 1.2)], attack=[sporeling(dict(sq=-1, z=5, tilt=14, dy=3)), sporeling(dict(sq=-.4, z=6, tilt=20, dy=5)), sporeling(dict(sq=.8, z=-.6, dy=3))],
                hurt=[sporeling(dict(sq=.8, tilt=-22, dy=-2)), sporeling(dict(sq=-.3, tilt=-8))], disabled=[sporeling(dict(sq=1.2, z=-1)), sporeling(dict(sq=2, z=-2.4)), sporeling(dict(sq=2.6, z=-3.4))]), 36, 40, 18, 30


def _rift():
    return dict(idle=wave(4, lambda a: rift(dict(z=.7 * Sn(a), jaw=.2 + .2 * Sn(a)))), move=wave(6, lambda a: rift(dict(ph=a, amp=1, z=.8 * abs(Sn(a)), roll=3 * Sn(a)))), windup=[rift(dict(claw=t, z=2 * t, tilt=-10 * t, jaw=1.2 * t)) for t in (.4, .8, 1)],
                attack=[rift(dict(claw=.5, tilt=10, dy=4, jaw=1.4)), rift(dict(claw=.1, tilt=14, dy=7, jaw=.6)), rift(dict(tilt=6, dy=4, jaw=.2))], hurt=[rift(dict(tilt=-16, dy=-3, jaw=1.4, roll=10)), rift(dict(tilt=-6, jaw=.6))],
                disabled=[rift(dict(z=-2, roll=16, spl=2, jaw=1)), rift(dict(z=-5, roll=26, spl=-3, jaw=1.2)), rift(dict(z=-6.4, roll=10, spl=-6, jaw=.6))]), 88, 72, 44, 48


def _matriarch():
    return dict(idle=wave(6, lambda a: matriarch(dict(sw=1.4 * Sn(a), armL=.12 + .08 * Sn(a), armR=.12 - .08 * Sn(a)))), windup=[matriarch(dict(sw=0, armL=t, armR=t, op=t * .4, lean=-6 * t)) for t in (.4, .8, 1)], attack=[matriarch(dict(armL=.5, armR=.5, lean=14, op=.6)), matriarch(dict(armL=0, armR=0, lean=22, op=.6)), matriarch(dict(armL=.05, armR=.05, lean=10, op=.3))],
                hurt=[matriarch(dict(sw=-2, lean=-12, hx=14, op=.5, armL=.4)), matriarch(dict(sw=-1, lean=-4, op=.3))], stun=wave(4, lambda a: matriarch(dict(sw=2 * Sn(a), lean=10, hx=-20, op=1))),
                disabled=[matriarch(dict(lean=-10, hx=20, op=1, armL=.6, armR=.6)), matriarch(dict(lean=14, hx=-20, op=.8, sw=2)), matriarch(dict(lean=34, hx=-34, op=.6, sw=4)), matriarch(dict(lean=52, hx=-40, op=.3, sw=6))]), 128, 112, 64, 86


def _bloom():
    return dict(idle=wave(4, lambda a: bloom(dict(op=.92 + .08 * Sn(a), z=.6 * Sn(a)))), move=wave(6, lambda a: bloom(dict(ph=a, amp=1, op=.8 + .06 * Sn(a), z=.8 * Sn(2 * a)))), crouch=wave(4, lambda a: bloom(dict(op=.04 + .03 * Sn(a), ph=a, amp=.6))), windup=[bloom(dict(op=t, z=-t)) for t in (.7, .3, .1)],
                attack=[bloom(dict(op=.7, z=2)), bloom(dict(op=1.12, z=3)), bloom(dict(op=1, z=1))], hurt=[bloom(dict(op=.6, tilt=-14, dy=-2)), bloom(dict(op=.8, tilt=-5))], disabled=[bloom(dict(op=.9, z=-4, roll=10)), bloom(dict(op=1.2, z=-8, roll=16)), bloom(dict(op=1.36, z=-9.6, roll=6))]), 96, 88, 48, 62


def _maw():
    return dict(idle=wave(4, lambda a: maw(dict(z=.8 * Sn(a), jaw=.12 + .08 * Sn(a)))), move=wave(8, lambda a: maw(dict(ph=a, amp=1, z=1.2 * abs(Sn(a)), jaw=.2 + .1 * Sn(a), roll=3 * Sn(a)))), windup=[maw(dict(jaw=t, tilt=-12 * t, dy=-4 * t)) for t in (.4, .8, 1)],
                attack=[maw(dict(jaw=.9, tilt=8, dy=6)), maw(dict(jaw=0, tilt=14, dy=9, z=-2)), maw(dict(jaw=.05, tilt=8, dy=6))], hurt=[maw(dict(jaw=.6, tilt=-14, dy=-3)), maw(dict(jaw=.3, tilt=-4))],
                disabled=[maw(dict(jaw=.7, tilt=-8, z=-3, roll=6)), maw(dict(jaw=.5, tilt=10, z=-8, roll=10)), maw(dict(jaw=.35, tilt=16, z=-11, roll=12))]), 112, 96, 56, 66


def _rootbound():
    return dict(idle=wave(4, lambda a: rootbound(dict(z=.7 * Sn(a), arm=.05 + .05 * Sn(a)))), move=wave(8, lambda a: rootbound(dict(ph=a, amp=1, z=1 * abs(Sn(a)), roll=2 * Sn(a)))), windup=[rootbound(dict(arm=t, chg=1.5 + 2.6 * t, tilt=-4 * t)) for t in (.3, .7, 1)],
                attack=[rootbound(dict(arm=.4, rec=5, tilt=-6, chg=2)), rootbound(dict(arm=.1, rec=3, tilt=4)), rootbound(dict(arm=0, rec=1))], hurt=[rootbound(dict(tilt=-12, hx=-12)), rootbound(dict(tilt=-4))],
                disabled=[rootbound(dict(z=-4, tilt=12, hx=16)), rootbound(dict(z=-10, tilt=20, hx=24, roll=8)), rootbound(dict(z=-15, tilt=26, hx=30, roll=12)), rootbound(dict(z=-17, tilt=30, hx=34, roll=14))]), 104, 112, 52, 80


def _grafted():
    wk = wave(8, lambda a: grafted(dict(hip=24 * Sn(a), hipR=-24 * Sn(a), kL=10 + 34 * max(0, C(a)), kR=10 + 34 * max(0, C(a + np.pi)), lean=16, tw=6 * Sn(a), shL=14 - 16 * Sn(a), shR=12 + 14 * Sn(a), dz=.8 * abs(C(a)))))
    w = dict(shL=120, elL=20, shR=60, elR=10, chg=2.4, op=.8, lean=2, tw=-14); a = dict(shL=40, elL=10, shR=70, elR=6, lean=24, tw=18, hip=24, kL=30, op=.2)
    return dict(idle=wave(4, lambda a_: grafted(dict(dz=.6 * Sn(a_), op=.2 + .2 * Sn(a_), shL=14 + 3 * Sn(a_)))), move=wk, windup=[grafted(lp({"shL": 14, "elL": 40, "shR": 12, "elR": 34, "lean": 12, "chg": 1}, w, t)) for t in (.4, .8, 1)], attack=[grafted(lp(w, a, .6)), grafted(a), grafted(dict(a, lean=18, tw=10))],
                hurt=[grafted(dict(lean=-14, hx=-14, shL=-10)), grafted(dict(lean=2, hx=-4))], disabled=[grafted(dict(lean=24, hx=20, dz=-3, kL=40, kR=40)), grafted(dict(lean=34, hx=30, dz=-7, hip=30, hipR=26, kL=76, kR=70)), tumble(grafted(dict(lean=30, hx=30, dz=-6)), .5, 1, 3), tumble(grafted(dict(lean=22, hx=26, dz=-6)), 1, 1, 5)]), 96, 96, 48, 70


def _choir():
    return dict(idle=wave(6, lambda a: choir(dict(z=2 * Sn(a), ph=a, sing=.2 + .2 * Sn(a)))), windup=[choir(dict(z=2 + t * 3, sing=t, ph=t * 2)) for t in (.4, .8, 1)], attack=[choir(dict(z=4, sing=1.5, tilt=8)), choir(dict(z=2, sing=1.2, tilt=4)), choir(dict(z=1, sing=.6))],
                hurt=[choir(dict(z=-2, tilt=-14, roll=8)), choir(dict(z=-1, tilt=-4))], disabled=[choir(dict(z=-8, roll=14, sing=1)), choir(dict(z=-17, roll=24, sing=.8)), choir(dict(z=-19, roll=32, sing=.4))]), 80, 104, 40, 84


def _saint():
    from robots import sets as old
    import robots
    keep = robots.brute; robots.brute = saint
    try: A, w, h, ox, oy = old()["brute"]
    finally: robots.brute = keep
    return A, 160, 152, 80, 122


def _greenmaw():
    return dict(idle=wave(6, lambda a: greenmaw(dict(sw=1.6 * Sn(a), jaw=.18 + .08 * Sn(a), armL=.08 + .06 * Sn(a), armR=.08 - .06 * Sn(a)))), windup=[greenmaw(dict(jaw=.3 + .7 * t, armL=t, armR=t, tilt=-14 * t, dz=5 * t)) for t in (.35, .7, 1)],
                attack=[greenmaw(dict(jaw=1, armL=.5, armR=.5, tilt=10, dz=-6)), greenmaw(dict(jaw=.05, armL=0, armR=0, tilt=24, dz=-16)), greenmaw(dict(jaw=.1, tilt=18, dz=-10)), greenmaw(dict(jaw=.2, tilt=8, dz=-4))], crouch=[greenmaw(dict(jaw=.6, tilt=-8, armL=t, armR=1 - t)) for t in (.9, .1)],
                hurt=[greenmaw(dict(sw=-3, jaw=.8, tilt=-16)), greenmaw(dict(sw=-1, jaw=.4, tilt=-6))], stun=wave(4, lambda a: greenmaw(dict(sw=2 * Sn(a), jaw=.9, tilt=26, dz=-24, rise=.72))),
                disabled=[greenmaw(dict(jaw=1, tilt=-18, armL=.8, armR=.8)), greenmaw(dict(jaw=.9, tilt=6, rise=.85)), greenmaw(dict(jaw=.7, tilt=24, rise=.6, sw=3)), greenmaw(dict(jaw=.5, tilt=36, rise=.4, sw=4)), greenmaw(dict(jaw=.35, tilt=44, rise=.28, sw=5))]), 168, 144, 84, 108


def _motherspore():
    return dict(idle=wave(6, lambda a: motherspore(dict(br=1.4 * Sn(a), sw=1.2 * Sn(a), armL=.08 + .05 * Sn(a), armR=.08 - .05 * Sn(a)))), windup=[motherspore(dict(armL=t, armR=t, br=3 * t, op=t * .5, hx=-6 * t)) for t in (.35, .7, 1)],
                attack=[motherspore(dict(armL=.5, armR=.5, op=1, br=-2, hx=10)), motherspore(dict(op=1.2, br=-3, hx=14)), motherspore(dict(op=.8, br=-1, hx=8)), motherspore(dict(op=.3))], crouch=wave(4, lambda a: motherspore(dict(br=3 + Sn(a), op=.6, hx=-10))),
                hurt=[motherspore(dict(sw=-3, op=.8, hx=-14)), motherspore(dict(sw=-1, op=.4))], stun=wave(4, lambda a: motherspore(dict(sw=2.4 * Sn(a), op=1, hx=16, tilt=8, br=-2))),
                disabled=[motherspore(dict(op=1.2, hx=-16, armL=.7, armR=.7)), motherspore(dict(op=1, tilt=10, hx=14, br=-3, sw=2)), motherspore(dict(op=.8, tilt=18, hx=22, br=-5, sw=4)), motherspore(dict(op=.4, tilt=24, hx=28, br=-7, sw=6))]), 144, 152, 72, 120


def _avatar():
    return dict(idle=wave(6, lambda a: avatar(dict(z=2.2 * Sn(a), sw=1.0 * Sn(a), rot=a / 16 * 1, armL=.15 + .08 * Sn(a), armR=.15 + .08 * Sn(a + 1)))), windup=[avatar(dict(z=2 + 3 * t, armL=t, armR=t, op=.3 * t, rot=t * .4)) for t in (.35, .7, 1)],
                attack=[avatar(dict(z=3, armL=.9, armR=.3, tilt=8, op=.2)), avatar(dict(z=1, armL=.3, armR=.2, tilt=14)), avatar(dict(z=0, armL=.1, armR=.1, tilt=8)), avatar(dict(z=0))], crouch=wave(4, lambda a: avatar(dict(z=5 + Sn(a), armL=1, armR=1, rot=a / 8, op=.1))),
                hurt=[avatar(dict(z=-2, tilt=-14, hx=-16, sw=-2)), avatar(dict(z=-1, tilt=-5, hx=-6))], stun=wave(4, lambda a: avatar(dict(z=-10 + Sn(a), op=1, hx=22, tilt=8, sw=1.6 * Sn(a)))),
                disabled=[avatar(dict(z=-4, op=1, hx=-20, armL=.8, armR=.8)), avatar(dict(z=-10, op=1, hx=10, sw=2)), avatar(dict(z=-16, op=.8, hx=26, sw=3, tilt=8)), avatar(dict(z=-20, op=.5, hx=32, sw=4, tilt=12)), avatar(dict(z=-21, op=.2, hx=34, sw=4, tilt=14))]), 136, 144, 68, 118


def _glassback():
    return dict(idle=wave(4, lambda a: glassback(dict(z=.6 * Sn(a), hx=5 * Sn(a)))), move=wave(6, lambda a: glassback(dict(ph=a, amp=1, z=.7 * abs(Sn(a)), roll=2 * Sn(a)))), windup=[glassback(dict(tilt=-10 * t, z=3 * t, jaw=t, op=t)) for t in (.4, .8, 1)],
                attack=[glassback(dict(tilt=10, z=-2, jaw=1, op=1.2, dy=4)), glassback(dict(tilt=6, z=-2.5, jaw=.2, op=.8, dy=3)), glassback(dict(op=.3, z=-1))], hurt=[glassback(dict(tilt=-10, roll=8, dy=-2, op=.5)), glassback(dict(tilt=-4, op=.2))],
                stun=wave(4, lambda a: glassback(dict(z=-3, roll=6 * Sn(a), op=1.1, spl=2, hx=-12))), disabled=[glassback(dict(z=-2, roll=12, op=.8, spl=2)), glassback(dict(z=-4, roll=20, op=1.3, spl=4)), glassback(dict(z=-5.4, roll=14, op=1.8, spl=6, hx=-20))]), 96, 80, 48, 54


def _pulse():
    return dict(idle=wave(6, lambda a: pulse(dict(z=1.6 * Sn(a), ph=a, chg=.5 + .3 * Sn(a)))), move=wave(6, lambda a: pulse(dict(z=1.6 * Sn(a), ph=a, amp=1.6, tilt=9, chg=.6))), windup=[pulse(dict(z=2 * t, reach=t, chg=.5 + t * .8, op=t, ph=t * 3)) for t in (.4, .8, 1)],
                attack=[pulse(dict(op=1.4, chg=1.6, z=3, ph=1)), pulse(dict(op=1.0, chg=1.2, z=2, ph=2)), pulse(dict(op=.4, chg=.4, ph=3))], hurt=[pulse(dict(tilt=-18, roll=10, z=-2, chg=.1)), pulse(dict(tilt=-6, chg=.3))],
                stun=wave(4, lambda a: pulse(dict(z=-7 + Sn(a), roll=10 * Sn(a), chg=.05, op=1, amp=.3, ph=a))), disabled=[pulse(dict(z=-5, roll=16, op=1, chg=.4)), pulse(dict(z=-11, roll=30, op=1.4, chg=.1, amp=.2)), pulse(dict(z=-12.6, roll=40, op=1.8, chg=0, amp=.1))]), 72, 72, 36, 54


def _railstalk():
    return dict(idle=wave(4, lambda a: railstalk(dict(ph=a, w=1.2, z=.4 * Sn(a), hx=4 * Sn(a)))), move=wave(6, lambda a: railstalk(dict(ph=a, w=2.0, amp=.6, spark=1 if a > 3 else 0))), windup=[railstalk(dict(curl=t, z=1.5 * t, jaw=t, tilt=-8 * t, ph=t, spark=t > .6)) for t in (.4, .8, 1)],
                attack=[railstalk(dict(jaw=1, dy=6, spark=1, z=-1)), railstalk(dict(jaw=.7, dy=8, spark=1, z=-1, ph=1, w=.6)), railstalk(dict(jaw=.1, dy=5, w=.8, ph=2))], hurt=[railstalk(dict(roll=14, tilt=-8, jaw=.6, w=2, ph=1)), railstalk(dict(roll=5, w=1.4))],
                stun=wave(4, lambda a: railstalk(dict(roll=70 + 6 * Sn(a), z=4, w=3, ph=a, jaw=.5))), disabled=[railstalk(dict(roll=30, z=2, w=3, ph=1, jaw=.6)), railstalk(dict(roll=100, z=3, w=4, ph=2, jaw=.8)), railstalk(dict(roll=150, z=3, w=5, ph=3, jaw=.3))]), 88, 80, 44, 50


def _lasthost():
    return dict(idle=wave(6, lambda a: lasthost(dict(ph=a, sw=1.0 * Sn(a), jaw=.12 + .1 * Sn(a), hz=4 * Sn(a), armL=.08 + .05 * Sn(a), armR=.08 - .05 * Sn(a)))), windup=[lasthost(dict(ph=t * 2, armL=t, armR=t, jaw=.2 + .6 * t, tilt=-8 * t, hx=-8 * t)) for t in (.35, .7, 1)],
                attack=[lasthost(dict(ph=2.4, armL=.5, armR=.5, jaw=1, tilt=10, hx=10)), lasthost(dict(ph=3, armL=0, armR=0, jaw=.9, tilt=16, hx=16)), lasthost(dict(ph=3.4, jaw=.5, tilt=10, hx=8)), lasthost(dict(ph=4, jaw=.2, tilt=3))], crouch=wave(4, lambda a: lasthost(dict(ph=a, armL=1, armR=1, jaw=.8 + .2 * Sn(a), hx=-14))),
                hurt=[lasthost(dict(ph=1, sw=-3, jaw=.9, tilt=-10, hx=-16, op=.5)), lasthost(dict(ph=1.6, sw=-1, jaw=.4, op=.2))], stun=wave(4, lambda a: lasthost(dict(ph=a * 1, op=1, jaw=.6, sw=2 * Sn(a), hx=22, tilt=6, bow=2, z=-4))),
                disabled=[lasthost(dict(ph=1, op=1, jaw=1, hx=-20, armL=.9, armR=.9, bow=0)), lasthost(dict(ph=2, op=1.2, jaw=.8, hx=20, tilt=8, z=-6, bow=0)), lasthost(dict(ph=3, op=1.4, jaw=.5, hx=36, tilt=14, z=-13, sw=2, bow=4)), lasthost(dict(ph=4, op=1.6, jaw=.3, hx=46, tilt=18, z=-19, sw=3, bow=10))]), 176, 168, 88, 134


MONSTERS = dict(hound=_hound, bulwark=_bulwark, weaver=_weaver, reclaimer=_reclaimer, stalker=_stalker, grazer=_grazer, sporeling=_sporeling, rift=_rift, matriarch=_matriarch, bloom=_bloom, maw=_maw, rootbound=_rootbound, grafted=_grafted, choir=_choir,
                saint=_saint, greenmaw=_greenmaw, motherspore=_motherspore, avatar=_avatar, glassback=_glassback, pulse=_pulse, railstalk=_railstalk, lasthost=_lasthost)
ONE_SIDE = {"matriarch", "choir", "greenmaw", "motherspore", "avatar", "lasthost"}
WIDTH = dict(sporeling=512, hound=1024, reclaimer=768, matriarch=1024, choir=1024, weaver=1024, rift=1024, stalker=1024, avatar=1024, motherspore=1024, greenmaw=1024, glassback=1024, pulse=768, railstalk=1024, lasthost=1024)


@lru_cache(None)
def get(name): return MONSTERS[name]()


if __name__ == "__main__":
    import sys
    from robots import rframe
    out = sys.argv[1]; names = sys.argv[2:] or list(MONSTERS)
    for n in names:
        A, w, h, ox, oy = get(n); dirs = (0,) if n in ONE_SIDE else range(8)
        contact([rframe(A["idle"][0], d, w, h, ox, oy) for d in dirs], f"{out}/{n}.png", 3, 8); fr = [f for a in A.values() for f in a]
        contact([rframe(f, 0 if n in ONE_SIDE else 1, w, h, ox, oy) for f in fr], f"{out}/{n}_an.png", 2, 10)
