"""Tokoh tambahan v2 (Ibu, Laras, Pak Jaya) di atas rig yang sama, pose baru Raka dan Mira, dan potret barunya."""
import chars
from chars import *
import portraits as pt
from portraits import Art, EX, lock, head as phead, body_base, SK1, SK2, BODY, W as PW, H as PH, FACE, mir

mat("hairL", ["#17131f", "#2b2438", "#473a55", "#6d5a7a", "#a592ae"], spec=.3, line="#110d18", gain=.86)
mat("hairI", ["#1a2434", "#2f4356", "#4e6a78", "#7f9ba0", "#c6d8d0"], spec=.3, line="#121826", gain=.9)
mat("hairJ", ["#4a4a58", "#75768a", "#a3a7b0", "#cbd0cc", "#f0f0e4"], spec=.2, line="#2a2a36", gain=.95)
mat("hood", ["#2c1f45", "#4a3570", "#6d539a", "#957dbd", "#c6b3dd"], line="#1b1230"); mat("coat", ["#5b6478", "#929cab", "#c8d0d0", "#ecefe4", "#ffffff"], line="#2c3344")
mat("shirtJ", ["#5a2a22", "#8a4636", "#b5694d", "#d59570", "#efc49c"], line="#30161a"); mat("skirt", ["#26283c", "#3b3f5a", "#565c7a", "#7c829c", "#aab0c0"])

BASE = {"laras": "mira", "ibu": "mira", "jaya": "raka"}
SWAP = {"laras": {"cream": "hood", "teal": "skirt", "leather": "dark", "scarf": "glowO"}, "ibu": {"cream": "coat", "teal": "pants", "leather": "skin", "scarf": "glow"}, "jaya": {"olive": "shirtJ", "grey": "cream", "dark": "leather", "skin2": "skin"}}
CHAR["laras"] = dict(CHAR["mira"], hair="hairL", eye=("#1c1530", "#7a5ab0", "#d8bcff"), h=.92, w=.90, leg=.94)
CHAR["ibu"] = dict(CHAR["mira"], hair="hairI", eye=("#3a1b14", "#c9742a", "#ffd36b"), h=1.02, w=.95, leg=1.02)
CHAR["jaya"] = dict(CHAR["raka"], skin="skin", hair="hairJ", eye=("#241a1c", "#5b4636", "#b59468"), h=1.0, w=1.08, leg=.98)
_cur = [None]; _b0, _h0, _a0 = chars._build0, chars.hair, chars.anims


def _hair(who, m, head, hr, p):
    w = _cur[0]
    if w not in BASE: return _h0(who, m, head, hr, p)
    cap = m.new_part(); sp = lambda L, pt_=None: [hair_spike(m, head, hr, pt_ or m.new_part(), a, b, c, r) for a, b, c, r in L]
    if w == "laras":
        m.add(ball(16, 22), hr, head @ T(0, -1.3, 1.6) @ S(8.9, 8.3, 8.1), cap); m.add(ball(), hr, head @ T(0, -3.6, -4) @ S(8.4, 5.8, 6.2), cap)
        sp([((-4, 4, 7.6), (-6.4, 10, 6), (-6.6, 8.2, .6), 2.8), ((-1.4, 4.4, 8), (-2, 11, 7), (-2.6, 9.4, .4), 2.8), ((1.4, 4.4, 8), (2, 11, 7), (2.2, 9.4, .4), 2.8), ((4, 4, 7.6), (6.4, 10, 6), (6.4, 8.2, .6), 2.8), ((-5, .6, 6), (-10.4, 2.6, 1), (-8.0, 3.4, -7.4), 2.9), ((5, .6, 6), (10.4, 2.6, 1), (8.0, 3.4, -7.4), 2.9)])
        m.add(tube([(np.cos(t) * 9.4, -1, np.sin(t) * 9.6 + .4) for t in np.linspace(.1, 3.04, 13)], [.9] * 13, 7), "dark", head, m.new_part()); [m.add(ball(), "glowO", head @ T(s * 9.4, -.4, -1.0) @ S(1.5, 3, 3.2), m.new_part()) for s in (-1, 1)]
    elif w == "ibu":
        m.add(ball(16, 22), hr, head @ T(0, -1.3, 1.4) @ S(8.7, 8.1, 7.9), cap); m.add(ball(), hr, head @ T(0, -8.6, -1.4) @ S(3.8, 3.2, 3.6), m.new_part())
        sp([((3, 4, 8), (-3, 11, 7.4), (-7.6, 7.4, .2), 3.2), ((3, 4, 8), (6, 10.4, 7), (7.4, 7.6, -.4), 3.0), ((-5, .6, 6), (-9.8, 3, 1), (-8.6, 3, -7.6), 1.9), ((5, .6, 6), (9.8, 3, 1), (8.6, 3, -7.6), 1.9)])
    else:
        m.add(ball(16, 22), hr, head @ T(0, -2.2, 2.0) @ S(8.4, 7.3, 7.0), cap)
        sp([((-3, 3, 7), (-5, 7.6, 7.4), (-6.6, 6.0, 3.6), 2.2), ((0, 3, 8), (1, 8, 8.8), (-1.6, 8.0, 5.2), 2.4), ((3, 3, 7), (5.4, 7.6, 7.4), (6.4, 6.0, 3.6), 2.2)])
        m.add(ball(), hr, head @ T(0, 6.6, -4.4) @ S(3.0, 1.2, .9), m.new_part())
        for s in (-1, 1): m.add(tube([(s * 3.6 + np.cos(t) * 2.6, 7.9, -1.4 + np.sin(t) * 2.2) for t in np.linspace(0, 6.283, 13)], [.42] * 13, 5, cap=False), "dark", head, m.new_part())


