"""Klip animasi: jalan, lari, berdiri, dan bicara dari rekaman gerak manusia (lihat gerak.py);
duduk, transisi, dan kerja tangan dari pose kunci berbasis arah sendi ditambah gerak halus hasil rekaman.
Keluaran: assets/char/anims.json (dibaca tools/build_anims.gd) dan anims.glb (untuk DCC / Unreal)."""
import json, os
import numpy as np
import mh, rig, cast, chargen, gerak
from glb import GLB
OUT = chargen.OUT; IX = rig.IDX; FPS = 30
from scipy.interpolate import CubicSpline, PchipInterpolator
n_ = lambda v: np.asarray(v, float) / (np.linalg.norm(v) + 1e-12)
def rx(a): a = np.radians(a); c, s = np.cos(a), np.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(a): a = np.radians(a); c, s = np.cos(a), np.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(a): a = np.radians(a); c, s = np.cos(a), np.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def ax(v, a):
    v = n_(v); a = np.radians(a); K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + np.sin(a) * K + (1 - np.cos(a)) * K @ K
def eul(e): return ry(e[1]) @ rx(e[0]) @ rz(e[2])   # (angguk +depan, toleh +kiri, miring)
def quat(R):
    t = np.trace(R)
    if t > 0: s = np.sqrt(t + 1) * 2; q = [(R[2, 1] - R[1, 2]) / s, (R[0, 2] - R[2, 0]) / s, (R[1, 0] - R[0, 1]) / s, s / 4]
    else:
        i = int(np.argmax(np.diag(R))); j, k = (i + 1) % 3, (i + 2) % 3; s = np.sqrt(1 + R[i, i] - R[j, j] - R[k, k]) * 2; q = [0, 0, 0, (R[k, j] - R[j, k]) / s]; q[i] = s / 4; q[j] = (R[j, i] + R[i, j]) / s; q[k] = (R[k, i] + R[i, k]) / s
    return n_(q)
def frame(d, n): d = n_(d); n = n_(np.asarray(n) - d * np.dot(n, d)); return np.stack([d, n, np.cross(d, n)], 1)

v, _ = chargen.build_body(cast.CAST['guru_l']); J = rig.joints(v); P = rig.PARENT; j = {n: J[i] for n, i in IX.items()}; H = j['hips'][1]
REST = {}
for s, sg in (('L', 1), ('R', -1)):
    REST[s] = dict(u=n_(j[f'forearm.{s}'] - j[f'upperarm.{s}']), f=n_(j[f'hand.{s}'] - j[f'forearm.{s}']), t=n_(j[f'shin.{s}'] - j[f'thigh.{s}']), sh=n_(j[f'foot.{s}'] - j[f'shin.{s}']), palm=None)

for s in 'LR':
    f = REST[s]['f']; lat = j[f'index1.{s}'] - j[f'fingers1.{s}']; lat = n_(lat - f * (lat @ f)); q = np.cross(f, lat); lk = j[f'fingers2.{s}'] - j[f'fingers1.{s}']   # sumbu buku jari dan sisi telapak
    REST[s].update(buku=lat, telapak=q * np.sign(q @ lk), siku=n_(np.cross(REST[s]['u'], REST[s]['f'])))

BASE = dict(hips=(0, 0, 0), pel=(0, 0, 0), spine=(1, 0, 0), chest=(-2, 0, 0), neck=(8, 0, 0), head=(-5, 0, 0),
            Lu=(.15, -1, -.02), Lf=(.07, -1, .24), Lp=(-1, 0, -.35), Lw=(0, 0), Lc=(20, 30, 14), Ls=(0, 0), Ru=(-.15, -1, -.02), Rf=(-.07, -1, .24), Rp=(1, 0, -.35), Rw=(0, 0), Rc=(20, 30, 14), Rs=(0, 0),
            Lh=(0, 3), Lk=3, La=0, Lo=0, Rh=(0, 3), Rk=3, Ra=0, Ro=0, Ly=8, Ry=8, ground=1.)
def dua_ruas(a, t, l1, l2, tekuk):
    """arah dua ruas dari a ke t; tekuk = arah siku/lutut menonjol"""
    d = np.asarray(t, float) - a; L = np.linalg.norm(d); d = d / (L + 1e-9); L = np.clip(L, abs(l1 - l2) + .01, (l1 + l2) * .999); c = (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L); k = np.asarray(tekuk, float); k = n_(k - d * (k @ d)); u = d * c + k * np.sqrt(max(0, 1 - c * c)); return u, n_(d * L - u * l1)
