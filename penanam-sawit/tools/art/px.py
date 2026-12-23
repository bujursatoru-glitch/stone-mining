"""Alat gambar pixel: ramp warna, kurva, tekstur, garis tepi. Semua tanpa anti-alias."""
import math
import numpy as np
from PIL import Image, ImageDraw


def rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def ramp(s):
    return [rgb(x) for x in s.split()]


R = {
    'grass': ramp('2f5b36 3f7540 528a47 6ca452 8fbd60'),
    'forest': ramp('1a3a2c 24503a 316645 437c4d 5f9656'),
    'laterit': ramp('7c3f2b 9a5437 b56d47 cb895c dfa878'),
    'soil': ramp('3f2822 553629 6b4632 835a3e 9c7050'),
    'water': ramp('24474c 2f5c5b 3f746a 5b907c 95bd9c'),
    'wood': ramp('2c1f1d 48322a 664737 85624a a88462 c9a97f'),
    'plank': ramp('5a3d2f 7a553e 9a7050 b98d66 d3ac82'),
    'zinc': ramp('3f4e58 586a74 768a93 98abb0 c0cfd0'),
    'rust': ramp('5c3029 7f4532 a35f3f c08154'),
    'tile': ramp('5e2627 82372e a64f39 c66f4b e09668'),
    'green': ramp('173a33 23564a 34735c 53946f 86b98a'),
    'blue': ramp('24395a 35557d 4c77a0 72a0bd a8cbd6'),
    'cream': ramp('8c7a62 b5a384 d8c9a5 efe5c6 fbf6e3'),
    'stone': ramp('3c4245 565e60 757d7c 989f9a bdc2b9'),
    'frond': ramp('14352b 1c4a33 2a6439 41803f 66a047 97c25a'),
    'frondold': ramp('2f3a22 4a4f29 6b6a32 8f863f b5a551 d3c66f'),
    'fruit': ramp('2e1218 5f1a1e 9c2c1f d2512a f08a3c fbc36a'),
    'unripe': ramp('17201f 24322a 35463a 4b5f45 66784f 7f8d5c'),
    'skin': ramp('7a4a38 a5694b c98a63 e2a97c f2c79a'),
    'metal': ramp('3b444f 5a6673 8492a0 b3c0c9 e2eaec'),
}
INK = rgb('16201f')


class Cv:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def px(self, x, y, c, a=255):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.im.putpixel((x, y), (*c[:3], a))

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.im.getpixel((x, y))
        return (0, 0, 0, 0)

    def rect(self, x, y, w, h, c, a=255):
        if w > 0 and h > 0:
            self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=(*c[:3], a))

    def poly(self, pts, c, a=255):
        self.d.polygon([(int(round(x)), int(round(y))) for x, y in pts], fill=(*c[:3], a))

    def ell(self, cx, cy, rx, ry, c, a=255):
        """Elips penuh dengan pusat boleh setengah pixel."""
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                if ((x - cx) / max(rx, .01)) ** 2 + ((y - cy) / max(ry, .01)) ** 2 <= .985:
                    self.px(x, y, c, a)

    def line(self, x0, y0, x1, y1, c, w=1):
        self.d.line([(int(round(x0)), int(round(y0))), (int(round(x1)), int(round(y1)))], fill=(*c[:3], 255), width=w)

    def paste(self, other, x, y):
        im = other.im if isinstance(other, Cv) else other
        self.im.alpha_composite(im, (0, 0)) if (x, y) == (0, 0) and im.size == self.im.size else self._paste(im, x, y)

    def _paste(self, im, x, y):
        layer = Image.new('RGBA', self.im.size, (0, 0, 0, 0))
        layer.paste(im, (int(x), int(y)))
        self.im = Image.alpha_composite(self.im, layer)
        self.d = ImageDraw.Draw(self.im)

    def arr(self):
        return np.array(self.im)

    def setarr(self, a):
        self.im = Image.fromarray(a.astype(np.uint8), 'RGBA')
        self.d = ImageDraw.Draw(self.im)
        return self

    def flip(self):
        c = Cv(self.w, self.h)
        c.im = self.im.transpose(Image.FLIP_LEFT_RIGHT)
        c.d = ImageDraw.Draw(c.im)
        return c


def outline(cv, c=INK, a=255, diag=False, inside=False):
    """Garis tepi 1 px di luar siluet (pixel dengan alpha penuh)."""
    A = cv.arr()
    m = A[..., 3] > 200
    p = np.pad(m, 1)
    n = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    if diag:
        n |= p[:-2, :-2] | p[2:, 2:] | p[:-2, 2:] | p[2:, :-2]
    e = n & ~m
    A[e] = (*c[:3], a)
    return cv.setarr(A)


def soft_outline(cv, k=0.42):
    """Garis tepi berwarna: tepi luar memakai versi gelap dari warna tetangganya."""
    A = cv.arr()
    m = A[..., 3] > 200
    H, W = m.shape
    out = A.copy()
    for y in range(H):
        for x in range(W):
            if m[y, x]:
                continue
            best = None
            for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < W and 0 <= yy < H and m[yy, xx]:
                    best = A[yy, xx, :3]
                    break
            if best is not None:
                c = best * k + np.array(INK) * (1 - k) * .55
                out[y, x] = (*c.astype(int), 255)
    return cv.setarr(out)


def shadow(cv, cx, cy, rx, ry, a=70):
    """Bayangan elips di bawah gambar yang sudah ada."""
    s = Cv(cv.w, cv.h)
    s.ell(cx, cy, rx, ry, rgb('0e1a1c'), a)
    s.im = Image.alpha_composite(s.im, cv.im)
    s.d = ImageDraw.Draw(s.im)
    return s


def recolor(cv, src, dst):
    A = cv.arr()
    out = A.copy()
    for s, d in zip(src, dst):
        m = (A[..., 0] == s[0]) & (A[..., 1] == s[1]) & (A[..., 2] == s[2]) & (A[..., 3] > 0)
        out[m, :3] = d
    return cv.setarr(out)


def vnoise(w, h, cell, seed, wrap=True):
    """Value noise 0..1 yang menyambung di tepi."""
    rs = np.random.RandomState(seed)
    gw, gh = max(1, w // cell), max(1, h // cell)
    g = rs.rand(gh, gw)
    ys, xs = np.mgrid[0:h, 0:w]
    fx, fy = xs / cell, ys / cell
    x0, y0 = np.floor(fx).astype(int), np.floor(fy).astype(int)
    tx, ty = fx - x0, fy - y0
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    a = g[y0 % gh, x0 % gw]
    b = g[y0 % gh, (x0 + 1) % gw]
    c = g[(y0 + 1) % gh, x0 % gw]
    d = g[(y0 + 1) % gh, (x0 + 1) % gw]
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


def lerp(a, b, t):
    return a + (b - a) * t


def mix(c1, c2, t):
    return tuple(int(round(lerp(c1[i], c2[i], t))) for i in range(3))


def sheet(items, path, zoom=3, cols=8, bg='6ca452', pad=6):
    cw = max(i.w for i in items) + pad
    ch = max(i.h for i in items) + pad
    rows = math.ceil(len(items) / cols)
    im = Image.new('RGBA', (cw * min(cols, len(items)) + pad, ch * rows + pad), (*rgb(bg), 255))
    for n, i in enumerate(items):
        x = pad + (n % cols) * cw + (cw - pad - i.w) // 2
        y = pad + (n // cols) * ch + (ch - pad - i.h)
        im.alpha_composite(i.im, (x, y))
    im.resize((im.width * zoom, im.height * zoom), Image.NEAREST).save(path)
