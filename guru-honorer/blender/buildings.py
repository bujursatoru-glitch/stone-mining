"""Bangunan sekolah dan desa. Setiap fungsi mengembalikan K; ukuran dalam meter."""
import sys, json, os, math
import numpy as np
from kit import K, V, OUT
R = np.random.default_rng(8)
CREAM, HIJAU, BIRU, PUTIH = (.98, .95, .84), (.42, .60, .50), (.42, .56, .68), (1, 1, 1)
def seg(k, axis, at, t, a, b, y0, y1, mat, tint, c):
    if b - a < 1e-3 or y1 - y0 < 1e-3: return
    k.tint = tint; k.box(mat, (a, y0, at - t / 2) if axis == 'x' else (at - t / 2, y0, a), (b, y1, at + t / 2) if axis == 'x' else (at + t / 2, y1, b), c=c); k.tint = PUTIH
def wall(k, axis, at, a, b, y0, y1, ops=(), t=.14, dado=1.1, dcol=HIJAU, col=CREAM, mat='plaster', split=2.0):
    """ops: (awal, akhir, bawah, atas) relatif y0"""
    def solid(p, q, lo, hi, c):
        d = y0 + dado; n = max(1, int(np.ceil((q - p) / split)))
        for i in range(n):
            u, v = p + (q - p) * i / n, p + (q - p) * (i + 1) / n
            if lo < d and dado > 0: seg(k, axis, at, t, u, v, lo, min(hi, d), 'plaster' if mat == 'plaster' else mat, dcol, False)
            if hi > d or dado <= 0: seg(k, axis, at, t, u, v, max(lo, d) if dado > 0 else lo, hi, mat, col, False)
        if c: k.collide((p, lo, at - t / 2) if axis == 'x' else (at - t / 2, lo, p), (q, hi, at + t / 2) if axis == 'x' else (at + t / 2, hi, q))
    x = a
    for p, q, lo, hi in sorted(ops): solid(x, p, y0, y1, True); solid(p, q, y0, y0 + lo, True); solid(p, q, y0 + hi, y1, lo > .1); x = q
    solid(x, b, y0, y1, True)
def frame(k, axis, at, a, b, y0, y1, t=.17, w=.05, mat='lacquer', sill=True):
    B = lambda p, q: k.box(mat, *( ((p[0], p[1], at - t / 2), (q[0], q[1], at + t / 2)) if axis == 'x' else ((at - t / 2, p[1], p[0]), (at + t / 2, q[1], q[0])) ), uvrot=True)
    B((a, y0), (a + w, y1)); B((b - w, y0), (b, y1)); B((a, y1 - w), (b, y1))
    if sill: B((a, y0), (b, y0 + w))
def nako(k, axis, at, a, b, y0, y1, n=7, broken=()):
    frame(k, axis, at, a, b, y0, y1); m = (a + b) / 2; frame(k, axis, at, m - .025, m + .025, y0, y1, w=.025)
    for s, (p, q) in enumerate(((a + .05, m - .025), (m + .025, b - .05))):
        for i in range(n):
            if (s, i) in broken: continue
            y = y0 + .08 + (y1 - y0 - .13) * (i + .5) / n; h = .055; d = .035
            pts = [(p, y - h, at + d), (q, y - h, at + d), (q, y + h, at - d), (p, y + h, at - d)] if axis == 'x' else [(at + d, y - h, q), (at + d, y - h, p), (at - d, y + h, p), (at - d, y + h, q)]; k.poly('glass', pts); k.poly('glass', pts[::-1])
def door(k, axis, at, hinge, w, y0, h=2.1, ang=0, out=1, tint=(.62, .78, .80), mat='papan'):
    p = (hinge, y0, at) if axis == 'x' else (at, y0, hinge); k.push(p, (0 if axis == 'x' else -90) + ang); k.tint = tint; k.box(mat, (0, .01, -.02), (w, h, .02), uvrot=True); k.tint = (.85, .85, .8)
    for (a, b) in ((.12, .95), (1.08, h - .14)): k.box(mat, (.12, a, .02), (w - .12, b, .028), uvrot=True)
    k.tint = PUTIH; k.box('metal', (w - .11, 1.0, -.05), (w - .06, 1.04, .05)); k.pop()
    if abs(ang) < 5: k.push(p, 0 if axis == 'x' else -90); k.collide((0, 0, -.05), (w, h, .05)); k.pop()
def gable(k, x0, x1, z0, z1, y, rise, mat='zinc', tint=PUTIH, soffit=True, ends='papan', etint=(.8, .85, .85), nx=6):
    zc = (z0 + z1) / 2; L = math.hypot(zc - z0, rise); xs = np.linspace(x0, x1, nx + 1); th = .035; k.tint = tint
    for i in range(nx):
        a, b = xs[i], xs[i + 1]
        for s in range(3):
            u, v = s / 3, (s + 1) / 3; f = lambda t: (z0 + (zc - z0) * t, y + rise * t); g = lambda t: (z1 + (zc - z1) * t, y + rise * t); (za, ya), (zb, yb) = f(u), f(v); k.poly(mat, [(b, ya + th, za), (a, ya + th, za), (a, yb + th, zb), (b, yb + th, zb)], [[b / 1.6, u * L / 1.6], [a / 1.6, u * L / 1.6], [a / 1.6, v * L / 1.6], [b / 1.6, v * L / 1.6]])
            (za, ya), (zb, yb) = g(u), g(v); k.poly(mat, [(a, ya + th, za), (b, ya + th, za), (b, yb + th, zb), (a, yb + th, zb)], [[a / 1.6, u * L / 1.6], [b / 1.6, u * L / 1.6], [b / 1.6, v * L / 1.6], [a / 1.6, v * L / 1.6]])
        if soffit:
            k.tint = (.62, .60, .56); k.poly('papan', [(a, y, z0), (b, y, z0), (b, y + rise, zc), (a, y + rise, zc)]); k.poly('papan', [(b, y, z1), (a, y, z1), (a, y + rise, zc), (b, y + rise, zc)]); k.tint = tint
    k.tint = (.72, .80, .82)
    for z in (z0, z1): k.box('papan', (x0, y - .10, z - .015), (x1, y + th + .01, z + .015), uvrot=True)
    k.tint = tint; k.box('zinc', (x0, y + rise + .02, zc - .14), (x1, y + rise + .06, zc + .14)); k.tint = PUTIH
