"""Pohon sawit per tahap dan per mutasi, tandan buah, dan tunggul peremajaan."""
import math, random
from px import *

# Setiap mutasi: ramp pelepah, ramp buah, dan perubahan bentuk.
MUT = {
    'normal': (R['frond'], R['fruit']),
    'fresh': (ramp('12403a 17604a 23835a 41a767 78c97a b8ec9a'), ramp('1c3b1e 2f6a26 55a02f 8fce41 c9ee6c f2ffb0')),
    'golden': (ramp('4a3413 74531a a57a20 d3a52f f2cf55 fff0a0'), ramp('5a3208 94590c cf8a14 f6bd2c ffe26b fff8c8')),
    'mossy': (ramp('0c2a2c 124240 1c5f55 2f8270 58a88c a4d8b0'), ramp('1c2c22 34523a 5a7c4a 8fb06a c6d89a eef4cc')),
    'ember': (ramp('2a1214 4a1c1a 74301c a4522a d08a48 f4cc86'), ramp('3a0a08 7a1a0c c43a10 f47a1c ffc04a fff0a8')),
    'honey': (ramp('2e2408 54420e 806a1c ac9434 d4c05e f6eaa0'), ramp('5a2c06 9a5610 d08a1a f4b83a ffdc7a fff6cc')),
    'giant': (ramp('102a2e 143d38 1f5a43 32784a 55984f 86ba5e'), ramp('3a0f1c 74152a b3252f e24d38 ff8152 ffc08a')),
    'crystal': (ramp('1c3357 2b5280 4180a8 68b0cb a3dbe4 e4fbff'), ramp('2f4a86 4b7cc0 7ab6e6 b2e2f8 e0f8ff ffffff')),
    'electric': (ramp('1a1d44 2b2f73 3d49a8 5a74d6 86b4f5 d8f4ff'), ramp('5a4a00 a08400 e4c410 ffe93e fff89a ffffff')),
    'rainbow': (None, None),
    'celestial': (ramp('160f38 281a5c 432d88 6b4bb5 a07fdc e2ccff'), ramp('4a2a78 7c48b4 b57ce2 e6b8f8 ffe6ff ffffff')),
    'ancient': (ramp('1d211d 2e372c 48543c 6d7a50 9aa468 d6d79a'), ramp('2a1c12 57391c 8f6426 c99a3e f0d27a fff6cf')),
}
HUES = [ramp('5a1424 a02338 e2485a ff8a7c'), ramp('5e2f0c a85a14 f09030 ffc868'), ramp('5a4c08 a89412 ecd838 fff69a'),
        ramp('0f4a28 1d8244 48c266 a0f0a0'), ramp('123a66 1f6cae 48a8ea a8e2ff'), ramp('34185e 6a34a8 a868e4 e0bcff')]


def frond(cv, cx, cy, ang, L, droop, rp, base, rnd, sq=0.72, leaf=0.22, bend=0.0):
    """Satu pelepah menyirip. base = indeks terang dasar (0..3)."""
    n = max(6, int(L * 1.2))
    pts = []
    for i in range(n + 1):
        t = i / n
        a = ang + bend * t
        x = cx + math.cos(a) * L * (t - .10 * t * t)
        y = cy - math.sin(a) * L * t * sq - math.sin(t * math.pi * .8) * L * .10 + droop * t ** 2.4
        pts.append((x, y))
    # sisi bawah dulu (gelap), lalu sisi atas (terang)
    for side in (1, -1):
        for i in range(2, n + 1):
            t = i / n
            x, y = pts[i]
            x0, y0 = pts[i - 1]
            tx, ty = x - x0, y - y0
            m = math.hypot(tx, ty) or 1
            tx, ty = tx / m, ty / m
            nx, ny = -ty * side, tx * side
            if (nx * 0 + ny) > 0:
                lit = 0
            else:
                lit = 1
            ll = L * leaf * (math.sin(math.pi * min(1, t * .84 + .10)) ** .7) * (0.85 + 0.3 * rnd.random())
            if i % 2 == 1 and L > 20:
                ll *= .72
            dx, dy = nx * .58 + tx * .80, ny * .58 + ty * .80 + .22
            k = max(1, int(round(ll)))
            for q in range(k + 1):
                u = q / k
                sh = base + lit + (1 if i % 4 < 2 else 0) - (1 if u < .3 else 0)
                if not lit:
                    sh -= 1 if u > .5 else 0
                cv.px(x + dx * q, y + dy * q + u * u * ll * .30, rp[max(0, min(5, sh))])
    for i, (x, y) in enumerate(pts):
        cv.px(x, y, rp[min(5, base + (3 if i < n * .6 else 2))])


