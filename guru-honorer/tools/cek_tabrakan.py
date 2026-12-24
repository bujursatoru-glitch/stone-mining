"""Cari kotak tabrakan yang menghalangi pintu/jalur navigasi (kapsul r=.26)."""
import json, math, os
D = os.path.dirname(os.path.abspath(__file__)) + '/../data/'; w = json.load(open(D + 'world.json')); N = w['nodes']; bad = {}
def hit(p):
    for i, c in enumerate(w['col']):
        a = math.radians(c[6]); dx, dz = p[0] - c[0], p[2] - c[2]; lx = dx * math.cos(a) - dz * math.sin(a); lz = dx * math.sin(a) + dz * math.cos(a)
        if c[1] + c[4] / 2 < p[1] + .38 or c[1] - c[4] / 2 > p[1] + 1.6: continue
        ex = max(abs(lx) - c[3] / 2, 0); ez = max(abs(lz) - c[5] / 2, 0)
        if math.hypot(ex, ez) < .24: yield i, c
for a, b in w['edges']:
    A, B = N[a], N[b]; L = math.dist(A, B); n = max(2, int(L / .1))
    for k in range(n + 1):
        p = [A[j] + (B[j] - A[j]) * k / n for j in range(3)]
        for i, c in hit(p): bad.setdefault(i, [c, set()])[1].add(f'{a}-{b}')
for i, (c, e) in bad.items(): print(i, [round(x, 2) for x in c], sorted(e)[:5])
print(len(w['edges']), 'ruas,', len(bad), 'penghalang')
