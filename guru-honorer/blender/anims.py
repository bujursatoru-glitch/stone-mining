"""Klip animasi: kurva gait manusia untuk jalan/lari, pose kunci berbasis arah sendi untuk sisanya.
Keluaran: assets/char/anims.json (dibaca tools/build_anims.gd) dan anims.glb (untuk DCC / Unreal)."""
import json, os
import numpy as np
import mh, rig, cast, chargen
from glb import GLB
OUT = chargen.OUT; IX = rig.IDX; FPS = 30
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

BASE = dict(hips=(0, 0, 0), pel=(0, 0, 0), spine=(2, 0, 0), chest=(-2, 0, 0), neck=(6, 0, 0), head=(-4, 0, 0),
            Lu=(.13, -1, -.02), Lf=(.06, -1, .22), Lt=0, Lw=(0, 0), Lc=(18, 24, 12), Ls=(0, 0), Ru=(-.13, -1, -.02), Rf=(-.06, -1, .22), Rt=0, Rw=(0, 0), Rc=(18, 24, 12), Rs=(0, 0),
            Lh=(0, 3), Lk=3, La=0, Lo=0, Rh=(0, 3), Rk=3, Ra=0, Ro=0, Ly=8, Ry=8, ground=1.)
def pose(p):
    """parameter -> rotasi lokal tiap tulang + posisi pinggul"""
    G = {}; L = {}
    def put(b, R): pa = P[IX[b]]; pg = G[rig.NAMES[pa]] if pa >= 0 else np.eye(3); L[b] = pg.T @ R; G[b] = R
    def loc(b, R): pa = P[IX[b]]; put(b, (G[rig.NAMES[pa]] if pa >= 0 else np.eye(3)) @ R)
    loc('hips', eul(p['pel'])); loc('spine', eul(p['spine'])); loc('chest', eul(p['chest'])); loc('neck', eul(p['neck'])); loc('head', eul(p['head'])); loc('eye.L', np.eye(3)); loc('eye.R', np.eye(3)); C = G['chest']
    for s, sg in (('L', 1), ('R', -1)):
        r = REST[s]; loc(f'shoulder.{s}', rz(sg * p[s + 's'][0]) @ ry(sg * -p[s + 's'][1])); u, f = n_(p[s + 'u']), n_(p[s + 'f'])
        nr = np.cross(r['u'], [0, 0, 1]); cr = np.cross(u, f); nt = cr if np.linalg.norm(cr) > .03 else np.cross(u, [0, .2, 1]); Ru = C @ frame(u, nt) @ frame(r['u'], nr).T; put(f'upperarm.{s}', Ru)
        Rf = C @ frame(f, nt) @ frame(r['f'], nr).T; Rf = ax(C @ f, sg * (p[s + 't'] + 48)) @ Rf; put(f'forearm.{s}', Rf)
        # sumbu tangan pada rest: jari searah r['f'], ibu jari ke depan (+Z)
        th = n_(np.array([0, 0, 1.]) - r['f'] * r['f'][2]); pn = np.cross(r['f'], th) * sg; loc(f'hand.{s}', ax(th, -sg * p[s + 'w'][0]) @ ax(pn, p[s + 'w'][1])); c = p[s + 'c']
        for b, a in ((f'index1.{s}', c[0]), (f'index2.{s}', c[0] * 1.25), (f'fingers1.{s}', c[1]), (f'fingers2.{s}', c[1] * 1.25)): loc(b, ax(th, sg * a))
        for b, a in ((f'thumb1.{s}', c[2] * .5), (f'thumb2.{s}', c[2])): loc(b, ax(np.cross(th, r['f']), -sg * a * .8) )
        h, ab = p[s + 'h']; dt = np.array([sg * np.sin(np.radians(ab)), -np.cos(np.radians(h)) * np.cos(np.radians(ab)), np.sin(np.radians(h))]); B = G['hips']; hx = [1, 0, 0]
        Rt = B @ frame(dt, hx) @ frame(r['t'], hx).T; put(f'thigh.{s}', Rt); k = h - p[s + 'k']; ds = np.array([sg * np.sin(np.radians(ab)) * .6, -np.cos(np.radians(k)), np.sin(np.radians(k))]); Rs = B @ frame(ds, hx) @ frame(r['sh'], hx).T; put(f'shin.{s}', Rs)
        put(f'foot.{s}', ry(p['pel'][1] * .3 + sg * p[s + 'y']) @ rx(-(k + p[s + 'a']))); loc(f'toe.{s}', rx(-p[s + 'o']))
    return L, G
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
def bake(name, fn, dur, loop=True, hipsy=None, speed=0.):
    N = max(2, int(round(dur * FPS)) + 1); R = {b: [] for b in rig.NAMES}; T = []; F = []
    for i in range(N):
        p = dict(BASE); p.update(fn(i / (N - 1))); L, G = pose(p)
        for b in rig.NAMES: R[b].append(quat(L[b]))
        y = -low(G) if p['ground'] > 0 else 0; h = np.array(p['hips'], float) * H; T.append([h[0], y + h[1], h[2]] if p['ground'] > 0 else [h[0], h[1], h[2]]); F.append(fk(G, T[-1]))
    T = np.array(T)
    if hipsy: T[:, 1] = hipsy(T[:, 1])
    for b in R:
        q = np.array(R[b])
        for i in range(1, N):
            if q[i] @ q[i - 1] < 0: q[i] = -q[i]
        R[b] = q
    CLIPS[name] = dict(len=(N - 1) / FPS, loop=loop, rot=R, hips=T / H, speed=speed); return F