def pose(p):
    """parameter -> rotasi lokal tiap tulang. Lengan bisa diberi arah (Lu, Lf) atau titik pergelangan Lx (meter, ruang badan)
    dengan arah siku Le; telapak menghadap Lp. Kaki bisa diberi sudut atau titik mata kaki Lm."""
    G = {}; L = {}; hp = np.asarray(p['hips'], float) * H
    def put(b, R): pa = P[IX[b]]; pg = G[rig.NAMES[pa]] if pa >= 0 else np.eye(3); L[b] = pg.T @ R; G[b] = R
    def loc(b, R): pa = P[IX[b]]; put(b, (G[rig.NAMES[pa]] if pa >= 0 else np.eye(3)) @ R)
    loc('hips', eul(p['pel'])); loc('spine', eul(p['spine'])); loc('chest', eul(p['chest'])); loc('neck', eul(p['neck'])); loc('head', eul(p['head'])); loc('eye.L', np.eye(3)); loc('eye.R', np.eye(3)); C = G['chest']
    for s, sg in (('L', 1), ('R', -1)):
        r = REST[s]; dunia = p.get(s + 'x') is not None
        def bahu(u):   # lengan terangkat -> selangka ikut naik dan maju
            c = C.T @ n_(u); e = np.degrees(np.arccos(np.clip(-c[1], -1, 1))); loc(f'shoulder.{s}', rz(sg * (p[s + 's'][0] + np.interp(e, [35, 90, 165], [0, 10, 27]))) @ ry(sg * -(p[s + 's'][1] + 9 * max(0, c[2]) * np.interp(e, [30, 80], [0, 1]))))
        bahu(C @ n_(p[s + 'u']))
        for _ in range(3 if dunia else 0):
            pos = hp + G['hips'] @ (j['spine'] - j['hips']); pos = pos + G['spine'] @ (j['chest'] - j['spine']); pos = pos + C @ (j[f'shoulder.{s}'] - j['chest']) + G[f'shoulder.{s}'] @ (j[f'upperarm.{s}'] - j[f'shoulder.{s}'])
            sas = np.asarray(p[s + 'x'], float)
            if p.get(s + 'xh'): kp = hp + G['hips'] @ (j['spine'] - j['hips']); kp = kp + G['spine'] @ (j['chest'] - j['spine']); kp = kp + C @ (j['neck'] - j['chest']) + G['neck'] @ (j['head'] - j['neck']); sas = kp + G['head'] @ sas
            u, f = dua_ruas(pos, sas, np.linalg.norm(j[f'forearm.{s}'] - j[f'upperarm.{s}']), np.linalg.norm(j[f'hand.{s}'] - j[f'forearm.{s}']), p.get(s + 'e', (sg * .5, -.6, -.6))); m = min(1., float(p.get(s + 'xb', 1.)))
            if m < 1: u = n_(C @ n_(p[s + 'u']) * (1 - m) + u * m); f = n_(C @ n_(p[s + 'f']) * (1 - m) + f * m)
            bahu(u)
        if not dunia: u, f = C @ n_(p[s + 'u']), C @ n_(p[s + 'f'])
        cr = np.cross(u, f); nt = cr if np.linalg.norm(cr) > .05 else np.cross(u, C @ np.array([0, 0, 1.])); Ru = frame(u, nt) @ frame(r['u'], r['siku']).T; put(f'upperarm.{s}', Ru)
        Rf = frame(f, nt) @ frame(r['f'], r['siku']).T; t = np.asarray(p[s + 'p'], float); t = t if dunia and p.get(s + 'pd', 1) else C @ t; t = t - f * (t @ f); t = n_(t) if np.linalg.norm(t) > .05 else Rf @ r['telapak']; n0 = Rf @ r['telapak']; a = np.degrees(np.arctan2(np.cross(n0, t) @ f, n0 @ t)); a = np.clip(a, -110, 110)
        put(f'forearm.{s}', ax(f, a * .72) @ Rf); th = r['buku']; pn = r['telapak']; sf = float(np.sign(np.cross(th, r['f']) @ pn))
        loc(f'hand.{s}', ax(r['f'], a * .28) @ ax(th, sf * p[s + 'w'][0]) @ ax(pn, sg * p[s + 'w'][1])); jr = jari(p[s + 'c'])
        for b in ('index1', 'index2', 'fingers1', 'fingers2', 'thumb1', 'thumb2'): loc(f'{b}.{s}', jr[f'{b}.{s}'])
        loc(f'lengan.{s}', np.eye(3)); loc(f'pergelangan.{s}', np.eye(3))
        B = G['hips']; hx = [1, 0, 0]; kaki = p.get(s + 'm')
        if kaki is not None:
            a0 = hp + B @ (j[f'thigh.{s}'] - j['hips']); yw = np.radians(sg * p[s + 'y']); dt, ds = dua_ruas(a0, kaki, np.linalg.norm(j[f'shin.{s}'] - j[f'thigh.{s}']), np.linalg.norm(j[f'foot.{s}'] - j[f'shin.{s}']), (np.sin(yw) + sg * .12, .1, np.cos(yw))); x = -n_(np.cross(dt, (np.sin(yw) + sg * .12, .02, np.cos(yw))))
            put(f'thigh.{s}', frame(dt, x) @ frame(r['t'], hx).T); put(f'shin.{s}', frame(ds, x) @ frame(r['sh'], hx).T); put(f'foot.{s}', ry(sg * p[s + 'y']) @ rx(-p[s + 'a'])); loc(f'toe.{s}', rx(-p[s + 'o'])); continue
        h, ab = p[s + 'h']; dt = np.array([sg * np.sin(np.radians(ab)), -np.cos(np.radians(h)) * np.cos(np.radians(ab)), np.sin(np.radians(h))])
        Rt = B @ frame(dt, hx) @ frame(r['t'], hx).T; put(f'thigh.{s}', Rt); k = h - p[s + 'k']; ds = np.array([sg * np.sin(np.radians(ab)) * .6, -np.cos(np.radians(k)), np.sin(np.radians(k))]); Rs = B @ frame(ds, hx) @ frame(r['sh'], hx).T; put(f'shin.{s}', Rs)
        put(f'foot.{s}', ry(p['pel'][1] * .3 + sg * p[s + 'y']) @ rx(-(k + p[s + 'a']))); loc(f'toe.{s}', rx(-p[s + 'o']))
    return L, G
def jari(c):
    """lengkung jari lokal (telunjuk, jari lain, jempol) ke arah telapak"""
    o = {}
    for s in 'LR':
        r = REST[s]; th = r['buku']; sf = float(np.sign(np.cross(th, r['f']) @ r['telapak']))
        for b, a in ((f'index1.{s}', c[0]), (f'index2.{s}', c[0] * 1.25), (f'fingers1.{s}', c[1]), (f'fingers2.{s}', c[1] * 1.25)): o[b] = ax(th, sf * a)
        sm = float(np.sign(np.cross(r['telapak'], th) @ r['f']))
        for b, a in ((f'thumb1.{s}', c[2] * .8 + 14), (f'thumb2.{s}', c[2])): o[b] = ax(r['telapak'], sm * a * .7) @ ax(r['f'], (1 if s == 'L' else -1) * a * .35)
    return o
def fk(G, hips):
    pos = {'hips': np.array(hips, float)}
    for b in rig.NAMES[1:]: pa = rig.NAMES[P[IX[b]]]; pos[b] = pos[pa] + G[pa] @ (j[b] - j[pa])
    return pos
def low(G):
    pos = fk(G, (0, 0, 0)); m = 9
    for s in 'LR':
        f = f'foot.{s}'; y = j[f][1]
        for q, b in ((np.array([0, -y, -.055]), f), (np.array([0, -(j[f'toe.{s}'][1]), .0]), f'toe.{s}'), (np.array([0, -(j[f'toe.{s}'][1]), .055]), f'toe.{s}')): m = min(m, (pos[b] + G[b] @ q)[1])
    return m

CLIPS = {}
HIDUP = ('spine', 'chest', 'neck', 'head', 'shoulder.L', 'shoulder.R', 'upperarm.L', 'upperarm.R', 'forearm.L', 'forearm.R')
def _kali(a, b):
    ax_, ay, az, aw = a.T; bx, by, bz, bw = b.T; return np.stack([aw * bx + ax_ * bw + ay * bz - az * by, aw * by - ax_ * bz + ay * bw + az * bx, aw * bz + ax_ * by - ay * bx + az * bw, aw * bw - ax_ * bx - ay * by - az * bz], 1)
def _putar(a, th): return np.concatenate([a[None] * np.sin(th / 2)[:, None], np.cos(th / 2)[:, None]], 1)
def _puntir(q, a): t = 2 * np.arctan2(q[:, :3] @ a, q[:, 3]); return (t + np.pi) % (2 * np.pi) - np.pi, np.hypot(q[:, :3] @ a, q[:, 3])
def bagi_puntir(R):
    """siku hanya menekuk; puntiran lengan bawah pindah ke pergelangan dan dibagi ke tulang puntir"""
    for s in 'LR':
        u, f = REST[s]['u'], REST[s]['f']; t, _ = _puntir(R[f'forearm.{s}'], f); R[f'forearm.{s}'] = _kali(R[f'forearm.{s}'], _putar(f, -t)); R[f'hand.{s}'] = _kali(_putar(f, t), R[f'hand.{s}'])
        t, m = _puntir(R[f'hand.{s}'], f); R[f'pergelangan.{s}'] = _putar(f, t * .58); t, m = _puntir(R[f'upperarm.{s}'], u); R[f'lengan.{s}'] = _putar(u, -t * .8 * np.clip((m - .25) / .3, 0, 1))
def simpan(name, R, T, loop, dur, speed=0., **k):
    bagi_puntir(R)
    for b in R:
        q = R[b]
        for i in range(1, len(q)):
            if q[i] @ q[i - 1] < 0: q[i] = -q[i]
    CLIPS[name] = dict(len=dur, loop=loop, rot=R, hips=T / H, speed=speed, fps=(len(T) - 1) / dur, **k)
