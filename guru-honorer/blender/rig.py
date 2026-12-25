"""Kerangka 44 tulang milik game ini. Rotasi rest semua tulang = identitas, jadi satu pustaka animasi berlaku
untuk semua tubuh (guru, murid, warga) tanpa retarget."""
import re
import numpy as np
import mh

SIDE = ('L', 'R')
# nama, induk, sendi MakeHuman (kepala tulang)
BONES = [('hips', None, 'root'), ('spine', 'hips', 'spine05'), ('chest', 'spine', 'spine03'),
         ('neck', 'chest', 'neck01'), ('head', 'neck', 'neck03'), ('eye.L', 'head', 'eye.L'), ('eye.R', 'head', 'eye.R')]
for s in SIDE:
    BONES += [(f'shoulder.{s}', 'chest', f'clavicle.{s}'), (f'upperarm.{s}', f'shoulder.{s}', f'upperarm01.{s}'),
              (f'forearm.{s}', f'upperarm.{s}', f'lowerarm01.{s}'), (f'hand.{s}', f'forearm.{s}', f'wrist.{s}'),
              (f'thumb1.{s}', f'hand.{s}', f'finger1-1.{s}'), (f'thumb2.{s}', f'thumb1.{s}', f'finger1-3.{s}'),
              (f'index1.{s}', f'hand.{s}', f'finger2-1.{s}'), (f'index2.{s}', f'index1.{s}', f'finger2-2.{s}'),
              (f'fingers1.{s}', f'hand.{s}', f'finger4-1.{s}'), (f'fingers2.{s}', f'fingers1.{s}', f'finger4-2.{s}'),
              (f'thigh.{s}', 'hips', f'upperleg01.{s}'), (f'shin.{s}', f'thigh.{s}', f'lowerleg01.{s}'),
              (f'foot.{s}', f'shin.{s}', f'foot.{s}'), (f'toe.{s}', f'foot.{s}', f'toe1-1.{s}')]
# tulang puntir: pangkal lengan atas tidak ikut berpuntir, ujung lengan bawah ikut sebagian (lengan baju tidak terpelintir)
for s in SIDE: BONES += [(f'lengan.{s}', f'upperarm.{s}', f'upperarm01.{s}'), (f'pergelangan.{s}', f'forearm.{s}', f'lowerarm02.{s}')]
NAMES = [b[0] for b in BONES]
IDX = {n: i for i, n in enumerate(NAMES)}
PARENT = [IDX[b[1]] if b[1] else -1 for b in BONES]

def _map(b):
    m = re.match(r'(.+?)(\.[LR])?$', b); n, s = m.group(1), m.group(2) or ''
    if n in ('root', 'pelvis'): return 'hips'
    if n in ('spine05', 'spine04'): return 'spine'
    if n in ('spine03', 'spine02', 'spine01', 'breast'): return 'chest'
    if n in ('neck01', 'neck02'): return 'neck'
    if n == 'eye': return 'eye' + s
    if n in ('clavicle', 'shoulder01'): return 'shoulder' + s
    if n == 'upperarm01': return 'lengan' + s
    if n == 'lowerarm02': return 'pergelangan' + s
    if n.startswith('upperarm'): return 'upperarm' + s
    if n.startswith('lowerarm'): return 'forearm' + s
    if n == 'wrist' or n.startswith('metacarpal'): return 'hand' + s
    if n in ('finger1-1', 'finger1-2'): return 'thumb1' + s
    if n == 'finger1-3': return 'thumb2' + s
    if n == 'finger2-1': return 'index1' + s
    if n.startswith('finger2'): return 'index2' + s
    if re.match(r'finger[345]-1', n): return 'fingers1' + s
    if n.startswith('finger'): return 'fingers2' + s
    if n.startswith('upperleg'): return 'thigh' + s
    if n.startswith('lowerleg'): return 'shin' + s
    if n == 'foot': return 'foot' + s
    if n.startswith('toe'): return 'toe' + s
    return 'head'

_W = None
def weights():
    """Matriks bobot (19158, jumlah tulang) pada kerangka game."""
    global _W
    if _W is None:
        _, w = mh.skeleton()
        W = np.zeros((len(mh.base()[0]), len(BONES)), np.float32)
        for b, lst in w.items():
            j = IDX[_map(b)]
            a = np.array(lst); W[a[:, 0].astype(int), j] += a[:, 1]
        W /= np.maximum(W.sum(1, keepdims=True), 1e-6)
        _W = W
    return _W

def joints(v):
    s, _ = mh.skeleton()
    return np.array([v[s['joints'][s['bones'][b[2]]['head']]].mean(0) for b in BONES])
