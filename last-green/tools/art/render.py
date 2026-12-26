"""Renderer sprite LAST GREEN.

Semua karakter, robot, properti, dan bangunan dirakit dari bentuk 3D sederhana, disinari dari arah yang sama
(kiri atas depan), lalu diubah menjadi pixel-art: satu warna ramp per piksel, garis luar gelap, garis dalam di
batas kedalaman. Karena itu cahaya, garis, dan palet selalu cocok satu sama lain.

Koordinat dunia: x ke kanan, y ke arah penonton (selatan), z ke atas. 1 unit = 1 piksel.
"""
import ctypes, os, subprocess, tempfile, hashlib
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))


def _lib():
    src = os.path.join(HERE, "rast.c")
    tag = hashlib.md5(open(src, "rb").read()).hexdigest()[:10]
    so = os.path.join(tempfile.gettempdir(), f"lastgreen_rast_{tag}.so")
    if not os.path.exists(so):
        tmp = so + f".{os.getpid()}"
        subprocess.check_call(["gcc", "-O3", "-march=native", "-ffast-math", "-shared", "-fPIC", "-o", tmp, src, "-lm"])
        os.replace(tmp, so)
    return ctypes.CDLL(so)


LIB = _lib()
P = lambda a: a.ctypes.data_as(ctypes.c_void_p)


# ---------------------------------------------------------------- matriks
def T(x=0, y=0, z=0):
    m = np.eye(4); m[:3, 3] = (x, y, z); return m


def S(x=1, y=None, z=None):
    y = x if y is None else y; z = x if z is None else z
    return np.diag([x, y, z, 1.0])


def R(axis, deg):
    a = np.radians(deg); c, s = np.cos(a), np.sin(a); m = np.eye(4)
    i, j = {"x": (1, 2), "y": (2, 0), "z": (0, 1)}[axis]
    m[i, i] = c; m[i, j] = -s; m[j, i] = s; m[j, j] = c
    return m


# ---------------------------------------------------------------- warna
def hexc(h):
    h = h.lstrip("#"); return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32)


def mix(a, b, t):
    return hexc(a) * (1 - t) + hexc(b) * t


INK = "#15131f"
MATS = {}
MAT_LIST = [None]


def mat(name, ramp, **kw):
    """ramp: gelap -> terang (4-6 warna). kw: moss, noise, pattern, spec, bias, emit, line."""
    m = dict(name=name, ramp=np.array([hexc(c) for c in ramp]), moss=0.0, noise=0.0, pattern=None, spec=0.0, bias=0.0,
             emit=False, line=mix(ramp[0], INK, 0.62), gain=1.0, rust=0.0, dither=0.0)
    if "line" in kw:
        kw["line"] = hexc(kw["line"])
    m.update(kw)
    if name in MATS:
        m["id"] = MATS[name]["id"]; MAT_LIST[m["id"]] = m
    else:
        m["id"] = len(MAT_LIST); MAT_LIST.append(m)
    MATS[name] = m
    return name


