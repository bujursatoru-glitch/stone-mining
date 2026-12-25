"""Rakit semua karakter -> GLB + tekstur. Jalankan: python3 chargen.py [nama ...]
Tubuh di bawah pakaian tidak pernah dibuat: hanya kepala, leher, dan tangan yang diekspor."""
import sys, os, time, json
import numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import mh, rig, garment as G, hair as H, paint, cast
from glb import GLB
IX = rig.IDX; OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../assets/char'))
MORPH = ['blink', 'smile', 'sad', 'open', 'up', 'angry', 'oo']
U = 'expression/units/asian/'
MT = dict(blink=[(U + 'eye-left-closure', 1.), (U + 'eye-right-closure', 1.)], smile=[(U + 'mouth-corner-puller', .85), (U + 'eye-left-slit', .18), (U + 'eye-right-slit', .18)],
          sad=[(U + 'mouth-depression', .7), (U + 'eyebrows-left-inner-up', .9), (U + 'eyebrows-right-inner-up', .9), (U + 'eye-left-slit', .15), (U + 'eye-right-slit', .15)], open=[(U + 'mouth-open', .55)],
          up=[(U + 'eyebrows-left-up', .8), (U + 'eyebrows-right-up', .8), (U + 'eye-left-opened-up', .4), (U + 'eye-right-opened-up', .4)], angry=[(U + 'eyebrows-left-down', .9), (U + 'eyebrows-right-down', .9), (U + 'mouth-compression', .5)], oo=[(U + 'mouth-pursing', .5), (U + 'mouth-open', .22)])

def jemari(v, mor):
    """rapatkan jari: MakeHuman berpose jari mekar, sedangkan tangan santai jarinya hampir sejajar"""
    s, w = mh.skeleton(); J = lambda b: v[s['joints'][s['bones'][b]['head']]].mean(0)
    for sd in 'LR':
        d3 = J(f'finger3-3.{sd}') - J(f'finger3-1.{sd}'); lat = J(f'finger2-1.{sd}') - J(f'finger5-1.{sd}'); n = np.cross(d3, lat); n /= np.linalg.norm(n); q = {}
        for k in (2, 4, 5):
            p = J(f'finger{k}-1.{sd}'); d = J(f'finger{k}-3.{sd}') - p; d = d - n * (d @ n); e = d3 - n * (d3 @ n); a = np.arctan2(np.cross(d, e) @ n, d @ e) * (.55 if k == 2 else .72); K = np.array([[0, -n[2], n[1]], [n[2], 0, -n[0]], [-n[1], n[0], 0]]); q[k] = (p, np.eye(3) + np.sin(a) * K + (1 - np.cos(a)) * K @ K)
        for k, (p, R) in q.items():
            W = np.zeros(len(v))
            for b, l in w.items():
                if b.startswith(f'finger{k}-') and b.endswith('.' + sd): L = np.array(l); W[L[:, 0].astype(int)] += L[:, 1]
            # sendi (kubus bantu) ikut penuh agar kerangka jari tepat
            for b in s['bones']:
                if b.startswith(f'finger{k}-') and b.endswith('.' + sd):
                    for e_ in ('head', 'tail'):
                        if not (b == f'finger{k}-1.{sd}' and e_ == 'head'): W[s['joints'][s['bones'][b][e_]]] = 1
            W = np.clip(W, 0, 1)[:, None]; v += W * ((v - p) @ (R.T - np.eye(3)))
    return v, mor

def build_body(c):
    a = dict(young=c['young'], old=c.get('old', 0), muscle=c.get('muscle', .45), weight=c['weight'], height=c['height'], race=c.get('race', cast.NUS)); v = mh.macro(c['gender'], **a)
    if c.get('kid') and c['gender'] == 'female':  # tubuh anak dibuat netral, hanya wajahnya yang perempuan
        m = mh.macro('male', **a); W = rig.weights(); w = np.clip(W[:, IX['head']] + W[:, IX['eye.L']] + W[:, IX['eye.R']] + .5 * W[:, IX['neck']], 0, 1)[:, None]; d = rig.joints(m)[IX['head']] - rig.joints(v)[IX['head']]; v = m * (1 - w) + (v + d) * w
    for t, w in c['face']:
        for s in ('l', 'r') if '@' in t else ('',): mh.apply(v, t.replace('@', s).lstrip('*'), w)
    lift = v[:13380, 1].min(); mor = {}
    for k, L in MT.items():
        x = np.zeros_like(v)
        for t, w in L: mh.apply(x, t, w)
        mor[k] = x * .1
    v = v * .1; v[:, 1] += .013 - lift * .1; return jemari(v, mor)

