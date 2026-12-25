"""Tata letak desa + medan. Satu sumber kebenaran: menghasilkan data/world.json, terrain.glb, splat.png, bukit.glb, sungai."""
import json, os, math
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, distance_transform_edt, zoom
from glb import GLB
H = os.path.dirname(os.path.abspath(__file__)); OUT = H + '/../assets/env/'; META = json.load(open(OUT + 'meta.json')); r = np.random.default_rng(77)
X0, X1, Z0, Z1 = -192, 128, -100, 132  # wilayah medan
B = []  # bangunan: nama, x, z, yaw
def b(n, x, z, yaw=0, id=None): B.append(dict(n=n, p=[x, 0, z], yaw=yaw, id=id or n))
b('kelas', 0, -36); b('kantor', -26, -16, 90); b('perpus', 26, -18, -90); b('kantin', 24, 4, -90); b('parkir', -22, 6); b('toilet', 19, -38, 0); b('gapura', 0, 14)
b('warung', -70, 10.5); b('pos', -58, 26.5, 180); b('musholla', -95, 7); b('rumah_pemain', -150, 8.5); b('rumah_a', -118, 8); b('rumah_b', -130, 32, 180); b('rumah_c', -106, 32.5, 180); b('rumah_a', -82, 33, 180, 'rumah_a2'); b('rumah_b', -48, 7.5, 0, 'rumah_b2'); b('rumah_c', 44, 33, 180, 'rumah_c2'); b('rumah_rangga', 64, -36, 90); b('dermaga', 77.5, -44, -90); b('jembatan', 88, 20)
def R(yaw): a = math.radians(yaw); c, s = math.cos(a), math.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def tw(o, p): return (R(o['yaw']) @ np.array(p, float) + o['p'])
by = {o['id']: o for o in B}; L = lambda i, x, y, z: [round(float(v), 3) for v in tw(by[i], (x, y, z))]
# ---------- properti ----------
P = []; seats = []
def pr(n, x, y, z, yaw=0, amb=1., s=1., bld=None, tag=None):
    if bld: o = by[bld]; q = tw(o, (x, y, z)); x, y, z = q; yaw += o['yaw']
    P.append(dict(n=n, p=[round(float(v), 3) for v in (x, y, z)], yaw=round(yaw, 1), amb=amb, s=s, **({'tag': tag} if tag else {})))
f = .30; A = .5
for i, dx in enumerate((-.75, 1.0, 2.75)):  # bangku menghadap papan (-x)
    for j, dz in enumerate((-2.15, .1, 2.3)):
        pr('desk', dx, f, dz, 90 + r.normal(0, 1.5), A, 1, 'kelas')
        for k, s in enumerate((-.29, .29)):
            broken = (i, j, k) == (2, 0, 1); pr('chair_broken' if broken else 'chair', dx + .52 + r.normal(0, .02), f, dz + s, 90 + 180 + r.normal(0, 3), A, 1, 'kelas')
            if not broken: seats.append(dict(p=L('kelas', dx + .52, f, dz + s), yaw=-90, row=i, col=j, k=k))
