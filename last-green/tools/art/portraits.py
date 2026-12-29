"""Potret visual novel 152x176: bentuk kurva -> masker piksel, diwarnai cel-shading dengan garis gelap bertint.

Ekspresi (PRD 10.1): neutral, happy, worried, angry, sad, surprised, determined.
"""
import numpy as np
from PIL import Image, ImageDraw
from render import hexc, mix, save
W, H, Q = 152, 176, 4
EXPR = ["neutral", "happy", "worried", "angry", "sad", "surprised", "determined"]


def cr(pts, closed=True, n=9):
    """Catmull-Rom; titik (x, y, 1) menjadi sudut tajam."""
    P_ = [tuple(p[:2]) for p in pts]; sharp = [len(p) > 2 for p in pts]; out = []; m = len(P_)
    for i in range(m if closed else m - 1):
        p1, p2 = np.array(P_[i]), np.array(P_[(i + 1) % m]); p0 = np.array(P_[i - 1] if (closed or i > 0) else P_[i]); p3 = np.array(P_[(i + 2) % m] if (closed or i + 2 < m) else P_[(i + 1) % m])
        if sharp[i]: p0 = p1
        if sharp[(i + 1) % m]: p3 = p2
        for t in np.linspace(0, 1, n, endpoint=False): out.append(tuple(.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t ** 2 + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)))
    if not closed: out.append(P_[-1])
    return out


def mir(pts): return [(W - 1 - p[0], *p[1:]) for p in pts]


BODY = [1.0]


class Art:
    def __init__(self): self.c = np.zeros((H, W, 3), np.float32); self.a = np.zeros((H, W), bool)

    def mask(self, pts, raw=False):
        if BODY[0] != 1: pts = [(76 + (p[0] - 76) * (BODY[0] if p[1] > 126 else BODY[0] + (1 - BODY[0]) * min(1, max(0, (126 - p[1]) / 12))), *p[1:]) for p in pts]
        im = Image.new("L", (W * Q, H * Q)); ImageDraw.Draw(im).polygon([(x * Q, y * Q) for x, y in (pts if raw else cr(pts))], fill=255); return np.array(im.resize((W, H), Image.BOX)) > 127

    def fill(self, pts, col, clip=None, line=None, raw=False):
        m = pts if isinstance(pts, np.ndarray) else self.mask(pts, raw); m = m if clip is None else m & clip; self.c[m] = hexc(col) if isinstance(col, str) else col; self.a |= m
        if line: self.edge(m, line, clip)
        return m

    def edge(self, m, col, clip=None):
        p = np.pad(m, 1); inn = m & ~(p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]); inn[-1] = False; inn = inn if clip is None else inn & clip
        inn &= ~(np.pad(~m, 1)[1:-1, 1:-1] & False); self.c[inn] = hexc(col)

    def outer(self, col):
        p = np.pad(self.a, 1); o = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~self.a; self.c[o] = hexc(col); self.a |= o

    def line(self, pts, col, clip=None, w=1, curve=True, a=1.0):
        if BODY[0] != 1: pts = [(76 + (p[0] - 76) * (BODY[0] if p[1] > 126 else 1), *p[1:]) for p in pts]
        q = cr(pts, False, 14) if curve else pts; im = Image.new("L", (W, H)); d = ImageDraw.Draw(im); q = [(int(round(x)), int(round(y))) for x, y in [p[:2] for p in q]]; d.line(q, fill=255, width=w); m = np.array(im) > 127
        m = m if clip is None else m & clip; self.c[m] = self.c[m] * (1 - a) + hexc(col) * a; self.a |= m; return m

    def px(self, x, y, col, a=1.0):
        x, y = int(x), int(y)
        if 0 <= x < W and 0 <= y < H: self.c[y, x] = self.c[y, x] * (1 - a) + hexc(col) * a; self.a[y, x] = True

    def out(self): o = np.zeros((H, W, 4), np.uint8); o[..., :3] = np.clip(self.c, 0, 255); o[..., 3] = self.a * 255; return o


