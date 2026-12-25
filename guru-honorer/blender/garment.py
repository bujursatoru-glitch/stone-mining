"""Pakaian, kerudung, peci, sepatu. Dibangun dari permukaan 'helper-tights' MakeHuman lalu dilonggarkan,
diperhalus, dan diberi kerah, dasi, sabuk, sol. Semua keluaran: dict(pos, tri, uv, W) dengan W = bobot tulang penuh."""
import numpy as np
from scipy.sparse import coo_matrix
from scipy.spatial import cKDTree, ConvexHull
import mh, rig

IX = rig.IDX
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

def quads(names, keep=None):
    _, _, F, G = mh.base(); out = []
    for (a, _), n in zip(F, G):
        if n in names and (keep is None or keep[a].all()): out.append(a if len(a) == 4 else [a[0], a[1], a[2], a[2]])
    return np.array(out)

def compact(v, q, *extra):
    used = np.unique(q); m = -np.ones(len(v), int); m[used] = np.arange(len(used))
    return (v[used], m[q], used) + tuple(e[used] for e in extra)

def q2t(q):
    t = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]); return t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]

def normals(v, t):
    n = np.zeros_like(v); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    for i in range(3): np.add.at(n, t[:, i], f)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)

def lap(n, q):
    e = np.concatenate([q[:, [i, (i + 1) % 4]] for i in range(4)]); e = e[e[:, 0] != e[:, 1]]; e = np.unique(np.sort(e, 1), axis=0)
    A = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)); A = (A + A.T).tocsr()
    return A.multiply(1 / np.maximum(A.sum(1), 1)).tocsr()

def boundary(q):
    """loop tepi terurut"""
    e = {}
    for f in q:
        for i in range(4):
            a, b = int(f[i]), int(f[(i + 1) % 4])
            if a != b: e[(a, b)] = e.get((a, b), 0) + 1
    nx = {a: b for (a, b) in e if (b, a) not in e}; loops = []
    while nx:
        s = next(iter(nx)); l = [s]; c = nx.pop(s)
        while c != s and c in nx: l.append(c); c = nx.pop(c)
        loops.append(l)
    return loops

def fit_loops(x, loops, L, k=lambda c: 1.0):
    """samakan jari-jari tepi dengan cincin di sebelahnya supaya manset dan keliman tidak mekar"""
    for lp in loops:
        lp = np.array(lp); c = x[lp].mean(0); st = set(lp.tolist()); nb = np.unique([j for i in lp for j in L[i].indices if j not in st])
        if len(nb) < 4: continue
        cn = x[nb].mean(0); ax = cn - c; ax /= np.linalg.norm(ax) + 1e-9; f = lambda p, o: np.linalg.norm((p - o) - ((p - o) @ ax)[:, None] * ax, axis=1).mean(); g = f(x[nb], cn) / max(f(x[lp], c), 1e-6) * k(c); d = x[lp] - c; al = (d @ ax)[:, None] * ax; x[lp] = c + al + (d - al) * g

class Body:
    def __init__(s, v):
        s.v = v; s.W = rig.weights(); s.J = rig.joints(v); s.j = {n: s.J[i] for n, i in IX.items()}
        s.tights = np.arange(15328, 18002)
        s.kd = cKDTree(v[:13380])
    def arm_t(s, p, side):
        """0 di bahu, 1 di siku, 2 di pergelangan"""
        a, b, c = s.j[f'upperarm.{side}'], s.j[f'forearm.{side}'], s.j[f'hand.{side}']
        u = ((p - a) @ (b - a)) / ((b - a) @ (b - a)); w = ((p - b) @ (c - b)) / ((c - b) @ (c - b))
        return np.where(w > 0, 1 + w, np.minimum(u, 1))
    def armw(s, W): return sum(W[:, IX[f'{n}.{d}']] for n in ('upperarm', 'lengan', 'forearm', 'pergelangan', 'hand') for d in 'LR')

def skin_from(body, pos, k=6, mask=None):
    ref = np.arange(15328, 18002) if mask is None else mask
    d, i = cKDTree(body.v[ref]).query(pos, k=k); w = 1 / (d + 1e-3) ** 2; w /= w.sum(1, keepdims=True)
    return np.einsum('ij,ijk->ik', w, body.W[ref][i])

def part(pos, tri, uv, W, **k): return dict(pos=pos, tri=tri, uv=uv, W=W, **k)

def split_frontback(v, t, W, uvf, thr=0.0):
    """UV planar depan/belakang; titik di jahitan samping digandakan"""
    n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); front = n[:, 2] >= thr * np.linalg.norm(n, axis=1)
    P, T, U, Wn = [], [], [], []; o = 0
    for side, m in ((0, front), (1, ~front)):
        if not m.any(): continue
        used = np.unique(t[m]); mp = -np.ones(len(v), int); mp[used] = np.arange(len(used))
        P.append(v[used]); T.append(mp[t[m]] + o); U.append(uvf(v[used], side)); Wn.append(W[used]); o += len(used)
    r = part(np.concatenate(P), np.concatenate(T), np.concatenate(U), np.concatenate(Wn)); r['nrm_from'] = (v, t); return r