def _build(who, p):
    _cur[0] = who; m, head, fp = _b0(BASE.get(who, who), p) if who not in BASE else _swapped(who, p)
    return m, head, fp


def _swapped(who, p):
    b = BASE[who]; keep = CHAR[b]; CHAR[b] = CHAR[who]
    try: m, head, fp = _b0(b, dict(p, wpn=None if p["wpn"] == "wrench" else p["wpn"]))
    finally: CHAR[b] = keep
    ids = {MATS[a]["id"]: MATS[c]["id"] for a, c in SWAP[who].items()}; face_ids = [MATS[k]["id"] for k in ("skin", "skin2")]
    for i, a in enumerate(m.m): m.m[i] = np.array([ids.get(int(v), int(v)) for v in a], np.int32)
    if who == "ibu":  # jas laboratorium panjang
        jp = m.new_part(); a = np.radians(np.linspace(112, 428, 17)); rows = [[(np.cos(t) * r, np.sin(t) * r * .8, z) for t in a] for z, r in ((26, 4.8), (22, 5.8), (18, 5.6), (13, 6.2), (8, 7.2))]
        m.add(sheet(rows), "coat", None, jp); m.add(box(), "glow", T(3.2, 5.0, 21) @ S(1.6, .6, 2), m.new_part())
    return m, head, fp


def _anims(who):
    A = _a0(BASE.get(who, who)); n0 = A["idle"][0]
    if who in ("raka", "mira"):
        st = pose(hipL=88, hipR=84, kneeL=86, kneeR=82, shL=36, shR=34, elL=52, elR=50, rolL=4, rolR=2, lean=10, hx=4, ground=False, dz=-9.0, splL=8, splR=8); A["sit"] = [dict(st, breath=.5 + .5 * np.sin(6.283 * i / 4), blink=i == 3) for i in range(4)]
    if who == "raka":
        br = pose(shL=96, shR=96, elL=26, elR=30, rolL=22, rolR=22, lean=22, hx=-10, hipL=44, hipR=-34, kneeL=46, kneeR=10, splL=12, splR=12); A["brace"] = [br, dict(br, lean=25, elL=32, elR=36, mouth=1), dict(br, lean=23), dict(br, lean=27, elL=38, elR=40, mouth=1, blink=True)]
        A["hurt"] = [pose(lean=16, hx=14, shL=40, shR=60, elL=100, elR=96, rolR=-24, hipL=50, hipR=12, kneeL=92, kneeR=96, blink=True), pose(lean=19, hx=18, shL=42, shR=62, elL=100, elR=98, rolR=-24, hipL=50, hipR=12, kneeL=94, kneeR=98)]
    if who in BASE:
        for k in ("work", "guard", "climb"): A.pop(k, None)
        tk = pose(shR=42, elR=78, rolR=10, shL=6, elL=22, breath=.4, hx=2); A["talk"] = [n0, tk, dict(tk, shR=50, elR=62, rolR=20, hx=-3, mouth=1), dict(tk, shR=40, elR=84)]
    return A


chars.hair = _hair; chars._build0 = _build; chars.anims = _anims
_f0 = chars.face
def _face(who, *a):
    if who not in BASE or BASE[who] == who: return _f0(who, *a)
    return _f0(who, *a)
chars.face = _face


