"""Kulit antarmuka (kayu ulin, kuningan, kertas) dan ikon tambahan. Menimpa gambar bernama sama dari props.py."""
import math, random
import numpy as np
from PIL import Image, ImageDraw
from px import *
from props import shade, mix, wheel

KAYU = ramp('1b1412 2a1f1a 3b2b22 4d392c 64493a 7d5e49')
KUN = ramp('5e4215 8a641f b98a2e dcb04a f3d27a fff0b4')
LUMUT = ramp('16342b 1f4a3b 2b6550 3a8064 56a07c 8cc9a0')
KERTAS = ramp('a48d66 c7b286 dccaa2 ecdfbf f5ecd3 fdf8e8')


def bulat(w, h, potong=2):
    """Topeng kotak dengan sudut terpotong bertingkat, khas pixel art."""
    m = np.ones((h, w), bool)
    for i in range(potong):
        n = potong - i
        for a in (0, 1):
            for b in (0, 1): m[(i if a == 0 else h - 1 - i), (slice(0, n) if b == 0 else slice(w - n, w))] = False
    return m


def lapis(cv, x, y, w, h, c, potong=2, a=255):
    A = cv.arr(); m = bulat(w, h, potong); s = A[y:y + h, x:x + w]; s[m] = (*c[:3], a); return cv.setarr(A)


