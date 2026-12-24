"""Tekstur yang dilukis prosedural: kulit, mata, rambut, atlas pakaian. Semua orisinal untuk game ini."""
import functools
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.interpolate import LinearNDInterpolator, NearestNDInterpolator
from scipy.ndimage import gaussian_filter, map_coordinates, grey_closing
import mh

ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
rng = np.random.default_rng(7)

@functools.lru_cache(64)
def noise(shape, scale, seed=0, wrap=True):
    r = np.random.default_rng(seed); n = r.standard_normal(shape); sg = scale if np.iterable(scale) else (scale, scale)
    n = gaussian_filter(n, sg, mode='wrap' if wrap else 'reflect'); return n / (n.std() + 1e-9)

def save(a, path, mode=None):
    a = np.clip(a, 0, 1); Image.fromarray((a * 255 + .5).astype(np.uint8), mode).save(path, optimize=True)

def normal_map(h, strength, wrap=True):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.stack([-gx, gy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True); return n * .5 + .5

# ---------- kulit ----------
def island(u, v, P=None):
    """indeks pulau UV MakeHuman -> peta ulang atlas kulit (hasil: x,y gambar 0..1)"""
    vi = 1 - v
    hd = np.ones(len(u), bool) if P is None else (np.abs(P[:, 0]) < 1.4) & (P[:, 1] > 5.0)
    head = (u > .636) & (vi > .17) & (vi < .86) & hd; mouth = (u > .75) & (vi >= .86) & (u < .93) & hd; hand = (u > .35) & (u < .80) & (vi > .795) & ~mouth
    feet = (u <= .38) & (vi > .82) & ~hand; sock = (u < .158) & (vi > .355) & (vi < .46); x = .54 + u * .6; y = vi * .6; k = np.zeros(len(u), int)
    def put(m, a, b, i): x[m] = a[m]; y[m] = b[m]; k[m] = i
    put(head, (u - .636) * 1.36, (vi - .172) * 1.46, 1); put(hand, .54 + (u - .35) * 1.06, .535 + (vi - .79) * 1.06, 2); put(feet, .54 + u * 1.1, .775 + (vi - .82) * 1.1, 3)
    put(mouth, .55 + (u - .75) * .15, .975 + (vi - .86) * .15, 4); put(sock, .7 + u * .15, .975 + (vi - .36) * .15, 5); return np.c_[x, y], k

@functools.lru_cache(None)
def body_uv():
    v, vt, F, G = mh.base(); f = [(a, b) for (a, b), n in zip(F, G) if n == 'body']; c = np.array([vt[b].mean(0) for _, b in f]); uv, _ = island(vt[:, 0], vt[:, 1]); _, k = island(c[:, 0], c[:, 1], np.array([v[a].mean(0) for a, _ in f]))
    # pastikan semua sudut satu muka memakai peta pulau yang sama
    out = []
    for (a, b), i in zip(f, k):
        out.append((a, b, i))
    return out, vt

def corner_uv(b, i, vt):
    u, vi = vt[b][:, 0], 1 - vt[b][:, 1]
    if i == 1: r = (u - .636) * 1.36, (vi - .172) * 1.46
    elif i == 2: r = .54 + (u - .35) * 1.06, .535 + (vi - .79) * 1.06
    elif i == 3: r = .54 + u * 1.1, .775 + (vi - .82) * 1.1
    elif i == 4: r = .55 + (u - .75) * .15, .975 + (vi - .86) * .15
    elif i == 5: r = .7 + u * .15, .975 + (vi - .36) * .15
    else: r = .54 + u * .6, vi * .6
    return np.stack(r, 1)

def hairline(p):
    """jarak bertanda ke garis rambut pada koordinat mesh dasar (dm). >0 = kulit kepala berambut"""
    a = np.arctan2(np.abs(p[:, 0]), p[:, 2] - .35); return p[:, 1] - np.interp(a, [0, .35, .62, .85, 1.08, 1.28, 1.45, 1.62, 1.95, 2.4, 3.15], [8.02, 8.02, 8.03, 7.86, 7.62, 7.30, 7.52, 7.56, 7.10, 6.86, 6.78])

@functools.lru_cache(None)
def maps(N=1024):
    f, vt = body_uv(); base = mh.base()[0]; yy, xx = np.mgrid[0:N, 0:N]; g = np.c_[(xx.ravel() + .5) / N, (yy.ravel() + .5) / N]; P = np.zeros((N * N, 3)); lip = np.zeros(N * N); isl = np.zeros(N * N, int); L = np.zeros(len(base))
    for t in ('mouth/mouth-lowerlip-volume-incr', 'mouth/mouth-upperlip-volume-incr'):
        i, d = mh.target(t); m = np.linalg.norm(d, axis=1); L[i] = np.maximum(L[i], m / m.max())
    reg = {1: (0, .54, 0, 1.01), 0: (.54, 1, 0, .53), 2: (.54, 1, .53, .77), 3: (.54, 1, .77, .974), 4: (.54, .69, .974, 1), 5: (.69, 1, .974, 1)}
    for k, (x0, x1, y0, y1) in reg.items():
        pts, val = [], []
        for a, b, i in f:
            if i == k: pts.append(corner_uv(b, i, vt)); val.append(np.c_[base[a], L[a]])
        pts, ii = np.unique(np.concatenate(pts).round(6), axis=0, return_index=True); val = np.concatenate(val)[ii]; m = (g[:, 0] >= x0) & (g[:, 0] < x1) & (g[:, 1] >= y0) & (g[:, 1] < y1)
        r = LinearNDInterpolator(pts, val)(g[m]); bad = np.isnan(r[:, 0]); r[bad] = NearestNDInterpolator(pts, val)(g[m][bad]); P[m] = r[:, :3]; lip[m] = r[:, 3]; isl[m] = k
    return P.reshape(N, N, 3), lip.reshape(N, N), isl.reshape(N, N)

def brows(thick=1., arch=.0, dark=1., seed=1, S=480):
    """alis dilukis per helai pada proyeksi depan; x -1..1 dm, y 7.2..8.2"""
    im = Image.new('L', (2 * S, S), 0); d = ImageDraw.Draw(im); r = np.random.default_rng(seed)
    for sg in (1, -1):
        for k in range(int(420 * thick)):
            t = r.random() ** .85; x = np.interp(t, [0, .5, 1], [.115, .33, .535]); y = np.interp(t, [0, .25, .62, 1], [7.452, 7.487, 7.512 + arch, 7.440 + arch * .4]) + r.uniform(-1, 1) * .030 * thick * np.interp(t, [0, .15, .4, 1], [.8, 1.1, 1.0, .25])
            an = np.interp(t, [0, .15, .5, 1], [1.0, .55, .12, -.50]) + r.normal(0, .14); ln = r.uniform(.035, .060); x2, y2 = x + np.cos(an) * ln, y + np.sin(an) * ln
            q = lambda X, Y: ((1 + sg * X) * S, (8.2 - Y) * S); d.line([q(x, y), q(x2, y2)], fill=int(r.uniform(120, 215)), width=2)
    a = np.asarray(im, float) / 255; return np.clip(gaussian_filter(a, .8) * .9 + gaussian_filter(a, 4) * .55, 0, 1) * dark

def front(img, P, S=480):
    x = (P[..., 0] + 1) * S; y = (8.2 - P[..., 1]) * S; o = map_coordinates(img, [y, x], order=1, cval=0); return o * (P[..., 2] > .75)

def skin(path, tone=(172, 120, 88), male=True, age=.2, brow=1., beard=0., lip=(158, 86, 78), mole=0, seed=1, hair=True, N=1024, haircol=(26, 21, 20)):
    P, lipm, isl = maps(N); x, y, z = P[..., 0], P[..., 1], P[..., 2]; ax = np.abs(x); base = np.array(tone) / 255.; head = isl == 1; c = np.ones((N, N, 3)) * base
    n1 = noise((N, N), 40 * N / 1024, seed); n2 = noise((N, N), 9 * N / 1024, seed + 1); n3 = noise((N, N), 1.3 * N / 1024, seed + 2)
    c *= (1 + .018 * n1 + .012 * n2 + .016 * n3)[..., None]; red = np.array([1.07, .93, .90]); dark = np.array([.80, .74, .72])
    def mix(m, k): nonlocal c; c = c * (1 + (k - 1) * np.clip(m, 0, 1)[..., None])
    g = lambda cx, cy, sx, sy: np.exp(-((ax - cx) / sx) ** 2 - ((y - cy) / sy) ** 2) * (z > .6) * head
    mix(g(.45, 6.95, .22, .20) * .9, red); mix(g(0, 6.93, .16, .13), red); mix(head * ss(.72, .85, ax) * (y > 6.7) * (y < 7.6), np.array([1.05, .90, .87]))   # pipi, hidung, telinga
    mix(g(.32, 7.17, .24, .085) * (.45 + .5 * age), dark); mix(g(.31, 7.36, .24, .09) * .55, dark); mix(g(.13, 7.27, .06, .12) * .5, dark)  # sekitar mata
    mix(g(.33, 7.60, .30, .10) * .3 + g(0, 7.8, .35, .2) * .35, np.array([1.05, 1.05, 1.04])); mix(g(0, 7.2, .045, .3) * .5, np.array([1.07, 1.06, 1.05]))  # dahi, batang hidung terang
    if age > .4:
        w = np.zeros((N, N))
        for k, yy in enumerate((7.78, 7.88, 7.98)): w += np.exp(-((y - yy - .02 * np.cos(ax * 5 + k) - .006 * n2) / .009) ** 2) * (ax < .42)
        nl = np.exp(-((ax - (.20 + (6.98 - y) * .45)) / .016) ** 2) * (y < 7.0) * (y > 6.62); cr = sum(np.exp(-((y - 7.27 - (ax - .5) * s) / .008) ** 2) for s in (-.5, 0, .5)) * (ax > .53) * (ax < .68)
        mix(gaussian_filter((w + nl * 1.5 + cr) * (z > .5) * head, .8) * (age - .3) * 1.1, np.array([.70, .62, .60]))
    L = ss(.30, .62, lipm) * head * (z > .9); q = int(16 * N / 512); cl = grey_closing(L, size=(3, q | 1)) * (ax < .26) * (y > 6.4) * (y < 6.9); seam = np.clip(cl - L, 0, 1) * head; L = np.maximum(L, cl); st = noise((N, N), (6 * N / 1024, .8 * N / 1024), seed + 5); lc = np.array(lip) / 255. * (1 + .035 * st + .10 * ss(6.66, 6.60, y) - .10 * np.exp(-((y - 6.665) / .012) ** 2))[..., None]; c = c * (1 - .82 * L[..., None]) + lc * .82 * L[..., None]; c *= (1 - .45 * gaussian_filter(seam, 1.0))[..., None]
    if male or beard:
        bz = np.exp(-((ax) / .42) ** 4 - ((y - 6.48) / .33) ** 4) * (1 - L) * (z > .5) * head * ss(.02, .10, np.hypot(x * .7, y - 6.62)); st = np.clip(.6 + .4 * noise((N, N), .8, seed + 9), 0, 1); mus = np.exp(-(ax / .27) ** 4 - ((y - 6.79) / .055) ** 2) * (z > .9) * head; c *= (1 - (.07 + beard * .35) * bz * st)[..., None]; k = np.clip(mus * beard * 1.3 * st, 0, .85)[..., None]; c = c * (1 - k) + np.array(haircol) / 255. * k
    b = np.clip(front(brows(brow, .0 if male else .02, .95, seed), P), 0, 1) * head; b = b[..., None] * .93; c = c * (1 - b) + np.array(haircol) / 255. * b
    if hair:
        h = hairline(P.reshape(-1, 3)).reshape(N, N) + .025 * noise((N, N), 2.2, seed + 3); m = (ss(-.05, .10, h) * head)[..., None] * .92; c = c * (1 - m) + np.array(haircol) / 255. * (.9 + .1 * n3[..., None]) * m
    if mole:
        r = np.random.default_rng(mole); mx, my = r.uniform(-.4, .4), r.uniform(6.5, 7.0); c *= (1 - .5 * np.exp(-((x - mx) ** 2 + (y - my) ** 2) / .010 ** 2) * (z > .7) * head)[..., None]
    c[isl == 4] = np.array([.34, .12, .11]) ; hx = isl == 2
    save(c, path); return c

def skin_normal(path, N=512):
    P, lipm, isl = maps(N); h = noise((N, N), 1.1, 3) * .5 + noise((N, N), 2.4, 4) * .5; save(normal_map(h, .055), path)

def eye(path, iris=(62, 38, 24), N=256):
    y, x = np.mgrid[0:N, 0:N]; x = (x + .5) / N * 2 - 1; y = (y + .5) / N * 2 - 1; r = np.hypot(x, y); a = np.arctan2(y, x); R = .335; r2 = np.random.default_rng(2)
    sc = np.array([.90, .875, .85]) - ss(.35, 1.0, r)[..., None] * np.array([.10, .22, .24]); st = sum(np.sin(a * k + r2.uniform(0, 6)) * r2.uniform(.3, 1) for k in (17, 23, 31, 43, 57)) / 3; ir = np.array(iris) / 255. * (1 + .35 * st[..., None] * ss(.1, .3, r)[..., None]) * (1.25 - .5 * ss(R * .6, R, r)[..., None]) + np.array([.10, .055, .02]) * np.exp(-((r - .17) / .05) ** 2)[..., None]
    m = ss(R + .02, R - .02, r)[..., None]; c = sc * (1 - m) + ir * m; c *= (1 - .55 * np.exp(-((r - R) / .035) ** 2))[..., None]; p = ss(.145, .115, r)[..., None]; c = c * (1 - p) + .012 * p; c *= (1 - .30 * ss(.1, -.9, y) * 1)[..., None]
    for (hx, hy, s, k) in ((-.12, -.14, .055, .95), (.13, .12, .03, .35)): c += np.exp(-((x - hx) ** 2 + (y - hy) ** 2) / s ** 2)[..., None] * k
    save(c, path)

def hair(path, N=512):
    """kiri: topi rambut rapat dengan tepi berantakan; kanan: 4 strip helai meruncing"""
    im = np.zeros((N, N, 4)); r = np.random.default_rng(5); H = N // 2; x = np.arange(H); y = np.arange(N)[:, None] / N
    s = noise((N, H), (60, .9), 1); s2 = noise((N, H), (90, 3), 2); lum = .60 + .16 * s + .10 * s2; edge = .05 + .10 * r.random(H); edge = gaussian_filter(edge, .7, mode='wrap'); al = ss(-.02, .03, (1 - y) - edge[None]); im[:, :H, :3] = lum[..., None]; im[:, :H, 3] = al
    W = H // 4
    for k in range(4):
        a = np.zeros((N, W)); l = np.zeros((N, W))
        for i in range(40):
            x0 = r.uniform(.10, .90); x1 = .5 + (x0 - .5) * r.uniform(.35, 1.05); ln = r.uniform(.62, 1.); w = r.uniform(.030, .062); br = r.uniform(.42, .92); t = y[:, 0]; cx = x0 + (x1 - x0) * (t / ln) ** 1.6 + .03 * np.sin(t * 5 + i); ww = w * np.clip(1 - (t / ln) ** 3, 0, 1); d = np.abs((np.arange(W) + .5) / W - cx[:, None]); m = np.clip((ww[:, None] - d) * W * .55, 0, 1) * (t[:, None] < ln)
            l = l * (1 - m) + br * m; a = np.maximum(a, m)
        a *= ss(0, .03, y) ; im[:, H + k * W:H + (k + 1) * W, :3] = np.where(a > .01, l, .5)[..., None]; im[:, H + k * W:H + (k + 1) * W, 3] = a
    save(im, path)

# ---------- pakaian ----------
FONT = None
def px(u, v, N): return int(u * N), int(v * N)

@functools.lru_cache(None)
def folds(N=1024):
    h = np.zeros((N, N)); yy, xx = np.mgrid[0:N, 0:N] / N
    for i in range(2):
        h += noise((N, N), (26, 9), 11 + i) * .5
    w = noise((N, N), 30, 21) * .02; r = noise((N, N), (7, 34), 23) * .55 + noise((N, N), (34, 8), 24) * .5
    lx = (xx % .5) / .5; arm = ss(.30, .20, np.minimum(lx, 1 - lx)) * (yy < .5); waist = ss(.33, .44, yy) * (yy < .5); h = .35 * h + r * (.35 + .9 * arm + .9 * waist)
    p = (yy > .5) & (yy < .86); leg = noise((N, N), (40, 7), 31); knee = np.exp(-((yy - .69) / .035) ** 2) * noise((N, N), (4, 22), 32); h = np.where(p, .45 * leg + .9 * knee, h); h = np.where(yy >= .86, 0, h); return gaussian_filter(h, 1.6)

def cloth_normal(path, N=1024):
    h = folds(N); weave = (np.sin(np.arange(N) * 2 * np.pi / 3.2)[None] + np.sin(np.arange(N) * 2 * np.pi / 3.2)[:, None]) * .03; save(normal_map(h + weave * (np.mgrid[0:N, 0:N][0] / N < .86), .42), path)

def batik(w, h, bg, a, b, seed=1, cell=64):
    """motif orisinal terinspirasi sulur dan perisai Kalimantan; bukan salinan motif suku mana pun"""
    S = 3; im = Image.new('RGB', (cell * S, cell * S), bg); d = ImageDraw.Draw(im); C = cell * S; k = C / 84.
    def sul(cx, cy, r, rot, col, wd):
        pts = []
        for t in np.linspace(0, 1, 44): an = rot + t * 5.2; q = r * (1 - t * .86); pts.append((cx + np.cos(an) * q, cy + np.sin(an) * q))
        for ox in (-C, 0, C):
            for oy in (-C, 0, C): d.line([(x + ox, y + oy) for x, y in pts], fill=col, width=int(wd), joint='curve')
    def dia(cx, cy, r, col, out=None):
        for ox in (-C, 0, C):
            for oy in (-C, 0, C): d.polygon([(cx + ox, cy - r * 1.35 + oy), (cx + r + ox, cy + oy), (cx + ox, cy + r * 1.35 + oy), (cx - r + ox, cy + oy)], fill=col, outline=out, width=int(1.5 * k))
    for (cx, cy) in ((C / 2, C / 2), (0, 0)):
        dia(cx, cy, 15 * k, a, b); dia(cx, cy, 8 * k, bg); dia(cx, cy, 4 * k, b)
        for i, rot in enumerate((0, np.pi / 2, np.pi, 3 * np.pi / 2)): dx, dy = np.cos(rot + .785) * 25 * k, np.sin(rot + .785) * 25 * k; sul(cx + dx, cy + dy, 13 * k, rot, a if i % 2 else b, 3.2 * k)
    r = np.random.default_rng(seed)
    for _ in range(26): x, y = r.random(2) * C; d.ellipse([x - k, y - k, x + k, y + k], fill=b)
    im = im.resize((cell, cell), Image.LANCZOS); out = Image.new('RGB', (w, h))
    for i in range(0, w, cell):
        for j in range(0, h, cell): out.paste(im, (i, j))
    return out

def outfit(path, shirt, bottom, sw, kind='', N=1024, font=None, seed=1, pattern=None):
    """shirt/bottom: warna RGB; sw: dict petak warna; kind: penanda detail"""
    im = Image.new('RGB', (N, N), shirt); d = ImageDraw.Draw(im); H = N // 2
    if pattern: im.paste(batik(N, H, *pattern), (0, 0))
    d.rectangle([0, H, N, int(.86 * N)], fill=bottom)
    from garment import SW
    for n, i in SW.items(): d.rectangle([int(i * N / 12), int(.86 * N), int((i + 1) * N / 12), N], fill=sw.get(n, (40, 40, 44)))
    sx = lambda u: int((.25 + .245 * u) * N); vy = lambda v: int(.5 * (1 - v) * N); S = .5  # u torso: +-.5 = bahu
    lum = lambda c, k: tuple(int(np.clip(q * k, 0, 255)) for q in c); dk = lum(shirt, .80); f = ImageFont.truetype(font, 15) if font else None
    if 'placket' in kind:
        for u in (-.028, .028): d.line([(sx(u), vy(.98)), (sx(u), vy(0))], fill=dk, width=1)
        for v in np.linspace(.90, .08, 7): d.ellipse([sx(0) - 3, vy(v) - 3, sx(0) + 3, vy(v) + 3], fill=lum(shirt, .62) if sum(shirt) > 600 else lum(shirt, 1.35))
    if 'pocket' in kind:
        for u in ((.27,) if 'osis' in kind else (-.27, .27)):
            x, y = sx(u), vy(.70); w, h = 27, 33; d.polygon([(x - w, y - h), (x + w, y - h), (x + w, y + h - 7), (x, y + h), (x - w, y + h - 7)], outline=dk, width=2)
            if 'flap' in kind: d.polygon([(x - w - 1, y - h - 2), (x + w + 1, y - h - 2), (x + w + 1, y - h + 11), (x, y - h + 17), (x - w - 1, y - h + 11)], fill=lum(shirt, .96), outline=dk)
    if 'osis' in kind:  # lencana kuning cokelat generik di saku, bukan lambang resmi
        x, y = sx(.27), vy(.70); d.ellipse([x - 13, y - 15, x + 13, y + 15], fill=(120, 72, 40), outline=(226, 186, 70), width=3); d.polygon([(x, y - 9), (x + 7, y + 7), (x - 7, y + 7)], fill=(226, 186, 70))
    if 'name' in kind:
        x, y = sx(-.27), vy(.80); d.rectangle([x - 27, y - 7, x + 27, y + 7], fill=(24, 24, 28) if 'dark' in kind else (250, 250, 250), outline=(120, 120, 120))
        for k in range(5): d.line([(x - 20 + k * 9, y - 1), (x - 14 + k * 9, y - 1)], fill=(230, 230, 230) if 'dark' in kind else (30, 30, 40), width=4)
    if 'sleeveband' in kind:
        for s in (0, 1): 
            for u in (-1, 1): x = int((.25 + .5 * s + .245 * u * .80) * N); d.line([(x, 0), (x, H)], fill=dk, width=2)
    if 'sport' in kind:
        for s in (0, 1):
            x0 = int(s * N / 2)
            d.polygon([(x0, vy(1)), (x0 + H, vy(1)), (x0 + H, vy(.80)), (x0 + H // 2, vy(.66)), (x0, vy(.80))], fill=(206, 60, 44)); d.line([(x0, vy(.80)), (x0 + H // 2, vy(.66)), (x0 + H, vy(.80))], fill=(245, 245, 245), width=6)
        for s in (0, 1):
            for u in (-.62, .62): x = int((.25 + .5 * s + .245 * u) * N); d.rectangle([x - 5, H, x + 5, int(.86 * N)], fill=(240, 240, 240))
    if 'stripe' in kind:
        for k in range(0, H, 22): d.rectangle([0, k, N, k + 8], fill=lum(shirt, .72))
    if 'flower' in kind:
        r = np.random.default_rng(seed)
        for _ in range(420):
            x, y, q = r.integers(0, N), r.integers(0, int(.86 * N)), r.uniform(5, 10); col = [(236, 214, 190), (214, 120, 104), (242, 236, 224)][r.integers(3)]
            for a in np.linspace(0, 6.28, 6)[:-1]: d.ellipse([x + np.cos(a) * q - q * .6, y + np.sin(a) * q - q * .6, x + np.cos(a) * q + q * .6, y + np.sin(a) * q + q * .6], fill=col)
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(230, 180, 70))
    for s in (0, 1):  # kantong dan jahitan celana / rok
        x = int((.25 + .5 * s) * N); d.line([(x, H), (x, int(.55 * N))], fill=lum(bottom, .75), width=2)
    a = np.asarray(im, float) / 255.; h = folds(N); h = h / (np.abs(h).max() + 1e-9); a = a * (1 + .08 * h + .012 * noise((N, N), 1.0, seed) + .006 * noise((N, N), 70, seed + 1))[..., None]
    save(a, path)
