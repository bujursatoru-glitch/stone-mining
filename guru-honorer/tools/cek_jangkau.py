"""Uji keterjangkauan: petak 10 cm, kapsul r .27, dari gerbang ke semua titik interaksi & tempat NPC."""
import json, math, os, sys
from collections import deque
import numpy as np
D = os.path.dirname(os.path.abspath(__file__)) + '/../data/'; w = json.load(open(D + 'world.json')); npc = json.load(open(D + 'npc.json')); G = .1; X0, Z0, X1, Z1 = -175, -55, 95, 45; nx, nz = int((X1 - X0) / G), int((Z1 - Z0) / G); B = np.zeros((nx, nz), bool)
for c in w['col']:
    top = c[1] + c[4] / 2; bot = c[1] - c[4] / 2
    base = .3 if (abs(c[0]) < 40 and c[2] < 10) else .55 if c[0] < -100 else .1
    if top < base + .38 or bot > base + 1.6: continue
    a = math.radians(c[6]); R = math.hypot(c[3], c[5]) / 2 + .4; i0, i1 = max(0, int((c[0] - R - X0) / G)), min(nx, int((c[0] + R - X0) / G) + 2); j0, j1 = max(0, int((c[2] - R - Z0) / G)), min(nz, int((c[2] + R - Z0) / G) + 2)
    if i0 >= i1 or j0 >= j1: continue
    gx, gz = np.meshgrid(X0 + np.arange(i0, i1) * G - c[0], Z0 + np.arange(j0, j1) * G - c[2], indexing='ij'); lx = gx * math.cos(a) - gz * math.sin(a); lz = gx * math.sin(a) + gz * math.cos(a)
    B[i0:i1, j0:j1] |= np.hypot(np.maximum(abs(lx) - c[3] / 2, 0), np.maximum(abs(lz) - c[5] / 2, 0)) < .27
S = np.full((nx, nz), -1, int); g = w['nodes']['gate']; q = deque([(int((g[0] - X0) / G), int((g[2] - Z0) / G))]); S[q[0]] = 0
while q:
    i, j = q.popleft()
    for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        u, v = i + a, j + b
        if 0 <= u < nx and 0 <= v < nz and S[u, v] < 0 and not B[u, v]: S[u, v] = S[i, j] + 1; q.append((u, v))
T = {k: w['nodes'][k] for k in ('teach', 'k_in', 'jetty', 'ms')}; T.update({k: w['marks'][k] for k in ('kantin.counter', 'warung.counter', 'perpus.room_PERPUS')})
for p in w['props']:
    if p.get('tag') in ('meja_kerja', 'ranjang', 'kompor', 'meja0', 'meja_ikan', 'meja_kepsek'): T[p['tag']] = p['p']
for n, J in npc['jadwal'].items():
    for s in J:
        if s[1].startswith('@'): T[f'{n}@{s[0]}'] = [float(x) for x in s[1][1:].split(',')]
bad = 0
for k, p in T.items():
    r = 1.6 if '@' in k else 1.5; R = int(r / G); i, j = int((p[0] - X0) / G), int((p[2] - Z0) / G); ok = any(0 <= i + a < nx and 0 <= j + b < nz and S[i + a, j + b] >= 0 and math.hypot(a, b) * G < r for a in range(-R, R + 1) for b in range(-R, R + 1))
    if not ok: bad += 1; print('TIDAK TERJANGKAU', k, p)
print(len(T), 'titik,', bad, 'tidak terjangkau')
if len(sys.argv) > 1:
    x0, z0, x1, z1 = map(float, sys.argv[1:5])
    for z in np.arange(z0, z1, .2): print('%7.1f ' % z + ''.join('#' if B[int((x - X0) / G), int((z - Z0) / G)] else ('.' if S[int((x - X0) / G), int((z - Z0) / G)] >= 0 else '?') for x in np.arange(x0, x1, .2)))
