"""Memindahkan rekaman gerak manusia (blender/data/gerak.npz, dari CMU mocap) ke kerangka 40 tulang game ini.
Prinsip: setiap ruas mengikuti putaran ruas sumber relatif terhadap pose-T, ditambah koreksi arah istirahat (S)
dan koreksi postur rata-rata agar semua klip berangkat dari sikap berdiri yang sama."""
import os
import numpy as np
import rig

D = np.load(os.path.join(os.path.dirname(__file__), 'data/gerak.npz')); NM = [str(n) for n in D['nama']]; K = {n: i for i, n in enumerate(NM)}
C = np.array([[0, 1, 0], [0, 0, 1], [1, 0, 0]], float)      # sumbu rekaman (z atas) -> sumbu game (y atas, z depan)
T0 = D['rest_p']; R0 = D['rest_r']; P = rig.PARENT; IX = rig.IDX
n_ = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12)
def _ry(a): c, s = np.cos(a), np.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def _rx(a): c, s = np.cos(a), np.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def _rz(a): c, s = np.cos(a), np.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def qR(q):
    w, x, y, z = np.moveaxis(np.asarray(q, float), -1, 0)
    return np.stack([np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y)], -1), np.stack([2 * (x * y + w * z), 1 - 2 * (x * x + z * z), 2 * (y * z - w * x)], -1), np.stack([2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y)], -1)], -2)
def busur(a, b):
    """putaran terpendek yang membawa arah a ke arah b"""
    a, b = n_(np.asarray(a, float)), n_(np.asarray(b, float)); v = np.cross(a, b); c = float(a @ b); X = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + X + X @ X / (1 + c)
def rata(M):
    U, _, V = np.linalg.svd(np.asarray(M).mean(0)); d = np.sign(np.linalg.det(U @ V)); return U @ np.diag([1, 1, d]) @ V
def rv(R):
    """matriks -> vektor putar"""
    a = np.arccos(np.clip((np.trace(R, axis1=-2, axis2=-1) - 1) / 2, -1, 1)); v = np.stack([R[..., 2, 1] - R[..., 1, 2], R[..., 0, 2] - R[..., 2, 0], R[..., 1, 0] - R[..., 0, 1]], -1); return v * (a / (2 * np.sin(a) + 1e-9))[..., None]
def vr(v):
    a = np.linalg.norm(v, axis=-1)[..., None, None]; k = v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12); X = np.zeros(v.shape[:-1] + (3, 3)); X[..., 0, 1] = -k[..., 2]; X[..., 0, 2] = k[..., 1]; X[..., 1, 0] = k[..., 2]; X[..., 1, 2] = -k[..., 0]; X[..., 2, 0] = -k[..., 1]; X[..., 2, 1] = k[..., 0]
    return np.eye(3) + np.sin(a) * X + (1 - np.cos(a)) * X @ X
def bingkai(d, x):
    d = n_(d); x = n_(x - d * (x * d).sum(-1, keepdims=True)); return np.stack([d, x, np.cross(d, x)], -1)
def campur(A, B, u): return A @ vr(rv(np.swapaxes(A, -1, -2) @ B) * u)

# sikap rata-rata yang dituju (derajat, + = menunduk ke depan) untuk tiap ruas badan, pada sumbu dunia
SIKAP = dict(hips=1., spine=2., chest=0., neck=9., head=3.)

