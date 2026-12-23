"""Melukis tanah seluruh peta pada pixel penuh, tanpa petak berulang. Dipakai oleh denah.py.

Alfa menyimpan air: 255 tanah kering, 201..250 cekungan yang tergenang saat basah, 100..190 air (190 dangkal, 100 dalam).
"""
import math, random
import numpy as np
from numba import njit, prange
from px import ramp, rgb, mix

RUMPUT, HUTAN, KEBUN, JALAN, SETAPAK, HALAMAN, ASPAL, PAVING, BETON, SAWAH, PASIR, AIR, TEBING, PEMATANG, KERIKIL, LUMPUR, KERING, DASAR = range(18)
WARNA = {
    RUMPUT: '2c4128 3a5533 4b6b3d 5f8148 799957 97b06b b5c686', KERING: '40472b 555c37 6c7345 868b54 a2a167 bdb67f d3c99a',
    HUTAN: '1d2a1c 283a25 36492c 475a34 5c6a3c 78794a 97905e', KEBUN: '332619 463322 5b432b 715637 8a6c46 a48559 bd9f70',
    JALAN: '50291c 6b3723 87482c a25c38 b97448 cb8d5e dba87a', SETAPAK: '4f3a28 684e34 826442 9a7a52 b09065 c4a77c d6bd96',
    HALAMAN: '4d3c2b 665038 7f6648 967b58 ac9169 c1a87f d3be99', ASPAL: '2f3236 3b3f43 474c50 555a5d 656a6c 7a7e7e 92958f',
    PAVING: '4f433b 6a5a4d 85725f 9c8872 b19d86 c5b39c d8c9b4', BETON: '5a5d58 73766f 8b8d84 a0a197 b3b3a8 c5c4b8 d6d4c8',
    SAWAH: '2b3a2a 3c4d32 53633c 6d7a48 8a9156 a7a768 c4bd80', PASIR: '6b5a40 877252 a28b66 b9a37b ccb891 dccba8 eadcc0',
    AIR: '3a3a2a 4a4a34 5b5a3f 6c6a4a 7d7a57 8e8a66 9e9a76', TEBING: '2f231d 46332a 5f4738 7a5e48 95785c b09474 c9b090',
    PEMATANG: '3a3a22 4e5230 656c3e 7f874d 9ba060 b7b878 cfcd94', KERIKIL: '4a4038 61554a 7a6c5e 928473 a99b88 beb19e d1c6b4', LUMPUR: '3a251c 4d3226 614131 76523e 8b664e a07c62 b59478',
    DASAR: '1f1e20 2f2c2c 433d39 5b5148 756859 90806c ab9a83'}
RP = np.array([ramp(WARNA[i]) for i in range(18)], np.uint8)


@njit(cache=True)
def _h(x, y, s):
    n = (x * 374761393 + y * 668265263 + s * 1274126177) & 0xffffffff; n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff; return ((n ^ (n >> 16)) & 0xffff) / 65535.


@njit(parallel=True, cache=True)
def derau(W, H, c, s, ox=0, oy=0):
    o = np.empty((H, W), np.float32)
    for y in prange(H):
        fy = (y + oy) / c; iy = int(math.floor(fy)); v = fy - iy; v = v * v * (3 - 2 * v)
        for x in range(W):
            fx = (x + ox) / c; ix = int(math.floor(fx)); u = fx - ix; u = u * u * (3 - 2 * u); a = _h(ix, iy, s); b = _h(ix + 1, iy, s); d = _h(ix, iy + 1, s); e = _h(ix + 1, iy + 1, s); o[y, x] = (a + (b - a) * u) * (1 - v) + (d + (e - d) * u) * v
    return o


@njit(parallel=True, cache=True)
def putih(W, H, s, ox=0, oy=0):
    o = np.empty((H, W), np.float32)
    for y in prange(H):
        for x in range(W): o[y, x] = _h(x + ox, y + oy, s)
    return o