def keys(ks, loop=True):
    """ks: [(t 0..1, dict)] -> interpolasi halus; parameter yang tidak disebut diwarisi dari kunci pertama"""
    ts = [k[0] for k in ks]; cur = {}; full = []
    for _, d in ks: cur = {**cur, **d}; full.append(dict(cur))
    if loop and ts[-1] < 1: ts.append(1.); full.append(full[0])
    def f(t):
        i = max(0, min(len(ts) - 2, np.searchsorted(ts, t, 'right') - 1)); u = (t - ts[i]) / (ts[i + 1] - ts[i] + 1e-9); u = u * u * (3 - 2 * u); o = {}
        for k in {**full[i], **full[i + 1]}: a = np.asarray(full[i].get(k, BASE.get(k)), float); b = np.asarray(full[i + 1].get(k, BASE.get(k)), float); o[k] = a + (b - a) * u
        return o
    return f
def breathe(f, amp=1., cyc=2):
    def g(t):
        p = {**BASE, **f(t)}; s = np.sin(t * 2 * np.pi * cyc); s2 = np.sin(t * 2 * np.pi); q = dict(p); q['chest'] = np.asarray(p['chest'], float) + [-.9 * s * amp, 0, .3 * s2 * amp]; q['spine'] = np.asarray(p['spine'], float) + [.4 * s * amp, 0, 0]; q['neck'] = np.asarray(p['neck'], float) + [.6 * s * amp, 0, 0]; q['Ls'] = q['Rs'] = (.8 * s * amp + np.asarray(p['Ls'])[0], np.asarray(p['Ls'])[1]); return q
    return g
def cyc(xs, ys):
    xs = np.array(xs, float); ys = np.array(ys, float); x = np.linspace(0, 100, 401); y = np.interp(x, xs, ys)[:-1]; k = np.exp(-(np.arange(-20, 21) / 9.) ** 2); k /= k.sum(); y = np.convolve(np.r_[y[-20:], y, y[:20]], k, 'valid'); return lambda t: float(np.interp((t % 1) * 400, np.arange(401), np.r_[y, y[0]]))