def lock(A, ramp, root, tip, wd, bend=0.0, shade=1, hi=(.22, .42), line=None, clip=None, w1=.75):
    """Seikat rambut meruncing dari root ke tip. bend mendorong tengahnya ke samping; shade = sisi gelap (-1/1/0)."""
    r, t = np.array(root, float), np.array(tip, float); d = t - r; L = np.linalg.norm(d); n = np.array([-d[1], d[0]]) / L; s = np.linspace(0, 1, 22)
    mid = lambda u: r + d * u + n * bend * np.sin(u * np.pi * .92); half = lambda u: wd * .5 * (w1 + (1 - w1) * np.sin(min(1, u * 2.2) * np.pi / 2)) * (1 - u ** 2.6)
    lf = [mid(u) + n * half(u) for u in s]; rt = [mid(u) - n * half(u) for u in s]; m = A.fill([tuple(p) for p in lf] + [tuple(p) for p in rt[::-1]], ramp[2], clip, raw=True)
    if shade:
        e = lf if shade > 0 else rt; inn = [mid(u) + n * half(u) * shade * (.15 + .25 * np.sin(u * 5)) for u in s]; A.fill([tuple(p) for p in e] + [tuple(p) for p in inn[::-1]], ramp[1], m, raw=True)
    if hi:
        a, b = hi; ss = np.linspace(a, b, 8)
        for o, c in ((0, ramp[3]), (1, ramp[4])):
            k = .86 if o == 0 else .62; ss2 = np.linspace(a - .04, b + .10, 10) if o == 0 else np.linspace(a + (b - a) * .30, b - (b - a) * .30, 8); zz = lambda i: (.6 + .4 * ((i * 7) % 3 == 0))
            up = [mid(u) - n * half(u) * shade * (k + .08) for u in ss2] if shade else [mid(u) - n * half(u) * k for u in ss2]; dn = [mid(u) + n * half(u) * (shade or 1) * (k * .12 if o == 0 else -.15) for i, u in enumerate(ss2)]
            A.fill([tuple(p) for p in up] + [tuple(p) for p in dn[::-1]], c, m, raw=True)
    ln = line or ramp[0]; im = Image.new("L", (W, H)); dr = ImageDraw.Draw(im); dr.line([(int(round(p[0])), int(round(p[1]))) for p in lf[3:]] + [(int(round(p[0])), int(round(p[1]))) for p in rt[:2:-1]], fill=255); k = np.array(im) > 127; k = k if clip is None else k & clip; A.c[k] = hexc(ln); A.a |= k
    return m


def eye(A, cx, cy, side, e, col, lash, white="#fdf6ec", male=False, clip=None):
    """side = -1 mata kiri layar, 1 kanan layar. e = parameter ekspresi."""
    f = lambda x: cx + x * side; op = e["open"]; hw = 9.0 if not male else 8.4; hh = (8.4 if not male else 5.0) * op
    if e.get("closed"):  # terpejam senyum (^) atau tertunduk
        k = -1 if e["closed"] == "up" else 1; A.line([(f(-hw + 1), cy - 3.2 * k), (f(-hw * .45), cy + 2 * k), (f(hw * .35), cy + 2.4 * k), (f(hw), cy - 3 * k)], lash, w=2); A.line([(f(hw), cy - 3 * k), (f(hw + 2), cy - 3 * k - 2)], lash); return
    tilt = e.get("tilt", 0)
    top = [(f(-hw), cy + 1 - tilt * .6, 1), (f(-hw * .45), cy - hh * .85), (f(hw * .25), cy - hh), (f(hw * .8), cy - hh * .55 + tilt * .4), (f(hw), cy - hh * .05 + tilt, 1)]
    bot = [(f(hw * .72), cy + hh * .62), (f(0), cy + hh * .84), (f(-hw * .62), cy + hh * .66)]
    m = A.fill(top + bot, white, clip); ix, iy = cx + e.get("lx", 0) + side * -.4, cy + e.get("ly", 0) + .4; r = (6.0 if not male else 4.7) * e.get("iris", 1); rh = (7.6 if not male else 4.9) * e.get("iris", 1)
    el = lambda a, b, dx=0, dy=0: [(ix + dx + a * np.cos(t), iy + dy + b * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 26)]
    A.fill(top + [(f(hw), cy - hh * .1), (f(0), cy - hh * .42), (f(-hw), cy)], "#cfc4cf", m)
    I = A.fill(el(r, rh), col[1], m, raw=True); A.fill(el(r - 1.0, rh - 1.2), col[2], I, raw=True); A.fill(el(r - 1.2, rh * .5, 0, rh * .42), col[3], I, raw=True); A.fill(el(r - 2.6, rh * .24, 0, rh * .56), col[4], I, raw=True); A.fill(el(r * .48, rh * .50, 0, -.6), col[0], I, raw=True)
    k = I.copy(); k[int(cy - hh * .28):] = False; A.c[k] = A.c[k] * .45 + hexc(col[0]) * .55
    hx, hy = int(round(ix - 3.0)), int(round(iy - rh * .55)); [A.px(hx + a, hy + b, "#ffffff") for a in range(3) for b in range(3) if not (a == 2 and b == 2)]; A.px(ix + 2.4, iy + rh * .45, "#ffffff"); A.px(ix + 1.4, iy + rh * .45, "#ffffff", .7)
    lt = [(p[0], p[1]) for p in top]; A.line(lt, lash, w=2); A.line([(x, y - 1) for x, y in lt[1:-1]], lash)
    A.line([(f(hw - .5), cy - hh * .1 + tilt), (f(hw + 2.2), cy - hh * .34 + tilt * .8 - 1)], lash, w=1 if male else 2); A.line([(f(hw), cy - hh * .05 + tilt), (f(hw + .4), cy + 2 + tilt)], lash)
    A.line([(p[0], p[1]) for p in bot], mix(lash, "#c57a62", .45).round().astype(int).tolist() if False else "#8a4a48"); A.line([(f(-hw * .5), cy - hh - 3), (f(hw * .3), cy - hh - 3.6), (f(hw * .9), cy - hh * .7 - 2.6 + tilt * .4)], "#c57a62")