def decimate(pos, tri, uvc, ratio):
    """tri + uv per sudut -> mesh lebih ringan (titik per pasangan posisi/uv)"""
    m = bpy.data.meshes.new('d'); m.from_pydata(pos.tolist(), [], tri.tolist()); L = m.uv_layers.new(name='u'); L.data.foreach_set('uv', uvc.reshape(-1).astype(np.float32)); o = bpy.data.objects.new('d', m); bpy.context.scene.collection.objects.link(o)
    if ratio < .999: md = o.modifiers.new('d', 'DECIMATE'); md.ratio = ratio; md.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get(); dg.update(); e = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); e.calc_loop_triangles(); n = len(e.loop_triangles); lp = np.zeros(n * 3, int); e.loop_triangles.foreach_get('loops', lp); vi = np.zeros(len(e.loops), int); e.loops.foreach_get('vertex_index', vi)
    uv = np.zeros(len(e.loops) * 2, np.float32); e.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2); co = np.zeros(len(e.vertices) * 3, np.float32); e.vertices.foreach_get('co', co); co = co.reshape(-1, 3).astype(float); bpy.data.objects.remove(o); bpy.data.meshes.remove(m)
    key = np.c_[vi[lp], (uv[lp] * 8192).round().astype(int)]; k, i, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); return co[k[:, 0]], uv[lp][i], inv.reshape(-1, 3), k[:, 0], co, vi[lp].reshape(-1, 3)

def transfer(co, pos, tri, arrs):
    bv = BVHTree.FromPolygons(pos.tolist(), tri.tolist()); idx = np.zeros(len(co), int); hit = np.zeros((len(co), 3))
    for i, p in enumerate(co): h, n, j, d = bv.find_nearest(Vector(p)); idx[i] = j; hit[i] = h
    a, b, c = pos[tri[idx, 0]], pos[tri[idx, 1]], pos[tri[idx, 2]]; n = np.cross(b - a, c - a); A = np.maximum((n * n).sum(1), 1e-18); w0 = (np.cross(c - b, hit - b) * n).sum(1) / A; w1 = (np.cross(a - c, hit - c) * n).sum(1) / A; w = np.clip(np.stack([w0, w1, 1 - w0 - w1], 1), 0, 1); w /= w.sum(1, keepdims=True); T = tri[idx]
    return [np.einsum('ij,ijk->ik', w, x[T]) for x in arrs]

def skin4(W):
    i = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, i, 1); w /= np.maximum(w.sum(1, keepdims=True), 1e-9); return i, w

def body_part(b, c, mor, vis):
    f, vt = paint.body_uv(); T, UV = [], []
    for a, bb, i in f:
        if vis[a].all():
            u = paint.corner_uv(bb, i, vt)
            for t in ((0, 1, 2), (0, 2, 3)) if len(a) == 4 else ((0, 1, 2),): T.append([a[k] for k in t]); UV.append(u[list(t)])
    T = np.array(T); UV = np.array(UV); used = np.unique(T); mp = -np.ones(len(b.v), int); mp[used] = np.arange(len(used)); T = mp[T]; pos = b.v[used]; W = b.W[used]; M = [mor[k][used] for k in MORPH]
    P, uv, tri, vid, co, tr0 = decimate(pos, T, UV, c.get('detail', .5)); arr = transfer(co, pos, T, [W] + M); W2, M2 = arr[0], arr[1:]; n = G.normals(co, tr0); MM = [(m[vid], (G.normals(co + m, tr0) - n)[vid]) for m in M2]; return dict(pos=P, uv=uv, tri=tri, W=W2[vid], nrm=n[vid], morphs=MM)

def helper(b, mor, names, uv, decim=None):
    q = G.quads(names); v, q, used = G.compact(b.v, q); t = G.q2t(q); n = G.normals(v, t); return dict(pos=v, tri=t, uv=uv(v, used), W=b.W[used], nrm=n, morphs=[(mor[k][used], G.normals(v + mor[k][used], t) - n) for k in MORPH])