class Klip:
    def __init__(s, nama, J):
        """J: posisi sendi istirahat tubuh game (dict)"""
        p = D[nama + '.p'].astype(float); q = D[nama + '.q'].astype(float); s.dt = float(D[nama + '.dt']); s.p = p @ C.T; s.R = {n: C @ qR(q[:, i]) @ R0[i].T for n, i in K.items()}; s.J = J; s.n = len(p)
        kaki = lambda P_: np.linalg.norm(P_['lfemur'] - P_['ltibia']) + np.linalg.norm(P_['ltibia'] - P_['lfoot'])
        src = kaki({n: s.p[0, K[n]] for n in ('lfemur', 'ltibia', 'lfoot')}); s.skala = (np.linalg.norm(J['thigh.L'] - J['shin.L']) + np.linalg.norm(J['shin.L'] - J['foot.L'])) / src
        s.S = {}
        for a, b, x, y in (('thigh.L', 'shin.L', 'lfemur', 'ltibia'), ('shin.L', 'foot.L', 'ltibia', 'lfoot'), ('upperarm.L', 'forearm.L', 'lhumerus', 'lradius'), ('forearm.L', 'hand.L', 'lradius', 'lwrist'), ('hand.L', 'fingers1.L', 'lwrist', 'lhand')):
            for sd, l in (('L', 'l'), ('R', 'r')): s.S[a[:-1] + sd] = busur(J[b[:-1] + sd] - J[a[:-1] + sd], T0[K[l + y[1:]]] - T0[K[l + x[1:]]])
    def g(s, n): return s.p[:, K[n]]
    def arah(s, a, b):
        """hadapkan perjalanan panggul dari bingkai a ke b ke +z"""
        v = s.p[b, 0] - s.p[a, 0]; s.putar(-np.arctan2(v[0], v[2]))
    def hadap(s):
        f = s.R['root'][:, :, 2].mean(0); s.putar(-np.arctan2(f[0], f[2]))
    def putar(s, a): R = _ry(a); s.p = s.p @ R.T; s.R = {n: R @ r for n, r in s.R.items()}
    def tapak(s):
        """bingkai saat telapak rata di lantai, tiap kaki"""
        o = {}
        for l in 'lr':
            f, t = s.g(l + 'foot'), s.g(l + 'toes'); v = np.linalg.norm(np.gradient(f, axis=0), axis=1) / s.dt + np.linalg.norm(np.gradient(t, axis=0), axis=1) / s.dt; h = f[:, 1] - np.percentile(f[:, 1], 5); th = t[:, 1] - np.percentile(t[:, 1], 5); m = (v < .5) & (h < .035) & (th < .03)
            if m.sum() < 3: m = np.zeros(s.n, bool); m[np.argsort(v + h * 20 + th * 20)[:3]] = True
            o[l] = m
        return o
    def pose(s, rentang=None, sikap=None, lengan=0., yawkaki=.6, puntir=12.):
        """kembalikan G {tulang: (T,3,3)} dan posisi panggul (T,3) pada skala tubuh game"""
        G = {}; r = slice(None) if rentang is None else slice(*rentang); sk = {**SIKAP, **(sikap or {})}
        for b, n in (('hips', 'root'), ('spine', 'upperback'), ('chest', 'thorax'), ('neck', 'upperneck'), ('head', 'head')):
            R = s.R[n][r]; M = rata(R); G[b] = R @ M.T @ _rx(np.radians(sk[b]))
        m = s.tapak()
        for sd, l, sg in (('L', 'l', 1), ('R', 'r', -1)):
            kl = np.swapaxes(s.R['thorax'][r], -1, -2) @ s.R[l + 'clavicle'][r]; kl = rata(kl).T @ kl
            G['shoulder.' + sd] = G['chest'] @ vr(rv(kl) * .7)
            buka = _rz(np.radians(sg * lengan))
            for b, n in (('upperarm.', l + 'humerus'), ('forearm.', l + 'radius'), ('hand.', l + 'hand')): G[b + sd] = G['chest'] @ buka @ np.swapaxes(G['chest'], -1, -2) @ s.R[n][r] @ s.S[b + sd]
            # pergelangan: buang puntiran tetap antara dua kerangka, sisakan gerak halusnya; telapak menghadap paha saat lengan menggantung
            Gf = G['forearm.' + sd]; ax = n_(s.J['hand.' + sd] - s.J['forearm.' + sd]); lk = np.swapaxes(Gf, -1, -2) @ G['hand.' + sd]; w = rv(rata(lk).T @ lk); tw = (w @ ax)[:, None] * ax; P0 = vr((np.radians(sg * puntir) * ax)[None])[0]
            G['forearm.' + sd] = Gf @ P0 @ vr(tw * .6); G['hand.' + sd] = G['forearm.' + sd] @ vr(tw * .25) @ vr(np.clip((w - tw) * .6, -.45, .45))
            G['thigh.' + sd] = s.R[l + 'femur'][r] @ s.S['thigh.' + sd]
            # lutut = engsel: arah betis dari posisi sendi, sumbu tekuk dari paha
            G['shin.' + sd] = bingkai((s.g(l + 'foot') - s.g(l + 'tibia'))[r], G['thigh.' + sd][:, :, 0]) @ bingkai((s.J['foot.' + sd] - s.J['shin.' + sd])[None], np.array([[1., 0, 0]]))[0].T
            F = s.R[l + 'foot']; Fm = rata(F[m[l]]); d = n_((s.g(l + 'toes') - s.g(l + 'foot'))[m[l]].mean(0)); y = np.arctan2(d[0], d[2]); G['foot.' + sd] = F[r] @ Fm.T @ _ry(y * yawkaki + sg * .05)
            t = np.swapaxes(F, -1, -2) @ s.R[l + 'toes']; t0 = rata(t[m[l]]); G['toe.' + sd] = G['foot.' + sd] @ (t0.T @ t[r])
        hp = s.p[r, 0] * s.skala; return G, hp

