"""Rig karakter manusia: kerangka, pakaian, rambut, wajah, dan pustaka pose."""
import numpy as np
from render import *

# ---------------------------------------------------------------- palet
mat("skin", ["#8a4a48", "#c57a62", "#eaa888", "#fbd0ae", "#ffe4c8"], line="#3d1f2b", bias=.10, soft=1)
mat("skin2", ["#5f3436", "#94573f", "#bd7d57", "#dba079", "#efc09a"], line="#2c1620", bias=.08)
mat("hairA", ["#141a2c", "#1f2b42", "#2f4459", "#4b6d80", "#8fbcc0"], spec=.30, line="#0f1220", gain=.86, bias=-.03)
mat("hairM", ["#5a1f22", "#96352a", "#cf5b33", "#ee8a48", "#ffc27a"], spec=.30, line="#2c0f18", gain=.88, bias=-.02)
mat("hairR", ["#15131b", "#25222d", "#3a3642", "#5a5560", "#87818a"], spec=.12, line="#0e0c14", gain=.78, bias=-.03)
mat("jacket", ["#6d3f22", "#a5662a", "#d59334", "#efbb4d", "#ffdf85"], line="#2f1a18")
mat("jacketD", ["#54301f", "#7f4c24", "#ad7230", "#cc9340", "#e2b25c"], line="#2f1a18")
mat("scarf", ["#5e1626", "#972a34", "#cf4540", "#ee6b52", "#ff9a75"], line="#330d1c")
mat("shirtN", ["#1a1e33", "#272f4a", "#3a4663", "#566483", "#7f8ea8"])
mat("pants", ["#181a2a", "#262a3d", "#383f55", "#505a72", "#717d94"], line="#101120")
mat("boots", ["#251519", "#40231f", "#643829", "#8a5437", "#b27a4e"], line="#180d13")
mat("leather", ["#2f1b1b", "#4e2d24", "#754731", "#9c6841", "#c39159"])
mat("pack", ["#1f2b2e", "#32474a", "#4b6a68", "#6d9088", "#9ab8a8"])
mat("metal", ["#2a2d3d", "#474e62", "#6f7a8d", "#a2afbb", "#dfe8e8"], spec=.5)
mat("steelD", ["#1c1d2b", "#2f3244", "#494f63", "#6b7387", "#98a3b1"], spec=.4)
mat("glow", ["#1c7f8f", "#36c5c9", "#86f5e4", "#dcfff6"], emit=True, line="#0f3a49")
mat("glowO", ["#a8431f", "#f08a2c", "#ffcf5a", "#fff4bd"], emit=True, line="#4a1c14")
mat("glowR", ["#8a1530", "#e02f3f", "#ff6a55", "#ffd0b0"], emit=True, line="#3a0a1c")
mat("plant", ["#1f4a30", "#317a3a", "#57ab42", "#94d454", "#d2f283"], line="#14301f", bias=.12)
mat("glass", ["#3b6b78", "#6aa7ae", "#a5dcd6", "#e6fff6"], bias=.15)
mat("teal", ["#12333d", "#1d5058", "#2f7675", "#4c9f92", "#83c9b0"], line="#0c1c26")
mat("cream", ["#7a6458", "#ad9680", "#dccaa8", "#f5eacb", "#fffbe8"], line="#3a2a2c")
mat("olive", ["#23281e", "#383f2a", "#545c37", "#757d49", "#9ea465"], line="#151a14")
mat("grey", ["#343543", "#55586a", "#7d8293", "#a8aeb8", "#d3d8da"])
mat("gog", ["#7a4a1c", "#c98a2e", "#ffd86b", "#fff6c8"], spec=.8, bias=.1)
mat("dark", ["#0f0f18", "#1a1b27", "#292b3a", "#3d4152", "#585e70"], line="#0b0a12")

# --- SAM: mantel hitam bertudung, tali merah, kulit pucat; ABYSS: jaringan hitam bertulang pucat
mat("skinS", ["#6d4450", "#a5756f", "#d3a596", "#efcdb8", "#fff0e0"], line="#2a1622", bias=.10, soft=1)
mat("hairS", ["#0b0b13", "#15151f", "#22222f", "#383848", "#6d6c80"], spec=.34, line="#07070c", gain=.86, bias=-.03)
mat("samcoat", ["#101019", "#1b1b27", "#2a2a39", "#3f3e50", "#5c5a6c"], line="#08080e")
mat("samcoatD", ["#0b0b12", "#13131c", "#1e1e2a", "#2f2e3d", "#474556"], line="#07070b")
mat("strap", ["#430c17", "#7a1521", "#b42630", "#dc4a44", "#f98a72"], line="#23070e")
mat("shirtS", ["#1c1a22", "#2c2a34", "#44414c", "#625e69", "#878390"])
mat("abyss", ["#050509", "#0c0b12", "#15131d", "#242030", "#4b4358"], spec=.55, noise=.10, line="#040408", gain=.92)
mat("abyssP", ["#0b0a11", "#171420", "#262130", "#3d3649", "#6d6379"], spec=.45, noise=.12, line="#07060c")
mat("fang", ["#6b5a62", "#a9988f", "#d9cbb6", "#f3e9d2", "#fffaea"], line="#1d141c", spec=.1)
mat("redE", ["#a3081e", "#ee1f30", "#ff5a4a", "#ffd9c0"], emit=True, line="#2c040c")
mat("vein", ["#5a0a18", "#96121f", "#d1252c", "#ff5444"], emit=True, line="#1c0409")

CHAR = {
    "player": dict(skin="skinS", hair="hairS", eye=("#1b0a10", "#d3202c", "#ff8a6a"), h=1.0, w=.97, leg=1.02),
    "mira": dict(skin="skin", hair="hairM", eye=("#12302c", "#2f9a78", "#9df0b5"), h=.96, w=.93, leg=.98),
    "raka": dict(skin="skin2", hair="hairR", eye=("#17131c", "#5b4636", "#b59468"), h=1.12, w=1.24, leg=1.08),
}