def bake(name, fn, dur, loop=True, hidup=.0, geser=0., tumpuan=False, fps=FPS):
    """pose kunci -> klip. hidup: kuatnya gerak halus badan dari rekaman; tumpuan: kaki dan panggul ikut rekaman berdiri"""
    N = max(2, int(round(dur * fps)) + 1); Ls = {b: np.zeros((N, 3, 3)) for b in rig.NAMES}; T = np.zeros((N, 3))
    for i in range(N):
        p = dict(BASE); p.update(fn(i / (N - 1))); L, G = pose(p)
        for b in rig.NAMES: Ls[b][i] = L[b]
        h = np.array(p['hips'], float) * H; T[i] = h + [0, -low(G) if p['ground'] > 0 else 0, 0]
    if hidup or tumpuan:
        D = DIAM_L; n = len(D['hips']) - 1; t = (geser + np.linspace(0, dur, N)) / KD.dt; m = max(2, int(.8 * fps))
        def ambil(A):
            i0 = np.floor(t).astype(int); u = (t - i0)[:, None]; B = gerak.campur(A[i0 % n], A[(i0 + 1) % n], u) if A.ndim == 3 else A[i0 % n] * (1 - u) + A[(i0 + 1) % n] * u
            if loop:   # ujung dilebur ke awal
                e = np.linspace(0, 1, m); e = (e * e * (3 - 2 * e))[:, None]; B[-m:] = gerak.campur(B[-m:], np.broadcast_to(B[0], B[-m:].shape), e) if A.ndim == 3 else B[-m:] * (1 - e) + B[0] * e
            return B
        for b in HIDUP:
            A = ambil(D[b]); M = gerak.rata(A); k = hidup * (1 if b[0] in 'scnh' and b[:4] != 'shou' else .7); jendela = 1. if loop else np.sin(np.linspace(0, np.pi, N))[:, None]; Ls[b] = Ls[b] @ gerak.vr(gerak.rv(M.T @ A) * k * jendela)
        if tumpuan:
            for b in ('hips', 'thigh.L', 'shin.L', 'foot.L', 'toe.L', 'thigh.R', 'shin.R', 'foot.R', 'toe.R'): Ls[b] = ambil(D[b])
            T = ambil(D['_h'])
    simpan(name, {b: np.array([quat(m) for m in Ls[b]]) for b in rig.NAMES}, T, loop, dur)
TUNDA = {'chest': 0., 'Lu': .010, 'Ru': .010, 'Lf': .022, 'Rf': .022, 'Lw': .035, 'Rw': .035, 'Lc': .030, 'Rc': .030, 'Lp': .022, 'Rp': .022, 'neck': -.012, 'head': -.018}
def keys(ks, loop=True, tunda=1.):
    """ks: [(t 0..1, dict)] -> kurva mulus lewat semua kunci. Ujung anggota badan sedikit tertinggal dari badan (gerak susulan)."""
    ts = [k[0] for k in ks]; cur = {}; full = []
    for _, d in ks: cur = {**cur, **d}; full.append(dict(cur))
    if loop and ts[-1] < 1: ts.append(1.); full.append(full[0])
    nama = set().union(*full); F = {}
    for k in nama:
        Y = np.array([np.atleast_1d(np.asarray(f.get(k, BASE.get(k)), float)) for f in full]); X = np.array(ts, float)
        if len(X) == 1: F[k] = (lambda y: (lambda t: y))(Y[0]); continue
        if loop: X3 = np.r_[X[:-1] - 1, X, X[1:] + 1]; Y3 = np.r_[Y[:-1], Y, Y[1:]]
        else: X3 = np.r_[X[0] - .2, X, X[-1] + .2]; Y3 = np.r_[Y[:1], Y, Y[-1:]]
        F[k] = PchipInterpolator(X3, Y3)
    def f(t):
        o = {}
        for k in F: v = F[k](t - TUNDA.get(k, 0.) * tunda if loop else np.clip(t - TUNDA.get(k, 0.) * tunda, 0, 1)); o[k] = v if len(v) > 1 else float(v[0])
        return o
    return f
def napas(f, amp=1., cyc=2):
    def g(t):
        p = {**BASE, **f(t)}; s = np.sin(t * 2 * np.pi * cyc); q = dict(p); A = lambda k: np.asarray(p[k], float); q['chest'] = A('chest') + [-.9 * s * amp, 0, 0]; q['spine'] = A('spine') + [.4 * s * amp, 0, 0]; q['neck'] = A('neck') + [.6 * s * amp, 0, 0]
        for k in ('Ls', 'Rs'): q[k] = A(k) + [.8 * s * amp, 0]
        return q
    return g

# ---------- dari rekaman ----------
def bake_G(name, G, dur, loop=True, tanah=True, tangan=(18, 24, 12), speed=0.):
    """rotasi global per bingkai -> klip. Tinggi panggul dihitung dari telapak terendah."""
    L, A = gerak.lokal({k: v for k, v in G.items() if k != '_h'}, jari(tangan)); N = len(G['hips']); T = np.array(G['_h'], float).copy(); F = []; y = np.array([-low({b: A[b][i] for b in rig.NAMES}) for i in range(N)])
    if callable(tanah): T[:, 1] = tanah(y)
    elif tanah: T[:, 1] = y
    for i in range(N): F.append(fk({b: A[b][i] for b in rig.NAMES}, T[i]))
    simpan(name, {b: np.array([quat(m) for m in L[b]]) for b in rig.NAMES}, T, loop, dur, speed); return F
def tutup(G): return {q: np.concatenate([v, v[:1]]) for q, v in G.items()}
def laju_tapak(F, dur):
    """kecepatan mundur kaki tumpu (tinggi panggul per detik) dan sisa geserannya (m)"""
    z = np.array([[f['foot.L'], f['toe.L']] for f in F]); n = len(z) - 1; a, b = int(.10 * n), int(.40 * n); p = z[a:b, :, 2].mean(1); t = np.arange(a, b) / n * dur; k = np.polyfit(t, p, 1); return -k[0] / H, float(np.abs(p - np.polyval(k, t)).max())
def ayun(G, pinggul=1., bahu=1., lengan=1.):
    """gaya berjalan: besar kecilnya ayunan pinggul, bahu, dan lengan"""
    o = dict(G)
    for b, k in (('hips', pinggul), ('chest', bahu)): o[b] = gerak.lebih(G[b], k)
    for s in 'LR':
        for b in ('upperarm.', 'forearm.'): o[b + s] = gerak.lebih(G[b + s], lengan)
        o['hand.' + s] = o['forearm.' + s] @ np.swapaxes(G['forearm.' + s], -1, -2) @ G['hand.' + s]
        o['shoulder.' + s] = o['chest'] @ np.swapaxes(G['chest'], -1, -2) @ G['shoulder.' + s]
    return o