@njit(cache=True)
def jejak(D, T, S, P, R):
    """Jarak, simpangan, dan panjang tempuh ke garis patah P (titik rapat). Hanya di dalam jarak R."""
    H, W = D.shape; s0 = 0.
    for i in range(len(P) - 1):
        ax, ay, bx, by = P[i, 0], P[i, 1], P[i + 1, 0], P[i + 1, 1]; dx, dy = bx - ax, by - ay; L = math.hypot(dx, dy)
        if L < 1e-6: continue
        for y in range(max(0, int(min(ay, by) - R)), min(H, int(max(ay, by) + R) + 1)):
            for x in range(max(0, int(min(ax, bx) - R)), min(W, int(max(ax, bx) + R) + 1)):
                t = ((x - ax) * dx + (y - ay) * dy) / (L * L); t = 0. if t < 0 else (1. if t > 1 else t); ex, ey = x - ax - dx * t, y - ay - dy * t; d = math.hypot(ex, ey)
                if d < D[y, x]: D[y, x] = d; T[y, x] = (ex * dy - ey * dx) / L; S[y, x] = s0 + t * L
        s0 += L


@njit(cache=True)
def turun(M):
    """Untuk tiap pixel: jarak ke pixel True terdekat di atasnya (kolom yang sama)."""
    H, W = M.shape; o = np.full((H, W), 999, np.int16)
    for x in range(W):
        d = 999
        for y in range(H):
            d = 0 if M[y, x] else min(999, d + 1); o[y, x] = d
    return o


@njit(cache=True)
def samping(M, r):
    H, W = M.shape; o = np.zeros((H, W), np.bool_)
    for y in range(H):
        for x in range(W):
            if not M[y, x]:
                for k in range(1, r + 1):
                    if (x >= k and M[y, x - k]) or (x + k < W and M[y, x + k]) or (y + k < H and M[y + k, x]): o[y, x] = True; break
    return o


CAP = {      # bentuk cap: [dx, dy, tambah tingkat]
    'rumput': [[(0, 0, 1), (-1, -1, 1), (-1, -2, 2), (1, -1, 1), (1, -2, 2), (0, 1, -1), (-1, 1, -1), (1, 1, -1)], [(0, 0, 1), (0, -1, 1), (0, -2, 2), (-2, 0, 1), (-2, -1, 2), (2, 0, 1), (2, -1, 2), (-1, 1, -1), (0, 1, -2), (1, 1, -1)], [(0, 0, 1), (1, -1, 2), (2, 0, 1), (3, -1, 1), (1, 1, -1), (2, 1, -1)]],
    'daun': [[(0, 0, 2), (1, 0, 2), (0, 1, -1), (1, 1, -1)], [(0, 0, 2), (1, -1, 3), (0, 1, -1)], [(0, 0, 1), (1, 0, 2), (2, -1, 2), (1, 1, -1), (2, 1, -1)]],
    'batu': [[(0, 0, 2), (1, 0, 1), (0, 1, -1), (1, 1, -2)], [(0, 0, 2), (1, 0, 2), (2, 0, 1), (0, 1, 0), (1, 1, 0), (2, 1, -1), (0, 2, -2), (1, 2, -2), (2, 2, -2)], [(0, 0, 2), (0, 1, -2)]],
    'retak': [[(0, 0, -1), (1, 1, -1), (2, 1, -1), (3, 2, -1), (4, 2, -1)], [(0, 0, -1), (0, 1, -1), (1, 2, -1), (1, 3, -1)]],
}


@njit(cache=True)
def _cap(L, K, xs, ys, tab, n, ox, oy, s):
    H, W = L.shape
    for i in range(len(xs)):
        q = int(_h(xs[i] + ox, ys[i] + oy, s) * 9973) % len(n); m = K[ys[i], xs[i]]
        for j in range(n[q]):
            x = xs[i] + tab[q, j, 0]; y = ys[i] + tab[q, j, 1]
            if 0 <= x < W and 0 <= y < H and K[y, x] == m: L[y, x] += tab[q, j, 2]


def cap(B, L, K, jenis, rapat, s):
    """Taburkan cap dengan peluang per pixel `rapat`. Letaknya tetap menurut koordinat dunia."""
    m = B.putih(s) < rapat; ys, xs = np.nonzero(m); C = CAP[jenis]; n = np.array([len(c) for c in C]); tab = np.zeros((len(C), n.max(), 3), np.int64)
    for i, c in enumerate(C): tab[i, :len(c)] = c
    _cap(L, K, xs, ys, tab, n, B.ox, B.oy, s + 1)