# ---------------------------------------------------------------- potret
def ibu(ex, holo=False):
    A = Art(); e = EX[ex]; hr = ["#141d2c", "#2b3f52", "#476473", "#7d9ba0", "#c9dcd2"]; ct = ["#4a5468", "#98a4b2", "#ccd6d4", "#eef0e6", "#ffffff"]
    A.fill([(46, 56), (43, 80), (46, 104), (56, 112), (96, 112), (106, 104), (109, 80), (106, 56), (76, 30)], hr[1], line=hr[0]); lock(A, hr, (96, 96), (118, 124), 24, 8, 1, (.2, .5)); lock(A, hr, (100, 92), (112, 132), 16, -6, 1, (.2, .5))
    body_base(A, SK1, 10); BODY[0] = .86
    s_ = A.fill([(58, 126), (94, 126), (100, 176, 1), (52, 176, 1)], "#3f6f78"); A.fill([(80, 126), (94, 126), (100, 176), (84, 176)], "#2d5560", s_); A.line([(62, 128), (76, 146), (90, 128)], "#8fc4bc")
    for q, sd in (([(60, 125), (42, 132), (22, 143), (12, 158), (8, 176, 1), (64, 176, 1), (66, 152)], 0), (mir([(60, 125), (42, 132), (22, 143), (12, 158), (8, 176, 1), (64, 176, 1), (66, 152)]), 1)):
        m = A.fill(q, ct[3]); A.fill([(26, 143), (42, 135), (34, 156), (26, 176), (12, 176), (18, 156)], ct[4], m)
        if sd: A.fill([(138, 140), (152, 160), (152, 176), (118, 176), (126, 158)], ct[2], m); A.fill([(88, 126), (98, 130), (92, 152), (90, 176), (82, 176), (86, 150)], ct[1], m)
        else: A.fill([(64, 126), (66, 152), (64, 176), (56, 176), (58, 152), (54, 134)], ct[2], m)
        A.edge(m, ct[0])
    A.line([(60, 128), (50, 146), (62, 156)], ct[1]); A.line([(92, 128), (102, 146), (90, 156)], ct[0]); m = A.fill([(98, 154, 1), (114, 152, 1), (115, 170, 1), (99, 172, 1)], "#dff6f0", line="#2a4a58"); A.fill([(101, 157), (107, 156), (107, 163), (101, 164)], "#36c5c9", m); A.line([(109, 158), (113, 158)], "#5a7a88", m); A.line([(101, 167), (113, 166)], "#5a7a88", m)
    BODY[0] = 1.0; head = phead(A, "ibu", e, SK1, ["#2c1218", "#7d3a1c", "#cf7a28", "#ffc04e", "#ffeb9c"], "#1a1626", "#2b3f52")
    for s in (-1, 1): A.line([(76 + s * 9, 92), (76 + s * 15, 94.4), (76 + s * 21, 92.6)], SK1[2], head)  # garis lelah di bawah mata
    cap = A.fill([(43, 76), (41, 56), (47, 35), (60, 22), (77, 17), (95, 22), (106, 36), (111, 56), (109, 76), (105, 60), (95, 42), (84, 34), (62, 42), (48, 60)], hr[2]); A.fill([(96, 24), (110, 40), (113, 76), (104, 70), (100, 48)], hr[1], cap)
    for a in (((88, 26), (42, 84), 19, 14, -1, (.2, .42)), ((86, 24), (46, 66), 15, 12, -1, (.2, .46)), ((88, 24), (110, 84), 17, -13, 1, (.22, .40)), ((90, 24), (108, 66), 13, -10, 1, (.22, .44)), ((46, 60), (44, 116), 9, 4, 1, (.2, .4)), ((106, 60), (109, 114), 9, -4, 1, (.2, .4)), ((80, 20), (50, 44), 14, 8, -1, (.2, .5))): lock(A, hr, *a[:5], hi=a[5])
    lock(A, ["#5a6a74", "#a8b8b8", "#d5dfd8", "#f2f4ea", "#ffffff"], (88, 24), (54, 70), 5, 13, -1, (.2, .5))  # helai uban
    A.outer("#0e1420"); o = A.out()
    if holo:
        g = o[..., :3].astype(float).mean(-1) / 255; r = np.array([[14, 40, 58], [24, 104, 122], [72, 208, 204], [190, 255, 240], [250, 255, 252]], float); x = np.clip(g * 1.05, 0, .999) * 4; i = x.astype(int); f = (x - i)[..., None]
        o[..., :3] = r[i] * (1 - f) + r[i + 1] * f; o[::4, :, 3] = (o[::4, :, 3] * .55).astype(np.uint8); o[..., 3] = (o[..., 3] * .93).astype(np.uint8)
    return o