# ---------------------------------------------------------------- mesh
class Mesh:
    """Kumpulan segitiga. part memisahkan garis dalam: dua part berbeda diberi garis bila kedalamannya beda."""

    def __init__(self):
        self.v, self.n, self.o, self.t, self.m, self.p = [], [], [], [], [], []
        self.count = 0; self.parts = 0

    def new_part(self):
        self.parts += 1; return self.parts

    def add(self, geo, material, M=None, part=None, flip=False):
        v, n, t = geo
        M = np.eye(4) if M is None else M
        vv = v @ M[:3, :3].T + M[:3, 3]
        ni = np.linalg.inv(M[:3, :3]).T
        nn = n @ ni.T; nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9
        self.v.append(vv); self.n.append(-nn if flip else nn)
        sc = np.sqrt((M[:3, :3] ** 2).sum(0)); self.o.append(v * sc)
        self.t.append(t + self.count); self.count += len(v)
        pid = self.new_part() if part is None else part
        self.m.append(np.full(len(t), MATS[material]["id"], np.int32)); self.p.append(np.full(len(t), pid, np.int32))
        return pid

    def merge(self, other, M=None):
        M = np.eye(4) if M is None else M
        ni = np.linalg.inv(M[:3, :3]).T; base = self.parts
        for v, n, o, t, m, p in zip(other.v, other.n, other.o, other.t, other.m, other.p):
            self.v.append(v @ M[:3, :3].T + M[:3, 3]); nn = n @ ni.T
            self.n.append(nn / (np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9)); self.o.append(o)
            self.t.append(t + self.count); self.m.append(m); self.p.append(p + base)
        self.count += other.count; self.parts += other.parts

    def arrays(self):
        return (np.concatenate(self.v), np.concatenate(self.n), np.concatenate(self.o), np.concatenate(self.t).astype(np.int32),
                np.concatenate(self.m), np.concatenate(self.p))


_cache = {}


def cached(f):
    def g(*a, **k):
        key = (f.__name__, a, tuple(sorted(k.items())))
        if key not in _cache: _cache[key] = f(*a, **k)
        return _cache[key]
    return g


def _grid(nu, nv):
    i, j = np.meshgrid(np.arange(nu - 1), np.arange(nv - 1), indexing="ij")
    a = (i * nv + j).ravel(); b = a + 1; c = a + nv; d = c + 1
    return np.concatenate([np.stack([a, c, b], 1), np.stack([b, c, d], 1)])


@cached
def ball(nu=14, nv=18):
    u = np.linspace(0, np.pi, nu); w = np.linspace(0, 2 * np.pi, nv)
    U, W_ = np.meshgrid(u, w, indexing="ij")
    v = np.stack([np.sin(U) * np.cos(W_), np.sin(U) * np.sin(W_), np.cos(U)], -1).reshape(-1, 3)
    return v, v.copy(), _grid(nu, nv)


def _tube(pts, rads, nv=12, flat=1.0, cap=True):
    """Tabung mengikuti titik; rads = jari-jari tiap titik; flat = pipih pada sumbu kedua."""
    pts = np.asarray(pts, float); rads = np.asarray(rads, float)
    n = len(pts); tan = np.gradient(pts, axis=0); tan /= np.linalg.norm(tan, axis=1, keepdims=True) + 1e-9
    ref = np.array([0, 1.0, 0]) if abs(tan[0][1]) < 0.9 else np.array([1.0, 0, 0])
    V, N = [], []; a = np.linspace(0, 2 * np.pi, nv); s = np.cross(ref, tan[0])
    for i in range(n):
        s = s - tan[i] * (s @ tan[i])  # kerangka dibawa sejajar agar tabung tidak terpuntir
        if np.linalg.norm(s) < 1e-4: s = np.cross(tan[i], [0.3, .5, .8])
        s /= np.linalg.norm(s); b = np.cross(tan[i], s)
        ring = np.outer(np.cos(a), s) + np.outer(np.sin(a), b) * flat
        nr = np.outer(np.cos(a), s) + np.outer(np.sin(a), b) / max(flat, .15); nr /= np.linalg.norm(nr, axis=1, keepdims=True) + 1e-9
        V.append(pts[i] + ring * rads[i]); N.append(nr)
    t = _grid(n, nv); V = np.concatenate(V); N = np.concatenate(N)
    if cap:
        for end, sgn in ((0, -1), (n - 1, 1)):
            base = len(V); ring = V[end * nv:(end + 1) * nv]
            V = np.concatenate([V, ring, pts[end][None]]); N = np.concatenate([N, np.repeat(tan[end][None] * sgn, nv + 1, 0)])
            k = np.arange(nv - 1); t = np.concatenate([t, np.stack([base + k, base + k + 1, np.full(nv - 1, base + nv)], 1)])
    return V, N, t


