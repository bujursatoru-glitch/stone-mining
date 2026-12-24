"""Rambut: topi tipis di kulit kepala + kartu helai mengikuti arah sisir."""
import numpy as np
from scipy.spatial import cKDTree
import mh, rig, paint
from garment import quads, compact, q2t, normals, lap, boundary, ss
IX = rig.IDX

STYLE = {
    'rapi':    dict(cap=(.005, .012), n=340, len=(.045, .062), lift=.009, dirf='side', top=7.6, grav=.06, w=.013),
    'cepak':   dict(cap=(.004, .010), n=330, len=(.020, .030), lift=.007, dirf='fwd', top=7.6, grav=.0, w=.011),
    'ikal':    dict(cap=(.007, .017), n=380, len=(.022, .034), lift=.014, dirf='rand', top=7.4, grav=.05, w=.014),
    'poni':    dict(cap=(.006, .012), n=360, len=(.045, .066), lift=.008, dirf='fwd', top=7.5, grav=.25, w=.014),
    'kuncir':  dict(cap=(.006, .011), n=260, len=(.09, .13), lift=.004, dirf='back', top=7.35, grav=.0, w=.017, tail=True),
    'bob':     dict(cap=(.007, .013), n=330, len=(.20, .25), lift=.008, dirf='down', top=7.45, grav=.75, w=.022, bangs=True),
    'panjang': dict(cap=(.007, .012), n=360, len=(.34, .42), lift=.007, dirf='down', top=7.45, grav=.8, w=.026, bangs=False),
    'tipis':   dict(cap=(.003, .006), n=120, len=(.025, .035), lift=.005, dirf='back', top=7.5, grav=.0, w=.013),
}

