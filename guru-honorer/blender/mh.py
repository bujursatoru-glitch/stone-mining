"""Pemuat data anatomi dasar MakeHuman (CC0). Hanya mesh dasar, target morph, dan bobot tulang yang dipakai.
Satuan keluaran: meter, sumbu Y ke atas, wajah menghadap +Z (sama dengan glTF)."""
import os, json, functools
import numpy as np

DATA = os.environ.get('MH_DATA', '/home/user/makehumancommunity/makehuman/makehuman/data')

@functools.lru_cache(None)
def base():
    v, vt, faces, groups, g = [], [], [], [], None
    for line in open(DATA + '/3dobjs/base.obj'):
        p = line.split()
        if not p: continue
        if p[0] == 'v': v.append([float(x) for x in p[1:4]])
        elif p[0] == 'vt': vt.append([float(x) for x in p[1:3]])
        elif p[0] == 'g': g = p[1]
        elif p[0] == 'f':
            c = [q.split('/') for q in p[1:]]
            faces.append(([int(q[0]) - 1 for q in c], [int(q[1]) - 1 for q in c])); groups.append(g)
    return np.array(v) , np.array(vt), faces, groups

@functools.lru_cache(None)
def target(name):
    idx, d = [], []
    for line in open(f'{DATA}/targets/{name}.target'):
        if line[0] == '#' or not line.strip(): continue
        p = line.split(); idx.append(int(p[0])); d.append([float(x) for x in p[1:4]])
    return np.array(idx, int), np.array(d).reshape(-1, 3)

def apply(v, name, w):
    if abs(w) < 1e-6: return
    i, d = target(name)
    if len(i): v[i] += d * w

def macro(gender, young, old=0.0, muscle=0.5, weight=0.5, height=0.5, race='asian', proportion=0.5):
    """young: 0 = anak (11 th), 1 = dewasa muda (25 th). old: 0..1 menuju 90 th."""
    v = base()[0].copy()
    race = race if isinstance(race, dict) else {race: 1.}
    ages = {'child': 1 - young, 'young': young * (1 - old), 'old': young * old}
    def tri(x, lo, mid, hi):
        return {lo: max(0, 1 - 2 * x), mid: 1 - abs(2 * x - 1), hi: max(0, 2 * x - 1)}
    M = tri(muscle, 'minmuscle', 'averagemuscle', 'maxmuscle')
    W = tri(weight, 'minweight', 'averageweight', 'maxweight')
    H = tri(height, 'minheight', None, 'maxheight')
    P = tri(proportion, 'uncommonproportions', None, 'idealproportions')
    for a, wa in ages.items():
        if wa <= 0: continue
        for rc, wr in race.items(): apply(v, f'macrodetails/{rc}-{gender}-{a}', wa * wr)
        for m, wm in M.items():
            for w, ww in W.items():
                k = wa * wm * ww
                if k <= 0: continue
                apply(v, f'macrodetails/universal-{gender}-{a}-{m}-{w}', k)
                for h, wh in H.items():
                    if h and wh > 0: apply(v, f'macrodetails/height/{gender}-{a}-{m}-{w}-{h}', k * wh)
                for q, wq in P.items():
                    if q and wq > 0:
                        try: apply(v, f'macrodetails/proportions/{gender}-{a}-{m}-{w}-{q}', k * wq)
                        except FileNotFoundError: pass
    return v

@functools.lru_cache(None)
def skeleton():
    s = json.load(open(DATA + '/rigs/default.mhskel'))
    w = json.load(open(DATA + '/rigs/default_weights.mhw'))['weights']
    return s, w

def joint(v, name):
    return v[skeleton()[0]['joints'][name]].mean(0)