def tube(pts, rads, nv=12, flat=1.0, cap=True):
    return _tube(pts, rads, nv, flat, cap)


@cached
def limb(r1, r2, length, nv=12):
    """Kapsul meruncing dari titik nol ke -z sepanjang length."""
    pts, rads = [], []
    for a in np.linspace(90, 0, 5): pts.append((0, 0, r1 * np.sin(np.radians(a)))); rads.append(max(r1 * np.cos(np.radians(a)), .01))
    for a in np.linspace(0, 90, 5): pts.append((0, 0, -length - r2 * np.sin(np.radians(a)))); rads.append(max(r2 * np.cos(np.radians(a)), .01))
    v, n, t = _tube(pts, rads, nv, 1.0, False)
    c = np.where(v[:, 2:3] > 0, 0, np.where(v[:, 2:3] < -length, -length, v[:, 2:3]))
    n = v - np.concatenate([np.zeros((len(v), 2)), c], 1); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    return v, n, t


@cached
def box():
    """Kubus satuan berpusat di (0,0,0.5): alas di z=0."""
    V, N, t = [], [], []
    for ax in range(3):
        for s in (-1, 1):
            u = [i for i in range(3) if i != ax]; b = len(V)
            for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                p = np.zeros(3); p[ax] = s * .5; p[u[0]] = a * .5; p[u[1]] = c * .5; V.append(p)
                q = np.zeros(3); q[ax] = s; N.append(q)
            t += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
    V = np.array(V); V[:, 2] += .5
    return V, np.array(N), np.array(t)


def lathe(profile, nv=16, flat=1.0):
    """Putar profil [(r, z), ...] mengelilingi sumbu z."""
    p = np.asarray(profile, float); a = np.linspace(0, 2 * np.pi, nv)
    d = np.gradient(p, axis=0); nr = np.stack([-d[:, 1], d[:, 0]], 1); nr /= np.linalg.norm(nr, axis=1, keepdims=True) + 1e-9
    if nr[:, 0].sum() < 0: nr = -nr
    V = np.stack([np.outer(p[:, 0], np.cos(a)), np.outer(p[:, 0], np.sin(a)) * flat, np.repeat(p[:, 1:2], nv, 1)], -1).reshape(-1, 3)
    N = np.stack([np.outer(nr[:, 0], np.cos(a)), np.outer(nr[:, 0], np.sin(a)), np.repeat(nr[:, 1:2], nv, 1)], -1).reshape(-1, 3)
    return V, N, _grid(len(p), nv)


@cached
def cyl(nv=18):
    """Silinder satuan r=1, z 0..1, bertutup."""
    v, n, t = _tube([(0, 0, 0), (0, 0, 1)], [1, 1], nv, 1.0, True)
    return v, n, t


def poly(points, normal=None):
    """Bidang datar (dua sisi) dari titik-titik cembung."""
    v = np.asarray(points, float); n = np.cross(v[1] - v[0], v[2] - v[0]); n /= np.linalg.norm(n) + 1e-9
    if normal is not None: n = np.asarray(normal, float) / np.linalg.norm(normal)
    k = np.arange(1, len(v) - 1)
    return v, np.repeat(n[None], len(v), 0), np.stack([np.zeros_like(k), k, k + 1], 1)


def sheet(rows):
    """Kain: grid titik (baris x kolom x 3) dengan normal halus."""
    g = np.asarray(rows, float); du = np.gradient(g, axis=0); dv = np.gradient(g, axis=1)
    n = np.cross(du, dv); n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-9
    return g.reshape(-1, 3), n.reshape(-1, 3), _grid(g.shape[0], g.shape[1])


def two_sided(geo):
    v, n, t = geo; return v, n, t


# ---------------------------------------------------------------- derau
def _hash(ix, iy, iz, seed):
    h = (ix * 374761393 + iy * 668265263 + iz * 2147483647 + seed * 1274126177) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535.0