POSE0 = dict(dx=0, dy=0, dz=0, yaw=0, lean=0, side=0, twist=0, hx=0, hy=0, hz=0, hipL=2, hipR=2, splL=4, splR=4, kneeL=4, kneeR=4, footL=0, footR=0,
             shL=2, shR=2, rolL=12, rolR=12, elL=14, elR=14, wristR=0, ground=True, swing=0, bob=0, wpn=None, wa=0, wb=0, blink=False, scarf=0, breath=0, mouth=0, lift=0, item=None)


def pose(**k):
    p = dict(POSE0); p.update(k); return p


def hair_spike(m, M, mt, part, p0, p1, p2, r0, r1=.15, flat=.7, n=7):
    p0, p1, p2 = map(np.array, (p0, p1, p2)); s = np.linspace(0, 1, n)[:, None]
    pts = (1 - s) ** 2 * p0 + 2 * s * (1 - s) * p1 + s ** 2 * p2
    rad = r1 + (r0 - r1) * np.sin(np.clip(1 - s[:, 0], 0, 1) * np.pi / 2) ** .8
    return m.add(tube(pts, rad, 9, flat), mt, M, part)


def build(who, p):
    c = CHAR[who]; m = Mesh(); H, W = c["h"], c["w"]; sk = c["skin"]; hr = c["hair"]
    thigh, shin = 7.4 * c["leg"], 7.2 * c["leg"]
    # --- pijakan otomatis: kaki terendah menyentuh tanah
    def leg_pts(side, hip, spl, knee):
        A = R("x", hip) @ R("y", -side * spl); k = A @ np.array([0, 0, -thigh, 1]); B = A @ T(0, 0, -thigh) @ R("x", -knee)
        return B @ np.array([0, 0, -shin, 1])
    zl = leg_pts(-1, p["hipL"], p["splL"], p["kneeL"])[2]; zr = leg_pts(1, p["hipR"], p["splR"], p["kneeR"])[2]
    hipz = (-min(zl, zr) + 2.0) if p["ground"] else thigh + shin + 2.0
    root = R("z", p["yaw"]) @ T(p["dx"], p["dy"], hipz + p["dz"] + p["lift"]) @ R("y", p["side"]) @ R("x", -p["lean"] * .35)
    boots = {"player": "samcoatD", "mira": "boots", "raka": "dark"}[who]; pants = {"player": "pants", "mira": "teal", "raka": "pants"}[who]
    # --- kaki
    for side, hip, spl, knee, ft in ((-1, p["hipL"], p["splL"], p["kneeL"], p["footL"]), (1, p["hipR"], p["splR"], p["kneeR"], p["footR"])):
        A = root @ T(side * 2.7 * W, 0, 0) @ R("x", hip) @ R("y", -side * spl); pt = m.new_part()
        m.add(limb(2.9 * W, 2.4 * W, thigh), pants, A, pt)
        B = A @ T(0, 0, -thigh) @ R("x", -knee)
        m.add(limb(2.4 * W, 2.1 * W, shin * .62), pants, B, pt)
        bp = m.new_part(); m.add(limb(2.55 * W, 2.5 * W, shin * .5), boots, B @ T(0, 0, -shin * .5), bp)
        m.add(ball(), boots, B @ T(0, 1.5, -shin - .1) @ R("x", hip * -.45 + knee * .55 + ft) @ S(2.5 * W, 3.9 * W, 2.0), bp)
        if who != "raka": m.add(tube([(0, 0, .5), (0, 0, -.9)], [3.0 * W, 3.0 * W], 12), "strap" if who == "player" else "cream", B @ T(0, 0, -shin * .46), bp)
    # --- badan
    spine = root @ T(0, 0, 1) @ R("x", -p["lean"] * .65) @ R("z", p["twist"]); br = 1 + p["breath"] * .035; tp = m.new_part()
    th = 11.5 * H
    if who == "player":
        m.add(lathe([(0, -1.5), (3.9, -1.2), (4.3, 1.5), (4.4, 5), (4.9, 8.5), (4.0, 11.2), (0, 12)], 16, .72), "shirtS", spine @ S(W * br, br, H), tp)
        jp = m.new_part()  # mantel panjang terbuka di depan
        a = np.radians(np.linspace(116, 424, 17)); rows = []; sw_ = p["swing"]
        for z, r, off in ((11.3, 4.4, 0), (9.0, 5.6, 0), (5.0, 5.4, .1), (1.5, 5.7, .2), (-2.6, 6.4 + abs(sw_) * .5, .5), (-7.6, 7.3 + abs(sw_) * .9, 1.0 + p["scarf"] * 3.6)):
            rows.append([(np.cos(t) * r, np.sin(t) * r * .8 - (off + sw_ * (1.4 if z < 0 else .2)) * (np.sin(t) < 0), z + (p["scarf"] * 2.4 if z < -5 and np.sin(t) < 0 else 0)) for t in a])
        m.add(sheet(rows), "samcoat", spine @ S(W * br, br, H), jp)
        for sx in (-1, 1): m.add(tube([(sx * 2.4, 4.6, 11), (sx * 2.8, 5.2, 6), (sx * 2.9, 5.0, 1), (sx * 3.2, 5.2, -4.6)], [.55] * 4, 6), "strap", spine @ S(W * br, br, H), m.new_part())
        m.add(lathe([(4.7, .2), (4.9, 1.1), (4.7, 1.9)], 16, .8), "samcoatD", spine @ T(0, 0, -1.4), m.new_part()); m.add(box(), "metal", spine @ T(0, 4.2, -.4) @ S(2.0, .9, 1.6), m.new_part())
        hp = m.new_part()  # tudung di punggung
        m.add(ball(), "samcoatD", spine @ T(0, -3.4, 10.6 * H) @ R("x", 20) @ S(5.6, 3.2, 3.2), hp)
        bp = m.new_part(); bk = spine @ T(0, -6.0, 4.6) @ R("x", sw_ * -3)  # tas kecil gelap
        m.add(ball(), "samcoatD", bk @ S(3.9, 2.2, 4.2), bp); m.add(box(), "strap", bk @ T(0, -2.1, .6) @ S(5.6, .7, 1.0), m.new_part())
        for sx in (-1, 1): m.add(tube([(sx * 3.0, -3.4, 10), (sx * 3.7, 0, 11.7), (sx * 3.7, 3.8, 9), (sx * 4.2, 3.9, 4), (sx * 4.6, 0, 1.6)], [.7] * 5, 6), "strap", spine, m.new_part())
    elif who == "mira":
        m.add(lathe([(0, 4), (3.7, 4.2), (4.2, 7), (4.4, 8.8), (3.5, 11.2), (0, 12)], 16, .74), "cream", spine @ S(W * br, br, H), tp)
        m.add(lathe([(0, -1.8), (4.4, -1.4), (4.5, 1.2), (3.7, 4.4), (0, 4.6)], 16, .76), "teal", spine @ S(W, 1, H), m.new_part())
        b2 = m.new_part(); m.add(box(), "teal", spine @ T(0, 2.9, 3.6) @ S(5.2, 1.4, 5.0), b2)
        for sx in (-1, 1): m.add(tube([(sx * 2.2, 3.7, 8.4), (sx * 2.7, 1.5, 11.5), (sx * 2.5, -2.6, 9.4), (sx * 1.6, -3.4, 4)], [.7] * 4, 6), "teal", spine, m.new_part())
        m.add(lathe([(4.8, .4), (5.0, 1.4), (4.8, 2.4)], 16, .78), "leather", spine @ T(0, 0, -.8), m.new_part())
        for sx, mt in ((-1, "leather"), (1, "leather")): m.add(ball(), mt, spine @ T(sx * 4.6, .9, -.2) @ S(1.5, 1.9, 2.1), m.new_part())
        m.add(tube([(5.3, 1, 1.5), (5.5, 1.1, 4.0)], [.5, .5], 6), "scarf", spine, m.new_part())
    else:
        m.add(lathe([(0, -1.6), (4.2, -1.2), (4.5, 1.5), (4.8, 5), (5.5, 8.6), (4.4, 11.6), (0, 12.4)], 16, .74), "grey", spine @ S(W * br, br, H), tp)
        vp = m.new_part(); a = np.radians(np.linspace(104, 436, 18)); rows = []
        for z, r in ((11.4, 4.3), (9.0, 5.8), (5.0, 5.4), (1.2, 5.3), (-.4, 5.5)): rows.append([(np.cos(t) * r, np.sin(t) * r * .8, z) for t in a])
        m.add(sheet(rows), "olive", spine @ S(W * br, br, H), vp)
        for sx, z in ((-1, 3.0), (1, 3.0), (-1, 7.0), (1, 7.0)): m.add(ball(), "olive", spine @ T(sx * 3.4 * W, 4.2, z) @ S(1.9, 1.1, 1.6), m.new_part())
        m.add(lathe([(5.0, .2), (5.3, 1.1), (5.0, 2.0)], 16, .8), "leather", spine @ T(0, 0, -1.2) @ S(W, 1, 1), m.new_part())
    # --- lengan
    sleeve, fore, hand = {"player": ("samcoat", "samcoat", "dark"), "mira": ("cream", sk, "leather"), "raka": ("grey", "skin2", "dark")}[who]
    wrist = None
    for side, sh, ro, el in ((-1, p["shL"], p["rolL"], p["elL"]), (1, p["shR"], p["rolR"], p["elR"])):
        A = spine @ T(side * (5.1 if who != "raka" else 5.6) * W, 0, 9.4 * H) @ R("x", sh) @ R("y", -side * ro); pt = m.new_part()
        lu, lf = 5.6 * H, 5.0 * H
        m.add(limb(2.35 * W, 1.95 * W, lu), sleeve, A, pt)
        B = A @ T(0, 0, -lu) @ R("x", el)
        m.add(limb(1.95 * W, 1.65 * W, lf), fore, B, pt)
        if who == "player": m.add(tube([(0, 0, -lf + 1.6), (0, 0, -lf + .7)], [2.05, 2.05], 10), "strap", B, m.new_part())
        hp = m.new_part(); m.add(ball(), hand, B @ T(0, .1, -lf - 1.2) @ S(1.85 * W, 1.85 * W, 2.0), hp)
        if side == 1: wrist = B @ T(0, .2, -lf - 1.4) @ R("x", p["wristR"])
        if who == "player" and p.get("ab") and (side == 1 or p["ab"] > .5): infect(m, A, B, lu, lf, p["ab"], p["bob"] + side, m.new_part)
    if p["wpn"] == "staff":
        k = wrist @ R("x", 180 + p["wa"]) @ R("y", p["wb"]); wp = m.new_part()
        m.add(tube([(0, 0, -9), (0, 0, 15)], [.85, .85], 8), "steelD", k, wp)
        m.add(tube([(0, 0, -3), (0, 0, 3)], [1.15, 1.15], 8), "scarf", k, wp)
        m.add(tube([(0, 0, 12.5), (0, 0, 14), (0, 0, 17.5), (0, 0, 19)], [1.2, 2.0, 2.0, 1.1], 10), "metal", k, m.new_part())
        m.add(tube([(0, 0, 14.9), (0, 0, 16.6)], [2.15, 2.15], 10), "glow", k, m.new_part())
        m.add(tube([(0, 0, -10.4), (0, 0, -9)], [1.2, 1.2], 8), "metal", k, wp)
    elif p["wpn"] == "back" and who == "player":
        k = spine @ T(1.0, -8.9, 6) @ R("y", 38); wp = m.new_part()
        m.add(tube([(0, 0, -11), (0, 0, 11)], [.8, .8], 8), "steelD", k, wp); m.add(tube([(0, 0, 9.5), (0, 0, 11), (0, 0, 14)], [1.1, 1.9, 1.3], 10), "metal", k, m.new_part())
        m.add(tube([(0, 0, 11.4), (0, 0, 12.8)], [2.0, 2.0], 10), "glow", k, m.new_part())
    elif p["wpn"] == "wrench":
        k = wrist @ R("x", 90 + p["wa"]); m.add(tube([(0, 0, -2), (0, 0, 7)], [.8, .9], 8), "metal", k); m.add(ball(), "metal", k @ T(0, 0, 8) @ S(1.9, 1.2, 1.9))
    elif p["wpn"] == "baton":
        k = wrist @ R("x", 90 + p["wa"]); m.add(tube([(0, 0, -3.4), (0, 0, 10.5), (0, 0, 11.4)], [.85, 1.05, .6], 9), "dark", k); m.add(tube([(0, 0, 1.4), (0, 0, 2.4)], [1.35, 1.35], 9), "metal", k)
    if p["item"]: m.add(ball(), p["item"], wrist @ T(0, 1.4, -.8) @ S(1.6, 1.6, 2.2), m.new_part())
    # --- kepala
    hs = {"player": 1.0, "mira": .99, "raka": .97}[who]
    neck = spine @ T(0, .3, 11.4 * H); m.add(limb(1.9 * W, 2.0 * W, 2), sk, neck @ T(0, 0, 1.6), m.new_part())
    head = neck @ T(0, .5, 1.4) @ R("z", p["hz"]) @ R("x", -p["hx"]) @ R("y", p["hy"]) @ T(0, 0, 7.6 * hs) @ S(hs)
    fp = m.new_part()
    m.add(ball(18, 24), sk, head @ S(8.0, 7.6, 8.1), fp); m.add(ball(), sk, head @ T(0, 1.8, -3.6) @ S(6.3, 5.4, 5.0), fp)
    for sx in (-1, 1): m.add(ball(), sk, head @ T(sx * 7.9, -.4, -1.8) @ S(1.2, 1.8, 2.3), m.new_part())
    hair(who, m, head, hr, p)
    # --- syal
    if who == "player":
        sp = m.new_part(); rng = np.linspace(0, 2 * np.pi, 15)
        m.add(tube([(np.cos(t) * 4.7, np.sin(t) * 3.9 + .3, 0.2 + .5 * np.sin(t)) for t in rng], [2.05] * 15, 9, cap=False), "samcoatD", neck @ T(0, 0, .3), sp)
    return m, head, fp