pr('tdesk', -2.75, f + .12, -1.75 - .35, 90, A, 1, 'kelas', 'meja_guru'); pr('chair', -3.45, f + .12, -2.1, 90, A, 1, 'kelas'); pr('books', -2.75, f + .12 + .78, -2.4, 70, A, 1, 'kelas'); pr('papers', -2.7, f + .12 + .78, -1.9, 95, A, 1, 'kelas'); pr('bucket', 3.0, f, -2.81, 0, A, 1, 'kelas', 'ember'); pr('broom', 3.75, f, 3.3, 20, A, 1, 'kelas'); pr('shelf', 1.6, f, -3.55, 0, A, 1, 'kelas')
# ruang guru + TU
for i, (x, z, y) in enumerate(((-6.2, -2.2, 0), (-3.9, -2.2, 0), (-1.6, -2.2, 0), (-4.6, .7, 180), (-2.2, .7, 180))): pr('tdesk', x, f, z, y, A, 1, 'kantor', f'meja{i}'); pr('chair', x, f, z + (-.62 if y == 0 else .62), 0 if y == 0 else 180, A, 1, 'kantor'); pr(['papers', 'papers', 'laptop', 'papers', 'books'][i], x + .2, f + .78, z, y + 8, A, 1, 'kantor')
pr('cupboard', -7.6, f, -1.0, 90, A, 1, 'kantor'); pr('shelf', .75, f, -1.2, -90, A, 1, 'kantor'); pr('stool', -3.4, f, 2.9, 0, A, 1, 'kantor'); pr('pot', .6, f, 3.0, 0, A, 1, 'kantor')
pr('tdesk', 4.6, f, -.6, 0, A, 1, 'kantor', 'meja_tu'); pr('chair', 4.6, f, -1.25, 0, A, 1, 'kantor'); pr('laptop', 4.4, f + .78, -.6, 0, A, 1, 'kantor'); pr('papers', 5.0, f + .78, -.5, 10, A, 1, 'kantor'); pr('cupboard', 2.2, f, -3.1, 0, A, 1, 'kantor'); pr('cupboard', 3.35, f, -3.1, 0, A, 1, 'kantor'); pr('shelf', 7.6, f, -1.6, -90, A, 1, 'kantor'); pr('tdesk', 2.3, f, 1.3, 90, A, 1, 'kantor', 'meja_kepsek'); pr('chair', 1.62, f, 1.3, 90, A, 1, 'kantor'); pr('chair', 3.1, f, 1.3, -90, A, 1, 'kantor')
for x in (-6.6, -5.2, -3.8, -2.4, -1.0): pr('shelf', x, f, -3.25, 0, A, 1, 'perpus')
for x in (-5, -2.4): pr('table', x, f, -.2, 0, A, 1, 'perpus'); pr('stool', x, f, .5, 0, A, 1, 'perpus'); pr('stool', x, f, -.9, 0, A, 1, 'perpus')
for x in (-9.4, -1.0, 5.4, 8.7): pr('stool', x, f - .02, 4.2, 0, .8, 1, 'kelas')
for x in (-10.4, -2.2, 6.1, 12.2): pr('pot', x, f - .02, 5.6, 0, 1, 1, 'kelas')
pr('stool', -3.6, f - .02, 3.95, 0, .8, 1, 'kantor'); pr('stool', 2.6, f - .02, 3.95, 0, .8, 1, 'kantor')
for z in (.9, 2.0): pr('table', -1.6, .15, z, 0, .9, 1, 'kantin'); pr('stool', -1.6, .15, z + .5, 0, .9, 1, 'kantin'); pr('table', 1.7, .15, z, 0, .9, 1, 'kantin'); pr('stool', 1.7, .15, z + .5, 0, .9, 1, 'kantin')
pr('flagpole', 0, 0, -26); pr('stool', -1.6, .18, 1.95, 0, .9, 1, 'warung'); pr('table', -1.6, .18, 2.35, 0, .9, .8, 'warung')
for x, y in ((-2.6, 4), (-1.7, -3), (.9, 6)): pr('motor', x, .06, 0, y, .9, 1, 'parkir')
# rumah pemain
h = .55; pr('bed', 1.95, h, -2.0, 0, A, 1, 'rumah_pemain', 'ranjang'); pr('stove', -1.9, h, -2.8, 0, A, 1, 'rumah_pemain', 'kompor'); pr('table', 1.55, h, 1.15, 0, A, 1, 'rumah_pemain', 'meja_kerja'); pr('chair', 1.55, h, .55, 0, A, 1, 'rumah_pemain'); pr('lamp', 2.0, h + .74, 1.2, 200, A, 1, 'rumah_pemain', 'lampu'); pr('books', 1.05, h + .74, 1.2, 20, A, 1, 'rumah_pemain'); pr('papers', 1.5, h + .74, 1.12, 175, A, 1, 'rumah_pemain'); pr('cupboard', -2.35, h, -.9, 90, A, 1, 'rumah_pemain'); pr('stool', 1.2, h, 4.45, 0, .85, 1, 'rumah_pemain'); pr('pot', 2.3, h, 4.6, 0, .9, 1, 'rumah_pemain'); pr('broom', -2.5, h, 2.6, 80, A, 1, 'rumah_pemain')
pr('boat', 82.4, -.86, -50, 8); pr('boat', 82.2, -.86, -36, 176); pr('table', 72.5, 0, -40.5, 95, 1, 1, None, 'meja_ikan'); pr('fish', 72.5, .74, -40.5, 95, 1, 1.6); pr('fish', 72.45, .74, -40.9, 80, 1, 1.6); pr('bucket', 73.2, 0, -39.7, 0)
# benda keseharian
for i, x in enumerate((1.9, 2.5, 3.1, 3.7)): pr('sepeda', x, .06, .1, 8 - 5 * i, .9, 1, 'parkir')
pr('mading', -7.5, 0, 4.4, 200); pr('rambu', -26, 0, 20.4, 90); pr('rambu', 26, 0, 13.0 + 7.4, -90)
for x, z in ((-11.5, 1.5), (12.5, 3.0), (-67.4, 15.0), (-89.6, 13.0)): pr('tongsampah', x, 0, z, r.uniform(0, 90))
pr('sepeda', -114.2, 0, 13.6, 70); pr('sepeda', -133.6, 0, 27.0, 250); pr('motor', -44.2, 0, 13.4, 30)
# pagar sekolah
for x in np.arange(-33.5, 34, 3.0):
    if abs(x) > 4.0: pr('fence', x, 0, 14, 0)
for z in np.arange(-43.5, 13, 3.0): pr('fence', -35, 0, z, 90); pr('fence', 35, 0, z, 90)
for x in np.arange(-33.5, 34, 3.0): pr('fence', x, 0, -45, 0)
poles = [(x, 24.6) for x in range(-184, 124, 34) if abs(x - 88) > 9]
for x, z in poles: pr('pole', x, 0, z, 90)
# ---------- tabrakan ----------
C = []; RP = []
def addcol(m, x, y, z, yaw, s=1.):
    for c in META[m]['col']: q = R(yaw) @ (np.array(c[:3]) * s) + [x, y, z]; C.append([round(float(v), 3) for v in (*q, *(np.array(c[3:6]) * s), c[6] + yaw)])
for o in B:
    addcol(o['n'], *o['p'], o['yaw']); m = META[o['n']]['mark']
    if 'ramp0' in m: RP.append(dict(a=[round(float(v), 3) for v in tw(o, m['ramp0'])], b=[round(float(v), 3) for v in tw(o, m['ramp1'])], w=1.2))
