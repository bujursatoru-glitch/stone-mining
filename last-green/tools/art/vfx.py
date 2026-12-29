"""Efek visual LAST GREEN: tebasan, percikan, debu, ledakan, EMP, emote, cahaya. Semua digambar per frame."""
from render import hexc, noise3, fbm
import numpy as np

BAY = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16
CY = ["#1c7f8f", "#36c5c9", "#86f5e4", "#f2fffb"]; FI = ["#7a2434", "#d2492f", "#f79a3c", "#ffe58a", "#fffdf0"]; GN = ["#2f6b3a", "#5aa84a", "#a8dc6a", "#f0ffc8"]


def cv(w, h): return np.zeros((h, w, 4), np.uint8)
def grid(w, h): y, x = np.mgrid[0:h, 0:w]; return x + .5, y + .5


def paint(o, v, ramp, lo=0.0):
    """v 0..1 -> warna ramp; di bawah lo transparan. Dither supaya tepinya bertekstur piksel."""
    h, w = v.shape; b = BAY[np.arange(h)[:, None] % 4, np.arange(w)[None] % 4]
    k = np.clip((v * len(ramp) + (b - .5) * .7).astype(int), 0, len(ramp) - 1); c = np.array([hexc(r) for r in ramp]); m = v > lo + b * .10
    o[m, :3] = c[k[m]]; o[m, 3] = 255; return o


def slash(n=5, s=88, sweep=196, r0=20, r1=42, ramp=CY, flip=False):
    F = []; x, y = grid(s, s); x = x - s / 2; y = (y - s / 2) * 1.28; d = np.hypot(x, y); a = np.degrees(np.arctan2(y, x)); a = -a if flip else a
    for i in range(n):
        t = (i + 1) / n; head = -sweep / 2 + sweep * (.55, .96, 1, 1, 1)[i]; tail = -sweep / 2 + sweep * (0, .04, .30, .60, .84)[i]
        u = (a - tail) / max(1, head - tail); m = (u > 0) & (u < 1); th = (r1 - r0) * (np.clip(u, 0, 1) ** .7) * (1 - t * .55); mid = r1 - 2
        v = np.where(m & (d < mid) & (d > mid - th), .25 + .75 * (d - (mid - th)) / np.maximum(1, th), 0) * (.55 + .45 * np.clip(u, 0, 1)); F.append(paint(cv(s, s), v * (1.1 - .35 * t), ramp, .08))
    return F


def thrust(n=5, s=88):
    F = []; x, y = grid(s, s); x = x - s / 2; y = np.abs(y - s / 2)
    for i in range(n):
        t = i / (n - 1); a, b = 10 + 22 * t, 30 + 14 * min(1, t * 2.4); u = (x - a) / max(1, b - a); w = 6.5 * (1 - t * .75) * np.clip(1 - np.abs(u * 2 - 1.15), 0, 1) ** .6
        F.append(paint(cv(s, s), np.where((u > 0) & (u < 1) & (y < w), 1.05 - y / np.maximum(.1, w) * .7, 0), CY, .02))
    return F


def spark(n=5, s=40, ramp=FI, rays=7, seed=1):
    g = np.random.default_rng(seed); A = g.uniform(0, 6.28, rays); L = g.uniform(.6, 1, rays) * s * .47; F = []; x, y = grid(s, s); x -= s / 2; y -= s / 2
    for i in range(n):
        t = i / (n - 1); v = np.zeros((s, s))
        for a, l in zip(A, L):
            p = x * np.cos(a) + y * np.sin(a); q = np.abs(-x * np.sin(a) + y * np.cos(a)); r1 = l * min(1, .45 + t * .75); r0 = l * t * .9; w = 2.2 * (1 - t * .7); m = (p > r0) & (p < r1) & (q < w * (1 - (p - r0) / max(1, r1 - r0) * .7)); v = np.where(m, np.maximum(v, 1 - t * .5), v)
        if i < 2: v = np.where(np.hypot(x, y) < s * (.17 - .05 * i), 1, v)
        F.append(paint(cv(s, s), v, ramp, .05))
    return F


