"""Bahan dan potongan bangunan untuk lingkungan kota."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from render import *
import chars, robots, os

FONT = os.path.join(HERE, "..", "..", "assets", "ui", "fonts", "Jersey10-Regular.ttf")
mat("wallA", ["#4b4550", "#6f6670", "#968a86", "#bcae9b", "#dccfb4"], pattern="plaster", moss=.30, noise=.05)
mat("wallB", ["#33475a", "#4b6675", "#6b8a90", "#93aca6", "#bccbb8"], pattern="plaster", moss=.32, noise=.05)
mat("wallC", ["#5a3b42", "#86585a", "#b07d70", "#cfa386", "#e6c6a0"], pattern="plaster", moss=.28, noise=.05)
mat("wallD", ["#3f4a3c", "#5f6c50", "#838f68", "#a9b183", "#ccd0a2"], pattern="plaster", moss=.32, noise=.05)
mat("wallY", ["#5e4632", "#8a6a42", "#b59355", "#d6b970", "#ecd896"], pattern="plaster", moss=.26, noise=.05)
mat("conc", ["#363849", "#52566a", "#757b88", "#9aa09f", "#bfc2b4"], pattern="concrete", moss=.34, noise=.06)
mat("concL", ["#45485a", "#686d7e", "#8f959b", "#b3b6ae", "#d2d2c0"], pattern="concrete", moss=.22, noise=.06)
mat("brick", ["#4a2730", "#71393a", "#974f43", "#b86d52", "#d2916a"], pattern="brick", moss=.26)
mat("rooft", ["#47232e", "#6d3336", "#96493c", "#b9664a", "#d58d62"], pattern="tiles", moss=.38)
mat("roofg", ["#263a44", "#3a545a", "#547470", "#789689", "#a2b8a0"], pattern="corr", moss=.34, rust=.30)
mat("zinc", ["#3a3f52", "#5a6375", "#838f9b", "#aeb9ba", "#d3dad0"], pattern="corr", moss=.22, rust=.36)
mat("shutter", ["#33384a", "#4e586c", "#73808f", "#9aa7ad", "#c0cac4"], pattern="slat", rust=.36, moss=.20)
mat("frame", ["#2a2a38", "#444557", "#65687a", "#8b909c", "#b4b9ba"], rust=.18)
mat("wframe", ["#4f5560", "#7f8a90", "#b2bab4", "#d8dbca", "#f2f0dc"], moss=.14)
mat("win", ["#161a2c", "#1f2b40", "#2e4557", "#46677a", "#7fa7ad"], bias=-.12)
mat("winlit", ["#a8622c", "#e0a040", "#ffd873", "#fff2b8"], emit=True, line="#3a2320")
mat("void", ["#0b0b14", "#10111c", "#171826", "#1e2030", "#262a3c"])
mat("wood", ["#33201f", "#523328", "#7a4f36", "#a27249", "#c69a65"], pattern="wood", moss=.10)
mat("woodL", ["#4a3026", "#744d33", "#a07446", "#c69c60", "#e2c286"], pattern="wood")
mat("plankv", ["#33201f", "#523328", "#7a4f36", "#a27249", "#c69a65"], pattern="plank", moss=.14)
mat("red", ["#4d1623", "#7f232e", "#b63a3a", "#dc5f4e", "#f59377"], rust=.24, moss=.18)
mat("blueC", ["#17264a", "#24406e", "#335c8c", "#4c7ca8", "#7fafc4"]); mat("redC", ["#4d1623", "#7f232e", "#a93539", "#c74e46", "#e27a64"])
mat("blue", ["#17264a", "#24406e", "#38649a", "#5b91bd", "#94c3d8"], rust=.26, moss=.22)
mat("green", ["#163833", "#23584a", "#378062", "#5fa97c", "#9acb9b"], rust=.26, moss=.20)
mat("yellow", ["#5c3a1c", "#94642a", "#cc9636", "#edc04e", "#ffe28c"], rust=.28, moss=.18)
mat("orange", ["#5a2718", "#94421f", "#cf6a2c", "#ee9546", "#ffc67c"], rust=.12)
mat("white", ["#50566a", "#7f8a98", "#b1bcbe", "#d9dfd6", "#f6f6e6"], rust=.24, moss=.18)
mat("whiteC", ["#50566a", "#7f8a98", "#b1bcbe", "#d9dfd6", "#f6f6e6"])
mat("black", ["#101019", "#1b1c29", "#2b2d3d", "#414557", "#5e6475"], moss=.10)
mat("rubber", ["#0e0e16", "#171822", "#232530", "#343745", "#4b4f5e"])
mat("carglass", ["#1a2136", "#273a52", "#3f6072", "#6c979d", "#b0d4c8"], spec=.4)
mat("rusty", ["#2f1b1e", "#532b26", "#80452d", "#aa663c", "#c98f58"], noise=.24, moss=.24)
mat("tarpB", ["#14284a", "#21467a", "#3570aa", "#5d9ccb", "#9fcee0"], pattern="stripe", moss=.16)
mat("tarpR", ["#5a1726", "#8d2831", "#c04440", "#e06c55", "#f8a07c"], pattern="stripe", moss=.16)
mat("cloth1", ["#5b5366", "#8d8494", "#c1b8b8", "#e4dcc9", "#fbf5e0"])
mat("cloth2", ["#2a3a5e", "#40598a", "#5f82b1", "#8badcb", "#bfd6dd"])
mat("cloth3", ["#5e2436", "#8f3a47", "#bd5c59", "#dd8a74", "#f3ba9a"])
mat("mattress", ["#5a5a72", "#8a8ea2", "#b9bdc2", "#dcdccf", "#f5f0dc"])
mat("blanket", ["#1f3f46", "#2f6264", "#478a80", "#72b09a", "#a8d0b0"], noise=.1)
mat("bark", ["#231a22", "#3b2a2b", "#5a4138", "#7d5f49", "#a28663"], pattern="plank", moss=.42)
mat("leafA", ["#14302b", "#1f4b35", "#33703d", "#56974a", "#93c25d"], pattern="leaf", line="#0e1f1f")
mat("leafB", ["#1a3a2a", "#2a5a34", "#46803c", "#74a748", "#b2cf66"], pattern="leaf", line="#10241c")
mat("leafC", ["#3a3a20", "#5e5a28", "#8c8534", "#b9ae4a", "#dfd57c"], pattern="leaf", line="#231f16")
mat("ivy", ["#16332a", "#235034", "#38753c", "#5e9c48", "#98c45c"], line="#10241c")
mat("grassb", ["#1f4a30", "#2f6a36", "#4c8f3e", "#7cb84c", "#b9da70"], line="#14301f", bias=.1)
mat("flowerW", ["#a89cb0", "#d8d0d4", "#fbf6e8", "#ffffff"], bias=.2); mat("flowerP", ["#7a2c5a", "#b84a7c", "#e87fa0", "#ffc0c8"], bias=.2)
mat("banana", ["#1c4a33", "#2f7440", "#53a04a", "#8bc95a", "#c9e985"], line="#123024", bias=.06)
mat("soil", ["#231820", "#3a2829", "#573d34", "#775746", "#967560"], noise=.2)
mat("screenC", ["#123a4c", "#1f7f93", "#5fe0dc", "#d8fff6"], emit=True, line="#0c1d2a")
mat("screenO", ["#5a2a1c", "#c46a2a", "#ffc25a", "#fff0b8"], emit=True, line="#2a1512")
mat("ledG", ["#1f6a3a", "#4fd06a", "#c8ffb0", "#f4ffe0"], emit=True); mat("ledR", ["#7a1a2c", "#e23b45", "#ff8a74", "#ffd8c8"], emit=True)
mat("food1", ["#6a2420", "#b0452c", "#e88a3c", "#ffd36b"]); mat("food2", ["#1f4a5a", "#3a86a0", "#7fc8cc", "#e0fff0"]); mat("food3", ["#4a5a1f", "#7f9a34", "#c0d455", "#f2f7a0"])
mat("cardb", ["#4e3426", "#7a5638", "#a87d50", "#cda26c", "#e6c890"], noise=.06)
mat("tileW", ["#6a7484", "#9aa8ac", "#c8d2cb", "#e6ead8", "#fafaea"], pattern="panel")
mat("water", ["#17384a", "#256073", "#4596a0", "#8fd0c4", "#dcf8e8"], bias=.05)


def B(m, mt, cx, cy, z, w, d, h, part=None, M=None):
    X = T(cx, cy, z) @ S(w, d, h); return m.add(box(), mt, X if M is None else M @ X, part)


def tb(m, mt, pts, r, nv=8, part=None, flat=1.0, M=None):
    r = [r] * len(pts) if np.isscalar(r) else r; return m.add(tube(pts, r, nv, flat), mt, M, part)


def bl(m, mt, x, y, z, a, b=None, c=None, part=None, lo=False, M=None):
    X = T(x, y, z) @ S(a, a if b is None else b, a if c is None else c); return m.add(ball(6, 9) if lo else ball(), mt, X if M is None else M @ X, part)


def ivy(m, rng, x0, x1, z0, z1, y=.6, dens=1.0, mt="ivy", face="front", drop=True):
    """Tanaman rambat pada muka depan: gerombol daun yang menipis ke bawah."""
    n = int((x1 - x0) * abs(z1 - z0) / 26 * dens); off = rng.uniform(0, 99)
    for _ in range(n):
        x = rng.uniform(x0, x1); t = rng.random() ** 1.6 if drop else rng.random(); z = z1 - t * (z1 - z0)
        lim = noise3(x * .09 + off, 0, 0, 7) * 1.25
        if t > lim: continue
        r = rng.uniform(1.5, 2.9); bl(m, mt, x, y + rng.uniform(0, 1.4), z, r, 1.2, r * .85, lo=True)
    for _ in range(int((x1 - x0) / 13 * dens)):
        x = rng.uniform(x0, x1); l = rng.uniform(.2, .75) * (z1 - z0) * noise3(x * .09 + off, 0, 0, 7) * 1.4; tb(m, mt, [(x, y + .6, z1), (x + rng.uniform(-3, 3), y + .9, z1 - l * .6), (x + rng.uniform(-4, 4), y + .6, z1 - l)], .55, 5)


def window(m, rng, x, z, w=18, h=22, y=0, frame="wframe", state=None, bars=False, sill=True, lit=False):
    state = state or rng.choice(["ok", "broken", "ok", "board"], p=[.45, .3, .15, .1])
    B(m, frame, x, y + .4, z - 2, w + 5, 2.2, h + 4); B(m, "void", x, y + 1.0, z, w, 1.6, h)
    if state == "ok" or lit:
        B(m, "winlit" if lit else "win", x, y + 1.4, z, w, 1.4, h); B(m, frame, x, y + 1.9, z, 1.6, 1.4, h); B(m, frame, x, y + 1.9, z + h * .6, w, 1.4, 1.5)
    elif state == "broken":
        for k in range(3):
            a = rng.uniform(-w / 2, w / 2 - 4); s = rng.uniform(4, 8); zz = z if rng.random() < .5 else z + h
            m.add(poly([(x + a, y + 2.0, zz), (x + a + s, y + 2.0, zz), (x + a + s * rng.random(), y + 2.0, zz + (s if zz == z else -s))], (0, 1, .1)), "win")
        B(m, frame, x, y + 1.9, z, 1.6, 1.4, h)
    else:
        for k in range(3): m.add(box(), "wood", T(x, y + 2.2, z + 3 + k * h * .32) @ R("y", rng.uniform(-10, 10)) @ S(w + 6, 1.6, 4.6))
    if bars:
        for k in range(4): B(m, "frame", x - w / 2 + (k + .5) * w / 4, y + 3.0, z, 1.0, 1.0, h)
    if sill: B(m, "concL", x, y + 2.0, z - 4, w + 9, 5, 2.4)


def ac(m, x, z, y=0):
    B(m, "white", x, y + 4, z, 15, 8, 11); m.add(cyl(), "frame", T(x - 2, y + 7.6, z + 5.5) @ R("x", -90) @ S(4.4, 4.4, .8)); m.add(cyl(), "void", T(x - 2, y + 8.0, z + 5.5) @ R("x", -90) @ S(3.4, 3.4, .8)); tb(m, "frame", [(x + 6, y + 1, z), (x + 7, y + 1, z - 14)], .6, 5)


def door(m, x, w=26, h=50, mt="plankv", frame="concL", y=0, open_=False, glass=False):
    B(m, frame, x, y + .8, 0, w + 8, 2.6, h + 5); B(m, "void", x, y + 1.4, 0, w, 2.0, h)
    if not open_:
        if glass:
            for s in (-1, 1): B(m, "carglass", x + s * w / 4, y + 2.0, 2, w / 2 - 2, 1.2, h - 4); B(m, "frame", x + s * w / 4, y + 1.7, 0, w / 2 - .4, 1.4, 3)
            B(m, "frame", x, y + 2.4, 0, 2, 1.4, h); B(m, "wframe", x - 3, y + 3.2, h * .4, 1.2, 1.2, 9); B(m, "wframe", x + 3, y + 3.2, h * .4, 1.2, 1.2, 9)
        else: B(m, mt, x, y + 2.0, 0, w - 2, 1.6, h - 1); bl(m, "gog", x + w * .32, y + 3.4, h * .45, 1.4)
    B(m, "concL", x, y + 5, 0, w + 12, 10, 2.4)


def awning(m, x, z, w, d=16, mt="tarpB", drop=7, y=0):
    m.add(poly([(x - w / 2, y, z), (x + w / 2, y, z), (x + w / 2, y + d, z - drop), (x - w / 2, y + d, z - drop)], (0, .35, 1)), mt)
    m.add(poly([(x - w / 2, y + d, z - drop), (x + w / 2, y + d, z - drop), (x + w / 2, y + d, z - drop - 4), (x - w / 2, y + d, z - drop - 4)], (0, 1, .1)), mt)
    for s in (-1, 1): tb(m, "frame", [(x + s * (w / 2 - 1), y, z - 12), (x + s * (w / 2 - 1), y + d - 1, z - drop - 1)], .6, 5)


def sign(m, x, z, w, h, mt="blue", y=2):
    B(m, "frame", x, y, z - 1.5, w + 3, 2.6, h + 3); B(m, mt, x, y + 1.2, z, w, 2.0, h)


def balcony(m, x, z, w, d=15, y=0, rail="frame"):
    B(m, "conc", x, y + d / 2, z - 4, w, d, 4.5)
    for k in np.arange(-w / 2 + 1, w / 2, 5): tb(m, rail, [(x + k, y + d - 1, z), (x + k, y + d - 1, z + 13)], .55, 5)
    tb(m, rail, [(x - w / 2, y + d - 1, z + 13.4), (x + w / 2, y + d - 1, z + 13.4)], .9, 6)
    for s in (-1, 1): tb(m, rail, [(x + s * (w / 2 - .5), y, z + 13.4), (x + s * (w / 2 - .5), y + d - 1, z + 13.4)], .9, 6)


def flat_roof(m, w, d, h, rng, wall):
    B(m, "conc", 0, -d / 2, h - .5, w + 4, d + 4, 2)
    for a, b, c, e in ((0, 0, w + 6, 4), (0, -d, w + 6, 4), (-w / 2 - 1, -d / 2, 4, d + 4), (w / 2 + 1, -d / 2, 4, d + 4)): B(m, wall, a, b, h, c, e, 8)


def toren(m, x, y, z, mt="orange"):
    for a in (-6, 6):
        for b in (-6, 6): tb(m, "frame", [(x + a, y + b, z), (x + a, y + b, z + 14)], .9, 6)
    m.add(lathe([(0, 0), (9.8, .3), (10, 1), (9.2, 6), (10, 7), (9.2, 12), (10, 13), (9.2, 18), (9.6, 19), (5, 22), (3, 23.4), (0, 23.5)], 18), mt, T(x, y, z + 14))


def bush(m, rng, x, y, z, R_, mt="leafA", h=.8, n=None):
    """Gerombol daun: banyak bola kecil supaya siluetnya bergerigi, bukan bulat sempurna."""
    part = m.new_part(); bl(m, mt, x, y, z + R_ * h * .35, R_ * .82, R_ * .7, R_ * h * .62, part=part, lo=True)
    for _ in range(n or int(8 + R_ * 1.3)):
        a = rng.uniform(0, 6.283); e = rng.uniform(-.1, 1.35); q = R_ * rng.uniform(.62, .86); s = R_ * rng.uniform(.22, .38) + .6
        bl(m, mt, x + np.cos(a) * np.cos(e) * q, y + np.sin(a) * np.cos(e) * q * .85, max(z + s * .5, z + R_ * h * .35 + np.sin(e) * q * h), s, s, s * .85, part=part if rng.random() < .6 else None, lo=True)


def text(img, s, cx, cy, col, size=10, wear=0, seed=0, shadow=None, sx=1):
    """Tulis teks piksel (tanpa anti-alias) dengan sebagian piksel terkelupas."""
    f = ImageFont.truetype(FONT, size); bb = f.getbbox(s); w, h = bb[2] - bb[0], bb[3] - bb[1]
    t = Image.new("1", (w + 2, h + 2)); d = ImageDraw.Draw(t); d.fontmode = "1"; d.text((1 - bb[0], 1 - bb[1]), s, fill=1, font=f)
    a = np.array(t); rng = np.random.default_rng(seed)
    if sx != 1: a = np.repeat(a, sx, 1)
    if wear: yy, xx = np.nonzero(a); k = noise3(xx * .35, yy * .35, 0 * xx, seed) < wear; a[yy[k], xx[k]] = False
    x0, y0 = int(cx - a.shape[1] / 2), int(cy - a.shape[0] / 2)
    for off, c in (((1, 1), shadow), ((0, 0), col)):
        if c is None: continue
        yy, xx = np.nonzero(a); yy = yy + y0 + off[1]; xx = xx + x0 + off[0]; ok = (yy >= 0) & (xx >= 0) & (yy < img.shape[0]) & (xx < img.shape[1]); img[yy[ok], xx[ok], :3] = hexc(c); img[yy[ok], xx[ok], 3] = 255


def shot(m, pad=6, seed=0, shadow=True, texts=(), min_cov=7, inner=1.6, ambient=.30, boost=0.0, cam="prop", max_shadow=40, **kw):
    """Render properti; kembalikan (gambar, jangkar_x, jangkar_y). Jangkar = titik dunia (0,0,0)."""
    v = np.concatenate(m.v); ky, kz, _, _ = camera(cam); x = v[:, 0]; y = v[:, 1] * ky - v[:, 2] * kz
    zt = v[:, 2].max(); ex = min(int(zt * .7), max_shadow) if shadow else 0
    ox = int(np.ceil(-x.min())) + pad; oy = int(np.ceil(-y.min())) + pad; w = ox + int(np.ceil(x.max())) + pad + ex; h = oy + int(np.ceil(max(y.max(), 0))) + pad
    img = render(m, w, h, ox, oy, cam, ground_shadow=shadow, seed=seed, min_cov=min_cov, inner=inner, ambient=ambient, moss_boost=boost, **kw)
    for t in texts: s, tx, ty, tz, col = t[:5]; text(img, s, tx + ox, ty - tz + oy, col, **(t[5] if len(t) > 5 else {}))
    x0, y0, x1, y1 = trim_box(img); return img[y0:y1, x0:x1], ox - x0, oy - y0
