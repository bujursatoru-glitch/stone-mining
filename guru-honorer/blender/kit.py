"""Kit pemodelan hard-surface: kotak, pipa, atap, kipas daun. UV dalam meter dunia, kotak tabrakan, bake GI langit (Cycles)."""
import json, os, sys, math
import numpy as np
import bpy
from glb import GLB
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), '../assets/env'))
# ukuran ubin tekstur (meter per ulangan)
TS = dict(plaster=3.0, dado=3.0, ulin=1.1, papan=1.0, zinc=1.6, tile=1.6, concrete=3.0, lacquer=.9, fabric=.5, board=2.0, bark=1.0, metal=1.0, paint=1.0)
V = lambda *a: np.array(a, float)
def rot(ax, deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a); return {'x': np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), 'y': np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]), 'z': np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[ax]

class K:
    def __init__(s): s.f = []; s.col = []; s.mark = {}; s.M = np.eye(3); s.T = np.zeros(3); s.stack = []; s.tint = (1, 1, 1)
    def push(s, t=(0, 0, 0), ry=0, rx=0, rz=0, sc=1.): s.stack.append((s.M, s.T)); s.T = s.M @ V(*t) + s.T; s.M = s.M @ rot('y', ry) @ rot('x', rx) @ rot('z', rz) * sc; return s
    def pop(s): s.M, s.T = s.stack.pop()
    def poly(s, mat, pts, uv=None, nrm=None, smooth=None):
        p = np.array(pts, float); w = p @ s.M.T + s.T; n = np.cross(p[1] - p[0], p[-1] - p[0]) if len(p) > 3 else np.cross(p[1] - p[0], p[2] - p[0]); n = n / (np.linalg.norm(n) + 1e-12)
        if uv is None:
            t = TS.get(mat.split(':')[0], 1.); a = np.abs(n); uv = {0: p[:, [2, 1]], 1: p[:, [0, 2]], 2: p[:, [0, 1]]}[int(a.argmax())] / t; uv = uv * [1, -1]
        N = np.repeat((s.M @ n)[None], len(p), 0) if smooth is None else np.array(smooth, float) @ s.M.T; N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-12
        s.f.append((mat, w, np.array(uv, float), N, s.tint))
    def box(s, mat, a, b, c=False, skip='', uvrot=False, uvs=None):
        x0, y0, z0 = np.minimum(a, b); x1, y1, z1 = np.maximum(a, b); F = dict(e=[(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)], w=[(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], t=[(x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)], b=[(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], s=[(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], n=[(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)])
        for k, q in F.items():
            if k in skip: continue
            uv = None
            if uvrot:
                q2 = np.array(q); t = TS.get(mat.split(':')[0], 1.); L = [x1 - x0, y1 - y0, z1 - z0]; long = int(np.argmax(L)); oth = [i for i in range(3) if i != long and np.ptp(q2[:, i]) > 1e-9] or [(long + 1) % 3]; uv = np.stack([q2[:, oth[0]] / t, q2[:, long] / t], 1) if np.ptp(q2[:, long]) > 1e-9 else None
            s.poly(mat, q, uv if uvs is None else uvs)
        if c: s.collide(a, b)
    def collide(s, a, b):
        a, b = np.minimum(a, b), np.maximum(a, b); yaw = math.degrees(math.atan2(s.M[0, 2], s.M[2, 2])); sc = np.linalg.norm(s.M[:, 1]); cen = s.M @ ((np.array(a) + b) / 2) + s.T; s.col.append([round(float(x), 3) for x in [*cen, *((np.array(b) - a) * sc), yaw]])
    def cyl(s, mat, p0, p1, r0, r1=None, n=10, cap=True, uvt=None):
        p0, p1 = V(*p0), V(*p1); r1 = r0 if r1 is None else r1; d = p1 - p0; L = np.linalg.norm(d); d /= L; u = np.cross(d, [0, 0, 1] if abs(d[2]) < .9 else [1, 0, 0]); u /= np.linalg.norm(u); w = np.cross(d, u); a = np.linspace(0, 2 * np.pi, n + 1); t = uvt or TS.get(mat.split(':')[0], 1.); R = np.cos(a)[:, None] * u + np.sin(a)[:, None] * w; per = max(1, round(2 * np.pi * max(r0, r1) / t))
        for i in range(n):
            s.poly(mat, [p0 + R[i] * r0, p0 + R[i + 1] * r0, p1 + R[i + 1] * r1, p1 + R[i] * r1], [[i / n * per, 0], [(i + 1) / n * per, 0], [(i + 1) / n * per, L / t], [i / n * per, L / t]], smooth=[R[i], R[i + 1], R[i + 1], R[i]])
        if cap:
            for c, r, sg in ((p0, r0, -1), (p1, r1, 1)):
                if r > 1e-4:
                    for i in range(n): q = [c, c + R[i + 1] * r, c + R[i] * r] if sg > 0 else [c, c + R[i] * r, c + R[i + 1] * r]; s.poly(mat, q[::1] if np.dot(np.cross(q[1] - q[0], q[2] - q[0]), d * sg) > 0 else [q[0], q[2], q[1]])
    def tube(s, mat, pts, r, n=8, closed=False, rs=None):
        P = np.array(pts, float); m = len(P); T = np.gradient(P, axis=0) if not closed else np.roll(P, -1, 0) - np.roll(P, 1, 0); T /= np.linalg.norm(T, axis=1, keepdims=True); u = np.cross(T[0], [0, 0, 1] if abs(T[0][2]) < .9 else [1, 0, 0]); Rg = []; rs = [r] * m if rs is None else rs
        for i in range(m): u = u - T[i] * (u @ T[i]); u /= np.linalg.norm(u); w = np.cross(T[i], u); a = np.linspace(0, 2 * np.pi, n + 1); Rg.append(np.cos(a)[:, None] * u + np.sin(a)[:, None] * w)
        for i in range(m if closed else m - 1):
            k = (i + 1) % m
            for j in range(n): s.poly(mat, [P[i] + Rg[i][j] * rs[i], P[i] + Rg[i][j + 1] * rs[i], P[k] + Rg[k][j + 1] * rs[k], P[k] + Rg[k][j] * rs[k]], [[j / n, i * .1], [(j + 1) / n, i * .1], [(j + 1) / n, i * .1 + .1], [j / n, i * .1 + .1]], smooth=[Rg[i][j], Rg[i][j + 1], Rg[k][j + 1], Rg[k][j]])
    def loft(s, mat, rings, cap=True):
        """rings: (m,n,3) cincin tertutup -> permukaan halus (bodi motor, perahu)"""
        R = np.array(rings, float); m, n = R.shape[:2]; nx = np.roll(R, -1, 1); du = nx - np.roll(R, 1, 1); dv = np.gradient(R, axis=0); Nn = np.cross(du, dv); Nn /= np.linalg.norm(Nn, axis=2, keepdims=True) + 1e-9; c = R.mean(1, keepdims=True); sg = np.sign(((R - c) * Nn).sum(2).mean() + 1e-9); Nn *= sg
        for i in range(m - 1):
            for j in range(n):
                k = (j + 1) % n; q = [R[i, j], R[i, k], R[i + 1, k], R[i + 1, j]]; sm = [Nn[i, j], Nn[i, k], Nn[i + 1, k], Nn[i + 1, j]]; uv = [[j / n, i / m], [(j + 1) / n, i / m], [(j + 1) / n, (i + 1) / m], [j / n, (i + 1) / m]]
                if sg < 0: q, sm, uv = q[::-1], sm[::-1], uv[::-1]
                s.poly(mat, q, uv, smooth=sm)
        if cap:
            for r in (R[0], R[-1]):
                cc = r.mean(0); o = cc - R.mean((0, 1))
                for j in range(n): a, b = r[j], r[(j + 1) % n]; s.poly(mat, [cc, a, b] if np.dot(np.cross(a - cc, b - cc), o) > 0 else [cc, b, a])
    def sign(s, rect, c, w, h, ry=0, th=.02, frame=None):
        """papan dari atlas signs: rect piksel (x0,y0,x1,y1) pada 1024"""
        s.push(c, ry); x, y = w / 2, h / 2; r = np.array(rect) / 1024.; s.poly('signs', [(-x, -y, th), (x, -y, th), (x, y, th), (-x, y, th)], [[r[0], r[3]], [r[2], r[3]], [r[2], r[1]], [r[0], r[1]]]); s.box(frame or 'papan', (-x, -y, 0), (x, y, th * .98), skip='s'); s.pop()
    def card(s, cell, pts, nrm=None):
        r = np.array(cell); s.poly('leaves', pts, [[r[0], r[3]], [r[2], r[3]], [r[2], r[1]], [r[0], r[1]]], smooth=None if nrm is None else [nrm] * 4 if np.ndim(nrm) == 1 else nrm)
    # ---------- ekspor ----------
    def export(s, name, bake=0, samples=48, ground=True, ao=True, keep_uv2=False, blend=False):
        mats = sorted({f[0] for f in s.f}); g = GLB(); root = g.node(name); vp, vt, tris, ti = [], [], [], []
        o = 0; polys = []; 
        for mat, w, uv, N, tint in s.f: polys.append(list(range(o, o + len(w)))); vp.append(w); o += len(w)
        P = np.concatenate(vp); uv2 = None; ccol = None
        if bake: uv2, img = bake_gi(name, P, polys, s.f, bake, samples, ground); 
        elif ao: ccol = vertex_ao(P, polys, np.concatenate([f[3] for f in s.f]), ground)
        prims = []; o = 0; idx = {m: [] for m in mats}
        for i, f in enumerate(s.f): idx[f[0]].append((i, o)); o += len(f[1])
        for m in mats:
            p, n, u, u2, c, t = [], [], [], [], [], []; k = 0
            for i, off in idx[m]:
                _, w, uv, N, tint = s.f[i]; L = len(w); p.append(w); n.append(N); u.append(uv); c.append(np.repeat(np.array(tint, float)[None], L, 0) * (ccol[off:off + L, None] if ccol is not None else 1.)); t += [[k, k + a, k + a + 1] for a in range(1, L - 1)]; k += L
                if uv2 is not None: u2.append(uv2[off:off + L])
            t = np.array(t); prims.append(dict(pos=np.concatenate(p), nrm=np.concatenate(n), uv=np.concatenate(u), uv2=np.concatenate(u2) if u2 else None, col=np.concatenate(c), tri=t, mat=g.material(m)))
            prims[-1] = weld(prims[-1])
        g.node(name + '_mesh', root, mesh=g.mesh(name, prims)); g.save(f'{OUT}/{name}.glb'); nt = sum(len(p['tri']) for p in prims)
        return dict(col=s.col, mark={k: [round(float(x), 3) for x in v] for k, v in s.mark.items()}, tri=nt, bake=bool(bake), min=P.min(0).round(2).tolist(), max=P.max(0).round(2).tolist())
    def at(s, name, p): s.mark[name] = s.M @ V(*p) + s.T

def weld(p):
    cols = [p['pos'].round(4), p['nrm'].round(2), p['uv'].round(4), p['col'].round(3)] + ([p['uv2'].round(5)] if p['uv2'] is not None else []); k = np.concatenate(cols, 1); _, i, inv = np.unique(k, axis=0, return_index=True, return_inverse=True); q = dict(p)
    for n in ('pos', 'nrm', 'uv', 'col', 'uv2'): q[n] = p[n][i] if p[n] is not None else None
    q['tri'] = inv.reshape(-1)[p['tri']]; return q

def vertex_ao(P, polys, N, ground, rays=24, dist=1.2):
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    r = np.random.default_rng(1); D = r.normal(size=(rays, 3)); D /= np.linalg.norm(D, axis=1, keepdims=True); vs = P.tolist(); ps = [list(p) for p in polys]
    if ground: b = len(vs); y = P[:, 1].min() - .002; vs += [[-20, y, -20], [20, y, -20], [20, y, 20], [-20, y, 20]]; ps.append([b, b + 1, b + 2, b + 3])
    bv = BVHTree.FromPolygons(vs, ps); out = np.zeros(len(P)); cache = {}
    cen = np.zeros_like(P)
    for p in polys: cen[p] = P[p].mean(0)
    for i, (x, n) in enumerate(zip(P, N)):
        x2 = x + (cen[i] - x) * .06 + n * .006; key = (tuple(x2.round(3)), tuple(n.round(1)))
        if key not in cache:
            s = 0
            for d in D: d = d if d @ n > 0 else -d; h = bv.ray_cast(Vector(x2), Vector(d + n * .3), dist); s += 1 if h[0] is None else min(1, h[3] / dist) * .7
            cache[key] = s / rays
        out[i] = cache[key]
    return .32 + .68 * np.clip(out, 0, 1)

def dedup(Q, polys):
    """gabungkan titik berimpit; muka kembar (dua sisi) memakai satu petak lightmap"""
    _, first, ids = np.unique(Q.round(4), axis=0, return_index=True, return_inverse=True); ids = ids.reshape(-1); keep, twin, seen = [], [], {}
    for i, q in enumerate(polys):
        k = frozenset(ids[q].tolist())
        if len(k) < len(q): twin.append(-1); continue
        if k not in seen: seen[k] = i; keep.append(i)
        twin.append(seen[k])
    return ids, Q[first], keep, twin

ALB = dict(plaster=.72, dado=.45, ulin=.25, papan=.42, zinc=.42, tile=.66, concrete=.5, lacquer=.32, board=.08, signs=.6, glass=.5, metal=.4, paint=.6, fabric=.5)
def halus(a):
    """hapus derau bake: bilateral pada lightmap agar batas petak dan bayangan tetap tajam"""
    a = np.minimum(a, 1.2); med = np.median(np.stack([np.roll(a, (i, j), (0, 1)) for i in (-1, 0, 1) for j in (-1, 0, 1)]), 0); out = np.zeros_like(a); wt = np.zeros_like(a); r = 3
    for i in range(-r, r + 1):
        for j in range(-r, r + 1): b = np.roll(med, (i, j), (0, 1)); w = np.exp(-(i * i + j * j) / 6. - ((b - med) / (.035 + .16 * med)) ** 2); out += b * w; wt += w
    return out / wt

def bake_gi(name, P, polys, F, res, samples, ground):
    """radiansi langit (termasuk pantulan antar-permukaan) pada UV2: GI murah untuk semua jam"""
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; Q = P[:, [0, 2, 1]] * [1, -1, 1]; me = bpy.data.meshes.new(name); ids, UQ, keep, twin = dedup(Q, polys); fp = [ids[polys[i]].tolist() for i in keep]; me.from_pydata(UQ.tolist(), [], fp); me.uv_layers.new(name='UV2'); ob = bpy.data.objects.new(name, me); sc.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    mats = sorted({f[0] for f in F}); img = bpy.data.images.new('b', res, res, float_buffer=True)
    for m in mats:
        mt = bpy.data.materials.new(m); mt.use_nodes = True; nt = mt.node_tree; b = nt.nodes['Principled BSDF']; a = ALB.get(m.split(':')[0], .5); b.inputs['Base Color'].default_value = (a, a, a, 1); b.inputs['Roughness'].default_value = 1
        if m.startswith('glass'): nt.nodes.remove(b); tr = nt.nodes.new('ShaderNodeBsdfTransparent'); nt.links.new(tr.outputs[0], nt.nodes['Material Output'].inputs[0])
        t = nt.nodes.new('ShaderNodeTexImage'); t.image = img; nt.nodes.active = t; me.materials.append(mt)
    mi = {m: i for i, m in enumerate(mats)}; me.polygons.foreach_set('material_index', [mi[F[i][0]] for i in keep]); me.update()
    if len(me.polygons) != len(keep): raise RuntimeError(f'{name}: poligon berubah {len(keep)} -> {len(me.polygons)}')
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=3. / res, margin_method='FRACTION'); bpy.ops.object.mode_set(mode='OBJECT')
    if ground: bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, P[:, 1].min() - .01)); gp = bpy.context.object; gm = bpy.data.materials.new('g'); gm.use_nodes = True; gm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.22, .2, .13, 1); gp.data.materials.append(gm); bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active = ob
    w = bpy.data.worlds.new('w'); w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (1, 1, 1, 1); sc.world = w; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = samples; sc.cycles.max_bounces = 5; sc.cycles.diffuse_bounces = 5; sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('BT', 4)); sc.render.bake.margin = 6; sc.render.bake.use_pass_direct = True; sc.render.bake.use_pass_indirect = True; sc.render.bake.use_pass_color = False
    bpy.ops.object.bake(type='DIFFUSE', pass_filter={'DIRECT', 'INDIRECT'}); a = np.array(img.pixels[:], np.float32).reshape(res, res, 4)[::-1, :, 0]
    a = halus(a); a = np.clip(a, 0, 1) ** .62  # angkat interior gelap
    from PIL import Image
    Image.fromarray((a * 255).astype(np.uint8)).save(f'{OUT}/{name}_gi.png', optimize=True)
    uv = np.zeros(len(me.loops) * 2, np.float32); me.uv_layers['UV2'].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2); uv[:, 1] = 1 - uv[:, 1]; out = np.zeros((len(P), 2)); 
    luv = {}
    for p, i in zip(me.polygons, keep): luv[i] = {me.loops[l].vertex_index: uv[l] for l in p.loop_indices}
    for i, q in enumerate(polys):
        d = luv.get(twin[i])
        if d:
            for v in q: out[v] = d.get(ids[v], next(iter(d.values())))
    return out, a
