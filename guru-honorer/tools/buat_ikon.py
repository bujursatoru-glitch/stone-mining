"""Ikon aplikasi asli: matahari pagi di balik buku terbuka, di atas papan tulis. -> assets/icon/"""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, os
O = os.path.dirname(os.path.abspath(__file__)) + '/../assets/icon/'; S = 4; N = 432 * S
def latar():
    r = np.random.default_rng(4); y, x = np.mgrid[0:N, 0:N] / N; d = np.hypot(x - .5, y - .58); a = np.array([24, 58, 49]) * (1 - np.clip(d * 1.1, 0, .8))[..., None] + np.array([10, 24, 21]) * np.clip(d * 1.1, 0, .8)[..., None]
    g = r.normal(size=(N // 8, N)); g = np.asarray(Image.fromarray(((g - g.min()) / np.ptp(g) * 255).astype('u1')).resize((N, N)).filter(ImageFilter.GaussianBlur(6))).astype(float); return Image.fromarray(np.clip(a + (g - g.mean())[..., None] * .10, 0, 255).astype('u1'))
def depan():
    im = Image.new('RGBA', (N, N)); d = ImageDraw.Draw(im); u = N / 432; c = 216 * u; cy = 232 * u
    glow = Image.new('RGBA', (N, N)); ImageDraw.Draw(glow).ellipse([c - 92 * u, cy - 118 * u, c + 92 * u, cy + 66 * u], fill=(232, 170, 58, 150)); im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(22 * u)))
    for k in range(9):
        a = np.pi * (k + .5) / 9; r0, r1 = 82 * u, (104 if k % 2 else 98) * u; o = (c, cy - 24 * u); d.line([o[0] + np.cos(a) * r0, o[1] - np.sin(a) * r0, o[0] + np.cos(a) * r1, o[1] - np.sin(a) * r1], fill=(240, 184, 74, 255), width=int(7 * u))
    d.ellipse([c - 68 * u, cy - 92 * u, c + 68 * u, cy + 44 * u], fill=(236, 174, 60, 255))
    def halaman(s, dy, w, col):
        t = np.linspace(0, 1, 40); X = c + s * t * w * u; top = cy + (dy - 10 * np.sin(np.pi * t ** .8) - 6 * t) * u; bot = top + 78 * u; return list(zip(X, top)) + list(zip(X[::-1], bot[::-1])), col
    for dy, w, col in ((22, 104, (150, 62, 48)), (12, 98, (214, 204, 180)), (4, 96, (247, 240, 222))):
        for s in (-1, 1): p, q = halaman(s, dy, w, col); d.polygon(p, fill=q + (255,))
    d.line([c, cy + 6 * u, c, cy + 82 * u], fill=(170, 156, 128, 255), width=int(5 * u))
    for s in (-1, 1):
        for k, L in enumerate((.82, .7, .78, .46)):
            t = np.linspace(.14, L, 24); X = c + s * t * 96 * u; Y = cy + (4 - 10 * np.sin(np.pi * t ** .8) - 6 * t + 20 + k * 14) * u; d.line(list(zip(X, Y)), fill=(74, 104, 94, 255), width=int(4.4 * u), joint='curve')
    return im
b, f = latar(), depan(); b.resize((432, 432), 1).save(O + 'latar.png'); f.resize((432, 432), 1).save(O + 'depan.png')
m = b.convert('RGBA'); m.alpha_composite(f); k = int(N * .13); m = m.crop((k, k, N - k, N - k)); M = Image.new('L', m.size); ImageDraw.Draw(M).rounded_rectangle([0, 0, *m.size], int(m.size[0] * .2), fill=255); m.putalpha(M); m.resize((192, 192), 1).save(O + 'ikon192.png'); m.resize((512, 512), 1).save(O + 'ikon.png')
mono = Image.new('RGBA', (N, N), (255, 255, 255, 0)); mono.putalpha(f.split()[3].point(lambda v: 255 if v > 200 else 0)); mono.resize((432, 432), 1).save(O + 'mono.png')