# ---------- tata letak atlas pakaian (0,0 kiri atas gambar) ----------
def shirt_uv(b, hem_y):
    S = b.j['upperarm.L'][0]; X = b.j['hand.L'][0] + .02; yn = b.j['neck'][1] + .05; yh = b.j['hips'][1]
    def f(p, side):
        ax = np.abs(p[:, 0]); lx = np.where(ax <= S, .5 * ax / S, .5 + .5 * (ax - S) / (X - S)) * np.sign(p[:, 0])
        v = np.where(p[:, 1] >= yh, .14 + .86 * (p[:, 1] - yh) / (yn - yh), .14 * (p[:, 1] - hem_y) / max(yh - hem_y, .05))
        u = .25 + .245 * np.clip(lx, -1, 1) * (1 if side == 0 else -1) + .5 * side
        return np.c_[u, .5 * (1 - np.clip(v, 0.004, .996))]
    return f

def bottom_uv(b, top, hem):
    X = b.j['foot.L'][0] + .13
    def f(p, side):
        v = np.clip((p[:, 1] - hem) / (top - hem), .004, .996); u = .25 + .245 * np.clip(p[:, 0] / X, -1, 1) * (1 if side == 0 else -1) + .5 * side
        return np.c_[u, .5 + .36 * (1 - v)]
    return f
SW = {n: i for i, n in enumerate(['shoe', 'sole', 'belt', 'buckle', 'tie', 'collar', 'veil', 'peci', 'frame', 'badge', 'skinny', 'extra'])}
def swatch(name, uv01):
    """petak 1/12 x 0.14 di bawah atlas"""
    uv01 = np.clip(uv01, .04, .96); return np.c_[(SW[name] + uv01[:, 0]) / 12, .86 + .14 * uv01[:, 1]]

# ---------- kemeja ----------
def shirt(b, sleeve=.75, tuck=True, length=0., loose=1.0, neck_h=.012, long_loose=1.12, rok=None):
    ti = b.tights; mask = np.zeros(len(b.v), bool); p = b.v; W = b.W; aw = b.armw(W)
    side = np.where(p[:, 0] > 0, 'L', 'R'); at = np.where(p[:, 0] > 0, b.arm_t(p, 'L'), b.arm_t(p, 'R'))
    yn = b.j['neck'][1]; yw = b.j['hips'][1] + .035
    ok = (p[:, 1] < yn + .055) & ((aw < .5) | (at < sleeve + .05)) & ((p[:, 1] > yw - .02) | (aw > .3))
    mask[ti] = ok[ti]
    v, q, used = compact(p, quads(['helper-tights'], mask)); W = W[used]; L = lap(len(v), q); t = q2t(q)
    aw = b.armw(W); n0 = normals(v, t); v0 = v.copy(); loops = boundary(q); bd = np.unique(sum(loops, []))
    fixed = np.zeros(len(v), bool); fixed[bd] = True
    x = v.copy()
    for _ in range(14):
        y = L @ x; x = np.where(fixed[:, None], x, .5 * x + .5 * y)
    n = normals(x, t); off = .009 * loose + .004 * (aw < .5); x = x + n * off[:, None]
    # jatuh kain dari dada ke pinggang
    cz = b.j['spine'][2]; r = np.hypot(x[:, 0], x[:, 2] - cz); th = np.arctan2(x[:, 0], x[:, 2] - cz); yc = b.j['chest'][1] + .10
    tor = aw < .25; bins = np.linspace(-np.pi, np.pi, 37); chest = tor & (np.abs(x[:, 1] - yc) < .06)
    rc = np.array([r[chest & (np.abs((th - c + np.pi) % (2 * np.pi) - np.pi) < .22)].max(initial=0) for c in bins])
    want = np.interp(th, bins, rc) * (.93 if tuck else .985); k = ss(yc + .02, yc - .10, x[:, 1]) * (1 - ss(.1, .3, aw))
    if tuck: k = k * (.35 + .65 * ss(yw, yw + .10, x[:, 1]))
    rn = np.where(want > r, r + (want - r) * k, r); f = rn / np.maximum(r, 1e-6); x[:, 0] *= f; x[:, 2] = cz + (x[:, 2] - cz) * f
    # lengan dilonggarkan mengelilingi sumbu lengan
    for d in 'LR':
        a, e, c = b.j[f'upperarm.{d}'], b.j[f'forearm.{d}'], b.j[f'hand.{d}']; m = (aw > .3) & ((x[:, 0] > 0) == (d == 'L')); T = b.arm_t(x[m], d)
        ax = np.where((T < 1)[:, None], a + (e - a) * T[:, None], e + (c - e) * (T - 1)[:, None])
        g = 1 + (.30 if sleeve < 1 else long_loose - 1) * ss(.15, min(sleeve, 1.2), T) * loose
        if sleeve > 1.5: g = np.where(T > sleeve - .12, 1.02, g)
        x[m] = ax + (x[m] - ax) * g[:, None]
    # ratakan tepi lengan, leher, dan bawah
    for lp in loops:
        lp = np.array(lp); c = x[lp].mean(0)
        if aw[lp].mean() > .5:
            d = 'L' if c[0] > 0 else 'R'; a, e, h = b.j[f'upperarm.{d}'], b.j[f'forearm.{d}'], b.j[f'hand.{d}']
            ax = (e - a) if sleeve < 1 else (h - e); ax = ax / np.linalg.norm(ax); org = a + (e - a) * sleeve if sleeve < 1 else e + (h - e) * (sleeve - 1)
            x[lp] -= ((x[lp] - org) @ ax)[:, None] * ax
        elif c[1] > yc: neck = lp; x[lp, 1] = yn + neck_h + .024 * np.clip(-(x[lp, 2] - c[2]) / .06, -1, 1)
        else: hem = lp; x[lp, 1] = yw - (.02 if tuck else 0)
    for _ in range(3):
        y = L @ x; x = np.where(fixed[:, None], x, .6 * x + .4 * y)
    fit_loops(x, [l for l in loops if aw[np.array(l)].mean() > .5], L, lambda c: 1.04 if sleeve < 1 else .97)
    # jangan menembus tubuh
    pen = np.einsum('ij,ij->i', x - v0, n0); x += n0 * np.maximum(.006 - pen, 0)[:, None]
    if tuck: x[hem, 0] *= .90; x[hem, 2] = cz + (x[hem, 2] - cz) * .90
    hem_y = yw - .02
    if not tuck:  # sambung ke bawah menutup pinggul
        lp = np.array(hem); rows = max(2, int(length / .045)); cz = b.j['hips'][2]; prev = lp; P = [x]; Q = [q]; Wn = [W]; base = len(x)
        for i in range(1, rows + 1):
            y = yw - length * i / rows; a = x[lp].copy(); a[:, 1] = y; rr = np.hypot(a[:, 0], a[:, 2] - cz); tt = np.arctan2(a[:, 0], a[:, 2] - cz)
            need = support(b, y, tt, cz) + .027; need = np.maximum(need, rok(y, tt) + .016) if rok else need; g = np.maximum(need, rr * (1 + .05 * i / rows)); a[:, 0] = g * np.sin(tt); a[:, 2] = cz + g * np.cos(tt)
            P.append(a); ids = base + np.arange(len(lp)); base += len(lp)
            nxt = np.roll(ids, -1); pn = np.roll(prev, -1); Q.append(np.c_[prev, ids, nxt, pn][:, ::1]); prev = ids; Wn.append(skirt_w(b, a, shin=.0, amt=1.))
        x = np.concatenate(P); q = np.concatenate(Q); W = np.concatenate(Wn); hem_y = yw - length
        L = lap(len(x), q); fx = np.zeros(len(x), bool); fx[np.unique(sum(boundary(q), []))] = True
        for _ in range(4): y = L @ x; x = np.where(fx[:, None], x, .6 * x + .4 * y)
        t = q2t(q)
    W = W.copy(); Lw = lap(len(x), q)
    for _ in range(3): W = .5 * W + .5 * (Lw @ W)
    r = split_frontback(x, t, W, shirt_uv(b, hem_y)); r['neck'] = x[np.array(neck)]; r['full'] = (x, t); return r