def noise3(x, y, z, seed=0):
    x = np.asarray(x, float); y = np.asarray(y, float); z = np.asarray(z, float)
    ix, iy, iz = (np.floor(q).astype(np.int64) for q in (x, y, z)); fx, fy, fz = x - ix, y - iy, z - iz
    fx, fy, fz = (f * f * (3 - 2 * f) for f in (fx, fy, fz)); out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (fx if dx else 1 - fx) * (fy if dy else 1 - fy) * (fz if dz else 1 - fz)
                out = out + w * _hash(ix + dx, iy + dy, iz + dz, seed)
    return out


def fbm(x, y, z, seed=0, oct=3):
    s = 0; a = .5; f = 1.0; tot = 0
    for i in range(oct): s = s + a * noise3(x * f, y * f, z * f, seed + i * 17); tot += a; a *= .5; f *= 2.03
    return s / tot


# ---------------------------------------------------------------- render
LIGHT = np.array([-0.52, 0.50, 0.78]); LIGHT = LIGHT / np.linalg.norm(LIGHT)
MOSS = np.array([hexc(c) for c in ("#1c3329", "#294a31", "#3d6538", "#588040", "#7f9f4d")])
RUST = np.array([hexc(c) for c in ("#3a1f1f", "#5c2f26", "#87452b", "#b0653a", "#cf8a52")])
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - .47


def camera(kind):
    """Kembalikan (ky, kz, dy, dz): layar_y = y*ky - z*kz, kedalaman = y*dy + z*dz."""
    if kind == "char":
        th = np.radians(24); return np.sin(th), np.cos(th) * 1.04, np.cos(th), np.sin(th)
    return 1.0, 1.0, .7071, .7071  # oblique 1:1: muka depan dan atap tidak terpotong