def serat(cv, x, y, w, h, c0, c1, benih, rapat=.5, tegak=False):
    r = random.Random(benih)
    for k in range(int((h if not tegak else w) * rapat)):
        if tegak:
            i = x + r.randrange(w); a = y + r.randrange(h); n = r.randrange(3, max(4, h // 2))
            for j in range(n):
                if a + j < y + h: cv.px(i, a + j, c0 if r.random() < .8 else c1)
        else:
            j = y + r.randrange(h); a = x + r.randrange(w); n = r.randrange(3, max(4, w // 2))
            for i in range(n):
                if a + i < x + w: cv.px(a + i, j, c0 if r.random() < .8 else c1)


def panel():
    cv = Cv(48, 48); lapis(cv, 0, 0, 48, 48, INK, 2); lapis(cv, 1, 1, 46, 46, KAYU[2], 2)
    serat(cv, 2, 2, 44, 5, KAYU[1], KAYU[3], 3, 1.2); serat(cv, 2, 41, 44, 5, KAYU[1], KAYU[3], 4, 1.2); serat(cv, 2, 2, 5, 44, KAYU[1], KAYU[3], 5, 1.2, True); serat(cv, 41, 2, 5, 44, KAYU[1], KAYU[3], 6, 1.2, True)
    cv.rect(3, 1, 42, 1, KAYU[5]); cv.rect(1, 3, 1, 42, KAYU[4]); cv.rect(3, 46, 42, 1, KAYU[0]); cv.rect(46, 3, 1, 42, KAYU[1])
    cv.rect(6, 6, 36, 36, KAYU[0]); cv.rect(7, 7, 34, 34, KERTAS[3]); cv.rect(7, 7, 34, 2, KERTAS[1]); cv.rect(7, 9, 34, 1, KERTAS[2]); cv.rect(7, 7, 1, 34, KERTAS[2]); cv.rect(8, 40, 33, 1, KERTAS[4])
    # siku kuningan di empat sudut
    for x, y, sx, sy in ((2, 2, 1, 1), (45, 2, -1, 1), (2, 45, 1, -1), (45, 45, -1, -1)):
        for i in range(8):
            for j in range(3):
                for a, b in ((i, j), (j, i)): cv.px(x + sx * a, y + sy * b, KUN[3] if j == 0 and sy > 0 else (KUN[2] if j < 2 else KUN[1]))
        cv.px(x + sx, y + sy, KUN[5]); cv.px(x + sx * 6, y + sy, KUN[0]); cv.px(x + sx, y + sy * 6, KUN[0])
    return cv


def kotak(w, h, isi, terang, gelap, tepi, potong=2, bibir=2, dalam=None, serat_=None):
    cv = Cv(w, h); lapis(cv, 0, 0, w, h, tepi, potong); lapis(cv, 1, 1, w - 2, h - 2, gelap, max(1, potong - 1)); lapis(cv, 1, 1, w - 2, h - 2 - bibir, isi, max(1, potong - 1))
    cv.rect(1 + potong, 1, w - 2 - potong * 2, 1, terang); cv.rect(1, 1 + potong, 1, h - 4 - bibir - potong, mix(isi, terang, .5))
    if dalam: cv.d.rectangle((3, 3, w - 4, h - 4 - bibir), outline=(*dalam, 255))
    return cv


def kulit():
    o = {'panel': panel()}
    g = kotak(24, 24, KAYU[1], KAYU[4], KAYU[0], INK, 2, 1); g.d.rectangle((3, 3, 20, 19), outline=(*KUN[1], 255))
    for x, y in ((3, 3), (20, 3), (3, 19), (20, 19)): g.px(x, y, KUN[4])
    o['gelap'] = g
    o['kartu'] = kotak(20, 20, KERTAS[4], KERTAS[5], KERTAS[1], KERTAS[0], 1, 1); o['kartu_mati'] = kotak(20, 20, KERTAS[2], KERTAS[3], KERTAS[1], mix(KERTAS[0], KERTAS[1], .5), 1, 1)
    o['kartu_pilih'] = kotak(20, 20, rgb('fdf0c0'), KERTAS[5], KUN[3], KUN[1], 1, 2)
    def tombol(n, f, t, l, tepi=INK):
        f, t, l = map(rgb, (f, t, l)); o[n] = kotak(20, 20, f, t, l, tepi, 2, 2)
        o[n + '_sorot'] = kotak(20, 20, mix(f, t, .35), mix(t, (255, 255, 255), .35), l, tepi, 2, 2)
        c = Cv(20, 20); lapis(c, 0, 1, 20, 19, tepi, 2); lapis(c, 1, 2, 18, 17, mix(f, l, .45), 1); c.rect(3, 2, 14, 2, l); o[n + '_tekan'] = c
    tombol('tombol', '3a8064', '7dbd97', '1f4a3b'); tombol('tombol_emas', 'dcab45', 'fbe08c', '8f661f'); tombol('tombol_krem', 'eadbb6', 'fff8e2', 'ac9668'); tombol('tombol_merah', 'b84f3f', 'e58f75', '6f2a24')
    o['tombol_mati'] = kotak(20, 20, rgb('968e7c'), rgb('aea692'), rgb('736b5b'), rgb('4a443a'), 2, 2)
    t = kotak(20, 20, KAYU[3], KAYU[5], KAYU[1], INK, 2, 2); o['tab'] = t; o['tab_sorot'] = kotak(20, 20, KAYU[4], KUN[3], KAYU[2], INK, 2, 2)
    o['tab_aktif'] = kotak(20, 20, KERTAS[4], KERTAS[5], KUN[3], KUN[0], 2, 2)
    # pita nama tempat
    cv = Cv(64, 22); cv.poly([(0, 4), (12, 4), (12, 20), (0, 20), (5, 12)], KUN[0]); cv.poly([(63, 4), (51, 4), (51, 20), (63, 20), (58, 12)], KUN[0]); lapis(cv, 8, 0, 48, 18, INK, 1); lapis(cv, 9, 1, 46, 16, KAYU[2], 1); cv.rect(10, 2, 44, 1, KUN[3]); cv.rect(10, 15, 44, 1, KUN[2]); o['pita'] = cv
    # bingkai potret dan lencana
    b = kotak(24, 24, rgb('5c8a86'), rgb('8fb8ae'), rgb('3a5f60'), INK, 2, 0); b.d.rectangle((1, 1, 22, 22), outline=(*KUN[2], 255)); b.d.rectangle((2, 2, 21, 21), outline=(*KUN[0], 255)); o['bingkai'] = b
    l = Cv(16, 16); l.ell(7.5, 7.5, 7.4, 7.4, INK); l.ell(7.5, 7.5, 6.4, 6.4, rgb('c94a35')); l.ell(6.5, 6, 4, 3, rgb('e8795a')); o['lencana'] = l
    o['bar_bg'] = kotak(12, 10, rgb('2a2320'), rgb('17110f'), rgb('4b3d34'), INK, 1, 1)
    # stempel untuk layar
    return o


def ikon():
    o = {}
    W, M, C, G, S = R['wood'], R['metal'], R['cream'], R['grass'], R['soil']

    def ic(n, f):
        cv = Cv(24, 24); f(cv); o[n] = soft_outline(cv, .2)
    ic('stempel', lambda c: (c.ell(12, 5, 4, 3.6, rgb('b9583f')), c.ell(11, 4, 2, 1.6, rgb('e2927a')), c.rect(10, 7, 4, 6, rgb('8a3a2c')), c.rect(5, 13, 14, 4, rgb('b9583f')), c.rect(5, 13, 14, 1, rgb('e2927a')), c.rect(4, 19, 16, 2, rgb('8a3a2c'))))
    def pohon(c):
        c.rect(11, 13, 3, 8, W[2]); c.rect(11, 13, 1, 8, W[3]); r = random.Random(4)
        for x, y, q in ((8, 10, 5), (16, 10, 5), (12, 7, 6)): c.ell(x, y, q, q * .85, R['forest'][2])
        for x, y, q in ((7, 9, 3), (15, 8, 3), (11, 5, 3.6)): c.ell(x, y, q, q * .7, R['forest'][3])
        for _ in range(10): c.px(5 + r.randrange(13), 3 + r.randrange(9), R['forest'][4])
        c.rect(6, 20, 13, 2, S[2])
    ic('pohon_hutan', pohon)
    ic('remaja', lambda c: (c.rect(4, 16, 8, 5, W[3]), c.ell(8, 16, 4, 1.7, W[5]), c.ell(8, 16, 2, .8, W[3]), c.line(16, 21, 16, 11, G[2], 2), c.ell(13, 10, 3.4, 2, G[3]), c.ell(19, 8, 3.4, 2, G[4]), c.ell(16, 6, 2, 3, G[4]), c.rect(12, 20, 9, 2, S[2])))
    ic('api', lambda c: (c.poly([(12, 1), (18, 10), (19, 16), (15, 21), (8, 21), (4, 16), (6, 9), (9, 12)], rgb('d9482f')), c.poly([(12, 7), (16, 14), (15, 20), (9, 20), (7, 15), (10, 15)], rgb('f2952f')), c.poly([(12, 13), (14, 17), (12, 20), (10, 18)], rgb('ffe07a'))))
    def pabrik(c):
        c.rect(3, 11, 18, 10, R['stone'][2]); c.rect(3, 11, 18, 1, R['stone'][4])
        for k in range(3): c.poly([(3 + k * 6, 11), (3 + k * 6, 7), (9 + k * 6, 11)], R['zinc'][2])
        c.rect(15, 2, 4, 9, rgb('b9583f')); c.rect(15, 4, 4, 1, C[3]); c.rect(15, 2, 1, 9, rgb('d98068')); c.ell(18, 1, 3, 1.6, C[2])
        for k in range(3): c.rect(5 + k * 5, 14, 3, 3, rgb('ffd76a'))
        c.rect(3, 19, 18, 2, R['stone'][1])
    ic('pabrik', pabrik)
    ic('jas_hujan', lambda c: (c.poly([(8, 3), (16, 3), (18, 7), (6, 7)], rgb('e6b93a')), c.poly([(5, 7), (19, 7), (22, 18), (18, 18), (18, 21), (6, 21), (6, 18), (2, 18)], rgb('e6b93a')), c.poly([(5, 7), (9, 7), (7, 21), (6, 21), (6, 18), (2, 18)], rgb('f8dc7c')), c.ell(12, 6, 3, 2.4, rgb('8a6218')), c.rect(12, 9, 1, 12, rgb('a87a20')), [c.px(13, 11 + k * 3, C[4]) for k in range(3)]))
    ic('kit_servis', lambda c: (c.rect(3, 9, 18, 12, rgb('b84f3f')), c.rect(3, 9, 18, 2, rgb('e58f75')), c.rect(3, 14, 18, 1, rgb('6f2a24')), c.d.arc([8, 3, 16, 13], 180, 360, fill=(*M[2], 255), width=2), c.rect(10, 13, 4, 4, KUN[3]), c.rect(3, 19, 18, 2, rgb('8a3a2c'))))
    ic('statistik', lambda c: (c.rect(3, 3, 18, 18, C[4]), c.rect(3, 3, 18, 2, C[3]), c.rect(5, 14, 3, 5, rgb('4aa6d8')), c.rect(10, 10, 3, 9, rgb('6cb45a')), c.rect(15, 7, 3, 12, rgb('dcab45')), c.rect(4, 19, 16, 1, W[2])))
    ic('karier', lambda c: (c.poly([(6, 1), (10, 1), (13, 10), (9, 11)], rgb('3a7fae')), c.poly([(18, 1), (14, 1), (11, 10), (15, 11)], rgb('b84f3f')), c.ell(12, 15, 6.4, 6.4, KUN[2]), c.ell(12, 14.6, 5, 5, KUN[4]), c.poly([(12, 10), (13.5, 13.5), (17, 14), (14, 16), (15, 19), (12, 17.5), (9, 19), (10, 16), (7, 14), (10.5, 13.5)], KUN[1])))
    ic('putusan', lambda c: (c.rect(11, 3, 2, 17, KUN[2]), c.rect(4, 5, 16, 2, KUN[3]), c.ell(12, 3, 2, 2, KUN[4]), c.line(5, 7, 2, 13, KUN[1]), c.line(5, 7, 8, 13, KUN[1]), c.line(19, 7, 16, 11, KUN[1]), c.line(19, 7, 22, 11, KUN[1]), c.poly([(1, 13), (9, 13), (7, 16), (3, 16)], KUN[3]), c.poly([(15, 11), (23, 11), (21, 14), (17, 14)], KUN[3]), c.rect(6, 20, 12, 2, W[3])))
    ic('timbang', lambda c: (c.rect(3, 17, 18, 4, M[1]), c.rect(3, 17, 18, 1, M[3]), c.rect(10, 8, 4, 9, M[2]), c.ell(12, 7, 6, 5.4, C[2]), c.ell(12, 7, 4.8, 4.2, C[4]), c.line(12, 8, 15, 4, rgb('c4382a')), c.rect(8, 6, 1, 1, INK), c.rect(16, 7, 1, 1, INK)))
    ic('lari', lambda c: (c.ell(14, 4, 2.6, 2.6, R['skin'][2]), c.poly([(9, 7), (15, 7), (14, 14), (10, 14)], rgb('4c8f7a')), c.line(14, 8, 19, 11, rgb('4c8f7a'), 2), c.line(10, 8, 6, 11, rgb('4c8f7a'), 2), c.line(13, 14, 17, 18, W[2], 3), c.line(11, 14, 6, 19, W[2], 3), c.line(2, 8, 5, 8, C[4]), c.line(1, 13, 5, 13, C[4])))
    ic('kombinasi', lambda c: (c.ell(8, 12, 6, 7, rgb('dcab45')), c.ell(16, 12, 6, 7, rgb('5aa9dc')), c.ell(12, 12, 2.4, 5, rgb('c9f0b0')), c.ell(6, 9, 2, 2, rgb('fbe08c')), c.ell(18, 9, 2, 2, rgb('bfe3f8'))))
    ic('jalan', lambda c: (c.poly([(9, 2), (15, 2), (21, 22), (3, 22)], S[1]), c.poly([(9, 2), (10, 2), (5, 22), (3, 22)], G[2]), c.poly([(15, 2), (14, 2), (19, 22), (21, 22)], G[2]), [c.rect(11, 4 + k * 5, 2, 3, C[4]) for k in range(4)]))
    ic('tutup', lambda c: (c.line(7, 7, 16, 16, C[4], 3), c.line(16, 7, 7, 16, C[4], 3)))
    return o


def kecil(cv, n=16):
    """Perkecil ikon dengan rata-rata luas, lalu kembalikan ke warna aslinya supaya tidak buram."""
    A = cv.arr().astype('float32'); al = A[..., 3:] / 255; pm = np.concatenate([A[..., :3] * al, al], -1)
    B = np.stack([np.asarray(Image.fromarray(pm[..., c]).resize((n, n), Image.BOX)) for c in range(4)], -1)
    a2 = B[..., 3]; rgb_ = B[..., :3] / np.maximum(a2[..., None], 1e-4); pal = np.unique(A[A[..., 3] > 200][:, :3], axis=0)
    rgb_ = pal[((rgb_[:, :, None] - pal[None, None]) ** 2).sum(-1).argmin(-1)]
    o = np.zeros((n, n, 4), 'uint8'); o[..., :3] = rgb_; o[..., 3] = (a2 > .42) * 255; return Cv(n, n).setarr(o)


def semua():
    return {**{'ui/' + k: v for k, v in kulit().items()}, **{'ikon/' + k: v for k, v in ikon().items()}}


if __name__ == '__main__':
    import sys
    a = semua(); im = Image.new('RGB', (900, 420), (86, 110, 90)); x = y = 8; t = 0
    for k, c in a.items():
        p = c.im.resize((c.w * 3, c.h * 3), 0)
        if x + p.width > 890: x = 8; y += t + 8; t = 0
        im.paste(p, (x, y), p); x += p.width + 8; t = max(t, p.height)
    im.save(sys.argv[1])