def support(b, y, th, cz, h=.03):
    """jangkauan mendatar tubuh (kedua kaki) pada ketinggian y, sebagai fungsi sudut"""
    p = b.v[b.tights]; W = b.W[b.tights]; m = (np.abs(p[:, 1] - y) < h) & (b.armw(W) < .2); pts = p[m][:, [0, 2]] - [0, cz]
    if len(pts) < 3: return np.zeros_like(th)
    d = np.c_[np.sin(th), np.cos(th)]
    try: hull = pts[ConvexHull(pts).vertices]
    except Exception: hull = pts
    # jarak sinar ke tepi hull
    out = np.zeros(len(th)); H = np.r_[hull, hull[:1]]
    for a, c in zip(H[:-1], H[1:]):
        e = c - a; den = d[:, 0] * e[1] - d[:, 1] * e[0]; ok = np.abs(den) > 1e-9
        t = np.where(ok, (a[0] * e[1] - a[1] * e[0]) / np.where(ok, den, 1), -1); s = np.where(ok, (a[0] * d[:, 1] - a[1] * d[:, 0]) / np.where(ok, den, 1), -1)
        hit = ok & (t > 0) & (s >= -1e-6) & (s <= 1 + 1e-6); out = np.where(hit, np.maximum(out, t), out)
    return out

def skirt_w(b, p, shin=.8, amt=1.):
    W = np.zeros((len(p), len(IX))); hy = b.j['thigh.L'][1]; ky = b.j['shin.L'][1]
    t = ss(hy + .06, hy - .16, p[:, 1]) * amt; k = ss(ky + .07, ky - .07, p[:, 1]) * shin; s = ss(-.07, .07, p[:, 0])
    W[:, IX['hips']] = 1 - t
    for d, w in (('L', s), ('R', 1 - s)): W[:, IX[f'thigh.{d}']] = t * w * (1 - k); W[:, IX[f'shin.{d}']] = t * w * k
    return W