def ao(parts, rays=28, dist=.35, tulis=None):
    r = np.random.default_rng(3); P = [p['pos'] for p in parts if not p.get('noao')]; o = np.cumsum([0] + [len(p) for p in P]); T = np.concatenate([p['tri'] + k for p, k in zip([p for p in parts if not p.get('noao')], o)]); bv = BVHTree.FromPolygons(np.concatenate(P).tolist(), T.tolist()); D = r.normal(size=(rays, 3)); D /= np.linalg.norm(D, axis=1, keepdims=True)
    for p in tulis or parts:
        a = np.zeros(len(p['pos']))
        for i, (x, n) in enumerate(zip(p['pos'], p['nrm'])):
            s = 0; q = Vector(x + n * .004)
            for d in D:
                d = d if d @ n > 0 else -d; d = d + n * .35; h = bv.ray_cast(q, Vector(d), dist)
                if h[0] is None: s += 1
                else: s += min(1, h[3] / dist) * .6
            a[i] = s / rays
        a = np.maximum(a, p.get('aomin', 0)); k = (.30 + .70 * np.clip(a, 0, 1) ** 1.1)[:, None]; p['col'] = np.repeat(k, 3, 1) * p.get('col', 1.)

def main_kain(parts): return [p for n in ('Body', 'Top', 'Bottom') for p, _ in parts.get(n, []) if p.get('nrm') is not None]
def ikat_pinggang(b, bag, y):
    """kain di sekitar sabuk ikut panggul, supaya baju dan celana tidak menembus sabuk saat badan memuntir"""
    for p, a, c in ((bag[0], y + .075, y + .022), (bag[1], y - .10, y - .035)):
        k = G.ss(a, c, p['pos'][:, 1])[:, None]; W = p['W'] * (1 - k); W[:, IX['hips']] += k[:, 0]; p['W'] = W

def selipkan(b, baju, celana, hem):
    """Bagian celana di balik baju luar: dikempiskan dan mengikuti tulang baju, supaya tidak menembus saat badan membungkuk."""
    from scipy.spatial import cKDTree
    k = G.ss(hem + .025, hem + .075, celana['pos'][:, 1]); n = G.normals(celana['pos'], celana['tri'])
    celana['pos'] = celana['pos'] - n * (.016 * k)[:, None]
    W = baju['W'][cKDTree(baju['pos']).query(celana['pos'])[1]]; celana['W'] = celana['W'] * (1 - k)[:, None] + W * k[:, None]