SKIP = {'tongsampah', 'rambu', 'papers', 'books', 'laptop', 'broom', 'lamp', 'fish', 'bucket', 'pot'}
for p in P:
    if p['n'] in SKIP: continue
    if META[p['n']]['col']: addcol(p['n'], *p['p'], p['yaw'], p['s'])
    else:
        a, c = np.array(META[p['n']]['min']), np.array(META[p['n']]['max']); q = R(p['yaw']) @ ((a + c) / 2 * p['s']) + p['p']; C.append([round(float(v), 3) for v in (*q, *((c - a) * p['s'] * [.92, 1, .92]), p['yaw'])])
# batas dunia
for x, z, w, d in ((-178, 15, 1, 170), (112, 15, 1, 170), (-33, -70, 292, 1), (-33, 74, 292, 1)): C.append([x, 5, z, w, 12, d, 0])
for z in (-24, 48): C.append([80.6, 1, z + (-3 if z < 0 else 0), .5, 3, 82 if z < 0 else 50, 0])
C = [c for c in C if not (c[0] == 80.6 and c[2] < 0)]; C += [[80.6, 1, -57.5, .5, 3, 25, 0], [80.6, 1, -12.6, .5, 3, 59, 0]]
for sx, L_ in ((-1.35, 8), (1.35, 8)): C.append([80, .8, -44 + sx, 8, 1.6, .1, 0])
C.append([84.2, .8, -44, .1, 1.6, 2.6, 0])
# ---------- peta tanah ----------
S = 1024; xs = X0 + (np.arange(S) + .5) / S * (X1 - X0); zs = Z0 + (np.arange(S) + .5) / S * (Z1 - Z0); XX, ZZ = np.meshgrid(xs, zs)
def noise(sc, seed, o=4):
    q = np.random.default_rng(seed); out = 0; am = 1.
    for i in range(o): n = max(2, int(2 ** i * (X1 - X0) / sc)) + 3; out = out + am * zoom(q.normal(size=(n, n)), (S + 8) / n, order=3)[:S, :S]; am *= .5
    return out / np.std(out)