def skirt_r(b, hem=.09, flare=.045, pleat=.004, cols=44, rows=16):
    top = b.j['hips'][1] + .055; cz = b.j['hips'][2]; ys = np.linspace(top, hem, rows); th = np.linspace(0, 2 * np.pi, cols, endpoint=False); R = []
    prev = np.zeros(cols)
    for i, y in enumerate(ys):
        r = support(b, y, th, cz) + .010; r = (np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4; r = np.maximum(r, prev * (1.0 if i else 0)); prev = r; R.append(r)
    R = np.array(R); R[:3] -= np.array([.012, .008, .004])[:, None]
    for _ in range(3): R[1:-1] = .5 * R[1:-1] + .25 * (R[:-2] + R[2:])
    k = np.linspace(0, 1, rows)[:, None]; R = R + flare * k ** 1.3 + pleat * np.clip(k - .3, 0, 1) * np.sin(th * 11) * 2.2
    return top, cz, ys, th, R

def rok_luar(b):
    """jari-jari rok sebagai fungsi (tinggi, sudut), supaya blus yang jatuh di luar tidak tertembus rok"""
    top, cz, ys, th, R = skirt_r(b); R = np.maximum(R, np.maximum(np.roll(R, 1, 1), np.roll(R, -1, 1)))
    def f(y, t):
        k = np.clip(np.interp(-y, -ys, np.arange(len(ys))), 0, len(ys) - 1.001); i = int(k); r = R[i] + (R[i + 1] - R[i]) * (k - i); return np.interp(np.mod(t, 2 * np.pi), np.r_[th, 2 * np.pi], np.r_[r, r[0]]) if y < top else np.zeros_like(t)
    return f

def skirt(b, hem=.09, flare=.045, pleat=.004, cols=44, rows=16, mulai=None):
    top, cz, ys, th, R = skirt_r(b, hem, flare, pleat, cols, rows)
    if mulai is not None:  # bagian di balik blus tidak perlu ada
        k = max(0, int((ys > mulai).sum()) - 1); ys, R = ys[k:], R[k:]; rows = len(ys)
    P = np.stack([R * np.sin(th), np.repeat(ys[:, None], cols, 1), cz + R * np.cos(th)], -1).reshape(-1, 3)
    i = np.arange(rows - 1)[:, None] * cols; j = np.arange(cols); a = (i + j).ravel(); c = (i + (j + 1) % cols).ravel(); q = np.c_[a, a + cols, c + cols, c]
    return split_frontback(P, q2t(q), skirt_w(b, P), bottom_uv(b, top, hem))

def pants(b, hem=.075, loose=1.0, top=None):
    p = b.v; W = b.W; top = top or b.j['hips'][1] + .055; mask = np.zeros(len(p), bool); aw = b.armw(W)
    mask[b.tights] = ((p[:, 1] < top + .02) & (p[:, 1] > hem - .02) & (aw < .2))[b.tights]
    v, q, used = compact(p, quads(['helper-tights'], mask)); W = W[used]; t = q2t(q); L = lap(len(v), q); loops = boundary(q); fx = np.zeros(len(v), bool); fx[np.unique(sum(loops, []))] = True
    v0 = v.copy(); n0 = normals(v, t); x = v.copy()
    for _ in range(10): y = L @ x; x = np.where(fx[:, None], x, .5 * x + .5 * y)
    x += normals(x, t) * .010 * loose
    hy = b.j['thigh.L'][1]
    for d in 'LR':
        a, k, f = b.j[f'thigh.{d}'], b.j[f'shin.{d}'], b.j[f'foot.{d}']; m = ((x[:, 0] > 0) == (d == 'L')) & (x[:, 1] < hy - .06)
        y = x[m, 1]; u = np.clip((a[1] - y) / (a[1] - k[1]), 0, 1); w = np.clip((k[1] - y) / (k[1] - f[1]), 0, 1); ax = np.where((y > k[1])[:, None], a + (k - a) * u[:, None], k + (f - k) * w[:, None])
        dx = x[m] - ax; dx[:, 1] = 0; r = np.linalg.norm(dx, axis=1); rk = (.074 - .016 * np.clip((k[1] + .1 - y) / k[1], 0, 1)) * loose * b.v[:13380, 1].max() / 1.65; g = np.maximum(r, rk * ss(hy - .06, hy - .28, y)) / np.maximum(r, 1e-6)
        x[m] = x[m] + dx * (g - 1)[:, None]
    for lp in loops:
        lp = np.array(lp); x[lp, 1] = top if x[lp, 1].mean() > hy else hem
    fit_loops(x, [l for l in loops if x[np.array(l), 1].mean() < hy], L)
    for _ in range(5): y = L @ x; x = np.where(fx[:, None], x, .6 * x + .4 * y)
    pen = np.einsum('ij,ij->i', x - v0, n0); x += n0 * np.maximum(.006 - pen, 0)[:, None]
    return split_frontback(x, t, W, bottom_uv(b, top, hem))

def shoes(b, sandal=False):
    p = b.v; fw = sum(b.W[:, IX[f'{n}.{d}']] for n in ('foot', 'toe') for d in 'LR'); mask = np.zeros(len(p), bool); mask[b.tights] = ((fw > .35) & (p[:, 1] < .115))[b.tights]
    v, q, used = compact(p, quads(['helper-tights'], mask)); t = q2t(q); L = lap(len(v), q); x = v.copy()
    for _ in range(3): x = .6 * x + .4 * (L @ x)
    x += normals(x, t) * .009; x[:, 1] = np.maximum(x[:, 1], .0); low = x[:, 1] < .022
    n = normals(x, t); n[:, 1] = 0; x[low] += n[low] * .004; x[low, 1] = np.where(x[low, 1] < .012, -.012, x[low, 1])
    f = np.clip((x[:, 1]) / .1, 0, 1); fl = x[t].min(1)[:, 1] < .016; P, T, U, W = [], [], [], []; o = 0
    for nm, m in (('shoe', ~fl), ('sole', fl)):
        us = np.unique(t[m]); mp = -np.ones(len(x), int); mp[us] = np.arange(len(us)); P.append(x[us]); T.append(mp[t[m]] + o); U.append(swatch(nm, np.c_[np.full(len(us), .5), f[us]])); W.append(b.W[used][us]); o += len(us)
    r = part(np.concatenate(P), np.concatenate(T), np.concatenate(U), np.concatenate(W)); r['nrm_from'] = (x, t); return r

# ---------- detail ----------
def grid(P, closed=False):
    """P: (baris, kolom, 3)"""
    r, c = P.shape[:2]; i = np.arange(r - 1)[:, None] * c; j = np.arange(c if closed else c - 1); a = (i + j).ravel(); d = (i + (j + 1) % c).ravel()
    return P.reshape(-1, 3), q2t(np.c_[a, a + c, d + c, d])

def gridpart(b, P, sw, closed=False, W=None, double=False, flip=False):
    r, c = P.shape[:2]; v, t = grid(P, closed); u, w = np.meshgrid(np.linspace(0, 1, c), np.linspace(0, 1, r)); uv = swatch(sw, np.c_[u.ravel(), w.ravel()])
    W = skin_from(b, v) if W is None else W; t = t[:, ::-1] if flip else t
    if False: t = np.concatenate([t, t[:, ::-1] + len(v)]); v = np.r_[v, v]; uv = np.r_[uv, uv]; W = np.r_[W, W]
    return part(v, t, uv, W)

def resample(loop, n, start):
    """urutkan loop leher mulai dari depan, n titik sama jarak"""
    c = loop.mean(0); th = np.arctan2(loop[:, 0] - c[0], loop[:, 2] - c[2]); o = np.argsort(th); th, l = th[o], loop[o]; g = np.linspace(start, 2 * np.pi - start, n); g = (g + np.pi) % (2 * np.pi) - np.pi
    return np.stack([np.interp(g, th, l[:, i], period=2 * np.pi) for i in range(3)], 1), g

def collar(b, sh, size=1.0, gap=.07):
    L, g = resample(sh['neck'], 29, gap); c = L.mean(0); d = L - c; d[:, 1] = 0; d /= np.linalg.norm(d, axis=1, keepdims=True); fr = np.exp(-(np.minimum(np.abs(g), 9) / .42) ** 2)[:, None]; up = np.array([0, 1, 0.])
    fwd = np.array([0, 0, 1.]); s = size
    ab = np.minimum(np.abs(g), 9)[:, None]; tip = np.exp(-((ab - .34) / .20) ** 2); L = L - up * .014 * np.exp(-(ab / .5) ** 2); side = np.sign(np.sin(g))[:, None] * np.array([1., 0, 0])
    rows = [L - d * .004 - up * .010, L - d * .010 + up * .016 * s, L - d * .008 + up * .022 * s, L - d * .001 + up * .019 * s, L + d * (.010 + .003 * tip) + up * (.002 - .010 * tip) * s + fwd * .004 * tip, L + d * (.014 + .003 * tip) - up * (.010 + .026 * tip) * s + fwd * .010 * tip + side * .010 * tip]
    r = gridpart(b, np.array(rows), 'collar', double=True); return r

def ray_front(full, xs, ys):
    """z terdepan permukaan pada (x,y)"""
    v, t = full; a, b, c = v[t[:, 0]], v[t[:, 1]], v[t[:, 2]]; out = []
    for x, y in zip(xs, ys):
        d = (b[:, 1] - c[:, 1]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 1] - c[:, 1]); d = np.where(np.abs(d) < 1e-12, 1e-12, d)
        l1 = ((b[:, 1] - c[:, 1]) * (x - c[:, 0]) + (c[:, 0] - b[:, 0]) * (y - c[:, 1])) / d; l2 = ((c[:, 1] - a[:, 1]) * (x - c[:, 0]) + (a[:, 0] - c[:, 0]) * (y - c[:, 1])) / d; l3 = 1 - l1 - l2
        m = (l1 >= -.001) & (l2 >= -.001) & (l3 >= -.001); z = (l1 * a[:, 2] + l2 * b[:, 2] + l3 * c[:, 2])[m]; out.append(z.max() if len(z) else np.nan)
    o = np.array(out); return np.where(np.isnan(o), np.nanmax(o) if (~np.isnan(o)).any() else 0, o)

