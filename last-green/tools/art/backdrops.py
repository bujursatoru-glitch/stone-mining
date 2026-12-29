"""Latar sinematik 800x360 berlapis (parallax) untuk layar judul dan cutscene."""
from render import *
W, H = 800, 360
yy, xx = np.mgrid[0:H, 0:W]


def sky(stops, seed=0, stars=0, sun=None, clouds=None):
    """Gradasi langit berpita dengan dithering 4x4 dan awan bergaris."""
    c = np.array([hexc(s) for s in stops]); t = yy / H * (len(c) - 1) * 1.0 + (BAYER[yy % 4, xx % 4]) * .55
    if clouds: n = fbm(xx * .010, yy * .045, 0 * xx, seed, 4); t = t + np.where(n > .56, (n - .56) * clouds, 0)
    if sun:
        sx, sy, r, col = sun; d = np.hypot(xx - sx, yy - sy); t = t + np.clip(1 - d / (r * 5), 0, 1) ** 2 * 1.4
    o = c[np.clip(np.round(t), 0, len(c) - 1).astype(int)]; o = np.concatenate([o, np.full((H, W, 1), 255.)], -1)
    if sun: m = d < r; o[m, :3] = hexc(col); m = (d < r) & (((yy - sy) > r * .15) & ((yy - sy) % 9 < (yy - sy) * .10)); o[m, :3] = c[np.clip(np.round(t[m]), 0, len(c) - 1).astype(int)]
    g = np.random.default_rng(seed)
    for _ in range(stars): x, y = g.integers(0, W), int(g.random() ** 1.6 * H * .55); o[y, x, :3] = hexc(g.choice(["#ffffff", "#b9d8e8", "#8fa8c8"]))
    return o


def skyline(seed, base, hmin, hmax, wmin, wmax, body, edge, win=None, wp=.4, ruin=0, green=None, gap=0, roofs=True):
    g = np.random.default_rng(seed); o = np.zeros((H, W, 4), np.float32); x = -10
    while x < W + 10:
        w = int(g.integers(wmin, wmax)); h = int(g.integers(hmin, hmax)); y0 = base - h; col = hexc(body) * g.uniform(.92, 1.07); prof = np.zeros(w)
        if ruin and g.random() < ruin: k = fbm(np.arange(w) * .16, 0 * np.arange(w), 0 * np.arange(w), seed + x + 50) * h * .55; prof = np.maximum(0, k + np.linspace(-.2, .3, w)[:: g.choice([-1, 1])] * h * .5)
        for i in range(w):
            q = x + i
            if 0 <= q < W: t = int(y0 + prof[i]); o[max(0, t):, q, :3] = col; o[max(0, t):, q, 3] = 255; o[max(0, t):max(0, t) + 1, q, :3] = hexc(edge)
        for q in (x,): 
            if 0 <= q < W: o[max(0, int(y0 + prof[0])):, q:q + 2, :3] = hexc(edge)
        if win:
            sx, sy = g.choice([5, 6, 7]), g.choice([7, 8, 9]); lit = g.random() * wp * 2
            for a in range(4, w - 5, sx):
                for b in range(6, h, sy):
                    X, Y = x + a, y0 + b
                    if 0 <= X < W - 3 and 0 <= Y < H - 4 and Y > y0 + prof[min(a, w - 1)] + 4 and Y > y0 + prof[min(a + 3, w - 1)] + 4: o[Y:Y + 4, X:X + 3, :3] = hexc(g.choice(win[0])) if g.random() < lit else hexc(win[1])
        if roofs and prof.max() == 0:
            a = x + int(g.integers(4, max(5, w - 14)))
            if g.random() < .5: o[max(0, y0 - 9):y0, max(0, a):max(0, a + 8)] = (*col, 255)
            if g.random() < .5: o[max(0, y0 - int(g.integers(10, 26))):y0, max(0, a + 3):max(0, a + 4)] = (*hexc(edge), 255)
        if green:
            for _ in range(int(w * green[1])): a = int(g.integers(0, w)); l = int(g.random() ** 2 * h * .6) + 3; q = x + a; t = int(y0 + prof[a]); (o.__setitem__((slice(max(0, t - 2), max(0, t + l)), slice(max(0, q), max(0, q + int(g.integers(1, 4))))), (*hexc(g.choice(green[0])), 255)) if 0 <= q < W else None)
        x += w + int(g.integers(0, gap + 1))
    return o