n1, n2 = noise(24, 3), noise(6, 4, 3)
seg = lambda ax, az, bx, bz: (lambda t: np.hypot(XX - (ax + t * (bx - ax)), ZZ - (az + t * (bz - az))))(np.clip(((XX - ax) * (bx - ax) + (ZZ - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2 + 1e-9), 0, 1))
def path(pts, w): d = np.min([seg(*pts[i], *pts[i + 1]) for i in range(len(pts) - 1)], 0); return np.clip(.5 + (w / 2 - d) / 1.6, 0, 1)
def rect(x0, z0, x1, z1): d = np.maximum(np.maximum(x0 - XX, XX - x1), np.maximum(z0 - ZZ, ZZ - z1)); return np.clip(.5 - d / 1.6, 0, 1)
asp = path([(X0, 20), (79.5, 20)], 5.4); asp = np.maximum(asp, path([(96.5, 20), (X1, 20)], 5.4)); hole = np.clip((n2 - 1.55) * 1.2, 0, 1) * (XX > -60) * (XX < 78); asp = asp * (1 - hole * .9)
lat = path([(X0, 20), (X1, 20)], 8.4); paths = [([(55, 20), (55, -20), (56.5, -36), (76, -44)], 3.6), ([(56.5, -36), (72, -36)], 3.), ([(0, 19), (0, 6)], 6.5), ([(0, 8), (-14, 2), (-15, -16)], 3), ([(0, 8), (15, 3), (18, -18)], 3), ([(-16, 10), (-16, 5)], 6), ([(24, 20), (24, 60)], 3.4)]
for o in B:
    if 'front' in META[o['n']]['mark']: q = tw(o, META[o['n']]['mark']['front']); paths.append(([(q[0], q[2]), (q[0], 20.)] if o['id'] != 'rumah_rangga' else [(q[0], q[2]), (56, q[2])], 1.6))
paths += [([(-70, 14), (-70, 19)], 7), ([(-95, 14), (-95, 19)], 4), ([(-58, 24), (-58, 21)], 3)]
for pt, w in paths: lat = np.maximum(lat, path(pt, w))
con = np.maximum(rect(-13, -19.5, 13, -4.5), rect(-13, -30.6, 13, -29.6))
fr = np.zeros((S, S))
for o in B:
    m = META[o['n']]; a, c = m['min'], m['max']; pts = np.array([tw(o, (x, 0, z)) for x in (a[0], c[0]) for z in (a[2], c[2])]); fr = np.maximum(fr, rect(pts[:, 0].min() + .4, pts[:, 2].min() + .4, pts[:, 0].max() - .4, pts[:, 2].max() - .4))
px = (X1 - X0) / S; ao = 1 - .55 * gaussian_filter((fr > .5).astype(float), 1.1 / px)
dirt = np.clip(gaussian_filter((fr > .5).astype(float), 1.6 / px) * 1.6, 0, 1); yard = rect(-34, -44, 34, 13) * np.clip(.45 + .3 * n1, 0, .8); lat = np.clip(np.maximum(lat, dirt * .9), 0, 1); lat = np.maximum(lat, yard * .62)
Image.fromarray((np.dstack([asp, lat * (1 - con), con, np.clip(ao, .3, 1)]) * 255).astype(np.uint8), 'RGBA').save(OUT + 'splat.png', optimize=True)
# ---------- ketinggian ----------
def height(X, Z):
    fx = lambda a, b_, v: np.clip((v - a) / (b_ - a), 0, 1); s = lambda t: t * t * (3 - 2 * t)
    und = 1.1 * np.sin(X * .045 + 1) * np.cos(Z * .06) + .6 * np.sin(X * .11) * np.sin(Z * .13 + 2); far = np.maximum(s(fx(42, 62, Z)), s(fx(-48, -66, Z))) * (1 - s(fx(66, 76, X)) * (X < 104)); h = und * far * .8 + (s(fx(60, 130, Z)) + s(fx(-64, -100, Z))) * 5.0 * (1 - s(fx(60, 78, X)) * (X < 108)) + s(fx(-172, -192, X)) * 4
    d = np.abs(X - 88 - 1.6 * np.sin(Z * .05) * (np.abs(Z - 20) > 14) * np.clip((np.abs(Z - 20) - 14) / 20, 0, 1)); riv = 1 - s(np.clip((d - 3.2) / 4.6, 0, 1)); return h * (1 - riv) - 2.6 * riv
G = 2.; nx, nz = int((X1 - X0) / G), int((Z1 - Z0) / G); gx = X0 + np.arange(nx + 1) * G; gz = Z0 + np.arange(nz + 1) * G; GX, GZ = np.meshgrid(gx, gz); HH = height(GX, GZ); e = .5; NN = np.stack([height(GX - e, GZ) - height(GX + e, GZ), np.full_like(HH, 2 * e), height(GX, GZ - e) - height(GX, GZ + e)], -1); NN /= np.linalg.norm(NN, axis=-1, keepdims=True)
g = GLB(); root = g.node('terrain'); mt = g.material('ground'); CH = 40 // 2
for i in range(0, nx, CH):
    for j in range(0, nz, CH):
        a, c = min(i + CH, nx), min(j + CH, nz); H_, GX_, GZ_, N_ = [q[j:c + 1, i:a + 1] for q in (HH, GX, GZ, NN)]; w, d = a - i + 1, c - j + 1; pos = np.stack([GX_, H_, GZ_], -1).reshape(-1, 3); uv = np.stack([(GX_ - X0) / (X1 - X0), (GZ_ - Z0) / (Z1 - Z0)], -1).reshape(-1, 2); ix = np.arange(w * d).reshape(d, w); q00, q10, q01, q11 = ix[:-1, :-1], ix[:-1, 1:], ix[1:, :-1], ix[1:, 1:]; tri = np.concatenate([np.stack([q00, q01, q10], -1).reshape(-1, 3), np.stack([q10, q01, q11], -1).reshape(-1, 3)])
        g.node(f't_{i}_{j}', root, mesh=g.mesh(f't_{i}_{j}', [dict(pos=pos, nrm=N_.reshape(-1, 3), uv=uv, uv2=None, col=None, tri=tri, mat=mt)]))
g.save(OUT + 'terrain.glb')
# bukit latar: cincin hutan bergelombang
g = GLB(); root = g.node('bukit'); mt = g.material('hutan'); m = 96; rows = [(0, 0), (1, 10), (2, 24), (3, 38), (4, 34)]; q = np.random.default_rng(5); amp = [gaussian_filter(q.normal(size=m), s, mode='wrap') for s in (2, 5)]; amp = .5 + .9 * amp[0] / np.ptp(amp[0]) + .9 * amp[1] / np.ptp(amp[1]); pos = []
for k, y in rows:
    for i in range(m + 1): t = i / m * 2 * np.pi; rad = 205 + 62 * k; pos.append((-32 + np.cos(t) * rad * 1.15, -2 + y * max(.25, amp[i % m]) * 1.5, 16 + np.sin(t) * rad))
pos = np.array(pos); tri = []
for k in range(len(rows) - 1):
    for i in range(m): a = k * (m + 1) + i; tri += [[a, a + 1, a + m + 1], [a + 1, a + m + 2, a + m + 1]]
tri = np.array(tri); n = np.zeros_like(pos); fn = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]]); tri = tri if fn[:, 1].mean() > 0 else tri[:, ::-1]; fn = np.cross(pos[tri[:, 1]] - pos[tri[:, 0]], pos[tri[:, 2]] - pos[tri[:, 0]]); [np.add.at(n, tri[:, k], fn) for k in range(3)]; n /= np.linalg.norm(n, axis=1, keepdims=True); uv = pos[:, [0, 2]] / 40.
g.node('b', root, mesh=g.mesh('bukit', [dict(pos=pos, nrm=n, uv=uv, uv2=None, col=None, tri=tri, mat=mt)])); g.save(OUT + 'bukit.glb')
# kabel listrik
g = GLB(); root = g.node('kabel'); mt = g.material('metal'); ps, tr, ns, cl = [], [], [], []
for (x0, z0), (x1, z1) in zip(poles[:-1], poles[1:]):
    for off in (-.8, 0, .8):
        t = np.linspace(0, 1, 9); y = 7.75 - 1.1 * np.sin(np.pi * t) * ((x1 - x0) / 34) ** 2
        for i in range(8):
            a0, a1 = np.array([x0 + (x1 - x0) * t[i], y[i], z0 + off]), np.array([x0 + (x1 - x0) * t[i + 1], y[i + 1], z0 + off])
            for up in (np.array([0, .014, 0]), np.array([0, 0, .014])): o = len(ps); ps += [a0 - up, a1 - up, a1 + up, a0 + up]; ns += [[0, 1, 0]] * 4; cl += [[.03] * 3] * 4; tr += [[o, o + 1, o + 2], [o, o + 2, o + 3], [o, o + 2, o + 1], [o, o + 3, o + 2]]