def build(b, style, seed=1, color=1.0):
    S = STYLE[style]; base = mh.base()[0]; r = np.random.default_rng(seed); N = 13380; hl = np.full(len(base), -9.); hl[:N] = paint.hairline(base[:N]); ha = np.arctan2(np.abs(base[:, 0]), base[:, 2] - .35)
    if S.get('tail'): hl += .24 * np.exp(-((ha - .98) / .26) ** 2) + .10 * np.exp(-((ha - 1.5) / .2) ** 2)
    W = rig.weights(); hd = W[:, IX['head']] > .8
    ear = np.zeros(len(base), bool)
    for t in ('ears/l-ear-scale-incr', 'ears/r-ear-scale-incr'):
        i, d = mh.target(t); ear[i[np.linalg.norm(d, axis=1) > .02]] = True
    keep = (hl > -.03) & hd & ~ear; keep[N:] = False; v, q, used = compact(b.v, quads(['body'], keep)); t = q2t(q); n = normals(v, t); L = lap(len(v), q)
    for _ in range(6): n = n + L @ n; n /= np.linalg.norm(n, axis=1, keepdims=True)
    bp = base[used]; k = ss(7.3, 8.2, bp[:, 1]); th = S['cap'][0] + (S['cap'][1] - S['cap'][0]) * k; th = th * (.25 + .75 * ss(0, .22, hl[used])); cap = v + n * th[:, None]
    az = np.arctan2(bp[:, 0], bp[:, 2] - .35); uv = np.c_[np.mod(az / np.pi * 1.5, 1.) * .0 + (np.abs(az) / np.pi) * .48 + .01, 1 - np.clip(hl[used] / .75, .0, .97)]
    if S['dirf'] in ('side', 'fwd', 'poni'): pass
    P, T, U, C, NN = [cap], [t], [uv], [np.ones(len(cap)) * .72], [n]; o = len(cap); f = b.v[:N][W[:N, IX['head']] > .8]; ctr = np.array([0, b.j['eye.L'][1] + .02, (f[:, 2].max() + f[:, 2].min()) / 2]); hw = f[:, 0].max(); kd = cKDTree(cap); cand = np.where(bp[:, 1] > S['top'])[0]; crown = np.array([.0, f[:, 1].max(), ctr[2] - .03])
    if S.get('tail'): cand = np.where((hl[used] > .05) & ((bp[:, 1] > 7.05) | (ha[used] < 1.8)))[0]
    pick = r.choice(cand, S['n'], replace=True); tie = np.array([0, ctr[1] + .035, f[:, 2].min() - .012])
    def dirs(p, nn):
        m = S['dirf']
        if m == 'side': d = np.array([-1., .1, .55]) if p[0] < .028 else np.array([1., -.1, .45])
        elif m == 'fwd': d = np.array([p[0] * 2.5, 0, 1.])
        elif m == 'back': d = (tie - p) if S.get('tail') else np.array([0, .1, -1.])
        elif m == 'rand': d = r.normal(size=3) + [0, -.2, .3]
        else:
            d = p - crown; d[1] = 0; d = d / (np.linalg.norm(d) + 1e-6); fr = ss(ctr[2] - .02, ctr[2] + .05, p[2]); d = d * (1 - fr) + np.array([np.sign(p[0] + 1e-4), 0, -.25]) * fr + np.array([0, -.35, 0])
        d = d + r.normal(size=3) * (.05 if m in ('back', 'down') else .14); d -= nn * (d @ nn); return d / (np.linalg.norm(d) + 1e-9)
    def card(p, nn, ln, w, seg, lift, var, follow=True, gy=None, tight=None):
        nonlocal o
        pts = [p + nn * lift * .35]; ns = [nn]; d = dirs(p, nn); st = ln / seg; g = S['grav'] if gy is None else gy
        for k in range(seg):
            q0 = pts[-1]; dd = d * (1 - g * min(1, (k + 1) / 2)) + np.array([0, -1, 0]) * g * min(1, (k + 1) / 2); dd /= np.linalg.norm(dd); x = q0 + dd * st
            if follow:
                _, i = kd.query(x); c = cap[i]; s = (x - c) @ n[i]; need = lift * (1 - .55 * (k + 1) / seg) + .001
                if s < need or g < .3: x = x + n[i] * (need - s)
                nn = n[i] if g < .5 else (nn + n[i]) / np.linalg.norm(nn + n[i])
            if S['dirf'] != 'rand': d = dirs(x, nn) * .5 + d * .5; d /= np.linalg.norm(d)
            pts.append(x); ns.append(nn)
            if S.get('tail') and np.linalg.norm(x - tie) < .022: break
        if S['dirf'] == 'down':  # jangan menutupi wajah
            lim = b.j['eye.L'][1] + (.024 if gy else .046); k = next((k for k, x in enumerate(pts) if abs(x[0]) < hw * (.80 if not gy else .9) and x[2] > ctr[2] + .035 and x[1] < lim), len(pts)); pts, ns = pts[:max(k, 0)], ns[:max(k, 0)]
            if len(pts) < 3: return
        if S.get('tail') and min(x[1] for x in pts) < p[1] - .03 and p[1] < tie[1]: return
        pts = np.array(pts); ns = np.array(ns); tg = np.gradient(pts, axis=0); sd = np.cross(tg, ns); sd /= np.linalg.norm(sd, axis=1, keepdims=True) + 1e-9; h = np.linspace(1, .75, len(pts))[:, None] * w / 2; A = pts - sd * h + 0; B = pts + sd * h; mid = pts + ns * w * .10; A = A - ns * w * .06; B = B - ns * w * .06
        vt = np.linspace(.985, .02, len(pts)); u0 = .5 + var * .125 + .006; X = np.stack([A, mid, B], 1).reshape(-1, 3); uu = np.stack([np.c_[np.full(len(pts), u0 + e), 1 - vt] for e in (0, .0565, .113)], 1).reshape(-1, 2); i = np.arange(len(pts) - 1) * 3; tr = np.concatenate([np.c_[i + e, i + 3 + e, i + 4 + e] for e in (0, 1)] + [np.c_[i + e, i + 4 + e, i + 1 + e] for e in (0, 1)])
        P.append(X); T.append(tr + o); U.append(uu); C.append(np.repeat(np.linspace(.62, 1, len(pts)), 3) * r.uniform(.8, 1.1)); NN.append(np.repeat(ns, 3, 0)); o += len(X)
    for i in pick: card(v[i] + n[i] * th[i] * .6, n[i], r.uniform(*S['len']), S['w'] * r.uniform(.8, 1.2), 3 if S['len'][1] < .1 else 5, S['lift'] * r.uniform(.6, 1.25), r.integers(4))
    if S.get('bangs'):
        fr = np.where((bp[:, 1] > 8.0) & (bp[:, 2] > .95) & (np.abs(bp[:, 0]) < .5))[0]
        for i in r.choice(fr, 60): card(v[i] + n[i] * .01, n[i], r.uniform(.05, .065), .014, 5, .010, r.integers(4), gy=.6)
    ekor = o
    if S.get('tail'):
        for i in range(70):
            a = r.uniform(0, 6.28); e = np.array([np.cos(a), np.sin(a), 0]) * .014; nn = np.array([e[0] * 30, .2, -1.]); nn /= np.linalg.norm(nn); pts = []; p0 = tie + e; ln = r.uniform(.18, .27); sg = 5
            for k in range(sg + 1): u = k / sg; pts.append(p0 + np.array([e[0] * 1.4 * np.sin(u * 3), .012 * np.sin(u * 3) - ln * u ** 1.25, -.045 * np.sin(min(u * 2.2, 1.57)) + .012 * u + e[1] * .8 * np.sin(u * 3)]))
            pts = np.array(pts); w = .022; sd = np.array([1, 0, 0]) * np.cos(a * .5) + np.array([0, 0, .5]) * np.sin(a * .5); h = w / 2; ns = np.repeat(nn[None], sg + 1, 0); var = r.integers(4); u0 = .5 + var * .125 + .006; X = np.stack([pts - sd * h, pts + nn * .003, pts + sd * h], 1).reshape(-1, 3); vt = np.linspace(0.02, .98, sg + 1); uu = np.stack([np.c_[np.full(sg + 1, u0 + e2), vt] for e2 in (0, .0565, .113)], 1).reshape(-1, 2); ii = np.arange(sg) * 3
            tr = np.concatenate([np.c_[ii + e2, ii + 3 + e2, ii + 4 + e2] for e2 in (0, 1)] + [np.c_[ii + e2, ii + 4 + e2, ii + 1 + e2] for e2 in (0, 1)]); P.append(X); T.append(tr + o); U.append(uu); C.append(np.repeat(np.linspace(.7, 1, sg + 1), 3) * r.uniform(.75, 1.05)); NN.append(np.repeat(ns, 3, 0)); o += len(X)
    pos = np.concatenate(P); Wt = np.zeros((len(pos), len(IX))); lo = ss(b.j['neck'][1] + .02, b.j['neck'][1] - .06, pos[:, 1]) * (S['grav'] > .5); Wt[:, IX['head']] = 1 - lo; Wt[:, IX['chest']] = lo
    if S.get('tail'):  # ujung ekor mengikuti punggung, supaya jatuh ke bawah saat menunduk
        k = ss(tie[1] + .01, tie[1] - .13, pos[ekor:, 1]) * .92; Wt[ekor:] = 0; Wt[ekor:, IX['head']] = 1 - k; Wt[ekor:, IX['neck']] = k * .35; Wt[ekor:, IX['chest']] = k * .65
    c = np.concatenate(C)
    return dict(pos=pos, tri=np.concatenate(T), uv=np.concatenate(U), W=Wt, nrm=np.concatenate(NN), col=np.repeat(c[:, None], 3, 1))
