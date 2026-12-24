"""Penulis GLB kecil: mesh ber-skin, morph target, animasi. Sengaja ditulis sendiri supaya rotasi rest tetap identitas."""
import json, struct
import numpy as np

class GLB:
    def __init__(s):
        s.j = dict(asset=dict(version='2.0', generator='guru-honorer blender pipeline'), scene=0, scenes=[dict(nodes=[])],
                   nodes=[], meshes=[], accessors=[], bufferViews=[], materials=[], buffers=[])
        s.b = bytearray()
    def acc(s, a, typ, target=None, minmax=False, norm=False):
        a = np.ascontiguousarray(a)
        ct = {np.dtype('float32'): 5126, np.dtype('uint32'): 5125, np.dtype('uint16'): 5123, np.dtype('uint8'): 5121}[a.dtype]
        while len(s.b) % 4: s.b.append(0)
        bv = dict(buffer=0, byteOffset=len(s.b), byteLength=a.nbytes)
        if target: bv['target'] = target
        s.b += a.tobytes(); s.j['bufferViews'].append(bv)
        d = dict(bufferView=len(s.j['bufferViews']) - 1, componentType=ct, count=len(a), type=typ)
        if norm: d['normalized'] = True
        if minmax: d['min'] = np.atleast_1d(a.min(0)).tolist(); d['max'] = np.atleast_1d(a.max(0)).tolist()
        s.j['accessors'].append(d); return len(s.j['accessors']) - 1
    def material(s, name, color=(1, 1, 1, 1), rough=.8, metal=0., double=False, alpha=None):
        for i, m in enumerate(s.j['materials']):
            if m['name'] == name: return i
        m = dict(name=name, pbrMetallicRoughness=dict(baseColorFactor=list(color), roughnessFactor=rough, metallicFactor=metal))
        if double: m['doubleSided'] = True
        if alpha: m['alphaMode'] = alpha
        s.j['materials'].append(m); return len(s.j['materials']) - 1
    def node(s, name, parent=None, **k):
        s.j['nodes'].append(dict(name=name, **k)); i = len(s.j['nodes']) - 1
        if parent is None: s.j['scenes'][0]['nodes'].append(i)
        else: s.j['nodes'][parent].setdefault('children', []).append(i)
        return i
    def mesh(s, name, prims, morph_names=None):
        """prims: list dict(pos, nrm, uv, uv2, col, joints, weights, tri, mat, morphs=[(dpos, dnrm)])"""
        out = []
        for p in prims:
            f = lambda a: np.asarray(a, np.float32)
            at = dict(POSITION=s.acc(f(p['pos']), 'VEC3', 34962, True), NORMAL=s.acc(f(p['nrm']), 'VEC3', 34962))
            if p.get('uv') is not None: at['TEXCOORD_0'] = s.acc(f(p['uv']), 'VEC2', 34962)
            if p.get('uv2') is not None: at['TEXCOORD_1'] = s.acc(f(p['uv2']), 'VEC2', 34962)
            if p.get('col') is not None:
                c = np.asarray(p['col']); c = np.c_[c, np.ones(len(c))] if c.shape[1] == 3 else c
                at['COLOR_0'] = s.acc((np.clip(c, 0, 1) * 255 + .5).astype(np.uint8), 'VEC4', 34962, norm=True)
            if p.get('joints') is not None:
                at['JOINTS_0'] = s.acc(np.asarray(p['joints'], np.uint8), 'VEC4', 34962)
                at['WEIGHTS_0'] = s.acc(f(p['weights']), 'VEC4', 34962)
            tri = np.asarray(p['tri']).reshape(-1)
            tri = tri.astype(np.uint16 if len(p['pos']) < 65535 else np.uint32)
            pr = dict(attributes=at, indices=s.acc(tri, 'SCALAR', 34963), material=p['mat'])
            if p.get('morphs'):
                pr['targets'] = [dict(POSITION=s.acc(f(a), 'VEC3', None, True), NORMAL=s.acc(f(b), 'VEC3')) for a, b in p['morphs']]
            out.append(pr)
        m = dict(name=name, primitives=out)
        if morph_names: m['extras'] = dict(targetNames=morph_names); m['weights'] = [0.] * len(morph_names)
        s.j['meshes'].append(m); return len(s.j['meshes']) - 1
    def skeleton(s, bones, pos, parent):
        base = {}
        for i, (n, p, _) in enumerate(bones):
            pi = [b[0] for b in bones].index(p) if p else None
            t = pos[i] - (pos[pi] if p else 0)
            base[i] = s.node(n, parent if pi is None else base[pi], translation=[float(x) for x in t])
        ibm = np.tile(np.eye(4, dtype=np.float32), (len(bones), 1, 1)); ibm[:, 3, :3] = -pos  # column-major
        s.j.setdefault('skins', []).append(dict(joints=[base[i] for i in range(len(bones))], skeleton=base[0],
                                                inverseBindMatrices=s.acc(ibm.reshape(-1, 16).astype(np.float32), 'MAT4')))
        return base, len(s.j['skins']) - 1
    def animation(s, name, times, rot, hips=None, nodes=None, hips_node=None):
        """rot: {node: (T,4) xyzw}"""
        ta = s.acc(np.asarray(times, np.float32), 'SCALAR', None, True); sm, ch = [], []
        for n, q in rot.items():
            sm.append(dict(input=ta, output=s.acc(np.asarray(q, np.float32), 'VEC4'), interpolation='LINEAR'))
            ch.append(dict(sampler=len(sm) - 1, target=dict(node=n, path='rotation')))
        if hips is not None:
            sm.append(dict(input=ta, output=s.acc(np.asarray(hips, np.float32), 'VEC3'), interpolation='LINEAR'))
            ch.append(dict(sampler=len(sm) - 1, target=dict(node=hips_node, path='translation')))
        s.j.setdefault('animations', []).append(dict(name=name, samplers=sm, channels=ch))
    def save(s, path):
        while len(s.b) % 4: s.b.append(0)
        s.j['buffers'] = [dict(byteLength=len(s.b))]
        if not s.j['materials']: del s.j['materials']
        if not s.j['meshes']: del s.j['meshes']
        js = json.dumps(s.j, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
        with open(path, 'wb') as f:
            f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(s.b)))
            f.write(struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(s.b), 0x004E4942) + s.b)