def render(mesh, w, h, ox, oy, cam="prop", space="world", SSAA=4, min_cov=7, outline=True, inner=1.6, shadow=True, ground_shadow=False,
           seed=0, moss_boost=0.0, post=None, light=None, return_info=False, ambient=.30, soft=1.0, flash=False):
    """ox, oy = posisi titik asal dunia pada kanvas."""
    L = LIGHT if light is None else np.asarray(light, float) / np.linalg.norm(light)
    v, n, o, t, m, p = mesh.arrays()
    ky, kz, dy, dz = camera(cam); W, H = w * SSAA, h * SSAA
    if space == "object":  # pola karat/lumut menempel pada bagian badan, tidak bergeser saat bergerak
        pv = np.zeros(len(v)); pv[t.ravel()] = np.repeat(p, 3); o = o + np.stack([pv * 13.7, pv * 7.3, pv * 3.1], 1)
    else: o = v
    if ground_shadow:
        b = len(v); g = np.array([[-900, -900, 0], [900, -900, 0], [900, 900, 0], [-900, 900, 0]], float)
        v = np.concatenate([v, g]); n = np.concatenate([n, np.tile([0, 0, 1.0], (4, 1))]); o = np.concatenate([o, g])
        t = np.concatenate([t, np.array([[b, b + 1, b + 2], [b, b + 2, b + 3]], np.int32)])
        m = np.concatenate([m, np.array([1023, 1023], np.int32)]); p = np.concatenate([p, np.array([1, 1], np.int32)])
    scr = np.stack([(v[:, 0] + ox) * SSAA, (v[:, 1] * ky - v[:, 2] * kz + oy) * SSAA, v[:, 1] * dy + v[:, 2] * dz], 1).astype(np.float32)
    att = np.concatenate([n, v, o], 1).astype(np.float32)
    # normal menghadap penonton
    vd = np.array([0, dy, dz]); back = (att[:, :3] @ vd) < -.05
    att[back, :3] *= -1
    t = np.ascontiguousarray(t, np.int32); m = np.ascontiguousarray(m, np.int32); p = np.ascontiguousarray(p, np.int32)
    zb = np.full(W * H, -1e9, np.float32); mb = np.zeros(W * H, np.int32); pb = np.zeros(W * H, np.int32); ab = np.zeros((W * H, 9), np.float32)
    LIB.raster(P(scr), P(att), P(t), P(m), P(p), len(t), W, H, P(zb), P(mb), P(pb), P(ab))
    sh = np.ones(W * H, np.float32)
    if shadow:
        up = np.array([0, 0, 1.0]); sx = np.cross(up, L); sx /= np.linalg.norm(sx); sy = np.cross(L, sx)
        solid = m != 1023; vs = v[np.unique(t[solid])]
        a, bb = vs @ sx, vs @ sy; pad = 2; k = 3.0 if w < 130 else 2.0
        SW, SH = int((a.max() - a.min() + 2 * pad) * k) + 1, int((bb.max() - bb.min() + 2 * pad) * k) + 1
        lv = np.stack([(v @ sx - a.min() + pad) * k, (v @ sy - bb.min() + pad) * k, v @ L], 1).astype(np.float32)
        ts = np.ascontiguousarray(t[solid], np.int32); lz = np.full(SW * SH, -1e9, np.float32)
        LIB.raster(P(lv), None, P(ts), None, None, len(ts), SW, SH, P(lz), None, None, None)
        idx = np.nonzero(mb)[0]; pos = ab[idx, 3:6].astype(float) + ab[idx, :3] * .8
        u, q, d = (pos @ sx - a.min() + pad) * k, (pos @ sy - bb.min() + pad) * k, pos @ L
        lit = np.zeros(len(idx), np.float32)
        for jx, jy in ((-.6, -.4), (.5, -.6), (.6, .5), (-.4, .6)):
            ui = (u + jx * soft).astype(int); qi = (q + jy * soft).astype(int); ok = (ui >= 0) & (qi >= 0) & (ui < SW) & (qi < SH)
            z = np.full(len(idx), -1e9); z[ok] = lz[qi[ok] * SW + ui[ok]]
            lit += (d >= z - .9) * .25
        sh[idx] = lit
    om = np.zeros(w * h, np.int32); op = np.zeros(w * h, np.int32); oz = np.zeros(w * h, np.float32); oa = np.zeros((w * h, 9), np.float32)
    osh = np.zeros(w * h, np.float32); cov = np.zeros(w * h, np.int32)
    LIB.resolve(W, H, SSAA, P(zb), P(mb), P(pb), P(ab), P(sh), min_cov, P(om), P(op), P(oz), P(oa), P(osh), P(cov))
    M = om.reshape(h, w); PT = op.reshape(h, w); Z = oz.reshape(h, w); A = oa.reshape(h, w, 9); SHD = osh.reshape(h, w)
    N = A[..., :3]; N = N / (np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9); O = A[..., 6:]
    img = np.zeros((h, w, 4), np.float32)
    ground = M == 1023
    if ground_shadow:
        s = ground & (SHD < .5); img[s] = (16, 14, 32, 92); M = np.where(ground, 0, M)
    diff = np.clip(N @ L, 0, 1); lit = ambient + (1 - ambient) * diff * (.28 + .72 * SHD) + (.10 * np.clip(N[..., 2], 0, 1) if cam == "char" else -.13 * np.clip(N[..., 2], 0, 1) ** 2)
    vdir = np.array([0, dy, dz]); half = L + vdir; half = half / np.linalg.norm(half); spec = np.clip(N @ half, 0, 1) ** 22 * SHD
    yy, xx = np.mgrid[0:h, 0:w]; bay = BAYER[yy % 4, xx % 4]
    tone = np.zeros((h, w), np.float32); line = np.zeros((h, w, 3), np.float32)
    for mid in np.unique(M):
        if mid <= 0: continue
        mt = MAT_LIST[mid]; k = M == mid; r = mt["ramp"]; nl = len(r)
        ox_, oy_, oz_ = O[k][:, 0], O[k][:, 1], O[k][:, 2]; nn = N[k]
        if mt["emit"]:
            q = np.clip((.35 + .65 * lit[k]) * nl, 0, nl - 1).astype(int); img[k, :3] = r[q]; img[k, 3] = 255; line[k] = mt["line"]; tone[k] = 1; continue
        l = lit[k] * mt["gain"] + mt["bias"] + mt["spec"] * spec[k]
        if mt["noise"]: l = l + (fbm(ox_ * .22, oy_ * .22, oz_ * .22, seed + 5) - .5) * mt["noise"] * 2
        if mt["pattern"]: l = l + PATTERNS[mt["pattern"]](ox_, oy_, oz_, nn, seed)
        if mt["dither"]: l = l + bay[k] * mt["dither"]
        q = np.clip(np.floor(l * nl), 0, nl - 1).astype(int); col = r[q]
        if mt["rust"]:
            f = fbm(ox_ * .16, oy_ * .16, oz_ * .13, seed + 41, 4) + (.10 * (1 - np.clip(nn[:, 2], 0, 1)) if space == "world" else .05); z = f > 1 - mt["rust"]
            col = np.where(z[:, None], RUST[np.clip(q * 5 // nl, 0, 4)], col)
        ms = mt["moss"] and mt["moss"] + moss_boost
        if ms:
            f = fbm(ox_ * .11, oy_ * .11, oz_ * .11, seed + 90, 4) + .22 * np.clip(nn[:, 2], 0, 1) - .10; z = f > 1 - ms
            q2 = np.clip(q * 5 // nl + (f > 1 - ms + .10).astype(int), 0, 4); col = np.where(z[:, None], MOSS[q2], col)
        img[k, :3] = col; img[k, 3] = 255; line[k] = mt["line"]; tone[k] = l
    filled = M > 0
    if inner:
        dark = np.zeros((h, w), bool)
        for ax, sgn in ((0, 1), (0, -1), (1, 1), (1, -1)):
            Pn = np.roll(PT, sgn, ax); Zn = np.roll(Z, sgn, ax); Fn = np.roll(filled, sgn, ax)
            dark |= filled & Fn & (Pn != PT) & (Zn - Z > inner)
        for mid in np.unique(M[dark]) if dark.any() else []:
            k = dark & (M == mid); img[k, :3] = MAT_LIST[mid]["ramp"][0] * .55 + MAT_LIST[mid]["line"] * .45
    if post: post(img, dict(M=M, PT=PT, Z=Z, N=N, O=O, tone=tone))
    if outline:
        fl = filled; out = np.zeros((h, w), bool); col = np.zeros((h, w, 3), np.float32)
        for ax, sgn in ((0, -1), (1, 1), (1, -1), (0, 1)):
            f2 = np.roll(fl, sgn, ax).copy()
            if ax == 0: f2[-1 if sgn == -1 else 0] = False
            else: f2[:, -1 if sgn == -1 else 0] = False
            e = f2 & ~fl & ~out; out |= e; col[e] = np.roll(line, sgn, ax)[e]
        img[out, :3] = col[out]; img[out, 3] = 255
    a = np.clip(img, 0, 255).astype(np.uint8)
    return (a, dict(M=M, PT=PT, Z=Z, N=N, O=O)) if return_info else a


# ---------------------------------------------------------------- pola permukaan (mengubah terang, bukan bentuk)
def _brick(x, y, z, n, s):
    top = n[:, 2] > .6; u = np.where(np.abs(n[:, 0]) > .6, y, x); v = np.where(top, y, z)
    row = np.floor(v / 4); mortar = (np.mod(v, 4) < 1) | (np.mod(u + (row % 2) * 4, 8) < 1)
    return np.where(mortar, -.16, (_hash(np.floor((u + (row % 2) * 4) / 8).astype(np.int64), row.astype(np.int64), 0 * row.astype(np.int64), s) - .5) * .16)


def _plaster(x, y, z, n, s):
    u = np.where(np.abs(n[:, 0]) > .6, y, x)
    stain = fbm(u * .05, z * .02, y * 0, s + 3, 3); drip = noise3(u * .45, z * .03, y * 0, s + 9)
    return np.where(stain > .56, -.13, 0) + np.where((drip > .72) & (stain > .42), -.12, 0) + np.where(z < 9, -.12, 0) * (noise3(u * .3, z * .3, 0 * u, s) > .35)


def _corr(x, y, z, n, s):
    u = np.where(np.abs(n[:, 0]) > .6, y, x); return np.where(np.mod(u, 4) < 1, -.20, np.where(np.mod(u, 4) < 2, .08, 0))


def _slat(x, y, z, n, s):
    return np.where(np.mod(z, 4) < 1, -.22, np.where(np.mod(z, 4) >= 3, .07, 0))


def _tiles(x, y, z, n, s):
    row = np.floor(y / 5); return np.where(np.mod(y, 5) < 1, -.18, 0) + np.where(np.mod(x + (row % 2) * 4, 8) < 1, -.12, 0)


def _wood(x, y, z, n, s):
    top = n[:, 2] > .6; u = np.where(top, y, z); g = noise3(x * .12, y * .5, z * .9, s + 2)
    return np.where(np.mod(u, 6) < 1, -.20, 0) + np.where(g > .66, -.08, 0)


def _plank(x, y, z, n, s):
    u = np.where(np.abs(n[:, 0]) > .6, y, x); return np.where(np.mod(u, 6) < 1, -.20, 0) + np.where(noise3(u * .8, y * .1, z * .1, s) > .68, -.09, 0)


def _panel(x, y, z, n, s):
    u = np.where(np.abs(n[:, 0]) > .6, y, x); v = np.where(n[:, 2] > .6, y, z)
    return np.where((np.mod(u, 12) < 1) | (np.mod(v, 12) < 1), -.18, 0)


def _concrete(x, y, z, n, s):
    f = fbm(x * .09, y * .09, z * .09, s + 7, 4); c = np.abs(fbm(x * .06, y * .06, z * .06, s + 23, 3) - .5)
    return np.where(f > .6, -.10, np.where(f < .38, .07, 0)) + np.where(c < .008, -.25, 0)


def _leaf(x, y, z, n, s):
    return (_hash(np.floor(x / 2).astype(np.int64), np.floor(y / 2).astype(np.int64), np.floor(z / 2).astype(np.int64), s) - .5) * .42


def _fabric(x, y, z, n, s):
    return np.where(np.mod(x, 10) < 5, .10, -.10)


PATTERNS = dict(brick=_brick, plaster=_plaster, corr=_corr, slat=_slat, tiles=_tiles, wood=_wood, plank=_plank, panel=_panel, concrete=_concrete, leaf=_leaf,
                stripe=_fabric)


# ---------------------------------------------------------------- alat gambar
def save(arr, path):
    os.makedirs(os.path.dirname(path), exist_ok=True); Image.fromarray(arr, "RGBA").save(path, optimize=True)


def trim_box(arr):
    ys, xs = np.nonzero(arr[..., 3]); return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def contact(images, path, zoom=4, cols=8, bg=(74, 92, 78)):
    w = max(i.shape[1] for i in images); h = max(i.shape[0] for i in images); rows = (len(images) + cols - 1) // cols
    c = Image.new("RGBA", (cols * w, rows * h), bg + (255,))
    for k, i in enumerate(images): im = Image.fromarray(i, "RGBA"); c.paste(im, ((k % cols) * w, (k // cols) * h), im)
    os.makedirs(os.path.dirname(path), exist_ok=True); c.resize((c.width * zoom, c.height * zoom), Image.NEAREST).save(path)