def trunk(cv, cx, top, bot, w, old=False, seed=1):
    rnd = random.Random(seed)
    rp = R['wood'] if not old else ramp('2e2a28 4a443d 676055 857d6c a59d87 c5bfa6')
    for y in range(top, bot + 1):
        t = (y - top) / max(1, bot - top)
        ww = w * (1 + .10 * math.sin(t * 9 + seed)) + (2.2 * max(0, t - .8) / .2)
        x0, x1 = int(round(cx - ww / 2)), int(round(cx + ww / 2))
        for x in range(x0, x1 + 1):
            u = (x - x0) / max(1, x1 - x0)
            s = 3.4 - abs(u - .34) * 4.6
            # pola pangkal pelepah bersilang
            g = (x - x0 + (y // 4) * 3 + (y % 4)) % 6
            h = (x1 - x + (y // 4) * 3 + (y % 4)) % 6
            if g == 0 or h == 0:
                s -= 1.3
            elif y % 4 == 0:
                s += .6
            cv.px(x, y, rp[int(max(0, min(5, s)))])
    if not old:
        for _ in range(int((bot - top) * .5)):
            y = rnd.randint(top, bot - 2)
            side = rnd.choice((-1, 1))
            x = cx + side * (w / 2 + rnd.random())
            cv.px(x, y, R['wood'][rnd.choice((1, 2))])
            cv.px(x + side, y - 1, R['wood'][rnd.choice((2, 3))])


def bunch(cv, cx, cy, rx, ry, rp, seed=0):
    """Tandan buah segar: gumpalan brondolan, tiap butir 2x2 dengan kilap."""
    rnd = random.Random(seed)
    cv.ell(cx, cy, rx + .6, ry + .6, rp[0])
    row = 0
    y = cy - ry
    while y <= cy + ry:
        x = cx - rx + (1.5 if row % 2 else 0)
        while x <= cx + rx:
            d = ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2
            if d <= .95:
                l = 3.1 - ((x - cx) / rx) * .9 - ((y - cy) / ry) * 1.5 - d * .5 + rnd.random() * .5
                i = int(max(1, min(4, l)))
                cv.rect(int(round(x)), int(round(y)), 2, 2, rp[i])
                cv.px(x + 1, y + 1, rp[max(0, i - 1)])
                cv.px(x, y, rp[min(5, i + 1)])
            x += 3
        y += 2.6
        row += 1


STAGES = ['bibit', 'kecambah', 'muda', 'berkembang', 'dewasa', 'produktif', 'tua']


def palm(stage, mut='normal', fruit=0, seed=3):
    """fruit: 0 kosong, 1 mentah, 2 matang."""
    fr, fu = MUT[mut]
    rnd = random.Random(seed * 97 + STAGES.index(stage))
    W, H = 112, 136
    cx, bot = W // 2, H - 10
    cv = Cv(W, H)
    if stage == 'bibit':
        rp = fr or R['frond']
        cv.ell(cx, bot, 7, 3, R['soil'][1]); cv.ell(cx, bot - 1, 6, 2, R['soil'][3])
        for a, l in ((95, 12), (50, 9), (135, 9)):
            for t in range(l):
                x = cx + math.cos(math.radians(a)) * t; y = bot - 2 - math.sin(math.radians(a)) * t + (t * t) * .02
                cv.px(x, y, rp[3]); cv.px(x + 1, y, rp[4 if t > 3 else 2])
        return finish(cv, cx, bot, 7, 3)
    if stage == 'kecambah':
        rp = fr or R['frond']
        cv.ell(cx, bot, 9, 3.5, R['soil'][1]); cv.ell(cx, bot - 1, 7, 2.4, R['soil'][3])
        for a in (155, 25, 120, 62, 90):
            frond(cv, cx, bot - 2, math.radians(a), 17, 5, rp, 2, rnd, .95, .24)
        return finish(cv, cx, bot, 10, 4)
    spec = {
        'muda': dict(th=0, L=25, n=9, tw=0, dr=3),
        'berkembang': dict(th=20, L=36, n=12, tw=12, dr=7),
        'dewasa': dict(th=36, L=43, n=14, tw=13, dr=12),
        'produktif': dict(th=50, L=48, n=17, tw=14, dr=15),
        'tua': dict(th=66, L=42, n=12, tw=11, dr=20),
    }[stage]
    L, n, dr = spec['L'], spec['n'], spec['dr']
    cy = bot - spec['th'] - (4 if stage == 'muda' else 0)
    if mut == 'giant':
        L *= 1.08
    if spec['th']:
        trunk(cv, cx, cy - 2, bot, spec['tw'], stage == 'tua' or mut == 'ancient', seed)
    else:
        cv.ell(cx, bot, 10, 3.5, R['soil'][1])
    base_rp = fr
    if stage == 'tua' and mut == 'normal':
        base_rp = [mix(a, b, .45) for a, b in zip(R['frond'], R['frondold'])]
    fr_list = []
    for i in range(n):
        a = 2 * math.pi * (i + .5 * (i % 2) * .6) / n + .13 * seed
        fr_list.append(a)
    # belakang dulu (ke atas), depan terakhir (ke bawah)
    fr_list.sort(key=lambda a: -math.sin(a))
    half = [a for a in fr_list if math.sin(a) > .15]
    front = [a for a in fr_list if math.sin(a) <= .15]

    def one(a, base, k=1.0, lift=0):
        rp = base_rp
        if mut == 'rainbow':
            h = HUES[int((a % (2 * math.pi)) / (2 * math.pi) * 6) % 6]
            g = R['frond']
            rp = [g[0], mix(g[1], h[0], .55), mix(g[2], h[1], .7), h[1], h[2], h[3]]
        frond(cv, cx, cy - lift, a, L * k * (.93 + .12 * rnd.random()), dr * (1.05 - .25 * math.sin(a)), rp, base, rnd, .74, .21,
              bend=(-.22 if math.cos(a) > 0 else .22))
    for a in half:
        one(a, 0, .92)
    for a in half[1::2]:
        one(a + .22, 1, .72, 2)
    if stage in ('dewasa', 'produktif', 'tua') and fruit:
        rp = R['unripe'] if fruit == 1 else fu
        big = 1.35 if mut == 'giant' else 1.0
        spots = [(-10, 11), (10, 12), (0, 16)] if stage == 'produktif' else [(-8, 10), (8, 11)]
        for k, (dx, dy) in enumerate(spots):
            r = rp or [HUES[(k * 2) % 6][0], *HUES[(k * 2) % 6], HUES[(k * 2 + 1) % 6][3]]
            q = (7.5 if stage == 'produktif' else 6.5) * big * (.8 if fruit == 1 else 1)
            fruits.append((cv, cx + dx, cy + dy, q, q * 1.05, r, k + seed))
    for a in front:
        s = math.sin(a)
        if s < (-.62 if stage != 'muda' else -.8):
            continue             # bagian depan dibiarkan terbuka supaya batang dan buah terlihat
        one(a, 1, 1.0)
    for a in front:
        if abs(math.cos(a)) > .72:
            one(a + (.3 if math.cos(a) > 0 else -.3), 2, .82, 3)
    for a in ((2.45, .7, 1.57) if stage != 'muda' else (2.5, .64, 1.5)):
        one(a, 3, .5, 4)
    if stage not in ('muda',):
        # pelepah pendek di depan buah: mahkota terasa tebal tanpa menutupi tandan
        for a in (-.42, math.pi + .42):
            one(a, 2, .56, 2)
    while fruits:
        c, x, y, rx, ry, r, sd = fruits.pop()
        bunch(c, x, y, rx, ry, r, sd)
    if mut == 'crystal':
        shards(cv, rnd)
    return finish(cv, cx, bot, {'muda': 20, 'berkembang': 24, 'dewasa': 28, 'produktif': 31, 'tua': 24}[stage], 7)


fruits = []


def shards(cv, rnd):
    A = cv.arr()
    ys, xs = np.where(A[..., 3] > 200)
    for _ in range(14):
        k = rnd.randrange(len(xs))
        x, y = int(xs[k]), int(ys[k])
        if y > 90:
            continue
        for d in range(3):
            cv.px(x, y - d, (255, 255, 255)); cv.px(x + 1, y - d + 1, rgb('a8e6f6'))


def finish(cv, cx, bot, rx, ry):
    soft_outline(cv, .34)
    return shadow(cv, cx + .5, bot + .5, rx + .5, ry + .4, 62)


def stump():
    cv = Cv(112, 136)
    cx, bot = 56, 126
    trunk(cv, cx, bot - 10, bot, 14, True, 2)
    cv.ell(cx, bot - 10, 7.4, 3.2, R['wood'][4]); cv.ell(cx, bot - 10, 5, 2, R['wood'][5]); cv.ell(cx, bot - 10, 2, 1, R['wood'][3])
    rnd = random.Random(4)
    for a in (60, 100, 140):
        frond(cv, cx + 12, bot - 2, math.radians(a), 9, 3, R['frond'], 2, rnd, .95, .3)
    return finish(cv, cx, bot, 12, 4)


if __name__ == '__main__':
    import sys
    o = sys.argv[1]
    a = [palm(s, fruit=(2 if s in ('dewasa', 'produktif', 'tua') else 0)) for s in STAGES] + [stump()]
    sheet(a, o + '/palm_stages.png', 3, 4)
    sheet([palm('produktif', m, 2) for m in MUT], o + '/palm_mut.png', 3, 5)