def langkah(name, sumber, sikap, gaya=(1, 1, 1), lengan=0., tangan=(18, 24, 12), lompat=False):
    k = gerak.Klip(sumber, j); k.arah(3, k.n - 4); G, dur = gerak.siklus(k, 32, lengan=lengan, sikap=sikap); G = ayun(G, *gaya)
    def halus(y): w = np.array([1, 3, 4, 3, 1]) / 12.; e = np.r_[y[-3:-1], y, y[1:3]]; return np.convolve(e, w, 'valid')
    def terbang(y): m = halus(y); n = len(y); t = np.linspace(0, 1, n); w = np.exp(-(np.arange(-6, 7) / 3.) ** 2); w /= w.sum(); m = np.convolve(np.r_[m[-7:-1], m, m[1:7]], w, 'valid'); return m + .022 * H * np.cos(4 * np.pi * (t - .47))
    F = bake_G(name, tutup(G), 1., tanah=terbang if lompat else halus, tangan=tangan); v, sisa = laju_tapak(F, 1.); CLIPS[name].update(speed=v / dur if not lompat else 2.9, dur=dur); print('langkah', name, 'putaran %.2f s' % dur, 'laju %.2f H/s' % CLIPS[name]['speed'], 'sisa geser %.1f cm' % (sisa * 100))
langkah('walk', 'jalan_b', dict(hips=2, spine=3, chest=1, neck=9, head=3), lengan=-1)
langkah('walk_f', 'jalan_f', dict(hips=1, spine=2, chest=-1, neck=8, head=3), (1.45, 1.1, 1.15), lengan=-2)
langkah('walk_slow', 'pelan_a', dict(hips=3, spine=6, chest=5, neck=13, head=8), (.9, .8, .6), lengan=-3)
langkah('run', 'lari_c', dict(hips=8, spine=9, chest=6, neck=9, head=1), lengan=1, tangan=(55, 60, 30), lompat=True)