g.node('k', root, mesh=g.mesh('kabel', [dict(pos=np.array(ps), nrm=np.array(ns, float), uv=np.zeros((len(ps), 2)), uv2=None, col=np.array(cl), tri=np.array(tr), mat=mt)])); g.save(OUT + 'kabel.glb')
# ---------- vegetasi ----------
sp = np.asarray(Image.open(OUT + 'splat.png'), float) / 255; at = lambda x, z: sp[int(np.clip((z - Z0) / (Z1 - Z0) * S, 0, S - 1)), int(np.clip((x - X0) / (X1 - X0) * S, 0, S - 1))]
occ = distance_transform_edt(np.maximum(fr, 0) < .5) * px; dist_b = lambda x, z: occ[int(np.clip((z - Z0) / (Z1 - Z0) * S, 0, S - 1)), int(np.clip((x - X0) / (X1 - X0) * S, 0, S - 1))]
hy = lambda x, z: float(height(np.array([float(x)]), np.array([float(z)]))[0]); VG = {}
def veg(n, x, z, s=1., yaw=None, col=.22): VG.setdefault(n, []).append([round(float(v), 2) for v in (x, hy(x, z) - .03, z, r.uniform(0, 6.28) if yaw is None else yaw, s)]); C.append([round(float(x), 2), 1.5, round(float(z), 2), col * 2, 3, col * 2, 0]) if col and abs(x) < 176 and -70 < z < 74 else None
free = lambda x, z, d=2.5: at(x, z)[0] < .2 and at(x, z)[1] < .45 and at(x, z)[2] < .2 and dist_b(x, z) > d and abs(x - 88) > 9
for x in np.arange(4, 74, 8.2):  # kebun sawit di selatan
    for i, z in enumerate(np.arange(48, 128, 7.4)):
        if abs(x - 24) > 3.2: veg('oilpalm', x + (i % 2) * 4.1 + r.normal(0, .3), z + r.normal(0, .3), r.uniform(.85, 1.2), None, .3)
for x in np.arange(-182, 74, 9.):
    for i, z in enumerate(np.arange(-97, -56, 7.8)):
        if x > -60: veg('oilpalm', x + (i % 2) * 4.5 + r.normal(0, .4), z + r.normal(0, .4), r.uniform(.85, 1.2), None, .3)
for x, z, n, s in ((-10, -23, 'tree_b', .9), (11, -23.5, 'tree_a', 1.1), (-31, 9, 'tree_a', 1.15), (31, 10.5, 'tree_b', .85), (-31, -40, 'tree_b', 1), (31, -41, 'coconut', 1), (12.5, 10.5, 'tree_a', .95), (-160, 14.8, 'coconut', 1.05), (-143, 4, 'banana', 1.1), (-141.5, 6, 'banana', .9), (-157, 2, 'tree_a', 1), (-62, 6, 'tree_b', 1), (-77.5, 7, 'banana', 1), (-86, 14.5, 'coconut', .95), (-104, 14.8, 'tree_a', 1), (58, -28, 'coconut', 1), (71, -30, 'banana', 1), (70, -27.5, 'banana', .85), (75.5, -52, 'coconut', 1.1), (60, -46, 'tree_a', 1), (47, 10, 'tree_b', 1), (66, 12, 'coconut', 1), (-52, 14.6, 'coconut', .9)): veg(n, x, z, s)
def scatter(n, cnt, box, s, d, col, gap):
    pts = []; t = 0
    while len(pts) < cnt and t < cnt * 40:
        t += 1; x, z = r.uniform(box[0], box[1]), r.uniform(box[2], box[3])
        if free(x, z, d) and all((x - a) ** 2 + (z - c) ** 2 > gap * gap for a, c in pts[-400:]): pts.append((x, z)); k = r.uniform(*s); (n == 'banana' and abs(x) < 34 and -44 < z < 14) or veg(n, x, z, k, None, col)  # tidak ada pisang di halaman sekolah