def infect(m, A, B, lu, lf, k, ph, part):
    """Transformasi sebagian: jaringan hitam membungkus lengan, sulur menjulur dari pergelangan."""
    m.add(limb(2.9, 2.5, lu), "abyss", A, part()); q = part(); m.add(limb(2.6, 3.0, lf + 1), "abyss", B, q)
    for i in range(3): a = ph + i * 2.1; m.add(tube([(np.cos(a) * 2.4, np.sin(a) * 2.4, -1), (np.cos(a + 1) * 2.7, np.sin(a + 1) * 2.7, -lf * .5), (np.cos(a + 2) * 2.6, np.sin(a + 2) * 2.6, -lf)], [.35, .45, .3], 6), "vein", B, part())
    for i in range(3): a = i * 2.1 + ph; L = (5 + 5 * k); m.add(tube([(0, 0, -lf - 1), (np.cos(a) * 2, np.sin(a) * 2, -lf - 1 - L * .5), (np.cos(a + .9) * 1.4, np.sin(a + .9) * 1.4, -lf - 1 - L)], [1.2, .9, .2], 7), "abyss", B, part())


def burst(m, M, k, ph=0):
    """Sulur yang meledak keluar dari punggung saat berubah wujud. k = 0..1."""
    for i in range(9):
        a = i / 9 * 2 * np.pi + ph; r = 6 + 17 * k; z = 10 + 9 * np.sin(i * 2.3 + ph) * k
        m.add(tube([(0, -1, 7), (np.cos(a) * r * .5, np.sin(a) * r * .4 - 1, z * .8 + 5 * k), (np.cos(a + .35) * r, np.sin(a + .35) * r * .8, z + 4 * k * np.cos(i))], [1.9, 1.5, .25], 8), "abyss", M, m.new_part())
    for i in range(4): a = i * 1.6 + ph; m.add(tube([(np.cos(a) * 4.5, np.sin(a) * 3.8, 1), (np.cos(a + .8) * 5.2, np.sin(a + .8) * 4.4, 6), (np.cos(a + 1.5) * 4.6, np.sin(a + 1.5) * 3.8, 11)], [.4, .6, .3], 6), "vein", M, m.new_part())