KD = gerak.Klip('diam_a', j); KD.hadap(); LD = gerak.buka_lengan(KD); DIAM = gerak.potong(KD, .3, 14.2, 1.2, LD, dict(hips=0, spine=1, chest=-1, neck=8, head=2))
DIAM = gerak.rapat(DIAM, 3.5, 5.); DIAM_L = gerak.lokal({k: v for k, v in DIAM.items() if k != '_h'})[0]; DIAM_L['_h'] = DIAM['_h'].copy(); DIAM_L['_h'][:, 1] = [-low({b: gerak.lokal({k: v[i:i+1] for k, v in DIAM.items() if k != '_h'})[1][b][0] for b in rig.NAMES}) for i in range(len(DIAM['_h']))]
def diam(name, sumber, a, b, sikap=None, kaki=True, tangan=(18, 24, 12)):
    """potongan berdiri; kaki=False memakai tumpuan kaki dari klip diam utama"""
    k = gerak.Klip(sumber, j); k.hadap(); G = gerak.potong(k, a, b, .9, gerak.buka_lengan(k), sikap or dict(hips=0, spine=1, chest=-1, neck=8, head=2))
    if not kaki:
        n = len(G['hips']); t = np.arange(n); 
        for q in ('hips', 'thigh.L', 'shin.L', 'foot.L', 'toe.L', 'thigh.R', 'shin.R', 'foot.R', 'toe.R', '_h'):
            v = DIAM[q][:n].copy(); m = min(24, n // 4); u = np.linspace(0, 1, m); u = u * u * (3 - 2 * u); e = DIAM[q][n:n + m] if len(DIAM[q]) >= n + m else v[-m:]; v[-m:] = gerak.campur(v[-m:], np.broadcast_to(v[0], v[-m:].shape), u[:, None]) if v.ndim == 3 else v[-m:] * (1 - u[:, None]) + v[0] * u[:, None]; G[q] = v
    else: h = G.pop('_h'); G = gerak.rapat(G, 4.5, 5.5); G['_h'] = h
    bake_G(name, G, (len(G['hips']) - 1) * k.dt, tangan=tangan)
bake_G('idle', DIAM, (len(DIAM['hips']) - 1) * KD.dt)
diam('idle2', 'diam_d', .2, 6.6)
# ---------- berdiri: pose kunci ditambah tumpuan dan ayunan badan dari rekaman ----------
def berdiri(name, ks, dur, hidup=1., geser=0., loop=True, amp=1.): bake(name, napas(keys(ks, loop), amp), dur, loop, hidup=hidup, geser=geser, tumpuan=True)
ATAS = (0, .55, -.85); DAL_L, DAL_R = (-1, .1, 0), (1, .1, 0)     # telapak ke atas-belakang; telapak saling berhadapan
RK = dict(Lu=(.16, -1, .02), Lf=(.02, -1, .32)); RKR = dict(Ru=(-.16, -1, .02), Rf=(-.02, -1, .32))
berdiri('idle_sad', [(0, dict(spine=(7, 0, 0), chest=(7, 0, 0), neck=(18, 0, 0), head=(13, 4, 0), Ls=(-3, 7), Rs=(-3, 7), Lu=(.12, -1, .08), Ru=(-.12, -1, .08))), (.5, dict(head=(16, -5, 1)))], 6., .7, 2.)
T_R = dict(Ru=(-.26, -1, .26), Rf=(.20, .10, 1), Rp=(.55, .8, 0), Rc=(16, 26, 8)); T_L = dict(Lu=(.26, -1, .26), Lf=(-.20, .10, 1), Lp=(-.55, .8, 0), Lc=(16, 26, 8))
SA_R = dict(Ru=(-.17, -1, .10), Rf=(.10, -.55, 1), Rp=(1, 0, -.2), Rc=(28, 36, 14)); SA_L = dict(Lu=(.17, -1, .10), Lf=(-.10, -.55, 1), Lp=(-1, 0, -.2), Lc=(28, 36, 14))
berdiri('talk1', [(0, {**RK, **SA_R, 'head': (-3, 3, 0)}), (.10, {**T_R, 'head': (2, -2, 2), 'chest': (-1, 3, 0)}), (.18, dict(Rf=(.05, -.12, 1))), (.26, dict(Rf=(-.18, .22, 1), Rp=(.2, .95, .2), head=(-5, -4, -2))), (.36, dict(Rf=(-.05, -.02, 1), head=(3, 0, 0))), (.46, dict(Rf=(.24, .34, 1), Rp=(.75, .55, -.2), chest=(-3, -3, 0), head=(-4, 4, 1))), (.56, dict(Rf=(.12, -.05, 1), head=(4, 2, 0))), (.70, {**SA_R, 'head': (-2, -3, 0), 'chest': (-2, 0, 0)}), (.85, dict(Rf=(.05, -.62, 1), head=(0, 4, 0)))], 6.4, 1.1, .5)
berdiri('talk2', [(0, {**T_L, **T_R, 'Lf': (-.32, -.05, 1), 'Rf': (.32, -.05, 1), 'Lp': (-.9, .3, 0), 'Rp': (.9, .3, 0)}), (.12, dict(Lf=(.10, .18, 1), Rf=(-.10, .18, 1), Lp=(-.3, .95, 0), Rp=(.3, .95, 0), head=(-6, 0, 3), chest=(-4, 0, 0))), (.22, dict(Lf=(.05, .02, 1), Rf=(-.05, .02, 1), head=(2, -2, 0))), (.36, dict(Lf=(-.30, .02, 1), Rf=(-.16, .26, 1), Lp=(-.8, .5, 0), head=(-2, -6, 0), chest=(-2, -5, 0))), (.48, dict(Rf=(-.02, .06, 1), head=(4, -3, 0))), (.60, dict(Lf=(.14, .24, 1), Rf=(.26, .0, 1), Lp=(-.2, .95, 0), head=(-4, 6, 0), chest=(-2, 5, 0))), (.72, dict(Lf=(.0, .02, 1), head=(3, 3, 0))), (.86, dict(Lf=(-.32, -.12, 1), Rf=(.32, -.12, 1), Lp=(-.95, .2, 0), Rp=(.95, .2, 0), head=(-2, 0, 0), chest=(-2, 0, 0)))], 7., 1.1, 4.)
berdiri('talk3', [(0, {**SA_L, **SA_R}), (.14, dict(Ru=(-.12, -1, .22), Rf=(.62, .42, .72), Rp=(.1, -.2, -1), Rc=(12, 18, 10), head=(2, 3, 0), chest=(0, 2, 0))), (.30, dict(Rf=(.58, .36, .76), head=(-3, -3, 2))), (.44, {**T_R, 'Rf': (-.08, .10, 1), 'head': (3, -4, 0), 'chest': (-2, -3, 0)}), (.54, dict(Rf=(-.24, .30, 1), Rp=(.1, .98, .1), head=(-5, 0, 0))), (.66, dict(Rf=(-.05, -.05, 1), head=(3, 3, 0))), (.80, {**SA_R, 'head': (-1, 4, 0), 'chest': (-2, 0, 0)})], 6.8, 1.1, 8.)
EX = dict(Ru=(-.38, -1, .38), Rf=(-.28, .42, 1), Rp=(.35, .9, .25), Rc=(8, 14, 2))
berdiri('explain', [(0, {**SA_L, **EX, 'head': (-2, 5, 0), 'chest': (-2, 4, 0)}), (.13, dict(Rf=(-.62, .30, .85), Rp=(.1, .95, .3), head=(-4, -8, 0), chest=(-2, -7, 0))), (.24, dict(Rf=(-.50, .12, .9), head=(1, -4, 0))), (.38, {**T_L, 'Lf': (.16, .34, 1), 'Lp': (-.2, .95, .1), 'Ru': (-.42, -.85, .45), 'Rf': (-.30, .62, .9), 'Rc': (0, 58, 30), 'Rp': (.7, .1, .7), 'head': (-5, 7, 0), 'chest': (-3, 5, 0)}), (.50, dict(Lf=(.04, .10, 1), Rf=(-.30, .34, 1), head=(3, 2, 0))), (.62, dict(Lf=(.22, .30, 1), Rf=(-.30, .52, .95), Rc=(8, 14, 2), Rp=(.2, .95, .3), head=(-4, -5, 0), chest=(-2, -4, 0))), (.78, {**SA_L, 'Ru': (-.24, -1, .30), 'Rf': (.10, .06, 1), 'Rp': (.7, .7, 0), 'Rc': (18, 26, 8), 'head': (2, 4, 0), 'chest': (-2, 2, 0)})], 7.2, 1.1, 1.)
berdiri('point', [(0, dict(Ru=(-.70, .02, .72), Rf=(-.62, .16, .78), Rp=(.3, -.95, 0), Rc=(0, 78, 48), chest=(-3, -12, 0), head=(-3, -14, 0), Rs=(6, 4))), (.35, dict(Rf=(-.58, .22, .80), head=(-1, 6, 0), chest=(-2, -8, 0))), (.7, dict(Rf=(-.64, .13, .76), head=(-2, 10, 0)))], 4.8, .8, 6.)
berdiri('write', [(0, dict(Ru=(-.34, -.02, .94), Rf=(.14, .72, .70), Rp=(.45, -.30, .85), Rc=(52, 66, 46), Rw=(-18, 0), Rs=(9, 6), **RK, head=(-9, -4, 0), neck=(4, 0, 0), chest=(-3, 2, 0)))] + [((i + 1) / 15, dict(Ru=(-.34 - .022 * i + .012 * (i % 2), -.02 + .045 * (i % 2), .94), Rf=(.14 - .030 * i, .72 + (.13 if i % 2 else 0) - (.05 if i % 3 == 0 else 0), .70), head=(-9 + (i % 3), -4 - i * 1.1, 0), chest=(-3, 2 - .55 * i, 0))) for i in range(13)], 5.2, .5, 3.)
berdiri('hapus', [(0, dict(Ru=(-.20, .10, .97), Rf=(.22, .62, .75), Rp=(.2, -.15, 1), Rc=(12, 16, 8), Rw=(-22, 0), Rs=(9, 6), **RK, head=(-8, 3, 0), chest=(-4, 6, 0)))] + [((i + 1) / 9, dict(Ru=(-.20 - .05 * i, .18 if i % 2 else -.10, .95), Rf=(.22 - .06 * i, .78 if i % 2 else .42, .72), head=(-12 if i % 2 else -4, 3 - i * 1.6, 0), chest=(-5 if i % 2 else -1, 6 - 1.8 * i, 0))) for i in range(7)], 3.8, .5, 9.)
berdiri('think', [(0, dict(Lu=(.06, -1, .40), Lf=(-.95, .10, .42), Lp=(0, -.5, -1), Lc=(34, 40, 18), Rx=(-.030, -.135, .118), Rxh=1, Re=(-.45, -1, .15), Rp=(.25, .1, -1), Rpd=1, Rc=(22, 74, 24), Rw=(6, 0), neck=(9, 0, 0), head=(3, 6, 4))), (.4, dict(head=(-6, -5, 1), Rc=(30, 74, 24))), (.75, dict(head=(0, 2, 4)))], 6.5, .9, 5.)
berdiri('lipat', [(0, dict(Lu=(.12, -1, .34), Lf=(-.93, .16, .36), Lp=(.1, -.3, -1), Lc=(34, 40, 16), Ru=(-.12, -1, .40), Rf=(.90, .06, .46), Rp=(-.1, -.3, -1), Rc=(34, 40, 16), head=(-3, 4, 0))), (.5, dict(head=(-2, -6, 1)))], 7., 1., 7.)
berdiri('pinggang', [(0, dict(Lu=(.62, -.80, -.16), Lf=(-.62, -.62, .30), Lp=(-.6, -.2, -.8), Lc=(30, 40, 10), Lw=(18, 0), Ru=(-.62, -.80, -.16), Rf=(.62, -.62, .30), Rp=(.6, -.2, -.8), Rc=(30, 40, 10), Rw=(18, 0), head=(-4, 5, 0))), (.5, dict(head=(-3, -7, 0)))], 7., 1., 0.)
berdiri('phone', [(0, dict(Ru=(-.12, -1, .30), Rf=(.34, .34, .95), Rp=(.35, .85, -.45), Rc=(26, 40, 8), **RK, neck=(20, 0, 0), head=(15, 6, 0))), (.3, dict(Rc=(26, 40, 26))), (.36, dict(Rc=(26, 40, 8))), (.6, dict(Rf=(.32, .38, .94), head=(17, 4, 0), Rc=(26, 40, 26))), (.66, dict(Rc=(26, 40, 8)))], 5., .6, 4.)
berdiri('read', [(0, dict(Ru=(-.15, -1, .32), Rf=(.34, .20, 1), Rp=(.80, .62, 0), Lu=(.15, -1, .32), Lf=(-.34, .20, 1), Lp=(-.80, .62, 0), Rc=(18, 26, 6), Lc=(18, 26, 6), neck=(16, 0, 0), head=(14, 4, 0))), (.5, dict(head=(16, -5, 0)))], 6., .6, 1.)
berdiri('serve', [(0, dict(spine=(8, 0, 0), Ru=(-.17, -1, .38), Rf=(.22, -.05, 1), Rp=(.9, -.3, 0), Lu=(.17, -1, .38), Lf=(-.22, -.05, 1), Lp=(-.7, .6, 0), Rc=(55, 62, 34), Lc=(34, 40, 20), neck=(12, 0, 0), head=(10, 0, 0))), (.18, dict(Rf=(-.12, .0, 1), head=(11, -8, 0), chest=(0, -5, 0))), (.32, dict(Rf=(.10, .14, 1))), (.46, dict(Rf=(.26, -.10, 1), Lf=(.06, .06, 1), head=(10, 8, 0), chest=(0, 5, 0))), (.70, dict(Rf=(.06, .10, 1), head=(4, 0, 0)))], 4.8, .7, 6.)
berdiri('jam', [(0, dict(**RK, **RKR)), (.25, dict(Lu=(.14, -.92, .42), Lf=(-.72, .34, .62), Lp=(0, -.75, -.4), neck=(17, 6, 0), head=(12, 8, 3))), (.62, dict(Lf=(-.70, .36, .62), head=(13, 7, 3))), (1, dict(BASE, **RK, **RKR))], 2.8, .6, 3., False)
GK = dict(hips=(0, (H - .012) / H, 0), Rx=(-.085, 1.50, -.075), Re=(-.9, .1, -.1), Rp=(.8, -.1, .5), Rpd=1, Rc=(34, 40, 14))
berdiri('garuk', [(0, dict(**RK, **RKR, **{**GK, 'Rc': (20, 30, 14)}, Rxb=0.)), (.28, dict(Rxb=1., Rc=(34, 40, 14), neck=(15, 0, 0), head=(8, 6, -7))), (.38, dict(Rx=(-.090, 1.475, -.08))), (.47, dict(Rx=(-.080, 1.51, -.07))), (.56, dict(Rx=(-.090, 1.475, -.08), head=(9, 4, -7))), (.65, dict(Rx=(-.085, 1.50, -.075))), (1, dict(**RK, **RKR, Rxb=0., neck=BASE['neck'], head=BASE['head'], Rc=(20, 30, 14)))], 3.2, .5, 6., False)
berdiri('regang', [(0, dict(**RK, **RKR)), (.35, dict(Lu=(.55, .75, -.10), Lf=(-.35, .9, -.10), Lp=(0, .2, 1), Ru=(-.55, .75, -.10), Rf=(.35, .9, -.10), Rp=(0, .2, 1), Ls=(16, 0), Rs=(16, 0), Lc=(40, 46, 20), Rc=(40, 46, 20), spine=(-6, 0, 0), chest=(-9, 0, 2), neck=(-2, 0, 0), head=(-10, 0, 0))), (.6, dict(chest=(-10, 0, -4), spine=(-7, 0, -3))), (1, dict(BASE, **RK, **RKR))], 3.4, .4, 2., False)
# gestur sekali jalan
berdiri('nod', [(0, dict()), (.22, dict(neck=(17, 0, 0), head=(6, 0, 0), chest=(1, 0, 0))), (.42, dict(neck=(6, 0, 0), head=(-6, 0, 0))), (.60, dict(neck=(14, 0, 0), head=(3, 0, 0))), (1, dict(BASE))], 1.4, .5, 0., False)
berdiri('geleng', [(0, dict()), (.18, dict(neck=(8, 8, 0), head=(-3, 13, 0))), (.38, dict(neck=(8, -8, 0), head=(-3, -14, 0))), (.56, dict(neck=(8, 6, 0), head=(-3, 10, 0))), (.74, dict(neck=(8, -3, 0), head=(-4, -5, 0))), (1, dict(BASE))], 1.6, .5, 4., False)
berdiri('bahu', [(0, dict()), (.28, dict(Ls=(15, 0), Rs=(15, 0), Lu=(.30, -1, .18), Lf=(.42, -.02, 1), Lp=(-.1, 1, .1), Ru=(-.30, -1, .18), Rf=(-.42, -.02, 1), Rp=(.1, 1, .1), Lc=(12, 18, 4), Rc=(12, 18, 4), head=(-4, 0, 7), neck=(10, 0, 0))), (.55, dict(Ls=(12, 0), Rs=(12, 0), head=(-4, 0, 6))), (1, dict(BASE))], 1.9, .5, 5., False)
berdiri('greet', [(0, dict()), (.26, dict(Ru=(-.26, -.95, .45), Rf=(.74, .42, .52), Rp=(.1, -.1, -1), Rc=(8, 12, 6), spine=(7, 0, 0), chest=(6, 0, 0), neck=(13, 0, 0), head=(6, 0, 0))), (.58, dict(spine=(8, 0, 0), chest=(7, 0, 0))), (1, dict(BASE))], 2.1, .5, 3., False)
berdiri('wave', [(0, dict()), (.20, dict(Ru=(-.78, -.12, .38), Rf=(-.18, 1, .25), Rp=(.1, 0, 1), Rc=(6, 9, 2), Rs=(8, 0), head=(-4, -4, 3), chest=(-3, -3, 2))), (.33, dict(Rf=(-.55, 1, .22), Rw=(0, 8))), (.46, dict(Rf=(-.02, 1, .25), Rw=(0, -8))), (.59, dict(Rf=(-.52, 1, .22), Rw=(0, 8))), (.72, dict(Rf=(-.08, 1, .25), Rw=(0, -6))), (1, dict(BASE))], 2.3, .5, 8., False)
berdiri('pintu', [(0, dict()), (.30, dict(Ru=(-.22, -.62, .75), Rf=(.06, .12, 1), Rp=(.75, -.45, .3), Rc=(20, 26, 14), chest=(0, 7, 0), spine=(4, 0, 0), head=(4, -3, 0))), (.42, dict(Rc=(58, 64, 34))), (.68, dict(Ru=(-.26, -.40, .92), Rf=(-.10, .10, 1), spine=(7, 0, 0), chest=(2, 12, 0))), (.80, dict(Rc=(20, 26, 14))), (1, dict(BASE))], 1.7, .4, 1., False)

# ---------- membawa, mengangkat, meletakkan ----------
KOTAK = .165   # setengah lebar benda pada tangan
BW = dict(Lx=(KOTAK, .985, .27), Rx=(-KOTAK, .985, .27), Lp=(-1, .5, -.1), Rp=(1, .5, -.1), Lc=(46, 52, 26), Rc=(46, 52, 26), Lw=(8, 0), Rw=(8, 0), Le=(.55, -.8, -.45), Re=(-.55, -.8, -.45), spine=(-2, 0, 0), chest=(-4, 0, 0), neck=(10, 0, 0), head=(-1, 0, 0))
KAKI = dict(Lm=(.125, j['foot.L'][1], -.01), Rm=(-.125, j['foot.R'][1], .03), ground=0., Ly=10, Ry=12)
def panggul(y, z, x=0.): return (x, y / H, z / H)
bake('bawa', napas(keys([(0, {**BW, **KAKI, 'hips': panggul(H - .012, -.035)})])), 4., hidup=.5, geser=2.)
def ambil(name, y, z, turun, maju, leh, ks=.0):
    """dari berdiri: menekuk, memegang benda di (y,z), lalu mengangkatnya ke depan dada"""
    diam_ = {**BW, **KAKI, **{k: BASE[k] for k in ('spine', 'chest', 'neck', 'head')}, 'hips': panggul(H - .012, -.035), 'Lx': (.25, .78, .06), 'Rx': (-.25, .78, .06), 'Lp': (-1, 0, -.3), 'Rp': (1, 0, -.3), 'Lc': (20, 30, 14), 'Rc': (20, 30, 14), 'Lw': (0, 0), 'Rw': (0, 0)}
    bawah = dict(hips=panggul(H - turun, -.035 - maju), pel=(leh * .35, 0, 0), spine=(leh * .35, 0, 0), chest=(leh * .30, 0, 0), neck=(4, 0, 0), head=(4, 0, 0))
    ks_ = [(0, diam_), (.30, {**bawah, 'Lx': (KOTAK + .07, y + .03, z), 'Rx': (-KOTAK - .07, y + .03, z), 'Lp': (-1, .1, 0), 'Rp': (1, .1, 0)}), (.42, {'Lx': (KOTAK, y, z), 'Rx': (-KOTAK, y, z), 'Lc': (46, 52, 26), 'Rc': (46, 52, 26), 'Lp': (-1, .4, 0), 'Rp': (1, .4, 0)}), (.50, {}),
           (.74, {'hips': panggul(H - turun * .35, -.035 - maju * .5), 'pel': (leh * .12, 0, 0), 'spine': (leh * .10, 0, 0), 'chest': (leh * .06, 0, 0), 'Lx': (KOTAK, y + (.985 - y) * .62, .27 + (z - .27) * .35), 'Rx': (-KOTAK, y + (.985 - y) * .62, .27 + (z - .27) * .35)}), (1, {**BW, 'hips': panggul(H - .012, -.035), 'pel': (0, 0, 0)})]
    f = keys(ks_, False, 0.); dur = 1.9 if turun > .2 else 1.5; bake(name, napas(f, .3), dur, False); bake(name.replace('angkat', 'letak'), lambda t: napas(f, .3)(1 - t), dur * .95, False)
ambil('angkat_lantai', .17, .40, .40, .20, 62); ambil('angkat_meja', .84, .46, .035, .03, 16)

# ---------- kerja ----------
bake('sweep', keys([(0, dict(spine=(13, 0, 0), chest=(8, 16, 0), neck=(13, 0, 0), head=(6, -8, 0), Ru=(-.12, -1, .48), Rf=(.35, -.55, .8), Rp=(.8, 0, -.5), Lu=(.14, -.9, .52), Lf=(-.35, .05, .9), Lp=(-.6, .5, -.5), Rc=(70, 78, 46), Lc=(70, 78, 46), Lh=(9, 6), Lk=13, Rh=(-7, 6), Rk=8, hips=(.02, 0, 0), pel=(2, 5, 0))), (.40, dict(chest=(9, -18, 0), spine=(14, -8, 0), Rf=(-.25, -.6, .75), Lf=(-.55, -.05, .85), head=(6, 9, 0), hips=(-.03, 0, 0), pel=(2, -5, 0), Lh=(6, 6), Rh=(-4, 6), Lk=10, Rk=12)), (.55, dict(chest=(8, -15, 0)))]), 2.1)
bake('fix', napas(keys([(0, dict(Lh=(85, 12), Lk=118, La=30, Rh=(8, 6), Rk=98, Ra=-40, Ro=40, spine=(18, 0, 0), chest=(8, 0, 0), neck=(10, 0, 0), head=(8, 0, 0), Ru=(-.15, -1, .55), Rf=(.2, -.35, 1), Rp=(.9, -.2, 0), Lu=(.2, -1, .5), Lf=(-.1, -.45, 1), Lp=(-.6, .6, 0), Rc=(65, 72, 44), Lc=(45, 50, 25))), (.2, dict(Rf=(.2, .15, 1), chest=(7, -3, 0))), (.35, dict(Rf=(.2, -.4, 1), chest=(9, 2, 0))), (.55, dict(Rf=(.2, .15, 1))), (.7, dict(Rf=(.2, -.4, 1)))])), 2.2, hidup=.4)

# ---------- duduk (panggul di tinggi betis; game menaruh node pada tinggi kursi) ----------
S = dict(Lh=(82, 7), Lk=80, Rh=(82, 7), Rk=84, Ly=6, Ry=6, spine=(4, 0, 0), chest=(0, 0, 0), neck=(8, 0, 0), head=(-6, 0, 0))
BAWAH = (0, -1, -.1); DL = dict(Lu=(.30, -.88, .42), Lf=(-.55, .06, .85), Lp=BAWAH, Lw=(0, 0), Lc=(16, 22, 8)); DR = dict(Ru=(-.30, -.88, .42), Rf=(.55, .06, .85), Rp=BAWAH, Rw=(0, 0), Rc=(16, 22, 8))
sit = {**S, **DL, **DR}
def duduk(name, ks, dur, hidup=.9, geser=0., loop=True, amp=1.): bake(name, napas(keys(ks, loop), amp), dur, loop, hidup=hidup, geser=geser)
duduk('sit', [(0, sit), (.35, dict(head=(-7, 9, 1), neck=(8, 4, 0))), (.7, dict(head=(-5, -8, -1), neck=(9, -3, 0)))], 8., 1., 1.)
duduk('sit_write', [(0, {**sit, 'spine': (13, 0, 0), 'chest': (9, 0, 0), 'neck': (20, 0, 0), 'head': (12, 5, 2), 'Ru': (-.30, -.80, .55), 'Rf': (.45, -.06, .9), 'Rp': (.72, -.70, 0), 'Rc': (50, 58, 42), 'Rw': (-10, 0)})] + [((i + 1) / 13, dict(Rf=(.45 - .018 * i, -.06 + .014 * (i % 2), .9), Rw=(-10 + 5 * (i % 2), 3 * (i % 3) - 3), head=(12 + (i % 2), 5 - i * .6, 2))) for i in range(11)], 4.6, .7, 3.)
duduk('sit_hand', [(0, {**sit, 'Ru': (-.20, .90, .28), 'Rf': (.05, 1, .10), 'Rp': (.1, 0, 1), 'Rc': (5, 7, 2), 'Rs': (17, 0), 'chest': (-3, 0, 4), 'head': (-11, 4, -2)}), (.3, dict(Rf=(-.08, 1, .10), Ru=(-.22, .90, .26))), (.6, dict(Rf=(.08, 1, .12), head=(-13, -4, -2)))], 2.6, .8, 5.)
duduk('sit_chat', [(0, {**sit, 'chest': (0, 22, 0), 'spine': (4, 14, 0), 'neck': (6, 14, 0), 'head': (-4, 16, 4), 'Rf': (.2, .3, 1), 'Rp': (.4, .9, 0), 'Rc': (16, 24, 8)}), (.18, dict(Rf=(.02, .50, .9), Rp=(.2, .95, .2), head=(3, 13, 0))), (.32, dict(Rf=(.10, .28, 1), head=(-4, 15, 3))), (.5, dict(Rf=(.4, .16, .9), Rp=(.8, .4, 0), head=(-8, 18, 6))), (.72, dict(Rf=(.1, .42, .9), Rp=(.3, .9, .1), head=(1, 13, 2)))], 4.4, 1., 7.)
duduk('sit_bored', [(0, {**sit, 'spine': (16, 0, 0), 'chest': (10, 0, 4), 'neck': (12, 0, 0), 'head': (6, 10, 14), 'Lx': (.088, -.125, .070), 'Lxh': 1, 'Le': (.7, -1, .5), 'Lp': (-1, .25, -.15), 'Lc': (14, 34, 6), 'Lw': (-6, 0)}), (.5, dict(head=(9, 7, 16)))], 6., .5, 4.)
duduk('sit_sad', [(0, {**S, 'spine': (20, 0, 0), 'chest': (14, 0, 0), 'neck': (20, 0, 0), 'head': (14, 0, 0), 'Lx': (.055, .125, .400), 'Rx': (-.050, .110, .385), 'Le': (.7, -.9, -.2), 'Re': (-.7, -.9, -.2), 'Lp': (-1, -.35, -.2), 'Rp': (1, -.35, -.2), 'Lc': (34, 44, 20), 'Rc': (40, 50, 22)}), (.5, dict(head=(18, 4, 0)))], 6., .7, 0., amp=1.4)
duduk('sit_santai', [(0, {**S, 'Lx': (.150, .112, .300), 'Rx': (-.155, .112, .285), 'Le': (.8, -.5, -.6), 'Re': (-.8, -.5, -.6), 'Lp': (-.25, -1, -.1), 'Rp': (.25, -1, -.1), 'Lc': (18, 26, 10), 'Rc': (20, 28, 10)}), (.35, dict(head=(-7, 9, 1), neck=(8, 4, 0))), (.7, dict(head=(-5, -8, -1), neck=(9, -3, 0)))], 8., 1., 6.)
duduk('sit_read', [(0, {**S, 'spine': (12, 0, 0), 'chest': (6, 0, 0), 'neck': (18, 0, 0), 'head': (14, 3, 0), 'Lu': (.17, -.9, .45), 'Lf': (-.32, .12, .95), 'Lp': (-.80, .62, 0), 'Ru': (-.17, -.9, .45), 'Rf': (.32, .12, .95), 'Rp': (.80, .62, 0), 'Lc': (18, 26, 6), 'Rc': (18, 26, 6)}), (.5, dict(head=(16, -4, 0)))], 6., .6, 2.)
duduk('ride', [(0, dict(Lh=(72, 12), Lk=86, La=8, Rh=(72, 12), Rk=86, Ra=8, Ly=2, Ry=2, spine=(8, 0, 0), chest=(5, 0, 0), neck=(2, 0, 0), head=(-10, 0, 0), Lu=(.28, -.72, .66), Lf=(.02, -.16, 1), Lp=(-.15, -1, 0), Ru=(-.28, -.72, .66), Rf=(-.02, -.16, 1), Rp=(.15, -1, 0), Lc=(62, 70, 44), Rc=(62, 70, 44)))], 5., .4, 1., amp=.5)
bake('lie', napas(lambda t: dict(ground=0., hips=(0, .11, 0), pel=(-90, 0, 0), spine=(0, 0, 0), chest=(0, 0, 0), neck=(10, 0, 0), head=(4, 10, 0), Lh=(4, 5), Rh=(12, 6), Rk=24, Lu=(.3, -1, .02), Lf=(-.1, -1, .2), Lp=(-.6, 0, -.8), Ru=(-.35, -.75, .35), Rf=(.75, -.35, .35), Rp=(0, 0, -1)), 1.2, 3), 9.)
duduk('lamp', [(0, {**S, 'spine': (14, 0, 0), 'chest': (8, 0, 0), 'neck': (16, 0, 0), 'head': (10, 0, -8), **DL, 'Rx': (-.088, -.115, .085), 'Rxh': 1, 'Re': (-.6, -1, .5), 'Rp': (1, .2, -.35), 'Rc': (16, 40, 8), 'Rw': (-4, 0)}), (.5, dict(head=(13, 0, -10)))], 6., .6, 6.)
# turun ke kursi dan bangkit: telapak kaki tetap di tempat, badan condong ke depan sebagai penyeimbang
_, G0 = pose({**BASE, **sit}); y0 = -low(G0); FK0 = fk(G0, (0, y0, 0)); KS = {s + 'm': tuple(FK0[f'foot.{s}']) for s in 'LR'}; zk = (FK0['foot.L'][2] + FK0['foot.R'][2]) / 2
tegak = {**BASE, **KS, 'ground': 0., 'Ly': 6, 'Ry': 6, 'hips': panggul(H - .012, zk - .02)}
TR = [(0, tegak), (.22, dict(hips=panggul(H - .06, zk - .06), pel=(14, 0, 0), spine=(8, 0, 0), chest=(4, 0, 0), neck=(4, 0, 0), head=(0, 0, 0), Lu=(.20, -1, .16), Ru=(-.20, -1, .16))),
      (.55, dict(hips=panggul(y0 + (H - y0) * .34, zk * .30), pel=(30, 0, 0), spine=(10, 0, 0), chest=(6, 0, 0), neck=(0, 0, 0), head=(-14, 0, 0), Lu=(.26, -.92, .30), Lf=(-.05, -.75, .75), Ru=(-.26, -.92, .30), Rf=(.05, -.75, .75), Lp=BAWAH, Rp=BAWAH)),
      (.80, dict(hips=panggul(y0 + .012, .015), pel=(17, 0, 0), spine=(6, 0, 0), chest=(2, 0, 0), neck=(5, 0, 0), head=(-10, 0, 0))), (1, {**{k: v for k, v in sit.items() if k not in ('Lh', 'Lk', 'Rh', 'Rk')}, 'hips': panggul(y0, 0.), 'pel': (0, 0, 0)})]
ft = keys(TR, False, .5); bake('turun', ft, 1.35, False); bake('bangun', lambda t: ft(1 - (t * .85 + .15 * t * t)), 1.25, False)

if __name__ == '__main__':
    js = {k: dict(len=round(c['len'], 4), loop=c['loop'], speed=round(c['speed'], 4), dur=round(c.get('dur', c['len']), 4), fps=round(c.get('fps', FPS), 4), hips=np.round(c['hips'], 4).ravel().tolist(), rot={b: np.round(q, 4).ravel().tolist() for b, q in c['rot'].items() if np.abs(q - [0, 0, 0, 1]).max() > 1e-3}) for k, c in CLIPS.items()}
    json.dump(dict(fps=FPS, clips=js), open(f'{OUT}/anims.json', 'w'), separators=(',', ':')); print({k: (round(c['len'], 2), round(c['speed'], 2)) for k, c in CLIPS.items()})