def garis_pelepah(L, K, x, y, a, p):
    """Pelepah kering di gawangan mati."""
    c, s = math.cos(a), math.sin(a) * .55
    for i in range(p):
        px, py = x + c * (i - p / 2), y + s * (i - p / 2); u = i / p; w = int(5 * math.sin(math.pi * min(1, .15 + u)) + 1)
        for q in range(-w, w + 1):
            xx, yy = int(px - s * q * 1.2 + abs(q) * c * .7), int(py + c * q * .62 + abs(q) * s * .7)
            if 0 <= yy < L.shape[0] and 0 <= xx < L.shape[1] and K[yy, xx] == KEBUN and (q == 0 or (i + abs(q)) % 3 != 0): L[yy, xx] = 5.2 if q == 0 else (3.9 + (i % 2) * .7 if q < 0 else 2.9)
        yy, xx = int(py + 3), int(px)
        if 0 <= yy < L.shape[0] and 0 <= xx < L.shape[1] and K[yy, xx] == KEBUN and L[yy, xx] < 3.2: L[yy, xx] -= .8


def rapat(P, langkah=6.):
    """Kurva halus lewat titik kendali (Catmull-Rom), dalam pixel."""
    P = [np.asarray(p, float) * 32 for p in P]; P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; o = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]; n = max(2, int(np.linalg.norm(c - b) / langkah))
        for k in range(n): t = k / n; o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    o.append(P[-2]); return np.array(o)


def bulat(xx, yy, x0, y0, x1, y1, r):
    """SDF kotak bersudut bulat, satuan pixel (negatif di dalam)."""
    cx, cy, hx, hy = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2 - r, (y1 - y0) / 2 - r; dx, dy = np.abs(xx - cx) - hx, np.abs(yy - cy) - hy
    return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - r