def tower(cx, base, h, body, edge, glow, on=True, broken=False):
    """Menara HELIX: spiral ganda dengan mata heksagon."""
    o = np.zeros((H, W, 4), np.float32); y = np.arange(base - h, base); t = (y - (base - h)) / h; hw = 7 + 30 * t ** 1.7
    for i, q in enumerate(y):
        if q < 0: continue
        a, b = int(cx - hw[i]), int(cx + hw[i]); o[q, a:b] = (*hexc(body), 255); o[q, a:a + 2, :3] = hexc(edge)
        for ph in (0, np.pi): z = np.sin(t[i] * 17 + ph); X = int(cx + z * hw[i] * .92); c = np.cos(t[i] * 17 + ph); (o.__setitem__((q, slice(X - 2, X + 2)), (*hexc(glow if on else edge), 255)) if c > -.25 else None)
    ey = base - h - 2; d = np.maximum(np.abs(xx - cx), np.abs(xx - cx) * .5 + np.abs(yy - ey) * .87)
    for r, c in ((17, edge), (14, body), (10, glow if on else edge), (7, body), (3.6, glow if on else edge)): m = d < r; o[m] = (*hexc(c), 255)
    return o


def foliage(seed, y, amp, cols, dens=900, w=(5, 13)):
    """Semak latar depan, dengan pinggiran daun."""
    g = np.random.default_rng(seed); o = np.zeros((H, W, 4), np.float32); top = y - fbm(np.arange(W) * .02, 0 * np.arange(W), 0 * np.arange(W), seed, 4) * amp
    for q in range(W): o[max(0, int(top[q])):, q] = (*hexc(cols[0]), 255)
    P_ = sorted([(top[min(W - 1, max(0, int(x)))] + g.random() ** 1.5 * (H - y + amp), x) for x in g.uniform(0, W, dens)])
    for Y, x in P_:
        r = g.uniform(*w); k = min(len(cols) - 1, 1 + int(g.random() * (len(cols) - 1) * (1 - (Y - y + amp) / (H - y + amp + 1)) * 1.4)); a = g.uniform(-1.2, 1.2) - 1.57; L = int(r)
        for s in range(L):
            u = s / L; hw = np.sin(u * 3.0) * r * .20; X, Y2 = x + np.cos(a) * s, Y + np.sin(a) * s
            for q in range(int(-hw), int(hw) + 1):
                px, py = int(X + q * -np.sin(a)), int(Y2 + q * np.cos(a))
                if 0 <= px < W and 0 <= py < H: o[py, px] = (*hexc(cols[k] if q <= 0 else cols[max(0, k - 1)]), 255)
    return o


def over(*ls):
    o = ls[0].copy()
    for l in ls[1:]: a = l[..., 3:4] / 255; o[..., :3] = o[..., :3] * (1 - a) + l[..., :3] * a; o[..., 3] = np.maximum(o[..., 3], l[..., 3])
    return o


def haze(l, col, a): o = l.copy(); m = o[..., 3] > 0; o[m, :3] = o[m, :3] * (1 - a) + hexc(col) * a; return o


def moon(o, mx, my, r):
    """Bulan darah: kawah gelap, tepi menyala, cahaya membakar kabut di sekitarnya."""
    d = np.hypot(xx - mx, yy - my); g = np.clip(1 - (d - r) / 230, 0, 1) ** 2.2; g = np.floor(g * 9 + BAYER[yy % 4, xx % 4] * .9) / 9; o[..., :3] = np.clip(o[..., :3] + g[..., None] * np.array([118, 22, 26]), 0, 255); m = d < r
    n = fbm(xx * .028, yy * .028, 0 * xx, 77, 5); t = np.clip((n - .30) * 2.0 + .20 * (1 - d / r) + .12 * (my - yy) / r + (BAYER[yy % 4, xx % 4] - .5) * .12, 0, .999); ramp = np.array([hexc(c) for c in ("#5c0e18", "#8a1720", "#b52228", "#d83a32", "#f0604a")]); o[m, :3] = ramp[(t[m] * 5).astype(int)]; e = m & (d > r - 1.6); o[e, :3] = hexc("#ff8a68"); return o


