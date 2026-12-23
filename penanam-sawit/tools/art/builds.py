"""Bangunan bergaya desa Kalimantan: rumah panggung papan, atap seng, dan bangunan usaha."""
import random
from px import *
import palms

GL = ramp('1f3540 35566a 5f8fa3 9ecbd2 e0f3ea')


def planks(cv, x, y, w, h, rp, vertical=False, seed=1):
    rnd = random.Random(seed)
    cv.rect(x, y, w, h, rp[2])
    if vertical:
        for i in range(0, w, 5):
            c = mix(rp[2], rp[rnd.choice((1, 3, 2))], .4)
            cv.rect(x + i, y, min(5, w - i), h, c); cv.rect(x + i, y, 1, h, mix(rp[1], rp[0], .3)); cv.rect(x + i + 1, y, 1, h, mix(c, rp[4], .3))
    else:
        for i in range(0, h, 5):
            c = mix(rp[2], rp[rnd.choice((1, 3, 2))], .4)
            cv.rect(x, y + i, w, min(5, h - i), c); cv.rect(x, y + i + 4 if i + 4 < h else y + h - 1, w, 1, mix(rp[1], rp[0], .3)); cv.rect(x, y + i, w, 1, mix(c, rp[4], .3))
            for _ in range(w // 26 + 1):
                k = x + rnd.randrange(max(1, w)); cv.rect(k, y + i, 1, min(5, h - i), mix(rp[1], rp[0], .3))
    cv.rect(x + w - 4, y, 4, h, rp[1], 90) if False else None
    A = cv.arr(); A[y:y + h, x + int(w * .8):x + w, :3] = (A[y:y + h, x + int(w * .8):x + w, :3] * .88).astype(np.uint8)
    A[y:y + 6, x:x + w, :3] = (A[y:y + 6, x:x + w, :3] * .66).astype(np.uint8)     # bayangan tritisan
    cv.setarr(A)


def roof(cv, x, y, w, h, rp, inset=14, kind='seng', rust=0, seed=1):
    """Atap limas tampak depan."""
    rnd = random.Random(seed)
    for yy in range(h):
        t = yy / max(1, h - 1)
        a, b = x + inset * (1 - t), x + w - inset * (1 - t)
        for xx in range(int(round(a)), int(round(b))):
            u = (xx - x - w / 2) / (w / 2)
            v = 2.6 - t * .9 + (-.45 * u)
            if kind == 'seng':
                xs = (xx - x - w / 2) / (1 - inset * (1 - t) / (w / 2)) if inset else xx
                k = int(xs) % 5
                v += (.7 if k == 1 else (-.8 if k == 4 else 0))
                if yy % 13 == 12:
                    v -= .8
            elif kind == 'genteng':
                r = yy // 5
                k = (xx + (3 if r % 2 else 0)) % 7
                v += (.5 if yy % 5 == 0 else 0) - (1.0 if yy % 5 == 4 else 0) - (.8 if k == 0 else 0) + (.3 if k == 2 else 0)
            else:                                   # rumbia
                v += ((xx * 7 + yy * 3) % 5 - 2) * .28 - (1.0 if yy % 7 == 6 else 0)
            cv.px(xx, y + yy, rp[int(max(0, min(4, round(v))))])
    for _ in range(rust):
        cx_, cy_ = x + inset + rnd.randrange(max(1, w - inset * 2)), y + rnd.randrange(h - 4)
        for q in range(rnd.randint(4, 9)):
            for z in range(rnd.randint(2, 4)):
                if cv.get(cx_ + z, cy_ + q)[3]:
                    cv.px(cx_ + z, cy_ + q, mix(cv.get(cx_ + z, cy_ + q), R['rust'][2], .55))
    cv.rect(x + inset - 1, y - 2, w - inset * 2 + 2, 3, rp[3]); cv.rect(x + inset - 1, y - 2, w - inset * 2 + 2, 1, rp[4])
    cv.rect(x, y + h - 1, w, 2, rp[0])


def window(cv, x, y, w=14, h=13, frame=None, lit=False):
    f = frame or R['cream']
    cv.rect(x - 2, y - 2, w + 4, h + 4, f[1]); cv.rect(x - 2, y - 2, w + 4, 1, f[3])
    g = GL if not lit else ramp('7a4a20 c98a34 f4c45a ffe59a fff6d4')
    cv.rect(x, y, w, h, g[1]); cv.rect(x, y, w, 3, g[0])
    for q in range(5):
        cv.px(x + 2 + q, y + h - 4 - q, g[3]); cv.px(x + 3 + q, y + h - 4 - q, g[2])
    cv.rect(x + w // 2, y, 1, h, f[1]); cv.rect(x, y + h // 2, w, 1, f[1])
    cv.rect(x - 3, y + h + 2, w + 6, 2, f[2]); cv.rect(x - 3, y + h + 3, w + 6, 1, f[0])


def door(cv, x, y, w=14, h=24, rp=None):
    rp = rp or R['wood']
    cv.rect(x - 2, y - 2, w + 4, h + 2, rp[1]); cv.rect(x, y, w, h, rp[3]); cv.rect(x, y, 2, h, rp[4]); cv.rect(x + w - 2, y, 2, h, rp[2])
    cv.d.rectangle([x + 3, y + 3, x + w - 4, y + h // 2 - 2], outline=(*rp[2], 255)); cv.d.rectangle([x + 3, y + h // 2 + 1, x + w - 4, y + h - 4], outline=(*rp[2], 255))
    cv.px(x + w - 4, y + h // 2, rgb('f2cf5a'))


def awning(cv, x, y, w, c1, c2, h=11):
    a, b = [mix(rgb(c), INK, .25) for c in (c1, c2)]
    for i in range(0, w, 8):
        c, d = (rgb(c1), a) if (i // 8) % 2 == 0 else (rgb(c2), b)
        ww = min(8, w - i)
        cv.rect(x + i, y, ww, h, c); cv.rect(x + i, y + h - 3, ww, 3, d); cv.ell(x + i + ww / 2 - .5, y + h, ww / 2 - .4, 2.6, d)
    cv.rect(x, y, w, 1, mix(rgb(c2), (255, 255, 255), .4))


def signboard(cv, x, y, w, h, icon, bg=None):
    bg = bg or R['green']
    cv.rect(x - 1, y - 1, w + 2, h + 2, R['wood'][1]); cv.rect(x, y, w, h, bg[2]); cv.rect(x, y, w, 1, bg[3])
    cx, cy = x + w // 2, y + h // 2
    W_ = rgb('fbf1cf')
    if icon == 'biji':
        cv.ell(cx, cy, 3, 3, W_); cv.rect(cx - 9, cy, 4, 1, W_); cv.rect(cx + 6, cy, 4, 1, W_)
    elif icon == 'tas':
        cv.rect(cx - 4, cy - 1, 9, 5, W_); cv.d.arc([cx - 3, cy - 5, cx + 3, cy + 1], 180, 360, fill=(*W_, 255))
    elif icon == 'kunci':
        cv.line(cx - 4, cy + 3, cx + 3, cy - 3, W_, 2); cv.ell(cx + 3, cy - 3, 2.4, 2.4, W_); cv.px(cx + 4, cy - 4, bg[2])
    elif icon == 'daun':
        cv.ell(cx - 1, cy, 5, 3, W_); cv.line(cx - 5, cy + 2, cx + 4, cy - 2, bg[2])
    elif icon == 'timbang':
        cv.rect(cx - 6, cy - 3, 13, 1, W_); cv.rect(cx, cy - 4, 1, 8, W_); cv.rect(cx - 7, cy, 4, 1, W_); cv.rect(cx + 4, cy, 4, 1, W_); cv.rect(cx - 2, cy + 4, 5, 1, W_)
    elif icon == 'bintang':
        cv.poly([(cx, cy - 5), (cx + 2, cy - 1), (cx + 5, cy - 1), (cx + 3, cy + 1), (cx + 4, cy + 5), (cx, cy + 2), (cx - 4, cy + 5), (cx - 3, cy + 1), (cx - 5, cy - 1), (cx - 2, cy - 1)], W_)
    else:
        for k in range(cx - w // 2 + 5, cx + w // 2 - 5, 5):
            cv.rect(k, cy - 1, 3, 3, W_)


def house(w, wall_h, wall, rf, kind='seng', stilt=8, roof_h=34, over=9, rust=3, wins=2, porch=True, seed=1, dr='tengah', trim=None, chim=False):
    W_, top = w + over * 2 + 8, 6
    H_ = top + roof_h + wall_h + stilt + 12
    cv = Cv(W_, H_)
    x = over + 4
    wy = top + roof_h - 4
    base = wy + wall_h
    # kolong
    if stilt:
        cv.rect(x + 2, base, w - 4, stilt, rgb('1a1714'))
        for i in range(0, w, 18):
            cv.rect(x + i, base, 4, stilt + 2, R['wood'][2]); cv.rect(x + i, base, 1, stilt + 2, R['wood'][4])
        cv.rect(x + w - 4, base, 4, stilt + 2, R['wood'][1])
    planks(cv, x, wy, w, wall_h, wall, seed=seed)
    cv.rect(x, wy, 3, wall_h, wall[4]); cv.rect(x + w - 3, wy, 3, wall_h, wall[0])
    cv.rect(x - 2, base - 1, w + 4, 3, R['wood'][3]); cv.rect(x - 2, base + 1, w + 4, 1, R['wood'][1])
    dx = {'tengah': x + w // 2 - 7, 'kiri': x + 14, 'kanan': x + w - 28}[dr]
    door(cv, dx, base - 26, 14, 25)
    spots = []
    if dr == 'tengah':
        spots = [x + w // 4 - 9, x + 3 * w // 4 - 5]
        if wins >= 4:
            spots = [x + 10, x + 34, x + w - 48, x + w - 24]
    elif dr == 'kiri':
        spots = [x + w // 2, x + w - 24][:wins]
    else:
        spots = [x + 10, x + w // 2 - 7][:wins]
    for s in spots[:wins]:
        window(cv, s, wy + 11, frame=trim)
    if stilt:                                      # tangga
        for i in range(stilt // 3 + 1):
            cv.rect(dx - 3 - i, base + i * 3, 20 + i * 2, 3, R['wood'][4 if i % 2 == 0 else 3]); cv.rect(dx - 3 - i, base + 2 + i * 3, 20 + i * 2, 1, R['wood'][1])
    roof(cv, x - over, top, w + over * 2, roof_h, rf, 16, kind, rust, seed)
    if chim:
        cv.rect(x + w - 26, top - 5, 8, 14, R['stone'][2]); cv.rect(x + w - 26, top - 5, 8, 2, R['stone'][4])
    soft_outline(cv, .22)
    return shadow(cv, W_ / 2, H_ - 7, w / 2 + 7, 6, 60), (x, base + stilt, w)


def merge(cv, fn):
    fn(cv); return cv


def shed(w, h, rf, floor=True, open_=True, kind='seng', seed=2, posts=3, back=None, roof_h=26):
    """Bangunan terbuka bertiang."""
    W_, H_ = w + 20, h + roof_h + 14
    cv = Cv(W_, H_); x = 10; wy = roof_h + 2; base = wy + h
    if floor:
        cv.rect(x - 2, base - 12, w + 4, 13, R['stone'][2]); cv.rect(x - 2, base - 12, w + 4, 1, R['stone'][4]); cv.rect(x - 2, base - 1, w + 4, 2, R['stone'][1])
    if back:
        planks(cv, x + 2, wy, w - 4, h - 12, back, True, seed)
        A = cv.arr(); A[wy:base - 12, x + 2:x + w - 2, :3] = (A[wy:base - 12, x + 2:x + w - 2, :3] * .72).astype(np.uint8); cv.setarr(A)
    else:
        cv.rect(x + 2, wy, w - 4, h - 12, rgb('22261f'))
    return cv, x, wy, base


def finish_shed(cv, x, wy, base, w, rf, kind='seng', posts=3, roof_h=26, rust=2, seed=2):
    for i in range(posts):
        px_ = x + int(i * (w - 4) / (posts - 1))
        cv.rect(px_, wy, 4, base - wy + 1, R['wood'][3]); cv.rect(px_, wy, 1, base - wy + 1, R['wood'][5]); cv.rect(px_ + 3, wy, 1, base - wy + 1, R['wood'][1])
    roof(cv, x - 8, 4, w + 16, roof_h, rf, 10, kind, rust, seed)
    soft_outline(cv, .22)
    return shadow(cv, cv.w / 2, cv.h - 7, w / 2 + 7, 6, 60)


def crate(cv, x, y, c=None, w=11, h=9):
    rp = c or R['plank']
    cv.rect(x, y, w, h, rp[3]); cv.rect(x, y, w, 2, rp[4]); cv.rect(x, y + h - 2, w, 2, rp[1]); cv.rect(x, y + 4, w, 1, rp[1]); cv.rect(x + w - 1, y, 1, h, rp[1])


def goods(cv, x, y, w, seed=1):
    rnd = random.Random(seed)
    cv.rect(x, y, w, 10, R['plank'][2]); cv.rect(x, y, w, 2, R['plank'][4]); cv.rect(x, y + 8, w, 2, R['plank'][0])
    cols = ['d8483c', 'f0a93a', '6fae4a', 'f2e2a0', 'b25bb0', '57a0c0']
    for i in range(x + 2, x + w - 4, 6):
        c = rgb(rnd.choice(cols)); cv.ell(i + 2, y - 1, 2.6, 2.4, c); cv.px(i + 1, y - 2, mix(c, (255, 255, 255), .6)); cv.px(i + 3, y, mix(c, INK, .35))


def barrel(cv, x, y, col='3f6fa0'):
    from chars import shade
    s = shade(col); cv.rect(x, y, 10, 14, s[2]); cv.rect(x, y, 3, 14, s[3]); cv.rect(x + 7, y, 3, 14, s[1]); cv.rect(x, y, 10, 1, s[4]); cv.rect(x, y + 4, 10, 1, s[1]); cv.rect(x, y + 9, 10, 1, s[1])


def factory(big=True):
    w = 230 if big else 132
    cv = Cv(w + 24, 176 if big else 128); x = 12; base = cv.h - 10
    st = R['zinc']
    def silo(sx, r, h):
        cv.rect(sx - r, base - h, r * 2, h, st[2])
        for q in range(-r, r):
            u = q / r; c = st[int(max(0, min(4, round(2.3 - u * 1.5 - (1 if u < -.7 else 0)))))]
            cv.rect(sx + q, base - h, 1, h, c)
        cv.ell(sx, base - h, r, 5, st[3]); cv.ell(sx, base - h - 1, r - 2, 3.4, st[4])
        for yy in range(base - h + 12, base, 14): cv.rect(sx - r, yy, r * 2, 1, st[1])
    def chimney(cx_, h, w_=12):
        for yy in range(h):
            t = yy / h; ww = w_ * (.72 + .28 * t)
            for q in range(int(-ww / 2), int(ww / 2)):
                u = q / ww * 2; cv.px(cx_ + q, base - h + yy, st[int(max(0, min(4, round(2.2 - u * 1.6))))])
        for k in (4, 5, 6, 7, 16, 17, 18, 19): cv.rect(int(cx_ - w_ * .38), base - h + k, int(w_ * .76), 1, rgb('c8483a'))
    if big:
        chimney(x + 40, 162); chimney(x + 62, 138, 10); silo(x + w - 26, 20, 92); silo(x + w - 62, 17, 74)
        planks(cv, x, base - 66, 150, 66, R['zinc'], True, 4)
        roof(cv, x - 6, base - 98, 162, 34, R['green'], 12, 'seng', 0, 3)
        planks(cv, x + 118, base - 46, 66, 46, R['cream'], True, 6); roof(cv, x + 113, base - 62, 76, 18, R['rust'] + [R['rust'][3]], 8, 'seng', 0, 5)
        for i in range(3): window(cv, x + 12 + i * 26, base - 54, 16, 12, R['stone'])
        cv.rect(x + 92, base - 40, 26, 40, rgb('1c2224')); cv.rect(x + 90, base - 42, 30, 3, R['stone'][3])
        for k in range(0, 36, 5): cv.rect(x + 92, base - 38 + k, 26, 1, rgb('2c363a'))
        door(cv, x + 150, base - 27, 14, 26, R['green'] + [R['green'][4]]); window(cv, x + 126, base - 34, 14, 12, R['stone']); signboard(cv, x + 24, base - 34, 50, 14, 'biji')
        for k in range(4): palms.bunch(cv, x + 74 + k * 9, base - 5 - (k % 2) * 3, 6, 6, R['fruit'], k)
        cv.line(x + 150, base - 70, x + w - 62, base - 60, st[1], 3); cv.line(x + 150, base - 71, x + w - 62, base - 61, st[3], 1)
    else:
        chimney(x + 26, 112, 10); silo(x + w - 20, 15, 62)
        planks(cv, x, base - 44, 92, 44, R['plank'], True, 4); roof(cv, x - 5, base - 70, 102, 28, R['zinc'], 10, 'seng', 3, 3)
        cv.rect(x + 34, base - 32, 24, 32, rgb('1c2224')); cv.rect(x + 32, base - 34, 28, 3, R['stone'][3]); window(cv, x + 10, base - 32, 14, 12); signboard(cv, x + 62, base - 32, 26, 12, 'biji')
        for k in range(3): palms.bunch(cv, x + 66 + k * 9, base - 5 - (k % 2) * 3, 6, 6, R['fruit'], k)
        barrel(cv, x + 2, base - 14, 'c8483a')
    soft_outline(cv, .22)
    return shadow(cv, cv.w / 2, base + 1, w / 2 + 6, 7, 60)


def all_buildings():
    o = {}
    cr, pl, bl, gr = R['cream'], R['plank'], ramp('2f4a5e 44687e 6690a4 8fb3c0 bfd6d8'), ramp('2f5148 45705f 659480 8fb79c bfd9b8')
    yl = ramp('7d5a26 a87c34 d0a34c e6c274 f7e3aa')
    o['rumah1'] = house(92, 38, R['plank'], R['zinc'], 'seng', 9, 34, rust=6, seed=3)[0]
    o['rumah2'] = house(118, 42, gr, R['tile'], 'genteng', 9, 40, rust=0, seed=4, trim=R['cream'])[0]
    c = house(150, 50, cr, R['tile'], 'genteng', 6, 50, rust=0, seed=5, wins=4, trim=R['wood'][1:])[0]
    o['rumah3'] = c
    o['rumah_a'] = house(88, 36, bl, R['zinc'], 'seng', 9, 32, rust=4, seed=6, dr='kiri')[0]
    o['rumah_b'] = house(96, 36, yl, R['rust'] + [R['rust'][3]], 'seng', 9, 32, rust=0, seed=7, dr='kanan')[0]
    o['rumah_c'] = house(84, 36, R['plank'], ramp('5a4526 7d6334 a3854a c4a666 dcc68c'), 'rumbia', 10, 36, rust=0, seed=8)[0]

    cv = house(116, 40, cr, ramp('4a2730 6f3440 98495a bd6a78 dd9aa2'), 'seng', 3, 32, rust=0, seed=9, dr='kanan', wins=0)[0]
    window(cv, 22, 50, 50, 14, R['wood'][1:]); awning(cv, 14, 42, 66, 'd8483c', 'f7ead0'); goods(cv, 16, 72, 62, 3); signboard(cv, 44, 20, 46, 13, 'tas'); crate(cv, 116, 74); crate(cv, 117, 66)
    o['toko'] = cv
    cv, x, wy, base = shed(104, 44, None, back=R['plank'])
    cv.rect(x + 40, base - 24, 26, 18, R['metal'][1]); cv.rect(x + 40, base - 24, 26, 2, R['metal'][3]); cv.ell(x + 53, base - 30, 7, 7, R['cream'][3]); cv.ell(x + 53, base - 30, 5, 5, R['cream'][4]); cv.line(x + 53, base - 30, x + 56, base - 33, rgb('c8362c')); cv.rect(x + 36, base - 7, 34, 3, R['metal'][2])
    for k in range(6): palms.bunch(cv, x + 12 + (k % 3) * 9, base - 7 - (k // 3) * 8, 6, 6, R['fruit'], k)
    crate(cv, x + 80, base - 16); crate(cv, x + 88, base - 24)
    c = finish_shed(cv, x, wy, base, 104, R['zinc'], rust=5); signboard(c, x + 34, 16, 38, 13, 'timbang', R['tile']); o['lapak'] = c
    cv = house(140, 42, cr, R['tile'], 'genteng', 4, 44, over=12, rust=0, seed=11, wins=4, trim=R['green'])[0]
    signboard(cv, 56, 32, 54, 13, 'teks'); o['balai'] = cv
    cv, x, wy, base = shed(110, 46, None, back=ramp('2c3a48 3d4f60 55697a 72899a 9ab0bc'))
    cv.rect(x + 12, base - 26, 34, 3, R['plank'][3]); cv.rect(x + 14, base - 23, 2, 14, R['plank'][1]); cv.rect(x + 42, base - 23, 2, 14, R['plank'][1])
    for k, q in enumerate((16, 23, 30, 37)): cv.rect(x + q, base - 31 - k % 2 * 2, 3, 5 + k % 2 * 2, rgb(('d8483c', 'c0c8cc', 'f0b83a', '6a7680')[k]))
    from chars import wheel
    for k in range(3): wheel(cv, x + 88, base - 9 - k * 6, 7)
    wheel(cv, x + 64, base - 10, 7); barrel(cv, x + 72, base - 18, 'c8483a')
    c = finish_shed(cv, x, wy, base, 110, ramp('2a3a4a 3c5366 587488 7e9aaa b4c8ce'), rust=3); signboard(c, x + 38, 16, 38, 13, 'kunci', R['blue']); o['bengkel'] = c
    # pembibitan: paranet dan bibit polybag
    cv, x, wy, base = shed(120, 40, None)
    cv.rect(x + 2, wy, 116, 28, rgb('2c4636'))
    for r in range(2):
        for k in range(10):
            px_, py_ = x + 8 + k * 11, base - 15 + r * 9
            cv.rect(px_, py_, 6, 6, rgb('23242a')); cv.rect(px_, py_, 6, 1, R['soil'][3])
            for a, l in ((-2, 6), (0, 8), (2, 6)): cv.line(px_ + 3, py_ - 1, px_ + 3 + a * 1.5, py_ - l, R['frond'][3 if a else 4])
    c = finish_shed(cv, x, wy, base, 120, ramp('1c3a34 2a5348 3c6f5c 5a917a 8fbda0'), 'rumbia', rust=0, posts=4); signboard(c, x + 42, 16, 38, 13, 'daun'); o['pembibitan'] = c
    cv = house(80, 36, gr, R['green'], 'seng', 3, 30, rust=0, seed=12, dr='kiri', wins=1)[0]; signboard(cv, 48, 20, 26, 12, 'daun', R['tile']); o['pos_penyuluh'] = cv
    cv = house(180, 56, ramp('7c8078 9ea39a c4c8bc dfe2d6 f4f5ec'), R['green'], 'genteng', 4, 46, over=12, rust=0, seed=13, wins=4, trim=R['blue'])[0]
    signboard(cv, 70, 34, 64, 14, 'bintang', R['blue'])
    for k in (0, 1, 2, 3): cv.rect(60 + k * 27, 51, 5, 57, R['cream'][3]); cv.rect(60 + k * 27, 51, 1, 57, R['cream'][4]); cv.rect(64 + k * 27, 51, 1, 57, R['cream'][1])
    o['kantor_kab'] = cv
    o['pabrik'] = factory(True); o['pabrik_mini'] = factory(False)
    # kios pasar
    for i, (a, b) in enumerate((('d8483c', 'f7ead0'), ('3f8c86', 'f7ead0'), ('e2a23a', 'fff6dc'))):
        cv = Cv(78, 64); cv.rect(8, 18, 62, 24, rgb('2a2620')); goods(cv, 8, 42, 62, i + 4); cv.rect(8, 52, 62, 6, R['plank'][1])
        for px_ in (8, 66): cv.rect(px_, 14, 4, 44, R['wood'][3]); cv.rect(px_, 14, 1, 44, R['wood'][5])
        awning(cv, 3, 6, 72, a, b, 13); soft_outline(cv, .22); o[f'kios{i}'] = shadow(cv, 39, 57, 36, 5, 60)
    # fasilitas usaha
    cv = house(110, 40, R['plank'], R['rust'] + [R['rust'][3]], 'seng', 2, 34, rust=0, seed=14, wins=0)[0]; cv.rect(45, 49, 38, 28, R['wood'][1]); cv.rect(47, 51, 34, 26, R['wood'][3]); cv.rect(63, 51, 2, 26, R['wood'][1]); cv.line(48, 52, 62, 76, R['wood'][5]); cv.line(66, 76, 80, 52, R['wood'][5]); signboard(cv, 48, 20, 32, 12, 'biji'); o['gudang'] = cv
    cv = house(96, 40, cr, R['blue'], 'seng', 3, 32, rust=0, seed=15)[0]; signboard(cv, 42, 20, 32, 12, 'teks', R['blue']); o['kantor'] = cv
    cv, x, wy, base = shed(76, 36, None); cv.rect(x - 2, base - 12, 80, 12, R['metal'][2]); cv.rect(x - 2, base - 12, 80, 2, R['metal'][3])
    for k in range(0, 80, 8): cv.rect(x - 2 + k, base - 10, 1, 9, R['metal'][1])
    cv.rect(x + 54, base - 28, 14, 16, R['cream'][2]); cv.rect(x + 56, base - 26, 10, 6, rgb('1c3a2a')); cv.rect(x + 58, base - 24, 6, 2, rgb('8dff9a')); o['timbang'] = finish_shed(cv, x, wy, base, 76, R['green'], rust=0, posts=2)
    cv, x, wy, base = shed(112, 40, None, back=R['zinc']); wheel(cv, x + 16, base - 9, 7); barrel(cv, x + 92, base - 18); crate(cv, x + 78, base - 14); o['garasi'] = finish_shed(cv, x, wy, base, 112, ramp('3a3230 574a44 7a6a60 9e8d80 c8b8a6'), rust=4)
    o['mess'] = house(120, 36, ramp('5a4a6a 77628a 9a84a8 baa6c4 ddd0e0'), R['zinc'], 'seng', 8, 30, rust=2, seed=17, wins=4)[0]
    # papan lot kosong
    cv = Cv(48, 44); cv.rect(8, 20, 3, 22, R['wood'][3]); cv.rect(37, 20, 3, 22, R['wood'][3]); cv.rect(3, 6, 42, 18, R['plank'][3]); cv.rect(3, 6, 42, 2, R['plank'][4]); cv.rect(3, 22, 42, 2, R['plank'][1])
    for k, l in enumerate((30, 34, 22)): cv.rect(8, 10 + k * 4, l, 2, R['wood'][2])
    soft_outline(cv, .22); o['papan_lot'] = shadow(cv, 24, 41, 20, 3, 60)
    # gudang pelabuhan
    cv = house(150, 44, ramp('5c2f2a 7d4236 a35c48 c07c62 dba68a'), R['zinc'], 'seng', 3, 34, rust=8, seed=18, wins=0)[0]
    for k in (24, 90): cv.rect(k, 52, 40, 26, R['wood'][1]); cv.rect(k + 2, 54, 36, 24, R['blue'][2]); [cv.rect(k + 2, q, 36, 1, R['blue'][1]) for q in range(56, 78, 4)]
    o['gudang_pelabuhan'] = cv
    return o


if __name__ == '__main__':
    import sys
    b = all_buildings(); print({k: (v.w, v.h) for k, v in b.items()})
    sheet(list(b.values()), sys.argv[1] + '/builds.png', 2, 5)
