"""Wujud ABYSS milik Sam: zirah organik hitam, tudung sulur bergigi dengan mata merah di dalamnya, empat tentakel berujung tulang.

Kerangkanya sama dengan chars.py (pose() yang sama), jadi gerakannya sefamili dengan Sam.
"""
import numpy as np
from render import *
from chars import pose, lerp_pose as _lerp

PI2 = 2 * np.pi
C, Sn = np.cos, np.sin
W, H, OX, OY = 128, 112, 64, 84
EXTRA = dict(tp=0, spread=1.0, tup=0, jaw=.25, lash=0, blade=0, bladeL=0, guard=0)


def lerp_pose(a, b, t): return _lerp({**EXTRA, **a}, {**EXTRA, **b}, t)


def tentacle(m, M, base, side, ph, reach, up, curl, blade=True, n=9, r=2.3):
    """Tentakel melengkung dari punggung; ph = fase gerak, reach/up = arah ujung, curl = lengkung."""
    s = np.linspace(0, 1, n); tip = np.array(reach, float); b = np.array(base, float); mid = b + (tip - b) * .45 + np.array([side * 5, -7, up])
    pts = (1 - s)[:, None] ** 2 * b + 2 * (s * (1 - s))[:, None] * mid + s[:, None] ** 2 * tip
    pts[:, 0] += Sn(ph + s * 4.2) * curl * s; pts[:, 2] += C(ph * 1.3 + s * 3.4) * curl * .7 * s
    m.add(tube(pts, list(r * (1 - s * .62)), 9), "abyss", M, m.new_part())
    if blade:
        d = pts[-1] - pts[-3]; d = d / (np.linalg.norm(d) + 1e-6); e = pts[-1]; q = m.new_part()
        m.add(tube([e - d * 1.5, e + d * 2.6, e + d * 8.6 + np.array([0, 0, -1.4])], [1.5, 1.35, .12], 7, .55), "fang", M, q)
    return pts