def lokal(G, L=None):
    """G global -> rotasi lokal; tulang yang tidak ada di G (mata, jari) mengikuti induk atau L"""
    T = len(G['hips']); o = {}; A = {}
    for i, b in enumerate(rig.NAMES):
        pg = A[rig.NAMES[P[i]]] if P[i] >= 0 else np.broadcast_to(np.eye(3), (T, 3, 3))
        if b in G: A[b] = G[b]; o[b] = np.swapaxes(pg, -1, -2) @ G[b]
        else: o[b] = np.broadcast_to((L or {}).get(b, np.eye(3)), (T, 3, 3)); A[b] = pg @ o[b]
    return o, A

# ---------- siklus langkah ----------
def _ulang(A, t):
    """contoh ulang deret rotasi (T,3,3) atau vektor (T,k) pada bingkai pecahan t"""
    t = np.asarray(t, float); i = np.clip(np.floor(t).astype(int), 0, len(A) - 2); u = t - i
    if A.ndim == 3: return campur(A[i], A[i + 1], u[:, None])
    return A[i] + (A[i + 1] - A[i]) * u[:, None]
X_ = np.diag([-1., 1, 1])
def _tukar(b): return b[:-1] + ('R' if b.endswith('.L') else 'L') if b[-2:] in ('.L', '.R') else b
def siklus(k, N=32, simetri=1., lengan=0., sikap=None):
    """rata-ratakan semua langkah penuh menjadi satu putaran mulus. Fase 0 = tumit kiri menapak."""
    from scipy.signal import find_peaks
    def puncak(l):
        d = k.g(l + 'foot')[:, 2] - k.g('root')[:, 2]; d = np.convolve(np.pad(d, 2, 'edge'), np.ones(5) / 5, 'valid'); return find_peaks(d, distance=12, prominence=.15)[0]
    G, hp = k.pose(sikap=sikap, lengan=lengan); U = []; W = []; T = []
    for l, tukar in (('l', False), ('r', True)):
        pk = puncak(l)
        for a, b in zip(pk[:-1], pk[1:]):
            t = a + np.arange(N) / N * (b - a); g = {q: _ulang(v, t) for q, v in G.items()}; h = _ulang(hp, t); v = (hp[b] - hp[a]) / (b - a); h = h - h.mean(0) - v * ((t - t.mean())[:, None]) * [1, 0, 1]; T.append((b - a) * k.dt)
            if tukar: g = {_tukar(q): X_ @ v2 @ X_ for q, v2 in g.items()}; h = h * [-1, 1, 1]
            U.append(g); W.append((1. if not tukar else simetri) * (1 if True else 0)); U[-1]['_h'] = h
    W = np.array(W) / np.sum(W); o = {}
    for q in U[0]:
        if q == '_h': o[q] = sum(w * u[q] for w, u in zip(W, U)); continue
        M = sum(w * u[q] for w, u in zip(W, U)); o[q] = np.stack([rata(m[None]) for m in M])
    # haluskan tipis agar sambungan putaran tidak terasa
    def halus(A, s=.8):
        n = len(A); w = np.exp(-(np.arange(-3, 4) / s) ** 2 / 2); w /= w.sum(); B = sum(w[i + 3] * np.roll(A, -i, 0) for i in range(-3, 4)); return np.stack([rata(m[None]) for m in B]) if A.ndim == 3 else B
    return {q: halus(v) for q, v in o.items()}, float(np.mean(T))