def _hx(c): return "#%02x%02x%02x" % tuple(int(v) for v in c)


EX = dict(
    neutral=dict(open=1.0, brow=(0, 0), mouth="flat"), happy=dict(open=1, closed="up", brow=(-2, -1), mouth="smile", blush=.55), worried=dict(open=.92, brow=(-4, 3), mouth="small", lx=1.4, sweat=True), angry=dict(open=.80, tilt=-2.6, brow=(4, -3), mouth="grit", iris=.92),
    sad=dict(open=.72, tilt=1.6, brow=(-5, 3), mouth="frown", ly=1.4, tear=True), surprised=dict(open=1.18, brow=(-4, -4), mouth="o", iris=.80), determined=dict(open=.86, tilt=-1.8, brow=(3, -2), mouth="firm"))


def mouth(A, x, y, kind, sk, lipd="#8a3f42"):
    if kind == "flat": A.line([(x - 5, y), (x, y + .6), (x + 5, y)], lipd); A.line([(x - 2, y + 4), (x + 2, y + 4)], sk[2])
    elif kind == "smile": m = A.fill([(x - 8, y - 2, 1), (x, y - .6), (x + 8, y - 2, 1), (x + 4.4, y + 5), (x, y + 6.6), (x - 4.4, y + 5)], "#9a3640"); A.fill([(x - 6, y - 1.6), (x + 6, y - 1.6), (x + 5, y + 1), (x - 5, y + 1)], "#fff6ea", m); A.fill([(x - 3.4, y + 4), (x + 3.4, y + 4), (x, y + 8)], "#e0726c", m); A.edge(m, "#6d2632"); A.px(x - 9, y - 3, lipd); A.px(x + 8, y - 3, lipd)
    elif kind == "small": A.line([(x - 4, y + 1), (x - 1, y - .4), (x + 2, y + .8), (x + 4, y)], lipd)
    elif kind == "grit": m = A.fill([(x - 8, y - 1, 1), (x, y - 2.6), (x + 8, y - 1, 1), (x + 6, y + 4, 1), (x, y + 3), (x - 6, y + 4, 1)], "#fff6ea"); A.edge(m, "#6d2632"); [A.line([(x + k, y - 2), (x + k, y + 3)], "#b98a84", m) for k in (-3, 0, 3)]
    elif kind == "frown": A.line([(x - 5, y + 2.4), (x, y - .4), (x + 5, y + 2.4)], lipd); A.line([(x - 2, y + 5), (x + 2, y + 5)], sk[2])
    elif kind == "o": m = A.fill([(x, y - 4), (x + 4, y), (x + 3, y + 5), (x, y + 6.6), (x - 3, y + 5), (x - 4, y)], "#8a2f3a"); A.edge(m, "#5c2030"); A.fill([(x - 2, y + 3), (x + 2, y + 3), (x, y + 6)], "#e0726c", m)
    elif kind == "firm": A.line([(x - 6, y - 1), (x - 2, y + .6), (x + 3, y + .4), (x + 6, y - 1.4)], lipd); A.line([(x - 3, y + 4), (x + 3, y + 4)], sk[2])


FACE = [(47, 60), (47.5, 78), (50, 90), (57, 101), (68, 111), (76, 113.6), (84, 111), (95, 101), (102, 90), (104.5, 78), (105, 60), (96, 38), (76, 32), (56, 38)]


def head(A, who, e, sk, eyec, lash, browc, male=False, cy=82, face=FACE, eyew=15.5):
    for s in (-1, 1):  # telinga
        g = lambda x: 76 + s * x; m = A.fill([(g(27), 72), (g(33), 72), (g(34.5), 80), (g(31), 90), (g(27), 90)], sk[2], line=sk[0]); A.fill([(g(29), 75), (g(32), 76), (g(31), 85), (g(28.6), 86)], sk[1], m)
    f = A.fill(face, sk[3]); A.fill([(40, 30), (112, 30), (112, 62), (98, 70), (84, 64), (70, 71), (58, 64), (44, 72)], sk[2], f); A.fill([(100, 58), (112, 60), (110, 104), (84, 116), (95, 100), (100.5, 84)], sk[2], f); A.fill([(55, 84), (66, 89), (64, 98), (57, 95)], sk[4], f)
    A.edge(f, sk[0], None)
    # hidung
    A.px(76, 94, sk[1]); A.px(77, 95, sk[1]); A.px(76, 95, sk[2]); A.px(75, 92, sk[4]); A.px(75, 93, sk[4]); (A.line([(78, 86), (79, 92), (77.5, 95)], sk[2]) if male else None)
    b = e.get("blush", .28)
    if not male or b > .4:
        for s in (-1, 1):
            m = A.mask([(76 + s * 13, 95), (76 + s * 24, 93), (76 + s * 25, 97.6), (76 + s * 14, 99)]) & f; A.c[m] = A.c[m] * (1 - b) + hexc("#e8705f") * b; [A.line([(76 + s * k, 98), (76 + s * (k + 2), 94.6)], "#d8604f", f, a=b) for k in (16, 19, 22)]
    for s in (-1, 1): eye(A, 76 + s * eyew, cy, s, dict(e), eyec, lash, male=male, clip=f)
    i, o = e["brow"]; th = 2 if not male else 3; by = cy - (15 if not male else 11.5)
    for s in (-1, 1):
        q = [(76 + s * 7.5, by + i), (76 + s * 15, by - 2 + (i + o) * .4), (76 + s * 24.5, by + 1 + o)]; A.line(q, browc, w=th)
    mouth(A, 76, 104 if not male else 103, e["mouth"], sk)
    if e.get("tear"):
        for s in (-1, 1): x = 76 + s * (eyew + 3); A.line([(x, cy + 7), (x + s * 1, cy + 13), (x + s * 1, cy + 19)], "#bfe6ee"); A.px(x + s, cy + 20, "#ffffff"); A.px(x, cy + 7, "#ffffff"); A.line([(76 + s * (eyew - 5), cy + 6), (76 + s * (eyew + 5), cy + 6)], "#e8f6f4")
    if e.get("sweat"): m = A.fill([(101, 66, 1), (103.4, 71), (101, 74), (98.6, 71)], "#d5f2f4"); A.edge(m, "#6fa9b8")
    return f


