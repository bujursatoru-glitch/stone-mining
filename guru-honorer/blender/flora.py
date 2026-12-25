"""Tumbuhan tropis: atlas daun kedua (leaves2.png) dan mesh pohon, semak, serta rumput.
Tajuk disusun dari gumpalan kartu dengan normal membulat, jadi cahaya jatuh lembut seperti pada tajuk sungguhan."""
import json, os, sys
import numpy as np
from kit import K, V, OUT
M = 1024
# petak atlas (u0, v0, u1, v1)
P = lambda x0, y0, x1, y1, e=3: ((x0 + e) / M, (y0 + e) / M, (x1 - e) / M, (y1 - e) / M)
LEBAR, HALUS, GARIS, ALANG, PAKIS = P(0, 0, 512, 512), P(512, 0, 1024, 512), P(0, 512, 512, 768), P(512, 512, 768, 768), P(768, 512, 1024, 768)
KEMBANG, BAMBU, RUMPUT, KELADI = P(0, 768, 256, 1024), P(256, 768, 512, 1024), P(512, 768, 768, 1024), P(768, 768, 1024, 1024)

def atlas():
    from PIL import Image, ImageDraw
    from scipy.ndimage import distance_transform_edt
    S = 2; im = Image.new('RGBA', (M * S, M * S), (62, 86, 36, 0)); r = np.random.default_rng(4)
    def petak(x0, y0, w, h):
        t = Image.new('RGBA', (w * S, h * S), (62, 86, 36, 0)); return t, ImageDraw.Draw(t), lambda: im.paste(t, (x0 * S, y0 * S))
    def daun(d, p, a, l, w, c, tulang=True, n=8):
        t = np.linspace(0, 1, n); ww = w * np.sin(np.pi * t ** .75); ca, sa = np.cos(a), np.sin(a); b = r.normal(0, .12) * l
        f = lambda u, h: (p[0] + ca * l * u - sa * (h + b * u * u), p[1] + sa * l * u + ca * (h + b * u * u))
        d.polygon([f(u, h) for u, h in zip(t, ww)] + [f(u, -h) for u, h in zip(t[::-1], ww[::-1])], fill=c + (255,))
        d.polygon([f(u, h) for u, h in zip(t, ww)] + [f(u, 0) for u in t[::-1]], fill=tuple(int(q * .84) for q in c) + (255,))   # separuh helai lebih gelap
        if tulang: d.line([f(u, 0) for u in t], fill=tuple(min(255, int(q * 1.28 + 8)) for q in c) + (255,), width=max(1, int(w * .16)))
    def hijau(k, kuning=0.): q = r.uniform(.88, 1.12) * k; return tuple(int(np.clip(x * q, 0, 255)) for x in (74 + 62 * kuning, 104 + 30 * kuning, 40 + 6 * kuning))
    def gugus(x, y, W, n, l, w, tangkai=9, kuning=.10):
        """ranting-ranting menyebar dari tengah, daun rapat di sepanjang ranting; yang belakang lebih gelap"""
        t, d, tempel = petak(x, y, W, W); H = W * S / 2
        for lap in range(3):
            k = (.50, .76, 1.05)[lap]
            for i in range(tangkai):
                a = 2 * np.pi * (i + lap / 3) / tangkai + r.normal(0, .15); L = H * r.uniform(.66, .92) * (1.0 - .10 * lap); e = np.array([np.cos(a), np.sin(a)]); o = np.array([H, H]) + r.normal(0, H * .05, 2)
                d.line([tuple(o), tuple(o + e * L * .9)], fill=(70, 58, 40, 255), width=max(2, int(H * .012)))
                m = n // tangkai
                for j in range(m):
                    u = (j + .5) / m; p = o + e * L * u * .86; s = 1 if j % 2 else -1; daun(d, p, a + s * r.uniform(.45, 1.1) * (1.15 - .6 * u), H * l * r.uniform(.8, 1.15), H * w * r.uniform(.85, 1.1), hijau(k * (.9 + .25 * u), 1. if r.random() < kuning else 0.), H * w > 5)
                daun(d, o + e * L * .84, a, H * l, H * w, hijau(k * 1.1), H * w > 5)
        tempel()
    gugus(0, 0, 512, 126, .30, .062); gugus(512, 0, 512, 380, .135, .026, 10, .06)
    # garis hutan jauh: tajuk bertumpuk, puncak tidak rata
    t, d, tempel = petak(0, 512, 512, 256); W, Hh = 512 * S, 256 * S
    for lap in range(4):
        k = (.62, .78, .92, 1.08)[lap]; y0 = Hh * (.30 + .17 * lap)
        for i in range(26 - 3 * lap):
            x = r.uniform(-.02, 1.02) * W; rad = Hh * r.uniform(.12, .21); y = y0 + r.normal(0, Hh * .07) + (Hh * .12 if x < W * .06 or x > W * .94 else 0)
            for wx in (x, x - W, x + W):
                for _ in range(60): q = r.normal(0, .5, 2) * rad; s = rad * r.uniform(.10, .22); c = hijau(k * np.clip(1.0 - .55 * q[1] / rad, .55, 1.35)); d.ellipse([wx + q[0] - s, y + q[1] * .8 - s * .7, wx + q[0] + s, y + q[1] * .8 + s * .7], fill=c + (255,))
            if lap < 2: d.line([(x, y), (x, Hh)], fill=(96, 88, 72, 255), width=int(Hh * .012))
    d.rectangle([0, Hh * .84, W, Hh], fill=hijau(.72) + (255,))
    for _ in range(900): x, y = r.uniform(0, W), r.uniform(Hh * .74, Hh); s = Hh * r.uniform(.012, .04); d.ellipse([x - s, y - s * .7, x + s, y + s * .7], fill=hijau(r.uniform(.6, 1.05)) + (255,))
    tempel()
    # alang-alang tinggi dengan malai pucat
    t, d, tempel = petak(512, 512, 256, 256); W = 256 * S
    for i in range(150): x = W * r.uniform(.12, .88); daun(d, (x, W * .995), -np.pi / 2 + (x / W - .5) * .7 + r.normal(0, .13), W * r.uniform(.55, .98), W * .0085, hijau(.62 + .6 * i / 150, .6 * (r.random() < .3)), False)
    for i in range(9): x = W * r.uniform(.3, .7); a = -np.pi / 2 + (x / W - .5) * .5; e = (x + np.cos(a) * W * .92, W + np.sin(a) * W * .92); d.line([(x, W), e], fill=(150, 146, 96, 255), width=2); daun(d, e, a - np.pi + .12, W * .2, W * .012, (206, 198, 168), False)
    tempel()
    # pakis: satu pelepah menyirip
    t, d, tempel = petak(768, 512, 256, 256)
    for i in range(34):
        u = i / 33; y = W * (.98 - .92 * u); l = W * .46 * np.sin(np.pi * (.16 + .80 * u)) ** .8
        for s in (-1, 1): daun(d, (W / 2, y), -np.pi / 2 + s * (1.25 - .35 * u), l, W * .021, hijau(.86 + .3 * u), True)
    d.line([(W / 2, W * .99), (W / 2, W * .05)], fill=(112, 104, 52, 255), width=5); tempel()
    # semak kembang: daun kecil dan bunga merah muda
    t, d, tempel = petak(0, 768, 256, 256); h = W / 2
    for i in range(210): a = r.uniform(0, 6.28); q = h * .74 * r.random() ** .6; daun(d, (h + np.cos(a) * q, h + np.sin(a) * q), a + r.normal(0, .8), h * r.uniform(.18, .27), h * .038, hijau(.5 + .6 * i / 210))
    for i in range(38):
        a = r.uniform(0, 6.28); q = h * .78 * r.random() ** .55; c = np.array([h + np.cos(a) * q, h + np.sin(a) * q]); g = [(206, 44, 96), (226, 74, 128), (188, 30, 84)][i % 3]
        for j in range(5): b = j * 1.257 + a; daun(d, c, b, h * .095, h * .032, g, False)
        d.ellipse([c[0] - 3, c[1] - 3, c[0] + 3, c[1] + 3], fill=(248, 220, 130, 255))
    tempel()
    # ranting bambu
    t, d, tempel = petak(256, 768, 256, 256)
    for i in range(16):
        a = -np.pi / 2 + r.normal(0, .75); L = W * r.uniform(.5, .9); o = np.array([W / 2 + r.normal(0, W * .05), W * .98]); e = np.array([np.cos(a), np.sin(a)]); d.line([tuple(o), tuple(o + e * L)], fill=(120, 124, 58, 255), width=3)
        for j in range(12): u = (j + 2) / 14; daun(d, o + e * L * u, a + (1 if j % 2 else -1) * r.uniform(.4, .9), W * r.uniform(.16, .24), W * .0135, hijau(.75 + .4 * r.random(), .35), False)
    tempel()
    # rumput pendek rapat
    t, d, tempel = petak(512, 768, 256, 256)
    for i in range(260): x = W * r.uniform(.04, .96); daun(d, (x, W * .998), -np.pi / 2 + (x / W - .5) * 1.1 + r.normal(0, .24), W * r.uniform(.30, .92) * (1 - .55 * abs(x / W - .5)), W * .0095, hijau(.60 + .7 * i / 260, .5 * (r.random() < .2)), False)
    tempel()
    # keladi: daun lebar berbentuk hati
    t, d, tempel = petak(768, 768, 256, 256)
    pts = [(W * (.5 + .44 * np.sin(q) ** 1 * (1 - .18 * np.cos(q))), W * (.44 - .40 * np.cos(q))) for q in np.linspace(0, 2 * np.pi, 60)]; d.polygon(pts, fill=(70, 112, 48, 255)); d.polygon([(W * .5, W * .56), (W * .40, W * .9), (W * .6, W * .9)], fill=(0, 0, 0, 0)); d.line([(W * .5, W * .98), (W * .5, W * .08)], fill=(150, 170, 96, 255), width=8)
    for u in np.linspace(.14, .66, 7):
        for s in (-1, 1): d.line([(W * .5, W * (u + .06)), (W * (.5 + s * .38 * np.sin(np.pi * min(1, u + .25))), W * (u - .05))], fill=(116, 148, 74, 255), width=4)
    tempel()
    a = np.asarray(im.resize((M, M), Image.LANCZOS), float) / 255; al = a[..., 3]; idx = distance_transform_edt(al < .5, return_distances=False, return_indices=True); rgb = a[..., :3][idx[0], idx[1]]
    Image.fromarray((np.dstack([rgb, np.clip(al * 1.25, 0, 1)]) * 255).astype(np.uint8), 'RGBA').save(f'{OUT}/leaves2.png', optimize=True)