def build(p):
    m = Mesh(); th, sh = 8.6, 8.6; k = 1.16

    def foot(side, hip, spl, knee):
        B = R("x", hip) @ R("y", -side * spl) @ T(0, 0, -th) @ R("x", -knee); return (B @ np.array([0, 0, -sh, 1]))[2]
    zl, zr = foot(-1, p["hipL"], p["splL"], p["kneeL"]), foot(1, p["hipR"], p["splR"], p["kneeR"])
    hz = -min(zl, zr) + 2.2 if p["ground"] else th + sh + 2
    X = np.eye(4)
    if p.get("fall"): f = p["fall"]; X = T(0, -10 * f, 5 * f) @ R("x", -80 * f)
    root = R("z", p["yaw"]) @ X @ T(p["dx"], p["dy"], hz + p["dz"] + p["lift"]) @ R("y", p["side"]) @ R("x", -p["lean"] * .35); part = m.new_part
    for side, hip, spl, knee, ft in ((-1, p["hipL"], p["splL"], p["kneeL"], p["footL"]), (1, p["hipR"], p["splR"], p["kneeR"], p["footR"])):
        A = root @ T(side * 3.3, 0, 0) @ R("x", hip) @ R("y", -side * spl); q = part()
        m.add(tube([(0, 0, 1), (0, .6, -3), (0, 0, -th)], [3.4, 3.7, 2.4], 10), "abyss", A, q); m.add(ball(), "abyssP", A @ T(side * .6, 2.0, -4) @ S(2.3, 1.7, 3.8), part())
        B = A @ T(0, 0, -th) @ R("x", -knee); m.add(tube([(0, .4, .6), (0, -.8, -3.4), (0, 0, -sh)], [2.5, 2.8, 1.7], 10), "abyss", B, q)
        m.add(tube([(0, 2.0, 1.6), (0, 2.2, -2), (0, 1.4, -5.4)], [.5, 1.3, .3], 7), "abyssP", B, part())
        F = B @ T(0, 0, -sh) @ R("x", hip * -.45 + knee * .55 + ft); m.add(ball(), "abyss", F @ T(0, 1.2, 0) @ S(2.4, 3.6, 1.8), part())
        for a in (-1, 0, 1): m.add(tube([(a * 1.4, 3.0, .3), (a * 2.0, 6.2, -1.1)], [.95, .15], 6), "fang", F, part())
    br = 1 + p["breath"] * .04; sp = root @ T(0, 0, 1) @ R("x", -p["lean"] * .65) @ R("z", p["twist"])
    m.add(lathe([(0, -2), (4.0, -1.4), (4.0, 1.6), (4.7, 5), (6.9, 10), (6.2, 13.6), (0, 15)], 16, .72), "abyss", sp @ S(br, br, 1), part())
    for i in range(4):  # pelat rusuk yang mengunci di depan dada
        z = 3.0 + i * 2.7; w = 4.2 + i * .85
        for sx in (-1, 1): m.add(tube([(sx * w * br, .2, z + 1.4), (sx * w * .74, 3.6, z + .7), (sx * .9, 4.6, z - .8)], [.5, 1.05, .35], 7), "abyssP", sp, part())
    m.add(ball(), "redE", sp @ T(0, 4.5, 9.6) @ S(1.25, .8, 2.2 + p["breath"] * .3), part())
    for sx in (-1, 1): m.add(tube([(sx * 1.0, 4.7, 9.4), (sx * 2.8, 4.7, 11.4), (sx * 4.8, 3.2, 12.6)], [.42, .4, .2], 5), "vein", sp, part()); m.add(tube([(sx * .8, 4.7, 7.6), (sx * 1.8, 4.2, 4.6), (sx * 1.2, 3.6, 1.0)], [.38, .36, .2], 5), "vein", sp, part())
    # sisa mantel: juntai sobek di pinggang
    sw = p["swing"]; sc = p["scarf"]
    for i in range(7):
        a = np.radians(196 + i * 28); L = 9 + (i % 2) * 3; bx, by = C(a) * 4.6, Sn(a) * 3.6
        m.add(tube([(bx, by, 1.2), (bx * 1.35 + sw, by * 1.4 - sc * 3, -L * .45 + sc * 2), (bx * 1.5 + sw * 2, by * 1.6 - sc * 8, -L + sc * 7)], [1.9, 1.6, .2], 7, .45), "samcoatD", sp, part())
    # bahu dan lengan
    for side, s_, ro, el, bl in ((-1, p["shL"], p["rolL"], p["elL"], p.get("bladeL", 0)), (1, p["shR"], p["rolR"], p["elR"], p.get("blade", 0))):
        A = sp @ T(side * 7.0, 0, 12.2) @ R("x", s_) @ R("y", -side * ro); q = part()
        m.add(ball(), "abyssP", A @ T(side * .6, 0, .6) @ S(3.5, 3.4, 3.2), part())
        for i in range(2): m.add(tube([(side * 1.6, -1 + i * 1.8, 2.0), (side * 4.6, -2.6 + i * 1.8, 6.0 - i * 1.6)], [1.1, .15], 6), "abyssP", A, part())
        m.add(tube([(0, 0, 0), (0, .5, -3), (0, 0, -7.4)], [2.5, 2.7, 1.9], 10), "abyss", A, q); B = A @ T(0, 0, -7.4) @ R("x", el)
        m.add(tube([(0, 0, .4), (0, -.4, -3.4), (0, 0, -7.0)], [2.1, 2.9, 1.8], 10), "abyss", B, q); m.add(tube([(0, -2.2, 2.2), (0, -2.8, -2), (0, -1.8, -5)], [.2, 1.2, .3], 7), "abyssP", B, part())
        if bl > 0:  # Tendril Blade: lengan memanjang menjadi bilah
            L = 6 + 20 * bl; q2 = part()
            m.add(tube([(0, 0, -6), (0, .6, -8.6), (0, 1.4, -8 - L * .45), (0, -.4, -8 - L)], [2.2, 2.6, 2.1, .15], 9, .42), "abyss", B @ R("z", 90), q2)
            m.add(tube([(1.9, .4, -8), (2.9, 1.0, -8 - L * .5), (.7, -.2, -9.6 - L)], [.35, .75, .12], 6), "fang", B @ R("z", 90), part()); m.add(tube([(0, 1.0, -7), (0, 1.6, -8 - L * .6)], [.45, .2], 5), "vein", B, part())
        else:
            m.add(ball(), "abyss", B @ T(0, 0, -8.2) @ S(2.0, 2.0, 2.1), part())
            for a in (-1, 0, 1): m.add(tube([(a * 1.2, .4, -9.4), (a * 1.8, 1.3, -12.0), (a * 1.3, .5, -14.2)], [.85, .7, .1], 6), "fang", B, part())
    # Abyss Guard: tentakel menganyam perisai di depan
    g = p.get("guard", 0)
    if g > 0:
        for i in range(7):
            a = (i - 3) * .34; x = Sn(a) * 13; m.add(tube([(x * .35, 5, 3), (x * 1.05, 11.5 * C(a) + 1, 6 + 4 * g), (x * .9, 11 * C(a), 14 + 6 * g), (x * .25, 7, 18 + 8 * g)], [1.5, 2.5, 2.1, .3], 8, .6), "abyss" if i % 2 else "abyssP", sp, part())
        for i in range(3): z = 7 + i * 5.5; m.add(tube([(-9.5, 8.5, z), (0, 13.6, z + 1.2), (9.5, 8.5, z)], [.35, .55, .35], 6), "vein", sp, part())
    # empat tentakel punggung, bergerak sendiri-sendiri
    ph = p.get("tp", 0); sprd = p.get("spread", 1.0); lash = p.get("lash", 0); up = p.get("tup", 0)
    for i, (sx, z, rx, ry, rz) in enumerate(((-1, 11, -21, -9, 23), (1, 11, 21, -9, 23), (-1, 6, -20, -10, 4), (1, 6, 20, -10, 4))):
        tgt = np.array([rx * sprd, ry, rz + up * (12 if i < 2 else 16)]); base = (sx * 2.6, -3.4, z)
        if lash > 0 and i in (1, 3): tgt = tgt * (1 - lash) + np.array([sx * 3.5, 30, 11 + (3 if i == 1 else -3)]) * lash
        tentacle(m, sp, base, sx, ph + i * 1.7, tgt, 9 if i < 2 else 2, 2.6 * (1 - lash * .6), r=2.2)
    # kepala: rongga gelap di dalam tudung sulur; tepinya bergigi
    hd = sp @ T(0, 1.4, 16.2) @ R("z", p["hz"]) @ R("x", -p["hx"]) @ R("y", p["hy"]); m.add(tube([(0, -1, -3), (0, 0, 2)], [2.8, 2.6], 9), "abyss", hd, part()); v = hd @ T(0, 0, 5.4)
    face = part(); m.add(ball(16, 20), "abyss", v @ T(0, .6, 0) @ S(5.2, 5.2, 6.2), face)
    for i in range(9):  # kelopak tudung menyapu ke belakang, ujungnya mencuat seperti tanduk
        a = np.radians(-20 + i * 27.5); cx, cz = C(a), Sn(a); L = 1.0 + (.75 if i in (2, 6) else .1 if i % 2 else .32)
        m.add(tube([(cx * 5.0, 5.4, cz * 6.6 - .2), (cx * 7.0, 1.0, cz * 7.8), (cx * 7.4, -4.6, cz * 5.6 - 1), (cx * 10.2 * L, -7.0 * L, cz * 4.6 * L - 3.4)], [1.1, 2.7, 2.5, .2], 8, .62), "abyssP" if i % 2 else "abyss", v, part())
    jaw = p.get("jaw", .25)
    for i in range(7):  # gigi di tepi tudung: atas dan bawah
        a = (i - 3) * .36; m.add(tube([(Sn(a) * 5.4, 5.0 * C(a) + .8, 7.0 - abs(i - 3) * 1.0), (Sn(a) * 5.2, 5.8 * C(a) + 1.0, 4.9 - abs(i - 3) * .9)], [.75, .08], 5), "fang", v, part())
    jw = v @ T(0, 0, -3.6 - jaw * 2.2) @ R("x", jaw * 16); m.add(tube([(-4.6, 1.2, .8), (-2.6, 5.2, -.6), (0, 6.2, -1.0), (2.6, 5.2, -.6), (4.6, 1.2, .8)], [1.2, 1.35, 1.4, 1.35, 1.2], 8), "abyss", jw, part())
    for i in range(6): a = (i - 2.5) * .36; m.add(tube([(Sn(a) * 4.8, 5.4 * C(a) + .6, -.4), (Sn(a) * 4.5, 5.6 * C(a) + .7, 2.5 - abs(i - 2.5) * .3)], [.7, .08], 5), "fang", jw, part())
    e = part()
    for sx in (-1, 1):
        m.add(ball(), "redE", v @ T(sx * 2.6, 5.5, .8) @ R("y", sx * 26) @ S(2.3, .8, 1.35), e); m.add(ball(8, 10), "redE", v @ T(sx * 4.1, 4.6, 3.3) @ S(.95, .6, .75), e)
    return m