# ---------- jalan / lari ----------
hipw = cyc([0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100], [27, 24, 16, 6, -4, -11, -5, 12, 24, 29, 27]); knew = cyc([0, 5, 12, 20, 30, 40, 50, 60, 68, 74, 82, 91, 97, 100], [5, 10, 17, 14, 8, 6, 13, 38, 58, 60, 48, 17, 4, 5]); ankw = cyc([0, 7, 20, 40, 50, 60, 70, 82, 100], [1, -6, 4, 9, 4, -17, -7, 2, 1]); toew = cyc([0, 42, 55, 63, 70, 100], [0, 0, 24, 14, 0, 0])
def walk(k=1., arm=1., lean=2., hipsway=1.):
    def f(t):
        o = dict(pel=(lean, -5 * np.cos(2 * np.pi * t) * k, 2.8 * hipsway * np.sin(2 * np.pi * t)), spine=(lean, 2 * np.cos(2 * np.pi * t), -1.5 * hipsway * np.sin(2 * np.pi * t)), chest=(-2, 6 * np.cos(2 * np.pi * t) * k, -1.3 * hipsway * np.sin(2 * np.pi * t)), neck=(5, -2 * np.cos(2 * np.pi * t), 0), head=(-4 - lean, -1 * np.cos(2 * np.pi * t), 0), hips=(-.018 * hipsway * np.sin(2 * np.pi * t), 0, 0))
        for s, ph in (('L', 0), ('R', .5)):
            q = t + ph; o[s + 'h'] = (hipw(q) * k, 1.5); o[s + 'k'] = knew(q) * (.6 + .4 * k); o[s + 'a'] = ankw(q); o[s + 'o'] = toew(q); sw = -np.cos(2 * np.pi * q) * 21 * arm * k - 2; e = 14 + 9 * np.clip(sw / 20 + .5, 0, 1.5); sg = 1 if s == 'L' else -1
            a, b = np.radians(sw), np.radians(sw + e); o[s + 'u'] = (sg * .13, -np.cos(a), np.sin(a)); o[s + 'f'] = (sg * .03, -np.cos(b), np.sin(b)); o[s + 'c'] = (20, 28, 12)
        return o
    return f
def clipspeed(F, dur):
    """kecepatan kaki tumpu relatif pinggul, satuan tinggi pinggul per detik"""
    z = np.array([f['foot.L'][2] for f in F]); n = len(z); a, b = int(.08 * n), int(.42 * n); return float((z[a] - z[b]) / ((b - a) / (n - 1) * dur) / H)
for nm, fn, d in (('walk', walk(1.), 1.06), ('walk_f', walk(.92, .8, 1.5, 1.35), 1.02), ('walk_slow', walk(.72, .5, 5), 1.30)):
    F = bake(nm, fn, d); CLIPS[nm]['speed'] = clipspeed(F, d)
hr = cyc([0, 15, 30, 42, 52, 65, 80, 90, 100], [36, 24, 4, -14, -6, 26, 50, 47, 36]); kr = cyc([0, 12, 28, 40, 55, 70, 80, 92, 100], [18, 36, 22, 16, 66, 98, 88, 34, 18]); ar = cyc([0, 15, 32, 45, 60, 80, 100], [4, 16, -8, -22, -8, 2, 4])
def run(t):
    o = dict(pel=(7, -7 * np.cos(2 * np.pi * t), 2 * np.sin(2 * np.pi * t)), spine=(5, 3 * np.cos(2 * np.pi * t), 0), chest=(0, 9 * np.cos(2 * np.pi * t), 0), neck=(2, 0, 0), head=(-10, -3 * np.cos(2 * np.pi * t), 0))
    for s, ph in (('L', 0), ('R', .5)):
        q = t + ph; o[s + 'h'] = (hr(q), 1); o[s + 'k'] = kr(q); o[s + 'a'] = ar(q); o[s + 'o'] = 0; sg = 1 if s == 'L' else -1; sw = np.radians(-np.cos(2 * np.pi * q) * 38 - 8); o[s + 'u'] = (sg * .2, -np.cos(sw), np.sin(sw)); o[s + 'f'] = (-sg * .15, -np.cos(sw + 1.45), np.sin(sw + 1.45)); o[s + 'c'] = (55, 60, 30)
    return o
