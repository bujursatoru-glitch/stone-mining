"""Tileset 32x32 dan stiker tanah. Transisi memakai dual-grid 16 tile (TL=1, TR=2, BL=4, BR=8)."""
import numpy as np
from render import *

N = 32
yy, xx = np.mgrid[0:N, 0:N]
A_ASPH = ["#30334a", "#3b3f55", "#454a5f", "#505668", "#5e6473"]
A_SIDE = ["#474b5f", "#5f6476", "#767c89", "#8b9197", "#a3a7a4"]
A_GRASS = ["#20382f", "#2a4a34", "#365c38", "#46703d", "#5d8845", "#7ea354"]
A_DIRT = ["#33272e", "#463438", "#5b4540", "#71584a", "#8a6f58"]
A_TILE = ["#4d5468", "#6b7482", "#87929a", "#a3aeac", "#bcc4ba"]
A_WOOD = ["#33211f", "#4b2f27", "#654331", "#80593e", "#9c7350"]
A_CONC = ["#2f3243", "#3e4254", "#4d5264", "#5d6372", "#6f7580"]


def pal(r): return np.array([hexc(c) for c in r])


def pnoise(sc, seed, w=N, h=N, oct=3):
    """Derau yang berulang tepat pada w x h."""
    y, x = np.mgrid[0:h, 0:w]; s = 0; a = .5; tot = 0
    for o in range(oct):
        px, py = max(1, int(round(w / sc))) * 2 ** o, max(1, int(round(h / sc))) * 2 ** o
        fx, fy = x * px / w, y * py / h; ix, iy = np.floor(fx).astype(int), np.floor(fy).astype(int); tx, ty = fx - ix, fy - iy; tx = tx * tx * (3 - 2 * tx); ty = ty * ty * (3 - 2 * ty)
        g = lambda i, j: _h(i % px, j % py, seed + o * 31)
        s = s + a * ((g(ix, iy) * (1 - tx) + g(ix + 1, iy) * tx) * (1 - ty) + (g(ix, iy + 1) * (1 - tx) + g(ix + 1, iy + 1) * tx) * ty); tot += a; a *= .5
    return s / tot


def _h(i, j, s): return _hash_(np.asarray(i, np.int64), np.asarray(j, np.int64), s)
def _hash_(ix, iy, s):
    from render import _hash as H
    return H(ix, iy, ix * 0 + 5, s)


def quant(v, ramp, a=255):
    r = pal(ramp); q = np.clip((v * len(r)).astype(int), 0, len(r) - 1); o = np.zeros(v.shape + (4,), np.float32); o[..., :3] = r[q]; o[..., 3] = a; return o


_e = np.minimum(np.minimum(xx, N - 1 - xx), np.minimum(yy, N - 1 - yy)) / 9.0
WIN = np.clip(_e, 0, 1) ** .8  # 0 di tepi tile: variasi hanya di tengah supaya sambungan tetap rapi


def crack(img, rng, col, n=1, L=26, hi=None):
    h, w = img.shape[:2]
    for _ in range(n):
        x, y = rng.uniform(4, w - 4), rng.uniform(4, h - 4); a = rng.uniform(0, 6.28)
        for k in range(int(rng.uniform(.5, 1) * L)):
            a += rng.normal(0, .28); x += np.cos(a); y += np.sin(a) * .8
            if not (1 <= x < w - 1 and 1 <= y < h - 1): break
            img[int(y), int(x)] = (*hexc(col), 255)
            if hi and int(y) + 1 < h: img[int(y) + 1, int(x), :3] = hexc(hi)
            if rng.random() < .09: a += rng.choice([-.8, .8])


def asphalt(v):
    rng = np.random.default_rng(100 + v); base = pnoise(13, 11) * .5 + pnoise(3.2, 12, oct=2) * .28 + .02
    s = quant(base * .92 + .06, A_ASPH); g = _hash_(xx + v * 40, yy, 3)
    m = (g > .985) & (xx > 1) & (xx < 30) & (yy > 1) & (yy < 30); s[m, :3] = hexc("#6f7583"); m = (g < .02); s[m & (xx > 1) & (xx < 30), :3] = hexc("#292c40")
    return s, rng


def tufts(img, rng, n, ramp=A_GRASS, y0=4):
    for _ in range(n):
        x, y = int(rng.uniform(3, N - 4)), int(rng.uniform(y0, N - 5)); c = rng.integers(3, 6)
        for dx, l in ((-1, 2), (0, 3), (1, 2)):
            for k in range(l): img[y - k, x + dx + (dx if k == l - 1 else 0)] = (*hexc(ramp[min(5, c + (k == l - 1))]), 255)
        img[y + 1, x - 1:x + 2] = (*hexc(ramp[1]), 255)