def endwall(k, x, z0, z1, y, rise, zr0, zr1, mat='plaster', tint=CREAM, sg=1):
    """segitiga ujung atap: z0..z1 lebar dinding, zr0..zr1 lebar atap"""
    zc = (zr0 + zr1) / 2; f = lambda z: y + rise * (1 - abs(z - zc) / (zr1 - zc)); k.tint = tint; p = [(x, y - .02, z0), (x, y - .02, z1), (x, f(z1), z1), (x, f(zc), zc), (x, f(z0), z0)]
    for q in (p, p[::-1]): c = V(x, y + rise * .4, zc); [k.poly(mat, [c, q[i], q[(i + 1) % 5]]) for i in range(5)]
    k.tint = PUTIH
def slab(k, x0, x1, z0, z1, y0, y1, mat, n=(4, 3), c=True, tint=PUTIH):
    k.tint = tint; xs, zs = np.linspace(x0, x1, n[0] + 1), np.linspace(z0, z1, n[1] + 1)
    for i in range(n[0]):
        for j in range(n[1]): k.box(mat, (xs[i], y1 - .02, zs[j]), (xs[i + 1], y1, zs[j + 1]), skip='nsewb')
    k.tint = PUTIH; k.box('concrete', (x0, y0, z0), (x1, y1 - .02, z1), skip='tb'); k.poly('concrete', [(x0, y1 - .02, z0), (x1, y1 - .02, z0), (x1, y1 - .02, z1), (x0, y1 - .02, z1)][::-1])
    if c: k.collide((x0, y0, z0), (x1, y1, z1))