def hair(who, m, head, hr, p):
    cap = m.new_part()
    if who == "player":
        m.add(ball(16, 22), hr, head @ T(0, -1.3, 1.7) @ S(8.9, 8.2, 8.0), cap)
        sp = [((-1, 4, 8), (-5, 10.0, 6.4), (-7.0, 7.6, .2), 2.9), ((1, 4.5, 8.2), (-1.6, 11.2, 7), (-3.2, 9.2, .4), 2.9), ((2.5, 4, 8), (3.2, 11.0, 6.8), (1.0, 9.6, -.4), 2.8),
              ((3.5, 3, 8), (7.4, 9.0, 6.4), (6.2, 7.8, .2), 2.8), ((-5, 0, 6), (-10, 2.0, 2), (-8.9, 1.6, -5.4), 2.3), ((5, 0, 6), (10, 2.0, 2), (8.9, 1.6, -5.4), 2.3)]
        up = [((-3, -1, 7.6), (-6, -1, 11.0), (-10.8, -2.2, 8.8), 3.2), ((0, -1.5, 7.6), (-1.5, -2, 12.4), (-6.4, -4.5, 12.2), 3.6), ((3, -1, 7.6), (4, -1, 12.0), (8.8, -2.6, 11.0), 3.5), ((5, -2, 6), (10, -2, 8), (12.2, -3.4, 5.0), 2.7),
              ((-5, -2, 6), (-10, -2, 7), (-12.0, -3.4, 3.6), 2.7), ((0, -5, 6), (0, -11, 7.6), (1.4, -13, 3.4), 3.4), ((-4, -5, 3), (-7, -10, 2), (-7.4, -10.4, -4.6), 3.2), ((4, -5, 3), (7, -10, 2), (7.6, -10.2, -4.2), 3.2),
              ((0, -6, 0), (0, -10.5, -2), (-.6, -9.4, -8.0), 3.4), ((-3.5, -5, -1), (-5.5, -8.4, -4), (-5.4, -7.2, -8.6), 2.6), ((3.5, -5, -1), (5.5, -8.4, -4), (5.2, -7.2, -8.8), 2.6)]
        sp += [((0, 5, 7.6), (1.0, 11.4, 5.0), (.2, 9.8, -2.4), 1.9), ((-4, 3, 7), (-8.6, 8.4, 5), (-8.4, 6.0, -3.2), 2.2)]
        up += [((2, 0, 8), (5, 2, 12.6), (3.6, 4.6, 13.0), 2.2), ((-2, 1, 8), (-5, 3, 12.6), (-8.2, 4.2, 11.6), 2.2), ((-2, -6, 1), (-4, -11, -3), (-2.4, -10.4, -9.4), 2.8)]
        w = p["scarf"] * 1.2
        for a, b, c, r in sp: hair_spike(m, head, hr, m.new_part(), a, b, c, r)
        for a, b, c, r in up: hair_spike(m, head, hr, cap, a, b, (c[0], c[1] - w, c[2]), r)
    elif who == "mira":
        m.add(ball(16, 22), hr, head @ T(0, -1.2, 1.5) @ S(8.8, 8.2, 8.0), cap)
        sp = [((2, 4, 8), (-4, 10.8, 7.2), (-7.4, 7.6, .4), 3.2), ((2, 4.4, 8), (.2, 11.4, 7.2), (-3.0, 9.4, 1.2), 2.9), ((2.6, 4, 8), (5.8, 10.4, 7.0), (6.2, 8.2, .6), 3.0),
              ((-5, .6, 6), (-10, 3.0, 1), (-8.6, 2.8, -8.6), 2.2), ((5, .6, 6), (10, 3.0, 1), (8.6, 2.8, -8.0), 2.2)]
        for a, b, c, r in sp: hair_spike(m, head, hr, m.new_part(), a, b, c, r)
        w = p["scarf"]; s = p["swing"]
        for a, b, c, r in (((0, -5, 4), (0, -10, 1), (0, -9, -5), 4.0),): hair_spike(m, head, hr, cap, a, b, c, r, .6)
        tie = head @ T(0, -8.0, 6.2); m.add(ball(), "teal", tie @ S(2.1, 2.1, 2.1), m.new_part()); tp = m.new_part()  # ekor kuda tinggi
        for dx, r, dz in ((0, 3.5, 0), (-1.8, 2.8, .8), (1.8, 2.8, 1.0)):
            hair_spike(m, tie, hr, tp, (0, -.4, 0), (dx * 1.2, -6.5 - w * 3, 3.0), (dx * 1.5 + s * 2, -6.5 - w * 7, -11 + w * 7 + dz), r, .2, .85)
        gp = m.new_part()  # kacamata kerja di dahi
        m.add(tube([(np.cos(t) * 9.0, np.sin(t) * 8.4 - 1.0, 4.9) for t in np.linspace(0, 2 * np.pi, 17)], [.95] * 17, 6, cap=False), "dark", head, gp)
        for sx in (-1, 1): m.add(ball(), "metal", head @ T(sx * 3.1, 8.2, 5.7) @ R("x", -28) @ S(3.1, 1.3, 2.6), m.new_part()); m.add(ball(), "gog", head @ T(sx * 3.1, 9.1, 5.9) @ R("x", -28) @ S(2.2, .9, 1.8), m.new_part())
    else:
        m.add(ball(16, 22), hr, head @ T(0, -1.7, 2.3) @ S(8.5, 7.7, 7.3), cap)
        for a, b, c, r in [((-4, 3, 7), (-6.2, 8.6, 7.4), (-7.0, 7.0, 2.4), 2.5), ((-2, 4, 8), (-3, 10.2, 8.6), (-4.6, 8.4, 3.6), 2.6), ((0, 4, 8), (.6, 10.6, 9.4), (-.6, 9.2, 4.0), 2.6), ((2, 4, 8), (4, 10.2, 9), (3.4, 8.8, 3.6), 2.6), ((4, 3, 7), (7, 8.2, 7.6), (6.8, 7.0, 2.4), 2.5)]:
            hair_spike(m, head, hr, m.new_part(), a, b, c, r)
        for a, b, c, r in [((0, 0, 8), (0, -2, 12), (-3, -5, 12), 3.0), ((3, 0, 8), (5, -1, 11.5), (4, -5, 11.8), 2.8), ((-3, 0, 8), (-5, -1, 11), (-7, -4, 9), 2.6), ((0, -5, 4), (0, -9.5, 3), (0, -9, -3.5), 3.4)]:
            hair_spike(m, head, hr, cap, a, b, c, r)
        bd = m.new_part(); m.add(ball(), hr, head @ T(0, 1.9, -5.6) @ S(6.0, 5.2, 3.6), bd)
        for sx in (-1, 1): m.add(ball(), hr, head @ T(sx * 6.4, 1.6, -3.0) @ S(1.6, 2.6, 3.4), bd)