def arcs(n=4, s=56, seed=3, ramp=CY):
    F = []
    for i in range(n):
        g = np.random.default_rng(seed + i); o = cv(s, s)
        for _ in range(4):
            a = g.uniform(0, 6.28); p = np.array([s / 2 + np.cos(a) * s * .32, s / 2 + np.sin(a) * s * .3]); d = a + g.uniform(1, 2) * g.choice([-1, 1])
            for k in range(5):
                q = p + np.array([np.cos(d), np.sin(d)]) * g.uniform(3, 7); m = max(abs(q - p)) + 1
                for u in np.linspace(0, 1, int(m * 2)): X, Y = (p + (q - p) * u).astype(int); (o.__setitem__((slice(Y, Y + 1), slice(X, X + 1)), (*hexc(ramp[2 if k % 2 else 3]), 255)) if 0 <= X < s and 0 <= Y < s else None)
                p = q; d += g.uniform(-1.3, 1.3)
        g2 = o[..., 3] > 0; e = np.zeros_like(g2); e[1:] |= g2[:-1]; e[:-1] |= g2[1:]; e[:, 1:] |= g2[:, :-1]; e[:, :-1] |= g2[:, 1:]; e &= ~g2; o[e] = (*hexc(ramp[0]), 190); F.append(o)
    return F


def puff(n=6, s=44, ramp=("#6f6a72", "#9a938e", "#c8bfae", "#e8e0cc"), seed=5, rise=6, cnt=6, grow=1.0):
    g = np.random.default_rng(seed); C = [(g.uniform(0, 6.28), g.uniform(.3, 1), g.uniform(.7, 1.2)) for _ in range(cnt)]; F = []; x, y = grid(s, s)
    for i in range(n):
        t = i / (n - 1); v = np.zeros((s, s))
        for a, r, k in C:
            cx, cy = s / 2 + np.cos(a) * r * s * .30 * (t ** .6) * grow, s * .62 + np.sin(a) * r * s * .14 * (t ** .6) - rise * t * k; R = s * .15 * k * max(0, np.sin(min(1, .35 + t * .9) * 3.1416)) ** .7
            if R < .8: continue
            d = np.hypot(x - cx, (y - cy) * 1.1) / R; v = np.maximum(v, np.where(d < 1, .30 + .7 * np.clip(.65 - (x - cx) / R * .3 - (y - cy) / R * .55, 0, 1), 0))
        F.append(paint(cv(s, s), v, list(ramp), .05))
    return F


def boom(n=9, s=88, seed=9):
    g = np.random.default_rng(seed); C = [(g.uniform(0, 6.28), g.uniform(.1, 1), g.uniform(.6, 1.25), g.uniform(0, .25)) for _ in range(15)]; F = []; x, y = grid(s, s); sm = ["#2b2733", "#4a4450", "#756c72", "#a59a94"]
    for i in range(n):
        t = i / (n - 1); o = cv(s, s); V = np.zeros((s, s)); K = np.zeros((s, s))
        for a, r, k, dl in C:
            u = np.clip((t - dl * .4) / (1 - dl * .4), 0, 1); cx, cy = s / 2 + np.cos(a) * r * s * .30 * u ** .45, s * .55 + np.sin(a) * r * s * .25 * u ** .45 - 12 * u * k; R = s * .19 * k * (max(0, np.sin(min(1, .30 + u * .72) * 3.1416)) ** .6); d = np.hypot(x - cx, y - cy) / max(.1, R)
            l = .3 + .7 * np.clip(.7 - (x - cx) / max(1, R) * .3 - (y - cy) / max(1, R) * .5, 0, 1); heat = np.clip(1.25 - u * 2.1 - d * .45, 0, 1); hot = d < 1; V = np.where(hot & (heat > V), heat, V); K = np.where(hot, np.maximum(K, l), K)
        paint(o, K, sm, .04); m = V > .12; o2 = paint(cv(s, s), V, FI, .1); o[m & (o2[..., 3] > 0)] = o2[m & (o2[..., 3] > 0)]
        if i == 0: d = np.hypot(x - s / 2, y - s * .55); o[d < s * .24] = (*hexc("#fffdf0"), 255)
        F.append(o)
    return F