def tie(b, sh, length=.30):
    y0 = b.j['neck'][1] + .018; n = 13; s = np.linspace(0, 1, n); ys = y0 - s * length; w = np.interp(s, [0, .07, .12, .2, .9, 1], [.013, .014, .009, .014, .027, .001]); P = []
    zc = ray_front(sh['full'], np.zeros(n), np.minimum(ys, y0 - .02)); zc = np.maximum.accumulate(zc[::1]) * 0 + zc; th = np.interp(s, [0, .08, .12, 1], [.016, .017, .009, .009])
    for i in range(n): P.append([[-w[i], ys[i], zc[i] + th[i] - .004], [-w[i] * .6, ys[i], zc[i] + th[i]], [w[i] * .6, ys[i], zc[i] + th[i]], [w[i], ys[i], zc[i] + th[i] - .004]])
    return gridpart(b, np.array(P), 'tie', double=True)

def belt(b, y=None, h=.030, off=.013, kain=()):
    y = y or b.j['hips'][1] + .038; cz = b.j['hips'][2]; th = np.linspace(0, 2 * np.pi, 36, endpoint=False); r = support(b, y, th, cz); r = (np.roll(r, 1) + r + np.roll(r, -1)) / 3 + off
    for p in kain:   # sabuk selalu di luar kain yang dilingkarinya
        q = p[np.abs(p[:, 1] - y) < h * .5 + .012]; a = np.arctan2(q[:, 0], q[:, 2] - cz); R = np.hypot(q[:, 0], q[:, 2] - cz)
        for i, t in enumerate(th):
            m = np.abs((a - t + np.pi) % (2 * np.pi) - np.pi) < .16
            if m.any(): r[i] = max(r[i], R[m].max() + .0035)
    r = np.maximum(r, (np.roll(r, 1) + r + np.roll(r, -1)) / 3)
    rows = [(y + h / 2, -.004), (y + h / 2, 0), (y - h / 2, 0), (y - h / 2, -.004)]; P = np.array([np.stack([(r + o) * np.sin(th), np.full(36, yy), cz + (r + o) * np.cos(th)], 1) for yy, o in rows]); W = np.zeros((36 * 4, len(IX))); W[:, IX['hips']] = 1
    A = gridpart(b, P, 'belt', closed=True, W=W); z = cz + r[0]; B = box(np.array([0, y, z + .002]), np.array([.017, .013, .003]), 'buckle', 'hips'); return merge([A, B])