def put(img, x, y, col, ok, a=1.0):
    h, w = ok.shape
    if 0 <= x < w and 0 <= y < h and ok[y, x]: img[y, x, :3] = img[y, x, :3] * (1 - a) + (hexc(col) if isinstance(col, str) else col) * a


def face(who, p, head, fp, ox, oy, view_yaw):
    """Wajah digambar per piksel di atas kulit yang terlihat (poni tetap menutupi)."""
    c = CHAR[who]; ky, kz, dy, dz = camera("char"); lash, iris, hi = c["eye"]; sk = MATS[c["skin"]]["ramp"]

    def proj(q):
        w = head @ np.array([*q, 1.0]); return w[0] + ox, w[1] * ky - w[2] * kz + oy

    def vis(q):
        n = head[:3, :3] @ (np.array(q) / np.linalg.norm(q)); return n[1] * dy + n[2] * dz

    def f(img, info):
        ok = (info["PT"] == fp) & (info["M"] > 0)
        # samakan tone kulit: wajah anime cenderung rata, bayangan hanya di bawah rambut
        t = info["tone"]; k = ok & (t > .42); img[k, :3] = sk[3]; k = ok & (t > .74); img[k, :3] = sk[4]
        fwd = head[:3, :3] @ np.array([0, 1.0, 0]); facing = fwd[1]; turn = fwd[0]
        if facing < -.25: return
        big = who != "raka"
        for sx in (-1, 1):
            q = (sx * 3.7, 7.2, -1.5) if abs(turn) < .85 else (sx * 5.6, 5.0, -1.6)
            if vis(q) < .10: continue
            X, Y = proj(q); far = turn * sx > .35; side = abs(turn) > .85
            wd = 1 if (far or side) else 2
            x0 = int(np.floor(X - (wd + 1) / 2 + .5)); y0 = int(round(Y)) - 2
            hgt = 5 if big else 3
            if p["blink"]:
                for i in range(wd + 1): put(img, x0 + i, y0 + hgt - 2, lash, ok)
                continue
            for i in range(wd + 1):
                put(img, x0 + i, y0, lash, ok)
                for j in range(1, hgt): put(img, x0 + i, y0 + j, iris if j < hgt - 1 else hi, ok)
            # pupil dan kilau
            inn = x0 + (0 if sx > 0 else wd)
            put(img, x0 + (wd // 2 if wd > 1 else (0 if turn < 0 else 1)), y0 + 1, lash, ok)
            if big: put(img, x0 + (wd // 2 if wd > 1 else (0 if turn < 0 else 1)), y0 + 2, lash, ok)
            put(img, x0, y0 + 1, "#ffffff", ok)
            out = x0 - 1 if sx < 0 else x0 + wd + 1
            if not far: put(img, out, y0 + (1 if big else 0), lash, ok, .9)
            if big and not far:
                put(img, (x0 if sx < 0 else x0 + wd), y0 + hgt, np.array(sk[2]) * [1, .84, .84], ok, .75); put(img, out, y0 + hgt, np.array(sk[2]) * [1, .84, .84], ok, .6)
            by = y0 - 2
            for i in range(wd + 1): put(img, x0 + i, by + (1 if (who == "raka" and ((i == 0) == (sx > 0))) else 0), MATS[c["hair"]]["ramp"][1], ok, .85)
        q = (0, 7.6, -5.2)
        if vis(q) > .05:
            X, Y = proj(q); X = int(round(X - .5)); Y = int(round(Y))
            if who == "raka":
                k2 = info["PT"] > 0
                for i in (-1, 0, 1): put(img, X + i, Y, "#7a3b36", k2)
            else:
                put(img, X, Y, sk[1], ok); put(img, X + 1, Y, sk[1], ok)
                if p["mouth"]: put(img, X, Y + 1, "#b04a48", ok); put(img, X + 1, Y + 1, "#b04a48", ok)
    return f


def frame(who, p, d, w=96, h=80, ox=48, oy=62):
    q = dict(p); q["yaw"] = p["yaw"] - 45 * d
    m, head, fp = build(who, q)
    return render(m, w, h, ox, oy, "char", space="object", post=face(who, q, head, fp, ox, oy, q["yaw"]), min_cov=8, inner=1.5, soft=1.4, ambient=.34)


# ---------------------------------------------------------------- animasi
def lerp_pose(a, b, t):
    o = dict(b)
    for k, v in a.items():
        if isinstance(v, (int, float)) and not isinstance(v, bool) and isinstance(b[k], (int, float)): o[k] = v + (b[k] - v) * t
        elif t < .5: o[k] = v
    return o


def keys(*ks):
    """ks: [(pose, jumlah frame menuju pose berikutnya), ...] tanpa interpolasi tambahan bila 1."""
    out = []
    for i, (p, n) in enumerate(ks):
        nx = ks[(i + 1) % len(ks)][0]
        for j in range(n): out.append(lerp_pose(p, nx, j / n))
    return out


def anims(who):
    s = np.sin; pi2 = 2 * np.pi; A = {}; W = "back" if who == "player" else None; heavy = who == "raka"
    A["idle"] = [pose(wpn=W, breath=.5 + .5 * s(pi2 * i / 6), dz=0, bob=pi2 * i / 6, scarf=.10 + .06 * s(pi2 * i / 6), swing=.2 * s(pi2 * i / 6), shL=2 + 2 * s(pi2 * i / 6), shR=2 + 2 * s(pi2 * i / 6),
                      hx=1.5 * s(pi2 * i / 6), blink=i == 5, rolL=14, rolR=14) for i in range(6)]

    def cyc(n, hip, knee, arm, el, lean, twist, scarf, sway, lift, splay=3, **kw):
        r = []
        for i in range(n):
            a = pi2 * i / n; l, rr = s(a), s(a + np.pi)
            kn = lambda ph: 6 + knee * max(0, np.cos(ph)) ** 1.3 + (knee * .12 if np.cos(ph) < 0 else 0)
            up = abs(np.cos(a)) * lift
            r.append(pose(hipL=hip * l + lean * .3, hipR=hip * rr + lean * .3, kneeL=kn(a), kneeR=kn(a + np.pi), shL=arm * rr, shR=arm * l, elL=el + 12 * max(0, rr), elR=el + 12 * max(0, l), lean=lean, twist=twist * l, side=sway * l * .5, hz=-twist * l * .8,
                          hx=-lean * .55, lift=up, bob=a, scarf=scarf + .06 * s(2 * a), swing=.5 * s(2 * a), splL=splay, splR=splay, rolL=12, rolR=12, wpn=W, **kw))
        return r
    A["walk"] = cyc(8, 25 if not heavy else 21, 42, 22 if not heavy else 16, 14, 4, 6, .28, 2 if not heavy else 4, .5)
    if who == "player":
        A["run"] = cyc(8, 46, 88, 44, 74, 17, 11, .78, 2, 2.2)
        st = dict(wpn="staff", splL=9, splR=9)
        A["turn"] = [pose(wpn=W, twist=t, hz=t * .6, kneeL=16, kneeR=16, splL=7, splR=7, scarf=.3, swing=.4) for t in (-22, 22)]
        # kombo ringan: ayun kanan-ke-kiri, kiri-ke-kanan, lalu tusukan
        r1 = pose(twist=-42, shR=70, rolR=88, elR=24, shL=24, elL=70, lean=2, hipL=16, hipR=-14, kneeL=14, kneeR=12, wa=24, hz=34, **st)
        a1 = pose(twist=6, shR=80, rolR=22, elR=6, shL=-16, elL=50, lean=13, hipL=34, hipR=-24, kneeL=34, kneeR=10, wa=2, scarf=.6, hz=-4, dy=2.5, **st)
        b1 = pose(twist=44, shR=80, rolR=-40, elR=14, shL=-34, elL=40, lean=12, hipL=34, hipR=-24, kneeL=36, kneeR=12, wa=0, scarf=.5, hz=-32, dy=3, **st)
        rec = pose(twist=18, shR=36, rolR=6, elR=40, shL=0, elL=40, lean=5, hipL=14, hipR=-8, kneeL=16, kneeR=10, wa=-14, scarf=.25, dy=1, **st)
        A["attack1"] = [r1, lerp_pose(r1, a1, .5), a1, b1, lerp_pose(b1, rec, .5), rec]
        r2 = pose(twist=50, shR=76, rolR=-52, elR=40, shL=-20, elL=50, lean=5, hipL=-12, hipR=18, kneeL=10, kneeR=22, wa=10, scarf=.3, hz=-36, dy=1, **st)
        a2 = pose(twist=-6, shR=84, rolR=14, elR=6, shL=20, elL=70, lean=14, hipL=-26, hipR=36, kneeL=10, kneeR=36, wa=2, scarf=.6, hz=6, dy=3, **st)
        b2 = pose(twist=-50, shR=76, rolR=72, elR=8, shL=34, elL=70, lean=11, hipL=-26, hipR=36, kneeL=12, kneeR=38, wa=6, scarf=.5, hz=34, dy=3.5, **st)
        rec2 = pose(twist=-18, shR=34, rolR=30, elR=36, shL=10, elL=50, lean=5, hipL=-8, hipR=14, kneeL=10, kneeR=16, wa=-10, scarf=.25, dy=1, **st)
        A["attack2"] = [r2, lerp_pose(r2, a2, .5), a2, b2, lerp_pose(b2, rec2, .5), rec2]
        r3 = pose(twist=-36, shR=-34, rolR=14, elR=112, shL=66, elL=20, lean=-4, hipL=24, hipR=-20, kneeL=36, kneeR=26, wa=8, scarf=.2, hz=32, dy=-3, **st)
        a3 = pose(twist=30, shR=86, rolR=4, elR=2, shL=-40, elL=60, lean=18, hipL=52, hipR=-36, kneeL=52, kneeR=6, wa=0, scarf=.9, hz=-24, dy=7, **st)
        A["attack3"] = [r3, lerp_pose(r3, a3, .3), a3, lerp_pose(a3, r3, .05), lerp_pose(a3, rec, .5), rec]
        # serangan kuat: angkat dua tangan, hantam tanah
        h0 = pose(shR=112, rolR=10, elR=66, shL=104, rolL=-16, elL=76, lean=-8, hipL=8, hipR=-14, kneeL=26, kneeR=26, wa=14, scarf=.2, hx=4, **st)
        h1 = pose(shR=158, rolR=6, elR=56, shL=152, rolL=-16, elL=66, lean=-14, hipL=14, hipR=-22, kneeL=22, kneeR=16, wa=12, scarf=.25, lift=1.5, hx=8, **st)
        h2 = pose(shR=128, rolR=2, elR=10, shL=122, rolL=-24, elL=26, lean=16, hipL=40, hipR=-30, kneeL=42, kneeR=12, wa=0, scarf=.9, dy=3, lift=2, **st)
        h3 = pose(shR=74, rolR=0, elR=6, shL=74, rolL=-26, elL=18, lean=32, hipL=62, hipR=-26, kneeL=78, kneeR=34, wa=0, scarf=1.0, dy=5, hx=-18, **st)
        A["heavy"] = [h0, lerp_pose(h0, h1, .6), h1, h2, h3, lerp_pose(h3, rec, .06), lerp_pose(h3, rec, .5), rec]
        # guling
        def roll(i, n):
            t = i / n; q = pose(hipL=112, hipR=104, kneeL=118, kneeR=112, shL=70, shR=70, elL=100, elR=100, rolL=0, rolR=0, hx=-34, lean=36, wpn=W, scarf=.7, ground=False); q["roll"] = 360 * t; return q
        d0 = pose(lean=28, hipL=50, hipR=-14, kneeL=60, kneeR=30, shL=40, shR=40, elL=60, elR=60, scarf=.6, wpn=W, hx=-10, dy=1)
        d5 = pose(lean=24, hipL=64, hipR=10, kneeL=96, kneeR=60, shL=30, shR=50, elL=40, elR=50, scarf=.7, wpn=W, splL=8, splR=8)
        A["dodge"] = [d0, roll(1, 5), roll(2, 5), roll(3, 5), roll(4, 5), d5, lerp_pose(d5, A["idle"][0], .55)]
        A["hurt"] = [pose(lean=-18, hx=-14, shL=-20, shR=-24, rolL=44, rolR=44, elL=40, elR=40, hipL=22, hipR=-8, kneeL=14, kneeR=26, wpn=W, scarf=.4, blink=True, mouth=1, dy=-2),
                     pose(lean=8, hx=10, shL=20, shR=14, rolL=24, rolR=24, elL=50, elR=50, hipL=12, hipR=-6, kneeL=26, kneeR=26, wpn=W, scarf=.3, blink=True),
                     pose(lean=4, hx=4, shL=10, shR=8, rolL=16, rolR=16, elL=30, elR=30, kneeL=14, kneeR=14, wpn=W, scarf=.2)]
        f0 = pose(lean=12, hx=16, kneeL=60, kneeR=52, hipL=40, hipR=34, shL=10, shR=10, elL=30, elR=30, wpn=W, blink=True, scarf=.2)
        f1 = pose(lean=20, hx=22, kneeL=104, kneeR=100, hipL=26, hipR=22, shL=16, shR=16, elL=20, elR=20, wpn=W, blink=True, scarf=.1)
        A["defeat"] = [A["hurt"][0], f0, f1, dict(f1, lean=34, hx=26), dict(f1, fall=.45, lean=30), dict(f1, fall=1.0, lean=6, hipL=8, hipR=14, kneeL=10, kneeR=24, hx=0, shL=120, shR=30, elL=30)]
        A["climb"] = [pose(hipL=62 if i % 2 else 16, hipR=16 if i % 2 else 62, kneeL=78 if i % 2 else 24, kneeR=24 if i % 2 else 78, shL=(150, 128, 104, 128)[i], shR=(104, 128, 150, 128)[i], elL=26, elR=26, lean=4, wpn=W, scarf=.05, side=(-3, 0, 3, 0)[i], ground=False, dz=(0, 1, 0, 1)[i] - 1) for i in range(4)]
    if who == "player":
        # ubah wujud: mencengkeram dada, lengan berubah dulu (sebagian), lalu sulur meledak menutupi badan
        c0 = pose(wpn=W, lean=10, hx=12, shL=46, shR=52, elL=104, elR=108, rolL=-18, rolR=-20, kneeL=26, kneeR=22, hipL=20, hipR=10, blink=True, scarf=.2)
        c1 = dict(c0, lean=22, hx=20, kneeL=62, kneeR=56, hipL=42, hipR=30, ab=.4)
        c2 = pose(wpn=W, lean=-10, hx=-24, shL=-30, shR=-34, elL=30, elR=30, rolL=54, rolR=56, kneeL=30, kneeR=26, hipL=18, hipR=4, ab=1.0, bs=.55, mouth=1, scarf=.7, splL=9, splR=9)
        A["transform"] = [c0, c1, dict(c1, ab=.8, bs=.2, bob=1), dict(c2, bob=1.6), dict(c2, bs=.8, bob=2.4), dict(c2, bs=1.0, bob=3.2, lift=1)]
        # lengan ABYSS dalam wujud manusia
        l0 = pose(wpn=W, twist=-34, shR=30, rolR=60, elR=70, shL=30, elL=60, lean=0, hipL=14, hipR=-10, kneeL=14, kneeR=12, hz=28, ab=.45, splL=8, splR=8)
        l1 = pose(wpn=W, twist=24, shR=88, rolR=4, elR=4, shL=-24, elL=50, lean=14, hipL=36, hipR=-24, kneeL=36, kneeR=10, hz=-20, ab=.5, dy=3, scarf=.6, splL=8, splR=8)
        A["partial"] = [l0, lerp_pose(l0, l1, .6), l1, dict(l1, bob=1), lerp_pose(l1, l0, .5)]
        # kelelahan: berlutut, bahu naik turun
        e0 = pose(wpn=W, lean=30, hx=22, hipL=78, hipR=8, kneeL=92, kneeR=96, shL=40, elL=30, rolL=6, shR=54, elR=20, rolR=2, scarf=.1, blink=True, mouth=1)
        A["exhaust"] = [dict(e0, breath=.5 + .5 * s(pi2 * i / 6), hx=22 + 6 * s(pi2 * i / 6), lean=30 + 2 * s(pi2 * i / 6), blink=i % 3 != 0) for i in range(6)]
    n0 = A["idle"][0]
    it = pose(shR=62, elR=46, rolR=2, shL=8, elL=30, lean=13, hx=8, hipL=12, hipR=-6, kneeL=22, kneeR=18, wpn=W, scarf=.15)
    A["interact"] = [lerp_pose(n0, it, .5), it, dict(it, shR=54, elR=62, lean=15), lerp_pose(it, n0, .6)]
    us = pose(shR=86, elR=108, rolR=-14, shL=12, elL=40, hx=-9, lean=-3, wpn=W, item="glass" if who == "player" else "leather", scarf=.12)
    if who == "player": A["use"] = [lerp_pose(n0, dict(us, shR=50, elR=80), .7), us, dict(us, hx=-14, shR=90), lerp_pose(us, n0, .6)]
    if who == "mira":
        wk = pose(shR=58, elR=60, rolR=0, shL=52, elL=70, rolL=-4, lean=18, hx=14, hipL=66, hipR=20, kneeL=104, kneeR=106, wpn="wrench", wa=20)
        A["work"] = [wk, dict(wk, shR=50, wa=0), dict(wk, shR=46, wa=-24, hx=12), dict(wk, shR=52, wa=0)]
    if who == "raka":
        cr = pose(shL=44, shR=44, elL=96, elR=92, rolL=-22, rolR=-26, lean=-2, splL=8, splR=8)
        A["guard"] = [dict(cr, breath=.5 + .5 * s(pi2 * i / 4), hz=(0, 14, 0, -14)[i], blink=False) for i in range(4)]
    if who in ("mira", "raka"):
        tk = pose(shR=42, elR=78, rolR=10, shL=6, elL=22, breath=.4, hx=2)
        A["talk"] = [n0, tk, dict(tk, shR=50, elR=62, rolR=20, hx=-3, mouth=1), dict(tk, shR=40, elR=84)]
    return A


# frame khusus yang butuh transformasi seluruh badan
_build0 = build


def build(who, p):  # noqa: F811
    m, head, fp = _build0(who, dict(p, yaw=0)); X = np.eye(4)
    if p.get("roll"): X = T(0, 0, 13.5) @ R("x", -p["roll"]) @ T(0, -3, -23)
    if p.get("bs"): burst(m, T(0, 0, 16), p["bs"], p["bob"])
    if p.get("fall"): f = p["fall"]; X = T(0, -16 * f, 4.5 * f) @ R("x", -84 * f)
    X = R("z", p["yaw"]) @ X
    for i in range(len(m.v)):
        m.v[i] = m.v[i] @ X[:3, :3].T + X[:3, 3]; m.n[i] = m.n[i] @ X[:3, :3].T
    return m, X @ head, fp


if __name__ == "__main__":
    import sys
    out = sys.argv[1]
    if len(sys.argv) > 2:
        A = anims(sys.argv[2])
        for nm in sys.argv[3].split(","): contact([frame(sys.argv[2], q, d) for d in (0, 1, 2, 4) for q in A[nm]], f"{out}/a_{nm}.png", 3, len(A[nm]))
        sys.exit()
    for who in CHAR: contact([frame(who, pose(wpn="back" if who == "player" else None, scarf=.12), d) for d in range(8)], f"{out}/{who}.png", 5, 8)