SK1 = ["#7a3f42", "#c57a62", "#eeb394", "#fdd9ba", "#ffeedb"]; SK2 = ["#4a2a2c", "#8c5340", "#b87a58", "#d59d7b", "#ecc09c"]


def body_base(A, sk, neck=11):
    m = A.fill([(76 - neck, 100, 1), (76 + neck, 100, 1), (76 + neck, 122), (76 + neck + 8, 132, 1), (76 - neck - 8, 132, 1), (76 - neck, 122)], sk[3]); A.fill([(60, 98), (92, 98), (92, 114), (80, 122), (68, 117)], sk[1], m); A.fill([(80, 110), (92, 108), (96, 132), (84, 132)], sk[2], m); A.edge(m, sk[0]); return m


SKS = ["#5d3540", "#a5756f", "#dcb4a3", "#f4d9c8", "#fff1e4"]  # kulit Sam pucat


def player(ex):
    A = Art(); e = EX[ex]; hr = ["#08080e", "#13131b", "#21212c", "#3b3b4b", "#77768c"]
    # rambut belakang
    A.fill([(44, 60), (38, 80), (37, 98, 1), (44, 94), (46, 108, 1), (54, 100), (98, 100), (106, 109, 1), (108, 95), (116, 99, 1), (114, 80), (108, 60), (76, 30)], hr[1], line=hr[0])
    # tudung mantel di belakang leher
    A.fill([(34, 112), (48, 104), (104, 104), (118, 112), (126, 132), (112, 140), (40, 140), (26, 132)], "#15151f", line="#07070c"); A.fill([(98, 106), (118, 112), (126, 132), (110, 138)], "#0d0d15", A.a & True)
    body_base(A, SKS)
    BODY[0] = .88
    jk = ["#07070c", "#13131c", "#20202c", "#333343", "#4c4b5e"]; rd = ["#3a0a14", "#7a1521", "#b42630", "#e0504a", "#ff9a86"]
    s_ = A.fill([(56, 128), (96, 128), (100, 176, 1), (52, 176, 1)], "#403d49"); A.fill([(80, 128), (96, 128), (100, 176), (84, 176)], "#2a2832", s_)
    for q, sd in (([(62, 126), (44, 133), (22, 143), (11, 158), (7, 176, 1), (66, 176, 1), (60, 150)], 0), (mir([(62, 126), (44, 133), (22, 143), (11, 158), (7, 176, 1), (66, 176, 1), (60, 150)]), 1)):
        m = A.fill(q, jk[2]); A.fill([(28, 140), (46, 135), (38, 150), (30, 176), (14, 176), (18, 156)], jk[3], m); A.fill([(30, 141), (40, 138), (30, 152), (25, 160), (24, 150)], jk[4], m)
        if sd: A.fill([(140, 140), (152, 160), (152, 176), (120, 176), (128, 160)], jk[1], m); A.fill([(90, 126), (100, 130), (96, 150), (92, 176), (84, 176), (90, 150)], jk[1], m)
        else: A.fill([(62, 126), (60, 150), (68, 176), (58, 176), (54, 150), (54, 134)], jk[1], m)
        A.edge(m, jk[0])
    for s, x0, x1 in ((-1, 41, 36), (1, 111, 116)):  # tali merah dan gesper
        m = A.fill([(x0 - 4, 136), (x0 + 4, 134), (x1 + 5, 176, 1), (x1 - 5, 176, 1)], rd[2], line=rd[0]); A.line([(x0 - 2, 138), (x1 - 3, 176)], rd[3], m); q = A.fill([(x1 - 6, 156, 1), (x1 + 7, 155, 1), (x1 + 7, 164, 1), (x1 - 6, 165, 1)], "#8791a0", line="#1a1b28"); A.fill([(x1 - 2, 159), (x1 + 3, 158), (x1 + 3, 161), (x1 - 2, 162)], "#1a1b28", q)
    for s in (-1, 1): g = lambda x: 76 + s * x; A.line([(g(14), 130), (g(18), 150), (g(12), 176)], rd[2], w=2)
    # urat ABYSS merambat naik dari kerah
    for q in ([(66, 128), (63, 119), (66, 112), (63, 106)], [(63, 119), (59, 114)], [(66, 112), (70, 108)]): A.line(q, "#5a1826")
    A.line([(66, 127), (64, 119)], "#d3202c")
    BODY[0] = 1.0; head(A, "player", e, SKS, ["#22060c", "#6e0f1a", "#c81f2c", "#ff4a40", "#ffb09a"], "#0e0c14", "#13131b")
    # kerah tinggi berlapis merah
    for s in (-1, 1):
        g = lambda x: 76 + s * x; m = A.fill([(g(6), 140, 1), (g(12), 128), (g(24), 118), (g(34), 114, 1), (g(38), 128), (g(33), 142), (g(16), 150, 1)], jk[2 if s < 0 else 1]); A.fill([(g(8), 139), (g(14), 128), (g(25), 119), (g(29), 121), (g(18), 132), (g(12), 144)], rd[1], m); A.fill([(g(34), 116), (g(38), 128), (g(33), 140), (g(30), 130)], jk[3 if s < 0 else 0], m); A.edge(m, jk[0])
    # rambut depan
    cap = A.fill([(42, 74), (39, 56), (46, 34), (60, 21), (78, 16), (96, 22), (108, 36), (113, 56), (110, 74), (104, 60), (90, 44), (62, 44), (49, 60)], hr[2]); A.fill([(98, 24), (112, 40), (115, 74), (104, 74), (100, 48)], hr[1], cap)
    for a in (((60, 24), (30, 22), 15, -5, -1), ((52, 34), (24, 44), 15, -5, -1), ((48, 46), (27, 68), 14, -4, -1), ((74, 20), (52, 5), 15, 5, 1), ((84, 20), (96, 4), 15, -5, 1), ((96, 25), (121, 17), 15, 5, 1), ((104, 36), (129, 41), 15, 5, 1), ((108, 48), (126, 67), 14, 4, 1)): lock(A, hr, a[0], a[1], a[2], a[3], a[4], (.12, .34))
    for a in (((47, 44), (38, 96), 13, 3, 1, (.2, .36)), ((105, 44), (114, 95), 13, -3, 1, (.16, .28)), ((102, 34), (101, 84), 13, -6, 1, (.24, .36)), ((52, 34), (50, 85), 13, 6, 1, (.24, .40)), ((92, 26), (95, 77), 15, -5, 1, (.28, .42)), ((60, 26), (59, 78), 15, 6, 1, (.28, .44)), ((86, 21), (82, 80), 16, -4, 1, (.32, .46)), ((70, 21), (69, 74), 15, 5, 1, (.32, .48))): lock(A, hr, *a[:5], hi=a[5])
    lock(A, hr, (77, 17), (77, 73), 14, -4, 1, (.34, .48)); lock(A, hr, (82, 17), (90, 64), 11, -6, 1, (.36, .52)); lock(A, hr, (66, 18), (40, 36), 12, -7, -1, (.3, .55)); lock(A, hr, (88, 18), (110, 32), 12, 7, 1, (.2, .4))
    A.outer("#050509"); return A.out()