def frame(_who, p, d):
    q = dict(p); q["yaw"] = p["yaw"] - 45 * d
    return render(build(q), W, H, OX, OY, "char", space="object", min_cov=8, inner=1.5, soft=1.4, ambient=.36)


def anims(_who="abyss"):
    s = Sn; A = {}; crouch = dict(kneeL=30, kneeR=30, hipL=22, hipR=16, lean=14, hx=6, splL=9, splR=9)
    A["idle"] = [pose(**{**crouch, "breath": .5 + .5 * s(PI2 * i / 6), "shL": 16 + 3 * s(PI2 * i / 6), "shR": 16 - 3 * s(PI2 * i / 6), "elL": 38, "elR": 38, "rolL": 22, "rolR": 22, "swing": .3 * s(PI2 * i / 6)}) | dict(tp=PI2 * i / 6, jaw=.2 + .15 * s(PI2 * i / 6)) for i in range(6)]

    def cyc(n, hip, knee, arm, el, lean, twist, scarf, sway, lift, spread, up):
        r = []
        for i in range(n):
            a = PI2 * i / n; l, rr = s(a), s(a + np.pi); kn = lambda f: 16 + knee * max(0, C(f)) ** 1.3
            r.append(pose(hipL=hip * l + lean * .5, hipR=hip * rr + lean * .5, kneeL=kn(a), kneeR=kn(a + np.pi), shL=arm * rr + 8, shR=arm * l + 8, elL=el + 10 * max(0, rr), elR=el + 10 * max(0, l), lean=lean, twist=twist * l, side=sway * l * .5, hz=-twist * l * .8,
                          hx=lean * -.45, lift=abs(C(a)) * lift, scarf=scarf, swing=.5 * s(2 * a), splL=6, splR=6, rolL=22, rolR=22) | dict(tp=a, spread=spread, tup=up, jaw=.25))
        return r
    A["walk"] = cyc(8, 27, 40, 20, 36, 16, 8, .22, 3, .7, 1.0, 0); A["run"] = cyc(8, 50, 84, 40, 60, 34, 12, .8, 3, 3.0, .8, .25)
    A["turn"] = [pose(**crouch, twist=t, shL=16, shR=16, elL=40, elR=40, rolL=22, rolR=22) | dict(tp=t * .05) for t in (-22, 22)]
    st = dict(splL=10, splR=10, shL=20, elL=60, rolL=26); B = dict(blade=1.0, jaw=.7, spread=1.05)
    # kombo Tendril Blade: sabet kanan-kiri, balik kiri-kanan, lalu tusuk berputar
    r1 = pose(**st, twist=-52, shR=72, rolR=92, elR=18, lean=8, hipL=20, hipR=-14, kneeL=26, kneeR=20, hz=38) | {**B, "blade": .7, "tp": 0}
    a1 = pose(**st, twist=8, shR=82, rolR=18, elR=4, lean=20, hipL=42, hipR=-28, kneeL=44, kneeR=14, scarf=.6, dy=3) | {**B, "tp": .6}
    b1 = pose(**st, twist=54, shR=82, rolR=-44, elR=8, lean=18, hipL=42, hipR=-28, kneeL=46, kneeR=16, scarf=.5, hz=-36, dy=4) | {**B, "tp": 1.2}
    rc = pose(**st, twist=16, shR=34, rolR=20, elR=40, lean=14, hipL=22, hipR=0, kneeL=30, kneeR=24, scarf=.2, dy=1) | {**B, "blade": .35, "tp": 2}
    A["attack1"] = [r1, lerp_pose(r1, a1, .5), a1, b1, lerp_pose(b1, rc, .5), rc]
    r2 = dict(b1, hipL=-14, hipR=24, scarf=.3, dy=1, tp=2); a2 = dict(a1, twist=-10, hipL=-30, hipR=42, kneeL=14, kneeR=44, tp=2.6); b2 = dict(r1, blade=1.0, twist=-58, lean=16, hipL=-30, hipR=42, kneeL=16, kneeR=46, dy=4, scarf=.5, tp=3.2)
    A["attack2"] = [r2, lerp_pose(r2, a2, .5), a2, b2, lerp_pose(b2, rc, .5), rc]
    r3 = pose(splL=11, splR=11, twist=-40, shR=-40, rolR=20, elR=110, shL=-36, elL=110, rolL=20, lean=-4, hipL=30, hipR=-20, kneeL=46, kneeR=34, hz=30, dy=-4) | dict(blade=.6, bladeL=.6, jaw=1, spread=1.15, tup=.6, tp=0)
    a3 = pose(splL=11, splR=11, twist=10, shR=88, rolR=2, elR=0, shL=88, rolL=2, elL=0, lean=28, hipL=58, hipR=-38, kneeL=58, kneeR=8, scarf=.95, dy=9) | dict(blade=1.15, bladeL=1.15, jaw=1, spread=.8, lash=.8, tp=1)
    A["attack3"] = [r3, lerp_pose(r3, a3, .3), a3, lerp_pose(a3, r3, .05), lerp_pose(a3, rc, .5), rc]
    # Hook Lash: tentakel kanan melesat ke depan, sisanya digambar di dalam game
    l0 = pose(**{**crouch, "twist": -26, "shR": 10, "elR": 80, "shL": 40, "elL": 40, "rolR": 34, "rolL": 20}) | dict(spread=1.25, tup=.5, tp=0, jaw=.4)
    l1 = pose(splL=11, splR=11, twist=20, shR=84, elR=6, rolR=10, shL=0, elL=60, rolL=30, lean=22, hipL=40, hipR=-24, kneeL=44, kneeR=14, dy=3, scarf=.5) | dict(lash=1.0, spread=1.0, tp=1, jaw=.9)
    A["lash"] = [l0, lerp_pose(l0, l1, .6), l1, dict(l1, tp=1.6), dict(l1, tp=2.2, lash=.8), lerp_pose(l1, l0, .5)]
    gd = pose(**{**crouch, "kneeL": 44, "kneeR": 40, "hipL": 34, "hipR": 24, "shL": 62, "shR": 62, "elL": 70, "elR": 70, "rolL": -14, "rolR": -14, "lean": 18, "hx": 10}); A["guard"] = [dict(gd) | dict(guard=t, spread=.8, tp=t * 3) for t in (.35, .8, 1.0, 1.06)]
    # Rift Step: badan mengurai jadi sulur
    A["dodge"] = [pose(lean=50, hx=-30, hipL=60, hipR=-30, kneeL=70, kneeR=30, shL=-40, shR=-40, elL=20, elR=20, rolL=30, rolR=30, scarf=1.0, ground=False, dz=-2 + i) | dict(spread=.55, tup=-.2, tp=i * .9, jaw=.6) for i in range(4)]
    A["hurt"] = [pose(lean=-16, hx=-16, shL=-20, shR=-24, rolL=50, rolR=50, elL=30, elR=30, hipL=22, hipR=-8, kneeL=20, kneeR=30, splL=8, splR=8, dy=-2) | dict(tp=.5, jaw=1, spread=1.15, tup=.4), pose(**crouch, shL=20, shR=14, rolL=24, rolR=24, elL=50, elR=50) | dict(tp=1.2, jaw=.6)]
    rr_ = pose(lean=-12, hx=-26, shL=-34, shR=-34, rolL=60, rolR=60, elL=44, elR=44, hipL=16, hipR=6, kneeL=24, kneeR=24, splL=12, splR=12)
    A["roar"] = [pose(**{**crouch, "lean": 26, "kneeL": 50, "kneeR": 50, "hipL": 40, "hipR": 34, "shL": 50, "shR": 50, "elL": 100, "elR": 100}) | dict(tp=0, spread=.6), *[dict(rr_) | dict(jaw=1.25, spread=1.25, tup=.8, tp=i * 1.1, breath=1 - i * .2) for i in range(4)]]
    it = pose(**{**crouch, "lean": 22, "hx": 14, "shR": 60, "elR": 40, "rolR": 4, "shL": 14, "elL": 40}); A["interact"] = [lerp_pose(A["idle"][0], it, .5), it, dict(it, shR=54, tp=1), lerp_pose(it, A["idle"][0], .6)]
    # dipakai ABYSS Mirror: tersungkur dan mengurai
    k0 = pose(lean=34, hx=26, hipL=78, hipR=8, kneeL=92, kneeR=96, shL=40, elL=30, rolL=6, shR=54, elR=20, rolR=2)
    A["fall"] = [dict(A["hurt"][0]), dict(k0) | dict(spread=.9, tup=-.4, tp=1), dict(k0, lean=50, hx=34) | dict(spread=.8, tup=-.9, tp=2), dict(k0, lean=66, hx=40) | dict(spread=.7, tup=-1.2, tp=3)]
    return A


if __name__ == "__main__":
    import sys
    out = sys.argv[1]; A = anims()
    contact([frame("", A["idle"][0], d) for d in range(8)], f"{out}/abyss.png", 3, 8)
    names = sys.argv[2].split(",") if len(sys.argv) > 2 else list(A); fr = [(n, q) for n in names for q in A[n]]
    contact([frame("", q, 1) for _, q in fr], f"{out}/abyss_an.png", 2, 10)