def campur_siklus(A, B, u): return {q: (A[q] * (1 - u) + B[q] * u if q == '_h' else campur(A[q], B[q], np.full((len(A[q]), 1), u))) for q in A}
def lebih(R, k):
    """perbesar ayunan terhadap rata-ratanya"""
    M = rata(R); return M @ vr(rv(M.T @ R) * k)

# ---------- potongan diam / bicara ----------
def potong(k, a, b, sambung=.8, lengan=(0., 0.), sikap=None):
    """potongan [a,b] detik menjadi putaran: ujung akhir dilebur ke awal"""
    i, j, m = int(a / k.dt), int(b / k.dt), max(2, int(sambung / k.dt)); j = min(j, k.n - m - 1)
    G, hp = k.pose(sikap=sikap); s = {}
    u = np.linspace(0, 1, m); u = (u * u * (3 - 2 * u))
    def lebur(A):
        B = A[i:j].copy(); e = A[j:j + m]; B[:m] = campur(e, B[:m], u[:, None]) if A.ndim == 3 else e * (1 - u[:, None]) + B[:m] * u[:, None]; return np.concatenate([B, B[:1]])
    hp = hp - np.median(hp[i:j], 0); o = {q: lebur(v) for q, v in G.items()}; o['_h'] = lebur(hp)
    for sd, sg, l in (('L', 1, lengan[0]), ('R', -1, lengan[1])):
        if l:
            for b_ in ('upperarm.', 'forearm.', 'hand.'): C_ = o['chest']; o[b_ + sd] = C_ @ _rz(np.radians(sg * l)) @ np.swapaxes(C_, -1, -2) @ o[b_ + sd]
    return o
def buka_lengan(k):
    """derajat koreksi agar lengan yang menggantung sama jauhnya dari badan, kiri dan kanan"""
    o = []
    for l, sg in (('l', 1), ('r', -1)):
        d = n_(k.g(l + 'radius') - k.g(l + 'humerus')); d = (np.swapaxes(k.R['thorax'], -1, -2) @ d[..., None])[..., 0]; m = d[:, 1] < -.93; o.append(9. - float(np.degrees(np.median(np.arctan2(sg * d[m, 0], -d[m, 1])))) if m.sum() > 5 else 0.)
    return tuple(o)
def rapat(G, d, tegak=0.):
    """rapatkan kuda-kuda: kaki diputar d derajat ke tengah pada sendi pinggul; tegak = derajat panggul dimundurkan ke atas mata kaki"""
    o = dict(G); t = np.radians(-tegak); T = np.array([[1, 0, 0], [0, np.cos(t), -np.sin(t)], [0, np.sin(t), np.cos(t)]])
    for sd, sg in (('L', 1), ('R', -1)):
        for b in ('thigh.', 'shin.'): o[b + sd] = T @ _rz(np.radians(-sg * d)) @ G[b + sd]
    return o