def grass(v):
    rng = np.random.default_rng(300 + v); base = .40 + (pnoise(5, 22, oct=2) - .5) * .16 + (pnoise(8, 330 + v) - .5) * .75 * WIN
    s = quant(np.clip(base, .18, .62), A_GRASS); tufts(s, rng, 5 + v % 3); return s, rng


def dirt(v): rng = np.random.default_rng(400 + v); s = quant(pnoise(12, 31) * .6 + pnoise(3, 32, oct=2) * .3, A_DIRT); return s, rng


def pave(v):
    """Ubin trotoar besar dan tenang, dengan nat berlumut di beberapa tempat."""
    rng = np.random.default_rng(500 + v); row = yy // 16; u = (xx + (row % 2) * 8) % 32; j = (yy % 16 == 15) | (u % 16 == 15)
    b = _hash_(u // 16, row, 9 + v) * .10 + .50 + (pnoise(5, 41, oct=2) - .5) * .16 + (pnoise(9, 540 + v) - .5) * .30 * WIN
    b = np.where((yy % 16 == 0) | (u % 16 == 0), b + .13, b); s = quant(np.clip(b, 0, .99), A_SIDE); s[j, :3] = hexc("#565b6e")
    k = (pnoise(9, 43 + v) * WIN > .50) & j; s[k, :3] = hexc("#47633f"); return s, rng


def ceramic(v, r=A_TILE, sz=16):
    rng = np.random.default_rng(600 + v); j = (xx % sz == sz - 1) | (yy % sz == sz - 1); b = _hash_(xx // sz, yy // sz, 5 + v) * .10 + .62 + (pnoise(14, 51) - .5) * .3
    b = np.where((xx % sz == 0) | (yy % sz == 0), b + .12, b); s = quant(np.clip(b, 0, .99), r); s[j, :3] = pal(r)[1]; return s, rng


def woodf(v):
    rng = np.random.default_rng(700 + v); row = yy // 8; off = np.array([0, 13, 22, 7])[row]; u = (xx + off) % 32; g = _hash_(0 * xx + (v * 7), row, 6) * .2 + .45 + (_hash_(u // 6, yy, 8) - .5) * .22
    s = quant(np.clip(g, 0, .99), A_WOOD); s[(yy % 8 == 7) | ((u == 31) & (yy % 8 < 7)), :3] = hexc(A_WOOD[0]); s[(yy % 8 == 0), :3] = s[(yy % 8 == 0), :3] * .6 + hexc(A_WOOD[4]) * .4; return s, rng


def concf(v): rng = np.random.default_rng(800 + v); s = quant(pnoise(14, 61) * .6 + pnoise(4, 62, oct=2) * .28, A_CONC); return s, rng


def corners(i): return [(i >> k) & 1 for k in range(4)]


def field(i, amp, seed, sharp=False):
    """Bidang 0..1 dari empat sudut; tepi tile hanya bergantung pada sudutnya sehingga selalu menyambung."""
    tl, tr, bl_, br = corners(i); fx, fy = (xx + .5) / N, (yy + .5) / N
    if sharp: return np.where(yy < 16, np.where(xx < 16, tl, tr), np.where(xx < 16, bl_, br)).astype(float)
    sx, sy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy); f = (tl * (1 - sx) + tr * sx) * (1 - sy) + (bl_ * (1 - sx) + br * sx) * sy
    return f + (pnoise(7, seed) - .5) * amp


def side_dual(i):
    """Trotoar dengan kerb: tinggi 5 px pada sisi selatan."""
    f = field(i, 0, 0, True) > .5; s, _ = pave(0); o = np.zeros((N, N, 4), np.float32); o[f] = s[f]
    if i in (0, 15): return o
    pad = np.pad(f, 6, mode="edge"); g = lambda dy, dx: pad[6 + dy:6 + dy + N, 6 + dx:6 + dx + N]
    edge = f & ~(g(0, 1) & g(0, -1) & g(1, 0) & g(-1, 0) & g(0, 2) & g(0, -2) & g(2, 0) & g(-2, 0) & g(1, 1) & g(-1, -1) & g(1, -1) & g(-1, 1)); o[edge, :3] = hexc("#b5b7ae")
    inner = f & ~edge & ~(g(0, 3) & g(0, -3) & g(3, 0) & g(-3, 0)); o[inner, :3] = hexc("#5f6476")
    for k in range(1, 5): m = ~f & g(-k, 0); o[m & (o[..., 3] == 0)] = (*hexc("#7d8289" if k < 3 else "#565b6d"), 255)
    m = ~f & g(-5, 0) & (o[..., 3] == 0); o[m] = (20, 20, 36, 150); m = ~f & g(0, -1) & (o[..., 3] == 0); o[m] = (20, 20, 36, 120); m = ~f & g(0, -2) & (o[..., 3] == 0); o[m] = (20, 20, 36, 70)
    # garis kerb kuning-hitam pudar
    k = edge & (_hash_((xx + yy) // 8, xx * 0, 4) > .62); o[k, :3] = o[k, :3] * .6 + hexc("#d8b04a") * .4
    return o


def soft_dual(i, tex, amp, seed, ramp, v=0, lip=True):
    f = field(i, amp, seed); m = f > .5; o = np.zeros((N, N, 4), np.float32); o[m] = tex[m]
    if i == 15: return o
    if i == 0: return o * 0
    e = m & (f < .56); o[e, :3] = pal(ramp)[1]
    if lip:
        e2 = m & (f >= .56) & (f < .62); o[e2, :3] = pal(ramp)[4]
        rng = np.random.default_rng(i * 7 + v)
        ys, xs = np.nonzero(m & (f < .58) & (yy > 4) & (yy < 30) & (xx > 1) & (xx < 30))
        for k in rng.permutation(len(ys))[:7]:
            for q in range(rng.integers(2, 4)): o[ys[k] - 1 + q - 1, xs[k]] = (*hexc(ramp[4 if q == 0 else 3]), 255)
    sh = ~m & (f > .455); o[sh] = (18, 22, 34, 80); return o


def wall_set(ramp, trim, base, seed, brick=False, tile=False):
    """Muka dinding interior setinggi dua tile: atas dan bawah, 3 variasi."""
    out = []
    for v in range(3):
        W, H = N, N * 2; y, x = np.mgrid[0:H, 0:W]; b = .60 + (pnoise(20, seed, W, H) - .5) * .12; r = pal(ramp)
        if brick: row = y // 6; u = (x + (row % 2) * 6) % 32; j = (y % 6 == 5) | (u % 12 == 11); b = b + (_hash_(u // 12, row, seed + v) - .5) * .2; b = np.where(j, .12, b)
        if tile: j = (x % 8 == 7) | (y % 8 == 7); b = np.where(j, b - .22, b)
        st = pnoise(9, seed + 5 + v, W, H); b = np.where((st > .66) & (y > 6), b - .14, b); b = np.where(y < 5, .16, b); b = np.where((y >= 5) & (y < 8), b - .22, b)
        o = np.zeros((H, W, 4), np.float32); o[..., :3] = r[np.clip((b * len(r)).astype(int), 0, len(r) - 1)]; o[..., 3] = 255
        k = y >= H - 9; o[k, :3] = hexc(base); o[y == H - 9, :3] = hexc(trim); o[y == H - 1, :3] = hexc("#171826"); o[y == H - 2, :3] = hexc(base) * .7; o[y == 0, :3] = hexc("#0e0f1a")
        out.append(o)
    return out


def panel_set():
    """Dinding laboratorium HELIX: panel putih, garis sian, dan retak akar."""
    out = []
    for v in range(3):
        W, H_ = N, N * 2; y, x = np.mgrid[0:H_, 0:W]; r = pal(["#3f4a5e", "#7c8a99", "#b7c3c6", "#dfe6de", "#f8faee"]); b = .74 + (pnoise(22, 171 + v, W, H_) - .5) * .12; j = (x % 32 == 31) | (y == 24); b = np.where(j, .28, b); b = np.where((x % 32 == 0) | (y == 25), b + .16, b); b = np.where(y < 5, .16, b); b = np.where((y >= 5) & (y < 9), b - .24, b)
        o = np.zeros((H_, W, 4), np.float32); o[..., :3] = r[np.clip((b * len(r)).astype(int), 0, len(r) - 1)]; o[..., 3] = 255; o[34:36, :, :3] = hexc("#36c5c9"); o[36, :, :3] = hexc("#1c7f8f"); k = y >= H_ - 9; o[k, :3] = hexc("#3a4458"); o[y == H_ - 9, :3] = hexc("#8794a4"); o[y == H_ - 1, :3] = hexc("#171826"); o[y == H_ - 2, :3] = hexc("#282f40"); o[y == 0, :3] = hexc("#0e0f1a")
        if v == 2: crack(o, np.random.default_rng(6), "#5a4138", 3, 34, "#7d5f49")
        out.append(o)
    return out


def labf(v):
    """Lantai laboratorium: pelat besar mengilap dengan garis lampu."""
    rng = np.random.default_rng(900 + v); j = (xx == 31) | (yy == 31); b = .60 + (pnoise(16, 71) - .5) * .22 + np.where((xx + yy) % 32 < 3, .10, 0); b = np.where((xx == 0) | (yy == 0), b + .14, b); s = quant(np.clip(b, 0, .99), ["#2c3448", "#3f4a60", "#566479", "#6f8092", "#93a5ae"]); s[j, :3] = hexc("#242b3d")
    for a, c in ((2, 2), (29, 2), (2, 29), (29, 29)): s[c, a, :3] = hexc("#93a5ae")
    if v == 3: crack(s, rng, "#20283a", 2, 24)
    return s, rng


def mossf(v):
    """Lantai semen yang ditelan lumut."""
    s, rng = concf(v); m = pnoise(10, 190 + v) * .7 + WIN * .3 > .56; s[m, :3] = quant(pnoise(5, 23, oct=2) * .55 + .12, A_GRASS)[m, :3]; tufts(s, rng, 2 + v % 2); return s, rng


def mossd(v):
    """Lumut tebal yang menyambung mulus dengan ubin tetangganya."""
    s, rng = concf(v); m = pnoise(8, 190) * .8 + pnoise(16, 77) * .2 > .36; s[m, :3] = quant(pnoise(5, 23, oct=2) * .6 + .06, A_GRASS)[m, :3]; tufts(s, rng, 3 + v); return s, rng


def ballast(v):
    """Batu bantalan rel."""
    rng = np.random.default_rng(950 + v); s = quant(_hash_(xx // 2 + v * 9, yy // 2, 77) * .55 + pnoise(8, 73) * .4, ["#1e1e2c", "#2b2b3a", "#3b3a48", "#514e58", "#6b6668"]); return s, rng


def water(v):
    """Air tergenang di rel; tembus pandang supaya dasar tetap terbaca."""
    n = pnoise(9, 81, oct=2); o = quant(np.clip(.30 + (n - .5) * .9 + (pnoise(6, 83 + v) - .5) * .5 * WIN, 0, .99), ["#122c3c", "#17394a", "#1f4c5c", "#2f6a74", "#5a9c9a"]); o[..., 3] = 200; k = (np.abs(n - .60) < .018); o[k, :3] = hexc("#8fd0c4"); return o


def top_dual(i):
    """Bagian atas dinding interior (gelap) dengan bibir terang di tepi ruangan."""
    f = field(i, 0, 0, True) > .5; o = np.zeros((N, N, 4), np.float32); o[f] = (*hexc("#12131f"), 255)
    if i in (0, 15): return o
    pad = np.pad(f, 6, mode="edge"); g = lambda dy, dx: pad[6 + dy:6 + dy + N, 6 + dx:6 + dx + N]
    for r_, c in ((4, "#2a2d40"), (3, "#474c62"), (1, "#767d8e")):
        ring = np.zeros_like(f)
        for a in range(-r_, r_ + 1):
            for b in range(-r_, r_ + 1): ring |= ~g(a, b)
        o[f & ring, :3] = hexc(c)
    return o


def build():
    rows = [[] for _ in range(16)]; names = {}
    def put(r, name, img): names[name] = [len(rows[r]), r]; rows[r].append(img)
    for v in range(8): put(0, f"asphalt{v}", asphalt(v)[0])
    for v in range(4): s, g = asphalt(v); crack(s, g, "#262940", 2, 30, "#5a6071"); put(0, f"asphalt_crack{v}", s)
    s, _ = asphalt(0); d = np.hypot(xx - 15.5, (yy - 15.5) * 1.1); s[d < 13, :3] = hexc("#2b2e42"); s[d < 12, :3] = hexc("#5f6577"); k = (d < 10.5) & (((xx // 3) + (yy // 3)) % 2 == 0); s[k, :3] = hexc("#484d61"); s[(d >= 10.5) & (d < 11.4), :3] = hexc("#7d8491"); put(0, "manhole", s)
    s, _ = asphalt(1); s[6:26, 3:29, :3] = hexc("#23263a"); s[7:25, 4:28, :3] = hexc("#5b6072"); s[7:25, 4:28][:, ::3, :3] = hexc("#1d1f30"); put(0, "drain", s)
    s, _ = asphalt(2); s[3:29, 2:30, :3] = s[3:29, 2:30, :3] * .82; put(0, "asphalt_patch", s); put(0, "dirt_full", dirt(0)[0])
    # marka jalan
    def mark(f, seed, col="#c9c8ba"): o = np.zeros((N, N, 4), np.float32); k = f & (pnoise(5, seed, oct=2) < .66); o[k] = (*hexc(col), 235); k2 = f & (pnoise(5, seed, oct=2) >= .52) & k; o[k2, :3] = hexc("#8f939a"); return o
    put(1, "dash_h", mark((abs(yy - 15.5) < 2) & (xx > 3) & (xx < 28), 77)); put(1, "dash_v", mark((abs(xx - 15.5) < 2) & (yy > 3) & (yy < 28), 72)); put(1, "zebra_v", mark((xx % 16 > 3) & (xx % 16 < 13), 73)); put(1, "zebra_h", mark((yy % 16 > 3) & (yy % 16 < 13), 74))
    put(1, "line_h", mark(abs(yy - 15.5) < 1.6, 75, "#c9a24a")); put(1, "line_v", mark(abs(xx - 15.5) < 1.6, 76, "#c9a24a"))
    for v in range(4):  # daun gugur
        o = np.zeros((N, N, 4), np.float32); g = np.random.default_rng(v + 9)
        for _ in range(4 + v * 2): x, y = g.integers(2, 29), g.integers(2, 29); c = g.choice(["#6d8a3c", "#8f8a3a", "#a9763a", "#4f7a3a"]); o[y, x:x + 2] = (*hexc(c), 255); o[y + 1, x] = (*(hexc(c) * .7), 255)
        put(1, f"leaves{v}", o)
    for v in range(3): o = np.zeros((N, N, 4), np.float32); crack(o, np.random.default_rng(v + 50), "#23253a", 2 + v, 30); put(1, f"crack{v}", o)
    for v in range(3): o = np.zeros((N, N, 4), np.float32); tufts(o, np.random.default_rng(v + 60), 2 + v); put(1, f"tuft{v}", o)
    for i in range(16): put(2, f"side_{i}", side_dual(i))
    for v in range(8):
        s, g = pave(v)
        if v in (3, 6): crack(s, g, "#3c4056", 2, 24)
        if v in (4, 7): m = pnoise(10, 88 + v) * WIN > .46; s[m, :3] = quant(pnoise(5, 3) * .7 + .1, A_GRASS[:5])[m, :3]; tufts(s, g, 2)
        put(3, f"pave{v}", s)
    for v in range(4): put(3, f"grass_f{v}", grass(v + 4)[0])
    for v in range(4):
        s, g = grass(v)
        for _ in range(4 + v): x, y = g.integers(3, 28), g.integers(3, 28); c = ["#e8e2cf", "#e7a5b0", "#d9c25a", "#b9a7d8"][v]; s[y, x - 1:x + 2, :3] = hexc(c); s[y - 1:y + 2, x, :3] = hexc(c); s[y, x, :3] = hexc("#d8a83a")
        put(3, f"flower{v}", s)
    for v in range(2):
        for i in range(16): put(4 + v, f"grass{v}_{i}", soft_dual(i, grass(v)[0], .52, 91, A_GRASS, v))
    for i in range(16): put(6, f"dirt_{i}", soft_dual(i, dirt(1)[0], .46, 97, A_DIRT, 0, False))
    for v in range(4): put(7, f"ceramic{v}", ceramic(v)[0])
    for v in range(4): put(7, f"wood{v}", woodf(v)[0])
    for v in range(4): s, g = concf(v); (crack(s, g, "#282b3c", 2, 26) if v % 2 else None); put(7, f"concrete{v}", s)
    for v in range(4):
        s, g = ceramic(v)
        k = pnoise(9, 130 + v) > .60; s[k, :3] = s[k, :3] * .72 + np.array([40, 44, 40]) * .28
        if v > 1: crack(s, g, "#3f4558", 2, 22)
        put(7, f"ceramic_d{v}", s)
    for i in range(16): put(8, f"top_{i}", top_dual(i))
    for n, (nm, o) in enumerate((("wa", wall_set(["#4a4152", "#6a5f69", "#8c807d", "#aa9c8a", "#c5b697"], "#8a6a4a", "#5e4636", 141)), ("wb", wall_set(["#3f5163", "#5a7180", "#7d959b", "#a2b5b0", "#c4d0c2"], "#3b6c8e", "#33587a", 143, tile=True)), ("wc", wall_set(["#33202b", "#5a3338", "#7c463f", "#9a5e4b", "#b67a5b"], "#6e7480", "#474c5f", 145, brick=True)),
                                     ("wd", wall_set(["#23404a", "#3a5f66", "#5f8a88", "#8fb4a6", "#bfd8c0"], "#c9a24a", "#2c4a5a", 151, tile=True)), ("we", panel_set()), ("wf", wall_set(["#24382f", "#38543f", "#557652", "#7d9c6a", "#aabf88"], "#8a6a4a", "#46382f", 157)), ("wg", wall_set(["#40304e", "#5f4668", "#86627f", "#ad8595", "#d2b0ac"], "#d8a24a", "#4a3650", 161)))):
        for v in range(3): put(9 if n < 3 else 14, f"{nm}_u{v}", o[v][:N]); put(10 if n < 3 else 15, f"{nm}_l{v}", o[v][N:])
    put(11, "solid", np.concatenate([np.zeros((N, N, 3)) + (255, 60, 120), np.zeros((N, N, 1)) + 110], -1).astype(np.float32)); put(11, "solid_t", np.where((yy < 16)[..., None], rows[11][0], 0)); put(11, "solid_b", np.where((yy >= 16)[..., None], rows[11][0], 0)); put(11, "solid_l", np.where((xx < 16)[..., None], rows[11][0], 0)); put(11, "solid_r", np.where((xx >= 16)[..., None], rows[11][0], 0))
    for v in range(4): put(12, f"lab{v}", labf(v)[0]); put(12, f"moss{v}", mossf(v)[0]); put(12, f"ballast{v}", ballast(v)[0]); put(12, f"water{v}", water(v))
    for v in range(4): put(13, f"moss{v + 4}", mossd(v)[0])
    s, g = ballast(0); s[(yy % 16 > 3) & (yy % 16 < 11), :3] = quant(pnoise(6, 5) * .5 + .2, A_WOOD[:4])[(yy % 16 > 3) & (yy % 16 < 11), :3]; put(13, "tie_h", np.transpose(s, (1, 0, 2)))
    o = np.zeros((N, N, 4), np.float32); [o.__setitem__((slice(y0, y0 + 4), slice(None)), (*hexc(c), 255)) for y0, c in ((13, "#565b6d"),)]; o[13, :, :3] = hexc("#b5b7ae"); o[14, :, :3] = hexc("#8b9197"); o[16, :, :3] = hexc("#2b2e42"); put(13, "rail_h", o)
    o = np.zeros((N, N, 4), np.float32); o[4:28, :] = (*hexc("#d8b04a"), 255); o[4:28][((xx + yy) % 16 < 8)[4:28], :3] = hexc("#3a3a48"); o[4:6, :, :3] = hexc("#f0d078"); o[26:28, :, :3] = hexc("#7a5a2a"); k = pnoise(6, 99) > .62; o[k & (o[..., 3] > 0), :3] *= .72; put(13, "edge_h", o)
    for v in range(2): put(11, f"void{v}", np.zeros((N, N, 4), np.float32) + (*hexc("#12131f"), 255))
    H = max(k for k in range(16) if rows[k]) + 1; a = np.zeros((H * N, 16 * N, 4), np.uint8)
    for r in range(H):
        for c, t in enumerate(rows[r]): a[r * N:(r + 1) * N, c * N:(c + 1) * N] = np.clip(t, 0, 255).astype(np.uint8)
    return a, names


# ---------------------------------------------------------------- stiker tanah (sprite datar)
def blob(w, h, seed, amp=.55):
    y, x = np.mgrid[0:h, 0:w]; d = np.hypot((x - w / 2 + .5) / (w / 2), (y - h / 2 + .5) / (h / 2)); return 1 - d + (fbm(x * .11, y * .15, 0 * x, seed) - .5) * amp


def decals():
    o = {}
    for k, (w, h) in enumerate(((58, 34), (90, 48), (40, 22))):
        f = blob(w, h, 7 + k); m = f > .22; y, x = np.mgrid[0:h, 0:w]; i = np.zeros((h, w, 4), np.float32); sky = y / h + (fbm(x * .06, y * .3, 0 * x, k) - .5) * .7
        i[m] = np.concatenate([pal(["#2c4256", "#33506480"[:7], "#416778", "#5a8a92", "#86b3ac"])[np.clip((1 - sky[m]) * 4.2, 0, 4).astype(int)], np.full((m.sum(), 1), 215)], 1); e = m & (f < .27); i[e] = (*hexc("#232c42"), 235); o[f"genangan{k + 1}"] = i
    for k, (w, h) in enumerate(((70, 44), (46, 30))):
        f = blob(w, h, 31 + k, .8); m = f > .28; y, x = np.mgrid[0:h, 0:w]; i = np.zeros((h, w, 4), np.float32); i[m] = quant(fbm(x * .2, y * .2, 0 * x, k) * .7 + .1, A_GRASS)[m]; e = m & (f < .34); i[e, :3] = hexc(A_GRASS[1]); o[f"lumut{k + 1}"] = i
    for k, (w, h) in enumerate(((60, 38),)):
        f = blob(w, h, 51, .7); i = np.zeros((h, w, 4), np.float32); m = f > .15; i[m] = (18, 16, 26, 150); m = f > .42; i[m] = (12, 11, 20, 200); o["gosong"] = i
    f = blob(44, 24, 57, .5); i = np.zeros((24, 44, 4), np.float32); i[f > .2] = (24, 22, 36, 150); o["oli"] = i
    y, x = np.mgrid[0:64, 0:96]; i = np.zeros((64, 96, 4), np.float32); i[...] = (*hexc("#7c3440"), 255); i[((x + y) % 12 < 2) | ((x - y) % 12 < 2), :3] = hexc("#8f4549"); b = (x < 5) | (x > 90) | (y < 5) | (y > 58); i[b, :3] = hexc("#c99a5a"); b = (x < 2) | (x > 93) | (y < 2) | (y > 61); i[b, :3] = hexc("#4d2130"); i[fbm(x * .1, y * .1, 0 * x, 4) > .66, :3] *= .75; o["karpet"] = i
    i = np.zeros((20, 34, 4), np.float32); i[2:18, 2:32] = (*hexc("#7a5a3c"), 255); i[3:17, 3:31] = (*hexc("#9a7448"), 255); i[5:15:3, 6:28, :3] = hexc("#7a5a3c"); o["keset"] = i
    for k in range(2):
        g = np.random.default_rng(k + 4); i = np.zeros((26, 38, 4), np.float32)
        for _ in range(5): a, b = g.integers(0, 28), g.integers(0, 18); c = g.choice(["#d8d4c4", "#b9b8b0", "#c9b98f"]); i[b:b + 7, a:a + 9] = (*hexc(c), 255); i[b + 6, a:a + 9, :3] = hexc("#6e7480"); i[b + 2:b + 5:2, a + 1:a + 7, :3] = hexc("#8b9197")
        o[f"kertas{k + 1}"] = i
    # v2: tapak jamur, akar menjalar, lambang HELIX, panah evakuasi, dan darah mesin (oli hijau)
    for k, (w, h) in enumerate(((72, 44), (48, 30))):
        f = blob(w, h, 71 + k, .8); y, x = np.mgrid[0:h, 0:w]; i = np.zeros((h, w, 4), np.float32); m = f > .24; i[m] = np.concatenate([quant(fbm(x * .18, y * .22, 0 * x, k + 3) * .8, ["#2a2233", "#43304a", "#63425a", "#8a5a66"])[m][:, :3], np.full((m.sum(), 1), 225)], 1); g = np.random.default_rng(k)
        for _ in range(16 - 6 * k): a, b = int(g.integers(4, w - 5)), int(g.integers(3, h - 4)); (i.__setitem__((slice(b, b + 2), slice(a, a + 2)), (*hexc(g.choice(["#d9ee6a", "#f4ffb0"])), 255)) if f[b, a] > .3 else None)
        o[f"spora{k + 1}"] = i
    for k in range(2):
        w, h = 86, 52; i = np.zeros((h, w, 4), np.float32); g = np.random.default_rng(80 + k)
        for _ in range(9):
            X, Y = w / 2, h / 2; a = g.uniform(0, 6.283); L = int(g.integers(22, 42))
            for q in range(L):
                a += g.normal(0, .16); X += np.cos(a); Y += np.sin(a) * .62; r_ = 1 + int(2.2 * (1 - q / L)); y0, x0 = int(Y), int(X)
                if 1 <= y0 < h - 4 and 1 <= x0 < w - 4: i[y0:y0 + r_, x0:x0 + r_] = (*hexc("#6b4c39"), 255); i[y0, x0:x0 + r_, :3] = hexc("#96724f"); i[y0 + r_, x0:x0 + r_] = np.where(i[y0 + r_, x0:x0 + r_, 3:4] > 0, i[y0 + r_, x0:x0 + r_], (22, 18, 28, 130))
        o[f"akar{k + 1}"] = i
    y, x = np.mgrid[0:76, 0:120]; d = np.hypot((x - 60) / 58, (y - 38) / 36); i = np.zeros((76, 120, 4), np.float32); i[(d < 1) & (d > .88)] = (*hexc("#36c5c9"), 200); i[(d < .84) & (d > .80)] = (*hexc("#93a5ae"), 170); t = (y - 38) / 36
    for ph in (0, np.pi): z = 60 + np.sin(t * 5.4 + ph) * 26; m = (np.abs(x - z) < 3.4) & (np.abs(t) < .66); i[m] = (*hexc("#86f5e4" if ph else "#e2636a"), 190)
    o["lambang_helix"] = i
    y, x = np.mgrid[0:20, 0:46]; i = np.zeros((20, 46, 4), np.float32); m = ((x < 28) & (np.abs(y - 10) < 3.4)) | ((x >= 26) & (np.abs(y - 10) < (44 - x) * .55)); i[m & (pnoise(5, 3, 46, 20) < .68)] = (*hexc("#d8c86a"), 210); o["panah"] = i
    f = blob(56, 34, 93, .7); i = np.zeros((34, 56, 4), np.float32); i[f > .22] = (34, 58, 42, 190); i[f > .5] = (58, 92, 50, 210); o["getah"] = i
    return {k: np.clip(v, 0, 255).astype(np.uint8) for k, v in o.items()}


if __name__ == "__main__":
    import sys
    a, n = build(); Image.fromarray(a, "RGBA").save(f"{sys.argv[1]}/tiles.png"); b = Image.new("RGBA", (512, a.shape[0]), (69, 74, 95, 255)); b.alpha_composite(Image.fromarray(a, "RGBA")); b.resize((1024, a.shape[0] * 2), 0).save(f"{sys.argv[1]}/tiles_v.png"); print(a.shape, len(n))
    # adegan uji
    g = np.random.default_rng(1); W, H = 20, 12; sc = Image.new("RGBA", (W * 32, H * 32)); at = Image.fromarray(a, "RGBA"); T_ = lambda nm: at.crop((n[nm][0] * 32, n[nm][1] * 32, n[nm][0] * 32 + 32, n[nm][1] * 32 + 32))
    side = np.zeros((H + 1, W + 1), int); side[0:5] = 1; side[9:] = 1; gr = np.zeros_like(side); gr[0:3, 4:12] = 1; gr[10:, 0:9] = 1; gr[2:5, 14:17] = 1; gr[6, 8] = 1; gr[7, 15:18] = 1
    for y in range(H):
        for x in range(W): sc.alpha_composite(T_(f"asphalt{g.integers(8)}" if g.random() > .1 else f"asphalt_crack{g.integers(4)}"), (x * 32, y * 32)); (sc.alpha_composite(T_("dash_h"), (x * 32, y * 32)) if y == 6 and x % 2 else None)
    for nm, l in (("side_", side), ("grass0_", gr)):
        for y in range(H + 1):
            for x in range(W + 1):
                q = lambda a_, b_: l[min(max(a_, 0), H), min(max(b_, 0), W)]; i = q(y - 1, x - 1) + 2 * q(y - 1, x) + 4 * q(y, x - 1) + 8 * q(y, x)
                if not i: continue
                t = T_(nm + str(i)) if i < 15 else T_(f"pave{g.integers(8)}") if nm == "side_" else T_(("grass0_15", "grass_f0", "grass_f1", "flower0", "flower2")[g.integers(5)]); big = Image.new("RGBA", (W * 32 + 64, H * 32 + 64)); big.alpha_composite(t, (x * 32 - 16 + 32, y * 32 - 16 + 32)); sc.alpha_composite(big.crop((32, 32, 32 + W * 32, 32 + H * 32)))
    D = decals(); sc.alpha_composite(Image.fromarray(D["genangan2"], "RGBA"), (300, 200)); sc.alpha_composite(Image.fromarray(D["genangan1"], "RGBA"), (60, 250)); sc.alpha_composite(Image.fromarray(D["karpet"], "RGBA"), (520, 10)); sc.save(f"{sys.argv[1]}/scene.png"); sc.resize((sc.width * 2, sc.height * 2), 0).save(f"{sys.argv[1]}/scene2.png")