TEPI = []; W_ = (-188, -40, -92, -8); S_ = (-188, -6, 42, 128); T_ = (97, 126, -95, 128)  # hutan barat laut, selatan, dan seberang sungai
scatter('meranti', 46, (-190, -64, -99, -58), (.75, 1.25), 5, .34, 7); scatter('meranti', 60, (-190, -4, 72, 131), (.75, 1.25), 5, .34, 7); scatter('meranti', 30, (99, 127, -98, 130), (.7, 1.15), 3, .34, 7); scatter('meranti', 10, (-191, -170, -60, 70), (.8, 1.1), 5, .34, 8)
for bx, n1, n2, n3 in ((W_, 34, 34, 30), (S_, 44, 40, 34), (T_, 20, 16, 14)): scatter('tree_b', n1, bx, (.8, 1.35), 5, .25, 5.5); scatter('tree_a', n2, bx, (.8, 1.45), 5, .22, 5.5); scatter('akasia', n3, bx, (.75, 1.3), 4, .18, 4.5)
scatter('tree_a', 14, (40, 76, -90, -48), (.9, 1.3), 5, .22, 8); scatter('coconut', 18, (-186, 74, 27, 44), (.85, 1.2), 4, .2, 9); scatter('banana', 34, (-184, 74, -6, 42), (.8, 1.2), 2.5, 0, 4.5)
for x, z, s in ((-98, 22.5 + 10, .9), (-38, 32, 1), (-66, -8, 1.1), (-124, -6, 1), (52, 40, 1), (73, 30, .9), (-160, 34, 1.1), (62, -62, 1)): veg('bambu', x, z, s, None, 0) if free(x, z, 2.5) else None
for x, z in ((-145.2, 13.2), (-122.5, 13), (-112.5, 5), (-126, 27.6), (-111, 28.6), (-77.6, 29.4), (-43, 12), (48.5, 29), (60, -41), (-154.5, 3.5), (-89, 3.5)): veg('pepaya', x, z, r.uniform(.85, 1.15), None, 0) if dist_b(x, z) > .5 else None
for z in np.arange(-94, 128, 2.6):   # nipah dan alang-alang di kedua tepi sungai
    for sg in (-1, 1):
        cx = 88 + (1.6 * np.sin(z * .05) * min(1, max(0, (abs(z - 20) - 14) / 20)) if abs(z - 20) > 14 else 0); x = cx + sg * r.uniform(4.6, 6.4)
        if abs(z - 20) < 6 or (sg < 0 and -55 < z < -32): continue
        if r.random() < .55: veg('nipah', x, z + r.normal(0, .5), r.uniform(.6, 1.0), None, 0)
        if r.random() < .8: veg('alang', cx + sg * r.uniform(6.2, 8.5), z, r.uniform(.8, 1.5), None, 0)
scatter('bush', 230, (-186, 126, -92, 110), (.6, 1.5), 1.2, 0, 2.2); scatter('pakis', 210, (-186, 126, -92, 110), (.7, 1.5), 1.0, 0, 1.6); scatter('keladi', 90, (-186, 80, -60, 60), (.7, 1.3), .7, 0, 1.8); scatter('alang', 900, (-188, 126, -96, 126), (.6, 1.4), 2.0, 0, 1.1)
for x_, z_a, z_b in ((-203, -30, 62), (138, -30, 62)):   # hutan menutup kedua ujung jalan
    for lap in range(3):
        for z in np.arange(z_a, z_b, 11.): tepi = (x_ - lap * 9 * (1 if x_ < 0 else -1), z + r.uniform(-3, 3)); TEPI.append([round(float(v), 2) for v in (tepi[0], 1.5 if x_ < 0 else -1.5, tepi[1], math.pi / 2 * (1 if x_ < 0 else -1), r.uniform(9, 13), r.uniform(10, 15) + 2 * lap)])
VG['alang'] = [q for q in VG['alang'] if not (-36 < q[0] < 36 and -46 < q[2] < 15)]
for x in np.arange(-34, 35, 1.1):
    for z in (13.2, -44.2):
        if abs(x) > 5 and r.random() < .6: veg('kembang' if r.random() < .55 else 'bush', x, z, r.uniform(.5, .75), None, 0)
for x in np.arange(-11.4, 11.6, 1.15): abs(x) > 1.8 and veg('kembang' if int(x * 10) % 3 else 'keladi', x, -28.9 + r.normal(0, .06), r.uniform(.42, .58), None, 0)
for z in np.arange(-22.6, -9.4, 1.2): veg('kembang', -19.6, z, r.uniform(.42, .56), None, 0) if abs(z + 16) > 1.6 else None
for o in B:   # tanaman halaman rumah warga
    if o['n'].startswith('rumah'):
        q = META[o['n']]; [veg(['kembang', 'keladi', 'pakis'][i % 3], *tw(o, (q['min'][0] + .4 + i * (q['max'][0] - q['min'][0] - .8) / 5, 0, q['max'][2] + r.uniform(.5, 1.0)))[[0, 2]], r.uniform(.5, .8), None, 0) for i in range(6) if abs(q['min'][0] + .4 + i * (q['max'][0] - q['min'][0] - .8) / 5 - q['mark'].get('ramp0', [9])[0]) > 1.3]
# garis hutan di lereng bukit: kartu lebar menghadap desa
VH = TEPI
for k0 in np.arange(-.12, 3.05, .42):
    n_ = int(34 + 9 * k0)
    for i in range(n_):
        t = (i + r.uniform(0, .8)) / n_ * 2 * np.pi; j = t / (2 * np.pi) * m; am = lambda j: max(.25, amp[int(j) % m] * (1 - j % 1) + amp[(int(j) + 1) % m] * (j % 1)); yk = np.interp(k0, [q[0] for q in rows], [q[1] for q in rows]); rad = 205 + 62 * k0
        x, z = -32 + np.cos(t) * rad * 1.15, 16 + np.sin(t) * rad; VH.append([round(float(v), 2) for v in (x, -2 + yk * am(j) * 1.5 - 2.0, z, math.atan2(-32 - x, 16 - z), r.uniform(20, 30), r.uniform(12, 19) * (1 + .12 * k0))])
