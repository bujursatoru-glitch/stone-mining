"""Pahat: bentuk bervolume dirasterkan langsung ke pixel art.

Setiap benda disusun dari segitiga (kapsul, elips, kotak, putaran, atap). Kamera miring seperti
RPG tampak atas. Terang dihitung dari satu matahari di kiri atas lalu dibulatkan ke ramp warna,
jadi hasilnya pixel art asli: tanpa anti-alias, garis tepi 1 px, dan ukuran pixel yang sama di
semua benda. Butuh numpy, numba, dan Pillow (hanya saat membangun gambar).
"""
import math
import numpy as np
from numba import njit
from px import Cv, INK, mix, rgb, ramp, vnoise

PITCH = math.radians(28)
SUN = np.array([-.52, -.50, .70]); SUN = SUN / np.linalg.norm(SUN)
CP, SP = math.cos(PITCH), math.sin(PITCH)


# ------------------------------------------------------------------ putaran
def rz(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1.]])


def rx(a):
    """Miring ke depan (arah depan = -y) untuk a positif."""
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def ry(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def basis(d):
    """Matriks yang sumbu z-nya sejajar d."""
    d = np.asarray(d, float); n = np.linalg.norm(d)
    d = d / n if n > 1e-6 else np.array([0, 0, 1.])
    a = np.array([1., 0, 0]) if abs(d[0]) < .9 else np.array([0, 1., 0])
    x = np.cross(a, d); x /= np.linalg.norm(x)
    return np.stack([x, np.cross(d, x), d], 1)


# ------------------------------------------------------------------ bahan
class Bahan:
    """ramp gelap ke terang; tekstur(u, v, x, y, z) mengembalikan geseran tingkat terang."""
    def __init__(self, rp, tekstur=None, dasar=0., kuat=1., datar=False, dither=0., garis=1., teduh=1.):
        self.ramp = [rgb(c) if isinstance(c, str) else tuple(c) for c in (ramp(rp) if isinstance(rp, str) else rp)]
        self.tekstur, self.dasar, self.kuat, self.datar, self.dither, self.garis, self.teduh = tekstur, dasar, kuat, datar, dither, garis, teduh


def kain(c, n=5):
    """Ramp 5 warna dari satu warna: bayangan condong ke biru, terang condong ke kuning."""
    c = rgb(c) if isinstance(c, str) else c
    return [mix(c, (22, 20, 44), .66), mix(c, (30, 28, 58), .40), mix(c, (40, 34, 58), .14), mix(c, (255, 236, 190), .16), mix(c, (255, 244, 212), .38)]


# ------------------------------------------------------------------ bentuk
class Bentuk:
    def __init__(self):
        self.t = []; self.mt = []; self.pt = []; self.bahan = []; self._id = {}
        self.part = 0
        self.M = np.eye(3); self.o = np.zeros(3)

    def mat(self, b):
        k = id(b)
        if k not in self._id:
            self._id[k] = len(self.bahan); self.bahan.append(b)
        return self._id[k]

    def bagian(self):
        self.part += 1
        return self.part

    def _add(self, P, N, UV, F, b, part=None):
        """P,N (n,3) UV (n,2) F (m,3)"""
        P = P @ self.M.T + self.o; N = N @ self.M.T
        T = np.concatenate([P, N, UV], 1)[F].reshape(len(F), 24)
        self.t.append(T); m = self.mat(b)
        self.mt.append(np.full(len(F), m, np.int32)); self.pt.append(np.full(len(F), self.part if part is None else part, np.int32))

    def putar(self, prof, a, d, b, seg=14, sq=1., uk=1.):
        """Benda putar: prof = [(jarak sepanjang sumbu, jari-jari)], pangkal a, arah d. sq memipihkan sumbu kedua."""
        B = basis(d) if np.ndim(d) == 1 else np.asarray(d)
        th = np.linspace(0, 2 * math.pi, seg + 1)
        prof = np.asarray(prof, float); n = len(prof)
        dz = np.gradient(prof[:, 0]) if n > 2 else np.full(n, prof[-1, 0] - prof[0, 0])
        dr = np.gradient(prof[:, 1]) if n > 2 else np.full(n, prof[-1, 1] - prof[0, 1])
        P, N, U = [], [], []
        for i in range(n):
            z, r = prof[i]
            c, s = np.cos(th), np.sin(th)
            P.append(np.stack([r * c, r * s * sq, np.full(seg + 1, z)], 1))
            nn = np.stack([c * dz[i], s * dz[i] / max(sq, .2), np.full(seg + 1, -dr[i])], 1)
            nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9
            N.append(nn); U.append(np.stack([th / (2 * math.pi) * uk, np.full(seg + 1, z)], 1))
        P = np.concatenate(P); N = np.concatenate(N); U = np.concatenate(U)
        F = []
        for i in range(n - 1):
            for j in range(seg):
                q = i * (seg + 1) + j
                F += [(q, q + 1, q + seg + 1), (q + 1, q + seg + 2, q + seg + 1)]
        self._add(P @ B.T + np.asarray(a, float), N @ B.T, U, np.array(F), b)

    def kapsul(self, a, c, ra, rb, b, seg=12):
        a, c = np.asarray(a, float), np.asarray(c, float); L = np.linalg.norm(c - a)
        q = [math.pi / 2 * k / 3 for k in range(4)]
        prof = [(-ra * math.cos(k), max(.01, ra * math.sin(k))) for k in q] + [(L + rb * math.sin(k), max(.01, rb * math.cos(k))) for k in q]
        self.putar(prof, a, c - a if L > 1e-3 else (0, 0, 1), b, seg)

    def elips(self, c, r, b, R=None, seg=16, m=9):
        R = np.eye(3) if R is None else R
        ph = np.linspace(0, math.pi, m); th = np.linspace(0, 2 * math.pi, seg + 1)
        ph, th = np.meshgrid(ph, th, indexing='ij')
        S = np.stack([np.sin(ph) * np.cos(th), np.sin(ph) * np.sin(th), np.cos(ph)], -1).reshape(-1, 3)
        r = np.asarray(r, float); N = S / r; N /= np.linalg.norm(N, axis=1, keepdims=True)
        F = [(i * (seg + 1) + j, i * (seg + 1) + j + 1, (i + 1) * (seg + 1) + j) for i in range(m - 1) for j in range(seg)] + \
            [(i * (seg + 1) + j + 1, (i + 1) * (seg + 1) + j + 1, (i + 1) * (seg + 1) + j) for i in range(m - 1) for j in range(seg)]
        U = np.stack([th.ravel() / (2 * math.pi), ph.ravel() / math.pi], 1)
        self._add((S * r) @ R.T + np.asarray(c, float), N @ R.T, U, np.array(F), b)

    def segi(self, pts, b, uv=None, n=None):
        """Bidang datar cembung (searah jarum jam atau tidak, dua sisi terlihat)."""
        P = np.asarray(pts, float)
        if n is None:
            n = np.cross(P[1] - P[0], P[-1] - P[0]); n = n / (np.linalg.norm(n) + 1e-9)
        N = np.repeat(np.asarray(n, float)[None], len(P), 0)
        if uv is None:
            e = P[1] - P[0]; e = e / (np.linalg.norm(e) + 1e-9); f = np.cross(n, e)
            uv = np.stack([(P - P[0]) @ e, (P - P[0]) @ f], 1)
        self._add(P, N, np.asarray(uv, float), np.array([(0, i, i + 1) for i in range(1, len(P) - 1)]), b)

    def kotak(self, c, s, b, R=None, atas=None, sisi=None):
        """Kotak berpusat c dengan ukuran s. uv dalam satuan pixel dari sudut."""
        R = np.eye(3) if R is None else R
        c = np.asarray(c, float); hx, hy, hz = [q / 2 for q in s]
        def f(p, n, bb):
            P = np.array(p, float)
            e = {0: (1, 2), 1: (0, 2), 2: (0, 1)}[int(np.argmax(np.abs(n)))]
            uv = P[:, e] + np.array([(hx, hy, hz)[e[0]], (hx, hy, hz)[e[1]]])
            self._add(P @ R.T + c, np.repeat((R @ np.array(n, float))[None], 4, 0), uv, np.array([(0, 1, 2), (0, 2, 3)]), bb)
        f([(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)], (0, -1, 0), b)
        f([(-hx, hy, -hz), (hx, hy, -hz), (hx, hy, hz), (-hx, hy, hz)], (0, 1, 0), b)
        f([(-hx, -hy, -hz), (-hx, hy, -hz), (-hx, hy, hz), (-hx, -hy, hz)], (-1, 0, 0), sisi or b)
        f([(hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz), (hx, -hy, hz)], (1, 0, 0), sisi or b)
        f([(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)], (0, 0, 1), atas or b)
        f([(-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz)], (0, 0, -1), b)

    def silinder(self, a, c, r, b, seg=16, tutup=None):
        a, c = np.asarray(a, float), np.asarray(c, float); d = c - a; L = np.linalg.norm(d)
        self.putar([(0, r), (L, r)], a, d, b, seg)
        t = tutup or b
        B = basis(d); th = np.linspace(0, 2 * math.pi, seg + 1)[:-1]
        ring = np.stack([np.cos(th) * r, np.sin(th) * r, np.zeros(seg)], 1)
        uv = np.stack([np.cos(th) * r, np.sin(th) * r], 1)
        self.segi(ring @ B.T + a, t, uv, -B[:, 2]); self.segi(ring @ B.T + c, t, uv, B[:, 2])

    def loft(self, rings, b, seg=16):
        """rings = [(pusat, R 3x3, rx, ry)] dari bawah ke atas."""
        th = np.linspace(0, 2 * math.pi, seg + 1); P, N, U = [], [], []
        zc = 0
        for i, (c, R, a, bb) in enumerate(rings):
            p = np.stack([np.cos(th) * a, np.sin(th) * bb, np.zeros(seg + 1)], 1) @ R.T + np.asarray(c, float)
            P.append(p)
            if i: zc += np.linalg.norm(np.asarray(c) - np.asarray(rings[i - 1][0]))
            U.append(np.stack([th / (2 * math.pi), np.full(seg + 1, zc)], 1))
        P = np.array(P)
        for i in range(len(rings)):
            c, R, a, bb = rings[i]
            up = P[min(i + 1, len(rings) - 1)] - P[max(i - 1, 0)]
            tg = np.stack([-np.sin(th) * a, np.cos(th) * bb, np.zeros(seg + 1)], 1) @ R.T
            n = np.cross(tg, up); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
            N.append(n)
        F = []
        for i in range(len(rings) - 1):
            for j in range(seg):
                q = i * (seg + 1) + j
                F += [(q, q + 1, q + seg + 1), (q + 1, q + seg + 2, q + seg + 1)]
        self._add(P.reshape(-1, 3), np.concatenate(N), np.concatenate(U), np.array(F), b)
        c, R, a, bb = rings[-1]
        self.segi(P[-1][:-1], b, None, R[:, 2]); self.segi(P[0][:-1], b, None, -rings[0][1][:, 2])

    def gabung(self, o, M=None, at=(0, 0, 0)):
        """Tempelkan bentuk lain dengan putaran M dan geseran at."""
        M = np.eye(3) if M is None else M
        for T, m, p in zip(o.t, o.mt, o.pt):
            T = T.copy().reshape(-1, 8); T[:, :3] = T[:, :3] @ M.T + np.asarray(at, float); T[:, 3:6] = T[:, 3:6] @ M.T
            self.t.append(T.reshape(-1, 24)); self.mt.append(np.array([self.mat(o.bahan[k]) for k in m], np.int32)); self.pt.append(p + self.part + 1)
        self.part += o.part + 2


@njit(cache=True)
def _raster(T, mt, pt, V, ox, oy, W, H, Z, B, I, P):
    """V = matriks 3x3 (kanan, atas, ke arah kamera)."""
    for k in range(T.shape[0]):
        sx = np.empty(3); sy = np.empty(3); sz = np.empty(3)
        for i in range(3):
            x, y, z = T[k, i * 8], T[k, i * 8 + 1], T[k, i * 8 + 2]
            sx[i] = ox + V[0, 0] * x + V[0, 1] * y + V[0, 2] * z
            sy[i] = oy - (V[1, 0] * x + V[1, 1] * y + V[1, 2] * z)
            sz[i] = V[2, 0] * x + V[2, 1] * y + V[2, 2] * z
        den = (sy[1] - sy[2]) * (sx[0] - sx[2]) + (sx[2] - sx[1]) * (sy[0] - sy[2])
        if abs(den) < 1e-9:
            continue
        x0 = max(0, int(math.floor(min(sx[0], sx[1], sx[2]) - .5))); x1 = min(W - 1, int(math.ceil(max(sx[0], sx[1], sx[2]))))
        y0 = max(0, int(math.floor(min(sy[0], sy[1], sy[2]) - .5))); y1 = min(H - 1, int(math.ceil(max(sy[0], sy[1], sy[2]))))
        for yy in range(y0, y1 + 1):
            for xx in range(x0, x1 + 1):
                px, py = xx + .5, yy + .5
                a = ((sy[1] - sy[2]) * (px - sx[2]) + (sx[2] - sx[1]) * (py - sy[2])) / den
                b = ((sy[2] - sy[0]) * (px - sx[2]) + (sx[0] - sx[2]) * (py - sy[2])) / den
                c = 1 - a - b
                if a < -1e-6 or b < -1e-6 or c < -1e-6:
                    continue
                z = a * sz[0] + b * sz[1] + c * sz[2]
                if z > Z[yy, xx]:
                    Z[yy, xx] = z; I[yy, xx] = mt[k]; P[yy, xx] = pt[k]
                    for j in range(8):
                        B[yy, xx, j] = a * T[k, j] + b * T[k, 8 + j] + c * T[k, 16 + j]


@njit(cache=True)
def _depth(T, V, ox, oy, W, H, Z):
    for k in range(T.shape[0]):
        sx = np.empty(3); sy = np.empty(3); sz = np.empty(3)
        for i in range(3):
            x, y, z = T[k, i * 8], T[k, i * 8 + 1], T[k, i * 8 + 2]
            sx[i] = ox + V[0, 0] * x + V[0, 1] * y + V[0, 2] * z
            sy[i] = oy - (V[1, 0] * x + V[1, 1] * y + V[1, 2] * z)
            sz[i] = V[2, 0] * x + V[2, 1] * y + V[2, 2] * z
        den = (sy[1] - sy[2]) * (sx[0] - sx[2]) + (sx[2] - sx[1]) * (sy[0] - sy[2])
        if abs(den) < 1e-9:
            continue
        for yy in range(max(0, int(min(sy[0], sy[1], sy[2]) - .5)), min(H - 1, int(max(sy[0], sy[1], sy[2])) + 1) + 1):
            for xx in range(max(0, int(min(sx[0], sx[1], sx[2]) - .5)), min(W - 1, int(max(sx[0], sx[1], sx[2])) + 1) + 1):
                px, py = xx + .5, yy + .5
                a = ((sy[1] - sy[2]) * (px - sx[2]) + (sx[2] - sx[1]) * (py - sy[2])) / den
                b = ((sy[2] - sy[0]) * (px - sx[2]) + (sx[0] - sx[2]) * (py - sy[2])) / den
                c = 1 - a - b
                if a < -.02 or b < -.02 or c < -.02:
                    continue
                z = a * sz[0] + b * sz[1] + c * sz[2]
                if z > Z[yy, xx]:
                    Z[yy, xx] = z


BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16. - .47


class Hasil:
    pass


def rupa(bt, W, H, ox, oy, yaw=0., garis=True, bayang=True, tepi=.30, tajam=1.5, pitch=None):
    """Raster menjadi Cv. (ox, oy) = letak titik asal (kaki) di kanvas."""
    cp, sp = (CP, SP) if pitch is None else (math.cos(pitch), math.sin(pitch))
    T = np.concatenate(bt.t).copy(); mt = np.concatenate(bt.mt); pt = np.concatenate(bt.pt)
    R = rz(yaw); Q = T.reshape(-1, 8); Q[:, :3] = Q[:, :3] @ R.T; Q[:, 3:6] = Q[:, 3:6] @ R.T
    V = np.array([[1, 0, 0], [0, sp, cp], [0, -cp, sp]], float)
    Z = np.full((H, W), -1e9); B = np.zeros((H, W, 8)); I = np.full((H, W), -1, np.int32); P = np.full((H, W), -1, np.int32)
    _raster(T, mt, pt, V, float(ox), float(oy), W, H, Z, B, I, P)
    # buang pixel yang hanya menempel di satu sisi: siluet jadi bersih
    for _ in range(2):
        m = I >= 0; q = np.pad(m, 1).astype(int); I[m & (q[:-2, 1:-1] + q[2:, 1:-1] + q[1:-1, :-2] + q[1:-1, 2:] <= 1)] = -1
    m = I >= 0; P[~m] = -1; Z[~m] = -1e9
    N = B[..., 3:6]; N = N / (np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9)
    # balikkan normal yang membelakangi kamera
    back = (N @ V[2]) < 0; N[back] *= -1
    nl = N @ SUN
    lit = np.ones((H, W))
    if bayang:
        s = SUN; r = np.cross([0, 0, 1.], s); r /= np.linalg.norm(r); u = np.cross(s, r)
        L = np.stack([r, u, s]); k = 1.0; S = int(max(W, H) * 2.0)
        sz = np.full((S, S), -1e9); _depth(T, L * np.array([[k], [k], [1]]), S / 2, S * .62, S, S, sz)
        pos = B[..., :3] + N * 1.1
        lx = (pos @ L[0] * k + S / 2).astype(int).clip(0, S - 1); ly = (S * .62 - pos @ L[1] * k).astype(int).clip(0, S - 1)
        lit = np.where(sz[ly, lx] > pos @ L[2] + 1.0, 0., 1.)
    f = 1.05 + 2.75 * np.clip(nl, 0, 1) * (.30 + .70 * lit) + .55 * np.clip(N[..., 2], 0, 1) - .55 * np.clip(-nl, 0, 1)
    # garis dalam: bagian yang tertutup bagian lain di depannya
    pad = np.pad(Z, 1, constant_values=-1e9); pp = np.pad(P, 1, constant_values=-1)
    edge = np.zeros((H, W), bool)
    for dy, dx in ((0, 1), (2, 1), (1, 0), (1, 2)):
        zz = pad[dy:dy + H, dx:dx + W]; qq = pp[dy:dy + H, dx:dx + W]
        edge |= m & (qq >= 0) & (qq != P) & (zz - Z > tajam)
    out = np.zeros((H, W, 4), np.uint8); lvl = np.zeros((H, W))
    ys, xs = np.mgrid[0:H, 0:W]; bay = BAYER[ys % 4, xs % 4]
    for i, b in enumerate(bt.bahan):
        k = I == i
        if not k.any(): continue
        if b.teduh < 1: f[k] += 2.75 * np.clip(nl[k], 0, 1) * .70 * (1 - lit[k]) * (1 - b.teduh)
        g = (f[k] if not b.datar else np.full(k.sum(), 3.0 - (1 - lit[k]) * 1.1)) * b.kuat + b.dasar
        if b.tekstur is not None:
            g = g + b.tekstur(B[..., 6][k], B[..., 7][k], B[..., 0][k], B[..., 1][k], B[..., 2][k])
        g = g - edge[k] * 1.5 * b.garis + bay[k] * b.dither
        n = len(b.ramp); q = np.clip(np.floor(g * (n / 5.)), 0, n - 1).astype(int)
        lvl[k] = q; out[k, :3] = np.array(b.ramp, np.uint8)[q]; out[k, 3] = 255
    cv = Cv(W, H); cv.setarr(out)
    h = Hasil(); h.lvl, h.bahan, h.tepi = lvl.astype(int), bt.bahan, tepi
    if garis:
        garis_luar(cv, bt, I, tepi)
    h.bt = bt; h.cv, h.Z, h.I, h.P, h.V, h.R, h.ox, h.oy = cv, Z, I, P, V, R, ox, oy
    h.titik = lambda p: (ox + V[0] @ (R @ np.asarray(p, float)), oy - V[1] @ (R @ np.asarray(p, float)), V[2] @ (R @ np.asarray(p, float)))
    return h


def garis_luar(cv, bt, I, k):
    """Garis tepi berwarna: warna tergelap bahan tetangga, dicampur tinta."""
    A = cv.arr(); H, W = I.shape
    p = np.pad(I, 1, constant_values=-1); e = np.full((H, W), -1, np.int32)
    for dy, dx in ((2, 1), (1, 2), (1, 0), (0, 1)):
        q = p[dy:dy + H, dx:dx + W]; e = np.where((I < 0) & (e < 0) & (q >= 0), q, e)
    for i, b in enumerate(bt.bahan):
        m = e == i
        if m.any(): A[m] = (*mix(b.ramp[0], INK, 1 - k), 255)
    cv.setarr(A)


def daunkan(h, mats, rnd, n=.10, tumpah=.5, bentuk=((0, 0), (1, 0), (0, 1))):
    """Taburkan gugus daun kecil pada bahan daun: tekstur rimbun dan siluet tidak licin. Dipanggil sebelum garis_luar."""
    A = h.cv.arr(); ids = [i for i, b in enumerate(h.bahan) if any(b is m for m in mats)]; m = np.isin(h.I, ids); ys, xs = np.where(m); H, W = m.shape
    if len(xs) == 0: return
    POLA = (((0, 0), (1, 0), (0, 1)), ((0, 0), (1, 1), (1, 0)), ((0, 0), (-1, 1), (0, 1), (1, 0)), ((0, 0), (1, -1), (2, -1)), ((0, 0), (0, 1), (1, 2)))
    for _ in range(int(len(xs) * n)):
        k = rnd.randrange(len(xs)); x, y = int(xs[k]), int(ys[k]); i = h.I[y, x]; b = h.bahan[i]; l = h.lvl[y, x] + rnd.choice((1, 1, 1, -1, -1, 2)); c = b.ramp[max(0, min(len(b.ramp) - 1, l))]
        for dx, dy in rnd.choice(POLA):
            xx, yy = x + dx, y + dy
            if 0 <= xx < W and 0 <= yy < H and (h.I[yy, xx] in ids or (h.I[yy, xx] < 0 and rnd.random() < tumpah)): A[yy, xx] = (*c, 255); h.I[yy, xx] = i
    h.cv.setarr(A)