def mist(seed, y, h, col, a):
    """Pita kabut tipis yang bisa digeser menyambung (pola berulang tiap 800 px)."""
    t = xx / W * 2 * np.pi; n = fbm(np.cos(t) * 2.2 + 9, np.sin(t) * 2.2 + 9, yy * .035, seed, 4); k = np.clip((n - .40) * 3.2, 0, 1) * np.clip(1 - abs(yy - y) / h, 0, 1); k = np.floor(k * 6 + BAYER[yy % 4, xx % 4] * .9) / 6; o = np.zeros((H, W, 4), np.float32); o[..., :3] = hexc(col); o[..., 3] = np.clip(k, 0, 1) * a; return o


def stick(img, o, x, y, ax, ay):
    h, w = img.shape[:2]; x0, y0 = int(x - ax), int(y - ay); X0, Y0, X1, Y1 = max(0, x0), max(0, y0), min(W, x0 + w), min(H, y0 + h); s = img[Y0 - y0:Y1 - y0, X0 - x0:X1 - x0].astype(np.float32); a = s[..., 3:4] / 255
    o[Y0:Y1, X0:X1, :3] = o[Y0:Y1, X0:X1, :3] * (1 - a) + s[..., :3] * a; o[Y0:Y1, X0:X1, 3] = np.maximum(o[Y0:Y1, X0:X1, 3], s[..., 3]); return o


