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


def layers():
    L = {}
    dusk = ["#1c2340", "#2a3258", "#454470", "#74527e", "#ab637c", "#dc8470", "#f4b07a", "#fbd79a"]
    L["judul_0"] = sky(dusk, 3, 70, (560, 214, 46, "#ffe6b0"), 4.2)
    L["judul_1"] = haze(over(skyline(11, 330, 60, 150, 26, 60, "#7d5a7e", "#a87688", ruin=.35), tower(300, 330, 236, "#5f4a74", "#8a6486", "#ff8a78")), "#dc8470", .22)
    L["judul_2"] = skyline(12, 350, 70, 190, 38, 84, "#3d3a62", "#6b5678", (["#ffcf8a"], "#322f54"), .03, .55, (["#3a5a52", "#4d7058"], .35), 26)
    L["judul_3"] = skyline(14, 372, 50, 130, 60, 120, "#232643", "#3f3c5e", (["#ffcf8a"], "#1b1d36"), .0, .6, (["#24463c", "#386048", "#548050"], .8), 60)
    L["judul_4"] = foliage(5, 330, 46, ["#101b28", "#152b30", "#1f4238", "#2f5f40", "#4f8a4c"], 1500)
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
