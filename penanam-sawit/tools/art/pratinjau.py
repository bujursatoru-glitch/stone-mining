"""Potret sepotong peta tanpa menjalankan permainan. python3 pratinjau.py <game/art> <map.json> <keluaran.png> x0,y0,x1,y1 [skala]"""
import json, math, sys
import numpy as np
from PIL import Image

T, N = 32, 512
art, mp, out, win = sys.argv[1:5]; sk = float(sys.argv[5]) if len(sys.argv) > 5 else .5
m = json.load(open(mp)); AT = json.load(open(art + '/atlas.json')); REC = AT['rec']; A = [Image.open(f'{art}/{l}.png').convert('RGBA') for l in AT['lembar']]; a, b, c, d = [int(float(v) * T) for v in win.split(',')]
W, H = c - a, d - b; o = np.zeros((H, W, 4), np.uint8); px, py = m['x0'] * T, m['y0'] * T
for i in range((a - px) // N, (c - px - 1) // N + 1):
    for j in range((b - py) // N, (d - py - 1) // N + 1):
        t = np.array(Image.open(f'{art}/bumi/{i}_{j}.png').convert('RGBA')); x, y = px + i * N - a, py + j * N - b; u, v = max(0, x), max(0, y); r, s = min(W, x + N), min(H, y + N); o[v:s, u:r] = t[v - y:s - y, u - x:r - x]
wa = o[..., 3] < 195; o[wa, :3] = (o[wa, :3] * .45 + np.array([79, 127, 120]) * .55).astype(np.uint8); o[..., 3] = 255; O = Image.fromarray(o, 'RGBA')


def put(n, x, y):
    if n not in REC: print('tidak ada', n); return
    r = REC[n]; X, Y = int(x + r[5]) - a, int(y + r[6]) - b
    if X >= W or Y >= H or X + r[3] <= 0 or Y + r[4] <= 0: return
    im = A[r[0]].crop((r[1], r[2], r[1] + r[3], r[2] + r[4])); cx, cy = max(0, -X), max(0, -Y); O.alpha_composite(im.crop((cx, cy, im.width, im.height)), (X + cx, Y + cy))


nm = lambda n: n if n.startswith('sawit') else 'obj/' + n
for q in m['benda']:
    if q[3]: put(nm(q[0]), q[1], q[2])
J = m['jembatan']
for x in range(J['x0'], J['x1'] + 1):
    for y in range(J['y0'], J['y1'] + 1): put('obj/papan_jembatan', x * T, y * T)
for x, y in m['dermaga']: put('obj/papan_dermaga', x * T, y * T)
dl = [(q[2], nm(q[0]), q[1], q[2]) for q in m['benda'] if not q[3]] + [(q['y'], 'bgn/' + q['sprite'], q['x'], q['y']) for q in m['bangunan']]
for p in m['petak']:
    dl.append((p['papan'][1], 'bgn/papan_lot', *p['papan']))
    for i, (x, y) in enumerate(p['titik']): dl.append((y, f"sawit/{'produktif' if p['id'] != 'tua' else 'tua'}/normal/{i % 3}", x, y))
for l in m['lot']: dl.append((l['y'], 'bgn/' + l['id'], l['x'], l['y']))
for q in sorted(dl, key=lambda q: q[0]): put(q[1], q[2], q[3])
O = O.convert('RGB'); O.resize((round(W * sk), round(H * sk)), Image.LANCZOS if sk < 1 else 0).save(out); print(O.size, '->', out)
