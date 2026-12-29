"""Gambar adegan cerita v2: latar berlapis dari backdrops.py dengan tokoh yang dirender besar dari rig yang sama."""
from backdrops import *
import backdrops, cast2, chars, props2, props
from chars import pose
from backdrops import moon, giant, stick


def fig(who, d, K, p=None, tint=None, a=0.0, rim=None, side=1, hx=0):
    """Tokoh ukuran K kali; tint menggelapkan ke arah warna latar, rim memberi cahaya tepi."""
    m0, hd, _ = chars.build(who, dict(p or pose(wpn="back" if who == "player" else None, scarf=.3), yaw=-45 * d)); m = Mesh(); m.merge(m0, S(K)); w, h = int(60 * K), int(66 * K)
    img = render(m, w, h, w // 2, int(h * .82), "char", ambient=.34, min_cov=8, inner=2.0, soft=1.4).astype(np.float32)
    if (hd[:3, :3] @ np.array([0, 1.0, 0]))[1] > .4: look(img, hd, K, w // 2, int(h * .82), chars.CHAR[who])
    return shade(img, tint, a, rim, side)


def look(img, hd, K, ox, oy, c):
    """Wajah tenang dengan mata terpejam, digambar di atas kulit yang tampak."""
    ky, kz, _, _ = camera("char"); lash = c["eye"][0]; sk = MATS[c["skin"]]["ramp"]
    def pj(x, y, z): q = hd @ np.array([x, y, z, 1.0]); return q[0] * K + ox, q[1] * K * ky - q[2] * K * kz + oy
    for s in (-1, 1):
        for t in np.linspace(-1, 1, int(9 * K)):
            X, Y = pj(s * 3.5 + t * 1.75, 7.2, -1.9 - (1 - t * t) * .75); img[int(Y):int(Y) + max(1, int(K * .42)), int(X):int(X) + 1, :3] = hexc(lash) if isinstance(lash, str) else lash
        for t in np.linspace(-1, 1, int(7 * K)): X, Y = pj(s * 3.6 + t * 1.8, 7.0, 1.7 + (1 - t * t) * .35); img[int(Y):int(Y) + max(1, int(K * .22)), int(X), :3] = MATS[c["hair"]]["ramp"][1]
    for t in np.linspace(-1, 1, int(5 * K)): X, Y = pj(t * 1.05, 7.6, -5.0 - (1 - t * t) * .22); img[int(Y), int(X), :3] = sk[1]


def obj(n, K, tint=None, a=0.0, rim=None, side=1):
    m0 = Mesh(); props.PROPS[n][0](m0, np.random.default_rng(3)); m = Mesh(); m.merge(m0, S(K)); w, h = int(180 * K), int(150 * K)
    return shade(render(m, w, h, w // 2, int(h * .8), "prop", ambient=.34, min_cov=8, inner=2.0).astype(np.float32), tint, a, rim, side)


def shade(img, tint, a, rim, side):
    m = img[..., 3] > 0
    if tint: img[m, :3] = img[m, :3] * (1 - a) + hexc(tint) * a
    if rim:
        q = np.zeros_like(m); r = 2
        for k in range(1, r + 1): q |= m & ~np.roll(m, side * -k, 1); q |= m & ~np.roll(m, k, 0)
        img[q, :3] = img[q, :3] * .25 + hexc(rim) * .75
    return img


def put_(o, im, x, y):
    """Tempel dengan jangkar kaki (tengah-bawah gambar pada 82% tinggi)."""
    h, w = im.shape[:2]; x0, y0 = int(x - w / 2), int(y - h * .82); X0, Y0, X1, Y1 = max(0, x0), max(0, y0), min(W, x0 + w), min(H, y0 + h)
    if X1 <= X0 or Y1 <= Y0: return
    s = im[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0]; a = s[..., 3:4] / 255; o[Y0:Y1, X0:X1, :3] = o[Y0:Y1, X0:X1, :3] * (1 - a) + s[..., :3] * a


def light(o, x, y, r, col, k, sy=1.0):
    d = np.clip(1 - np.hypot(xx - x, (yy - y) / sy) / r, 0, 1) ** 1.8 * k; d = np.floor(d * 9 + BAYER[yy % 4, xx % 4] * .9) / 9; o[..., :3] = np.clip(o[..., :3] + d[..., None] * (hexc(col) - o[..., :3] * .35), 0, 255)


def flat(c): o = np.zeros((H, W, 4), np.float32); o[..., :3] = hexc(c); o[..., 3] = 255; return o


def rect(o, x0, y0, x1, y1, c): o[max(0, int(y0)):int(y1), max(0, int(x0)):int(x1), :3] = hexc(c) if isinstance(c, str) else c


def motes(o, seed, n, cols, y0=0, y1=H, s=2):
    g = np.random.default_rng(seed)
    for _ in range(n): x, y = int(g.integers(0, W - 3)), int(g.integers(y0, y1 - 3)); q = int(g.integers(1, s + 1)); o[y:y + q, x:x + q, :3] = hexc(g.choice(cols))


def cg_ibu():
    """Rekaman Ibu: ruang kendali metro, jendela tabung hijau, siluet Ibu menoleh ke anak kecil."""
    o = flat("#0c1424")
    for k in range(6): rect(o, 60 + k * 118, 40, 60 + k * 118 + 100, 210, "#15384a"); rect(o, 66 + k * 118, 46, 60 + k * 118 + 94, 204, "#1f6470"); rect(o, 66 + k * 118, 120, 60 + k * 118 + 94, 204, "#2b8a88")
    light(o, 400, 170, 380, "#7ff0d8", .75, .8); rect(o, 0, 250, W, H, "#0e1828"); [rect(o, 0, 250 + k * 22, W, 252 + k * 22, "#16293a") for k in range(6)]
    for x in (140, 600): g = np.random.default_rng(x); [put_(o, obj("tabung", 3.0, "#0c1c2c", .45), x + d, 268) for d in (0,)]
    put_(o, fig("ibu", 0, 5.2, pose(hz=-16, hx=8, shR=26, elR=30, rolR=22, lean=4), "#12343f", .30, "#c9fff0"), 430, 330)
    kid = pose(hx=-14, hz=18, shL=8, shR=36, elR=20, rolR=18); put_(o, fig("player", 5, 3.3, kid, "#0e1e30", .62, "#9ff0e0", -1), 318, 334); light(o, 400, 60, 240, "#bffff0", .30); motes(o, 4, 60, ["#8df0d8", "#d8fff2"], 30, 300); return o


def cg_taman():
    """Turun ke taman kota saat senja: tiga orang memandang rumah kaca dan menara HELIX."""
    dusk = ["#232a50", "#3d3f70", "#6d5488", "#a8668a", "#dd8478", "#f7b680", "#fde0a4"]
    o = over(sky(dusk, 13, 30, (250, 190, 40, "#fff0c0"), 4.4), haze(skyline(31, 320, 50, 150, 26, 58, "#70587e", "#a37a8a", ruin=.7, green=(["#5f7a62"], .3)), "#dd8478", .28), haze(tower(560, 318, 250, "#4c4470", "#7a6086", "#7ff0e0"), "#dd8478", .10), skyline(33, 344, 24, 84, 50, 110, "#3a4058", "#5f5a70", None, 0, .8, (["#375a48", "#4d7c50", "#6f9c58"], 1.1), 30))
    put_(o, obj("air_mancur", 1.6, "#3a3a58", .45), 130, 330)
    f = foliage(7, 322, 30, ["#101f28", "#17342f", "#285038", "#447a42", "#7da852"], 1500); o = over(o, f); gl = "#ffd9a0"
    for w, d, x, k in (("raka", 4, 330, 3.6), ("player", 4, 405, 3.6), ("mira", 3, 476, 3.6)): put_(o, fig(w, d, k, None, "#251f3c", .42, gl, -1), x, 338)
    light(o, 250, 190, 260, "#ffd890", .38); motes(o, 2, 46, ["#ffe6a0", "#fff6d0"], 120, 330); return o


def cg_malam():
    """Malam terakhir bersama: tiga kursi terisi, satu kursi kosong, lentera di tengah."""
    night = ["#0e1230", "#161b42", "#232755", "#343466", "#4b4374", "#66527c"]
    o = over(sky(night, 19, 260, None, 2.2), haze(skyline(41, 316, 60, 170, 26, 58, "#262a50", "#3c3e68", (["#ffcf8a", "#8fe0d8"], "#1f2346"), .06, .4), "#343466", .2), tower(220, 316, 214, "#1f2244", "#383a62", "#ff6a5a"), skyline(43, 340, 30, 84, 60, 120, "#161a38", "#2c2e54", (["#ffcf8a"], "#12152e"), .08, .5, None, 20))
    rect(o, 0, 262, W, H, "#241f38"); [rect(o, 0, 262 + k * 16, W, 263 + k * 16, "#2f2846") for k in range(7)]; rect(o, 0, 254, W, 262, "#3a3350"); rect(o, 0, 254, W, 256, "#5a4a66"); light(o, 400, 318, 300, "#ffb45a", .85, .62)
    d = np.hypot(xx - 640, yy - 74); o[d < 21, :3] = hexc("#f6f0d8"); o[(d < 21) & (np.hypot(xx - 648, yy - 68) > 19), :3] = hexc("#d8d2c4"); light(o, 640, 74, 90, "#f6f0d8", .28)
    ch = [(212, "player"), (330, "mira"), (470, None), (588, "raka")]
    for x, w in ch:
        put_(o, obj("kursi_kosong", 3.4, "#241f38", .30, "#ffcf8a", 1 if x < 400 else -1), x, 336)
        if w: q = dict(pose(hipL=88, hipR=84, kneeL=86, kneeR=82, shL=30, shR=30, elL=60, elR=58, lean=8, wpn=None, ground=False, dz=-7.5, scarf=.1, hz={"player": 10, "mira": -8, "raka": 14}[w], hx=-6)); put_(o, fig(w, 4, 3.4, q, "#1e1a34", .34, "#ffcf8a", 1 if x < 400 else -1), x, 326)
    put_(o, obj("lentera", 2.6), 404, 346); light(o, 404, 332, 90, "#ffe2a0", .7); motes(o, 9, 30, ["#ffd88a"], 180, 330); return o


def cg_raka():
    """Raka membelakangi kita di ambang pintu yang menutup; di depannya kabut merah dan puluhan mata mesin."""
    o = flat("#14060f"); light(o, 400, 150, 430, "#ff3b38", 1.0, .85); light(o, 400, 210, 210, "#ff9a5a", .55, .8); g = np.random.default_rng(8)
    def glow(x, y, r, col, k): d = np.clip(1 - np.hypot(xx - x, yy - y) / r, 0, 1) ** 1.8 * k; o[..., :3] = np.clip(o[..., :3] + d[..., None] * hexc(col), 0, 255)
    # Barisan mesin: bayangan bertumpuk, yang jauh lebih pudar, tiap kepala punya sepasang mata.
    for row, (y, r, c, eye) in enumerate(((168, 15, "#7a1f28", "#ffb08a"), (196, 21, "#4f1420", "#ff7a5a"), (232, 30, "#2a0c18", "#ff4a42"))):
        n = 13 - row * 3
        for k in range(n):
            x = 400 + (k - (n - 1) / 2) * (r * 2.1) + g.uniform(-6, 6); yk = y + g.uniform(-9, 9); q = r * g.uniform(.85, 1.15); box = g.random() < .5
            head = (np.maximum(abs(xx - x), abs(yy - yk) * 1.15) < q * .55) if box else (np.hypot(xx - x, (yy - yk) * 1.1) < q * .6)
            bodym = (abs(xx - x) < q * (.95 + .3 * ((yy - yk) / 60).clip(0, 1))) & (yy > yk + q * .45); m = head | bodym; o[m, :3] = hexc(c)
            if box: rect(o, x - 1, yk - q * 1.1, x + 1, yk - q * .5, c); rect(o, x - 2, yk - q * 1.15, x + 2, yk - q * 1.15 + 3, eye)
            e = max(1, int(q * .11)); [rect(o, x + s_ * q * .25 - e, yk - e, x + s_ * q * .25 + e, yk + e, eye) for s_ in (-1, 1)]; glow(x, yk, q * 1.1, "#ff4a42", .30)
    light(o, 400, 290, 330, "#ff5a48", .34, .5)
    # Daun pintu baja menutup dari kiri dan kanan, disinari cahaya dingin dari sisi kita.
    for s_ in (-1, 1):
        a, b = (0, 214) if s_ < 0 else (586, W); rect(o, a, 0, b, H, "#1b2433"); inner = b if s_ < 0 else a
        for k in range(5): rect(o, a, 24 + k * 72, b, 27 + k * 72, "#2c3a4c"); rect(o, a, 27 + k * 72, b, 29 + k * 72, "#121925")
        m = (abs(xx - (inner - s_ * -14 if s_ < 0 else inner + 14)) < 14) & (((xx + yy) // 14) % 2 == 0) & (xx >= a) & (xx < b); o[m, :3] = hexc("#b98a34")
        rect(o, inner - 2, 0, inner + 2, H, "#ff8a6a"); [rect(o, (a + b) / 2 - 3 + d, 56 + k * 72, (a + b) / 2 + 3 + d, 62 + k * 72, "#46586c") for k in range(4) for d in (-60, 0, 60)]
    rect(o, 0, 306, W, H, "#120f1c"); [rect(o, 0, 306 + k * 13, W, 307 + k * 13, "#2a1c2a") for k in range(5)]; light(o, 400, 312, 190, "#ff5a48", .6, .28); rect(o, 0, 0, W, 16, "#0f1420")
    st = pose(hipL=16, hipR=-12, kneeL=18, kneeR=10, splL=15, splR=15, shL=34, shR=20, elL=52, elR=44, rolL=24, rolR=34, lean=7, hx=-4, hz=-8, wpn="baton", wa=24, scarf=0)
    put_(o, fig("raka", 4, 5.2, st, "#1c0d18", .50, "#ff8a6a", -1), 400, 340)
    for _ in range(90): x, y = int(g.integers(216, 584)), int(g.integers(20, 320)); q = int(g.integers(1, 3)); o[y:y + q, x:x + q, :3] = hexc(g.choice(["#ffb06a", "#ff6a55", "#ffe0a8"]))
    return o


def mix_(k): return ["#3a2c3c", "#2e2434", "#251d2d", "#1d1826", "#171420", "#12101a", "#0e0d16"][k]


def cg_inti():
    """Inti HELIX: kolom cahaya, akar, dan bayangan Ibu di dalamnya."""
    o = flat("#081420"); light(o, 400, 150, 420, "#3fd8d0", .9, 1.2)
    for s in (-1, 1): [rect(o, 400 + s * (190 + k * 74) - 26, 30 + k * 6, 400 + s * (190 + k * 74) + 26, 290 - k * 6, "#0e2a36") or rect(o, 400 + s * (190 + k * 74) - 20, 40 + k * 6, 400 + s * (190 + k * 74) + 20, 60 + k * 6, "#1f5a62") for k in range(4)]
    m = abs(xx - 400) < 76; o[m, :3] = o[m, :3] * .35 + hexc("#6ff0dc") * .5; m = abs(xx - 400) < 60; o[m, :3] = o[m, :3] * .4 + hexc("#c8fff0") * .5
    put_(o, fig("ibu", 0, 4.6, pose(hx=6, shL=14, shR=14, rolL=24, rolR=24, blink=True), "#4fe0d0", .62, "#ffffff"), 400, 268); m = (abs(xx - 400) < 76) & (yy % 5 == 0); o[m, :3] = o[m, :3] * .86 + 24
    rect(o, 0, 300, W, H, "#0a1a26"); f = foliage(9, 336, 26, ["#0a1a22", "#10302e", "#1d4c38", "#357048", "#6fae5a"], 1100); o = over(o, f)
    put_(o, fig("player", 4, 3.8, pose(wpn="back", scarf=.4, hx=-10), "#0a1c2a", .5, "#bffff0"), 400, 350); motes(o, 7, 90, ["#8df0d8", "#e8fff6"], 10, 330); return o


def cg_padam2():
    """Menara HELIX padam, fajar datang; kota gelap untuk pertama kalinya, bintang terlihat."""
    dawn = ["#141a3c", "#232a58", "#3d4478", "#6f6290", "#b07f98", "#e8a890", "#fbd6a8"]
    o = over(sky(dawn, 23, 320, (400, 300, 30, "#fff2cc"), 3.0), haze(skyline(21, 330, 90, 190, 24, 54, "#4a4c78", "#77709a", ruin=.3), "#b07f98", .24), tower(400, 340, 280, "#2f3258", "#5f5c86", "#3fd0d8", False), skyline(22, 352, 70, 170, 36, 76, "#262a4c", "#4a486e", None, 0, .3, (["#2f4a48", "#3f6450"], .5), 14)); return over(o, foliage(6, 336, 30, ["#101a2a", "#16302e", "#234a38", "#3a6a42", "#6a9450"], 1200))


def cg_akhir():
    """Sisa cahaya: kursi kosong dengan jaket Raka, pohon muda, pagi."""
    day = ["#5a86b0", "#7fa8c4", "#a9c8d0", "#d3dcc8", "#f3e6be", "#fdeec8"]
    o = over(sky(day, 27, 0, (590, 120, 34, "#fffbe6"), 4.4), haze(skyline(21, 330, 60, 170, 24, 54, "#8aa4b0", "#b4c8c4", ruin=.6), "#e8dfc0", .34), haze(tower(210, 340, 270, "#7a8c9c", "#a4b2b4", "#3fd0d8", False), "#e8dfc0", .28), skyline(22, 352, 40, 120, 36, 76, "#5f7a82", "#8fa89c", None, 0, .7, (["#5f9054", "#78aa58", "#4a7a50"], 1.3), 18))
    o = over(o, foliage(6, 300, 26, ["#1b3a34", "#28563e", "#3f7c46", "#66a24e", "#a9cf66", "#dcec92"], 1700)); put_(o, obj("pohon_muda", 4.6, None, 0, "#fff2c0"), 500, 330); put_(o, obj("kursi_raka", 4.2, "#5a4a3c", .10, "#fff2c0"), 330, 334); light(o, 590, 120, 330, "#fff2c0", .36); motes(o, 12, 40, ["#ffffff", "#fff2b0"], 60, 320); return o


def beast(K, p=None, tint=None, a=0.0, rim=None, side=1, d=0):
    """Wujud ABYSS Sam, dirender besar."""
    import abyss
    m0 = abyss.build(dict(p or abyss.anims()["idle"][0], yaw=-45 * d)); m = Mesh(); m.merge(m0, S(K)); w, h = int(110 * K), int(100 * K); return shade(render(m, w, h, w // 2, int(h * .82), "char", ambient=.32, min_cov=8, inner=2.0, soft=1.4).astype(np.float32), tint, a, rim, side)


RED = ["#07060b", "#0d0910", "#170c14", "#260f18", "#3a121b", "#511720", "#6a1d24"]


def cg_abyss():
    """ABYSS bangun: Sam berlutut di gang gelap, bayangannya di dinding bukan bayangan manusia."""
    o = flat("#0a090f"); light(o, 400, 210, 360, "#7a1822", .8, .8)
    for r in range(14):  # dinding bata basah
        for c in range(22): x = c * 40 - (r % 2) * 20; g = (np.sin(r * 12.9 + c * 78.2) * 43758.5) % 1; rect(o, x, r * 19, x + 38, r * 19 + 17, mix("#120e15", "#2a1219", g * .8))
    light(o, 400, 150, 330, "#c4242c", .55, .9); import monsters
    m0 = monsters.lasthost(dict(ph=1, jaw=.9, armL=.2, armR=.3, op=0)); m = Mesh(); m.merge(m0, S(2.0)); im = render(m, 400, 360, 200, 288, "char", outline=False).astype(np.float32); k = im[..., 3] > 0; im[k, :3] = hexc("#08050a"); stick(im, o, 400, 262, 200, 288)
    for x, y, r in ((372, 98, 7), (428, 98, 7), (384, 84, 3), (416, 84, 3)): e = (abs(xx - x) / 1.9 + abs(yy - y - (xx - x) * (.30 if x < 400 else -.30)) < r); o[e, :3] = hexc("#ff3a34"); light(o, x, y, 46, "#ff3a34", .5)
    rect(o, 0, 262, W, H, "#0c0a10"); [rect(o, 0, 262 + k * 15, W, 263 + k * 15, "#1c1018") for k in range(7)]; light(o, 400, 326, 260, "#a81c26", .6, .3)
    p = chars.anims("player")["transform"][1]; put_(o, fig("player", 0, 3.7, dict(p, ab=1.0, bs=.25, wpn=None), "#12080e", .22, "#ff5a48", -1), 400, 342); motes(o, 3, 60, ["#ff5a48", "#5a1622", "#1a0a10"], 150, 350, 3); return o


def cg_runtuh():
    """Rumah aman jatuh: pintu laundry terbakar, mesin di luar, tiga orang di dalam."""
    o = over(sky(RED, 9, 0, None, 3.0), haze(skyline(21, 330, 60, 170, 24, 54, "#2a141c", "#421a22", ruin=.6), "#511720", .2)); rect(o, 0, 0, 170, H, "#120d14"); rect(o, 630, 0, W, H, "#120d14"); rect(o, 0, 0, W, 46, "#0d0a10"); rect(o, 166, 46, 172, H, "#4a1c20"); rect(o, 628, 46, 634, H, "#4a1c20")
    light(o, 400, 260, 420, "#ff7a30", .9, .8); g = np.random.default_rng(6)
    for x, y, K, t in ((300, 262, 2.2, .7), (505, 258, 2.6, .66)): put_(o, beast_enemy("bulwark" if x < 400 else "hound", K, "#1a0a10", t, "#ff8a4a"), x, y)
    for k in range(70):  # lidah api
        x = g.uniform(150, 650); h_ = g.uniform(26, 110) * (1 - abs(x - 400) / 420); b = 300 + g.uniform(-6, 26); w_ = h_ * .24
        for q in range(int(h_)): u = q / h_; hw = w_ * np.sin((1 - u) * 1.7) ; X = x + np.sin(u * 5 + k) * 5; y = int(b - q); o[y, max(0, int(X - hw)):int(X + hw) + 1, :3] = hexc(("#ffe6a0", "#ffb04a", "#f0702a", "#b0321f", "#5e1a1c")[min(4, int(u * 5.2))])
    rect(o, 0, 312, W, H, "#120c12"); light(o, 400, 318, 380, "#ff7a30", .5, .3); [rect(o, 0, 312 + k * 12, W, 313 + k * 12, "#2a141a") for k in range(4)]
    q = np.zeros((H, W), bool); q[((yy - 60) - (xx - 210) * .52 > 0) & ((yy - 60) - (xx - 210) * .52 < 22) & (xx > 200) & (xx < 560)] = True; o[q, :3] = hexc("#1b1218"); q2 = q & ~np.roll(q, 2, 0); o[q2, :3] = hexc("#ff8a4a")  # balok jatuh
    put_(o, fig("mira", 3, 3.4, pose(lean=10, shL=60, elL=30, rolL=10, shR=20), "#1a0c12", .5, "#ff9a50"), 210, 344); put_(o, fig("raka", 5, 3.4, pose(lean=26, hipL=70, hipR=10, kneeL=90, kneeR=90, shL=30, shR=50, hx=10), "#1a0c12", .5, "#ff9a50", -1), 600, 344)
    put_(o, fig("player", 4, 4.0, pose(wpn=None, ab=1.0, bs=.3, scarf=.8, splL=12, splR=12, shL=-10, shR=-10, rolL=30, rolR=30), "#0d070b", .42, "#ff7a40"), 400, 348); motes(o, 9, 130, ["#ffd88a", "#ff8a4a", "#ff5a3a"], 20, 330); return o


def beast_enemy(n, K, tint, a, rim):
    import monsters
    A, w0, h0, ox, oy = monsters.get(n); m = Mesh(); m.merge(A["idle"][0], S(K)); w, h = int(w0 * K * 1.2), int(h0 * K * 1.2); im = render(m, w, h, w // 2, int(h * .82), "char", ambient=.34, min_cov=8, inner=2.0).astype(np.float32); k = im[..., 3] > 0; hot = k & (im[..., 2] > 150) & (im[..., 1] > im[..., 0] + 20); im = shade(im, tint, a, rim, 1); im[hot, :3] = hexc("#ff4a42"); return im


def glass(o, x0, y0, x1, y1):
    m = (xx >= x0) & (xx < x1) & (yy >= y0) & (yy < y1); s = m & (((xx + yy * .7).astype(int) % 170) < 34); o[s, :3] = o[s, :3] * .88 + 26; s = m & (((xx + yy * .7 + 60).astype(int) % 170) < 7); o[s, :3] = o[s, :3] * .82 + 34
    for a in ((x0, y0, x1, y0 + 4), (x0, y1 - 4, x1, y1), (x0, y0, x0 + 4, y1), (x1 - 4, y0, x1, y1)): rect(o, *a, "#5a6470")


def cg_tutup():
    """Akhir utama: ruang reaktor terkunci; di balik kaca, siluet hitam yang tidak jelas masih manusia atau bukan."""
    o = flat("#0c1014"); rect(o, 0, 0, W, 40, "#07090c"); rect(o, 90, 44, 710, 292, "#0a1512"); light(o, 400, 170, 330, "#2f6a52", .75, .8); light(o, 400, 150, 120, "#7fd0a0", .4)
    m = abs(xx - 400) < 40; k = m & (yy > 44) & (yy < 292); o[k, :3] = o[k, :3] * .5 + hexc("#8fe0b0") * .28
    for s in (-1, 1): [rect(o, 400 + s * (120 + k_ * 62) - 18, 70 + k_ * 8, 400 + s * (120 + k_ * 62) + 18, 290, "#0d1d19") for k_ in range(3)]
    im = fig("player", 0, 4.3, pose(wpn=None, scarf=.1, hx=8, shL=4, shR=4, ab=1.0, bs=.30, bob=2.0), "#040506", .94); stick(im, o, 400, 300, im.shape[1] // 2, int(im.shape[0] * .82))
    for x in (387, 413): rect(o, x - 3, 151, x + 3, 154, "#d8202c")
    g = np.random.default_rng(4); fog = np.clip(fbm(xx * .012, yy * .03, 0 * xx, 31, 4) - .42, 0, 1) * 2.2 * (yy > 150) * (yy < 292) * (abs(xx - 400) < 306); o[..., :3] = o[..., :3] * (1 - fog[..., None] * .55) + hexc("#6a8a7c") * fog[..., None] * .55
    glass(o, 86, 40, 714, 296); hand = (np.hypot((xx - 300) / 1.0, (yy - 206) / 1.15) < 10) | sum(((np.hypot(xx - (300 + np.cos(a) * 17), (yy - (206 + np.sin(a) * 19)) / 1.5) < 4)) for a in (-2.7, -2.1, -1.6, -1.1)).astype(bool) | (np.hypot(xx - 317, yy - 210) < 4); o[hand, :3] = o[hand, :3] * .7 + hexc("#c8dcd4") * .3
    rect(o, 0, 296, W, H, "#101419"); [rect(o, 0, 296 + k_ * 16, W, 297 + k_ * 16, "#1e262c") for k_ in range(4)]; light(o, 400, 306, 260, "#4a9a78", .35, .25)
    put_(o, fig("mira", 4, 3.6, pose(hx=6, shR=70, elR=40, rolR=8), "#0a0f12", .52, "#8fd0b0", -1), 330, 352); return o


def cg_tunas_akhir():
    """Gambar terakhir: kota mati berwarna abu-abu, satu tunas hijau di retakan beton."""
    g = ["#1a1c22", "#262930", "#363a42", "#4b5058", "#666b70", "#858886"]; o = over(sky(g, 12, 0, None, 3.6), haze(skyline(21, 326, 60, 170, 24, 54, "#33373f", "#454a52", ruin=.8), "#4b5058", .35), tower(620, 330, 250, "#2a2e36", "#3d424a", "#3d424a", False), skyline(24, 344, 26, 90, 50, 100, "#1f2228", "#31353c", (["#1f2228"], "#17191e"), 0, .9))
    rect(o, 0, 300, W, H, "#24262b"); n = fbm(xx * .03, yy * .09, 0 * xx, 8, 5); k = (yy >= 300); o[k, :3] = o[k, :3] + ((n - .5) * 46)[k][:, None]; cr_ = k & (abs(fbm(xx * .012, yy * .05, 0 * xx + 4, 3, 4) - .5) < .010); o[cr_, :3] = hexc("#101115")
    g2 = np.random.default_rng(3)
    for _ in range(60): x, y, s = g2.integers(0, W), g2.integers(306, H), g2.integers(2, 9); rect(o, x, y, x + s * 2, y + s, "#383b41"); rect(o, x, y, x + s * 2, y + 1, "#5a5e62")
    d = np.clip(1 - np.hypot(xx - 300, (yy - 280) * 1.2) / 130, 0, 1) ** 2; o[..., :3] = np.clip(o[..., :3] + d[..., None] * np.array([70, 92, 46]), 0, 255)
    m = Mesh(); m.add(tube([(0, 0, 0), (1, 0, 14), (-1, 0, 30)], [1.7, 1.5, 1.0], 9), "plant", None, m.new_part())
    for x, z, a, s in ((-9, 24, 32, 1.0), (9, 28, -30, 1.05), (-4, 37, 52, .7), (4, 38, -46, .66)): m.add(ball(18, 24), "plant", T(x, 0, z) @ R("y", a) @ S(9.6 * s, 4.6 * s, 2.8 * s), m.new_part())
    im = render(m, 90, 90, 45, 76, "char", ambient=.4, min_cov=8).astype(np.float32); stick(im, o, 300, 330, 45, 76)
    for _ in range(240): x, y = int(g2.integers(0, W)), int(g2.integers(0, H - 12)); o[y:y + int(g2.integers(4, 11)), x, :3] = o[y, x, :3] * .8 + 34
    return o


def cg_sumber():
    """Akhir kedua: fajar pucat di teras; Mira menunggui Sam yang sudah kembali menjadi manusia biasa."""
    o = over(sky(["#2a3040", "#434a5a", "#666a74", "#94908c", "#c4b49c", "#e6cfa4"], 25, 0, (560, 196, 30, "#fff0c8"), 3.4), haze(skyline(21, 316, 50, 150, 24, 54, "#5a6068", "#7a7e80", ruin=.7), "#c4b49c", .34), haze(tower(200, 320, 230, "#4a4f58", "#686c70", "#686c70", False), "#c4b49c", .24)); rect(o, 0, 270, W, H, "#3a3634"); [rect(o, 0, 270 + k * 18, W, 271 + k * 18, "#4c4642") for k in range(5)]; rect(o, 0, 264, W, 270, "#5c5450"); light(o, 560, 300, 330, "#ffe0a8", .4, .4)
    s_ = dict(hipL=88, hipR=84, kneeL=86, kneeR=82, lean=8, wpn=None, ground=False, dz=-8, scarf=.05); put_(o, obj("kursi_kosong", 3.6, "#3a3634", .2, "#ffe6b0", -1), 370, 330); put_(o, obj("kursi_kosong", 3.6, "#3a3634", .2, "#ffe6b0", -1), 470, 330)
    put_(o, fig("player", 4, 3.6, pose(**s_, hz=-26, hx=14, hy=12, shL=20, shR=20, elL=50, elR=50), "#2a2624", .34, "#ffe6b0", -1), 370, 318); put_(o, fig("mira", 4, 3.6, pose(**s_, hz=20, shL=30, shR=30, elL=60, elR=60), "#2a2624", .34, "#ffe6b0", -1), 470, 318); motes(o, 5, 40, ["#fff0c8"], 60, 300); return o


def cg_lebur():
    """Akhir ketiga: Sam menyatu dengan ABYSS; raksasa menjaga kota di bawah bulan darah, sebuah lentera kecil di bawahnya."""
    a = moon(sky(RED, 6, 60, None, 3.0), 400, 128, 104); o = over(a, haze(skyline(11, 330, 60, 130, 26, 60, "#2a141c", "#421a22", ruin=.55), "#511720", .25), giant(400, 372, 2.5, "#1c0a10", .34, pose_=dict(ph=.6, jaw=.05, armL=.1, armR=.08, hx=16, hz=0)), haze(skyline(33, 350, 24, 70, 40, 90, "#120a10", "#33151d", None, 0, .8), "#3a121b", .1)); rect(o, 0, 330, W, H, "#0b080d"); light(o, 236, 330, 70, "#ffb45a", .9, .6)
    put_(o, fig("mira", 5, 1.7, pose(hx=-24, shR=40, elR=50), "#0d070b", .5, "#ffb45a", -1), 262, 346); put_(o, obj("lentera", 1.4), 236, 346); return o


def cg_kapsul():
    """Kilas balik: Ibu menggendong anak yang sekarat; di tangannya sebuah tabung berisi sesuatu yang hitam."""
    o = flat("#0a0d14"); light(o, 400, 150, 360, "#7ff0d8", .42, .9)
    for k in range(5): x = 90 + k * 155; rect(o, x, 50, x + 74, 250, "#12242c"); rect(o, x + 6, 56, x + 68, 244, "#1b4a4c" if k != 2 else "#3a0f18"); light(o, x + 37, 150, 90, "#5fd0bc" if k != 2 else "#ff3a34", .35)
    im = beast(1.6, None, "#0a0508", .5); stick(im, o, 437, 226, im.shape[1] // 2, int(im.shape[0] * .82)); rect(o, 0, 250, W, H, "#0c1118"); [rect(o, 0, 250 + k * 20, W, 251 + k * 20, "#182430") for k in range(6)]
    put_(o, fig("ibu", 1, 4.6, pose(hx=16, hz=10, shL=52, shR=48, elL=74, elR=80, rolL=2, rolR=2, lean=10), "#101c24", .30, "#9ff0e0"), 300, 344); kid = pose(wpn=None, lean=0, hipL=84, hipR=80, kneeL=70, kneeR=66, ground=False, dz=-8, shL=10, shR=10, hx=20, hz=24, blink=True); put_(o, fig("player", 7, 2.9, kid, "#101c24", .30, "#9ff0e0", -1), 372, 330)
    light(o, 437, 150, 120, "#ff3a34", .35); motes(o, 11, 50, ["#8df0d8", "#ff6a5a"], 40, 320); return o


CG = dict(cg_abyss=cg_abyss, cg_runtuh=cg_runtuh, cg_tutup=cg_tutup, cg_tunas_akhir=cg_tunas_akhir, cg_sumber=cg_sumber, cg_lebur=cg_lebur, cg_kapsul=cg_kapsul, cg_ibu=cg_ibu, cg_taman=cg_taman, cg_malam=cg_malam, cg_raka=cg_raka, cg_inti=cg_inti, cg_fajar=cg_padam2, cg_akhir=cg_akhir)
def make(n): return np.clip(CG[n](), 0, 255).astype(np.uint8)


if __name__ == "__main__":
    import sys
    from multiprocessing import Pool
    with Pool(4) as p: R = p.map(make, CG)
    im = Image.new("RGB", (1600, 1440))
    for i, a in enumerate(R): im.paste(Image.fromarray(a, "RGBA").convert("RGB"), (i % 2 * 800, i // 2 * 360))
    im.save(f"{sys.argv[1]}/cg2.png")