def ring(n=7, s=176, ramp=CY, squash=1.55, th=13, seed=4):
    F = []; x, y = grid(s, s); d = np.hypot(x - s / 2, (y - s / 2) * squash); nz = fbm(x * .06, y * .09, 0 * x, seed, 3)
    for i in range(n):
        t = (i + 1) / n; R = s * .49 * t ** .55; w = th * (1.15 - t); u = (R - d) / max(1, w); v = np.where((u > 0) & (u < 1), np.clip(1 - u, 0, 1) ** .8 * (1.15 - t * .55) + (nz - .5) * .6, 0); F.append(paint(cv(s, s), np.clip(v, 0, 1), ramp, .16 + t * .16))
    return F


def cracks(s=96, seed=2):
    g = np.random.default_rng(seed); o = cv(s, s // 2 + 16); H = o.shape[0]
    for k in range(9):
        a = k / 9 * 6.28 + g.uniform(-.2, .2); p = np.array([s / 2, H / 2.]); L = g.uniform(.6, 1) * s * .46
        for q in range(int(L)): a += g.uniform(-.22, .22); p = p + np.array([np.cos(a), np.sin(a) * .55]); X, Y = p.astype(int); w = 2 if q < L * .4 else 1; o[max(0, Y):Y + w, max(0, X):X + w] = (26, 23, 34, 210 if q < L * .7 else 130)
    return [o]


def bolt(n=2):
    F = []; x, y = grid(26, 12); x -= 13; y = np.abs(y - 6)
    for i in range(n): u = (x + 12) / 24; w = 4.4 * np.clip(u, 0, 1) ** (.9 + .5 * i) * np.where(u > .8, np.sqrt(np.clip((1 - u) / .2, 0, 1)), 1); F.append(paint(cv(26, 12), np.where(y < w, (1.1 - y / np.maximum(.1, w) * .8) * (.3 + .75 * u), 0), ["#8a1f3a", "#e2433f", "#ff9a6a", "#fff3e0"], .02))
    return F


def twinkle(n=6, s=17, ramp=("#f0a93a", "#ffe58a", "#fffdf0")):
    F = []; c = s // 2
    for i in range(n):
        o = cv(s, s); r = [1, 3, 6, 7, 4, 2][i]
        for k in range(r + 1): col = (*hexc(ramp[2 if k < r * .4 else 1 if k < r * .8 else 0]), 255); [o.__setitem__((c + dy * k, c + dx * k), col) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        if r > 4: [o.__setitem__((c + dy, c + dx), (*hexc(ramp[1]), 255)) for dx in (-1, 1) for dy in (-1, 1)]
        F.append(o)
    return F


def heal(n=6, s=40):
    g = np.random.default_rng(2); C = [(g.uniform(5, 33), g.uniform(12, 36), g.uniform(.7, 1.2), g.integers(0, 2)) for _ in range(7)]; F = []
    for i in range(n):
        o = cv(s, s); t = i / (n - 1)
        for x, y, k, b in C:
            Y = int(y - 16 * t * k); X = int(x); r = 2 if t < .55 and b else 1
            if t > .85 * k: continue
            for a in range(-r, r + 1):
                for X2, Y2 in ((X + a, Y), (X, Y + a)): (o.__setitem__((Y2, X2), (*hexc(GN[3 if a == 0 else 2]), 255)) if 0 <= X2 < s and 0 <= Y2 < s else None)
        F.append(o)
    return F


def glow(s, ramp_a, col):
    """Cahaya lembut berpita (aditif)."""
    x, y = grid(s, s); d = 1 - np.hypot(x - s / 2, y - s / 2) / (s / 2); b = BAY[np.arange(s)[:, None] % 4, np.arange(s)[None] % 4]; k = np.clip(np.floor(np.clip(d, 0, 1) ** 1.5 * 7 + b * .9), 0, 7) / 7; o = cv(s, s); o[..., :3] = hexc(col); o[..., 3] = (k * ramp_a).astype(np.uint8); return [o]


def ellipse(w, h, a=92): o = cv(w, h); x, y = grid(w, h); m = ((x - w / 2) / (w / 2)) ** 2 + ((y - h / 2) / (h / 2)) ** 2 < 1; o[m] = (22, 20, 34, a); return [o]


def glyph(rows, pal):
    o = cv(len(rows[0]), len(rows))
    for j, r in enumerate(rows):
        for i, c in enumerate(r):
            if c in pal: o[j, i] = (*hexc(pal[c]), 255)
    return o


def emotes():
    k = "#15131f"
    def bub(rows, col, hi):
        o = cv(17, 19); x, y = grid(17, 19); m = (np.abs(x - 8.5) < 7.6) & (np.abs(y - 7.5) < 6.8) & (np.abs(x - 8.5) + np.abs(y - 7.5) < 12.6); m |= (np.abs(x - 8.5) < 16.6 - y) & (y > 13) & (y < 17); e = m.copy(); e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]; o[e] = (*hexc(k), 255); o[m] = (*hexc(col), 255); o[1:2, 4:13][m[1:2, 4:13]] = (*hexc(hi), 255)
        for j, r in enumerate(rows):
            for i, c in enumerate(r):
                if c == "#": o[3 + j, 8 - len(r) // 2 + i] = (*hexc("#fffdf0"), 255)
        return o
    return {"em_panggil": [bub(["....#", "..#.#", "#.#.#", "#.#.#", "#.#.#", "..#.#", "....#"], "#7a4a9a", "#c8a0e0")], "em_mundur": [bub(["..#..", ".##..", "#####", ".##.#", "..#.#", "....#", ".###."], "#5a6478", "#a8b4c4")],
            "em_alert": [bub(["###", "###", "###", "###", ".#.", "...", "###", "###"], "#d23a45", "#ff8a7a")], "em_tanya": [bub([".###.", "##.##", "...##", "..##.", "..#..", ".....", "..#.."], "#d98a2b", "#ffc868")],
            "em_bicara": [bub(["", "", ".........", "#..#..#", "#..#..#"], "#3f7d86", "#86d8d0")], "em_misi": [bub(["..#..", "..#..", "#####", ".###.", "..#..", "..#.."], "#4c9a4a", "#a8dc6a")]}


def leaf():
    return [glyph(r, {"a": "#3f7a3a", "b": "#6fb04a", "c": "#b6dc6a"}) for r in (["......", ".bcc..", "abbcc.", ".abbb.", "......"], ["..c...", ".bcc..", ".abb..", ".ab...", ".a...."], ["......", "......", "abbccb", "......", "......"], [".a....", ".ab...", ".abb..", ".bcc..", "..c..."])]


def spores(n=8, s=56, seed=12):
    """Kepulan spora: gumpalan tembus pandang dan butir yang naik."""
    F = puff(n, s, ("#46602c", "#7f9a3a", "#bcd35a", "#eef7a6"), seed, 14, 7, .9); g = np.random.default_rng(seed); D = [(g.uniform(6, s - 6), g.uniform(s * .4, s * .8), g.uniform(.5, 1.2)) for _ in range(12)]
    for i, o in enumerate(F):
        t = i / (n - 1); o[..., 3] = (o[..., 3] * (.62 - .5 * t)).astype(np.uint8)
        for x, y, k in D: X, Y = int(x + np.sin(t * 6 + x) * 3), int(y - t * 24 * k); (o.__setitem__((slice(Y, Y + 2), slice(X, X + 2)), (*hexc("#f4ffb0" if k > .8 else "#b7d440"), 255)) if 0 <= X < s - 2 and 0 <= Y < s - 2 and t < k else None)
    return F


def splat(n=5, s=36, seed=6):
    """Getah tanaman: tetes hijau tua, bukan darah."""
    return spark(n, s, ("#1f3a2c", "#3d6a3a", "#7fae48", "#d2e880"), 6, seed)


def rootspike(n=8, s=64):
    F = []; x, y = grid(s, s); H = (.35, .85, 1, 1, .95, .8, .5, .2)
    for i in range(n):
        o = cv(s, s)
        for cx, h0, w0, ln in ((32, 46, 7, -.05), (20, 30, 5, -.28), (44, 32, 5, .26), (26, 22, 4, -.1), (39, 20, 4, .15)):
            h = h0 * H[i]; u = (s * .84 - y) / max(1, h); c = cx + ln * (s * .84 - y) + np.sin(u * 5 + cx) * 1.2; w = w0 * np.clip(1 - u, 0, 1) ** .75; m = (u > 0) & (u < 1) & (np.abs(x - c) < w)
            v = np.where(m, .35 + .5 * np.clip((c - x) / np.maximum(.5, w) * .5 + .5, 0, 1) - .2 * (np.mod(y + cx, 5) < 1), 0); e = m & ~(np.abs(x - c) < w - 1.3); k = paint(cv(s, s), v, ["#45312d", "#684a38", "#8d6a49", "#b48f63", "#dcc08e"], .02); q = k[..., 3] > 0; o[q] = k[q]; o[e] = (*hexc("#1a1218"), 255)
        d = np.hypot(x - 32, (y - s * .84) * 2.0); r = d < 17; k = r & (d > 11) & (_n(x, y) > .4); o[k & (o[..., 3] == 0)] = (*hexc("#33272e"), 255); F.append(o)
    return F


def _n(x, y): return noise3(x * .4, y * .4, x * 0, 5)


def leafburst(n=7, s=48, seed=4):
    g = np.random.default_rng(seed); L = leaf(); C = [(g.uniform(0, 6.28), g.uniform(8, 22), int(g.integers(0, 4))) for _ in range(9)]; F = []
    for i in range(n):
        t = i / (n - 1); o = cv(s, s)
        for a, r, k in C:
            q = L[(k + i) % 4]; X, Y = int(s / 2 + np.cos(a) * r * t ** .6 - 3), int(s * .6 + np.sin(a) * r * .5 * t ** .6 - 14 * np.sin(t * 3.14) + 8 * t); h, w = q.shape[:2]
            if 0 <= X < s - w and 0 <= Y < s - h and t < .95: m = q[..., 3] > 0; o[Y:Y + h, X:X + w][m] = q[m]
        F.append(o)
    return F


def fog(w=256, h=256):
    """Kabut berulang mulus; alfa berpita supaya tetap terasa piksel."""
    from tiles import pnoise
    v = pnoise(64, 5, w, h, 4) * .6 + pnoise(26, 9, w, h, 3) * .4; v = np.clip((v - .34) * 2.3, 0, 1); b = BAY[np.arange(h)[:, None] % 4, np.arange(w)[None] % 4]; k = np.floor(v * 6 + b * .9) / 6; o = cv(w, h); o[..., :3] = 255; o[..., 3] = np.clip(k * 215, 0, 255); return o


def tendrils(n=8, s=128, seed=21):
    """Ledakan sulur hitam bertepi merah: dipakai saat berubah wujud."""
    g = np.random.default_rng(seed); x, y = grid(s, s); x = x - s / 2; y = (y - s / 2) * 1.25; d = np.hypot(x, y); a = np.arctan2(y, x); K_ = 13; A0 = np.linspace(0, 6.283, K_, endpoint=False) + g.uniform(-.2, .2, K_); L = g.uniform(.6, 1, K_) * s * .46; F = []
    for i in range(n):
        t = i / (n - 1); o = cv(s, s); body = np.zeros((s, s), bool); edge = body.copy(); r1 = min(1, .3 + t * 1.5); r0 = max(0, t * 1.7 - .75)
        for q, l in zip(A0, L):
            da = np.angle(np.exp(1j * (a - q - np.sin(d * .09 + q * 3) * .26))) * d; w = 5.6 * (1 - d / l).clip(0, 1) * (1 - t * .5) + .3; m = (d < l * r1) & (d > l * r0); body |= m & (np.abs(da) < w); edge |= m & (np.abs(da) < w + 1.6)
        core = d < (s * .17) * max(0, 1 - t * 1.6); o[edge | (d < (s * .17 + 2) * max(0, 1 - t * 1.6))] = (*[int(c) for c in hexc("#c21f2c")], int(255 * (1 - t * .45))); o[body | core] = (*[int(c) for c in hexc("#0a080f")], 255); F.append(o)
    return F


def build():
    A = {"slash1": slash(), "slash2": slash(flip=True), "thrust": thrust(), "slam": ring(7, 128, ["#5c5560", "#9a8f86", "#dccfae", "#fffdf0"], 1.7, 15), "crack": cracks(), "hit": spark(), "hit_big": spark(6, 64, FI, 11, 7), "zap": spark(5, 40, CY, 8, 4), "stun": arcs(), "dust": puff(), "dust_s": puff(5, 26, cnt=4, seed=8, rise=3),
         "smoke": puff(8, 48, ("#2b2733", "#4a4450", "#6f6870", "#948a8c"), 12, 18, 6, .6), "boom": boom(), "emp": ring(), "shock": ring(7, 224, ["#7a2434", "#e2433f", "#ff9a6a", "#fff3e0"], 1.55, 15, 8), "ping": ring(6, 96, ["#7a4a12", "#e09a2a", "#ffe08a", "#fffdf0"], 1.5, 8, 6), "bolt": bolt(), "glint": twinkle(), "sparkle_g": twinkle(6, 17, ("#5aa84a", "#a8dc6a", "#f0ffc8")), "heal": heal(),
         "shadow_s": ellipse(18, 7), "shadow_m": ellipse(26, 10), "shadow_l": ellipse(62, 26), "glow_warm": glow(128, 150, "#ffc878"), "glow_cyan": glow(96, 150, "#5fe0dc"), "glow_red": glow(96, 160, "#ff5a5a"), "glow_green": glow(96, 150, "#a8ec7a"), "leaf": leaf(),
         "spora": spores(), "getah": splat(), "akar": rootspike(), "leaf_burst": leafburst()}
    AB = ("#1c0610", "#6e0f1e", "#d8303a", "#ffc4b0"); BK = ("#07060a", "#120f18", "#241d30", "#4a3a56")
    A.update({"abs_slash1": slash(5, 128, 214, 26, 62, AB), "abs_slash2": slash(5, 128, 214, 26, 62, AB, True), "abs_thrust": slash(5, 144, 120, 30, 70, AB), "abs_ubah": tendrils(), "abs_jejak": puff(6, 44, BK, 15, 4, 7, .8), "abs_kena": spark(6, 64, AB, 12, 17),
              "abs_guard": ring(6, 112, list(AB), 1.35, 10, 14), "abs_indra": ring(9, 288, list(AB), 1.5, 9, 16), "abs_ledak": ring(8, 224, ["#1c0610", "#a3182a", "#ff6a3a", "#ffe6c0"], 1.5, 22, 18)})
    A.update(emotes()); return A