def giant(x, y, K, tint, a, rim="#ff5a48", pose_=None):
    """Raksasa tentakel di kejauhan: rig The Last Host diperbesar, ditelan kabut, hanya matanya yang menyala."""
    import monsters
    m0 = monsters.lasthost(pose_ or dict(ph=2.2, jaw=.5, armL=.05, armR=.12, hz=-6, sw=-1.2)); m = Mesh(); m.merge(m0, S(K)); w, h = int(190 * K), int(180 * K); im, info = render(m, w, h, w // 2, int(h * .80), "char", ambient=.30, min_cov=8, inner=2.0, soft=1.4, return_info=True); im = im.astype(np.float32); k = im[..., 3] > 0
    hot = np.isin(info["M"], [MATS["glow"]["id"]]) if "id" in MATS["glow"] else (im[..., 2] > 150) & (im[..., 1] > im[..., 0] + 20); im[k, :3] = im[k, :3] * (1 - a) + hexc(tint) * a; im[hot & k, :3] = np.array([255, 74, 58]); q = k & ~np.roll(k, 2, 0); im[q, :3] = im[q, :3] * .5 + hexc(rim) * .5
    o = np.zeros((H, W, 4), np.float32); return stick(im, o, x, y, w // 2, int(h * .80))


def roof(o):
    """Atap datar di kanan bawah; Sam berdiri membelakangi kita dengan tentakel mulai keluar."""
    import chars
    o[318:, 470:, :3] = hexc("#0a070b"); o[318:, 470:, 3] = 255; o[316:319, 466:, :3] = hexc("#5a1a22"); o[316:319, 466:, 3] = 255
    for k in range(5): x = 700 + k * 9; o[250 + k * 3:318, x:x + 2] = (*hexc("#0f0a0f"), 255)
    p = chars.pose(wpn=None, scarf=.75, swing=.6, hx=-6, hz=14, splL=9, splR=9, shL=-6, shR=-6, rolL=24, rolR=24, ab=1.0, bs=.42, bob=1.0, yaw=-180 - 20); m0 = chars.build("player", p)[0]; K = 1.9; m = Mesh(); m.merge(m0, S(K)); w, h = int(100 * K), int(80 * K)
    im = render(m, w, h, w // 2, int(h * .82), "char", ambient=.32, min_cov=8, inner=2.0, soft=1.4).astype(np.float32); k = im[..., 3] > 0; im[k, :3] = im[k, :3] * .72 + hexc("#120a10") * .28; q = k & ~(np.roll(k, 2, 0) & np.roll(k, -2, 1)); im[q, :3] = im[q, :3] * .3 + hexc("#ff5a48") * .7
    stick(im, o, 508, 321, w // 2, int(h * .82))


def layers():
    L = {}
    # Judul v3: bulan darah di atas kota mati, raksasa hitam mengintai di balik kabut, Sam berdiri di atap.
    red = ["#07060b", "#0d0910", "#170c14", "#260f18", "#3a121b", "#511720", "#6a1d24"]
    a = sky(red, 3, 40, None, 3.4); a = moon(a, 596, 128, 84)
    L["judul_0"] = over(a, haze(skyline(11, 330, 60, 150, 26, 60, "#2a141c", "#421a22", ruin=.55), "#511720", .25), tower(150, 330, 236, "#1b0f17", "#35161e", "#ff3b3f"), giant(612, 408, 2.35, "#2a0f17", .50))
    L["judul_1"] = haze(skyline(12, 344, 50, 120, 38, 84, "#170d14", "#33151d", (["#ff5a4a"], "#110a10"), .015, .7), "#3a121b", .16)
    L["judul_2"] = mist(17, 262, 70, "#4a1a22", 96)
    q = np.zeros((H, W, 4), np.float32); q = over(q, skyline(14, 372, 40, 84, 70, 130, "#0b080d", "#241017", None, 0, .8, (["#15241c", "#1f3a28"], .5), 40)); roof(q); L["judul_3"] = q
    L["judul_4"] = mist(23, 318, 60, "#1b0f16", 170)
    day = ["#3d7fb0", "#5a9cc4", "#7db8d2", "#a5d2dc", "#cde6e0", "#ecf2df"]
    L["cg_kota"] = over(sky(day, 8, 0, (640, 70, 24, "#fffbe0"), 5.0), haze(skyline(21, 330, 90, 190, 24, 54, "#7fa9c0", "#b4d2da"), "#cde6e0", .25), tower(400, 340, 280, "#b7cbd6", "#f0f8f4", "#3fd0d8"), skyline(22, 352, 70, 170, 36, 76, "#55789a", "#a9cadb", (["#e8fbf4", "#bfe6ea"], "#3f5f82"), .55, 0, (["#5fa04e", "#86c060"], .10), 14), skyline(23, 372, 40, 96, 50, 100, "#33496e", "#6f92b0", (["#ffe9b0", "#e8fbf4"], "#263858"), .5, 0, (["#3f8048", "#64a854"], .25), 20))
    night = ["#0b0d1e", "#11142b", "#1a1a38", "#2c1c40", "#4a1f44", "#6e2640"]
    L["cg_padam"] = over(sky(night, 9, 90, None, 3.0), haze(skyline(21, 330, 90, 190, 24, 54, "#231d3c", "#3b2748"), "#4a1f44", .25), tower(400, 340, 280, "#1c1830", "#4d2546", "#ff3b4a"), skyline(22, 352, 70, 170, 36, 76, "#15142a", "#33203e", (["#ff5a5a", "#c22c48"], "#100f20"), .12, 0, None, 14), skyline(23, 372, 40, 96, 50, 100, "#0c0c1a", "#241a30", (["#ff5a5a"], "#08080f"), .08, 0, None, 20))
    green = ["#5a7a94", "#7496a4", "#94b0ae", "#b6c8b4", "#d4d9b8", "#ece4bc"]
    L["cg_hijau"] = over(sky(green, 10, 0, (170, 92, 26, "#fff6d0"), 4.6), haze(skyline(21, 330, 60, 170, 24, 54, "#7f9a9c", "#a8bcb0", ruin=.6), "#c8d2b8", .30), haze(tower(400, 340, 280, "#5f7480", "#8fa49c", "#3fd0d8", False), "#c8d2b8", .16), skyline(22, 352, 60, 160, 36, 76, "#4f6a72", "#86a090", (["#33484f"], "#3b5058"), 0, .65, (["#4c8048", "#6da050", "#93bc5e"], .7), 14), skyline(23, 372, 34, 90, 50, 100, "#33494f", "#5f7c66", (["#22333a"], "#263a40"), 0, .7, (["#356a40", "#549048", "#86b856"], 1.2), 20), foliage(6, 336, 36, ["#16302c", "#1f4a34", "#33703c", "#569848", "#8cc05a"], 1300))
    # bawah tanah: sinyal dari metro
    o = np.zeros((H, W, 4), np.float32); o[..., :3] = hexc("#0a0c18"); o[..., 3] = 255; d = np.maximum(np.abs(xx - 400) / 1.35, np.abs(yy - 205))
    for k in range(13):
        r = 340 * .74 ** k; c = mix("#0d1020", "#3b5a6c", min(1, k / 9)); m = d < r; o[m, :3] = c; e = m & (d > r - max(2, r * .05)); o[e, :3] = mix("#1a2036", "#7fc8c4", min(1, k / 9)); wv = m & (yy > 205 + r * .66); o[wv, :3] = o[wv, :3] * .72
    m = d < 9; o[m, :3] = hexc("#dffcf0"); gl = np.clip(1 - np.hypot(xx - 400, yy - 205) / 170, 0, 1) ** 2; o[..., :3] = o[..., :3] + gl[..., None] * np.array([40, 92, 88]) * (.8 + .4 * (BAYER[yy % 4, xx % 4][..., None] > 0))
    for s in (-1, 1):
        for q in range(215, H): X = int(400 + s * (q - 205) * .55); o[q, max(0, X - 1 - (q - 205) // 60):X + 2, :3] = mix("#7fc8c4", "#2a3a50", (q - 205) / 155)
    L["cg_metro"] = o
    return {k: np.clip(v, 0, 255).astype(np.uint8) for k, v in L.items()}


def tunas_cg():
    """Close-up stoples berisi tunas di ambang jendela."""
    from env_kit import B, bl
    import chars
    m = Mesh(); m.add(box(), "conc", T(0, -10, -14) @ S(420, 60, 14)); K = 5.4
    m.add(cyl(28), "glass", S(20, 20, 40)); m.add(cyl(28), "soil", T(0, 0, 0) @ S(20.6, 20.6, 15), m.new_part()); m.add(lathe([(20, 39), (21.6, 40.5), (20, 42)], 28), "glass", None, m.new_part())
    m.add(tube([(0, 14, 16), (1, 14, 40), (-1, 12, 72)], [2, 1.8, 1.2], 9), "plant", None, m.new_part())
    for x, y, z, a, s in ((-15, 12, 60, 30, 1.0), (16, 12, 68, -28, 1.05), (-8, 11, 84, 48, .8), (7, 11, 87, -42, .75)): m.add(ball(18, 24), "plant", T(x, y, z) @ R("y", a) @ S(16 * s, 8 * s, 5 * s), m.new_part())
    img = render(m, 440, 200, 220, 160, "char", ambient=.36, min_cov=8, inner=2.2); return img


if __name__ == "__main__":
    import sys
    L = layers(); base = None
    for k in range(5): l = Image.fromarray(L[f"judul_{k}"], "RGBA"); base = l if base is None else Image.alpha_composite(base, l)
    s = Image.new("RGBA", (W * 2, H * 3)); [s.paste(i, ((n % 2) * W, (n // 2) * H)) for n, i in enumerate([base] + [Image.fromarray(L[k], "RGBA") for k in ("cg_kota", "cg_padam", "cg_hijau", "cg_metro")])]; t = Image.fromarray(tunas_cg(), "RGBA"); s.paste(t, (W + 100, H * 2 + 100), t); s.save(f"{sys.argv[1]}/back.png")