gr = []
for _ in range(60000):
    x, z = r.uniform(-178, 112), r.uniform(-68, 72); q = at(x, z)
    if q[0] < .1 and q[2] < .1 and dist_b(x, z) > .3 and abs(x - 88) > 8 and r.random() < max(0, 1 - q[1] * 1.7) * (.35 if -35 < x < 35 and -45 < z < 14 else 1): gr.append([round(float(v), 2) for v in (x, hy(x, z) - .02, z, r.uniform(0, 6.28), r.uniform(.5, 1.15))])
VG['grassclump'] = gr[:30000]
# ---------- graf jalan NPC ----------
N = {}; E = []
def nd(k, x, z, y=0.): N[k] = [round(float(x), 2), round(float(y), 3), round(float(z), 2)]
def ln(*k): [E.append([a, c]) for a, c in zip(k[:-1], k[1:])]
for i, x in enumerate(range(-172, 80, 12)): nd(f'r{i}', x, 17.0)
nr = len(range(-172, 80, 12)); ln(*[f'r{i}' for i in range(nr)]); near = lambda x: f'r{int(np.clip(round((x + 172) / 12), 0, nr - 1))}'
nd('gate', 0, 12.5); nd('gate_o', 0, 17); ln('gate_o', near(0)); ln('gate_o', near(-4)); ln('gate', 'gate_o'); nd('yard', 0, 4); nd('yardw', -14, 0); nd('yarde', 16, 0); ln('gate', 'yard', 'yardw'); ln('yard', 'yarde'); nd('cw', -14.5, -21); nd('ce', 14.5, -21); nd('cn', 0, -22); nd('cs', 0, -3); ln('yardw', 'cw', 'cn', 'ce', 'yarde'); ln('yard', 'cs'); ln('cs', 'cn'); ln('yardw', 'cs', 'yarde'); nd('court', 0, -12); ln('cs', 'court', 'cn')
nd('flag', 0, -23.5); ln('flag', 'cn'); nd('kv0', -2.95, -28.6); nd('kv1', -2.95, -30.5, .28); ln('cn', 'kv0', 'kv1')
for i, x in enumerate((-10.95, -2.95, 3.4, 10.95)): nd(f'v{i}', x, -31.2, .28)
ln('v0', 'v1', 'v2', 'v3'); ln('kv1', 'v1'); nd('k_in', -2.95, -33.4, .30); nd('k_out', -2.95, -31.6, .28); ln('v1', 'k_out', 'k_in'); nd('k_front', -2.0, -34.2, .30); ln('k_in', 'k_front')
nd('teach', *[L('kelas', -3.1, 0, .9)[i] for i in (0, 2)], .42); ln('k_front', 'teach'); nd('teach2', *[L('kelas', -3.1, 0, -.9)[i] for i in (0, 2)], .42); ln('teach', 'teach2')
for c, z in enumerate((-1.02, 1.2, 3.25)):
    for rr, x in enumerate((-1.6, .2, 1.95, 3.55)): nd(f'a{c}_{rr}', *[L('kelas', x, 0, z)[i] for i in (0, 2)], .30)
    ln(*[f'a{c}_{rr}' for rr in range(4)])
ln('k_front', 'a2_0'); ln('k_front', 'a1_0'); ln('a0_0', 'a1_0', 'a2_0')
nd('ov0', *[L('kantor', -6.95, 0, 7.2)[i] for i in (0, 2)]); nd('ov1', *[L('kantor', -6.95, 0, 5.2)[i] for i in (0, 2)], .28); nd('og', *[L('kantor', -6.95, 0, 4.3)[i] for i in (0, 2)], .28); nd('og_in', *[L('kantor', -6.95, 0, 2.6)[i] for i in (0, 2)], .30); nd('og_mid', *[L('kantor', -6.0, 0, -.7)[i] for i in (0, 2)], .30); nd('og_mid2', *[L('kantor', -3.2, 0, -.75)[i] for i in (0, 2)], .30); nd('og_c', *[L('kantor', -4.2, 0, 2.2)[i] for i in (0, 2)], .30); ln('ov0', 'ov1', 'og', 'og_in', 'og_mid', 'og_mid2'); ln('og_in', 'og_c')
nd('ot', *[L('kantor', 6.95, 0, 4.3)[i] for i in (0, 2)], .28); nd('om', *[L('kantor', 0, 0, 4.7)[i] for i in (0, 2)], .28); ln('ov1', 'om', 'ot'); nd('ot_in', *[L('kantor', 6.95, 0, 2.6)[i] for i in (0, 2)], .30); nd('tu_front', *[L('kantor', 5.6, 0, .9)[i] for i in (0, 2)], .30); ln('ot', 'ot_in', 'tu_front'); nd('tu_k', -23.1, -18.4, .30); nd('tu_k2', -23.2, -17.55, .30); ln('ot_in', 'tu_k', 'tu_k2'); ln('ov0', 'yardw'); ln('ov0', 'cw')
nd('lb0', *[L('perpus', -6.45, 0, 7.0)[i] for i in (0, 2)]); nd('lb1', *[L('perpus', -6.45, 0, 4.6)[i] for i in (0, 2)], .28); nd('lb_in', *[L('perpus', -6.45, 0, 1.6)[i] for i in (0, 2)], .30); ln('lb0', 'lb1', 'lb_in'); ln('lb0', 'ce'); ln('lb0', 'yarde')
nd('kt', *[L('kantin', .53, 0, 3.6)[i] for i in (0, 2)]); nd('kt1', *[L('kantin', .53, 0, .2)[i] for i in (0, 2)], .15); ln('yarde', 'kt', 'kt1'); nd('park', -16, 6); ln('yardw', 'park')
nd('wr', -70.6, 14.4); nd('wr1', -70.6, 12.6, .18); ln(near(-70), 'wr', 'wr1'); nd('ms', -95, 14.2); ln(near(-95), 'ms')
for o in B:
    m = META[o['n']]['mark']
    if 'front' in m and o['id'] != 'rumah_rangga':
        k = o['id']; q = [tw(o, m[a]) for a in ('front', 'ramp0', 'ramp1', 'door')]; [nd(f'{k}_{i}', a[0], a[2], a[1]) for i, a in enumerate(q)]; ln(*[f'{k}_{i}' for i in range(4)]); s = 1 if o['yaw'] == 0 else -1
        if s > 0: nd(f'{k}_j', q[0][0], 17.0); ln(f'{k}_0', f'{k}_j', near(q[0][0]))
        else: nd(f'{k}_j', q[0][0], 23.6); nd(f'{k}_x', q[0][0], 17.0); ln(f'{k}_0', f'{k}_j', f'{k}_x', near(q[0][0]))