def abyss(ex):
    """ABYSS: rongga gelap di balik tudung sulur; hanya mata dan gigi yang terlihat."""
    A = Art(); hr = ["#040407", "#0b0a11", "#15131d", "#282434", "#544c62"]; g_ = np.random.default_rng(5); big = ex in ("angry", "surprised", "determined"); calm = ex in ("sad", "worried")
    A.fill([(4, 176, 1), (10, 146), (34, 128), (52, 120), (100, 120), (118, 128), (142, 146), (148, 176, 1)], hr[2], line=hr[0])
    for k in range(7):  # pelat dada dan urat merah
        s = -1 if k % 2 else 1; y = 134 + k * 6; m = A.fill([(76 + s * 4, y + 4), (76 + s * 26, y - 6), (76 + s * 52, y - 2), (76 + s * 50, y + 6), (76 + s * 24, y + 4)], hr[3 if s < 0 else 2], line=hr[0])
    for q in ([(76, 176), (75, 158), (70, 146), (58, 138), (44, 136)], [(75, 158), (84, 148), (98, 140), (112, 140)], [(76, 166), (92, 164), (110, 170)], [(76, 168), (60, 166), (40, 172)]): A.line(q, "#96121f", w=2); A.line(q, "#ff5444")
    m = A.fill([(76, 148), (84, 158), (76, 172), (68, 158)], "#ee1f30", line="#5a0a18"); A.fill([(76, 153), (80, 159), (76, 166), (73, 159)], "#ffd9c0", m)
    for a in (((50, 60), (6, 20), 26, 10, 1), ((102, 60), (146, 20), 26, -10, 1), ((46, 84), (0, 78), 24, 6, 1), ((106, 84), (152, 78), 24, -6, 1), ((60, 40), (40, 0), 24, 5, 1), ((92, 40), (112, 0), 24, -5, 1), ((76, 34), (76, -14), 24, 0, 1), ((48, 104), (10, 126), 20, 6, 1), ((104, 104), (142, 126), 20, -6, 1)): lock(A, hr, a[0], a[1], a[2], a[3], a[4], (.3, .5))
    c = A.fill([(40, 74), (44, 46), (58, 30), (76, 24), (94, 30), (108, 46), (112, 74), (106, 104), (92, 122), (76, 128), (60, 122), (46, 104)], hr[2], line=hr[0]); v = A.fill([(47, 76), (50, 54), (62, 41), (76, 37), (90, 41), (102, 54), (105, 76), (98, 102), (76, 118), (54, 102)], "#020204", c)
    for k in range(9):  # gigi tepi atas dan bawah
        x = 54 + k * 5.5; t = 45 + abs(k - 4) * 3.4; L = 11 - abs(k - 4) * .9; A.fill([(x - 2.6, t, 1), (x + 2.6, t, 1), (x, t + L, 1)], "#e8d9c0", v, line=None); A.line([(x + 1.6, t), (x, t + L - 1)], "#a9988f", v)
        t = 112 - abs(k - 4) * 4.4 + (3 if big else 0); L = (13 if big else 9) - abs(k - 4); A.fill([(x - 2.6, t, 1), (x + 2.6, t, 1), (x, t - L, 1)], "#d9cbb6", v)
    op = .45 if calm else (1.25 if big else .9)
    for s in (-1, 1):
        g = lambda x: 76 + s * x; e = A.fill([(g(4), 80, 1), (g(12), 72 - 3 * op), (g(24), 69 - 4 * op, 1), (g(20), 79 + 2 * op), (g(11), 82 + 2 * op)], "#a3081e", v); A.fill([(g(6), 79.5), (g(13), 74 - 2 * op), (g(22), 71 - 3 * op), (g(18), 78 + op), (g(11), 80.6 + op)], "#ee1f30", e); A.fill([(g(9), 79), (g(14), 75.6 - op), (g(19), 74 - op), (g(15), 78.6)], "#ff8a6a", e); A.fill([(g(13), 78), (g(15), 75.6), (g(16), 77.6)], "#fff0dc", e)
        q = A.fill([(g(21), 62 - 2 * op, 1), (g(26), 58 - 2 * op), (g(25), 63)], "#ee1f30", v)
    A.outer("#000002"); return A.out()


