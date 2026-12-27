"""Gambar adegan cerita v2: latar berlapis dari backdrops.py dengan tokoh yang dirender besar dari rig yang sama."""
from backdrops import *
import backdrops, cast2, chars, props2, props
from chars import pose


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


def rect(o, x0, y0, x1, y1, c): o[max(0, int(y0)):int(y1), max(0, int(x0)):int(x1), :3] = hexc(c)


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


CG = dict(cg_ibu=cg_ibu, cg_taman=cg_taman, cg_malam=cg_malam, cg_raka=cg_raka, cg_inti=cg_inti, cg_fajar=cg_padam2, cg_akhir=cg_akhir)
def make(n): return np.clip(CG[n](), 0, 255).astype(np.uint8)


if __name__ == "__main__":
    import sys
    from multiprocessing import Pool
    with Pool(4) as p: R = p.map(make, CG)
    im = Image.new("RGB", (1600, 1440))
    for i, a in enumerate(R): im.paste(Image.fromarray(a, "RGBA").convert("RGB"), (i % 2 * 800, i // 2 * 360))
    im.save(f"{sys.argv[1]}/cg2.png")