def laras(ex):
    A = Art(); e = EX[ex]; hr = ["#15111d", "#2c2439", "#4a3c5a", "#7a668a", "#bba8c6"]; hd = ["#241938", "#47336c", "#6b5198", "#927ab9", "#c4b2de"]
    A.fill([(44, 54), (39, 82), (40, 108, 1), (52, 114), (100, 114), (112, 108, 1), (113, 82), (108, 54), (76, 28)], hr[1], line=hr[0]); body_base(A, SK1, 10); BODY[0] = .80
    m = A.fill([(56, 122), (38, 132), (20, 144), (12, 160), (10, 176, 1), (142, 176, 1), (140, 160), (132, 144), (114, 132), (96, 122), (88, 134), (76, 140), (64, 134)], hd[2]); A.fill([(116, 136), (142, 152), (146, 176), (112, 176), (120, 158)], hd[1], m); A.fill([(24, 144), (38, 137), (32, 156), (20, 164)], hd[3], m); A.fill([(26, 145), (34, 141), (28, 153)], hd[4], m); A.edge(m, hd[0])
    m = A.fill([(48, 116), (60, 124), (76, 129), (92, 124), (104, 116), (112, 130), (98, 142), (76, 150), (54, 142), (40, 130)], hd[2]); A.fill([(80, 130), (100, 122), (110, 131), (96, 142), (80, 148)], hd[1], m); A.fill([(50, 120), (60, 127), (70, 131), (58, 134), (46, 128)], hd[3], m); A.edge(m, hd[0])
    for x in (66, 86): A.line([(x, 146), (x + (1 if x > 76 else -1), 166)], "#e9e2cc", w=2); A.px(x, 168, "#ffcf5a")
    BODY[0] = 1.0; phead(A, "laras", e, SK1, ["#170f28", "#452f74", "#7d5cc0", "#b496ec", "#ecdcff"], "#17111f", "#3a2f48")
    cap = A.fill([(42, 80), (39, 56), (46, 34), (60, 21), (77, 16), (95, 21), (108, 34), (113, 56), (110, 80), (105, 62), (94, 46), (60, 46), (48, 62)], hr[2]); A.fill([(98, 24), (112, 40), (115, 80), (105, 74), (101, 50)], hr[1], cap)
    for a in (((46, 44), (41, 112), 16, 5, 1, (.2, .36)), ((106, 44), (111, 112), 16, -5, 1, (.16, .28)), ((56, 28), (50, 76), 15, 5, 1, (.3, .46)), ((66, 22), (62, 74), 15, 3, 1, (.34, .50)), ((76, 20), (75, 73), 15, 0, 1, (.36, .52)), ((86, 22), (88, 74), 15, -3, 1, (.34, .48)), ((96, 28), (101, 76), 15, -5, 1, (.28, .42))): lock(A, hr, *a[:5], hi=a[5])
    for s in (-1, 1): m = A.fill([(76 + s * 33, 66), (76 + s * 41, 68), (76 + s * 43, 80), (76 + s * 40, 92), (76 + s * 33, 94)], "#2b2d3d", line="#0f0f18"); A.fill([(76 + s * 39, 73), (76 + s * 41.6, 75), (76 + s * 41.6, 85), (76 + s * 39, 87)], "#ffb84a", m)
    A.line([(36, 68), (42, 36), (58, 16), (76, 10), (94, 16), (110, 36), (116, 68)], "#0f0f18", w=5); A.line([(37, 66), (43, 37), (59, 17), (76, 11), (93, 17), (109, 37), (115, 66)], "#4a4e62", w=2); A.outer("#100c16"); return A.out()