def mira(ex):
    A = Art(); e = EX[ex]; hr = ["#4a1a22", "#93342b", "#d05e35", "#f0904d", "#ffd08c"]
    # ekor kuda di belakang
    for a in (((104, 30), (130, 126), 26, -20, 1), ((106, 30), (120, 134), 20, -14, 1), ((104, 28), (140, 104), 18, -18, 1)): lock(A, hr, a[0], a[1], a[2], a[3], a[4], (.22, .44), w1=.5)
    A.fill([(46, 56), (43, 84), (44, 112, 1), (52, 102), (58, 117, 1), (66, 104), (86, 104), (95, 118, 1), (100, 102), (108, 112, 1), (109, 84), (106, 56), (76, 30)], hr[1], line=hr[0])
    body_base(A, SK1, 10); BODY[0] = .80; cr_ = ["#6a5550", "#b09a86", "#dccdb0", "#f5ecd2", "#fffbec"]; tl = ["#0d2630", "#1b4a53", "#2c6f6d", "#469588", "#86ccb4"]
    m = A.fill([(58, 126), (40, 133), (22, 143), (14, 158), (11, 176, 1), (141, 176, 1), (138, 158), (130, 143), (112, 133), (94, 126), (86, 133), (76, 136), (66, 133)], cr_[3]); A.fill([(118, 138), (142, 152), (146, 176), (116, 176), (122, 158)], cr_[2], m); A.fill([(26, 143), (36, 140), (30, 156), (22, 160)], cr_[4], m); A.fill([(34, 176), (38, 156), (44, 176)], cr_[2], m); A.edge(m, cr_[0]); A.line([(66, 128), (70, 135), (76, 138), (82, 135), (86, 128)], cr_[0])
    b = A.fill([(56, 152, 1), (96, 152, 1), (104, 176, 1), (48, 176, 1)], tl[2]); A.fill([(84, 152), (96, 152), (104, 176), (88, 176)], tl[1], b); A.fill([(58, 154), (64, 154), (60, 176), (52, 176)], tl[3], b); A.edge(b, tl[0]); p = A.fill([(66, 160, 1), (86, 160, 1), (85, 176, 1), (67, 176, 1)], tl[3]); A.edge(p, tl[0]); A.line([(67, 164), (85, 164)], tl[1])
    for s in (-1, 1): g = lambda x: 76 + s * x; m = A.fill([(g(30), 131), (g(23), 129), (g(14), 154, 1), (g(22), 156, 1)], tl[2]); A.fill([(g(30), 131), (g(27), 131), (g(19), 156), (g(22), 156)], tl[3 if s < 0 else 1], m); A.edge(m, tl[0]); q = A.fill([(g(18) - 3.4, 151), (g(18) + 3.4, 151), (g(18) + 3.4, 158), (g(18) - 3.4, 158)], "#ffd86b"); A.edge(q, "#7a4a1c")
    A.line([(72, 158), (71, 168)], "#dfe8e8", w=2); A.px(71, 156, "#cf4540"); A.px(72, 156, "#cf4540"); A.px(71, 157, "#cf4540"); A.px(72, 157, "#cf4540")
    BODY[0] = 1.0; head(A, "mira", e, SK1, ["#0b2024", "#175a4c", "#2f9a72", "#76d79a", "#d4ffc8"], "#33141d", "#93342b")
    A.fill([(83, 90), (90, 91), (89, 94), (83, 93)], "#8b6f64"); A.c[91:94, 84:89] = A.c[91:94, 84:89] * .7 + hexc("#6e5650") * .3  # noda oli di pipi
    cap = A.fill([(43, 78), (41, 56), (47, 35), (60, 22), (77, 17), (95, 22), (106, 36), (111, 56), (109, 78), (104, 60), (92, 42), (60, 42), (48, 60)], hr[2]); A.fill([(96, 24), (110, 40), (113, 76), (103, 72), (100, 48)], hr[1], cap)
    for a in (((46, 48), (40, 118), 12, 5, 1, (.18, .34)), ((106, 48), (112, 117), 12, -5, 1, (.14, .26)), ((50, 42), (46, 92), 10, 4, 1, (.2, .36)), ((102, 42), (106, 92), 10, -4, 1, (.2, .34)), ((94, 34), (107, 76), 17, -8, 1, (.22, .38)), ((84, 30), (99, 70), 16, -9, 1, (.28, .44)), ((66, 30), (47, 76), 18, 9, -1, (.24, .42)), ((72, 28), (58, 73), 17, 9, -1, (.28, .46)), ((78, 28), (68, 70), 15, 8, -1, (.32, .50)), ((79, 28), (77, 72), 14, 2, 1, (.34, .5)), ((82, 28), (84, 68), 13, -5, 1, (.34, .5))): lock(A, hr, *a[:5], hi=a[5])
    # kacamata kerja di dahi
    A.fill([(42, 46), (60, 34), (92, 34), (110, 46), (111, 53), (92, 42), (60, 42), (41, 53)], "#2b2d3d", line="#0f0f18")
    for x in (61, 91):
        el = lambda a, b_, dx=0, dy=0: [(x + dx + a * np.cos(t), 38 + dy + b_ * np.sin(t)) for t in np.linspace(0, 6.283, 30)]; m = A.fill(el(13, 10), "#8791a0", raw=True); A.edge(m, "#1a1b28"); A.fill(el(11.4, 8.4, -.6, -.6), "#c4ccd0", m, raw=True); g = A.fill(el(9.6, 6.8), "#c98a2e", raw=True); A.fill(el(9, 5.4, 0, 2.4), "#ffcf5a", g, raw=True); A.fill([(x - 6, 33), (x - 1, 32), (x - 5, 42), (x - 8, 40)], "#fff6c8", g); A.edge(g, "#4a2a18")
    A.fill([(73, 35), (79, 35), (79, 40), (73, 40)], "#50586b", line="#1a1b28"); lock(A, hr, (92, 18), (112, 26), 14, 5, 1, (.2, .5)); m = A.fill([(100, 20), (108, 20), (112, 29), (105, 34), (98, 29)], "#2f7675", line="#0c1c26"); A.fill([(101, 22), (105, 22), (105, 27), (101, 27)], "#4c9f92", m)
    A.outer("#170c16"); return A.out()