LAB = {n: (256 + (i % 2) * 260, 516 + (i // 2) * 62, 512 + (i % 2) * 260, 574 + (i // 2) * 62) for i, n in enumerate(['VII-A', 'VIII-B', 'IX-A', 'GURU', 'TU', 'KEPSEK', 'PERPUS', 'LAB'])}
def block(rooms, dep=7.5, ver=2.1, fy=.30, h=3.2, dcol=HIJAU, leak=None):
    """rooms: (lebar, label, terbuka, sisi pintu 'l'/'r')"""
    k = K(); W = sum(r[0] for r in rooms); x0, x1 = -W / 2, W / 2; zb, zf = -dep / 2, dep / 2; y1 = fy + h
    slab(k, x0 - .1, x1 + .1, zb - .1, zf, -.3, fy, 'tile', (int(W / 2), 4)); slab(k, x0 - .1, x1 + .1, zf, zf + ver, -.3, fy - .02, 'concrete', (int(W / 2), 1)); k.box('concrete', (x0 - .1, -.3, zf + ver), (x1 + .1, .14, zf + ver + .35), c=True)
    x = x0; wall(k, 'z', x0, zb, zf, fy, y1, dcol=dcol)
    for w, lab, op, side in rooms:
        a, b = x, x + w; d0 = a + .55 if side == 'l' else b - 1.55; wins = []; ws = (a + 1.95, b - .4) if side == 'l' else (a + .4, b - 1.95); n = max(2, int((ws[1] - ws[0]) / 1.7)); g = (ws[1] - ws[0]) / n
        for i in range(n): wins.append((ws[0] + i * g + .1, ws[0] + (i + 1) * g - .1, .95, 2.25))
        wall(k, 'x', zf, a, b, fy, y1, [(d0, d0 + 1.0, 0, 2.15)] + wins, dcol=dcol); frame(k, 'x', zf, d0, d0 + 1.0, fy, fy + 2.15, sill=False); (k.at('engsel_' + lab, (d0 + .05, fy, zf)) if op else door(k, 'x', zf, d0 + .05, .9, fy))
        for i, o in enumerate(wins): nako(k, 'x', zf, o[0], o[1], fy + o[2], fy + o[3], broken=((1, 2), (1, 3)) if lab == 'VIII-B' and i == 1 else ())
        nb = max(2, int(w / 2.4)); g = w / nb; bw = [(a + i * g + .45, a + (i + 1) * g - .45, 1.05, 2.25) for i in range(nb)]; wall(k, 'x', zb, a, b, fy, y1, bw, dcol=dcol)
        for o in bw: nako(k, 'x', zb, o[0], o[1], fy + o[2], fy + o[3])
        wall(k, 'z', b, zb, zf, fy, y1, dcol=dcol)
        for o in wins: ventilasi(k, 'x', zf, o[0] + .06, o[1] - .06, fy + 2.36, fy + 2.62, 5)
        ventilasi(k, 'x', zf, d0 + .06, d0 + .94, fy + 2.26 + .34, fy + 2.62 + .24, 4)
        if lab in LAB: k.sign(LAB[lab], (d0 + .5, fy + 2.42, zf + .07), .72, .17)
        # plafon triplek berpetak; satu petak hilang di VIII-B (atap bocor)
        nx, nz = int(round(w / 2)), 4
        for i in range(nx):
            for j in range(nz):
                p, q = a + w * i / nx, zb + dep * j / nz; hole = lab == 'VIII-B' and i == nx - 1 and j == 0; k.tint = (.80, .78, .70) if (i * 3 + j) % 7 else (.66, .58, .46)
                if not hole: k.box('plaster', (p + .01, y1, q + .01), (p + w / nx - .01, y1 + .012, q + dep / nz - .01), skip='nsew')
                else: k.at('bocor', (p + w / nx / 2, y1, q + dep / nz / 2))
                k.tint = PUTIH
        for i in range(nx + 1): k.box('papan', (a + w * i / nx - .02, y1 - .02, zb), (a + w * i / nx + .02, y1, zf), uvrot=True)
        if not op:  # ruang tertutup: tirai gelap di balik jendela
            k.tint = (.10, .11, .12)
            for z in (zf - .5, zb + .5): k.box('fabric', (a + .1, fy, z - .01), (b - .1, y1, z + .01))
            k.tint = PUTIH
        k.at('room_' + lab, ((a + b) / 2, fy, 0)); k.at('door_' + lab, (d0 + .5, fy, zf + 1.0)); k.at('in_' + lab, (d0 + .5, fy, zf - 1.0)); x = b
    rise = 2.1; z0, z1 = zb - .9, zf + ver + .5; gable(k, x0 - .8, x1 + .8, z0, z1, y1 + .02, rise, tint=(.86, .60, .52), nx=int(W / 3)); [endwall(k, x, zb, zf, y1, rise, z0, z1) for x in (x0, x1)]
    n = int(W / 4)
    for i in range(n + 1): px = x0 + .1 + (W - .2) * i / n; k.tint = CREAM; k.box('plaster', (px - .11, fy - .02, zf + ver - .24), (px + .11, y1 + .06, zf + ver - .02), c=True); k.tint = dcol; k.box('plaster', (px - .13, fy - .02, zf + ver - .26), (px + .13, fy + .9, zf + ver)); k.tint = PUTIH
    k.tint = CREAM; k.box('plaster', (x0, y1 - .22, zf + ver - .2), (x1, y1 + .06, zf + ver - .06)); k.tint = PUTIH
    rincian(k, x0, x1, zb, zf, ver, fy, y1, z0, z1, n, W, dcol); return k
def rincian(k, x0, x1, zb, zf, ver, fy, y1, z0, z1, n, W, dcol):
    """talang, pipa turun, lis dinding, kepala kolom, selokan, dan kuda-kuda teras"""
    zt = zf + ver; k.tint = (.74, .76, .74)
    for z, s in ((z1 + .05, 1), (z0 - .05, -1)): k.box('metal', (x0 - .8, y1 - .13, z - .06), (x1 + .8, y1 - .02, z + .06), skip='t')
    for x in (x0 - .55, x1 + .55): k.tube('metal', [(x, y1 - .12, z1 + .05), (x, y1 - .34, z1 - .15), (x, y1 - .5, zt - .13)], .035, 6); k.cyl('metal', (x, .12, zt - .13), (x, y1 - .5, zt - .13), .035, .035, 6, cap=False)
    k.tint = tuple(np.array(dcol) * .72)
    for a, b, at, ax in ((zb, zf, x0 - .085, 'z'), (zb, zf, x1 + .085, 'z'), (x0, x1, zb - .085, 'x')): k.box('plaster', *(((a, fy + 1.08, at - .015), (b, fy + 1.13, at + .015)) if ax == 'x' else ((at - .015, fy + 1.08, a), (at + .015, fy + 1.13, b))))
    for i in range(n + 1): px = x0 + .1 + (W - .2) * i / n; k.box('plaster', (px - .15, fy + .88, zt - .28), (px + .15, fy + .94, zt + .02)); k.tint = CREAM; k.box('plaster', (px - .15, y1 - .30, zt - .28), (px + .15, y1 - .22, zt + .02)); k.tint = tuple(np.array(dcol) * .72)
    k.tint = (.80, .78, .74)
    for i in range(int(W / 4)): px = x0 + 2.1 + (W - .2) * i / n; k.box('ulin', (px - .04, y1 - .16, zf + .07), (px + .04, y1 - .04, zt - .05), uvrot=True)
    k.tint = (.62, .62, .60); k.box('concrete', (x0 - .3, .0, zt + .55), (x1 + .3, .10, zt + .63)); k.box('concrete', (x0 - .3, .0, zt + .95), (x1 + .3, .10, zt + 1.03)); k.tint = (.24, .23, .20); k.box('concrete', (x0 - .3, .0, zt + .63), (x1 + .3, .025, zt + .95), skip='b'); k.tint = PUTIH
    for i, px in enumerate((x0 + W * .30, x0 + W * .72)):   # tempat sampah terpilah
        for j, c in enumerate(((.18, .46, .26), (.86, .68, .14))): k.tint = c; k.cyl('paint', (px + j * .42, fy - .02, zt - .52), (px + j * .42, fy + .52, zt - .52), .14, .17, 10, cap=False); k.tint = (.06, .06, .06); k.cyl('paint', (px + j * .42, fy + .40, zt - .52), (px + j * .42, fy + .41, zt - .52), .16, .16, 10); k.tint = PUTIH
def mading(k, x, z, y, w=1.7):
    """papan pengumuman dengan kertas tempel"""
    k.box('lacquer', (x - w / 2, y, z), (x + w / 2, y + 1.0, z + .05), uvrot=True); k.tint = (.42, .52, .46); k.box('fabric', (x - w / 2 + .05, y + .05, z + .05), (x + w / 2 - .05, y + .95, z + .055)); q = np.random.default_rng(3)
    for i in range(9): a = x - w / 2 + .12 + (i % 5) * .31 + q.uniform(-.02, .02); b = y + .52 - .43 * (i // 5) + q.uniform(-.02, .03); k.tint = [(.96, .95, .90), (.94, .86, .60), (.76, .88, .92), (.95, .78, .76)][i % 4]; k.push((a, b, z + .058), 0, 0, q.uniform(-5, 5)); k.box('paint', (0, 0, 0), (.20, .27, .003), skip='nb'); k.tint = (.25, .27, .32); [k.box('paint', (.02, .22 - j * .035, .0031), (.17 - .04 * (j % 3), .226 - j * .035, .0036), skip='nsewtb'.replace('s', '')) for j in range(5)]; k.pop()
    k.tint = PUTIH
def lonceng(k, x, y, z):
    """lonceng besi tua dari potongan rel, digantung di teras"""
    k.tint = (.30, .20, .15); k.box('metal', (x - .045, y - .62, z - .02), (x + .045, y - .12, z + .02)); k.box('metal', (x - .015, y - .62, z - .05), (x + .015, y - .12, z + .05)); k.tint = (.5, .5, .5); [k.cyl('metal', (x + s * .02, y - .13, z), (x + s * .05, y, z), .006, .006, 4) for s in (-1, 1)]; k.tint = PUTIH
def kelas():
    k = block([(8, 'VII-A', False, 'l'), (8, 'VIII-B', True, 'l'), (8, 'IX-A', False, 'r')]); fy = .30; x = -4 + .07  # papan tulis di dinding barat VIII-B
    k.box('lacquer', (x, fy + .85, -1.55), (x + .035, fy + 2.15, 1.55), uvrot=True); k.poly('board', [(x + .037, fy + .90, 1.5), (x + .037, fy + .90, -1.5), (x + .037, fy + 2.10, -1.5), (x + .037, fy + 2.10, 1.5)]); k.box('lacquer', (x, fy + .82, -1.5), (x + .10, fy + .85, 1.5), uvrot=True); k.at('papan', (x + .045, fy + 1.5, 0))
    k.box('tile', (-3.93, fy, -2.3), (-2.4, fy + .12, 2.3), skip='b', c=True)
    S = lambda r, z, y, w, h, ry=90, xx=x: k.sign(r, (xx, fy + y, z), w, h, ry)
    S((4, 516, 252, 764), 0, 2.62, .36, .36); S((776, 516, 1024, 764), -2.3, 2.1, .60, .42); S((344, 260, 680, 510), 2.55, 1.75, .56, .42); S((0, 260, 340, 510), 0, 2.0, .9, .66, -90, 3.93); S((684, 260, 1024, 510), -2.0, 1.9, .8, .58, -90, 3.93); S((514, 898, 1024, 1024), 2.0, 2.0, 1.3, .32, -90, 3.93); mading(k, 5.1 - 8, 3.82, .3 + 1.05, 1.0) if False else None; lonceng(k, -4.0, 3.44, 5.5); k.at('lonceng', (-4.0, 2.9, 5.5)); return k
def kantor(): k = block([(9, 'GURU', True, 'l'), (7, 'TU', True, 'r')], 7.0, 2.1, dcol=BIRU); mading(k, -6.5 + 6.6, 3.58, 1.30, 1.5) if False else None; return k
def perpus(): return block([(7, 'PERPUS', True, 'l'), (8, 'LAB', False, 'r')], 7.0, 2.1, dcol=HIJAU)
def planks(k, x0, x1, z0, z1, y, mat='ulin', tint=PUTIH): slab2 = max(1, int((x1 - x0) / 1.5)); xs = np.linspace(x0, x1, slab2 + 1); k.tint = tint; [k.box(mat, (xs[i], y - .05, z0), (xs[i + 1], y, z1)) for i in range(slab2)]; k.tint = PUTIH; k.collide((x0, y - .3, z0), (x1, y, z1))
def tong(k, x, z, y=0, c=(.16, .34, .62)): k.tint = c; k.cyl('paint', (x, y, z), (x, y + .88, z), .29, .29, 12); [k.cyl('paint', (x, y + q, z), (x, y + q + .03, z), .305, .305, 12, cap=False) for q in (.28, .58)]; k.tint = PUTIH
def lisplang(k, x0, x1, z, y, n=None):
    """ukiran tepi atap: deret gigi segitiga kayu, umum pada rumah kampung di Kalimantan"""
    n = n or int((x1 - x0) / .22); w = (x1 - x0) / n; k.tint = (.86, .84, .72)
    for i in range(n): a = x0 + i * w; q = [(a + .02, y, z), (a + w - .02, y, z), (a + w / 2, y - .16, z)]; k.poly('papan', q[::-1]); k.poly('papan', q)
    k.tint = PUTIH
def ventilasi(k, axis, at, a, b, y0, y1, n=6):
    """lubang angin berkisi di atas pintu dan jendela"""
    k.tint = (.10, .10, .10); B = lambda p, q, t: k.box('paint', *(((p[0], p[1], at - t), (q[0], q[1], at + t)) if axis == 'x' else ((at - t, p[1], p[0]), (at + t, q[1], q[0])))); B((a, y0), (b, y1), .045); k.tint = (.72, .62, .48)
    for i in range(n + 1): x = a + (b - a) * i / n; B((x - .018, y0), (x + .018, y1), .06)
    for y in (y0, y1): B((a - .02, y - .02), (b + .02, y + .02), .06)
    k.tint = PUTIH
def jemuran(k, x, z, L=2.6):
    for s in (-1, 1): k.box('ulin', (x + s * L / 2 - .03, 0, z - .03), (x + s * L / 2 + .03, 1.75, z + .03)); k.box('ulin', (x + s * L / 2 - .03, 1.70, z - .28), (x + s * L / 2 + .03, 1.75, z + .28))
    for o in (-.2, .2): k.box('metal', (x - L / 2, 1.735, z + o - .004), (x + L / 2, 1.743, z + o + .004))
    q = np.random.default_rng(int(abs(x * 10)) + 3); a = -L / 2 + .15
    while a < L / 2 - .5: w = q.uniform(.34, .62); h = q.uniform(.5, .95); o = .2 * q.choice((-1, 1)); k.tint = tuple(q.choice([(.78, .30, .26), (.28, .44, .66), (.88, .80, .56), (.90, .90, .88), (.32, .54, .42), (.60, .38, .58)])); p = [(x + a, 1.74, z + o), (x + a + w, 1.74, z + o), (x + a + w - .02, 1.74 - h, z + o + .05), (x + a + .02, 1.74 - h, z + o + .04)]; k.poly('fabric', p); k.poly('fabric', p[::-1]); a += w + q.uniform(.05, .22)
    k.tint = PUTIH
def parabola(k, x, y, z, ry=20): k.push((x, y, z), ry, -38); k.tint = (.70, .72, .74); k.loft('metal', [[(np.cos(t) * r_, .30 * (r_ / .45) ** 2 * .45, np.sin(t) * r_) for t in np.linspace(0, 2 * np.pi, 14, endpoint=False)] for r_ in (.02, .2, .34, .45)], cap=False); k.cyl('metal', (0, 0, 0), (0, .42, 0), .008, .008, 4); k.pop(); k.tint = (.5, .5, .5); k.cyl('metal', (x, y - .55, z), (x, y, z), .02, .02, 6); k.tint = PUTIH
def tumpukan(k, x, z, n=5, L=.9): [k.cyl('bark', (x - L / 2, .07 + .13 * j, z + (i - (n - j) / 2) * .14), (x + L / 2, .07 + .13 * j, z + (i - (n - j) / 2) * .14), .065, .06, 6) for j in range(3) for i in range(n - j)]
def pot_kecil(k, x, y, z, c=(.62, .34, .24)): k.tint = c; k.cyl('concrete', (x, y, z), (x, y + .2, z), .08, .12, 9); k.tint = PUTIH; [(k.push((x, y + .17, z), i * 72, rx=18 + 5 * i), k.card((0, .5, .25, .74), [(-.1, 0, 0), (.1, 0, 0), (.1, .32, .02), (-.1, .32, .02)], (0, 1, .3)), k.pop()) for i in range(5)]
def sandal(k, x, y, z, n=3): q = np.random.default_rng(int(abs(x * 100))); [(k.push((x + i * .24 + s * .05, y, z + q.uniform(-.04, .04)), q.uniform(-25, 25)), setattr(k, 'tint', c), k.box('rubber' if i % 2 else 'paint', (-.04, 0, -.12), (.04, .022, .12)), k.pop()) for i, c in zip(range(n), ((.2, .34, .6), (.1, .1, .1), (.6, .2, .2))) for s in (-1, 1)]; k.tint = PUTIH
def house(w=6, d=6, fy=1.0, tint=(.80, .92, .90), open_=False, ver=1.7, roof=PUTIH, seed=0, h=2.7, wmat='papan'):
    """rumah kayu panggung khas pesisir/sungai Kalimantan Timur (umum, bukan rumah adat tertentu)"""
    r = np.random.default_rng(seed); k = K(); x0, x1, zb, zf = -w / 2, w / 2, -d / 2, d / 2; y1 = fy + h; planks(k, x0, x1, zb, zf + ver, fy)
    for x in np.linspace(x0 + .12, x1 - .12, 4):
        for z in np.linspace(zb + .12, zf + ver - .12, 4): k.box('ulin', (x - .08, -.4, z - .08), (x + .08, fy - .05, z + .08), uvrot=True, c=z in ())
    if fy > .7: k.collide((x0, 0, zb), (x1, fy - .1, zf + ver))
    dx = x0 + .7; op = [(dx, dx + .95, 0, 2.05), (x1 - 2.4, x1 - .9, .9, 2.0)]; kw = dict(mat=wmat, dado=0, col=tint, t=.07); wall(k, 'x', zf, x0, x1, fy, y1, op, **kw); wall(k, 'x', zb, x0, x1, fy, y1, [(-.6, .6, 1.0, 2.0)], **kw); wall(k, 'z', x0, zb, zf, fy, y1, [(-.6, .6, 1.0, 2.0)], **kw); wall(k, 'z', x1, zb, zf, fy, y1, [], **kw)
    frame(k, 'x', zf, dx, dx + .95, fy, fy + 2.05, t=.12, sill=False); frame(k, 'x', zf, x1 - 2.4, x1 - .9, fy + .9, fy + 2.0, t=.12); frame(k, 'x', zb, -.6, .6, fy + 1, fy + 2, t=.12); frame(k, 'z', x0, -.6, .6, fy + 1, fy + 2, t=.12); (k.at('engsel_rumah', (dx + .05, fy, zf)) if open_ else door(k, 'x', zf, dx + .05, .85, fy, 2.0, tint=(.52, .66, .70)))
    for s, hx in ((0, x1 - 2.4), (1, x1 - .9)): k.push((hx, fy + .92, zf + .05), 22 if not s else 158); k.tint = (.52, .66, .70); k.box('papan', (0, 0, -.015), (.72, 1.05, .015), uvrot=True); k.tint = PUTIH; k.pop()
    if not open_:
        k.tint = (.08, .08, .09); k.box('fabric', (x0 + .3, fy, zf - .5), (x1 - .3, y1, zf - .48)); k.box('fabric', (x0 + .3, fy, zb + .4), (x1 - .3, y1, zb + .42)); k.box('fabric', (x0 + .4, fy, zb + .3), (x0 + .42, y1, zf - .3)); k.tint = PUTIH
    for x in (x0 + .06, x0 + 1.9, x1 - .06): k.box('ulin', (x - .05, fy, zf + ver - .12), (x + .05, y1, zf + ver - .02), uvrot=True, c=True)
    sx = dx + .47; rails = [(x0 + 1.9, x1 - .06)]
    for a, b in rails:
        for y in (.35, .75): k.box('ulin', (a, fy + y, zf + ver - .09), (b, fy + y + .06, zf + ver - .05), uvrot=True)
        k.collide((a, fy, zf + ver - .1), (b, fy + 1, zf + ver))
    n = max(1, int(round(fy / .2))); st = .27
    for i in range(n): y = fy - (i + 1) * fy / (n + 1) if n > 1 else fy / 2; z = zf + ver + i * st; k.box('ulin', (sx - .6, y - .05, z), (sx + .6, y, z + st + .04), c=False)
    k.at('ramp0', (sx, 0, zf + ver + n * st + .1)); k.at('ramp1', (sx, fy, zf + ver)); k.at('ramp_w', (1.2, 0, 0)); k.at('door', (sx, fy, zf + .8)); k.at('in', (sx, fy, zf - .8)); k.at('room', (0, fy, 0)); k.at('front', (sx, 0, zf + ver + n * st + 1.0))
    rise = 1.5; gable(k, x0 - .5, x1 + .5, zb - .6, zf + ver + .5, y1, rise, tint=roof, nx=4); [endwall(k, x, zb, zf, y1, rise, zb - .6, zf + ver + .5, wmat, tint) for x in (x0, x1)]
    # detail yang membuat rumah tampak dihuni
    lisplang(k, x0 - .5, x1 + .5, zf + ver + .52, y1 - .08); lisplang(k, x0 - .5, x1 + .5, zb - .62, y1 - .08); ventilasi(k, 'x', zf, dx + .05, dx + .9, fy + 2.14, fy + 2.36); ventilasi(k, 'x', zf, x1 - 2.35, x1 - .95, fy + 2.14, fy + 2.36, 9)
    for z in np.linspace(zb, zf, 5)[1:-1]:
        for x, sg in ((x0, -1), (x1, 1)): k.tint = tuple(np.array(tint) * .72); k.box('ulin', (x + sg * .035, fy, z - .035), (x + sg * .062, y1, z + .035), uvrot=True)
    for x, sg in ((x0, -1), (x1, 1)): k.box('ulin', (x + sg * .035, fy - .02, zb), (x + sg * .07, fy + .12, zf), uvrot=True)
    k.tint = PUTIH
    if fy > .9:
        for x in np.linspace(x0 + .12, x1 - .12, 4)[[0, 2]]: k.tube('ulin', [(x, .1, zf + ver - .12), (x + (x1 - x0 - .24) / 3, fy - .15, zf + ver - .12)], .035, 5)   # sengkang tiang
    pot_kecil(k, x0 + .25, fy, zf + ver - .3, (.55, .56, .5)); pot_kecil(k, x1 - .3, fy, zf + ver - .32); sandal(k, dx - .15, fy, zf + .22, 2 + seed % 2); tong(k, x1 + .45, zb + .7, 0, [(.16, .34, .62), (.10, .30, .24), (.62, .22, .16)][seed % 3])
    if not open_: jemuran(k, x0 - 1.7 if seed % 2 else x1 + 1.9, zf - .8); parabola(k, x1 - .2, y1 + 1.0, zb - .1, 30 * seed); tumpukan(k, x0 - .7, zb + 1.2)
    k.tint = (.58, .44, .30); k.box('papan', (x1 - .9 - .75, fy + .02, zf + .12), (x1 - .15 - .0, fy + .42, zf + .5), uvrot=True, c=False); k.tint = PUTIH   # bangku teras
    return k
def rumah_pemain(): return house(5.4, 6.4, .55, (.86, .90, .80), True, seed=1, h=2.75)
def rumah_a(): return house(6.5, 6, 1.2, (.62, .82, .86), roof=(.9, .72, .62), seed=2)
def rumah_b(): return house(7.2, 6.4, .7, (.96, .90, .70), roof=(.75, .85, .95), seed=3)
def rumah_c(): return house(6, 7, 1.5, (.72, .58, .46), roof=PUTIH, seed=4, wmat='ulin')
def rumah_rangga(): return house(5, 5, 1.6, (.66, .60, .54), roof=(1, .9, .85), seed=5, wmat='ulin', ver=2.2)
def goods(k, x0, x1, y, z, n, hmax=.24):
    C = [(.80, .16, .14), (.92, .72, .18), (.20, .44, .70), (.24, .56, .32), (.92, .90, .86), (.86, .44, .16), (.52, .28, .56)]; x = x0
    while x < x1 - .06: w = R.uniform(.05, .13); hh = R.uniform(.10, hmax); k.tint = C[R.integers(7)]; k.box('paint', (x, y, z - .07), (x + w - .008, y + hh, z + .06), skip='b') if R.random() < .7 else k.cyl('paint', (x + w / 2, y, z), (x + w / 2, y + hh, z), w * .42, w * .42, 8); x += w
    k.tint = PUTIH
def warung():
    k = K(); fy = .18; k.box('concrete', (-3, -.2, -2.2), (3, fy, 2.6), c=True); kw = dict(mat='papan', dado=0, col=(.55, .80, .72), t=.07); wall(k, 'x', -2.1, -2.9, 2.9, fy, 2.9, **kw); wall(k, 'z', -2.9, -2.1, .9, fy, 2.9, **kw); wall(k, 'z', 2.9, -2.1, .9, fy, 2.9, **kw)
    k.box('papan', (-2.9, fy, .75), (1.6, 1.0, .85), uvrot=True, c=True); k.box('lacquer', (-2.9, 1.0, .45), (1.6, 1.04, 1.0), uvrot=True, c=True)
    for y in (.5, .95, 1.4, 1.85): k.box('papan', (-2.7, fy + y, -2.05), (2.7, fy + y + .025, -1.72), uvrot=True); goods(k, -2.65, 2.6, fy + y + .025, -1.88, 0)
    goods(k, -2.8, -1.5, 1.04, .62, 0, .2)
    for i in range(18): x = -2.6 + i * .23; k.tint = [(.8, .2, .2), (.9, .8, .3), (.2, .5, .8)][i % 3]; [k.box('paint', (x, 2.32 - j * .13, .93), (x + .09, 2.43 - j * .13, .94)) for j in range(3)]
    k.tint = PUTIH; k.box('metal', (-2.7, 2.44, .925), (1.7, 2.455, .935))
    for x in (-2.85, 0, 2.85): k.box('ulin', (x - .05, fy, 2.35), (x + .05, 2.6, 2.45), uvrot=True, c=True)
    gable(k, -3.4, 3.4, -2.7, 3.2, 2.75, 1.0, tint=(.80, .92, 1), nx=4); [endwall(k, x, -2.1, .9, 2.8, .95, -2.7, 3.2, 'papan', (.55, .80, .72)) for x in (-2.9, 2.9)]
    k.sign((0, 768, 510, 894), (0, 2.58, 3.10), 3.0, .74); k.push((2.45, fy, 1.9)); k.box('ulin', (-.35, 0, -.14), (.35, .9, .14), skip='s', uvrot=True)
    for y in (.32, .66):
        for x in (-.24, -.08, .08, .24): k.tint = (.78, .66, .20); k.cyl('gloss', (x, y - .28, .05), (x, y - .06, .05), .045, .045, 8); k.cyl('gloss', (x, y - .06, .05), (x, y, .05), .045, .015, 8)
    k.tint = PUTIH; k.pop(); k.sign((0, 898, 510, 1024), (2.45, 1.32, 1.95), .7, .18)
    k.at('counter', (-.6, fy, 1.7)); k.at('seller', (-.6, fy, -.15)); k.at('bench', (-1.6, fy, 2.0)); k.at('fuel', (2.4, 0, 3.0)); k.collide((2.1, 0, 1.75), (2.8, 1, 2.1)); return k
def musholla():
    k = K(); fy = .45; slab(k, -4.2, 4.2, -4.2, 5.8, -.2, fy, 'tile', (4, 5)); k.box('concrete', (-2, -.2, 5.8), (2, .22, 6.2), c=True); G = (.30, .62, .44); kw = dict(dcol=G, col=(1, 1, .98), dado=.9)
    wins = [(-2.9, -1.7, .6, 2.3), (1.7, 2.9, .6, 2.3)]; wall(k, 'x', 3.6, -3.6, 3.6, fy, 3.9, [(-.9, .9, 0, 2.5)] + wins, **kw); wall(k, 'x', -3.6, -3.6, 3.6, fy, 3.9, wins, **kw); W = [(-2.6, -1.4, .6, 2.3), (.9, 2.1, .6, 2.3)]; [wall(k, 'z', x, -3.6, 3.6, fy, 3.9, W, **kw) for x in (-3.6, 3.6)]
    for z in (3.6, -3.6): [nako(k, 'x', z, a, b, fy + lo, fy + hi, 9) for a, b, lo, hi in wins]
    for x in (-3.6, 3.6): [nako(k, 'z', x, a, b, fy + lo, fy + hi, 9) for a, b, lo, hi in W]
    k.tint = (.10, .12, .11); k.box('fabric', (-3, fy, 2.8), (3, 3.8, 2.82)); k.tint = PUTIH
    for x in (-3.9, -1.4, 1.4, 3.9): k.cyl('plaster', (x, fy, 5.4), (x, 3.6, 5.4), .13, .13, 12); k.collide((x - .13, fy, 5.27), (x + .13, 3, 5.53))
    k.tint = (.55, .78, .64); e = 4.6; y = 3.75; ap = V(0, 6.0, .7)
    c = [V(-e, y, -e), V(e, y, -e), V(e, y, e + 1.6), V(-e, y, e + 1.6)]
    for i in range(4):
        a, b = c[(i + 1) % 4], c[i]; w = np.linalg.norm(b - a) / 1.6; k.poly('zinc', [a, b, ap], [[0, 0], [w, 0], [w / 2, 3]]) ; k.poly('papan', [b, a, ap + V(0, -.1, 0)])
    k.tint = (.86, .88, .84); a = np.linspace(0, np.pi / 2, 8); k.loft('metal', [[(np.cos(t) * r * 1.0, yy, .7 + np.sin(t) * r) for t in np.linspace(0, 2 * np.pi, 18, endpoint=False)] for r, yy in [(.85, 5.35), (.85, 5.75)] + [(.95 * np.cos(q) ** .8 + .001, 5.75 + 1.15 * np.sin(q)) for q in a]]); k.cyl('metal', (0, 6.8, .7), (0, 7.4, .7), .03, .02, 6); k.tube('metal', [(np.cos(t) * .16, 7.52 + np.sin(t) * .16, .7) for t in np.linspace(-.6, np.pi + .6, 11)][::-1], .022, 6); k.tint = PUTIH
    k.sign((514, 768, 1024, 894), (0, 3.45, 5.62), 3.2, .78, frame='metal'); return k
def kantin():
    k = K(); k.box('concrete', (-3.5, -.2, -2.5), (3.5, .15, 2.5), c=True)
    for x in (-3.3, 0, 3.3):
        for z in (-2.3, 2.3): k.box('ulin', (x - .06, .15, z - .06), (x + .06, 2.6, z + .06), uvrot=True, c=True)
    wall(k, 'x', -2.3, -3.3, 3.3, .15, 2.4, mat='papan', dado=0, col=(.92, .80, .56), t=.06); k.box('papan', (-3.2, .15, -1.25), (1.2, .95, -1.17), uvrot=True, c=True); k.box('lacquer', (-3.2, .95, -1.5), (1.2, .99, -.95), uvrot=True); goods(k, -3.1, .2, .99, -1.25, 0, .22); k.box('papan', (-3.1, 1.6, -2.25), (3.1, 1.63, -2.0), uvrot=True); goods(k, -3.0, 3.0, 1.63, -2.12, 0); gable(k, -3.9, 3.9, -3.0, 3.1, 2.55, .9, tint=(.95, .82, .7), nx=4); k.at('counter', (-1, .15, -.4)); k.at('seller', (-1, .15, -1.8)); return k
def parkir():
    k = K(); k.box('concrete', (-4, -.2, -1.5), (4, .06, 1.5), c=True)
    for x in (-3.8, 0, 3.8):
        for z in (-1.3, 1.3): k.cyl('metal', (x, .06, z), (x, 2.4, z), .035, .035, 8); k.collide((x - .06, 0, z - .06), (x + .06, 2, z + .06))
    gable(k, -4.4, 4.4, -1.9, 1.9, 2.4, .5, soffit=True, nx=4); return k
def toilet():
    k = K(); slab(k, -2.5, 2.5, -1.3, 1.6, -.2, .2, 'concrete', (2, 1)); wall(k, 'x', 1.2, -2.5, 2.5, .2, 2.6, [(-1.9, -1.1, 0, 2), (1.1, 1.9, 0, 2)], dcol=BIRU); wall(k, 'x', -1.3, -2.5, 2.5, .2, 2.6, dcol=BIRU); [wall(k, 'z', x, -1.3, 1.2, .2, 2.6, dcol=BIRU) for x in (-2.5, 2.5)]; [door(k, 'x', 1.2, x, .8, .2, 2.0) for x in (-1.9, 1.1)]; gable(k, -2.8, 2.8, -1.7, 2.0, 2.6, .5, nx=2); return k
def gapura():
    k = K()
    for s in (-1, 1): x = s * 3.2; k.tint = HIJAU; k.box('plaster', (x - .35, -.2, -.35), (x + .35, 1.1, .35), c=True); k.tint = CREAM; k.box('plaster', (x - .3, 1.1, -.3), (x + .3, 3.6, .3), c=True); k.tint = PUTIH; k.box('concrete', (x - .4, 3.6, -.4), (x + .4, 3.72, .4))
    k.tint = CREAM; k.box('plaster', (-3.2, 3.0, -.12), (3.2, 3.2, .12)); k.box('plaster', (-3.2, 4.35, -.12), (3.2, 4.5, .12)); k.tint = PUTIH; k.sign((0, 0, 1024, 256), (0, 3.78, .06), 4.6, 1.14); k.push((0, 0, 0), 180); k.sign((514, 898, 1024, 1024), (0, 3.78, .06), 4.4, 1.08); k.pop()
    for s in (-1, 1):  # daun pagar terbuka ke dalam
        k.push((s * 2.85, 0, -.1), 98 if s > 0 else 82); k.tint = (.18, .30, .28); [k.box('metal', (x - .012, .1, -.012), (x + .012, 1.7, .012)) for x in np.arange(.05, 2.7, .18)]; [k.box('metal', (0, y, -.02), (2.65, y + .05, .02)) for y in (.12, .95, 1.6)]; k.tint = PUTIH; k.collide((0, 0, -.05), (2.65, 1.7, .05)); k.pop()
    return k
def jembatan():
    k = K(); planks(k, -9, 9, -2.6, 2.6, .12)
    for s in (-1, 1):
        for x in np.linspace(-8.8, 8.8, 9): k.box('ulin', (x - .06, .12, s * 2.5 - .06), (x + .06, 1.15, s * 2.5 + .06), uvrot=True)
        for y in (.55, 1.05): k.box('ulin', (-9, y, s * 2.5 - .035), (9, y + .09, s * 2.5 + .035), uvrot=True)
        k.collide((-9, 0, s * 2.5 - .1), (9, 1.3, s * 2.5 + .1)); k.box('ulin', (-9, -.35, s * 1.8 - .15), (9, .06, s * 1.8 + .15), uvrot=True)
    for x in (-5.5, 0, 5.5): [k.cyl('ulin', (x, -4, z), (x, -.1, z), .18, .18, 8) for z in (-2, 2)]
    return k
def dermaga():
    k = K(); planks(k, -1.2, 1.2, -5, 3, .25)
    for z in (-4.6, -2, .5, 2.7): [k.cyl('ulin', (x, -3, z), (x, .9 if z < -1 else .3, z), .08, .08, 7) for x in (-1.1, 1.1)]
    return k
def pos():
    k = K(); planks(k, -1.4, 1.4, -1.2, 1.2, .55); [k.box('ulin', (x - .05, -.2, z - .05), (x + .05, 2.4, z + .05), uvrot=True) for x in (-1.35, 1.35) for z in (-1.15, 1.15)]; wall(k, 'x', -1.15, -1.35, 1.35, .55, 1.4, mat='papan', dado=0, col=(.9, .5, .45), t=.05); [wall(k, 'z', x, -1.15, 1.15, .55, 1.1, mat='papan', dado=0, col=(.95, .95, .95), t=.05) for x in (-1.35, 1.35)]; gable(k, -1.8, 1.8, -1.7, 1.8, 2.4, .7, nx=2); k.tint = (.6, .45, .3); k.cyl('ulin', (1.1, 1.5, 1.2), (1.1, 2.2, 1.2), .08, .08, 8); k.tint = PUTIH; return k
ALL = dict(kelas=(kelas, 1024, 110), kantor=(kantor, 1024, 80), perpus=(perpus, 1024, 64), rumah_pemain=(rumah_pemain, 512, 200), rumah_a=(rumah_a, 512, 48), rumah_b=(rumah_b, 512, 48), rumah_c=(rumah_c, 512, 48), rumah_rangga=(rumah_rangga, 512, 48), warung=(warung, 1024, 40), musholla=(musholla, 512, 48), kantin=(kantin, 512, 48), parkir=(parkir, 256, 48), toilet=(toilet, 256, 48), gapura=(gapura, 512, 40), jembatan=(jembatan, 512, 40), dermaga=(dermaga, 256, 40), pos=(pos, 256, 48))
def tulis(n, m):
    os.makedirs('meta', exist_ok=True); json.dump(m, open(f'meta/{n}.json', 'w'))
def info(n):
    """metadata (tabrakan, penanda) tanpa bake ulang"""
    k = ALL[n][0](); P = np.concatenate([f[1] for f in k.f]); return dict(col=k.col, mark={a: [round(float(x), 3) for x in v] for a, v in k.mark.items()}, tri=sum(len(f[1]) - 2 for f in k.f), bake=True, gi=ALL[n][1], min=P.min(0).round(2).tolist(), max=P.max(0).round(2).tolist())
if __name__ == '__main__':
    import time
    if sys.argv[1:] == ['info']: [tulis(n, info(n)) for n in ALL]; sys.exit()
    for n in sys.argv[1:] or list(ALL): t = time.time(); f, r, s = ALL[n]; m = f().export(n, bake=r, samples=s); m['gi'] = r; tulis(n, m); print(n, m['tri'], 'tri', len(m['col']), 'col', round(time.time() - t, 1), 's', flush=True)