def box(c, h, sw, bone):
    v = []; t = []; uv = []
    for ax in range(3):
        for sg in (-1, 1):
            u, w = [(1, 2), (2, 0), (0, 1)][ax]; o = len(v)
            for a, bb in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                p = np.zeros(3); p[ax] = sg; p[u] = a * sg; p[w] = bb; v.append(c + p * h); uv.append([(a + 1) / 2, (bb + 1) / 2])
            t += [[o, o + 1, o + 2], [o, o + 2, o + 3]]
    W = np.zeros((len(v), len(IX))); W[:, IX[bone]] = 1; r = part(np.array(v), np.array(t), swatch(sw, np.array(uv)), W); r['flat'] = True; return r

def merge(ps):
    o = 0; P, T, U, W, N = [], [], [], [], []
    for p in ps:
        P.append(p['pos']); T.append(p['tri'] + o); U.append(p['uv']); W.append(p['W']); N.append(part_normals(p)); o += len(p['pos'])
    return dict(pos=np.concatenate(P), tri=np.concatenate(T), uv=np.concatenate(U), W=np.concatenate(W), nrm=np.concatenate(N))

def part_normals(p):
    if 'nrm' in p: return p['nrm']
    if 'nrm_from' in p:
        v, t = p['nrm_from']; n = normals(v, t); _, i = cKDTree(v).query(p['pos']); return n[i]
    n = normals(p['pos'], p['tri'])
    if not p.get('flat'):  # jahitan UV halus: rata-ratakan titik berimpit dengan arah searah
        k = cKDTree(p['pos']); pr = k.query_pairs(1e-6, output_type='ndarray')
        if len(pr):
            s = (n[pr[:, 0]] * n[pr[:, 1]]).sum(1) > 0; pr = pr[s]; m = n.copy(); np.add.at(m, pr[:, 0], n[pr[:, 1]]); np.add.at(m, pr[:, 1], n[pr[:, 0]]); n = m / np.linalg.norm(m, axis=1, keepdims=True)
    return n

# ---------- penutup kepala ----------
def head_frame(b):
    h = b.v[:13380][b.W[:13380, IX['head']] > .8]; e = (b.j['eye.L'] + b.j['eye.R']) / 2; top = h[:, 1].max(); ci, cd = mh.target('chin/chin-height-incr'); m = np.linalg.norm(cd, axis=1); q = b.v[ci[m > .75 * m.max()]]; ch = q[q[:, 2] > np.percentile(q[:, 2], 60)][:, 1].min()
    return dict(eye=e, top=top, chin=ch, c=np.array([0, (top + ch) / 2 + .01, (h[:, 2].max() + h[:, 2].min()) / 2 - .008]), hw=h[:, 0].max(), front=h[:, 2].max(), back=h[:, 2].min(), H=top - ch)