def rh(y): k = np.exp(-(np.arange(-6, 7) / 3.) ** 2); k /= k.sum(); m = np.convolve(np.r_[y[-7:-1], y, y[1:7]], k, 'valid'); t = np.linspace(0, 1, len(y)); return m + .018 * np.cos(4 * np.pi * (t - .47))
F = bake('run', run, .68, hipsy=rh); CLIPS['run']['speed'] = 2.75

# ---------- berdiri ----------
idle = keys([(0, dict(pel=(0, 0, 1.6), hips=(.018, 0, 0), spine=(2, 0, -1), Lh=(1, 4), Lk=2, Rh=(6, 5), Rk=12, Ry=16, head=(-3, 4, 0))), (.45, dict(head=(-4, -5, 1))), (.55, dict(pel=(0, 0, 1.2)))]); bake('idle', breathe(idle), 5.)
bake('idle_sad', breathe(keys([(0, dict(spine=(7, 0, 0), chest=(6, 0, 0), neck=(16, 0, 0), head=(12, 3, 0), Ls=(-3, 6), Rs=(-3, 6), Lu=(.10, -1, .06), Ru=(-.10, -1, .06))), (.5, dict(head=(15, -4, 1)))]), 1.3), 5.)
CL = dict(Lu=(.30, -1, .30), Lf=(-.55, .18, .85), Lt=20, Lc=(25, 30, 14), Lw=(-10, 0))
bake('talk1', breathe(keys([(0, dict(Ru=(-.28, -1, .28), Rf=(.25, .15, 1), Rt=-60, Rc=(20, 30, 10), Rw=(0, 0), head=(-2, 3, 0))), (.16, dict(Rf=(.05, .40, 1), Rt=-85, head=(3, -2, 1), chest=(-2, 3, 0))), (.32, dict(Rf=(-.25, .22, 1), Rt=-100, head=(-4, 2, -1))), (.5, dict(Rf=(.15, .05, 1), Rt=-70, head=(2, 4, 0), chest=(-1, -2, 0))), (.7, dict(Rf=(.0, .34, 1), Rt=-95, head=(-3, -3, 1)))])), 3.6)
bake('talk2', breathe(keys([(0, dict(Ru=(-.25, -1, .25), Rf=(.30, .10, 1), Lu=(.25, -1, .25), Lf=(-.30, .10, 1), Rt=-50, Lt=-50, Lc=(18, 24, 8), Rc=(18, 24, 8))), (.2, dict(Rf=(-.18, .30, 1), Lf=(.18, .30, 1), Rt=-95, Lt=-95, head=(-6, 0, 2))), (.45, dict(Rf=(.1, .12, 1), Lf=(-.1, .12, 1), Rt=-70, Lt=-70, head=(2, -5, 0))), (.65, dict(Rf=(-.32, .26, 1), Lf=(.05, .1, 1), Rt=-100, chest=(-1, 5, 0), head=(-2, 6, 0)))])), 4.0)
bake('explain', breathe(keys([(0, dict(Ru=(-.45, -1, .35), Rf=(-.35, .55, 1), Rt=-90, Rc=(10, 14, 0), Lu=(.18, -1, .10), Lf=(-.35, -.35, 1), Lt=-20, head=(-2, 6, 0), chest=(-2, 4, 0))), (.2, dict(Rf=(-.75, .35, .8), Rt=-110, head=(-4, -8, 0), chest=(-2, -6, 0))), (.42, dict(Ru=(-.55, -.7, .5), Rf=(-.55, .8, .7), Rc=(4, 40, 20), head=(-6, -2, 2))), (.62, dict(Rf=(-.05, .4, 1), Rt=-60, Rc=(10, 16, 0), Lf=(.1, .1, 1), Lt=-90, head=(2, 5, 0))), (.82, dict(Rf=(-.5, .2, 1), Lf=(-.1, .0, 1), head=(0, -4, 0)))])), 5.2)
bake('point', breathe(keys([(0, dict(Ru=(-.62, -.05, .75), Rf=(-.55, .12, .85), Rt=-30, Rc=(0, 75, 35), chest=(-2, -10, 0), head=(-3, -14, 0))), (.5, dict(Rf=(-.55, .20, .85), head=(-1, -10, 0)))])), 2.4)
bake('write', breathe(keys([(0, dict(Ru=(-.45, .12, .85), Rf=(.10, .62, .78), Rt=-10, Rc=(45, 55, 40), Rw=(-15, 0), Lu=(.16, -1, .05), Lf=(.05, -.9, .4), head=(-10, -8, 0), neck=(2, 0, 0), chest=(-3, -4, 0)))] + [((i + 1) / 13, dict(Ru=(-.45 - .02 * i + .015 * (i % 2), .12 + .05 * (i % 2), .85), Rf=(.10 - .035 * i, .62 + (.16 if i % 2 else 0) - (.05 if i % 3 == 0 else 0), .78), head=(-10 + (i % 3), -8 - i * .7, 0))) for i in range(12)])), 4.2)
bake('nod', keys([(0, dict()), (.25, dict(neck=(14, 0, 0), head=(8, 0, 0))), (.45, dict(neck=(5, 0, 0), head=(-4, 0, 0))), (.65, dict(neck=(12, 0, 0), head=(6, 0, 0))), (1, dict(neck=(6, 0, 0), head=(-4, 0, 0)))], False), 1.3, False)
bake('greet', keys([(0, dict()), (.3, dict(Ru=(-.35, -.8, .55), Rf=(.75, .35, .55), Rt=-10, Rc=(8, 12, 5), spine=(6, 0, 0), chest=(5, 0, 0), neck=(12, 0, 0), head=(6, 0, 0))), (.65, dict(spine=(7, 0, 0))), (1, dict(BASE))], False), 1.9, False)
bake('wave', keys([(0, dict()), (.2, dict(Ru=(-.75, -.1, .35), Rf=(-.25, 1, .25), Rt=-90, Rc=(4, 6, 0), head=(-3, -4, 2))), (.35, dict(Rf=(-.55, 1, .2))), (.5, dict(Rf=(-.10, 1, .25))), (.65, dict(Rf=(-.55, 1, .2))), (.8, dict(Rf=(-.15, 1, .25))), (1, dict(BASE))], False), 2.2, False)
bake('think', breathe(keys([(0, dict(Lu=(.05, -1, .35), Lf=(-.9, .10, .45), Lt=-30, Lc=(40, 45, 20), Ru=(-.05, -1, .42), Rf=(.35, 1, .30), Rt=0, Rc=(35, 60, 25), Rw=(20, 0), neck=(8, 0, 0), head=(2, 6, 3))), (.5, dict(head=(-6, -5, 2)))])), 5.)
bake('phone', breathe(keys([(0, dict(Ru=(-.12, -1, .38), Rf=(.32, .75, .75), Rt=-75, Rc=(45, 50, 25), neck=(16, 0, 0), head=(12, 3, 0))), (.5, dict(Rf=(.30, .80, .72), head=(14, 1, 0)))])), 4.)
bake('read', breathe(keys([(0, dict(Ru=(-.15, -1, .32), Rf=(.28, .45, 1), Rt=-65, Lu=(.15, -1, .32), Lf=(-.28, .45, 1), Lt=-65, Rc=(40, 45, 30), Lc=(40, 45, 30), neck=(15, 0, 0), head=(12, 4, 0))), (.5, dict(head=(13, -5, 0)))])), 5.)
bake('carry', walk(.85, 0, 1), 1.1); w0 = walk(.85, 0, 0)
def carry(t): o = w0(t); o.update(Ru=(-.15, -1, .30), Rf=(.08, .05, 1), Lu=(.15, -1, .30), Lf=(-.08, .05, 1), Rt=-70, Lt=-70, Rc=(50, 55, 30), Lc=(50, 55, 30)); return o
F = bake('carry', carry, 1.1); CLIPS['carry']['speed'] = clipspeed(F, 1.1)
bake('sweep', keys([(0, dict(spine=(12, 0, 0), chest=(8, 14, 0), neck=(12, 0, 0), head=(6, -6, 0), Ru=(-.1, -1, .45), Rf=(.35, -.55, .8), Lu=(.12, -.9, .5), Lf=(-.35, .05, .9), Rc=(70, 75, 45), Lc=(70, 75, 45), Lh=(8, 5), Lk=12, Rh=(-6, 5), Rk=6)), (.45, dict(chest=(8, -16, 0), spine=(13, -8, 0), Rf=(-.25, -.6, .75), Lf=(-.55, -.05, .85), head=(6, 8, 0)))]), 1.9)
bake('serve', breathe(keys([(0, dict(spine=(8, 0, 0), Ru=(-.15, -1, .35), Rf=(.2, -.05, 1), Lu=(.15, -1, .35), Lf=(-.2, -.05, 1), Rt=-20, Lt=-20, Rc=(40, 45, 20), Lc=(40, 45, 20), neck=(12, 0, 0), head=(10, 0, 0))), (.25, dict(Rf=(-.15, .05, 1), head=(10, -8, 0), chest=(0, -6, 0))), (.5, dict(Rf=(.25, -.1, 1), Lf=(.1, .1, 1), head=(10, 8, 0), chest=(0, 5, 0))), (.75, dict(Rf=(.1, .15, 1), head=(4, 0, 0)))])), 4.4)
bake('fix', breathe(keys([(0, dict(Lh=(85, 12), Lk=118, La=30, Rh=(8, 6), Rk=98, Ra=-40, Ro=40, spine=(18, 0, 0), chest=(8, 0, 0), neck=(10, 0, 0), head=(8, 0, 0), Ru=(-.15, -1, .55), Rf=(.2, -.35, 1), Lu=(.2, -1, .5), Lf=(-.1, -.45, 1), Rc=(65, 70, 40), Lc=(45, 50, 25))), (.2, dict(Rf=(.2, .15, 1))), (.35, dict(Rf=(.2, -.4, 1))), (.55, dict(Rf=(.2, .15, 1))), (.7, dict(Rf=(.2, -.4, 1)))])), 1.8)
# ---------- duduk (pinggul di tinggi betis; game menaruh node pada tinggi kursi) ----------
S = dict(Lh=(82, 7), Lk=80, Rh=(82, 7), Rk=84, Ly=6, Ry=6, spine=(4, 0, 0), chest=(0, 0, 0), neck=(6, 0, 0), head=(-6, 0, 0))
DL = dict(Lu=(.28, -.88, .42), Lf=(-.55, .10, .85), Lt=35, Lw=(0, 0), Lc=(22, 26, 10)); DR = dict(Ru=(-.28, -.88, .42), Rf=(.55, .10, .85), Rt=35, Rw=(0, 0), Rc=(22, 26, 10))
sit = {**S, **DL, **DR}
bake('sit', breathe(keys([(0, sit), (.35, dict(head=(-7, 8, 1))), (.7, dict(head=(-5, -6, -1)))])), 6.)
bake('sit_write', breathe(keys([(0, {**sit, 'spine': (12, 0, 0), 'chest': (8, 0, 0), 'neck': (18, 0, 0), 'head': (12, 5, 0), 'Ru': (-.28, -.80, .55), 'Rf': (.45, -.02, .9), 'Rc': (48, 52, 35)})] + [((i + 1) / 11, dict(Rf=(.45 - .02 * i, -.02 + .015 * (i % 2), .9), head=(12 + (i % 2), 5 - i * .5, 0))) for i in range(9)])), 3.6)
bake('sit_hand', breathe(keys([(0, {**sit, 'Ru': (-.22, .86, .30), 'Rf': (.06, 1, .10), 'Rt': -60, 'Rc': (4, 5, 0), 'Rs': (14, 0), 'chest': (-3, 0, 3), 'head': (-10, 4, 0)}), (.3, dict(Rf=(-.08, 1, .10))), (.6, dict(Rf=(.10, 1, .12), head=(-12, -4, 0)))])), 1.8)
bake('sit_chat', breathe(keys([(0, {**sit, 'chest': (0, 22, 0), 'spine': (4, 14, 0), 'neck': (6, 14, 0), 'head': (-4, 16, 4), 'Rf': (.2, .3, 1), 'Rt': -40}), (.25, dict(Rf=(.05, .55, .9), Rt=-80, head=(2, 14, 0))), (.5, dict(Rf=(.4, .2, .9), head=(-8, 18, 6))), (.75, dict(Rf=(.1, .45, .9), head=(-2, 13, 2)))])), 3.0)
bake('sit_bored', breathe(keys([(0, {**sit, 'spine': (16, 0, 0), 'chest': (12, 0, 5), 'neck': (14, 0, 0), 'head': (10, 12, 14), 'Lu': (.22, -.80, .60), 'Lf': (-.32, .92, .30), 'Lt': -20, 'Lc': (55, 60, 20), 'Lw': (25, 0)}), (.5, dict(head=(13, 8, 16)))]), .8), 5.)
bake('sit_sad', breathe(keys([(0, {**S, 'spine': (16, 0, 0), 'chest': (12, 0, 0), 'neck': (18, 0, 0), 'head': (14, 0, 0), 'Lu': (.12, -.85, .55), 'Lf': (-.25, -.55, .8), 'Lt': -20, 'Ru': (-.12, -.85, .55), 'Rf': (.25, -.55, .8), 'Rt': -20, 'Lc': (40, 45, 20), 'Rc': (40, 45, 20)}), (.5, dict(head=(18, 4, 0)))]), 1.4), 5.)
bake('sit_read', breathe(keys([(0, {**S, 'spine': (12, 0, 0), 'chest': (6, 0, 0), 'neck': (16, 0, 0), 'head': (12, 3, 0), 'Lu': (.15, -.9, .45), 'Lf': (-.28, .32, .9), 'Lt': -60, 'Ru': (-.15, -.9, .45), 'Rf': (.28, .32, .9), 'Rt': -60, 'Lc': (40, 45, 28), 'Rc': (40, 45, 28)}), (.5, dict(head=(13, -4, 0)))])), 5.)
bake('ride', breathe(keys([(0, dict(Lh=(72, 12), Lk=86, La=8, Rh=(72, 12), Rk=86, Ra=8, Ly=2, Ry=2, spine=(6, 0, 0), chest=(4, 0, 0), neck=(2, 0, 0), head=(-8, 0, 0), Lu=(.24, -.72, .66), Lf=(.02, -.18, 1), Lt=70, Ru=(-.24, -.72, .66), Rf=(-.02, -.18, 1), Rt=70, Lc=(62, 66, 40), Rc=(62, 66, 40)))]), .5), 3.)
bake('lie', breathe(lambda t: dict(ground=0., hips=(0, .11, 0), pel=(-90, 0, 0), spine=(0, 0, 0), chest=(0, 0, 0), neck=(10, 0, 0), head=(4, 10, 0), Lh=(4, 5), Rh=(12, 6), Rk=24, Lu=(.3, -1, .02), Lf=(-.1, -1, .2), Ru=(-.35, -.75, .35), Rf=(.75, -.35, .35)), 1.2, 3), 6.)
bake('lamp', breathe(keys([(0, {**S, 'spine': (12, 0, 0), 'chest': (8, 0, 0), 'neck': (16, 0, 0), 'head': (10, 0, 0), **DL, 'Lf': (-.6, -.08, .8), 'Ru': (-.2, -.85, .5), 'Rf': (.35, 1, .1), 'Rt': 0, 'Rc': (45, 60, 25), 'Rw': (25, 0)}), (.5, dict(head=(13, 0, 0)))])), 5.)

if __name__ == '__main__':
    js = {k: dict(len=round(c['len'], 4), loop=c['loop'], speed=round(c['speed'], 4), hips=np.round(c['hips'], 4).ravel().tolist(), rot={b: np.round(q, 4).ravel().tolist() for b, q in c['rot'].items() if np.abs(q - [0, 0, 0, 1]).max() > 1e-3}) for k, c in CLIPS.items()}
    json.dump(dict(fps=FPS, clips=js), open(f'{OUT}/anims.json', 'w'), separators=(',', ':')); print({k: (round(c['len'], 2), round(c['speed'], 2)) for k, c in CLIPS.items()})