def raka(ex):
    A = Art(); e = dict(EX[ex]); hr = ["#0e0c14", "#201e28", "#34313c", "#54505c", "#8d8791"]; gy = ["#262736", "#4a4d5f", "#6f7587", "#989fac", "#c9ced2"]; ol = ["#14190f", "#2f3524", "#4c5433", "#6b7344", "#969c5e"]
    if ex == "happy": e.pop("closed"); e.update(open=.72, tilt=.6)
    face = [(45, 58), (45.5, 78), (48, 92), (55, 105), (66, 114), (76, 116.6), (86, 114), (97, 105), (104, 92), (106.5, 78), (107, 58), (97, 36), (76, 30), (55, 36)]
    A.fill([(44, 50), (42, 74), (46, 90), (106, 90), (110, 74), (108, 50), (76, 26)], hr[1], line=hr[0]); body_base(A, SK2, 16)
    m = A.fill([(56, 122), (34, 129), (12, 139), (2, 156), (0, 176, 1), (152, 176, 1), (150, 156), (140, 139), (118, 129), (96, 122), (88, 131), (76, 134), (64, 131)], gy[2]); A.fill([(16, 140), (34, 132), (26, 152), (14, 176), (4, 176), (6, 156)], gy[3], m); A.fill([(20, 141), (30, 137), (22, 152), (14, 158)], gy[4], m); A.fill([(128, 134), (152, 150), (152, 176), (124, 176), (134, 156)], gy[1], m); A.edge(m, gy[0]); A.line([(64, 128), (70, 134), (76, 136), (82, 134), (88, 128)], gy[0])
    for s in (-1, 1):
        g = lambda x: 76 + s * x; v = A.fill([(g(20), 124), (g(38), 128), (g(46), 144), (g(48), 176, 1), (g(5), 176, 1), (g(9), 150)], ol[2]); A.fill([(g(38), 128), (g(46), 144), (g(48), 176), (g(38), 176), (g(38), 150)], ol[3 if s < 0 else 1], v); A.fill([(g(20), 124), (g(9), 150), (g(5), 176), (g(11), 176), (g(15), 150), (g(25), 126)], ol[1], v); A.edge(v, ol[0]); pk = A.fill([(g(18), 153, 1), (g(38), 151, 1), (g(39), 174, 1), (g(17), 175, 1)], ol[3 if s < 0 else 2]); A.edge(pk, ol[0]); A.line([(g(18), 159), (g(38), 157)], ol[0]); A.line([(g(22), 134), (g(38), 134)], ol[0], v)
    A.line([(70, 128), (73, 146), (76, 152)], "#8791a0"); A.line([(82, 128), (79, 146), (76, 152)], "#8791a0"); q = A.fill([(73, 151), (79, 151), (80, 160), (76, 163), (72, 160)], "#c4ccd0", line="#2a2d3d")
    f = head(A, "raka", e, SK2, ["#140e14", "#33241f", "#5e4433", "#927050", "#d1b184"], "#120e16", "#201e28", True, 82, face, 16)
    # janggut dan bekas luka
    bd = A.mask([(44, 80), (49, 92), (58, 97), (66, 98.6), (76, 97), (86, 98.6), (94, 97), (103, 92), (108, 80), (108, 118), (76, 122), (44, 118)]) & f; hole = A.mask([(66, 101), (76, 99.4), (86, 101), (84, 108.6), (76, 109.6), (68, 108.6)]); A.c[bd & ~hole] = hexc(hr[2]); lo = A.mask([(80, 100), (108, 86), (108, 120), (76, 122)]) & bd & ~hole; A.c[lo] = hexc(hr[1]); g_ = np.random.default_rng(4); ys, xs = np.nonzero(bd & ~hole)
    for k in g_.permutation(len(ys))[:150]: A.c[ys[k], xs[k]] = hexc(hr[3] if xs[k] < 80 else hr[2])
    mouth(A, 76, 103, e["mouth"], SK2, "#5c2a2c"); A.edge(f, SK2[0])
    cap = A.fill([(44, 68), (41, 50), (46, 32), (60, 20), (78, 16), (96, 20), (107, 32), (112, 50), (109, 68), (104, 54), (92, 40), (60, 40), (49, 54)], hr[2]); A.fill([(98, 24), (112, 42), (112, 70), (104, 60), (100, 44)], hr[1], cap); A.fill([(44, 54), (49, 50), (49, 78), (45, 76)], hr[2], line=hr[0]); A.fill([(103, 50), (109, 54), (107, 76), (103, 78)], hr[1], line=hr[0])
    for a in (((58, 30), (47, 60), 13, 4, 1), ((96, 30), (105, 59), 13, -4, 1), ((68, 26), (60, 56), 14, 5, 1), ((88, 26), (94, 55), 14, -5, 1), ((78, 25), (78, 54), 14, 3, 1)): lock(A, hr, a[0], a[1], a[2], a[3], a[4], (.24, .5))
    for a in (((58, 28), (38, 20), 14, 4, -1), ((68, 24), (56, 7), 14, 4, -1), ((80, 22), (78, 3), 14, -3, 1), ((92, 24), (102, 8), 14, -4, 1), ((100, 30), (118, 24), 13, 4, 1)): lock(A, hr, a[0], a[1], a[2], a[3], a[4], (.2, .5))
    for q in ([(45, 58), (48, 56), (48.6, 72), (46, 73)], [(105, 56), (108, 58), (106.6, 73), (104.4, 72)]): A.fill(q, hr[3])
    A.line([(97, 64), (100, 70)], SK2[4]); A.line([(98, 64), (101, 70)], SK2[1]); A.line([(98, 90), (101, 96)], SK2[4]); A.line([(99, 90), (102, 96)], SK2[1])
    A.outer("#0a0810"); return A.out()


WHO = dict(player=player, mira=mira, raka=raka, abyss=abyss)
if __name__ == "__main__":
    import sys
    im = Image.new("RGBA", (W * 7, H * len(WHO)), (58, 72, 78, 255))
    for r, w in enumerate(WHO):
        for c, x in enumerate(EXPR): im.alpha_composite(Image.fromarray(WHO[w](x), "RGBA"), (c * W, r * H))
    im.resize((im.width * 2, im.height * 2), 0).save(f"{sys.argv[1]}/portraits.png"); b = im.crop((0, 0, W, H * 3)); q = Image.new("RGBA", (W * 3, H)); [q.paste(b.crop((0, k * H, W, k * H + H)), (k * W, 0)) for k in range(3)]; q.resize((q.width * 4, q.height * 4), 0).save(f"{sys.argv[1]}/portraits_n.png")