class Bumi:
    """Satu jendela tanah: W x H pixel mulai dari pixel dunia (ox, oy). Semua derau memakai koordinat dunia, jadi jendela yang bersebelahan menyambung."""
    def __init__(self, W, H, ox=0, oy=0):
        self.W, self.H, self.ox, self.oy = W, H, ox, oy; self.K = np.zeros((H, W), np.uint8); self.n3, self.n7, self.n18, self.n60, self.n200 = (self.derau(c, s) for c, s in ((3.2, 1), (7, 2), (19, 3), (62, 4), (230, 5))); self.p = self.putih(9)
        self.gel = (self.n18 - .5) * 14 + (self.n7 - .5) * 7 + (self.n60 - .5) * 10      # tepi tidak rata
        self.D = {}; self.lubang = np.zeros((H, W), np.float32); self.L = None; self.garis = []; self.simpang = []

    def derau(self, c, s): return derau(self.W, self.H, c, s, self.ox, self.oy)
    def putih(self, s): return putih(self.W, self.H, s, self.ox, self.oy)
    def kena(self, x0, y0, x1, y1, m=0): return x1 + m > self.ox and x0 - m < self.ox + self.W and y1 + m > self.oy and y0 - m < self.oy + self.H

    def kotak(self, x0, y0, x1, y1, m=60):
        x0, x1, y0, y1 = x0 - self.ox, x1 - self.ox, y0 - self.oy, y1 - self.oy; X0, Y0 = min(self.W, max(0, int(math.floor(x0 - m)))), min(self.H, max(0, int(math.floor(y0 - m)))); X1, Y1 = max(X0, min(self.W, int(x1 + m))), max(Y0, min(self.H, int(y1 + m))); yy, xx = np.mgrid[Y0:Y1, X0:X1].astype(np.float32); return (slice(Y0, Y1), slice(X0, X1)), xx + self.ox, yy + self.oy

    def bidang(self, x0, y0, x1, y1, bahan, r=30, gel=1., hanya=None):
        """Isi kotak (petak) dengan tepi bergelombang."""
        s, xx, yy = self.kotak(x0 * 32, y0 * 32, x1 * 32, y1 * 32); m = bulat(xx, yy, x0 * 32, y0 * 32, x1 * 32, y1 * 32, r) + self.gel[s] * gel < 0
        if hanya is not None: m &= np.isin(self.K[s], hanya)
        self.K[s][m] = bahan; return s, m

    def jalan(self, nama, garis, R=90):
        """garis: daftar titik kendali. Simpan medan jaraknya."""
        D = np.full((self.H, self.W), 1e4, np.float32); T = np.zeros_like(D); S = np.zeros_like(D)
        for g in garis:
            if self.kena(g[:, 0].min(), g[:, 1].min(), g[:, 0].max(), g[:, 1].max(), R): jejak(D, T, S, g - np.array([self.ox, self.oy], float), R)
        self.D[nama] = (D, T, S); return self.D[nama]

    def lukis(self, plateau, tangga, titik, petak, sawah, tapak, pohon):
        K, W, H, ox, oy = self.K, self.W, self.H, self.ox, self.oy; n3, n7, n18, n60, n200, p = self.n3, self.n7, self.n18, self.n60, self.n200, self.p; L = np.full((H, W), 3., np.float32); A = np.full((H, W), 255, np.uint8); lb = self.lubang
        air = K == AIR
        # --- rumput, dengan bercak kering
        g = K == RUMPUT; L[g] = (2.75 + 1.7 * (n60 - .5) + 1.5 * (n18 - .5) + 1.1 * (n7 - .5))[g]; K[g & (n200 * .6 + n60 * .3 + n7 * .16 > .62)] = KERING
        # --- lantai hutan
        g = K == HUTAN; L[g] = (2.4 + 1.8 * (n60 - .5) + 1.9 * (n18 - .5) + 1.3 * (n7 - .5))[g]
        # --- kebun
        g = K == KEBUN; L[g] = (2.5 + 1.2 * (n60 - .5) + 1.5 * (n18 - .5) + 1.2 * (n7 - .5))[g]; hijau = g & (n18 * .55 + n7 * .3 + n60 * .3 > .60)
        for x, y in titik:
            if not self.kena(x, y, x, y, 48): continue
            s, xx, yy = self.kotak(x - 40, y - 26, x + 40, y + 26, 4); d = np.hypot((xx - x) / 38, (yy - y) / 23) + (n7[s] - .5) * .24; m = (d < 1) & (K[s] == KEBUN); hijau[s] &= ~(d < 1); L[s][m] = (3.5 + 1.1 * (n7[s] - .5) + .5 * np.sin(d * 17) - np.clip(d - .82, 0, 1) * 6)[m]
        K[hijau] = RUMPUT; L[hijau] -= .35
        # --- jalan tanah
        lepas = np.zeros((H, W), bool)                    # persimpangan: tanpa marka
        for x, y, r in self.simpang:
            s, xx, yy = self.kotak(x - r, y - r, x + r, y + r, 0); lepas[s] |= np.hypot(xx - x, yy - y) < r
        for nm, hw, tipe in self.lebar:
            D, T, S = self.D[nm]; e = D + self.gel * (.42 if tipe not in ('aspal', 'kota') else (.10 if tipe == 'aspal' else 0))
            if tipe in ('aspal', 'kota'):
                if tipe == 'kota':
                    m = (e < hw + 34) & (K != AIR) & (K != ASPAL); K[m] = PAVING; m = (e < hw + 4) & (K != AIR); K[m] = BETON
                else: q = e < hw + 13; m = q & (K != AIR) & (K != ASPAL) & (K != PAVING) & (K != BETON); K[m] = KERIKIL; L[m] = (2.6 + 1.6 * (n3 - .5) + 1.4 * (n7 - .5))[m]
                m = (e < hw) & (K != AIR); K[m] = ASPAL; L[m] = (2.6 + .9 * (n60 - .5) + .9 * (p - .5) + .5 * (n18 - .5))[m]
                for a in (-.46, .46): L[m & (np.abs(T - a * hw) < hw * .17)] -= .28
                rt = m & (np.abs(self.derau(27, 31) + (n7 - .5) * .10 - .5) < .010) & (n60 > .52); L[rt] = .6; tb = m & (self.derau(44, 33) > .83); L[tb] = 1.5 + .7 * p[tb]
                aus = n7 * .5 + n3 * .5; c = m & ~lepas & (np.abs(T) < 2.2) & (np.mod(S, 72) < 40) & (aus > .30); L[c] = 5.9; c = m & ~lepas & (np.abs(np.abs(T) - hw + 7) < 1.3) & (aus > .36); L[c] = 5.6
                lb[m] = np.maximum(lb[m], np.clip((n18 * .6 + n7 * .4 - .74) * 5, 0, .8)[m]); continue
            m = (e < hw) & (K != AIR) & (K != ASPAL) & ((K != HALAMAN) if tipe in ('setapak', 'lumpur') else True) & (K != BETON) & (K != PAVING) & (K != SAWAH); K[m] = JALAN if tipe != 'setapak' else SETAPAK
            if tipe == 'setapak': L[m] = (3.2 + 1.2 * (n18 - .5) + 1.1 * (n7 - .5) - np.clip((e / hw - .72) * 3, 0, 1) * 1.3)[m]; continue
            L[m] = (3.2 + 1.1 * (n60 - .5) + 1.1 * (n18 - .5) + 1. * (n7 - .5))[m]; gl = (n60 - .5) * 10
            for a in (-.42, .42):
                t = T - a * hw - gl; r = m & (np.abs(t) < hw * .15); L[r] -= .95; L[m & (np.abs(t - hw * .19) < hw * .05)] += .75; lb[r] = np.maximum(lb[r], np.clip((n60 * .5 + n18 * .5 - .52) * 4.2, 0, 1)[r])
            tp = m & (e > hw - 6); L[tp] -= .8
            if tipe in ('kebun', 'lumpur'): q = m & (np.abs(T - gl) < hw * .16) & (n7 * .6 + n18 * .4 > .47); K[q] = RUMPUT; L[q] = (2.6 + 1.6 * (n7 - .5))[q]
        # --- ruas rusak dan berlumpur
        for x, y, r, jenis in self.ruas:
            R = r * 1.5                                    # tepinya berbercak, melebar sampai 1,5 kali jari-jarinya
            if not self.kena(x * 32, y * 32, x * 32, y * 32, R): continue
            s, xx, yy = self.kotak(x * 32 - R, y * 32 - R, x * 32 + R, y * 32 + R, 0); d = np.hypot(xx - x * 32, yy - y * 32) / r + (n60[s] - .5) * .5 + (n18[s] - .5) * .9; j = (d < 1) & np.isin(K[s], (JALAN, ASPAL, SETAPAK))
            if jenis == 'lumpur': K[s][j & (K[s] == JALAN)] = LUMPUR; L[s][j] = (2.6 + 1.7 * (n18[s] - .5) + 1.6 * (n7[s] - .5))[j]; lb[s] = np.where(j, np.maximum(lb[s], np.clip((n18[s] * .6 + n60[s] * .4 - .44) * 4.4, 0, 1)), lb[s])
            else: b = j & (n18[s] * .7 + n7[s] * .3 > .62); K[s][b & (K[s] == ASPAL)] = KERIKIL; L[s][b] = 1.3 + 1.2 * n3[s][b]; t = j & ~b & (n18[s] * .7 + n7[s] * .3 > .585); L[s][t] += 1.2; lb[s] = np.where(b, np.maximum(lb[s], np.clip((n18[s] * .7 + n7[s] * .3 - .62) * 9, 0, 1)), lb[s])
        # --- halaman, paving, beton, pasir
        g = K == HALAMAN; L[g] = (3.3 + 1.1 * (n60 - .5) + 1. * (n18 - .5) + .8 * (n7 - .5))[g]; lb[g] = np.maximum(lb[g], np.clip((n60 * .6 + n18 * .4 - .72) * 5, 0, .9)[g])
        yy, xx = np.mgrid[0:H, 0:W].astype(np.int32); yy = yy + oy; xx = xx + ox; b = yy // 8; q = xx + (b % 2) * 8; g = K == PAVING; bt = _acak(q // 16, b, W, H); L[g] = (2.8 + 1.7 * (bt - .5) + .8 * (n60 - .5) + .5 * (p - .5))[g]; L[g & ((yy % 8 == 0) | (q % 16 == 0))] -= 1.5; L[g & ((yy % 8 == 1) & (q % 16 != 0))] += .5
        g = K == DASAR; L[g] = (2.4 + 1.7 * (n60 - .5) + 1.6 * (n18 - .5) + 1.3 * (n7 - .5) + .6 * (p - .5))[g]; lb[g] = np.maximum(lb[g], np.clip((n60 * .6 + n18 * .4 - .66) * 5, 0, 1)[g])
        g = K == BETON; L[g] = (3.4 + 1.3 * (n60 - .5) + .7 * (n18 - .5) + .5 * (p - .5) + .5 * (_acak(xx // 64, yy // 48, W, H) - .5))[g]; L[g & ((yy % 48 == 0) | (xx % 64 == 0))] -= 1.6; L[g & ((yy % 48 == 1) | (xx % 64 == 1))] += .5; L[g & (np.abs(self.derau(36, 41) + (n7 - .5) * .10 + (n3 - .5) * .05 - .5) < .006) & (n60 > .60)] -= 1.4
        g = K == PASIR; L[g] = (3.4 + 1.2 * (n18 - .5) + .8 * (n7 - .5) + .8 * (p - .5))[g]
        # --- sawah
        for i, (x0, y0, x1, y1, tahap) in enumerate(sawah):
            if not self.kena(x0 * 32, y0 * 32, x1 * 32, y1 * 32, 12): continue
            s, xx_, yy_ = self.kotak(x0 * 32, y0 * 32, x1 * 32, y1 * 32, 8); d = bulat(xx_, yy_, x0 * 32, y0 * 32, x1 * 32, y1 * 32, 14) + self.gel[s] * .3; m = d < 0; K[s][m] = SAWAH; L[s][m] = (1.8 + 1.2 * (n18[s] - .5))[m]; e = (d >= -5) & (d < 7); K[s][e] = PEMATANG; L[s][e] = (3.2 + 1.6 * (n7[s] - .5) - np.clip(d / 7, -1, 1) * 1.1)[e]; m = d < -5
            if tahap == 0: A[s][m] = np.clip(178 + 10 * (n18[s] - .5), 170, 189).astype(np.uint8)[m]
            for yb in range(int(y0 * 32) + 12, int(y1 * 32) - 3, 8 if tahap else 9):
                for xb in range(int(x0 * 32) + 10, int(x1 * 32) - 6, 7 if tahap else 10):
                    x, y = xb + int(_h(xb, yb, 71) * 2.99) - 1, yb + int(_h(xb, yb, 72) * 2.99) - 1
                    if bulat(x, y, x0 * 32, y0 * 32, x1 * 32, y1 * 32, 14) > -9: continue
                    x -= ox; y -= oy; t = (4, 7, 9)[tahap]
                    if not (4 < x < W - 4 and 12 < y < H - 2): continue
                    kb = PEMATANG if tahap == 2 else RUMPUT
                    for dx, hh in ((-2, t - 2), (0, t), (2, t - 1), (-1, t - 1), (1, t - 2)):
                        for z in range(hh): K[y - z, x + dx + (dx > 0 and z > hh - 3) - (dx < 0 and z > hh - 3)] = kb; L[y - z, x + dx + (dx > 0 and z > hh - 3) - (dx < 0 and z > hh - 3)] = (1.6 if z == 0 else 3. + z / hh * 2.6) + (.6 if tahap == 2 and z > hh - 3 else 0); A[y - z, x + dx + (dx > 0 and z > hh - 3) - (dx < 0 and z > hh - 3)] = 255
        # --- tapak bangunan: bayangan sentuh dan tanah terinjak
        for x0, y0, x1, y1 in [q for q in tapak if self.kena(*q, 20)]: s, a_, b_ = self.kotak(x0, y0, x1, y1, 16); d = bulat(a_, b_, x0, y0, x1, y1, 4); L[s] -= np.clip(1 - d / (9 + 5 * n7[s]), 0, 1) * 1.3 * (d > -4)
        for x, y, r in [q for q in pohon if self.kena(q[0], q[1], q[0], q[1], 50)]: s, a_, b_ = self.kotak(x - r, y - r * .5, x + r, y + r * .5, 2); d = np.hypot((a_ - x) / r, (b_ - y) / (r * .52)) + (n3[s] - .5) * .5; L[s] -= np.where(np.isin(K[s], (ASPAL, BETON, PAVING, AIR)), 0, np.clip(1.15 - d, 0, 1) * 1.1)
        # --- butiran
        R_ = lambda *b: np.isin(K, b); pd = n60 * .5 + n18 * .5
        cap(self, L, K, 'rumput', np.where(R_(RUMPUT, KERING), .006 + .034 * np.clip(pd - .38, 0, 1), 0), 102); cap(self, L, K, 'rumput', np.where(R_(HUTAN), .004 + .02 * np.clip(n60 - .5, 0, 1), 0), 104); cap(self, L, K, 'daun', np.where(R_(HUTAN), .02, np.where(R_(KEBUN), .006, np.where(R_(HALAMAN, SETAPAK), .0008, 0))), 106)
        cap(self, L, K, 'batu', np.where(R_(JALAN, LUMPUR), .0022, np.where(R_(SETAPAK, HALAMAN), .0011, np.where(R_(KERIKIL), .02, np.where(R_(PASIR, KEBUN), .0016, 0)))), 108); cap(self, L, K, 'retak', np.where(R_(HALAMAN), .0006, 0), 110)
        cap(self, L, K, 'rumput', np.where(R_(PEMATANG), .03, 0), 112)
        # rumput menjorok ke jalan
        tanah = R_(JALAN, SETAPAK, HALAMAN, LUMPUR, KERIKIL, KEBUN, PASIR); tepi = samping(R_(RUMPUT, KERING), 3) & tanah; q = tepi & (n3 > .52); K[q] = RUMPUT; L[q] = (2.0 + 2.2 * p)[q]; q = samping(R_(RUMPUT, KERING), 5) & R_(JALAN, SETAPAK, HALAMAN, LUMPUR, KERIKIL); L[q] -= .55
        # serasah pelepah di gawangan
        for x0, y0, nx, ny, dx, dy in petak:
            for r in range(ny - 1):
                for c in range(nx):
                    x, y = x0 + (c + .25 * (r % 2) * 2) * dx, y0 + (r + .5) * dy
                    if not self.kena(x, y, x, y, 70): continue
                    rn = random.Random(int(x) * 7919 + int(y))
                    if rn.random() < .8: garis_pelepah(L, K, x - ox + rn.uniform(-26, 26), y - oy + rn.uniform(-7, 7), rn.uniform(-.35, .35) + (math.pi if rn.random() < .5 else 0), rn.randrange(34, 52))
        # --- air: tebing sungai di sisi utara, pasir dangkal
        D = self.sungai; dl = np.clip(-D / 74, 0, 1); m = air & (A == 255); K[m] = AIR; L[m] = (4.8 - 3.6 * dl + 1.2 * (n18 - .5) + .7 * (n7 - .5))[m]; A[m] = np.clip(190 - 90 * dl ** .8 + 8 * (n7 - .5), 100, 190).astype(np.uint8)[m]
        naik = turun(air[::-1])[::-1]; tb = np.where(n60 > .32, 11, 5) + (n7 * 4).astype(int); m = ~air & (naik <= tb) & ~R_(BETON, PAVING); K[m] = TEBING; L[m] = (4.4 - 3.4 * (1 - naik / tb) + 1.4 * (n3 - .5))[m]; q = ~air & (naik > tb) & (naik <= tb + 2); L[q] += 1.1
        q = samping(air, 2) & ~air & (K != TEBING); L[q] -= 1.5; q = air & (turun(~air) < 5); L[q] -= .9
        # --- tebing bukit
        if plateau is not None:
            P = plateau; tb = 30 + (self.derau(40, 51) * 9).astype(int); dn = turun(P); m = ~P & (dn <= tb) & ~air; tg = tangga & m; m &= ~tangga; K[m] = TEBING; kol = self.derau(9, 52); kol2 = putih(W, 1, 53, ox, 0)[0]
            L[m] = (4.6 - 3.1 * dn / tb + 2.0 * (kol - .5) + 1.1 * (n3 - .5) - 1.1 * (np.mod(dn + (kol * 8).astype(int), 9) < 1.5))[m]; q = m & (dn <= 2 + (kol2 * 5).astype(int)[None, :]); K[q] = RUMPUT; L[q] = (4.2 - dn * .45)[q]; K[tg] = SETAPAK; L[tg] = (np.where(np.mod(dn, 7) < 2, 1.0, np.where(np.mod(dn, 7) < 4, 4.8, 3.4)))[tg]
            q = ~P & (dn > tb) & (dn <= tb + 7 + 5 * n7) & ~air & ~tangga; L[q] -= 1.1; q = P & (turun(~P[::-1])[::-1] <= 3) & ~tangga; L[q] += 1.2; q = samping(P, 3) & ~P & (dn > tb) & ~tangga; K[q] = TEBING; L[q] = 1.2 + 1.2 * n3[q]; q = P & (turun(~P) <= 5) & ~tangga; L[q] -= .7
            ys, xs = np.nonzero(m & (self.putih(55) < .004))              # lumut dan akar di muka tebing
            for x, y in zip(xs, ys):
                for z in range(3 + int(_h(x + ox, y + oy, 56) * 7)):
                    if y + z < H and m[y + z, x]: K[y + z, x] = RUMPUT; L[y + z, x] = 3.4 - z * .28
        # --- genangan
        q = (lb > .06) & (A == 255) & R_(JALAN, LUMPUR, HALAMAN, ASPAL, KERIKIL, SETAPAK, KEBUN); A[q] = np.clip(201 + 49 * lb, 201, 250).astype(np.uint8)[q]; L[q] -= .35 * np.clip(lb[q] * 1.4, 0, 1)
        i = np.clip(np.rint(L + (n3 - .5) * .5), 0, 6).astype(np.uint8); C = RP[K, i]
        # bunga liar kecil
        bg = [rgb(c) for c in ('f1efe2', 'f2c94c', 'd987a8', 'b9a2e0', 'e58a4a')]; m = (self.putih(57) < .0011 * (self.derau(90, 61) > .62)) & R_(RUMPUT) & ~air; ys, xs = np.nonzero(m); jn = (self.derau(140, 62) * 9.9).astype(int) % 5
        for x, y in zip(xs, ys):
            if 1 < x < W - 2 and 1 < y < H - 3: c = bg[(jn[y, x] + int(p[y, x] * 1.3)) % 5]; C[y, x] = c; C[y, x + 1] = c; C[y - 1, x] = mix(c, (255, 255, 255), .5); C[y + 1, x] = RP[RUMPUT, 5]; C[y + 2, x] = RP[RUMPUT, 1]
        # garis cat: lapangan, parkir, zebra
        for x0, y0, x1, y1, w, c, kuat in self.garis:
            if not self.kena(min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1), 8): continue
            s, xx, yy = self.kotak(min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1), w + 2); dx, dy = x1 - x0, y1 - y0; q = np.clip(((xx - x0) * dx + (yy - y0) * dy) / max(1., dx * dx + dy * dy), 0, 1); m = (np.maximum(np.abs(xx - x0 - dx * q), np.abs(yy - y0 - dy * q)) <= w / 2) & (n7[s] * .5 + n3[s] * .5 > .30) & (A[s] > 190)
            C[s][m] = (C[s][m] * (1 - kuat) + np.array(rgb(c)) * kuat).astype(np.uint8)
        self.L = L; return np.dstack([C, A])


@njit(parallel=True, cache=True)
def _acak2(a, b):
    o = np.empty(a.shape, np.float32)
    for y in prange(a.shape[0]):
        for x in range(a.shape[1]): o[y, x] = _h(a[y, x], b[y, x], 17)
    return o


def _acak(a, b, W, H): return _acak2(a.astype(np.int64), np.broadcast_to(b, a.shape).astype(np.int64))