def hijab(b, length=.20, rim=None, spread=.180):
    """kerudung: cincin mendatar dari ubun-ubun sampai dada, lubang wajah oval, lipatan jatuh di bawah dagu"""
    f = head_frame(b); c = f['c']; H = f['H']; body = b.v[:13380]; m = (b.W[:13380, IX['head']] + b.W[:13380, IX['neck']] > .3); up = b.v[b.tights]
    cols = 72; th = np.linspace(-np.pi, np.pi, cols, endpoint=False); yb = b.j['neck'][1] - length + .02; ys = np.r_[f['top'] + .012, np.linspace(f['top'] + .006, f['top'] - .03, 6)[1:], np.linspace(f['top'] - .04, f['chin'] - .005, 20), np.linspace(f['chin'] - .015, yb, 18)]
    cz = np.interp(ys, [yb, f['chin'] - .02, f['chin'] + .05, f['top']], [b.j['chest'][2] + .005, b.j['neck'][2] + .012, c[2], c[2]])
    allp = np.r_[body[m], up[(up[:, 1] > yb - .05)]]; R = np.zeros((len(ys), cols))
    for i, y in enumerate(ys):
        s = allp[np.abs(allp[:, 1] - y) < .010 + .006 * (y < f['chin'])] - [0, 0, cz[i]]
        if len(s) < 4: R[i] = .012 + .03 * (i > 0) * i / 3; continue
        a = np.arctan2(s[:, 0], s[:, 2]); r = np.hypot(s[:, 0], s[:, 2]); lim = 1 / np.sqrt((np.sin(a) / spread) ** 2 + (np.cos(a) / (spread * .86)) ** 2); r = np.minimum(r, lim)
        for j in range(cols): d = np.abs((a - th[j] + np.pi) % (2 * np.pi) - np.pi); k = d < .13; R[i, j] = r[k].max() if k.any() else np.nan
        ok = ~np.isnan(R[i]); R[i] = np.interp(th, th[ok], R[i][ok], period=2 * np.pi) if ok.any() else .02
    top = ys > f['chin'] - .01; R += np.where(top, .013, .015 + .008 * ss(f['chin'], b.j['neck'][1] - .06, ys))[:, None]
    # telinga rata, kain mengencang di kepala lalu menggantung
    for _ in range(5): R = .5 * R + .25 * (np.roll(R, 1, 1) + np.roll(R, -1, 1))
    for i in range(1, len(ys)):
        if ys[i] < c[1] + .01: R[i] = np.maximum(R[i], R[i - 1] * (.965 if ys[i] > f['chin'] else .992))
    for _ in range(4): R[1:-1] = .5 * R[1:-1] + .25 * (R[:-2] + R[2:])
    lo = ss(f['chin'] + .01, yb, ys)[:, None]; fold = (np.sin(th * 7 + 1.3 * np.sin(th * 2)) * .5 + np.sin(th * 11 + 2) * .3 + np.sin(th * 4 + ys[:, None] * 40) * .35); R = R + lo * (.012 + .010 * fold)
    front = np.cos(th) > 0; drop = .055 * np.clip(np.cos(th), 0, 1) ** 2 + .025 * np.clip(-np.cos(th), 0, 1) ** 2  # ujung depan lebih panjang
    sisi = np.abs(np.sin(th)) ** 3; depan = np.clip(np.cos(th), 0, 1) ** 3
    Y = ys[:, None] - lo ** 2 * (drop + .035 * depan - .075 * sisi)   # tepi pendek di bahu supaya lengan bebas, menyerong ke dada
    P = np.stack([R * np.sin(th), Y, cz[:, None] + R * np.cos(th)], -1); P[0] = [0, ys[0], cz[0]]
    v, t = grid(P, True); t = t[:, ::1]
    # lubang wajah
    e = f['eye']; oc = np.array([0, (f['chin'] + e[1] + .052 * H / .2) / 2 - .001]); ax = f['hw'] * .775; ay = (e[1] + .050 * H / .2 - f['chin']) / 2 + .003
    def q(p): return ((p[:, 0]) / ax) ** 2 + ((p[:, 1] - oc[1]) / ay) ** 2
    fr = v[:, 2] > c[2] - .01; ins = (q(v) < 1) & fr; tk = t[~ins[t].any(1)]
    e2 = {}
    for a in tk:
        for i in range(3): e2[(a[i], a[(i + 1) % 3])] = 1
    bd = np.array(sorted({a for (a, bb) in e2 if (bb, a) not in e2 and fr[a] and v[a, 1] > f['chin'] - .03 and q(v[[a]])[0] < 2.6}))
    k = 1 / np.sqrt(q(v[bd])); v[bd, 0] *= k; v[bd, 1] = oc[1] + (v[bd, 1] - oc[1]) * k
    face = body[(body[:, 2] > c[2]) & m[:]]; kd = cKDTree(face[:, :2]); d, i = kd.query(v[bd, :2], k=5); v[bd, 2] = face[i, 2].max(1) + .005
    used = np.unique(tk); mp = -np.ones(len(v), int); mp[used] = np.arange(len(used)); inv = mp[bd]; v = v[used]; t = mp[tk]
    # haluskan sekitar tepi
    qd = np.c_[t, t[:, 2]]; L = lap(len(v), qd); w = np.ones(len(v)); w[inv] = 0; hemr = used >= (len(ys) - 1) * cols; w[hemr] = 0; near = ((q(v) < 1.9) & (v[:, 2] > c[2])).astype(float) * w * .6
    for _ in range(6): v = v + (L @ v - v) * near[:, None]
    # gulungan tepi (ketebalan kain)
    bl = [l for l in boundary(qd) if set(l) & set(inv.tolist())]; bl = max(bl, key=len); a = np.array(bl); ce = v[a].mean(0); inn = v[a] + (ce - v[a]) * .045; inn[:, 2] = v[a][:, 2] - .010; o = len(v); v = np.r_[v, inn]; n = len(a); ai = np.arange(n); nx = (ai + 1) % n
    t = np.r_[t, np.c_[a[ai], o + nx, a[nx]], np.c_[a[ai], o + ai, o + nx]]
    W = np.zeros((len(v), len(IX))); hy = ss(b.j['neck'][1] + .01, f['chin'] + .015, v[:, 1]); W[:, IX['head']] = hy; ch = skin_from(b, v); ch[:, [IX[f'{n}.{d}'] for n in ('upperarm', 'lengan', 'forearm', 'pergelangan') for d in 'LR']] *= .35
    ch[:, IX['neck']] *= .6; ch /= ch.sum(1, keepdims=True); W += (1 - hy)[:, None] * ch
    uv = np.c_[.04 + .92 * np.abs(np.arctan2(v[:, 0], v[:, 2] - c[2])) / np.pi, np.clip((f['top'] - v[:, 1]) / .5, .03, .97)]  # cermin: tanpa jahitan di belakang
    return dict(pos=v, tri=t, uv=swatch('veil', uv), W=W, face=lambda p: q(p) < 1.35, oval=q)

