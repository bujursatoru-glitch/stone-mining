"""Adegan tidur 460x180 (isi utamanya 320 di tengah, sisanya untuk layar ponsel yang lebar): kamar kayu di malam hari, pemain berselimut sarung, dan empat bingkai napas."""
import math, random
import numpy as np
from PIL import Image
from px import *
import potret

W, H = 390, 180
KIRI = 70
JERAMI = ramp('6e4a22 93682f b98a42 d6ad5e ecca82 fae6b0')
DIND = ramp('2f2019 453025 5e4331 785840 927050 ab8a66')
KASUR = ramp('8f8471 b3a78f d0c5ac e6dcc6 f4eddc fdf9ee')
ULIN = ramp('1b1210 2c1e19 402c23 573d2f 705140 8a6750')


def derau(w, h, s, b):
    r = np.random.default_rng(b); g = r.random((h // s + 3, w // s + 3)); y, x = np.mgrid[0:h, 0:w] / s; yi, xi = y.astype(int), x.astype(int); fy, fx = y - yi, x - xi; fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    return (g[yi, xi] * (1 - fx) + g[yi, xi + 1] * fx) * (1 - fy) + (g[yi + 1, xi] * (1 - fx) + g[yi + 1, xi + 1] * fx) * fy


def kayu(A, x0, y0, x1, y1, R_, b, tegak=False, papan=22, dasar=2.6):
    """Papan kayu dengan serat, sambungan gelap, dan tepi atas yang terang."""
    w, h = x1 - x0, y1 - y0
    n = derau(h if tegak else w, w if tegak else h, 26, b); s = derau((h if tegak else w), (w if tegak else h) * 1, 5, b + 1)
    yy, xx = np.mgrid[0:(w if tegak else h), 0:(h if tegak else w)]
    k = yy // papan; q = yy % papan; rr = np.random.default_rng(b + 7).random(200)
    serat = np.sin(yy * 1.7 + n * 9 + k * 3) * .55 + (s - .5) * 1.1
    L = dasar + (rr[k] - .5) * 1.0 + serat * .55
    L[q == 0] = .3; L[q == 1] += 1.2; L[q == papan - 1] -= .9
    for i in range(int(k.max()) + 1):       # paku dan sambungan ujung
        c = int(rr[i + 40] * (h if tegak else w)); m = (k == i) & (xx == c); L[m] = .4; L[(k == i) & (xx == c + 1)] += .8
        for o in (-5, 5): L[(k == i) & (np.abs(xx - c - o) < 1) & (np.abs(q - papan // 2) < 1)] = .2
    if tegak: L = L.T
    A[y0:y1, x0:x1, :3] = np.array(R_)[np.clip(np.rint(L), 0, 5).astype(int)]; A[y0:y1, x0:x1, 3] = 255


def kamar():
    A = np.zeros((H, W, 4), np.uint8)
    D = np.zeros((H, KIRI + W, 4), np.uint8); kayu(D, 0, 0, KIRI + W, 176, DIND, 3); A[:] = D[:, KIRI:]
    # jendela: lubang dibiarkan tembus pandang untuk langit
    jx0, jy0, jx1, jy1 = 172, 14, 252, 84
    A[jy0 - 6:jy1 + 7, jx0 - 6:jx1 + 6, :3] = ULIN[3]; A[jy0 - 6:jy0 - 4, jx0 - 6:jx1 + 6, :3] = ULIN[5]; A[jy0 - 6:jy1 + 7, jx0 - 6:jx0 - 5, :3] = ULIN[4]; A[jy1 + 5:jy1 + 7, jx0 - 6:jx1 + 6, :3] = ULIN[1]; A[jy1:jy1 + 5, jx0 - 9:jx1 + 9, :3] = ULIN[4]; A[jy1, jx0 - 9:jx1 + 9, :3] = ULIN[5]; A[jy1 + 5, jx0 - 9:jx1 + 9, :3] = ULIN[0]
    A[jy0:jy1, jx0:jx1] = 0
    A[jy0:jy1, 210:214] = (*ULIN[3], 255); A[jy0:jy1, 210:211] = (*ULIN[5], 255); A[46:49, jx0:jx1] = (*ULIN[3], 255); A[46:47, jx0:jx1] = (*ULIN[5], 255)
    A[jy0:jy0 + 2, jx0:jx1] = (*ULIN[0], 255); A[jy0:jy1, jx0:jx0 + 1] = (*ULIN[0], 255)
    cv = Cv(W, H).setarr(A)
    # tirai tersampir di kedua sisi
    for sx, d in ((jx0 - 3, 1), (jx1 + 2, -1)):
        for i in range(20):
            x = sx + d * i; yb = jy1 - 6 - int(max(0, i - 4) ** 1.55); c = [rgb(q) for q in ('8d5a45', 'b57a58', 'd59d72', 'e9bd8f')][(i * 5 // 6 + (i // 3)) % 4]
            cv.rect(x, jy0 - 4, 1, max(8, yb - jy0), c)
            for y in range(jy0 + 2, max(jy0 + 6, yb), 9): cv.px(x, y + (i % 3), rgb('f6e2bd'))
    cv.rect(jx0 - 12, jy0 - 7, jx1 - jx0 + 24, 2, ULIN[1]); cv.rect(jx0 - 12, jy0 - 8, jx1 - jx0 + 24, 1, ULIN[4])
    # caping tergantung, kalender, rak dengan radio dan lampu minyak
    cx, cy = 118, 40
    for y in range(-18, 19):
        for x in range(-18, 19):
            r = math.hypot(x, y)
            if r <= 18: k = 3.4 - x * .05 - y * .05 + .9 * math.sin(r * 1.5) * .5 + (.7 if int(math.degrees(math.atan2(y, x)) / 15) % 2 else 0) - (1.6 if r > 16.8 else 0); cv.px(cx + x, cy + y, JERAMI[int(min(5, max(0, k)))])
    cv.ell(cx, cy, 2, 2, JERAMI[1]); cv.rect(cx, cy - 20, 1, 3, INK)
    cv.rect(60, 22, 26, 34, rgb('d8cdb4')); cv.rect(60, 22, 26, 8, rgb('b84f3f')); cv.rect(60, 55, 26, 1, rgb('9c907a')); cv.rect(72, 19, 2, 3, INK)
    for j in range(4):
        for i in range(5): cv.rect(63 + i * 4, 33 + j * 5, 2, 2, rgb('6b5844') if (i + j) % 6 else rgb('b84f3f'))
    cv.rect(266, 62, 46, 4, ULIN[4]); cv.rect(266, 62, 46, 1, ULIN[5]); cv.rect(266, 66, 46, 1, INK); cv.poly([(270, 67), (274, 67), (270, 74)], ULIN[2]); cv.poly([(306, 67), (310, 67), (310, 74)], ULIN[2])
    cv.rect(270, 47, 20, 15, rgb('7a4a30')); cv.rect(270, 47, 20, 1, rgb('b07a4e')); cv.ell(276, 55, 4, 4, rgb('3a2a22')); cv.ell(276, 55, 2.4, 2.4, rgb('5e4a3a')); cv.rect(282, 50, 6, 4, rgb('e6d9a8')); cv.rect(283, 57, 1, 2, C_ := rgb('e6d9a8')); cv.rect(286, 57, 1, 2, C_); cv.line(289, 47, 295, 36, rgb('b0b4b8'))
    cv.rect(299, 56, 8, 6, rgb('9a7a34')); cv.rect(300, 54, 6, 2, rgb('dcb04a')); cv.ell(303, 48, 3.6, 5.6, rgb('ffe9a8')); cv.ell(303, 49, 1.6, 3.2, rgb('ff9d3a')); cv.rect(301, 41, 4, 2, rgb('8a641f'))
    # ranjang: papan kepala, kasur, dan rangka depan
    A = cv.arr(); kayu(A, 14, 66, 34, 172, ULIN, 21, True, 20, 3.0); kayu(A, 34, 152, W, 172, ULIN, 23, False, 20, 3.0); cv.setarr(A)
    cv.rect(12, 62, 24, 6, ULIN[4]); cv.rect(12, 62, 24, 1, ULIN[5]); cv.rect(12, 67, 24, 1, INK); cv.rect(34, 68, 2, 84, ULIN[0])
    n = derau(W, H, 9, 31)
    for y in range(124, 154):
        for x in range(36, W): k = 3.6 - (y - 124) * .06 + (n[y, x] - .5) * 1.6 - (1.5 if y > 150 else 0); cv.px(x, y, KASUR[int(min(5, max(0, round(k))))])
    # bantal
    for y in range(86, 128):
        for x in range(38, 112):
            u, v = (x - 75) / 37, (y - 107) / 20; r = abs(u) ** 3 + abs(v) ** 3
            if r < 1: k = 4.4 - v * 1.5 - max(0, r - .7) * 5 + (n[y, x] - .5) * 1.4 - 1.5 * math.exp(-((x - 84) / 15) ** 2 - ((y - 104) / 13) ** 2); cv.px(x, y, KASUR[int(min(5, max(0, round(k))))])
    # papan kaki ranjang dan kemeja yang digantung di paku
    A = cv.arr(); kayu(A, 352, 104, 368, 172, ULIN, 29, True, 16, 3.0); A[104:176, 368:] = D[104:176, KIRI + 368:]; cv.setarr(A)
    cv.rect(350, 100, 20, 5, ULIN[4]); cv.rect(350, 100, 20, 1, ULIN[5]); cv.rect(350, 105, 20, 1, INK)
    cv.rect(0, 172, W, 8, ULIN[0]); cv.rect(0, 172, W, 1, INK)
    # sambungan kiri: dinding, pintu papan, dan kemeja di gantungan
    B = np.zeros((H, KIRI + W, 4), np.uint8); B[:, :KIRI] = D[:, :KIRI]; B[:, KIRI:] = cv.arr(); B[172:, :KIRI] = (*ULIN[0], 255); B[172, :KIRI] = (*INK[:3], 255)
    kayu(B, 0, 34, 34, 172, ULIN, 53, True, 11, 2.8); B[34:172, 34:38] = (*ULIN[4], 255); B[34:172, 34] = (*ULIN[1], 255); B[34:172, 37] = (*ULIN[0], 255); B[30:34, :38] = (*ULIN[4], 255); B[30, :38] = (*ULIN[5], 255); B[34, :34] = (*ULIN[0], 255)
    c = Cv(KIRI + W, H).setarr(B); c.rect(28, 104, 3, 5, rgb('dcb04a')); c.rect(28, 108, 3, 1, rgb('8a641f'))
    baju = [rgb(q) for q in ('2c4a42', '3f6659', '52806f', '6b9a86')]
    for y in range(52, 92):
        w = 9 if y > 60 else 7 + (y - 52) // 4
        for x in range(-w, w + 1): c.px(54 + x, y, baju[max(0, min(3, 2 + (x < -4) - (x > 4) - ((x + y // 9) % 6 == 0)))])
    for y in range(56, 76):
        for s in (-1, 1): [c.px(54 + s * (10 + (y - 56) // 7 + q), y, baju[1 if s > 0 else 2]) for q in range(4)]
    c.rect(53, 48, 2, 4, INK); c.rect(54, 54, 1, 36, baju[0]); [c.px(54, y, rgb('e6dcc0')) for y in range(60, 88, 7)]
    return c


def orang(f):
    """Kepala dari potret yang direbahkan, lalu selimut sarung yang naik turun mengikuti napas."""
    cv = Cv(W, H); p = potret.potret('petani', 'tidur').im.rotate(90, expand=False); cv.im.alpha_composite(p, (56, 56)); A = np.array(cv.im); A[:, 118:] = 0; A[:90, 100:] = 0; cv = Cv(W, H).setarr(A); napas = (0, 1.2, 2.2, 1.2)[f]; n = derau(W, H, 13, 41); n2 = derau(W, H, 30, 42)
    dasar = [rgb(c) for c in ('3c1418', '5a1d22', '7a2a2c', '96393a', 'b04c49', 'c96a60')]; garis = [rgb(c) for c in ('1c2436', '27344c', '354766', '475d80', '5d769a', '7d95b4')]; benang = [rgb(c) for c in ('8a6a3a', 'a88548', 'c6a25c', 'dcbc78', 'ecd49a', 'f7e8c0')]
    for x in range(112, 352):
        t = (x - 112) / 208.0
        dada = math.exp(-((t - .16) / .17) ** 2) * (15 + napas * 1.6); badan = 26 * (1 - .28 * t) + 5 * math.exp(-((t - .52) / .1) ** 2); kaki = 13 * math.exp(-((t - .9) / .055) ** 2)
        h = (dada + badan + kaki) * min(1.0, .72 + (x - 112) / 22 * .28); y0 = 126 - h; y1 = 158 + 3 * math.sin(x * .16) + 2 * math.sin(x * .07 + 1)
        for y in range(int(y0), int(y1)):
            v = (y - y0) / (y1 - y0); lip = math.sin(x * .11 + n2[y, x] * 7 + v * 1.2); k = 4.3 - v * 2.7 + lip * .75 * min(1, v * 2 + .2) + (n[y, x] - .5) * 1.3 - (1.2 if y >= int(y1) - 2 else 0) + (.9 if y < y0 + 2 else 0)
            a = (x + int(3 * math.sin(v * 3))) % 30; b = int(v * 74 + napas * .4) % 30; pal = dasar
            if 11 <= a <= 18 or 11 <= b <= 18: pal = garis
            if a in (14, 22, 8) or b in (14, 22, 8): pal = benang if (a in (14,) or b in (14,)) else garis
            cv.px(x, y, pal[int(min(5, max(0, round(k))))])
        cv.px(x, int(y0) - 1, INK); cv.px(x, int(y1), INK)
        if x < 121:      # lipatan tepi selimut
            for y in range(int(y0), int(y1)): cv.px(x, y, KASUR[int(min(5, max(0, round(4.2 - (y - y0) / (y1 - y0) * 2.4 + (n[y, x] - .5)))))])
    for y in range(int(126 - 30), 158):
        if cv.get(112, y)[3]: cv.px(111, y, INK)
    return cv


def semua():
    return {'tidur/kamar': kamar(), **{f'tidur/orang/{f}': orang(f) for f in range(4)}}


if __name__ == '__main__':
    import sys
    d = semua(); k = Image.new('RGBA', (KIRI + W, H), (38, 52, 92, 255)); k.alpha_composite(d['tidur/kamar'].im); k.alpha_composite(d['tidur/orang/0'].im, (KIRI, 0)); k.convert('RGB').resize((k.width * 3, k.height * 3), 0).save(sys.argv[1])
