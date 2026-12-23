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
    # ukiran sulur khas Kalimantan untuk kepala jendela, dan pita kepala dari kayu gelap
    pola = ('..####....####..', '.#....#..#....#.', '#..##.#..#.##..#', '#.#...#..#...#.#', '#..###.##.###..#', '.#.....##.....#.', '..#####..#####..')
    m = Cv(16, 8)
    for y, b in enumerate(pola):
        for x, q in enumerate(b):
            if q == '#': m.px(x, y + 1, KUN[1])
    for y, b in enumerate(pola):
        for x, q in enumerate(b):
            if q == '#': m.px(x, y, KUN[4] if y < 2 else KUN[3])
    for x, y in ((7, 3), (8, 3), (7, 2), (8, 2)): m.px(x, y, rgb('c4422f'))
    o['motif'] = m
    h = Cv(32, 32); lapis(h, 0, 0, 32, 32, KAYU[1], 1); serat(h, 1, 2, 30, 26, KAYU[0], KAYU[2], 9, 1.1); h.rect(1, 0, 30, 1, KAYU[4]); h.rect(0, 29, 32, 1, KUN[2]); h.rect(0, 30, 32, 1, KUN[1]); h.rect(0, 31, 32, 1, KAYU[0]); o['kepala'] = h
    n = kotak(24, 22, KAYU[2], KUN[3], KAYU[0], INK, 2, 1); n.d.rectangle((2, 2, 21, 18), outline=(*KUN[2], 255)); o['nama'] = n
    for nm, f, te in (('tab_grup', KAYU[2], KAYU[4]), ('tab_grup_sorot', KAYU[3], KUN[3]), ('tab_grup_aktif', KUN[3], KUN[5])):
        o[nm] = kotak(20, 20, f, te, KAYU[0] if 'aktif' not in nm else KUN[1], INK, 2, 2)
    o['pilihan'] = kotak(20, 20, KERTAS[4], KERTAS[5], KERTAS[1], KUN[1], 2, 2); o['pilihan_sorot'] = kotak(20, 20, rgb('ffe9a8'), KERTAS[5], KUN[3], KUN[0], 2, 2)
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
    BR, KN, HJ, MR, PT, HT = rgb('3a7fae'), rgb('dcab45'), rgb('3a8064'), rgb('c4422f'), rgb('fdf8e8'), rgb('2a2320')
    ic('klakson', lambda c: (c.poly([(3, 9), (8, 9), (15, 4), (15, 19), (8, 14), (3, 14)], KN), c.rect(3, 9, 5, 1, KUN[5]), c.poly([(8, 9), (15, 4), (15, 6), (8, 10)], KUN[5]), c.line(18, 8, 20, 6, PT, 2), c.line(18, 12, 21, 12, PT, 2), c.line(18, 16, 20, 18, PT, 2)))
    ic('keluar', lambda c: (c.rect(3, 3, 11, 18, W[2]), c.rect(4, 4, 9, 16, W[4]), c.rect(11, 11, 1, 3, KN), c.rect(13, 10, 6, 4, HJ), c.poly([(18, 7), (23, 12), (18, 17)], HJ), c.rect(13, 10, 6, 1, LUMUT[5])))
    ic('sekolah', lambda c: (c.poly([(12, 2), (22, 9), (2, 9)], MR), c.rect(4, 9, 16, 12, C[3]), c.rect(4, 9, 16, 1, C[4]), c.rect(10, 14, 4, 7, W[2]), c.rect(6, 12, 3, 3, BR), c.rect(15, 12, 3, 3, BR), c.ell(12, 7, 1.6, 1.6, PT)))
    ic('kesehatan', lambda c: (c.rect(3, 3, 18, 18, PT), c.rect(3, 19, 18, 2, C[2]), c.rect(10, 5, 4, 13, MR), c.rect(6, 9, 12, 5, MR), c.rect(10, 5, 4, 1, rgb('e58f75'))))
    ic('polisi', lambda c: (c.poly([(12, 2), (21, 5), (20, 14), (12, 22), (4, 14), (3, 5)], rgb('2f4f7c')), c.poly([(12, 4), (18, 6), (17, 13), (12, 18), (7, 13), (6, 6)], rgb('4b78ad')), c.poly([(12, 6), (13.4, 9.6), (17, 10), (14.2, 12.2), (15, 15.6), (12, 13.6), (9, 15.6), (9.8, 12.2), (7, 10), (10.6, 9.6)], KN)))
    ic('pemadam', lambda c: (c.ell(12, 10, 9, 7, MR), c.rect(2, 12, 20, 4, rgb('8a2a20')), c.rect(3, 12, 18, 1, rgb('e58f75')), c.poly([(12, 4), (15, 9), (12, 14), (9, 9)], KN), c.ell(8, 7, 2.4, 1.6, rgb('e58f75')), c.rect(6, 16, 12, 3, HT)))
    ic('kopdes', lambda c: (c.poly([(3, 9), (6, 3), (18, 3), (21, 9)], MR), c.poly([(8, 9), (9, 3), (15, 3), (16, 9)], PT), c.rect(4, 9, 16, 12, W[4]), c.rect(4, 9, 16, 1, W[5]), c.rect(6, 12, 6, 5, rgb('9fd0ea')), c.rect(14, 12, 4, 9, W[2]), c.rect(3, 20, 18, 2, S[2])))
    ic('mbg', lambda c: (c.rect(3, 8, 18, 12, M[3]), c.rect(3, 8, 18, 1, M[4]), c.rect(3, 18, 18, 2, M[1]), c.rect(5, 10, 6, 7, PT), c.ell(8, 13, 2.4, 2, C[2]), c.rect(13, 10, 6, 3, rgb('6cb45a')), c.rect(13, 14, 3, 3, rgb('d9742f')), c.rect(17, 14, 2, 3, rgb('c8503c')), c.line(8, 5, 9, 3, PT), c.line(12, 6, 13, 3, PT), c.line(16, 5, 17, 3, PT)))
    ic('kerja', lambda c: (c.line(5, 20, 14, 9, W[4], 3), c.poly([(10, 3), (20, 9), (18, 13), (8, 7)], M[2]), c.line(10, 3, 20, 9, M[4]), c.line(19, 20, 9, 10, M[3], 2), c.ell(19, 20, 2.4, 2.4, M[2])))
    ic('lonceng', lambda c: (c.poly([(8, 5), (16, 5), (18, 16), (6, 16)], KN), c.rect(4, 16, 16, 3, KUN[2]), c.poly([(8, 5), (10, 5), (9, 16), (6, 16)], KUN[5]), c.ell(12, 20, 2, 2, KUN[1]), c.rect(11, 2, 2, 3, KUN[2])))
    ic('kalender', lambda c: (c.rect(3, 4, 18, 17, PT), c.rect(3, 4, 18, 5, MR), c.rect(3, 4, 18, 1, rgb('e58f75')), c.rect(7, 2, 2, 4, M[2]), c.rect(15, 2, 2, 4, M[2]), [c.rect(5 + (i % 4) * 4, 11 + (i // 4) * 3, 2, 2, KN if i == 6 else C[2]) for i in range(11)]))
    ic('kamera', lambda c: (c.rect(2, 7, 20, 13, HT), c.rect(2, 7, 20, 1, M[2]), c.rect(8, 4, 8, 4, HT), c.ell(12, 13, 5, 5, M[2]), c.ell(12, 13, 3.6, 3.6, rgb('24506a')), c.ell(11, 12, 1.4, 1.4, rgb('9fd0ea')), c.rect(18, 9, 2, 2, KN)))
    ic('percaya', lambda c: (c.poly([(12, 2), (20, 5), (19, 14), (12, 21), (5, 14), (4, 5)], rgb('5aa9dc')), c.poly([(12, 4), (12, 18), (7, 13), (6, 6)], rgb('9fd0ea')), c.line(8, 11, 11, 14, PT, 2), c.line(11, 14, 17, 7, PT, 2)))
    ic('makan', lambda c: (c.ell(12, 14, 9, 6, PT), c.ell(12, 13, 7, 4.4, C[2]), c.ell(12, 11, 5, 3.4, PT), c.ell(9, 13, 2, 1.4, rgb('6cb45a')), c.ell(15, 13, 2, 1.4, MR), c.line(10, 6, 11, 3, PT), c.line(14, 6, 15, 3, PT)))
    ic('tinju', lambda c: (c.ell(13, 9, 8, 7, MR), c.ell(6, 11, 3.4, 4, rgb('9f3224')), c.rect(8, 14, 11, 4, MR), c.rect(8, 17, 11, 4, PT), c.rect(8, 19, 11, 1, C[2]), c.ell(11, 6, 3, 2, rgb('e8795a'))))
    ic('tambang', lambda c: (c.poly([(2, 20), (8, 9), (13, 14), (17, 8), (22, 20)], HT), c.poly([(8, 9), (10, 12), (6, 17), (4, 17)], rgb('4a443a')), c.line(5, 15, 15, 5, W[4], 2), c.d.arc([8, 1, 22, 15], 230, 40, fill=(*M[3], 255), width=2)))
    ic('apartemen', lambda c: (c.rect(5, 2, 14, 20, rgb('b9a58a')), c.rect(5, 2, 14, 1, C[4]), c.rect(5, 2, 1, 20, C[4]), [c.rect(7 + (i % 3) * 4, 4 + (i // 3) * 4, 2, 2, rgb('ffe07a') if i % 4 == 1 else rgb('3f6070')) for i in range(12)], c.rect(10, 19, 4, 3, W[2])))
    ic('kantor', lambda c: (c.rect(3, 6, 18, 15, rgb('6f8a8c')), c.rect(3, 6, 18, 1, rgb('b4d6da')), [c.rect(5 + (i % 4) * 4, 8 + (i // 4) * 4, 3, 2, rgb('b4d6da')) for i in range(8)], c.rect(10, 16, 4, 5, HT), c.rect(8, 2, 8, 4, rgb('4f6f86'))))
    ic('koran', lambda c: (c.rect(3, 4, 18, 17, PT), c.rect(5, 6, 14, 3, HT), c.rect(5, 11, 6, 6, M[2]), [c.rect(13, 11 + i * 2, 6, 1, C[1]) for i in range(4)], c.rect(5, 18, 14, 1, C[1])))
    ic('uang', lambda c: (c.rect(2, 6, 20, 12, rgb('5a9f6c')), c.rect(2, 6, 20, 1, rgb('8cc9a0')), c.rect(2, 17, 20, 1, rgb('2b6550')), c.ell(12, 12, 4, 4, rgb('8cc9a0')), c.ell(12, 12, 2, 2.6, rgb('2b6550')), c.rect(4, 8, 2, 2, PT), c.rect(18, 14, 2, 2, PT)))
    ic('demo', lambda c: (c.rect(3, 3, 18, 10, PT), c.rect(3, 3, 18, 1, MR), c.rect(5, 6, 14, 1, HT), c.rect(5, 9, 10, 1, HT), c.rect(6, 13, 2, 9, W[3]), c.rect(16, 13, 2, 9, W[3])))
    ic('banjir', lambda c: (c.poly([(12, 3), (20, 9), (4, 9)], MR), c.rect(6, 9, 12, 8, C[3]), c.rect(10, 11, 4, 6, W[2]), c.poly([(1, 14), (6, 12), (12, 15), (18, 12), (23, 14), (23, 22), (1, 22)], BR), c.line(2, 17, 7, 16, rgb('bfe3f8')), c.line(12, 19, 18, 18, rgb('bfe3f8'))))
    ic('koper', lambda c: (c.rect(3, 8, 18, 12, W[2]), c.rect(3, 8, 18, 1, W[4]), c.rect(3, 13, 18, 1, W[1]), c.rect(9, 5, 6, 3, W[1]), c.rect(10, 6, 4, 2, W[4]), c.rect(11, 12, 3, 3, KN)))
    ic('ikan', lambda c: (c.ell(10, 12, 8, 4.6, rgb('5aa9dc')), c.poly([(16, 12), (22, 7), (22, 17)], rgb('3a7fae')), c.ell(9, 14, 6, 2.2, rgb('bfe3f8')), c.rect(5, 10, 2, 2, HT), c.poly([(9, 8), (13, 4), (14, 9)], rgb('3a7fae'))))
    ic('garis_polisi', lambda c: (c.poly([(1, 7), (23, 11), (23, 16), (1, 12)], KN), [c.poly([(2 + i * 6, 7.4 + i), (5 + i * 6, 8 + i), (4 + i * 6, 12.6 + i), (1 + i * 6, 12 + i)], HT) for i in range(4)], c.rect(2, 3, 2, 18, M[2]), c.rect(20, 5, 2, 16, M[2])))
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