def peci(b):
    f = head_frame(b); y0 = f['eye'][1] + .054 * f['H'] / .2; h = b.v[:13380][b.W[:13380, IX['head']] > .8]; th = np.linspace(0, 2 * np.pi, 32, endpoint=False); s = h[np.abs(h[:, 1] - y0) < .012]; c = np.array([0, (s[:, 2].max() + s[:, 2].min()) / 2]); a = s[:, 0].max() + .017; d = (s[:, 2].max() - s[:, 2].min()) / 2 + .017
    H = f['top'] - y0 + .02; tilt = .12; rows = [(0, -.004), (0, .001), (.35, .0), (1, -.004), (1.0, -.010), (.96, -.03), (.95, -a * .55), (.955, -a * .98)]; P = []
    for u, o in rows: P.append(np.stack([(a + o) * np.sin(th), y0 + u * H + np.cos(th) * 0 - (c[1] + (d + o) * np.cos(th) - c[1]) * tilt * -1 * (.35), c[1] + (d + o) * np.cos(th) - .006 * u], 1))
    W = np.zeros((len(rows) * 32, len(IX))); W[:, IX['head']] = 1; return gridpart(b, np.array(P), 'peci', closed=True, W=W, flip=True), y0

def glasses(b, short=False):
    f = head_frame(b); e = f['eye']; ex = b.j['eye.L'][0]; z = b.v[:13380][(np.abs(b.v[:13380, 0] - ex) < .02) & (np.abs(b.v[:13380, 1] - e[1]) < .02), 2].max() + .010; W1 = lambda n: (lambda W: (W.__setitem__((slice(None), IX['head']), 1), W)[1])(np.zeros((n, len(IX)))); ps = []
    def tube(pts, r=.0016, closed=False):
        pts = np.array(pts); n = len(pts); d = (np.roll(pts, -1, 0) - np.roll(pts, 1, 0)) if closed else np.gradient(pts, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); u = np.cross(d, [0.01, .3, 1]); u /= np.linalg.norm(u, axis=1, keepdims=True); w = np.cross(d, u)
        P = np.array([pts + (np.cos(a) * u + np.sin(a) * w) * r for a in np.linspace(0, 2 * np.pi, 5)[:-1]]); P = np.transpose(P, (1, 0, 2)); P = np.r_[P, P[:1]] if closed else P; return gridpart(b, P, 'frame', closed=True, W=W1(P.shape[0] * 4))
    for s in (1, -1):
        a = np.linspace(0, 2 * np.pi, 22, endpoint=False); sq = lambda c, k: np.sign(c) * np.abs(c) ** k
        ps.append(tube(np.c_[s * (ex + .001) + sq(np.cos(a), .75) * .0225, e[1] - .004 + sq(np.sin(a), .75) * .0165, z - np.abs(np.cos(a)) * 0 - .004 * (np.cos(a) * s > .5)], closed=True))
        ps.append(tube([[s * (ex + .023), e[1] + .004, z - .003], [s * (ex + .028), e[1] + .004, z - .014], [s * (ex + .029), e[1] + .004, z - .022]] if short else [[s * (ex + .023), e[1] + .004, z - .003], [s * (f['hw'] - .002), e[1] + .004, z - .03], [s * (f['hw'] + .003), e[1] + .002, e[2] - .045], [s * (f['hw'] + .001), e[1] - .015, e[2] - .075]]))
    ps.append(tube([[-(ex - .021), e[1] + .001, z], [0, e[1] + .005, z + .002], [ex - .021, e[1] + .001, z]])); return merge(ps)
