"""Pohon hutan, semak, pagar, jembatan, perahu, dan benda kecil."""
import random
from px import *
import palms
from chars import shade, wheel
from builds import barrel, crate, planks


def blob(cv, cx, cy, rx, ry, rp, rnd, leaf=2):
    """Gumpalan daun dengan cahaya dari kiri atas."""
    for y in range(int(cy - ry), int(cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            u, v = (x - cx) / rx, (y - cy) / ry
            d = u * u + v * v + rnd.random() * .16
            if d > 1:
                continue
            l = 2.1 - u * 1.1 - v * 1.5 - d * .5 + (rnd.random() - .5) * 1.0
            cv.px(x, y, rp[int(max(0, min(len(rp) - 1, l)))])


def big_tree(seed, rp, h=120, w=96, trunk_c=None):
    rnd = random.Random(seed)
    cv = Cv(w + 8, h + 8); cx = cv.w // 2; b = cv.h - 8
    tc = trunk_c or ramp('33261f 4d3a2c 6b523d 8c7053 ab8f6c')
    for y in range(int(b - h * .52), b + 1):
        t = (y - (b - h * .52)) / (h * .52)
        ww = 5 + 5 * max(0, t - .72) / .28 * 1.3
        for x in range(int(cx - ww), int(cx + ww)):
            u = (x - cx) / ww
            cv.px(x, y, tc[int(max(0, min(4, 2.4 - u * 1.5 + (.8 if (x + y // 6) % 5 == 0 else 0))))])
    lobes = [(0, -.70, .40, .24), (-.27, -.58, .26, .19), (.27, -.56, .27, .19), (-.13, -.46, .30, .16), (.17, -.44, .27, .15), (0, -.84, .25, .14)]
    lobes.sort(key=lambda l: l[1])
    for lx, ly, rx, ry in lobes:
        blob(cv, cx + lx * w + rnd.randint(-2, 2), b + ly * h + rnd.randint(-2, 2), rx * w, ry * h, rp, rnd)
    soft_outline(cv, .3)
    return shadow(cv, cx, b, 24, 6, 66)


def bush(seed, rp, w=30, h=20, berry=None):
    rnd = random.Random(seed); cv = Cv(w + 6, h + 8); cx, b = cv.w / 2, cv.h - 5
    for lx, ly, r in ((-.24, -.36, .28), (.25, -.34, .28), (0, -.56, .32)):
        blob(cv, cx + lx * w, b + ly * h, r * w, r * h * 1.35, rp, rnd)
    if berry:
        for _ in range(7):
            x, y = int(cx + rnd.uniform(-.32, .32) * w), int(b - rnd.uniform(.25, .8) * h)
            cv.px(x, y, rgb(berry)); cv.px(x + 1, y, mix(rgb(berry), (255, 255, 255), .4)); cv.px(x, y + 1, mix(rgb(berry), INK, .4))
    soft_outline(cv, .3)
    return shadow(cv, cx, b, w * .42, 3.4, 60)


def fern(seed):
    rnd = random.Random(seed); cv = Cv(34, 26)
    for a in (160, 20, 130, 50, 90):
        palms.frond(cv, 17, 21, math.radians(a), 14, 5, R['frond'], 2 if a not in (90,) else 3, rnd, .95, .26)
    soft_outline(cv, .3); return shadow(cv, 17, 22, 11, 3, 56)


def banana(seed):
    rnd = random.Random(seed); cv = Cv(56, 66); cx, b = 28, 60
    for y in range(28, b + 1):
        for x in range(cx - 3, cx + 4): cv.px(x, y, ramp('52652f 7a8f42 a4b75c')[2 if x < cx - 1 else (1 if x < cx + 2 else 0)])
    for a, L, base in ((150, 24, 1), (30, 24, 1), (115, 25, 2), (65, 25, 2), (175, 21, 3), (5, 21, 3)):
        an = math.radians(a)
        for i in range(int(L * 1.6)):
            t = i / (L * 1.6); x = cx + math.cos(an) * L * t; y = 30 - math.sin(an) * L * t + 20 * t * t
            hw = 5.4 * math.sin(math.pi * min(1, t * .9 + .08))
            for q in range(int(-hw), int(hw) + 1):
                g = R['grass'][max(0, min(4, base + (1 if q < 0 else 0) - (1 if (i % 6 == 0) else 0)))]
                cv.px(x + q * .25 * math.sin(an), y + q, g)
            cv.px(x, y, R['grass'][4])
    for k in range(9): cv.rect(cx + 3 + (k % 3) * 3, 34 + (k // 3) * 4, 3, 3, rgb('f0cf4a') if k % 2 else rgb('c9a52e'))
    soft_outline(cv, .3); return shadow(cv, cx, b, 13, 4, 60)


def bamboo(seed):
    rnd = random.Random(seed); cv = Cv(58, 92); b = 85
    for k in range(9):
        x = 14 + k * 3.6; lean = (k - 4) * 1.6
        for i in range(70):
            t = i / 70; xx = x + lean * t * t * 1.8; c = ramp('3f5a2a 6b8a3a 98b550 c3d676')
            cv.px(xx, b - i, c[1 if i % 11 else 0]); cv.px(xx + 1, b - i, c[2 if i % 11 else 1])
    for _ in range(120):
        x, y = rnd.gauss(29, 13), rnd.gauss(30, 13)
        for q in range(5): cv.px(x + q, y + q * .5, R['grass'][rnd.choice((1, 2, 3, 3))])
    soft_outline(cv, .3); return shadow(cv, 29, b, 18, 4, 60)


def rock(seed, w=22, h=15):
    rnd = random.Random(seed); cv = Cv(w + 6, h + 8); cx, b = cv.w / 2, cv.h - 5
    for y in range(int(b - h), int(b) + 1):
        t = (b - y) / h; ww = w / 2 * math.sqrt(max(0, 1 - t ** 2.4)) 
        for x in range(int(cx - ww), int(cx + ww) + 1):
            u = (x - cx) / (w / 2); cv.px(x, y, R['stone'][int(max(0, min(4, 1.4 + t * 2.2 - u * 1.2 + (rnd.random() - .5) * .5)))])
    cv.line(cx + 1, b - h * .7, cx + 4, b - h * .3, R['stone'][1]); soft_outline(cv, .25); return shadow(cv, cx, b, w * .5, 3, 60)


def all_props():
    o = {}
    fo = ramp('163327 1f4733 2e6241 458151 68a062')
    o['pohon0'] = big_tree(1, fo); o['pohon1'] = big_tree(2, ramp('1b3a24 2a552f 41763b 639a4b 91bf63'), 132, 88); o['pohon2'] = big_tree(5, ramp('1a3a38 25534c 35735f 52977a 80bb96'), 108, 100)
    o['pohon3'] = big_tree(9, ramp('3a3a1e 5a5a2a 82803a aba750 d2ca74'), 104, 80)
    o['semak0'] = bush(3, R['grass']); o['semak1'] = bush(4, fo, 34, 22); o['semak2'] = bush(6, R['grass'], 26, 18, 'e8556a'); o['pakis'] = fern(2); o['pisang'] = banana(1); o['bambu'] = bamboo(3)
    o['batu0'] = rock(1); o['batu1'] = rock(2, 30, 20)
    # bunga dan rumput tinggi
    for i, c in enumerate(('f4d04a', 'f08ab0', 'f7f3e0')):
        cv = Cv(22, 16); rnd = random.Random(i)
        for k in range(6):
            x, y = 3 + rnd.randrange(15), 5 + rnd.randrange(8); cv.line(x, y, x, y + 3, R['grass'][1]); [cv.px(x + a, y + b, rgb(c)) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))]; cv.px(x, y, rgb('e08a30'))
        o[f'bunga{i}'] = cv
    cv = Cv(24, 20)
    for k in range(9):
        x = 3 + k * 2; a = (k - 4) * .8
        for i in range(12 + k % 3 * 2): cv.px(x + a * i / 10, 18 - i, R['grass'][min(4, 1 + i // 4)])
    o['ilalang'] = shadow(soft_outline(cv, .3), 12, 18, 9, 2, 50)
    # gulma di piringan pohon
    cv = Cv(40, 18); rnd = random.Random(8)
    for k in range(17):
        x, y = 4 + rnd.randrange(32), 9 + rnd.randrange(8)
        for i in range(5 + rnd.randrange(4)): cv.px(x + (i * (.4 if k % 2 else -.4)), y - i, R['grass'][min(4, 1 + i // 2)])
    o['gulma'] = cv
    cv = Cv(22, 18)
    for (x, y) in ((6, 6), (14, 9), (9, 13)):
        cv.ell(x, y, 3, 2.3, rgb('8a3a2a')); cv.px(x - 1, y - 1, rgb('d8704a')); cv.rect(x - 4, y, 1, 1, INK); cv.rect(x + 3, y, 1, 1, INK)
    o['hama'] = soft_outline(cv, .2)
    # pagar
    cv = Cv(32, 24)
    for y in (8, 14): cv.rect(0, y, 32, 3, R['plank'][3]); cv.rect(0, y, 32, 1, R['plank'][4]); cv.rect(0, y + 2, 32, 1, R['plank'][1])
    for x in (4, 20): cv.rect(x, 4, 4, 18, R['plank'][2]); cv.rect(x, 4, 1, 18, R['plank'][4]); cv.rect(x + 3, 4, 1, 18, R['plank'][0]); cv.rect(x, 4, 4, 1, R['plank'][4])
    o['pagar_h'] = cv
    cv = Cv(8, 40); cv.rect(2, 4, 4, 34, R['plank'][2]); cv.rect(2, 4, 1, 34, R['plank'][4]); cv.rect(5, 4, 1, 34, R['plank'][0]); cv.rect(1, 6, 6, 3, R['plank'][3]); cv.rect(1, 22, 6, 3, R['plank'][3]); o['pagar_v'] = cv
    # papan petunjuk, papan pengumuman, papan hutan lindung
    cv = Cv(34, 40); cv.rect(15, 12, 4, 26, R['wood'][3]); cv.poly([(3, 6), (26, 6), (31, 11), (26, 16), (3, 16)], R['plank'][3]); cv.rect(3, 6, 23, 1, R['plank'][4]); cv.rect(7, 10, 14, 2, R['wood'][1]); o['petunjuk'] = shadow(soft_outline(cv, .22), 17, 38, 7, 2, 60)
    cv = Cv(52, 46); [cv.rect(x, 12, 4, 32, R['wood'][3]) for x in (6, 42)]; cv.rect(2, 10, 48, 22, R['wood'][2]); cv.rect(4, 12, 44, 18, R['cream'][1]); cv.poly([(0, 11), (26, 2), (51, 11)], R['tile'][2]); cv.poly([(0, 11), (26, 2), (26, 11)], R['tile'][3])
    for (x, y, c) in ((7, 14, 'fbf6e3'), (20, 15, 'f4c95d'), (32, 14, 'bfe0d8')): cv.rect(x, y, 11, 13, rgb(c)); [cv.rect(x + 2, y + 3 + k * 3, 7, 1, R['wood'][2]) for k in range(3)]; cv.px(x + 5, y, rgb('d8443a'))
    o['papan_info'] = shadow(soft_outline(cv, .22), 26, 43, 22, 3, 60)
    cv = Cv(46, 42); [cv.rect(x, 18, 3, 22, R['wood'][3]) for x in (8, 35)]; cv.rect(2, 5, 42, 20, R['green'][1]); cv.rect(3, 6, 40, 18, R['green'][2]); [cv.rect(18, 9 + k * 4, w, 2, rgb('fbf1cf')) for k, w in enumerate((21, 17, 19))]; cv.ell(10, 13, 5, 5, R['green'][4]); cv.rect(9, 17, 2, 5, R['wood'][4]); o['papan_hutan'] = shadow(soft_outline(cv, .22), 23, 39, 17, 3, 60)
    # lampu, sumur, tong, peti, tumpukan
    cv = Cv(18, 62); cv.rect(8, 12, 3, 47, R['metal'][1]); cv.rect(8, 12, 1, 47, R['metal'][3]); cv.rect(4, 4, 11, 9, R['metal'][0]); cv.rect(5, 5, 9, 7, rgb('ffe9a0')); cv.rect(3, 2, 13, 3, R['metal'][1]); cv.rect(6, 57, 7, 3, R['metal'][0]); o['lampu'] = shadow(soft_outline(cv, .22), 9, 59, 6, 2, 60)
    cv = Cv(44, 52)
    for yy in range(26, 46):
        for xx in range(6, 38): u = (xx - 22) / 16; cv.px(xx, yy, R['stone'][int(max(0, min(4, 2.6 - u * 1.3 - (1 if yy % 6 == 0 or (xx + (yy // 6) * 4) % 9 == 0 else 0))))])
    cv.ell(21.5, 27, 16, 5, R['stone'][4]); cv.ell(21.5, 27, 13, 3.4, R['water'][0]); cv.rect(7, 8, 3, 20, R['wood'][3]); cv.rect(34, 8, 3, 20, R['wood'][3]); cv.poly([(2, 10), (22, 1), (42, 10)], R['tile'][2]); cv.poly([(2, 10), (22, 1), (22, 10)], R['tile'][3]); cv.rect(8, 14, 28, 2, R['wood'][4]); cv.rect(21, 16, 1, 10, R['cream'][1]); o['sumur'] = shadow(soft_outline(cv, .22), 22, 46, 18, 4, 60)
    cv = Cv(18, 24); barrel(cv, 4, 6, '3f6fa0'); o['drum'] = shadow(soft_outline(cv, .22), 9, 20, 7, 2, 60)
    cv = Cv(34, 32); crate(cv, 3, 16, w=13, h=11); crate(cv, 17, 17, w=13, h=11); crate(cv, 9, 6, w=13, h=11); o['peti'] = shadow(soft_outline(cv, .22), 17, 28, 14, 3, 60)
    cv = Cv(44, 30)
    for k, (x, y) in enumerate(((10, 21), (20, 23), (31, 21), (15, 14), (26, 14), (20, 8))): palms.bunch(cv, x, y, 6.5, 6.5, R['fruit'], k)
    o['tumpuk_tbs'] = shadow(soft_outline(cv, .22), 21, 27, 19, 3, 60)
    # gerobak dorong
    cv = Cv(44, 32); wheel(cv, 30, 23, 6); cv.poly([(6, 8), (36, 8), (31, 20), (12, 20)], R['green'][2]); cv.rect(6, 8, 30, 2, R['green'][4]); cv.line(12, 20, 2, 14, R['wood'][4], 2); cv.rect(13, 20, 2, 8, R['metal'][1]); o['gerobak'] = shadow(soft_outline(cv, .22), 21, 28, 16, 3, 60)
    # jembatan (papan mendatar 32x32), rusak, dan dermaga
    cv = Cv(32, 32)
    for x in range(0, 32, 8): c = R['plank'][2 + (x // 8) % 2]; cv.rect(x, 0, 8, 32, c); cv.rect(x, 0, 1, 32, R['plank'][0]); cv.rect(x + 1, 0, 1, 32, R['plank'][4]); cv.px(x + 4, 4, R['metal'][1]); cv.px(x + 4, 27, R['metal'][1])
    o['papan_jembatan'] = cv
    cv = Cv(32, 26); cv.rect(0, 4, 32, 4, R['wood'][4]); cv.rect(0, 4, 32, 1, R['wood'][5]); cv.rect(0, 7, 32, 1, R['wood'][1]); [cv.rect(x, 2, 4, 22, R['wood'][3]) or cv.rect(x, 2, 1, 22, R['wood'][5]) for x in (2, 18)]; o['rel_jembatan'] = soft_outline(cv, .22)
    cv = Cv(32, 32)
    for x, y0, h in ((0, 0, 32), (8, 0, 12), (24, 18, 14)): cv.rect(x, y0, 7, h, R['plank'][2]); cv.rect(x, y0, 1, h, R['plank'][0]); cv.rect(x + 1, y0, 1, h, R['plank'][4])
    o['papan_rusak'] = soft_outline(cv, .22)
    cv = Cv(40, 36); cv.line(3, 30, 36, 8, rgb('e8a23a'), 5); cv.line(3, 8, 36, 30, rgb('e8a23a'), 5); [cv.line(3 + k * 10, 30 - k * 7, 7 + k * 10, 27 - k * 7, rgb('2c2a28'), 5) for k in range(4)]; o['palang'] = soft_outline(cv, .22)
    # perahu klotok
    cv = Cv(110, 52); cv.poly([(4, 24), (106, 20), (94, 42), (18, 44)], R['wood'][3]); cv.poly([(4, 24), (106, 20), (104, 25), (7, 29)], R['wood'][5]); cv.poly([(12, 38), (97, 35), (94, 42), (18, 44)], R['wood'][1]); cv.rect(34, 8, 40, 18, R['cream'][2]); cv.rect(34, 8, 40, 2, R['cream'][4]); cv.rect(30, 5, 48, 4, R['blue'][2]); cv.rect(30, 5, 48, 1, R['blue'][4]); [cv.rect(x, 13, 8, 7, rgb('35566a')) for x in (38, 50, 62)]; cv.rect(10, 33, 86, 2, rgb('d8483c')); o['klotok'] = soft_outline(cv, .22)
    # teratai, kayu apung
    cv = Cv(26, 14); cv.ell(8, 8, 6, 3.4, R['grass'][2]); cv.ell(18, 6, 5, 3, R['grass'][3]); cv.poly([(8, 8), (13, 5), (13, 9)], R['water'][1]); cv.ell(17, 5, 2, 1.8, rgb('f6b7cc')); cv.px(17, 4, rgb('fff2c0')); o['teratai'] = cv
    # tiang bendera, jemuran, bangku, kandang ayam, ayam
    cv = Cv(40, 78); cv.rect(8, 4, 2, 70, R['metal'][3]); cv.px(8, 3, rgb('f4c95d')); cv.rect(10, 6, 24, 8, rgb('d8322c')); cv.rect(10, 14, 24, 8, rgb('f7f4ec')); cv.rect(10, 13, 24, 1, rgb('b02824')); cv.rect(3, 71, 13, 4, R['stone'][3]); o['bendera'] = shadow(soft_outline(cv, .22), 9, 74, 9, 2, 60)
    cv = Cv(66, 40); cv.rect(3, 6, 3, 32, R['wood'][3]); cv.rect(60, 6, 3, 32, R['wood'][3]); cv.rect(4, 9, 58, 1, R['cream'][2])
    for x, w, h, c in ((9, 11, 15, 'd8553f'), (23, 9, 18, '4c8fb0'), (35, 12, 14, 'f2e4c0'), (50, 8, 16, '7fae52')): s = shade(c); cv.rect(x, 9, w, h, s[2]); cv.rect(x, 9, 2, h, s[3]); cv.rect(x + w - 2, 9, 2, h, s[1])
    o['jemuran'] = shadow(soft_outline(cv, .22), 33, 37, 29, 2, 40)
    cv = Cv(40, 22); cv.rect(3, 6, 34, 4, R['plank'][3]); cv.rect(3, 6, 34, 1, R['plank'][4]); cv.rect(6, 10, 3, 9, R['plank'][1]); cv.rect(31, 10, 3, 9, R['plank'][1]); o['bangku'] = shadow(soft_outline(cv, .22), 20, 18, 16, 2, 60)
    for f in (0, 1):
        cv = Cv(20, 18); cv.ell(9, 10, 5, 3.8, rgb('e9dcc0')); cv.ell(6, 9, 3, 3, rgb('c98a4a')); cv.poly([(2, 4), (6, 8), (4, 11)], rgb('4a2e26')); cv.ell(14, 6 + f * 5, 2.3, 2.3, rgb('e9dcc0')); cv.rect(13, 3 + f * 5, 3, 1, rgb('d8322c')); cv.px(17, 6 + f * 5, rgb('f0a93a')); cv.px(15, 6 + f * 5, INK); cv.rect(8, 14, 1, 3, rgb('e09a3a')); cv.rect(11, 14, 1, 3, rgb('e09a3a')); o[f'ayam{f}'] = shadow(soft_outline(cv, .25), 9, 16, 6, 1.6, 50)
    # petak sawah kecil sebagai hiasan desa
    cv = Cv(32, 32); cv.rect(0, 0, 32, 32, R['water'][2])
    for y in range(4, 32, 7):
        for x in range(3, 32, 6): cv.line(x, y + 3, x - 1, y - 2, R['grass'][3]); cv.line(x + 1, y + 3, x + 2, y - 2, R['grass'][4]); cv.px(x, y + 4, R['water'][0])
    o['padi'] = cv
    # barang hutan
    cv = Cv(22, 22); cv.ell(11, 11, 7, 8, rgb('d99a35')); cv.ell(9, 9, 4, 5, rgb('f2c25a')); [cv.rect(5 + (k % 2), 6 + k * 3, 11, 1, rgb('a8681f')) for k in range(4)]; cv.ell(12, 14, 1.6, 1.6, rgb('4a2a14')); o['madu'] = shadow(soft_outline(cv, .25), 11, 19, 7, 2, 50)
    cv = Cv(24, 18); [cv.poly([(4 + k * 6, 15), (6 + k * 6, 6 - k % 2 * 3), (10 + k * 6, 15)], ramp('9c5a1c d98f2e f7c860')[k % 3]) for k in range(3)]; o['damar'] = shadow(soft_outline(cv, .25), 12, 15, 9, 2, 50)
    cv = Cv(28, 22); [cv.d.ellipse([4 + k, 4 + k * 2, 22 - k, 16 + k // 2], outline=(*ramp('8a6a38 c29a56 e6c684')[k % 3], 255)) for k in range(4)]; o['rotan'] = shadow(soft_outline(cv, .25), 14, 18, 10, 2, 50)
    cv = Cv(26, 20); [cv.rect(x, y + 3, 3, 7, rgb('f2e6cc')) or cv.ell(x + 1, y + 2, 4, 3, rgb(c)) for x, y, c in ((6, 5, 'c8503c'), (15, 7, 'e08a4a'), (11, 2, 'a83a34'))]; o['jamur'] = shadow(soft_outline(cv, .25), 13, 17, 9, 2, 50)
    # sampah sungai, bibit pohon sempadan
    cv = Cv(24, 18); cv.rect(4, 8, 7, 5, rgb('d9e6ea')); cv.rect(4, 8, 7, 1, rgb('ffffff')); cv.rect(12, 5, 4, 9, rgb('4c9ac0')); cv.rect(13, 3, 2, 2, rgb('d8443a')); cv.rect(16, 10, 5, 4, rgb('c8a23a')); o['sampah'] = shadow(soft_outline(cv, .25), 12, 14, 9, 2, 50)
    cv = Cv(24, 30); cv.rect(11, 14, 2, 13, R['wood'][3]); rnd = random.Random(3); blob(cv, 12, 10, 8, 7, R['grass'], rnd); o['bibit_pohon'] = shadow(soft_outline(cv, .3), 12, 27, 7, 2, 50)
    # lubang tanam yang sudah disiapkan
    cv = Cv(40, 28); cv.ell(20, 20, 17, 7, R['soil'][2]); cv.ell(20, 19.5, 15, 5.6, R['soil'][3]); cv.ell(20, 20.5, 9, 3.4, R['soil'][0]); cv.ell(20, 21.5, 7.5, 2.2, R['soil'][1])
    for x, y in ((6, 19), (33, 21), (28, 15), (12, 24), (25, 25)): cv.rect(x, y, 2, 1, R['soil'][3])
    o['lubang'] = cv
    return o


# ------------------------------------------------------------------ ikon 24x24
def icons():
    o = {}

    def ic(name, fn, ol=True):
        cv = Cv(24, 24); fn(cv); o[name] = soft_outline(cv, .2) if ol else cv
    G, F = R['green'], R['fruit']
    W_ = R['wood']; M = R['metal']; C = R['cream']

    def bibit(col):
        def f(cv):
            cv.poly([(6, 14), (17, 14), (15, 21), (8, 21)], rgb('2a2b32')); cv.rect(6, 13, 12, 2, R['soil'][3]); rnd = random.Random(2)
            for a in (150, 30, 90): palms.frond(cv, 12, 13, math.radians(a), 9.5, 3, col, 2, rnd, .95, .3)
        return f
    def pohon_kecil(cv):
        cv.rect(11, 12, 2, 8, W_[3]); rnd = random.Random(3); blob(cv, 12, 8, 7, 6, R['grass'], rnd); cv.rect(8, 19, 8, 2, R['soil'][3])
    ic('bibit_pohon', pohon_kecil)
    ic('bibit_rakyat', bibit(R['frond'])); ic('bibit_unggul', bibit(palms.MUT['fresh'][0])); ic('bibit_tahan', bibit(R['frondold'])); ic('bibit_langit', bibit(palms.MUT['celestial'][0]))

    def sack(c, mark):
        def f(cv):
            s = shade(c); cv.poly([(5, 7), (18, 7), (19, 20), (4, 20)], s[2]); cv.rect(5, 7, 3, 13, s[3]); cv.rect(16, 8, 2, 12, s[1]); cv.poly([(7, 3), (16, 3), (14, 7), (9, 7)], s[3]); cv.rect(8, 6, 8, 1, rgb('8a4a2a')); cv.ell(11.5, 13.5, 3.4, 3.4, rgb(mark)); cv.ell(11, 13, 1.4, 1.4, mix(rgb(mark), (255, 255, 255), .5))
        return f
    ic('pupuk', sack('e9e2cc', '4f9a4a')); ic('pupuk_super', sack('f0c65a', 'c8483a')); ic('kernel', sack('b98a5a', '5a3420'))
    ic('kompos', sack('7a5a40', '8fbd60'))

    def bottle(c):
        def f(cv):
            s = shade(c); cv.rect(8, 8, 9, 13, s[2]); cv.rect(8, 8, 2, 13, s[3]); cv.rect(15, 8, 2, 13, s[1]); cv.rect(10, 3, 5, 5, C[3]); cv.rect(9, 12, 7, 5, C[4]); cv.rect(11, 13, 3, 3, rgb('c8483a'))
        return f
    ic('pestisida', bottle('4f9a7a')); ic('bbm', lambda cv: (cv.rect(5, 6, 13, 15, rgb('c8423a')), cv.rect(5, 6, 3, 15, rgb('e8705a')), cv.rect(15, 6, 3, 15, rgb('8a2a2a')), cv.rect(7, 3, 6, 3, rgb('8a2a2a')), cv.rect(14, 3, 4, 3, rgb('f0c65a')), cv.line(8, 10, 14, 17, rgb('8a2a2a')), cv.line(14, 10, 8, 17, rgb('8a2a2a'))))
    ic('nasi', lambda cv: (cv.poly([(4, 18), (12, 5), (20, 18)], R['grass'][1]), cv.poly([(4, 18), (12, 5), (12, 18)], R['grass'][2]), cv.rect(5, 18, 15, 2, R['grass'][0]), cv.ell(12, 14, 4, 3, C[4]), cv.px(11, 13, F[3]), cv.px(13, 14, F[3])))
    ic('kopi', lambda cv: (cv.rect(6, 9, 11, 10, C[3]), cv.rect(6, 9, 3, 10, C[4]), cv.rect(14, 9, 3, 10, C[2]), cv.rect(7, 9, 9, 2, rgb('4a2a1a')), cv.d.arc([15, 11, 20, 16], 270, 90, fill=(*C[2], 255), width=2), cv.rect(4, 19, 16, 2, C[1]), cv.px(10, 5, C[4]), cv.px(11, 4, C[4]), cv.px(13, 6, C[4])))
    ic('pisang', lambda cv: [cv.d.arc([3 + k * 2, 1 + k, 19 + k, 17 + k * 2], 20, 150, fill=(*rgb(c), 255), width=4) for k, c in enumerate(('c99a2a', 'e8c23f', 'f8e07a'))])
    for m, (_, fu) in palms.MUT.items():
        rp = fu or [palms.HUES[0][0], palms.HUES[0][2], palms.HUES[2][2], palms.HUES[3][2], palms.HUES[4][2], palms.HUES[5][3]]
        def f(cv, rp=rp, m=m):
            cv.rect(11, 2, 3, 5, W_[4]); palms.bunch(cv, 12, 13, 8.5 if m != 'giant' else 9.6, 8.2 if m != 'giant' else 9.2, rp, 5)
            if m == 'rainbow':
                A = cv.arr()
                for y in range(24):
                    for x in range(24):
                        if A[y, x, 3] and y > 5: h = palms.HUES[int((x + y) / 7) % 6]; l = int(A[y, x, :3].sum()); A[y, x, :3] = h[max(0, min(3, l // 190))]
                cv.setarr(A)
            if m in ('crystal', 'celestial', 'electric', 'golden'):
                for x, y in ((5, 6), (18, 9)): cv.rect(x, y - 2, 1, 5, (255, 255, 255)); cv.rect(x - 2, y, 5, 1, (255, 255, 255))
        ic('tbs_' + m, f)
    ic('cpo', lambda cv: (barrel(cv, 7, 5, 'e0862a'), cv.ell(12, 13, 2.4, 3, rgb('fbe08a'))))
    # alat
    ic('cangkul', lambda cv: (cv.line(5, 20, 17, 6, W_[4], 2), cv.poly([(14, 3), (21, 8), (17, 14), (13, 9)], M[2]), cv.line(14, 3, 21, 8, M[4])))
    ic('sabit', lambda cv: (cv.line(5, 20, 10, 14, W_[4], 3), cv.d.arc([5, 3, 20, 18], 190, 40, fill=(*M[3], 255), width=3), cv.d.arc([5, 3, 20, 18], 200, 330, fill=(*M[4], 255), width=1)))
    ic('gembor', lambda cv: (cv.rect(4, 9, 11, 10, rgb('4a9ab0')), cv.rect(4, 9, 3, 10, rgb('86c8d2')), cv.rect(12, 9, 3, 10, rgb('2f6e84')), cv.line(15, 15, 20, 8, rgb('4a9ab0'), 2), cv.rect(18, 6, 4, 3, rgb('86c8d2')), cv.d.arc([4, 3, 14, 13], 180, 360, fill=(*rgb('2f6e84'), 255), width=2)))
    ic('egrek', lambda cv: (cv.line(4, 21, 15, 8, W_[4], 2), cv.d.arc([10, 1, 21, 12], 160, 30, fill=(*M[4], 255), width=3)))
    ic('semprot', lambda cv: (cv.rect(5, 8, 10, 12, rgb('e8c23f')), cv.rect(5, 8, 3, 12, rgb('f8e48a')), cv.rect(12, 8, 3, 12, rgb('a8861f')), cv.rect(8, 5, 4, 3, M[1]), cv.line(15, 10, 20, 6, M[2], 2), [cv.px(21, 3 + k * 2, rgb('bfe9f0')) for k in range(3)]))
    ic('auto', lambda cv: (cv.poly([(5, 11), (8, 11), (8, 4), (11, 4), (11, 10), (18, 12), (18, 17), (15, 21), (9, 21)], C[4]), cv.rect(9, 21, 7, 1, C[2]), cv.line(11, 10, 11, 14, C[2]), cv.line(14, 11, 14, 14, C[2]), [cv.px(x, y, rgb('f4c95d')) for x, y in ((14, 3), (16, 5), (4, 5), (5, 3), (9, 1), (10, 1))]))
    ic('periksa', lambda cv: (cv.line(14, 14, 20, 20, W_[4], 3), cv.ell(10, 10, 7, 7, M[2]), cv.ell(10, 10, 5, 5, rgb('bfe6ea')), cv.line(7, 10, 10, 7, (255, 255, 255))))
    # status dan menu
    ic('koin', lambda cv: (cv.ell(12, 12, 8.6, 8.6, rgb('c98a1f')), cv.ell(11.5, 11.5, 7.4, 7.4, rgb('f4c33f')), cv.ell(11, 11, 5, 5, rgb('ffe07a')), cv.rect(9, 8, 2, 8, rgb('a86f14')), cv.rect(11, 8, 3, 1, rgb('a86f14')), cv.rect(14, 9, 1, 2, rgb('a86f14')), cv.rect(11, 11, 3, 1, rgb('a86f14')), cv.line(12, 12, 14, 15, rgb('a86f14'))))
    ic('energi', lambda cv: (cv.poly([(13, 2), (5, 13), (11, 13), (9, 22), (19, 10), (13, 10)], rgb('f4c33f')), cv.line(12, 4, 7, 12, rgb('fff0a8'))))
    ic('hati', lambda cv: (cv.ell(8, 9, 4.4, 4.4, rgb('d8483c')), cv.ell(15.5, 9, 4.4, 4.4, rgb('d8483c')), cv.poly([(4, 11), (19, 11), (12, 20)], rgb('d8483c')), cv.rect(6, 7, 3, 2, rgb('ffb0a0'))))
    ic('bintang', lambda cv: (cv.poly([(12, 2), (15, 9), (22, 9), (16, 14), (18, 21), (12, 17), (6, 21), (8, 14), (2, 9), (9, 9)], rgb('f4c33f')), cv.poly([(12, 2), (12, 17), (6, 21), (8, 14), (2, 9), (9, 9)], rgb('ffe27c'))))
    ic('tas', lambda cv: (cv.rect(5, 9, 14, 12, rgb('a86a3a')), cv.rect(5, 9, 3, 12, rgb('cc8f56')), cv.rect(16, 9, 3, 12, rgb('784624')), cv.d.arc([7, 2, 16, 14], 180, 360, fill=(*rgb('784624'), 255), width=2), cv.rect(5, 12, 14, 2, rgb('784624')), cv.rect(10, 11, 4, 5, rgb('f4c95d'))))
    def pohon(cv):
        palms.trunk(cv, 12, 12, 21, 4); rnd = random.Random(1)
        for a in (165, 15, 120, 60, 200, -20): palms.frond(cv, 12, 11, math.radians(a), 10, 5, R['frond'], 2, rnd, .8, .25)
        cv.ell(9.5, 13, 2, 2, F[3]); cv.ell(14.5, 13, 2, 2, F[3])
    ic('kebun', pohon)
    ic('pasar', lambda cv: ([cv.rect(3 + k * 3, 4, 3, 6, rgb('d8483c') if k % 2 == 0 else C[4]) for k in range(6)], cv.rect(5, 10, 14, 11, W_[4]), cv.rect(7, 12, 10, 5, W_[1]), cv.rect(5, 18, 14, 3, W_[3])))
    ic('dex', lambda cv: (cv.rect(4, 3, 16, 18, G[1]), cv.rect(4, 3, 3, 18, G[0]), cv.rect(17, 5, 2, 15, C[3]), palms.bunch(cv, 12, 12, 5, 5, palms.MUT['golden'][1], 2)))
    ic('usaha', lambda cv: (cv.rect(4, 9, 16, 12, C[2]), cv.rect(4, 9, 16, 1, C[4]), cv.poly([(2, 9), (12, 2), (21, 9)], R['tile'][3]), [cv.rect(6 + k * 5, 12, 3, 4, rgb('35566a')) for k in range(3)], cv.rect(10, 17, 4, 4, W_[3])))
    ic('pekerja', lambda cv: (cv.ell(12, 9, 4.6, 4.6, R['skin'][2]), cv.rect(6, 5, 13, 2, rgb('c89a2a')), cv.poly([(8, 5), (9, 1), (15, 1), (16, 5)], rgb('f4c33f')), cv.poly([(4, 21), (6, 15), (18, 15), (20, 21)], rgb('4c8f7a')), cv.px(10, 9, INK), cv.px(14, 9, INK)))
    ic('dokumen', lambda cv: (cv.rect(5, 2, 14, 20, C[4]), cv.rect(17, 2, 2, 20, C[2]), [cv.rect(7, 5 + k * 3, 9 - k % 2 * 3, 1, W_[3]) for k in range(4)], cv.ell(14, 17, 3, 3, rgb('d8483c'))))
    ic('piala', lambda cv: (cv.rect(7, 3, 10, 9, rgb('f4c33f')), cv.rect(7, 3, 3, 9, rgb('ffe99a')), cv.ell(12, 12, 5, 3.4, rgb('f4c33f')), cv.rect(11, 14, 2, 4, rgb('c98a1f')), cv.rect(7, 18, 10, 3, W_[2]), cv.d.arc([2, 3, 9, 11], 90, 270, fill=(*rgb('c98a1f'), 255), width=2), cv.d.arc([15, 3, 22, 11], 270, 90, fill=(*rgb('c98a1f'), 255), width=2)))
    ic('misi', lambda cv: (cv.rect(4, 4, 16, 16, C[3]), cv.rect(4, 4, 16, 2, C[4]), cv.rect(2, 3, 20, 3, C[1]), cv.rect(2, 18, 20, 3, C[1]), cv.rect(11, 8, 3, 6, rgb('d8483c')), cv.rect(11, 15, 3, 2, rgb('d8483c'))))
    ic('peta', lambda cv: (cv.poly([(2, 5), (8, 3), (15, 5), (21, 3), (21, 18), (15, 20), (8, 18), (2, 20)], R['grass'][3]), cv.poly([(8, 3), (15, 5), (15, 20), (8, 18)], R['grass'][2]), cv.line(3, 14, 20, 9, R['laterit'][3], 2), cv.line(16, 5, 13, 19, R['water'][3], 2), cv.ell(7, 9, 2, 2, rgb('d8483c'))))
    ic('atur', lambda cv: ([cv.rect(12 + round(8 * math.cos(k * math.pi / 4)) - 2, 12 + round(8 * math.sin(k * math.pi / 4)) - 2, 4, 4, M[2]) for k in range(8)], cv.ell(12, 12, 7, 7, M[2]), cv.ell(11, 11, 5, 5, M[3]), cv.ell(12, 12, 2.6, 2.6, M[0])))
    ic('simpan', lambda cv: (cv.rect(3, 3, 18, 18, R['blue'][2]), cv.rect(3, 3, 18, 2, R['blue'][3]), cv.rect(7, 3, 10, 7, C[4]), cv.rect(13, 4, 3, 5, R['blue'][1]), cv.rect(6, 13, 12, 8, C[3]), cv.rect(8, 15, 8, 1, C[0]), cv.rect(8, 18, 8, 1, C[0])))
    ic('tutup', lambda cv: (cv.line(6, 6, 17, 17, C[4], 3), cv.line(17, 6, 6, 17, C[4], 3)))
    ic('cek', lambda cv: (cv.line(4, 12, 9, 18, rgb('7fd06a'), 3), cv.line(9, 18, 19, 5, rgb('7fd06a'), 3)))
    ic('kunci', lambda cv: (cv.d.arc([7, 2, 16, 14], 180, 360, fill=(*M[3], 255), width=2), cv.rect(5, 10, 14, 11, rgb('d8a02f')), cv.rect(5, 10, 3, 11, rgb('f4c95d')), cv.rect(11, 14, 2, 4, W_[0])))
    ic('naik', lambda cv: (cv.poly([(12, 3), (20, 12), (15, 12), (15, 20), (9, 20), (9, 12), (4, 12)], rgb('7fd06a'))))
    ic('turun', lambda cv: (cv.poly([(12, 21), (20, 12), (15, 12), (15, 4), (9, 4), (9, 12), (4, 12)], rgb('e8604a'))))
    ic('bicara', lambda cv: (cv.rect(3, 4, 18, 12, C[4]), cv.poly([(7, 15), (13, 15), (7, 21)], C[4]), [cv.rect(7 + k * 4, 9, 2, 2, W_[2]) for k in range(3)]))
    ic('tidur', lambda cv: (cv.ell(10, 12, 8, 8, rgb('ffe27c')), cv.ell(14, 9, 7, 7, (0, 0, 0), 0), [cv.px(x, y, rgb('ffffff')) for x, y in ((17, 5), (20, 11), (16, 15))]))
    A = o['tidur'].arr()
    ic('air', lambda cv: (cv.ell(12, 15, 6, 6, rgb('4aa0d0')), cv.poly([(12, 2), (17, 12), (7, 12)], rgb('4aa0d0')), cv.line(9, 14, 10, 17, rgb('d0f0ff'), 2)))
    ic('subur', lambda cv: (cv.ell(12, 18, 9, 3.4, R['soil'][3]), cv.line(12, 17, 12, 7, R['grass'][2], 2), cv.ell(7.5, 8, 4, 2.8, R['grass'][3]), cv.ell(16.5, 6, 4, 2.8, R['grass'][4])))
    ic('gulma_i', lambda cv: [cv.line(12 + (k - 3) * 1.5, 20, 12 + (k - 3) * 3, 6 + abs(k - 3) * 2, R['grass'][1 + k % 4], 1) for k in range(7)])
    ic('hama_i', lambda cv: (cv.ell(12, 13, 6, 5, rgb('a8432f')), cv.ell(10.5, 11, 3, 2, rgb('e07a55')), cv.rect(12, 8, 1, 10, rgb('5a1f18')), [cv.line(12, 10 + k * 3, 3, 8 + k * 4, INK) or cv.line(12, 10 + k * 3, 21, 8 + k * 4, INK) for k in range(3)]))
    ic('kendaraan', lambda cv: (cv.rect(2, 9, 12, 8, C[2]), cv.poly([(14, 17), (14, 5), (18, 5), (21, 11), (21, 17)], C[3]), cv.rect(15, 7, 3, 4, rgb('5f8fa3')), wheel(cv, 6, 18, 3.4), wheel(cv, 17, 18, 3.4)))
    ic('seru', lambda cv: (cv.rect(9, 3, 6, 11, rgb('f4c33f')), cv.rect(9, 3, 2, 11, rgb('fff0a8')), cv.rect(9, 17, 6, 5, rgb('f4c33f'))))
    ic('tanya', lambda cv: (cv.d.arc([6, 2, 17, 13], 180, 90, fill=(*rgb('9fd8f0'), 255), width=4), cv.rect(10, 11, 4, 4, rgb('9fd8f0')), cv.rect(10, 18, 4, 4, rgb('9fd8f0'))))
    ic('daun', lambda cv: (cv.ell(12, 11, 8, 6, R['grass'][3]), cv.ell(10, 9, 5, 3, R['grass'][4]), cv.line(4, 19, 18, 7, R['grass'][0])))
    ic('rumah', lambda cv: (cv.rect(5, 11, 14, 10, R['plank'][3]), cv.poly([(2, 12), (12, 3), (21, 12)], R['zinc'][2]), cv.rect(10, 14, 5, 7, W_[2])))
    # cuaca
    sun = lambda cv, x=12, y=12, r=5: ([cv.line(x + math.cos(k * math.pi / 4) * (r + 2), y + math.sin(k * math.pi / 4) * (r + 2), x + math.cos(k * math.pi / 4) * (r + 4), y + math.sin(k * math.pi / 4) * (r + 4), rgb('f4b03f'), 2) for k in range(8)], cv.ell(x, y, r, r, rgb('f9cf4a')), cv.ell(x - 1, y - 1, r - 2, r - 2, rgb('fff0a0')))
    def cloud(cv, c='e4ecee', y=0): s = shade(c); cv.ell(8, 11 + y, 5, 4, s[2]); cv.ell(14, 9 + y, 5.5, 5, s[2]); cv.ell(18, 12 + y, 4, 3, s[2]); cv.rect(6, 11 + y, 13, 5, s[2]); cv.rect(6, 15 + y, 13, 1, s[1]); cv.ell(13, 7 + y, 3, 2, mix(s[2], (255, 255, 255), .6))
    def bulan(cv, x=11, y=12, r=8, bintang=True):
        cv.ell(x, y, r, r, rgb('f2dc8a')); cv.ell(x - 1, y - 1, r - 2, r - 2, rgb('fff0b4')); cv.ell(x + r * .5, y - r * .32, r - 1, r - 1, (0, 0, 0), 0)
        if bintang: [cv.px(*q, rgb('ffffff')) for q in ((18, 5), (17, 5), (19, 5), (18, 4), (18, 6), (21, 12), (16, 15))]
    ic('w_cerah', lambda cv: sun(cv)); ic('w_bulan', bulan); ic('w_kemarau', lambda cv: (sun(cv, 12, 9, 5), [cv.line(4 + k * 6, 20, 8 + k * 6, 20, R['laterit'][3], 2) for k in range(3)]))
    drops = lambda cv, n, c='5ab0e0': [cv.line(7 + k * 4, 16 + k % 2, 6 + k * 4, 19 + k % 2, rgb(c), 1) for k in range(n)]
    ic('w_hujan', lambda cv: (cloud(cv, 'c4d0d6', -3), drops(cv, 3))); ic('w_deras', lambda cv: (cloud(cv, '8494a2', -3), drops(cv, 4), [cv.line(5 + k * 5, 20, 4 + k * 5, 22, rgb('5ab0e0')) for k in range(4)]))
    ic('w_petir', lambda cv: (cloud(cv, '6a7486', -3), cv.poly([(13, 12), (8, 18), (12, 18), (10, 23), (17, 16), (13, 16)], rgb('ffe03f')))); ic('w_kabut', lambda cv: [cv.rect(3 + (k % 2) * 3, 5 + k * 4, 16, 2, mix(rgb('dfe8ea'), rgb('8fa3aa'), k * .15)) for k in range(4)])
    ic('w_mendung', lambda cv: (cloud(cv, '9aa8b2', -4), cloud(cv, 'c4d0d6', 2)))
    ic('w_angin', lambda cv: (cv.line(3, 9, 15, 9, rgb('d4e6ea'), 2), cv.d.arc([12, 3, 19, 10], 200, 90, fill=(*rgb('d4e6ea'), 255), width=2), cv.line(3, 14, 18, 14, rgb('a9c6ce'), 2), cv.d.arc([14, 14, 21, 21], 270, 150, fill=(*rgb('a9c6ce'), 255), width=2), cv.line(5, 18, 11, 18, rgb('d4e6ea'), 2)))
    for n in ('madu', 'damar', 'rotan', 'jamur'):
        src = all_cache()[n]; cv = Cv(24, 24); im = src.im.crop(src.im.getbbox()); cv.im.alpha_composite(im.crop((0, 0, min(24, im.width), min(24, im.height))), (max(0, (24 - im.width) // 2), max(0, (24 - im.height) // 2))); cv.d = ImageDraw.Draw(cv.im); o[n] = cv
    ic('mahkota', lambda cv: (cv.poly([(3, 7), (8, 12), (12, 4), (16, 12), (21, 7), (19, 19), (5, 19)], rgb('f4c33f')), cv.rect(5, 17, 15, 3, rgb('c98a1f')), cv.ell(12, 15, 1.6, 1.6, rgb('d8483c'))))
    return o


_c = {}
def all_cache():
    if not _c: _c.update(all_props())
    return _c


# ------------------------------------------------------------------ UI 9-irisan
def ui():
    o = {}
    G, C, W_ = R['green'], R['cream'], R['wood']

    def nine(w, h, fill, hi, lo, edge, r=3, inner=None):
        cv = Cv(w, h)
        cv.d.rounded_rectangle([0, 0, w - 1, h - 1], r, fill=(*edge, 255)); cv.d.rounded_rectangle([1, 1, w - 2, h - 2], max(0, r - 1), fill=(*lo, 255)); cv.d.rounded_rectangle([1, 1, w - 2, h - 3], max(0, r - 1), fill=(*hi, 255)); cv.d.rounded_rectangle([2, 2, w - 3, h - 4], max(0, r - 1), fill=(*fill, 255))
        if inner: cv.d.rounded_rectangle([3, 3, w - 4, h - 5], max(0, r - 1), outline=(*inner, 255))
        return cv
    # panel kertas berbingkai anyaman
    cv = Cv(48, 48); cv.d.rounded_rectangle([0, 0, 47, 47], 4, fill=(*INK, 255)); cv.d.rounded_rectangle([1, 1, 46, 46], 4, fill=(*G[1], 255)); cv.d.rounded_rectangle([1, 1, 46, 45], 4, fill=(*G[2], 255))
    for i in range(48):
        for (x, y) in ((i, 3), (i, 4), (i, 43), (i, 44), (3, i), (4, i), (43, i), (44, i)):
            if 5 <= i <= 42: cv.px(x, y, rgb('d9b45c') if (i // 2 + (x + y) % 2) % 2 else G[1])
    cv.rect(6, 6, 36, 36, G[0]); cv.rect(7, 7, 34, 34, C[3]); cv.rect(7, 7, 34, 1, C[4]); o['panel'] = cv
    o['gelap'] = nine(24, 24, rgb('1d3a35'), rgb('34584f'), rgb('112724'), INK, 4)
    o['kartu'] = nine(20, 20, rgb('f9f3dd'), rgb('ffffff'), rgb('c9b68e'), rgb('a08a62'), 3)
    o['kartu_mati'] = nine(20, 20, rgb('ddd2b4'), rgb('e6dcc0'), rgb('c2b490'), rgb('a99b78'), 3)
    o['kartu_pilih'] = nine(20, 20, rgb('fdf0b8'), rgb('fffbe0'), rgb('d9a83a'), rgb('9a6a1c'), 3)
    for n, (f, h, l) in {'tombol': ('3d8a5f', '69b483', '225840'), 'tombol_tekan': ('2f7350', '3d8a5f', '1d4c38'), 'tombol_sorot': ('4ba070', '86cf9c', '286a4b'), 'tombol_emas': ('e0a530', 'f9d56c', '9c661a'), 'tombol_emas_sorot': ('efb840', 'ffe48c', 'ac7420'), 'tombol_mati': ('8b9384', 'a4ab9b', '6a7166'), 'tombol_krem': ('efe0b8', 'fff8de', 'b79c68'), 'tombol_krem_sorot': ('fff0c8', 'ffffff', 'c8ab74'), 'tombol_merah': ('c4503f', 'e88068', '7d2c28')}.items():
        o[n] = nine(20, 20, rgb(f), rgb(h), rgb(l), INK, 4)
    o['tab'] = nine(20, 20, rgb('2a564b'), rgb('447a69'), rgb('183a33'), INK, 4); o['tab_aktif'] = nine(20, 20, C[3], C[4], C[1], INK, 4)
    o['bar_bg'] = nine(12, 10, rgb('22332f'), rgb('18241f'), rgb('3a4f48'), INK, 2)
    for n, c in {'bar_hijau': '6cc25a', 'bar_kuning': 'f0b83a', 'bar_biru': '4aa6d8', 'bar_merah': 'dc5a45', 'bar_ungu': '9a78d8'}.items():
        cv = Cv(8, 6); s = shade(c); cv.rect(0, 0, 8, 6, s[2]); cv.rect(0, 0, 8, 2, s[3]); cv.rect(0, 5, 8, 1, s[1]); o[n] = cv
    # kontrol sentuh
    def ring(d, f, e, a):
        cv = Cv(d, d); cv.ell(d / 2 - .5, d / 2 - .5, d / 2 - .5, d / 2 - .5, e, a); cv.ell(d / 2 - .5, d / 2 - .5, d / 2 - 3, d / 2 - 3, f, a); return cv
    cv = Cv(96, 96); cv.ell(47.5, 47.5, 47, 47, C[4], 120); cv.ell(47.5, 47.5, 44, 44, G[0], 105)
    for a in range(4): x, y = 47.5 + math.cos(a * math.pi / 2) * 36, 47.5 + math.sin(a * math.pi / 2) * 36; cv.ell(x, y, 2.5, 2.5, C[4], 190)
    o['joy_alas'] = cv
    cv = Cv(44, 44); cv.ell(21.5, 21.5, 21, 21, INK, 170); cv.ell(21.5, 21.5, 19.5, 19.5, C[2], 235); cv.ell(20.5, 19.5, 16, 15, C[3], 245); cv.ell(18, 16, 8, 6, C[4], 245); o['joy_knop'] = cv
    for n, c in (('btn_bulat', G), ('btn_emas', ramp('6a4214 a06a1c d99a2c f2be4c ffe08a'))):
        cv = Cv(56, 56); cv.ell(27.5, 27.5, 27, 27, INK, 215); cv.ell(27.5, 28.5, 25, 24.5, c[1], 235); cv.ell(27.5, 26, 24.5, 23, c[2], 235); cv.ell(27.5, 25, 23, 21, tuple((3 * a + b) // 4 for a, b in zip(c[2][:3], c[3][:3])), 235); cv.ell(27.5, 27, 23, 21, c[2], 235); o[n] = cv
    cv = Cv(48, 28); cv.ell(23.5, 13.5, 22, 12, (255, 255, 255), 255); cv.ell(23.5, 13.5, 20, 10, (0, 0, 0), 0)
    A = cv.arr(); ys, xs = np.mgrid[0:28, 0:48]; r = ((xs - 23.5) / 22) ** 2 + ((ys - 13.5) / 12) ** 2; r2 = ((xs - 23.5) / 19.6) ** 2 + ((ys - 13.5) / 9.8) ** 2
    ang = np.arctan2(ys - 13.5, xs - 23.5); A[...] = 0; A[(r <= 1) & (r2 > 1) & (np.sin(ang * 8) > -.3)] = (255, 246, 200, 255); o['sorot'] = cv.setarr(A)
    # cahaya lembut, tetes, kilau, awan
    n = 96; ys, xs = np.mgrid[0:n, 0:n]; d = np.sqrt((xs - n / 2 + .5) ** 2 + (ys - n / 2 + .5) ** 2) / (n / 2); A = np.zeros((n, n, 4), np.uint8); q = np.clip(1 - d, 0, 1) ** 1.7; q = np.floor(q * 9) / 9; A[..., 0] = 255; A[..., 1] = 226; A[..., 2] = 160; A[..., 3] = (q * 210).astype(np.uint8); o['cahaya'] = Cv(n, n).setarr(A)
    cv = Cv(7, 7); cv.rect(3, 0, 1, 7, (255, 255, 255)); cv.rect(0, 3, 7, 1, (255, 255, 255)); cv.rect(2, 2, 3, 3, (255, 255, 255)); o['kilau'] = cv
    cv = Cv(4, 4); cv.rect(0, 0, 4, 4, (255, 255, 255)); o['titik'] = cv
    cv = Cv(6, 4); cv.poly([(0, 2), (3, 0), (5, 1), (3, 3)], (255, 255, 255)); o['daun_kecil'] = cv
    cv = Cv(10, 10); cv.ell(4.5, 4.5, 4, 4, (255, 255, 255)); o['debu'] = cv
    cv = Cv(12, 16); cv.poly([(7, 0), (2, 8), (5, 8), (3, 15), (10, 6), (6, 6)], (255, 255, 255)); o['petir_kecil'] = cv
    cv = Cv(1, 1); cv.px(0, 0, (255, 255, 255)); 
    return o


if __name__ == '__main__':
    import sys
    p = all_cache(); sheet(list(p.values()), sys.argv[1] + '/props.png', 2, 11)
    sheet(list(icons().values()), sys.argv[1] + '/icons.png', 3, 16, '315a4d')
    sheet(list(ui().values()), sys.argv[1] + '/ui.png', 3, 8, '7a9a70')