def make(name):
    t0 = time.time(); c = cast.CAST[name]; v, mor = build_body(c); b = G.Body(v); W = b.W; pl = c.get('player'); nodes = {}
    base = mh.base()[0]; side = np.where(v[:, 0] > 0, 'L', 'R'); at = np.where(v[:, 0] > 0, b.arm_t(v, 'L'), b.arm_t(v, 'R')); aw = b.armw(W) + sum(W[:, IX[n]] for n in IX if n[:5] in ('thumb', 'index', 'finge')); sl = c['top']['sleeve']
    cl = [G.shirt(b, **c['top'], rok=G.rok_luar(b) if c['bottom'] == 'skirt' and not c['top'].get('tuck', True) else None)]; sh = cl[0]
    colr = [G.collar(b, sh)] if pl and c.get('hijab') else []
    if 'collar' in c['extra'] and not colr: cl.append(G.collar(b, sh, .95 if c.get('kid') else 1.))
    if 'tie' in c['extra']: cl.append(G.tie(b, sh, .27))
    bot = [G.pants(b, loose=1.0 if c.get('kid') else 1.05) if c['bottom'] == 'pants' else G.skirt(b, mulai=None if c['top'].get('tuck', True) else b.j['hips'][1] + .035 - c['top'].get('length', 0) + .05)]
    if c['bottom'] == 'pants' and not c['top'].get('tuck', True): selipkan(b, sh, bot[0], b.j['hips'][1] + .035 - c['top'].get('length', 0))
    if 'belt' in c['extra']: bot.append(G.belt(b, off=.013 if c['bottom'] == 'pants' else .019, kain=[sh['pos'], bot[0]['pos']]))
    if 'belt' in c['extra']: ikat_pinggang(b, (sh, bot[0]), b.j['hips'][1] + .038)
    bot.append(G.shoes(b)); head_on = []; hj = None
    if c.get('hijab'): hj = G.hijab(b, **c['hijab']); hj['nrm'] = G.normals(hj['pos'], hj['tri'])
    if hj: P, uv, tri, vid, co, tr0 = decimate(hj['pos'], hj['tri'], hj['uv'][hj['tri']], .62 if pl else .40); hw = transfer(co, hj['pos'], hj['tri'], [hj['W']])[0]; oval = hj['oval']; face_ok = hj['face']; hj = dict(pos=P, uv=uv, tri=tri, W=hw[vid], nrm=G.normals(co, tr0)[vid])
    vis = np.zeros(len(v), bool); hd = W[:, IX['head']] + W[:, IX['neck']] + W[:, IX['eye.L']] + W[:, IX['eye.R']]; yn = b.j['neck'][1]
    vis[:13380] = ((v[:, 1] > yn - .025) & (aw < .05) | (aw > .5) & (at > sl - .10))[:13380]
    if hj and not pl: f = G.head_frame(b); fr = (v[:, 2] > f['c'][2] - .0) & face_ok(v) | (W[:, IX['head']] > .5) & (np.abs(v[:, 0]) < .035) & (v[:, 1] > f['chin'] - .0) & (v[:, 2] > f['c'][2] - .03) & (v[:, 1] < f['eye'][1] + .02); vis[:13380] &= (fr | (aw > .5))[:13380]
    bd = body_part(b, c, mor, vis)
    teeth = helper(b, mor, ('helper-upper-teeth', 'helper-lower-teeth'), lambda p, u: np.full((len(p), 2), (.985, .985))); tc = teeth['pos'].mean(0); teeth['pos'] = tc + (teeth['pos'] - tc) * [.80, .88, .80] - [0, 0, .013]; teeth['col'] = (.62 * (1 - .75 * np.clip((np.abs(teeth['pos'][:, :1]) - .006) / .014, 0, 1))) * np.ones((1, 3))
    def euv(p, u):
        o = []
        for x, i in zip(p, u): s = 'L' if x[0] > 0 else 'R'; k = [j for j in u if (b.v[j, 0] > 0) == (s == 'L')]; ce = b.v[k].mean(0); d = x - ce; d /= np.linalg.norm(d); a = np.arccos(np.clip(d[2], -1, 1)); h = np.hypot(d[0], d[1]) + 1e-9; o.append([.5 + d[0] / h * a / np.pi, .5 - d[1] / h * a / np.pi])
        return np.array(o)
    eyes = helper(b, mor, ('helper-l-eye', 'helper-r-eye'), euv); eyes['noao'] = 1
    lash = helper(b, mor, ('helper-l-eyelashes-2', 'helper-r-eyelashes-2'), lambda p, u: np.full((len(p), 2), .5)); lash['noao'] = 1
    parts = dict(Body=[(bd, 'skin'), (teeth, 'skin')], Eyes=[(eyes, 'eye')], Lash=[(lash, 'lash')])
    ex = []
    if 'glasses' in c['extra']: ex.append(('Glasses', G.glasses(b, bool(hj) and not pl)))
    if 'peci' in c['extra']: pc, py = G.peci(b); ex.append(('Peci', G.merge([pc])))
    if pl:
        parts['Top'] = [(G.merge(cl), 'cloth')]; parts['Bottom'] = [(G.merge(bot), 'cloth')]
        if colr: parts['Collar'] = [(G.merge(colr), 'cloth')]
        for n, p in ex: parts[n] = [(p, 'cloth')]
        if hj: parts['Hijab'] = [(hj, 'cloth')]
        for h in c['hair']: parts['Hair_' + h] = [(H.build(b, h, 3), 'hair')]
    else:
        parts['Cloth'] = [(G.merge(cl + bot + [p for _, p in ex] + ([hj] if hj else [])), 'cloth')]
        if c.get('hair'): parts['Hair'] = [(H.build(b, c['hair'], hash(name) % 97 if False else sum(map(ord, name))), 'hair')]
    main = [p for n, l in parts.items() for p, _ in l if not n.startswith('Hair_') and n not in ('Hijab', 'Peci') or n == 'Hair_' + (c['hair'][0] if pl else '')]
    for p in main: p['nrm'] = p.get('nrm') if p.get('nrm') is not None else G.normals(p['pos'], p['tri'])
    ao(main); rest = [p for n, l in parts.items() for p, _ in l if 'nrm' in p and not any(p is q for q in main)]; hjl = [p for p, _ in parts.get('Hijab', [])]; rest = [p for p in rest if not any(p is q for q in hjl)]
    if hjl: ao(main_kain(parts) + hjl, tulis=hjl)   # kerudung tidak digelapkan oleh rambut yang tersembunyi di baliknya
    ao(rest) if rest else None
    g = GLB(); root = g.node(name); bn, sk = g.skeleton(rig.BONES, b.J, root); mats = dict(skin=g.material('skin', rough=.62), eye=g.material('eye', rough=.12), lash=g.material('lash', (.03, .025, .025, 1), .9, double=True), hair=g.material('hair', rough=.5, double=True, alpha='MASK'), cloth=g.material('cloth', rough=.9))
    tot = 0; info = {}
    for n, l in parts.items():
        pr = []
        byM = {}
        for p, m in l: byM.setdefault(m, []).append(p)
        for m, ps in byM.items():
            o = np.cumsum([0] + [len(p['pos']) for p in ps]); cat = lambda k: np.concatenate([p[k] for p in ps]); i, w = skin4(cat('W')); q = dict(pos=cat('pos'), nrm=cat('nrm'), uv=cat('uv'), col=cat('col'), joints=i, weights=w, tri=np.concatenate([p['tri'] + k for p, k in zip(ps, o)]), mat=mats[m]); tot += len(q['tri']) if not n.startswith('Hair_') or n.endswith(str(c['hair'][0])) else 0; info[n] = len(q['tri'])
            if ps[0].get('morphs'): q['morphs'] = [(np.concatenate([p['morphs'][k][0] for p in ps]), np.concatenate([p['morphs'][k][1] for p in ps])) for k in range(len(MORPH))]
            pr.append(q)
        g.node(n, root, mesh=g.mesh(n, pr, MORPH if pr[0].get('morphs') else None), skin=sk)
    os.makedirs(OUT, exist_ok=True); g.save(f'{OUT}/{name}.glb'); f = G.head_frame(b)
    skc = {k: c[k] for k in ('tone', 'age', 'brow', 'beard', 'lip', 'haircol') if k in c}; img = paint.skin(f'{OUT}/{name}_skin.png', male=c['gender'] == 'male' and not c.get('kid'), seed=sum(map(ord, name)), mole=sum(map(ord, name)) if c.get('kid') else 0, hair=not (hj and not pl), N=c.get('tex', 512), **skc)
    from PIL import Image, ImageDraw
    im = Image.open(f'{OUT}/{name}_skin.png'); N = im.size[0]; ImageDraw.Draw(im).rectangle([int(.97 * N), int(.97 * N), N, N], fill=(226, 218, 204)); im.save(f'{OUT}/{name}_skin.png')
    print(f'{name}: {tot} tri {info} tinggi {f["top"]:.2f} m  {time.time() - t0:.1f}s', flush=True); return dict(h=round(float(f['top']), 3), eye=round(float(f['eye'][1]), 3), hips=round(float(b.j['hips'][1]), 4), outfit=c['outfit'], haircol=c.get('haircol', (26, 21, 20)), tri=int(tot))

def tex(k):
    if k == 'dasar': paint.hair(f'{OUT}/hair.png'); paint.eye(f'{OUT}/eye.png'); paint.cloth_normal(f'{OUT}/cloth_n.png'); paint.skin_normal(f'{OUT}/skin_n.png')
    else: paint.outfit(f'{OUT}/out_{k}.png', **cast.OUT[k], N=1024)

if __name__ == '__main__':
    from multiprocessing import get_context
    os.makedirs(OUT, exist_ok=True); names = [a for a in sys.argv[1:] if a in cast.CAST] or ([] if 'tex' in sys.argv else list(cast.CAST))
    paint.maps(1024) if any(cast.CAST[n].get('tex', 512) == 1024 for n in names) else None; paint.maps(512) if names else None
    with get_context('fork').Pool(4) as p:
        if 'tex' in sys.argv or len(sys.argv) == 1: p.map(tex, ['dasar'] + list(cast.OUT), chunksize=1)
        r = p.map(make, names, chunksize=1)
    mf = f'{OUT}/meta.json'; meta = json.load(open(mf)) if os.path.exists(mf) else {}; meta.update(dict(zip(names, r))); json.dump(meta, open(mf, 'w'), indent=0)
