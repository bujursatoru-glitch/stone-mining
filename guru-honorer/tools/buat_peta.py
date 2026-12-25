"""Gambar peta desa (assets/ui/peta.png) dari data dunia yang sama dengan yang dipakai gim, jadi peta selalu cocok dengan isinya."""
import json, math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
H = os.path.dirname(os.path.abspath(__file__)) + '/../'
D = json.load(open(H + 'data/world.json')); META = json.load(open(H + 'assets/env/meta.json')); h = D['h']
X0, Z0 = h['x0'], h['z0']; W, L = (h['nx'] - 1) * h['g'], (h['nz'] - 1) * h['g']; S = 8                    # gambar kerja 8 px/m, hasil 4 px/m
w, l = int(W * S), int(L * S); P = lambda x, z: ((x - X0) * S, (z - Z0) * S); r = np.random.default_rng(4)
sp = np.asarray(Image.open(H + 'assets/env/splat.png').resize((w, l), Image.BICUBIC), np.float32) / 255
n = Image.fromarray((r.random((l // 24, w // 24)) * 255).astype(np.uint8)).resize((w, l), Image.BICUBIC); n = np.asarray(n, np.float32)[..., None] / 255
rumput = np.array([122, 143, 98]) + (n - .5) * 34; laterit = np.array([196, 150, 112]) + (n - .5) * 12; aspal = np.array([205, 200, 188]); semen = np.array([222, 214, 196]); im = rumput
s = lambda a, lo, hi: np.clip((a - lo) / (hi - lo), 0, 1)[..., None]
im = im + (laterit - im) * s(sp[..., 1], .3, .55); im = im + (aspal - im) * s(sp[..., 0], .42, .58); im = im + (semen - im) * s(sp[..., 2], .42, .58)
im = Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
x, z = np.meshgrid(np.arange(w) / S + X0, np.arange(l) / S + Z0)
H_ = np.frombuffer(open(H + 'data/height.bin', 'rb').read(), np.float32).reshape(h['nz'], h['nx']); t = np.asarray(Image.fromarray(H_).resize((w, l), Image.BICUBIC))
air = ((t < -.95) & (x > 70)).astype(np.uint8) * 255; A = Image.fromarray(air).filter(ImageFilter.GaussianBlur(3)); im.paste((108, 142, 148), mask=A)
tepi = Image.fromarray(((np.asarray(A) > 60) & (np.asarray(A) < 200)).astype(np.uint8) * 90); im.paste((236, 232, 210), mask=tepi)
def lapis(gambar, geser, warna, kabur, kuat):
    m = Image.new('L', im.size); gambar(ImageDraw.Draw(m)); m = m.filter(ImageFilter.GaussianBlur(kabur)); m = m.transform(m.size, Image.AFFINE, (1, 0, -geser, 0, 1, -geser)); im.paste(warna, mask=m.point(lambda v: int(v * kuat)))
R = dict(oilpalm=(2.6, (92, 120, 74)), tree_a=(3.0, (78, 108, 70)), tree_b=(2.6, (86, 116, 74)), coconut=(1.9, (116, 138, 82)), banana=(1.3, (128, 150, 84)), meranti=(3.0, (70, 100, 66)), akasia=(2.6, (84, 112, 72)), bambu=(1.8, (124, 146, 84)), nipah=(1.4, (102, 130, 84)), pepaya=(.9, (120, 146, 80)), bush=(.7, (96, 122, 74)))
def pohon(g):
    for k, (rad, c) in R.items():
        for v in D['veg'].get(k, []): px, pz = P(v[0], v[2]); q = rad * v[4] * S; g.ellipse((px - q, pz - q, px + q, pz + q), fill=255)
lapis(pohon, 7, (52, 66, 48), 3, .42)
for k, (rad, c) in R.items():
    for v in D['veg'].get(k, []):
        px, pz = P(v[0], v[2]); q = rad * v[4] * S; e = r.integers(-9, 9); cc = tuple(int(a + e) for a in c); d = ImageDraw.Draw(im); d.ellipse((px - q, pz - q, px + q, pz + q), fill=cc); q2 = q * .62; d.ellipse((px - q2 - q * .16, pz - q2 - q * .16, px + q2 - q * .16, pz + q2 - q * .16), fill=tuple(min(255, a + 14) for a in cc))
def sudut(b, m=0.):
    a = math.radians(b['yaw']); c, q = math.cos(a), math.sin(a); mn, mx = META[b['n']]['min'], META[b['n']]['max']; out = []
    for i, j in ((0, 0), (1, 0), (1, 1), (0, 1)): u = (mx[0] + m if i else mn[0] - m); v = (mx[2] + m if j else mn[2] - m); out.append(P(b['p'][0] + c * u + q * v, b['p'][2] - q * u + c * v))
    return out
B = [b for b in D['b'] if b['n'] not in ('gapura',)]; atap = [b for b in B if b['n'] not in ('dermaga', 'jembatan')]
lapis(lambda g: [g.polygon(sudut(b), fill=255) for b in atap], 9, (40, 44, 36), 4, .55); d = ImageDraw.Draw(im)
for p in D['props']:
    if p['n'] == 'fence': a = math.radians(p['yaw']); c, q = math.cos(a) * 1.5, math.sin(a) * 1.5; d.line([P(p['p'][0] - c, p['p'][2] + q), P(p['p'][0] + c, p['p'][2] - q)], fill=(240, 234, 214), width=4)
for b in B:
    q = sudut(b); sk = b['n'] in ('kelas', 'kantor', 'perpus', 'toilet'); c = (188, 96, 74) if sk else (150, 122, 92) if b['n'] in ('dermaga', 'jembatan') else (92, 138, 112) if b['n'] == 'musholla' else (166, 160, 148) if b['n'] == 'parkir' else (176, 140, 100)
    d.polygon(q, fill=c)
    if b in atap:   # separuh atap yang teduh
        pj = math.dist(q[0], q[1]) >= math.dist(q[1], q[2]); m = lambda a, e: ((a[0] + e[0]) / 2, (a[1] + e[1]) / 2)
        sis = [m(q[0], q[3]), m(q[1], q[2]), q[2], q[3]] if pj else [m(q[0], q[1]), q[1], q[2], m(q[3], q[2])]; d.polygon(sis, fill=tuple(int(a * .84) for a in c))
    d.line(q + [q[0]], fill=tuple(int(a * .62) for a in c), width=3)
im = im.resize((w // 2, l // 2), Image.LANCZOS); im.save(H + 'assets/ui/peta.png', optimize=True); print('peta', im.size, os.path.getsize(H + 'assets/ui/peta.png') // 1024, 'KB')