def jaya(ex):
    A = Art(); e = dict(EX[ex]); hr = ["#3c3d4c", "#7a7c8e", "#a9adb6", "#d2d6d2", "#f6f6ec"]; sh = ["#33181a", "#7c4032", "#ab6348", "#d08f6a", "#ecc09a"]; kn = ["#4c4238", "#9c8a70", "#c9b894", "#e6d9b8", "#faf2da"]
    if ex == "happy": e.pop("closed"); e.update(open=.66, tilt=.8)
    face = [(46, 60), (46.5, 80), (49, 94), (57, 105), (67, 112), (76, 114.4), (85, 112), (95, 105), (103, 94), (105.5, 80), (106, 60), (97, 38), (76, 32), (55, 38)]
    A.fill([(45, 54), (43, 76), (47, 92), (105, 92), (109, 76), (107, 54), (76, 30)], hr[1], line=hr[0]); body_base(A, SK1, 13)
    m = A.fill([(56, 124), (36, 131), (16, 141), (6, 157), (4, 176, 1), (148, 176, 1), (146, 157), (136, 141), (116, 131), (96, 124), (86, 133), (76, 136), (66, 133)], kn[2]); A.fill([(18, 143), (34, 135), (26, 154), (14, 176), (8, 176), (10, 157)], kn[3], m); A.fill([(124, 136), (148, 152), (148, 176), (118, 176), (128, 158)], kn[1], m); A.edge(m, kn[0])
    for s in (-1, 1): g = lambda x: 76 + s * x; v = A.fill([(g(20), 125), (g(36), 130), (g(42), 146), (g(44), 176, 1), (g(4), 176, 1), (g(6), 156)], sh[2]); A.fill([(g(36), 130), (g(42), 146), (g(44), 176), (g(36), 176), (g(36), 150)], sh[3 if s < 0 else 1], v); A.edge(v, sh[0]); [A.line([(g(8), z), (g(41), z - 3)], sh[1], v) for z in (150, 160, 170)]
    f = phead(A, "jaya", e, SK1, ["#140e14", "#33241f", "#5e4433", "#927050", "#d1b184"], "#241c26", "#75768a", True, 82, face, 16)
    for s in (-1, 1): A.line([(76 + s * 22, 90), (76 + s * 27, 94)], SK1[1], f); A.line([(76 + s * 10, 96), (76 + s * 14, 103), (76 + s * 13, 107)], SK1[1], f)
    A.line([(58, 54), (76, 52), (94, 54)], SK1[2], f); A.line([(62, 48), (76, 46.6), (90, 48)], SK1[2], f); m = A.fill([(64, 100), (76, 97), (88, 100), (90, 103, 1), (76, 101), (62, 103, 1)], hr[3]); A.edge(m, hr[1])
    for s in (-1, 1): x = 76 + s * 16; A.line([(x + 11.5 * np.cos(t), 83 + 9.4 * np.sin(t)) for t in np.linspace(0, 6.283, 26)], "#2b2430", curve=False); A.line([(x - 6, 78), (x - 3, 76)], "#ffffff"); A.line([(76 + s * 27.5, 82), (76 + s * 32, 80)], "#2b2430")
    A.line([(72, 82), (76, 80), (80, 82)], "#2b2430")
    cap = A.fill([(45, 72), (42, 52), (47, 33), (60, 22), (77, 18), (95, 22), (106, 33), (111, 52), (108, 72), (104, 54), (94, 42), (78, 38), (60, 42), (49, 56)], hr[2]); A.fill([(97, 25), (110, 42), (111, 72), (104, 60), (100, 46)], hr[1], cap)
    for a in (((60, 26), (48, 60), 13, 5, 1), ((70, 24), (56, 50), 14, 6, 1), ((84, 23), (96, 48), 14, -6, 1), ((95, 27), (105, 60), 13, -5, 1), ((76, 22), (72, 44), 13, 4, 1)): lock(A, hr, a[0], a[1], a[2], a[3], a[4], (.24, .5))
    A.outer("#17131c"); return A.out()


pt.WHO.update(ibu=ibu, ibu_holo=lambda ex: ibu(ex, True), laras=laras, jaya=jaya)
if __name__ == "__main__":
    import sys
    from PIL import Image
    im = Image.new("RGBA", (PW * 7, PH * 4), (58, 72, 78, 255))
    for r, w in enumerate(("ibu", "ibu_holo", "laras", "jaya")):
        for c, x in enumerate(pt.EXPR): im.alpha_composite(Image.fromarray(pt.WHO[w](x), "RGBA"), (c * PW, r * PH))
    im.resize((im.width * 3 // 2, im.height * 3 // 2), 0).save(f"{sys.argv[1]}/pot2.png")
    contact([chars.frame(w, chars.anims(w)[a][1], d) for w, a, d in [(w, "idle", d) for w in ("laras", "ibu", "jaya") for d in range(8)] + [("raka", "sit", d) for d in (0, 1, 2, 4)] + [("raka", "brace", d) for d in (0, 1, 2, 4)] + [("mira", "sit", d) for d in (0, 1, 2, 4)] + [("raka", "hurt", d) for d in (0, 1, 2, 4)]], f"{sys.argv[1]}/cast2.png", 3, 8)