def kartu(k, sel, pts, nrm):
    u0, v0, u1, v1 = sel; k.poly('leaves2', pts, [[u0, v1], [u1, v1], [u1, v0], [u0, v0]], smooth=nrm)
def gumpal(k, r, c, rad, n, sel, q, tajuk, tk, gelap=.60, datar=0.):
    """gumpalan daun: kartu acak yang menembus bola; normal menjauh dari pusat gumpalan dan pusat tajuk"""
    for i in range(n):
        d = r.normal(size=3); d[1] = d[1] * (1 - datar) + (.25 if datar else 0); d /= np.linalg.norm(d); p = c + d * rad * r.uniform(.25, .80) * V(1, 1 - .55 * datar, 1); s = q * r.uniform(.8, 1.2)
        u = np.cross(d, r.normal(size=3)); u /= np.linalg.norm(u); w = np.cross(d, u); w = w * .82 + d * .45; w /= np.linalg.norm(w)
        if datar: w[1] *= 1 - datar; u[1] *= 1 - datar
        P4 = [p - u * s - w * s, p + u * s - w * s, p + u * s + w * s, p - u * s + w * s]; N = []
        for x in P4: m = (x - c) / rad * .8 + (x - tajuk) / tk * .8 + V(0, .35, 0); N.append(m / (np.linalg.norm(m) + 1e-6))
        t = np.clip(gelap + (1 - gelap) * (.5 + .5 * (p[1] - tajuk[1]) / tk) + .18 * (np.linalg.norm((p - tajuk) / tk) - .7), .52, 1.18) * r.uniform(.92, 1.08); k.tint = (t, t, t * .96); kartu(k, sel, P4, N)
    k.tint = (1, 1, 1)