m = META['rumah_pemain']['mark']; o = by['rumah_pemain']; q = tw(o, m['in']); nd('rp_in', q[0], q[2], q[1]); ln('rumah_pemain_3', 'rp_in'); nd('rp_c', -150.2, 9.0, .55); ln('rp_in', 'rp_c'); nd('rp_n', -150.2, 7.2, .55); ln('rp_c', 'rp_n')
o = by['rumah_rangga']; m = META['rumah_rangga']['mark']; q = [tw(o, m[a]) for a in ('front', 'ramp0', 'ramp1', 'door')]; [nd(f'rg_{i}', a[0], a[2], a[1]) for i, a in enumerate(q)]; ln('rg_0', 'rg_1', 'rg_2', 'rg_3')
for i, (x, z) in enumerate(((55, 17), (55, 4), (55, -10), (55, -24), (56, -40.5), (66, -42.5), (71.3, -42.5))): nd(f'l{i}', x, z)
ln(*[f'l{i}' for i in range(7)]); ln(near(55), 'l0'); ln('l6', 'rg_0'); nd('jetty', 77, -44, .25); nd('fishtable', 71.6, -40.5); ln('l6', 'jetty'); ln('l6', 'fishtable')
z_ = lambda i, x, z, w, d, y0, y1, n, amb: dict(n=n, c=L(i, x, (y0 + y1) / 2, z), s=[w, y1 - y0, d], yaw=by[i]['yaw'], amb=amb)
zones = [z_('kelas', 0, 0, 7.9, 7.4, 0, 3.6, 'Kelas VIII-B', .55), z_('kelas', 0, 4.8, 24, 2.1, 0, 3.4, 'Teras kelas', .8), z_('kantor', -3.5, 0, 8.9, 6.9, 0, 3.6, 'Ruang Guru', .5), z_('kantor', 4.5, 0, 6.9, 6.9, 0, 3.6, 'Tata Usaha', .5), z_('kantor', 0, 4.5, 16, 2.1, 0, 3.4, 'Teras kantor', .8), z_('perpus', -4, 0, 6.9, 6.9, 0, 3.6, 'Perpustakaan', .5), z_('rumah_pemain', 0, 0, 5.3, 6.3, .3, 3.3, 'Rumah kontrakan', .5), z_('rumah_pemain', 0, 4.1, 5.4, 1.7, .3, 3.3, 'Teras rumah', .85), z_('warung', 0, 1, 6, 3, 0, 3, 'Warung Acil Imah', .85), z_('kantin', 0, 0, 6.8, 5, 0, 3, 'Kantin', .85)]
areas = [dict(n='SMP7', r=[-35, -45, 35, 15]), dict(n='Tepian Sungai', r=[50, -70, 82, -20]), dict(n='Warung Acil Imah', r=[-76, 6, -64, 18]), dict(n='Musholla Al-Ikhlas', r=[-101, 0, -89, 16]), dict(n='Kebun Sawit', r=[0, 42, 78, 74]), dict(n='Jembatan Ulin', r=[78, 14, 98, 26]), dict(n='Desa Sotek', r=[-180, -70, 112, 74])]
marks = {}
for o in B:
    for k, v in META[o['n']]['mark'].items(): marks[f"{o['id']}.{k}"] = [round(float(x), 3) for x in tw(o, v)]
marks['flag'] = [0, 8.0, -26]
json.dump(dict(b=B, props=P, seats=seats, col=C, ramp=RP, veg=VG, hutan=VH, nodes=N, edges=E, zones=zones, areas=areas, marks=marks, h=dict(x0=X0, z0=Z0, g=G, nx=nx + 1, nz=nz + 1)), open(H + '/../data/world.json', 'w'), separators=(',', ':'))
HH.astype('<f4').tofile(H + '/../data/height.bin')
print(len(B), 'bangunan', len(P), 'properti', len(C), 'tabrakan', {k: len(v) for k, v in VG.items()}, len(N), 'simpul', len(E), 'sisi', 'json', os.path.getsize(H + '/../data/world.json') // 1024, 'KB')
