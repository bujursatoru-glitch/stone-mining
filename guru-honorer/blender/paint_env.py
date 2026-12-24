"""Tekstur PBR lingkungan (albedo + normal), semuanya dapat diulang (tileable) dan dibuat prosedural."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy.ndimage import gaussian_filter, map_coordinates, distance_transform_edt
from paint import noise, normal_map, save, ss, batik
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../assets/env')); N = 512
FONT = lambda s, b=True: ImageFont.truetype(os.path.abspath(os.path.join(os.path.dirname(__file__), 'fonts/' + ('Jakarta-Bold.ttf' if b else 'Kalam.ttf'))), s)
yy, xx = np.mgrid[0:N, 0:N] / N
def fbm(sd, base=64, oct=5, asp=(1, 1)): return sum(noise((N, N), (max(.6, base * asp[0] / 2 ** o), max(.6, base * asp[1] / 2 ** o)), sd + o) * .55 ** o for o in range(oct)) / 1.9
def col(c): return np.array(c, float) / 255.
def mixc(a, b, k): return a * (1 - k[..., None]) + b * k[..., None]
def out(n, c, h, st): save(c, f'{OUT}/{n}.png'); save(normal_map(h, st), f'{OUT}/{n}_n.png')

def plaster():
    f = fbm(1); g = fbm(20, 20); s = fbm(40, 90, 4, (2.2, .5)); c = np.ones((N, N, 3)) * col((232, 228, 214)); c = c * (1 + .025 * f + .02 * g)[..., None]; c = mixc(c, col((168, 158, 136)), np.clip(s - .9, 0, 1) * .28); crack = np.abs(fbm(60, 70, 4)); c *= (1 - .22 * (crack < .008))[..., None]; out('plaster', c, .5 * f + .35 * noise((N, N), 1.4, 5) - 2.5 * (crack < .008), .10)
def wood(name, base, dark, planks=5, gap=1., weather=.5, sd=3):
    c = np.zeros((N, N, 3)); h = np.zeros((N, N)); r = np.random.default_rng(sd); W = N // planks
    for i in range(planks):
        x0 = i * N // planks; x1 = (i + 1) * N // planks; w = x1 - x0; g = noise((N, N), (70, 1.6), sd * 10 + i)[:, :w]; g2 = noise((N, N), (110, 6), sd * 20 + i)[:, :w]; k = np.clip(.45 + .20 * g + .22 * g2 + r.uniform(-.18, .18), 0, 1); p = mixc(np.ones((N, w, 3)) * col(base), col(dark), k); gr = np.clip(noise((N, N), (40, 9), sd * 30 + i)[:, :w] - .3, 0, 1) * weather; p = mixc(p, col((150, 145, 136)), gr * .5); hh = .35 * g + .3 * g2
        e = np.minimum(np.arange(w), w - 1 - np.arange(w)); ed = ss(0, 3.5, e)[None]; p = p * (1 - gap * .72 * (1 - ed))[..., None]; hh = hh - 5 * gap * (1 - ed)
        for _ in range(2):
            ky, kx = r.integers(0, N), r.integers(8, max(9, w - 8)); d = np.hypot((np.minimum(np.abs(np.arange(N) - ky), N - np.abs(np.arange(N) - ky)))[:, None] / 2.2, np.arange(w)[None] - kx); p = p * (1 - .5 * np.exp(-(d / 5) ** 2))[..., None]
        c[:, x0:x1] = p; h[:, x0:x1] = hh
    out(name, c, h, .16)
def zinc():
    wv = np.sin(xx * 2 * np.pi * 10); rust = np.clip(fbm(5, 34, 6, (2.6, .45)) - .15, 0, 1) * .5; st = fbm(9, 80, 4, (2.5, .3)); c = np.ones((N, N, 3)) * col((150, 156, 160)) * (1 + .05 * wv + .05 * st)[..., None]; c = mixc(c, col((124, 72, 44)) * (1 + .1 * noise((N, N), 2, 6))[..., None], np.clip(rust * 1.1, 0, .6)); seam = (yy % .5 < .008); c *= (1 - .4 * seam)[..., None]; out('zinc', c, wv * 6 + rust * noise((N, N), 1.5, 8) - seam * 4, .20)
def tile():
    k = 4; u, v = (xx * k) % 1, (yy * k) % 1; g = np.minimum(np.minimum(u, 1 - u), np.minimum(v, 1 - v)); m = ss(.008, .02, g); f = fbm(15); t = np.random.default_rng(4).uniform(-.02, .02, (k, k))[(yy * k).astype(int), (xx * k).astype(int)]; c = mixc(np.ones((N, N, 3)) * col((120, 112, 100)), col((214, 206, 190)) * (1 + .025 * f + t)[..., None], m); c = mixc(c, col((150, 128, 100)), np.clip(fbm(25, 90) - .7, 0, 1) * .35); out('tile', c, m * 6 + .1 * f, .10)
def concrete():
    f = fbm(31, 90); g = noise((N, N), 1.1, 33); c = np.ones((N, N, 3)) * col((158, 154, 145)) * (1 + .055 * f + .035 * g)[..., None]; c = mixc(c, col((106, 108, 92)), np.clip(fbm(41, 50) - .8, 0, 1) * .5); cr = np.abs(fbm(50, 110, 5)) < .010; c *= (1 - .35 * cr)[..., None]; out('concrete', c, .5 * g + .4 * f - 4 * cr, .12)
def asphalt():
    g = noise((N, N), .9, 61); g2 = noise((N, N), 2.2, 62); f = fbm(63, 90); c = np.ones((N, N, 3)) * col((92, 90, 88)) * (1 + .11 * g + .06 * g2 + .06 * f)[..., None]; cr = np.abs(fbm(70, 60, 5)) < .012; c *= (1 - .4 * cr)[..., None]; p = np.clip(fbm(77, 80, 3) - .9, 0, 1); c = mixc(c, col((132, 104, 78)), p * .5); out('asphalt', c, 1.0 * g + .6 * g2 - 4 * cr, .20)
def laterite():
    f = fbm(81, 70); g = noise((N, N), 1.2, 82); peb = np.clip(noise((N, N), 3.2, 83) - 1.1, 0, 1); c = mixc(np.ones((N, N, 3)) * col((164, 104, 68)), col((124, 74, 48)), np.clip(.5 + .35 * f, 0, 1)); c *= (1 + .07 * g)[..., None]; c = mixc(c, col((190, 150, 118)), peb * .6); out('laterite', c, .5 * g + .7 * f + peb * 6, .20)
def grass():
    im = Image.new('RGB', (N, N), (74, 88, 44)); d = ImageDraw.Draw(im); r = np.random.default_rng(9); pal = [(92, 110, 50), (112, 128, 60), (78, 98, 42), (134, 138, 74), (62, 80, 36), (150, 142, 88)]; H = Image.new('L', (N, N), 40); dh = ImageDraw.Draw(H)
    for i in range(9000):
        x, y = r.uniform(0, N, 2); a = r.uniform(0, 6.28); l = r.uniform(6, 17); c = pal[r.integers(6)]; k = r.uniform(.75, 1.15); c = tuple(int(q * k) for q in c); w = 1 if r.random() < .6 else 2
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if -20 < x + ox < N + 20 and -20 < y + oy < N + 20: q = [(x + ox, y + oy), (x + ox + np.cos(a) * l, y + oy + np.sin(a) * l)]; d.line(q, fill=c, width=w); dh.line(q, fill=int(60 + 190 * i / 9000), width=w)
    c = np.asarray(im, float) / 255 * (1 + .09 * fbm(91, 80))[..., None]; c = mixc(c, col((132, 104, 70)), np.clip(fbm(97, 40) - 1.0, 0, 1) * .6); out('grass', c, gaussian_filter(np.asarray(H, float) / 60, .8), .22)
def bark(): f = noise((N, N), (4, 26), 101); g = fbm(102, 30); c = mixc(np.ones((N, N, 3)) * col((118, 98, 78)), col((66, 54, 44)), np.clip(.5 + .3 * f + .2 * g, 0, 1)); out('bark', c, f * 1.4 + g, .22)
def fabric(): w = np.sin(xx * 2 * np.pi * 96) + np.sin(yy * 2 * np.pi * 96); c = np.ones((N, N, 3)) * .93 * (1 + .03 * w + .02 * fbm(111))[..., None]; out('fabric', c, w * .3 + fbm(112, 50) * 1.4, .12)
def lacquer(): f = noise((N, N), (90, 2.2), 121); g = noise((N, N), (120, 9), 122); c = mixc(np.ones((N, N, 3)) * col((170, 118, 72)), col((108, 68, 40)), np.clip(.42 + .16 * f + .22 * g, 0, 1)); sc = np.clip(fbm(125, 30, 3, (.2, 2)) - 1.2, 0, 1); c = mixc(c, col((205, 172, 130)), sc * .5); out('lacquer', c, .25 * f, .10)
def board(): f = fbm(131, 90, 4, (.5, 1.6)); g = noise((N, N), (2, 30), 133); c = np.ones((N, N, 3)) * col((38, 66, 54)) * (1 + .05 * f)[..., None] + np.clip(.022 * g + .035 * f, 0, .1)[..., None]; out('board', c, noise((N, N), 1, 134) * .3, .06)

def leaves():
    """atlas alfa 1024: [pelepah palem | daun pisang] atas, [gugus daun | rumput | pakis | bunga] bawah"""
    M = 1024; S = 2; im = Image.new('RGBA', (M * S, M * S), (74, 92, 40, 0)); d = ImageDraw.Draw(im); r = np.random.default_rng(12); Q = M * S // 2
    def leaf(p, a, l, w, c, vein=True):
        n = 9; t = np.linspace(0, 1, n); ww = w * np.sin(np.pi * t ** .8) ; ca, sa = np.cos(a), np.sin(a); b = .12 * l; L = [(p[0] + ca * l * u - sa * (h + b * u * u), p[1] + sa * l * u + ca * (h + b * u * u)) for u, h in zip(t, ww)]; R = [(p[0] + ca * l * u - sa * (-h + b * u * u), p[1] + sa * l * u + ca * (-h + b * u * u)) for u, h in zip(t, ww)]; d.polygon(L + R[::-1], fill=c)
        if vein: d.line([(p[0] + ca * l * u - sa * b * u * u, p[1] + sa * l * u + ca * b * u * u) for u in t], fill=tuple(min(255, int(q * 1.3)) for q in c[:3]) + (255,), width=max(1, int(w * .12)))
    g = lambda k=1., y=0.: tuple(int(np.clip(q * k * r.uniform(.85, 1.15), 0, 255)) for q in (82 + y * 60, 108 + y * 30, 46)) + (255,)
    # pelepah palem: tulang tegak di tengah, pangkal di bawah
    cx = Q // 2
    for i in range(50):
        t = i / 49; y = Q * (.97 - .93 * t); l = Q * .46 * np.sin(np.pi * (.10 + .84 * t)) ** .7
        for s in (-1, 1): leaf((cx, y), -np.pi / 2 + s * (1.15 - .55 * t + r.normal(0, .05)), l * r.uniform(.85, 1.05), Q * .0125, g(.80 + .35 * t, .2 * (r.random() < .12)))
    d.line([(cx, Q * .99), (cx, Q * .05)], fill=(128, 130, 66, 255), width=int(Q * .016))
    # daun pisang
    ox = Q; pts = [(ox + Q * (.5 + s * .23 * np.sin(np.pi * min(1, t * 1.02)) ** .55), Q * (.98 - .95 * t)) for s, T in ((-1, np.linspace(0, 1, 40)), (1, np.linspace(1, 0, 40))) for t in T]; d.polygon(pts, fill=(98, 128, 48, 255))
    for i in range(90):
        t = i / 90; y = Q * (.96 - .92 * t)
        for s in (-1, 1):
            wd = .23 * np.sin(np.pi * min(1, (t + .02))) ** .55; e = ox + Q * (.5 + s * wd); d.line([(ox + Q * .5, y), (e, y - Q * .28 * wd)], fill=(84, 112, 40, 255) if i % 2 else (112, 142, 58, 255), width=3)
            if r.random() < .13: d.polygon([(e, y - Q * .07), (ox + Q * (.5 + s * .06), y - Q * .012), (e, y - Q * .055)], fill=(0, 0, 0, 0))
    d.line([(ox + Q * .5, Q * .99), (ox + Q * .5, Q * .04)], fill=(168, 176, 98, 255), width=int(Q * .02))
    h = Q // 2
    for i in range(150):  # gugus daun lebar
        a = r.uniform(0, 6.28); q = h * .58 * r.random() ** .75; p = (h + np.cos(a) * q, Q + h + np.sin(a) * q); leaf(p, a + r.normal(0, .7), h * r.uniform(.18, .30), h * r.uniform(.030, .05), g(.55 + .6 * i / 150, .3 * (r.random() < .1)))
    for i in range(130):  # rumput
        x = Q + h * r.uniform(.08, 1.92); a = -np.pi / 2 + r.normal(0, .28); leaf((x, Q * 1.995), a, Q * r.uniform(.45, .92), Q * .007, g(.8 + .5 * r.random(), .5 * (r.random() < .25)), False)
    a = np.asarray(im.resize((M, M), Image.LANCZOS), float) / 255; al = a[..., 3]; idx = distance_transform_edt(al < .5, return_distances=False, return_indices=True); rgb = a[..., :3][idx[0], idx[1]]; save(np.dstack([rgb, np.clip(al * 1.15, 0, 1)]), f'{OUT}/leaves.png')

def signs():
    """papan nama, poster kelas, jam, jadwal. Teks fiktif, tanpa lambang resmi"""
    M = 1024; im = Image.new('RGB', (M, M), (236, 232, 220)); d = ImageDraw.Draw(im); B = lambda s: FONT(s); K = lambda s: FONT(s, False)
    def ctr(x, y, t, f, c): w = d.textlength(t, font=f); d.text((x - w / 2, y), t, font=f, fill=c)
    d.rectangle([0, 0, M, 256], fill=(24, 62, 92)); d.rectangle([14, 14, M - 14, 242], outline=(236, 206, 120), width=5); ctr(512, 30, 'YAYASAN PENDIDIKAN CAHAYA RIMBA', B(34), (236, 206, 120)); ctr(512, 76, 'SMP CAHAYA RIMBA', B(86), (255, 255, 250)); ctr(512, 186, 'Sotek, Kec. Penajam, Kab. Penajam Paser Utara', B(28), (220, 228, 232))
    x, y = 0, 260
    d.rectangle([x, y, 340, y + 250], fill=(250, 248, 240)); d.rectangle([x + 6, y + 6, 334, y + 244], outline=(178, 40, 40), width=5); ctr(170, y + 14, 'PANCASILA', B(30), (178, 40, 40))
    for i, t in enumerate(['1. Ketuhanan Yang Maha Esa.', '2. Kemanusiaan yang adil dan beradab.', '3. Persatuan Indonesia.', '4. Kerakyatan yang dipimpin oleh', '    hikmat kebijaksanaan dalam', '    permusyawaratan/perwakilan.', '5. Keadilan sosial bagi seluruh', '    rakyat Indonesia.']): d.text((22, y + 56 + i * 22), t, font=B(15), fill=(40, 40, 44))
    x = 344; d.rectangle([x, y, x + 336, y + 250], fill=(255, 250, 225)); ctr(x + 168, y + 10, 'JADWAL PIKET VIII-B', B(24), (28, 80, 60))
    for i, (h, n) in enumerate([('Senin', 'Nabila, Rangga'), ('Selasa', 'Sari, Dimas'), ('Rabu', 'Yohanes, Putri'), ('Kamis', 'Fajar, Melati'), ('Jumat', 'Aisyah, Bagas'), ('Sabtu', 'Semua')]): yb = y + 50 + i * 31; d.line([(x + 14, yb + 29), (x + 322, yb + 29)], fill=(170, 160, 130)); d.text((x + 18, yb), h, font=B(18), fill=(60, 50, 40)); d.text((x + 118, yb - 2), n, font=K(21), fill=(30, 50, 120))
    x = 684; d.rectangle([x, y, M, y + 250], fill=(214, 232, 238)); ctr(x + 170, y + 8, 'SIKLUS AIR', B(24), (20, 60, 90)); d.ellipse([x + 20, y + 40, x + 80, y + 100], fill=(248, 200, 70)); d.polygon([(x + 170, y + 190), (x + 250, y + 90), (x + 330, y + 190)], fill=(110, 140, 90)); d.rectangle([x + 8, y + 190, x + 332, y + 240], fill=(70, 130, 170))
    for k in (0, 34, 60): d.ellipse([x + 150 + k, y + 46, x + 210 + k, y + 86], fill=(250, 250, 250))
    for k in range(6): d.line([(x + 170 + k * 14, y + 92), (x + 164 + k * 14, y + 112)], fill=(60, 110, 170), width=3)
    ctr(x + 80, y + 150, 'menguap', K(20), (20, 60, 90)); ctr(x + 170, y + 204, 'mengalir ke sungai', K(20), (240, 250, 255))
    y = 516; d.ellipse([4, y, 252, y + 248], fill=(246, 246, 242), outline=(40, 40, 46), width=12)
    for i in range(12): a = i * np.pi / 6 - np.pi / 2; d.text((128 + np.cos(a) * 92 - 10, y + 124 + np.sin(a) * 92 - 13), str(12 if i == 0 else i), font=B(22), fill=(30, 30, 34))
    x = 256; labs = ['VII-A', 'VIII-B', 'IX-A', 'RUANG GURU', 'TATA USAHA', 'KEPALA SEKOLAH', 'PERPUSTAKAAN', 'LAB. KOMPUTER']
    for i, t in enumerate(labs): x0 = 256 + (i % 2) * 260; y0 = y + (i // 2) * 62; d.rectangle([x0, y0, x0 + 256, y0 + 58], fill=(250, 250, 246)); d.rectangle([x0 + 3, y0 + 3, x0 + 253, y0 + 55], outline=(24, 62, 92), width=3); s = 26 if len(t) < 12 else 20; ctr(x0 + 128, y0 + 28 - s * .62, t, B(s), (24, 62, 92))
    x = 776; d.rectangle([x, y, M, y + 124], fill=(200, 28, 34)); d.rectangle([x, y + 124, M, y + 248], fill=(250, 250, 250))
    y = 768; d.rectangle([0, y, 510, y + 126], fill=(176, 52, 40)); ctr(255, y + 10, 'WARUNG ACIL IMAH', B(44), (255, 240, 200)); ctr(255, y + 70, 'nasi kuning - kopi - pulsa - fotokopi', K(29), (255, 255, 250))
    d.rectangle([514, y, M, y + 126], fill=(28, 92, 70)); ctr(769, y + 12, 'MUSHOLLA AL-IKHLAS', B(38), (250, 246, 226)); ctr(769, y + 68, 'Sotek', B(28), (232, 214, 150))
    y = 898; d.rectangle([0, y, 510, M], fill=(246, 240, 214)); ctr(255, y + 12, 'BENSIN ECERAN', B(40), (180, 40, 30)); ctr(255, y + 64, 'Rp12.000 / botol', B(34), (40, 40, 44))
    d.rectangle([514, y, M, M], fill=(228, 236, 238)); ctr(769, y + 10, 'Belajar bukan untuk', K(34), (30, 70, 90)); ctr(769, y + 50, 'jadi yang paling pintar,', K(34), (30, 70, 90)); ctr(769, y + 88, 'tapi supaya tidak mudah menyerah.', K(28), (150, 50, 40))
    im.save(f'{OUT}/signs.png', optimize=True)

def water():
    h = sum(noise((N, N), s, 200 + i) * s for i, s in enumerate((22, 11, 5.5, 2.8))); save(normal_map(h, .035), f'{OUT}/water_n.png')
JOBS = dict(plaster=plaster, ulin=lambda: wood('ulin', (128, 100, 76), (74, 56, 44), 5, 1., .8), papan=lambda: wood('papan', (168, 136, 100), (118, 88, 62), 6, .8, .35, 8), zinc=zinc, tile=tile, concrete=concrete, asphalt=asphalt, laterite=laterite, grass=grass, bark=bark, fabric=fabric, lacquer=lacquer, board=board, leaves=leaves, signs=signs, water=water)
def job(k): JOBS[k]()
if __name__ == '__main__':
    from multiprocessing import Pool
    with Pool(4) as p: p.map(job, [a for a in sys.argv[1:]] or list(JOBS), chunksize=1)