def batang(k, r, pts, rs, tint=(1, 1, 1), n=7): k.tint = tint; k.tube('bark', pts, rs[0], n, rs=rs); k.tint = (1, 1, 1)
def pohon(seed, h, lebar, puncak=.62, cabang=7, n=15, sel=LEBAR, q=.80, rad=1.25, kulit=(1, 1, 1), datar=0., tebal=.24, lo=False, kol=.28):
    r = np.random.default_rng(seed); k = K(); b = r.normal(0, h * .03, (4, 2)); y0 = h * (1 - puncak); T = V(b[2, 0], h * (1 - puncak * .48), b[2, 1]); tk = max(lebar, h * puncak * .5)
    B = [V(0, -.3, 0), V(b[0, 0] * .5, y0 * .5, b[0, 1] * .5), V(b[1, 0], y0, b[1, 1]), V(b[2, 0], h * (1 - puncak * .45), b[2, 1])]; batang(k, r, B, [tebal * 1.35, tebal, tebal * .85, tebal * .35], kulit, 5 if lo else 8)
    if not lo:
        for a in (0, 2.1, 4.2): k.tint = kulit; k.cyl('bark', (np.cos(a) * tebal * 2.1, -.12, np.sin(a) * tebal * 2.1), (np.cos(a) * tebal * .5, .55, np.sin(a) * tebal * .5), tebal * .28, tebal * .5, 5, cap=False)   # akar papan
    C = []
    for i in range(cabang):
        a = i * 2.39996 + r.normal(0, .25); u = (i + .5) / cabang; y = h * (1 - puncak * (1 - .86 * u)); rr = lebar * (.98 - .72 * u ** 1.5) * r.uniform(.72, 1.0); e = V(T[0] + np.cos(a) * rr, y, T[2] + np.sin(a) * rr); C.append(e); o = B[2] + (B[3] - B[2]) * min(1, u * 1.05); m = (o + e) / 2 + V(0, -.05 * h * (1 - u), 0)
        if not lo: batang(k, r, [o, m, e], [tebal * .42, tebal * .26, tebal * .08], kulit, 5)
    C.append(V(T[0], h * .97, T[2]))
    if lo:
        for c in C: gumpal(k, r, c, rad * 1.05, max(3, n // 5), sel, q * 1.9, T, tk, datar=datar)
    else:
        for c in C: gumpal(k, r, c, rad * r.uniform(.85, 1.15), n, sel, q, T, tk, datar=datar)
        gumpal(k, r, T, lebar * .55, n, sel, q * 1.15, T, tk, .35)
    k.collide((-kol, 0, -kol), (kol, 2.5, kol)); return k
def meranti(lo=False): return pohon(31, 17, 4.6, .36, 7, 12, HALUS, 1.45, 2.1, (1.45, 1.38, 1.25), .35, .34, lo)
def bambu(lo=False):
    r = np.random.default_rng(8); k = K()
    for i in range(9 if lo else 17):
        a = i * 2.4; o = V(np.cos(a), 0, np.sin(a)) * .12 * np.sqrt(i + 1); L = r.uniform(6.5, 9); d = V(np.cos(a), 0, np.sin(a)) * r.uniform(.8, 2.4); pts = [o, o + d * .08 + V(0, L * .35, 0), o + d * .38 + V(0, L * .72, 0), o + d + V(0, L * .94, 0)]; k.tint = (.95, 1.15, .45); k.tube('bark', pts, .05, 5, rs=[.055, .05, .035, .012])
        for j in range(4 if lo else 9): u = r.uniform(.42, 1.0); x = u * 3; m = min(2, int(x)); p = np.array(pts[m]) + (np.array(pts[m + 1]) - pts[m]) * (x - m); g = V(r.normal(), r.uniform(-.2, .5), r.normal()); g /= np.linalg.norm(g); s = (1.15 if lo else .72) * r.uniform(.8, 1.2); w = np.cross(g, V(0, 1, .1)); w /= np.linalg.norm(w); t = .7 + .4 * u; k.tint = (t, t, t * .9); N = [(g * .6 + V(0, .7, 0))] * 4; kartu(k, BAMBU, [p - w * s, p + w * s, p + w * s + g * 2 * s, p - w * s + g * 2 * s], N)
    k.tint = (1, 1, 1); k.collide((-.8, 0, -.8), (.8, 2.5, .8)); return k
def nipah():
    from props import frond, PALM
    r = np.random.default_rng(3); k = K()
    for i in range(13): t = i / 13; k.tint = (1.0 - .2 * t,) * 3; frond(k, (r.normal(0, .15), -.1, r.normal(0, .15)), i * 137.5, 84 - 34 * t + r.normal(0, 4), r.uniform(3.6, 5.0), .52, 38 + 20 * t, PALM, 5)
    k.tint = (1, 1, 1); return k
def pepaya():
    r = np.random.default_rng(6); k = K(); batang(k, r, [(0, -.1, 0), (.03, 1.4, .02), (.06, 2.8, 0)], [.10, .085, .06], (1.3, 1.25, 1.0), 7)
    for i in range(12):
        a = i * 2.4; e = np.radians(62 - 5.5 * i); L = r.uniform(.8, 1.1); o = V(.06, 2.72 + .008 * i, 0); f = V(np.cos(a), 0, np.sin(a)); p = o + f * np.cos(e) * L + V(0, np.sin(e) * L, 0); k.tint = (.8, 1.0, .5); k.cyl('paint', o, p, .014, .010, 4, cap=False); s = V(-f[2], 0, f[0]); q = .42; t = 1.05 - .03 * i; k.tint = (t, t, t); dn = V(0, -.5, 0); N = [f * .3 + V(0, .9, 0)] * 4; kartu(k, KELADI, [p - s * q - f * .1, p + s * q - f * .1, p + s * q + f * .75 + dn * .7, p - s * q + f * .75 + dn * .7], N)
    k.tint = (.42, .55, .18)
    for i in range(7): a = i * .9; c = V(.06 + np.cos(a) * .13, 2.42 - .06 * (i % 3), np.sin(a) * .13); k.loft('paint', [[c + V(np.cos(t) * q, y, np.sin(t) * q) for t in np.linspace(0, 2 * np.pi, 7, endpoint=False)] for q, y in ((.01, -.15), (.065, -.08), (.075, 0), (.03, .11))], cap=False)
    k.tint = (1, 1, 1); k.collide((-.12, 0, -.12), (.12, 2.5, .12)); return k
def semak(seed, sel, s=.62, n=13, h=.9, rapat=1.):
    r = np.random.default_rng(seed); k = K(); T = V(0, h * .45, 0); [gumpal(k, r, V(np.cos(a) * s * .45, h * r.uniform(.35, .6), np.sin(a) * s * .45), s * .75, n // 3, sel, s * .62 * rapat, T, max(s, h * .6), .62) for a in (0, 2.1, 4.2)]; return k
def pakis():
    r = np.random.default_rng(9); k = K(); u0, v0, u1, v1 = PAKIS
    for i in range(9):
        a = i * 2.4; f = V(np.cos(a), 0, np.sin(a)); s = V(-f[2], 0, f[0]); L = r.uniform(.6, .95); w = L * .30; p = [V(0, 0, 0), f * L * .45 + V(0, L * .50, 0), f * L + V(0, L * .34, 0)]; t = r.uniform(.8, 1.1); k.tint = (t, t, t)
        for j in range(2): va, vb = v1 + (v0 - v1) * j / 2, v1 + (v0 - v1) * (j + 1) / 2; k.poly('leaves2', [p[j] - s * w, p[j] + s * w, p[j + 1] + s * w, p[j + 1] - s * w], [[u0, va], [u1, va], [u1, vb], [u0, vb]], smooth=[f * .3 + V(0, 1, 0)] * 4)
    k.tint = (1, 1, 1); return k
def keladi():
    r = np.random.default_rng(10); k = K()
    for i in range(8): a = i * 2.4; f = V(np.cos(a), 0, np.sin(a)); s = V(-f[2], 0, f[0]); L = r.uniform(.4, .8); p = f * .18 * (1 + i * .12) + V(0, L, 0); k.tint = (.7, .95, .45); k.cyl('paint', (0, 0, 0), p, .012, .008, 4, cap=False); q = .20 + .10 * r.random(); t = r.uniform(.85, 1.1); k.tint = (t, t, t); kartu(k, KELADI, [p - s * q - f * .08, p + s * q - f * .08, p + s * q + f * q * 1.8 + V(0, -.18, 0), p - s * q + f * q * 1.8 + V(0, -.18, 0)], [f * .25 + V(0, 1, 0)] * 4)
    k.tint = (1, 1, 1); return k
def rumput(sel, w, h, n, seed, condong=.10):
    r = np.random.default_rng(seed); k = K()
    for i in range(n): a = i * 180 / n + r.normal(0, 9); k.push((r.normal(0, w * .12), 0, r.normal(0, w * .12)), a, rx=r.normal(0, 5)); t = r.uniform(.9, 1.1); k.tint = (t, t, t); kartu(k, sel, [(-w / 2, -.04, 0), (w / 2, -.04, 0), (w / 2, h, condong * h), (-w / 2, h, condong * h)], [(0, 1, 0)] * 4); k.pop()
    k.tint = (1, 1, 1); return k
def garishutan(): k = K(); kartu(k, GARIS, [(-1, 0, 0), (1, 0, 0), (1, 1, 0), (-1, 1, 0)], [(-.3, .8, .5), (.3, .8, .5), (.3, 1, .3), (-.3, 1, .3)]); return k
ALL = dict(tree_a=lambda: pohon(5, 6.2, 2.7, .66, 7, 15), tree_a_lo=lambda: pohon(5, 6.2, 2.7, .66, 7, 15, lo=True), tree_b=lambda: pohon(12, 7.6, 3.3, .60, 9, 13, LEBAR, .86, 1.25, (1.1, 1.05, .95), .42), tree_b_lo=lambda: pohon(12, 7.6, 3.3, .60, 9, 13, LEBAR, .86, 1.25, (1.1, 1.05, .95), .42, lo=True),
           akasia=lambda: pohon(21, 9.5, 2.3, .58, 9, 11, HALUS, .85, 1.15, (1.25, 1.2, 1.1), .1, .15, kol=.18), akasia_lo=lambda: pohon(21, 9.5, 2.3, .58, 9, 11, HALUS, .85, 1.15, (1.25, 1.2, 1.1), .1, .15, lo=True, kol=.18), meranti=meranti, meranti_lo=lambda: meranti(True), bambu=bambu, bambu_lo=lambda: bambu(True),
           nipah=nipah, pepaya=pepaya, bush=lambda: semak(6, HALUS, .66, 36, .95, .72), kembang=lambda: semak(7, KEMBANG, .52, 27, .85, .74), pakis=pakis, keladi=keladi, grassclump=lambda: rumput(RUMPUT, .62, .34, 3, 7), alang=lambda: rumput(ALANG, .95, 1.05, 4, 8), garishutan=garishutan)
def go(n): return n, ALL[n]().export(n, ao=n in ('pepaya', 'nipah'))
if __name__ == '__main__':
    from multiprocessing import Pool
    os.makedirs('meta', exist_ok=True); A = sys.argv[1:] or ['atlas', *ALL]
    if 'atlas' in A: atlas(); A.remove('atlas')
    with Pool(4) as p:
        for n, m in p.imap_unordered(go, A): json.dump(m, open(f'meta/{n}.json', 'w')); print(n, m['tri'], end=' · ')
