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
    # ---------------------------------------------------------------- barang dan layanan baru
    ic('beras', lambda c: (c.poly([(6, 5), (18, 5), (21, 13), (19, 21), (5, 21), (3, 13)], PT), c.poly([(6, 5), (9, 5), (7, 21), (5, 21), (3, 13)], rgb('ffffff')), c.rect(7, 3, 10, 3, C[2]), c.rect(7, 11, 10, 6, HJ), c.line(12, 16, 12, 11, KN), c.line(10, 13, 12, 12, KN), c.line(14, 13, 12, 12, KN), c.rect(5, 20, 14, 1, C[2])))
    ic('sayur', lambda c: (c.poly([(9, 12), (15, 12), (14, 22), (10, 22)], rgb('d9e8b8')), c.ell(7, 9, 5, 5, rgb('3f8a48')), c.ell(17, 9, 5, 5, rgb('4f9f52')), c.ell(12, 6, 6, 5, rgb('6cb45a')), c.line(12, 14, 12, 4, rgb('bfe08a')), c.line(12, 9, 8, 6, rgb('bfe08a')), c.line(12, 9, 16, 6, rgb('bfe08a')), c.rect(9, 14, 6, 2, MR)))
    ic('telur', lambda c: (c.ell(8, 12, 5, 6.4, rgb('e8c39a')), c.ell(16, 12, 5, 6.4, rgb('f2d8b4')), c.ell(7, 9, 1.8, 2.2, PT), c.ell(15, 9, 1.8, 2.2, PT), c.poly([(2, 15), (22, 15), (20, 21), (4, 21)], rgb('9a8a72')), c.rect(3, 15, 18, 1, rgb('c9b89c'))))
    ic('buah', lambda c: (c.ell(8, 14, 6, 6, rgb('e0752f')), c.ell(6, 12, 2, 2, rgb('f6b878')), c.ell(16, 15, 5.6, 5.6, MR), c.ell(14, 13, 1.8, 1.8, rgb('ee8a72')), c.line(9, 8, 10, 4, W[3]), c.line(16, 9, 15, 5, W[3]), c.ell(13, 5, 3, 1.8, G[4])))
    ic('roti', lambda c: (c.poly([(3, 10), (6, 6), (18, 6), (21, 10), (21, 19), (3, 19)], rgb('b9793e')), c.poly([(3, 10), (6, 6), (18, 6), (21, 10)], rgb('dda05c')), c.line(7, 7, 6, 10, rgb('f2cd94')), c.line(12, 7, 11, 10, rgb('f2cd94')), c.line(17, 7, 16, 10, rgb('f2cd94')), c.rect(3, 18, 18, 1, rgb('8a5426'))))
    ic('es', lambda c: (c.poly([(5, 10), (19, 10), (17, 21), (7, 21)], rgb('cfeaf4')), c.poly([(5, 10), (8, 10), (9, 21), (7, 21)], PT), c.ell(12, 9, 6.6, 4, PT), c.ell(9, 7, 2.4, 2.2, rgb('e87a8c')), c.ell(14, 7, 2.6, 2.2, rgb('7fc46a')), c.ell(12, 5, 2.2, 2, KN), c.line(16, 6, 20, 1, MR, 2), c.rect(8, 15, 8, 3, rgb('e8a5b4'))))
    ic('obat', lambda c: (c.poly([(4, 14), (13, 5), (18, 10), (9, 19)], PT), c.poly([(4, 14), (8.5, 9.5), (13.5, 14.5), (9, 19)], MR), c.ell(6.6, 16.4, 3.5, 3.5, MR), c.ell(15.5, 7.5, 3.5, 3.5, PT), c.line(8, 12, 14, 6, rgb('ffffff')), c.ell(18, 18, 3.6, 3.6, KN), c.line(15, 18, 21, 18, KUN[1])))
    ic('vitamin', lambda c: (c.rect(7, 7, 10, 14, rgb('e0752f')), c.rect(7, 7, 2, 14, rgb('f6b878')), c.rect(6, 3, 12, 4, PT), c.rect(6, 6, 12, 1, C[2]), c.rect(7, 11, 10, 6, PT), c.ell(12, 14, 2.4, 2.4, rgb('6cb45a')), c.rect(7, 20, 10, 1, rgb('9a4a1c'))))
    ic('senter', lambda c: (c.poly([(2, 5), (9, 8), (9, 14), (2, 17)], rgb('ffe88a')), c.poly([(9, 7), (13, 8), (13, 14), (9, 15)], M[3]), c.rect(13, 9, 9, 4, HT), c.rect(13, 9, 9, 1, M[2]), c.rect(15, 8, 3, 1, MR), c.rect(20, 9, 2, 4, M[1])))
    ic('buku', lambda c: (c.poly([(4, 4), (18, 4), (20, 6), (20, 21), (4, 21)], HJ), c.rect(4, 4, 3, 17, LUMUT[1]), c.rect(7, 19, 12, 2, PT), c.rect(9, 7, 8, 5, KN), c.rect(9, 14, 8, 1, LUMUT[5]), c.rect(9, 16, 5, 1, LUMUT[5])))
    ic('pancing', lambda c: (c.line(3, 21, 17, 3, W[4], 2), c.line(17, 3, 20, 14, PT), c.d.arc([16, 13, 21, 19], 0, 200, fill=(*M[3], 255), width=1), c.ell(7, 15, 2.4, 2.4, M[2]), c.ell(7, 15, 1, 1, M[4]), c.ell(19, 9, 1.4, 1.8, MR)))
    ic('susu', lambda c: (c.poly([(7, 8), (12, 3), (17, 8)], rgb('bfe3f8')), c.rect(6, 8, 12, 13, PT), c.rect(6, 8, 3, 13, rgb('ffffff')), c.rect(6, 12, 12, 5, BR), c.rect(8, 13, 8, 1, PT), c.rect(6, 20, 12, 1, C[2])))
    ic('baju', lambda c: (c.poly([(8, 4), (16, 4), (22, 8), (20, 12), (17, 11), (17, 21), (7, 21), (7, 11), (4, 12), (2, 8)], HJ), c.poly([(8, 4), (7, 11), (4, 12), (2, 8)], LUMUT[4]), c.poly([(9, 4), (15, 4), (12, 8)], KERTAS[4]), c.rect(11, 9, 1, 11, LUMUT[1]), c.rect(14, 12, 2, 3, LUMUT[2])))
    ic('bus', lambda c: (c.rect(2, 5, 20, 13, BR), c.rect(2, 5, 20, 1, rgb('9fd0ea')), [c.rect(4 + i * 4, 7, 3, 4, rgb('d8eef8')) for i in range(4)], c.rect(2, 13, 20, 2, KN), c.ell(7, 18, 2.6, 2.6, HT), c.ell(17, 18, 2.6, 2.6, HT), c.ell(7, 18, 1, 1, M[3]), c.ell(17, 18, 1, 1, M[3])))
    ic('gunting', lambda c: (c.line(8, 14, 18, 2, M[3], 2), c.line(15, 14, 6, 2, M[4], 2), c.ell(6, 18, 3.6, 3.6, MR), c.ell(6, 18, 1.8, 1.8, KERTAS[2]), c.ell(17, 18, 3.6, 3.6, MR), c.ell(17, 18, 1.8, 1.8, KERTAS[2]), c.ell(12, 10, 1, 1, HT)))
    ic('jejak', lambda c: (c.ell(8, 15, 3, 4.4, W[2]), c.ell(8, 9, 2.4, 2.2, W[2]), c.ell(16, 10, 3, 4.4, W[3]), c.ell(16, 4, 2.4, 2.2, W[3])))
    ic('kotak', lambda c: (c.poly([(3, 8), (12, 4), (21, 8), (12, 12)], W[5]), c.poly([(3, 8), (12, 12), (12, 22), (3, 18)], W[4]), c.poly([(21, 8), (12, 12), (12, 22), (21, 18)], W[3]), c.poly([(7, 6), (10, 5), (18, 9), (16, 10)], KN), c.line(16, 10, 16, 14, KN, 2)))
    ic('jabat', lambda c: (c.poly([(1, 7), (7, 6), (14, 12), (12, 16), (1, 14)], HJ), c.poly([(23, 7), (17, 6), (10, 12), (12, 16), (23, 14)], BR), c.poly([(7, 8), (13, 7), (18, 13), (14, 17), (9, 15)], R['skin'][2]), c.line(10, 12, 14, 15, R['skin'][1]), c.line(9, 10, 12, 8, R['skin'][4])))
    ic('helm', lambda c: (c.ell(12, 13, 9, 8, KN), c.rect(2, 14, 20, 4, KUN[1]), c.rect(2, 14, 20, 1, KUN[5]), c.rect(10, 5, 4, 9, KUN[4]), c.ell(8, 9, 2, 1.6, KUN[5])))
    ic('sapu', lambda c: (c.line(17, 2, 10, 13, W[4], 2), c.poly([(7, 11), (14, 15), (12, 22), (2, 19)], rgb('d2a55c')), c.line(8, 13, 4, 19, rgb('8f6a30')), c.line(10, 14, 7, 20, rgb('8f6a30')), c.line(12, 15, 10, 21, rgb('8f6a30')), c.line(7, 11, 14, 15, MR, 2)))
    ic('batu_bata', lambda c: ([c.rect(3 + (j % 2) * -3 + i * 7, 6 + j * 5, 6, 4, rgb('b9583f')) for j in range(3) for i in range(4)], [c.rect(3 + (j % 2) * -3 + i * 7, 6 + j * 5, 6, 1, rgb('d98068')) for j in range(3) for i in range(4)]))
    ic('pajak', lambda c: (c.rect(4, 2, 16, 20, PT), c.rect(4, 2, 16, 4, HJ), c.rect(6, 8, 12, 1, C[1]), c.rect(6, 11, 12, 1, C[1]), c.rect(6, 14, 7, 1, C[1]), c.ell(16, 17, 3.4, 3.4, KN), c.rect(15, 16, 2, 2, KUN[1])))
    ic('perahu', lambda c: (c.poly([(1, 13), (23, 13), (19, 19), (5, 19)], W[3]), c.rect(1, 13, 22, 1, W[5]), c.rect(9, 6, 8, 7, C[3]), c.rect(8, 5, 10, 2, MR), c.rect(11, 8, 3, 3, BR), c.line(2, 21, 8, 21, BR), c.line(11, 22, 18, 22, BR)))
    # ---------------------------------------------------------------- tempat, kerja, dan kejadian
    ic('bumbu', lambda c: (c.ell(8, 14, 5, 5.6, PT), c.poly([(7, 9), (9, 9), (8, 4)], PT), c.line(8, 9, 6, 19, C[2]), c.line(9, 9, 11, 18, C[2]), c.poly([(13, 8), (17, 7), (21, 16), (20, 20), (17, 17)], MR), c.line(15, 8, 17, 4, HJ, 2), c.line(15, 10, 18, 16, rgb('ee8a72')), c.rect(3, 20, 18, 1, C[1])))
    ic('bekal', lambda c: (c.rect(3, 9, 18, 12, MR), c.rect(3, 9, 18, 1, rgb('ee8a72')), c.rect(3, 19, 18, 2, rgb('8f2a1e')), c.rect(5, 11, 14, 7, PT), c.ell(9, 14, 3, 2.4, rgb('ffffff')), c.ell(15, 13, 2.4, 1.8, KN), c.ell(15, 16, 2.4, 1.4, rgb('6cb45a')), c.d.arc([6, 2, 18, 14], 190, 350, fill=(*M[2], 255), width=2)))
    ic('pepes', lambda c: (c.poly([(2, 12), (7, 7), (18, 7), (22, 12), (18, 17), (7, 17)], rgb('5f8a3c')), c.poly([(2, 12), (7, 7), (18, 7), (22, 12)], rgb('83ae52')), c.line(7, 7, 7, 17, rgb('3f6428')), c.line(18, 7, 18, 17, rgb('3f6428')), c.line(9, 10, 16, 10, rgb('a9cc74')), c.line(9, 14, 16, 14, rgb('4a7430')), c.line(6, 5, 8, 19, W[4]), c.line(18, 5, 17, 19, W[4])))
    ic('apar', lambda c: (c.rect(8, 7, 8, 15, MR), c.rect(8, 7, 2, 15, rgb('ee8a72')), c.rect(14, 7, 2, 15, rgb('8f2a1e')), c.rect(9, 5, 6, 2, HT), c.rect(10, 3, 4, 2, M[3]), c.line(14, 3, 19, 5, HT, 2), c.line(19, 5, 19, 12, HT, 2), c.rect(18, 12, 3, 3, M[2]), c.rect(10, 11, 4, 5, PT)))
    ic('pohon', lambda c: (c.rect(11, 13, 3, 9, W[3]), c.rect(11, 13, 1, 9, W[4]), c.ell(12, 9, 9, 7, rgb('2f6a3e')), c.ell(10, 7, 6, 5, rgb('4a8f4f')), c.ell(8, 5, 3, 2.4, rgb('83bd62')), c.ell(16, 11, 4, 3, rgb('3f7f48')), c.rect(7, 21, 11, 1, rgb('6a4a2e'))))
    ic('istirahat', lambda c: (c.poly([(1, 10), (12, 2), (23, 10)], rgb('b98a4a')), c.poly([(1, 10), (12, 2), (12, 10)], rgb('d2a55c')), c.rect(3, 10, 2, 11, W[3]), c.rect(19, 10, 2, 11, W[3]), c.rect(3, 16, 18, 2, W[5]), c.rect(3, 18, 18, 1, W[2]), c.rect(8, 13, 7, 3, BR), c.rect(8, 13, 3, 3, PT)))
    ic('petunjuk', lambda c: (c.rect(11, 3, 2, 19, W[3]), c.rect(11, 3, 1, 19, W[5]), c.poly([(4, 5), (17, 5), (21, 8), (17, 11), (4, 11)], KN), c.rect(6, 7, 9, 1, HT), c.poly([(20, 13), (8, 13), (4, 15.5), (8, 18), (20, 18)], PT), c.rect(9, 15, 8, 1, HT)))
    ic('bantal', lambda c: (c.poly([(3, 7), (21, 7), (22, 10), (21, 18), (3, 18), (2, 10)], PT), c.poly([(3, 7), (21, 7), (20, 10), (4, 10)], rgb('ffffff')), c.rect(3, 16, 18, 2, C[2]), c.line(5, 12, 9, 14, C[2]), c.line(19, 12, 15, 14, C[2]), c.rect(2, 11, 1, 5, BR), c.rect(21, 11, 1, 5, BR)))
    ic('bola', lambda c: (c.ell(12, 12, 9.4, 9.4, PT), c.ell(10, 9, 5, 4, rgb('ffffff')), c.poly([(12, 8), (16, 11), (14, 15), (10, 15), (8, 11)], HT), c.line(12, 8, 12, 3, HT), c.line(16, 11, 21, 9, HT), c.line(14, 15, 17, 20, HT), c.line(10, 15, 7, 20, HT), c.line(8, 11, 3, 9, HT)))
    ic('bendera', lambda c: (c.rect(5, 2, 2, 20, M[3]), c.rect(5, 2, 1, 20, M[4]), c.poly([(7, 4), (14, 5), (21, 4), (21, 9), (14, 10), (7, 9)], MR), c.poly([(7, 9), (14, 10), (21, 9), (21, 14), (14, 15), (7, 14)], PT), c.rect(3, 21, 6, 1, HT)))
    ic('gosip', lambda c: (c.ell(6, 9, 3.4, 3.8, R['skin'][2]), c.poly([(1, 20), (3, 14), (9, 14), (11, 20)], MR), c.ell(18, 9, 3.4, 3.8, R['skin'][3]), c.poly([(13, 20), (15, 14), (21, 14), (23, 20)], BR), c.ell(6, 6, 3.6, 2.4, HT), c.ell(18, 6, 3.6, 2.4, W[2]), c.rect(10, 3, 5, 4, PT), c.rect(11, 4, 1, 1, HT), c.rect(13, 4, 1, 1, HT)))
    ic('teman', lambda c: (c.ell(8, 8, 3.6, 4, R['skin'][2]), c.poly([(2, 21), (4, 13), (12, 13), (14, 21)], HJ), c.ell(16, 9, 3.4, 3.8, R['skin'][3]), c.poly([(11, 21), (13, 14), (19, 14), (22, 21)], KN), c.ell(8, 5, 3.8, 2.4, HT), c.ell(16, 6, 3.6, 2.4, W[1])))
    ic('kerucut', lambda c: (c.poly([(10, 3), (14, 3), (19, 19), (5, 19)], rgb('e8752a')), c.poly([(10, 3), (12, 3), (9, 19), (5, 19)], rgb('f6a765')), c.poly([(8.6, 8), (15.4, 8), (16.6, 12), (7.4, 12)], PT), c.rect(3, 19, 18, 3, rgb('b8541c')), c.rect(3, 19, 18, 1, rgb('f6a765'))))
    ic('palu', lambda c: (c.line(6, 21, 14, 10, W[4], 3), c.line(5, 21, 13, 10, W[5]), c.poly([(8, 5), (13, 2), (21, 8), (18, 13), (15, 12)], M[2]), c.poly([(8, 5), (13, 2), (15, 4), (10, 7)], M[4])))
    ic('lapor', lambda c: (c.rect(4, 3, 16, 19, W[4]), c.rect(6, 5, 12, 15, PT), c.rect(9, 2, 6, 3, M[3]), c.rect(8, 8, 8, 1, C[1]), c.rect(8, 11, 5, 1, C[1]), c.poly([(17, 10), (23, 21), (11, 21)], KN), c.rect(16, 13, 2, 4, HT), c.rect(16, 18, 2, 2, HT)))
    ic('rapat', lambda c: (c.ell(12, 14, 9, 4, W[4]), c.ell(12, 13, 9, 4, W[5]), c.ell(5, 7, 2.6, 3, R['skin'][2]), c.ell(12, 5, 2.6, 3, R['skin'][3]), c.ell(19, 7, 2.6, 3, R['skin'][2]), c.rect(3, 9, 5, 3, HJ), c.rect(10, 7, 5, 3, MR), c.rect(17, 9, 5, 3, BR), c.rect(9, 12, 6, 2, PT), c.rect(11, 18, 2, 4, W[2])))
    ic('perban', lambda c: (c.poly([(3, 15), (15, 3), (21, 9), (9, 21)], rgb('e8c39a')), c.poly([(3, 15), (15, 3), (16, 4), (4, 16)], rgb('f6dcb8')), c.poly([(8, 11), (11, 8), (16, 13), (13, 16)], PT), c.rect(11, 11, 2, 2, MR), c.rect(7, 15, 1, 1, W[4]), c.rect(9, 17, 1, 1, W[4]), c.rect(15, 7, 1, 1, W[4]), c.rect(17, 9, 1, 1, W[4])))
    ic('jam', lambda c: (c.ell(12, 12, 9.6, 9.6, KUN[1]), c.ell(12, 12, 8, 8, PT), c.rect(12, 6, 1, 7, HT), c.line(12, 12, 16, 14, HT), c.rect(12, 4, 1, 1, MR), c.rect(12, 19, 1, 1, MR), c.rect(4, 12, 1, 1, MR), c.rect(19, 12, 1, 1, MR)))
    ic('mikrofon', lambda c: (c.ell(15, 8, 5, 5, M[2]), c.ell(14, 6, 2.4, 2, M[4]), c.line(11, 11, 4, 19, HT, 3), c.line(19, 5, 12, 12, M[1]), c.rect(8, 13, 3, 3, MR)))
    ic('truk', lambda c: (c.rect(1, 6, 14, 10, W[4]), c.rect(1, 6, 14, 1, W[5]), [c.ell(3 + i * 3, 6, 2, 2, rgb('b8402c')) for i in range(4)], c.poly([(15, 8), (20, 8), (23, 12), (23, 17), (15, 17)], KN), c.poly([(17, 9), (20, 9), (22, 12), (17, 12)], rgb('bfe3f8')), c.rect(1, 16, 22, 2, HT), c.ell(6, 18, 3, 3, HT), c.ell(18, 18, 3, 3, HT), c.ell(6, 18, 1.2, 1.2, M[3]), c.ell(18, 18, 1.2, 1.2, M[3])))
    ic('ambulans', lambda c: (c.rect(1, 6, 15, 12, PT), c.rect(1, 6, 15, 1, rgb('ffffff')), c.poly([(16, 8), (19, 8), (23, 13), (23, 18), (16, 18)], C[4]), c.poly([(17, 9), (19, 9), (21, 13), (17, 13)], rgb('9fd0ea')), c.rect(6, 8, 2, 6, MR), c.rect(4, 10, 6, 2, MR), c.rect(10, 4, 4, 2, BR), c.rect(1, 15, 22, 1, MR), c.ell(6, 18, 2.8, 2.8, HT), c.ell(18, 18, 2.8, 2.8, HT), c.ell(6, 18, 1, 1, M[3]), c.ell(18, 18, 1, 1, M[3])))
    ic('medali', lambda c: (c.poly([(6, 2), (11, 2), (14, 11), (10, 12)], MR), c.poly([(18, 2), (13, 2), (10, 11), (14, 12)], BR), c.ell(12, 16, 6, 6, KUN[1]), c.ell(12, 16, 4.8, 4.8, KN), c.ell(10, 14, 1.8, 1.6, KUN[5]), c.rect(11, 14, 2, 5, KUN[1])))
    ic('gergaji', lambda c: (c.poly([(2, 8), (16, 12), (16, 16), (2, 12)], M[3]), c.line(2, 8, 16, 12, M[4]), [c.rect(3 + i * 3, 12 + i * .8, 1, 2, M[1]) for i in range(5)], c.poly([(15, 9), (22, 11), (21, 19), (15, 17)], W[4]), c.poly([(17, 12), (20, 13), (19, 16), (17, 15)], KERTAS[2])))
    # sortir tandan, tempat sampah, murid, dan wajah gembira
    def tandan(warna, bercak=None):
        def f(c):
            import palms
            c.rect(11, 2, 3, 5, W[4]); palms.bunch(c, 12, 13, 8.6, 8.2, [rgb(w) for w in warna], 5)
            for x, y in bercak or (): c.ell(x, y, 1.6, 1.4, rgb(bercak_warna)); c.px(int(x), int(y) - 1, rgb('dfe6d0'))
        return f
    bercak_warna = '9fae8c'
    ic('tbs_matang', tandan(('5a1f16', '8c2f1c', 'b9432a', 'd9622f', 'f08c3c', 'ffc266')))
    ic('tbs_mentah', tandan(('15121c', '241d2e', '352a42', '4a3b58', '6b5878', '9a86a6')))
    ic('tbs_busuk', tandan(('2a2018', '40321f', '5a472a', '6f5a34', '8a7346', 'a8935e'), ((8, 11), (15, 15), (13, 9), (9, 17))))
    ic('tong', lambda c: (c.poly([(5, 8), (19, 8), (17, 22), (7, 22)], HJ), c.poly([(5, 8), (9, 8), (9.6, 22), (7, 22)], rgb('6fb07c')), c.rect(4, 5, 16, 3, rgb('2f6b48')), c.rect(4, 5, 16, 1, rgb('6fb07c')), c.rect(10, 3, 4, 2, rgb('2f6b48')), [c.rect(9 + i * 3, 11, 1, 9, rgb('2f6b48')) for i in range(3)]))
    ic('anak', lambda c: (c.poly([(5, 22), (7, 15), (17, 15), (19, 22)], PT), c.rect(11, 15, 2, 5, MR), c.ell(12, 9, 5.6, 6, R['skin'][3]), c.ell(12, 5.6, 6, 3.4, HT), c.rect(9, 9, 1, 2, HT), c.rect(14, 9, 1, 2, HT), c.rect(11, 12, 3, 1, rgb('a9452f'))))
    ic('senang', lambda c: (c.ell(12, 12, 9.6, 9.6, KUN[1]), c.ell(12, 12, 8.6, 8.6, KN), c.ell(10, 9, 5, 4, KUN[4]), c.rect(8, 9, 2, 3, HT), c.rect(14, 9, 2, 3, HT), c.poly([(7, 14), (17, 14), (14, 18), (10, 18)], HT), c.rect(9, 14, 6, 1, PT)))
    ic('ompreng', lambda c: (c.rect(2, 6, 20, 14, M[1]), c.rect(2, 6, 20, 13, M[4]), c.rect(4, 8, 8, 5, M[3]), c.ell(8, 10, 3, 2, PT), c.rect(13, 8, 7, 5, M[3]), c.ell(16, 10, 2.6, 1.8, rgb('d98a3c')), c.rect(4, 14, 5, 4, M[3]), c.rect(5, 15, 3, 2, HJ), c.rect(10, 14, 4, 4, M[3]), c.ell(12, 16, 1.6, 1.4, MR), c.rect(15, 14, 5, 4, M[3]), c.rect(16, 15, 3, 2, rgb('9fd0ea'))))
    ic('setop', lambda c: (c.rect(8, 12, 10, 7, R['skin'][3]), *[c.rect(x, y, 2, 13 - y, R['skin'][3]) for x, y in ((8, 5), (11, 3), (14, 4))], c.rect(17, 7, 2, 7, R['skin'][3]), c.line(5, 11, 8, 15, R['skin'][3], 3), c.rect(9, 15, 8, 1, R['skin'][2]), c.rect(11, 17, 6, 1, R['skin'][2]), c.rect(9, 19, 8, 4, KN)))
    ic('ember', lambda c: (c.d.arc([5, 2, 19, 16], 180, 360, fill=(*M[3], 255), width=1), c.poly([(5, 9), (19, 9), (17, 21), (7, 21)], BR), c.poly([(5, 9), (9, 9), (10, 21), (7, 21)], rgb('6fb0d6')), c.ell(12, 9, 7, 2.2, rgb('9fd8ee'))))
    ic('suara', lambda c: (c.poly([(4, 10), (9, 10), (17, 4), (17, 20), (9, 14), (4, 14)], MR), c.rect(4, 10, 3, 4, KN), c.rect(8, 14, 3, 6, HT), c.line(19, 9, 21, 7, KN, 1), c.line(19, 12, 22, 12, KN, 1), c.line(19, 15, 21, 17, KN, 1)))
    ic('tangga', lambda c: (c.line(7, 21, 9, 2, W[4], 2), c.line(16, 21, 14, 2, W[4], 2), *[c.rect(8, y, 8, 1, W[3]) for y in (5, 9, 13, 17)]))
    ic('tutup', lambda c: (c.line(7, 7, 16, 16, C[4], 3), c.line(16, 7, 7, 16, C[4], 3)))

    def daun_bayam(c, x, y, k=1.):
        for dx, dy, w in ((-5, 2, '3f8a48'), (5, 2, '4f9f52'), (0, -2, '6cb45a'), (-3, 5, '57a855'), (3, 5, '3f8a48')): c.ell(x + dx * k, y + dy * k, 3.4 * k, 3.2 * k, rgb(w))
        c.line(x, y + 9 * k, x, y - 2 * k, rgb('bfe08a'))

    def polong(c, x, y, k=1.):
        for i, (dx, w) in enumerate(((-5, '7cb84c'), (-1, '98cf60'), (3, '6aa840'), (6, '8cc456'))): c.line(x + dx * k, y - 7 * k + i % 2, x + (dx - 2 + i) * k, y + 7 * k - i % 2, rgb(w), max(1, round(2 * k)))
        c.ell(x, y - 7 * k, 5 * k, 2 * k, rgb('3f8a48'))

    def lombok(c, x, y, k=1.):
        for dx, dy, w in ((-4, 1, 'c5342e'), (2, -1, 'e04a38'), (6, 3, 'a8282a')): c.poly([(x + (dx - 2) * k, y + (dy - 5) * k), (x + (dx + 2) * k, y + (dy - 5) * k), (x + (dx + 1) * k, y + (dy + 3) * k), (x + (dx - 2) * k, y + (dy + 7) * k)], rgb(w)); c.line(x + dx * k, y + (dy - 5) * k, x + (dx + 2) * k, y + (dy - 8) * k, rgb('4f9f52'), max(1, round(1.6 * k)))

    def irisan(c, x, y, k=1.): c.d.pieslice([x - 9 * k, y - 11 * k, x + 9 * k, y + 7 * k], 0, 180, fill=(*rgb('2f7a3f'), 255)); c.d.pieslice([x - 7.6 * k, y - 9.6 * k, x + 7.6 * k, y + 5.6 * k], 0, 180, fill=(*rgb('d9f0b8'), 255)); c.d.pieslice([x - 6.6 * k, y - 8.6 * k, x + 6.6 * k, y + 4.6 * k], 0, 180, fill=(*rgb('e0483f'), 255)); [c.rect(round(x + dx * k), round(y + dy * k), 1, max(1, round(1.6 * k)), HT) for dx, dy in ((-4, 0), (0, 1), (4, 0), (-2, 2.6), (2, 2.6))]
    for n, f, w in (('bayam', daun_bayam, '6fb14c'), ('kacang', polong, '5a9a5a'), ('cabai', lombok, 'd9742f'), ('semangka', irisan, '3f7fae')):
        ic(n, lambda c: f(c, 12, 11 if n != 'bayam' else 10))
        ic('benih_' + n, lambda c: (c.rect(5, 2, 14, 20, rgb('ece6d2')), c.rect(5, 2, 14, 4, rgb(w)), c.rect(5, 18, 14, 4, rgb(w)), c.rect(5, 5, 14, 1, rgb('b9a77c')), c.rect(6, 3, 12, 1, rgb('fff4d8')), f(c, 12, 11 if n != 'semangka' else 12, .52)))
    ic('lampu', lambda c: (c.ell(12, 9, 7, 7.4, KUN[1]), c.ell(12, 9, 6, 6.4, KN), c.ell(10, 7, 3, 3, KUN[4]), c.line(10, 9, 12, 13, HT), c.line(14, 9, 12, 13, HT), c.rect(9, 15, 6, 4, M[2]), c.rect(9, 16, 6, 1, M[4]), c.rect(10, 19, 4, 2, M[1])))
    ic('jembatan', lambda c: (c.d.arc([3, 4, 21, 26], 180, 360, fill=(*rgb('b8503a'), 255), width=2), c.rect(1, 14, 22, 3, W[3]), c.rect(1, 14, 22, 1, W[4]), *[c.rect(x, 7 + abs(x - 12) // 3, 1, 8 - abs(x - 12) // 3, M[3]) for x in (6, 9, 12, 15, 18)], c.rect(3, 17, 3, 5, M[2]), c.rect(18, 17, 3, 5, M[2]), c.rect(7, 20, 10, 1, BR)))
    ic('selang', lambda c: (c.d.ellipse([3, 7, 17, 21], outline=(*rgb('c5342e'), 255), width=3), c.d.ellipse([7, 11, 13, 17], outline=(*rgb('8f2420'), 255), width=1), c.line(14, 9, 19, 5, rgb('c5342e'), 3), c.poly([(17, 2), (22, 6), (19, 8), (15, 4)], KN), c.line(21, 3, 23, 1, rgb('9fd8ee'), 1)))
    ic('tenda', lambda c: (c.poly([(12, 3), (22, 20), (2, 20)], rgb('dc7a2a')), c.poly([(12, 3), (12, 20), (2, 20)], rgb('f09a48')), c.poly([(12, 9), (16, 20), (8, 20)], rgb('5a3420')), c.rect(1, 20, 22, 2, rgb('6b4a36'))))
    ic('topi', lambda c: (c.ell(12, 11, 8, 7, MR), c.rect(3, 12, 18, 4, MR), c.poly([(3, 15), (17, 15), (13, 20), (1, 18)], rgb('8f2420')), c.ell(10, 8, 4, 3, rgb('e06a58')), c.rect(10, 10, 5, 4, PT), c.rect(11, 4, 2, 1, rgb('8f2420'))))
    ic('ransel', lambda c: (c.d.arc([8, 1, 16, 9], 180, 360, fill=(*M[2], 255), width=2), c.rect(5, 5, 14, 17, BR), c.rect(5, 5, 14, 6, rgb('2f5f8a')), c.rect(5, 10, 14, 1, KN), c.rect(7, 14, 10, 6, rgb('6fb0d6')), c.rect(7, 14, 10, 1, rgb('2f5f8a')), c.rect(11, 9, 2, 4, KN)))
    ic('botol', lambda c: (c.rect(9, 2, 6, 3, rgb('2f5f8a')), c.rect(8, 5, 8, 2, rgb('8fd0ee')), c.rect(6, 7, 12, 15, rgb('8fd0ee')), c.rect(7, 8, 2, 13, rgb('d8f2fc')), c.rect(6, 12, 12, 5, KN), c.rect(6, 12, 12, 1, KUN[4])))
    ic('sirene', lambda c: (c.d.pieslice([5, 5, 19, 21], 180, 360, fill=(*MR, 255)), c.rect(5, 13, 14, 3, MR), c.rect(8, 8, 2, 7, rgb('f4a090')), c.rect(3, 16, 18, 4, M[2]), c.rect(3, 16, 18, 1, M[4]), c.line(12, 1, 12, 3, KN, 1), c.line(4, 4, 6, 6, KN, 1), c.line(20, 4, 18, 6, KN, 1)))
    ic('karung_pasir', lambda c: (c.ell(7, 18, 6, 4, W[4]), c.ell(17, 18, 6, 4, W[3]), c.ell(12, 11, 7, 4.4, W[4]), c.ell(11, 10, 4, 2, rgb('ebdcb8')), c.line(5, 11, 3, 9, W[2], 1), c.line(19, 11, 21, 9, W[2], 1), c.rect(4, 17, 4, 1, rgb('ebdcb8')), c.rect(15, 17, 4, 1, W[2])))
    ic('radio', lambda c: (c.rect(15, 1, 2, 8, HT), c.rect(6, 7, 12, 15, HT), c.rect(7, 8, 10, 13, M[1]), c.rect(8, 9, 8, 4, rgb('9fd8a0')), *[c.rect(8, y, 8, 1, M[3]) for y in (15, 17, 19)], c.rect(9, 5, 3, 2, MR)))
    ic('tandu', lambda c: (c.rect(1, 12, 22, 2, W[3]), c.rect(4, 9, 16, 5, PT), c.rect(4, 13, 16, 1, M[3]), c.rect(11, 9, 2, 5, MR), c.rect(9, 11, 6, 1, MR), c.line(6, 14, 4, 20, M[2], 1), c.line(18, 14, 20, 20, M[2], 1), c.ell(3, 21, 1.4, 1.4, HT), c.ell(20, 21, 1.4, 1.4, HT)))
    # raut perasaan di atas kepala warga: satu muka bulat, alis, mata, mulut, dan tanda yang berbeda
    def raut(kulit, mata, mulut, tambah=None):
        def f(c):
            k = rgb(kulit); c.ell(12, 12, 9.6, 9.6, mix(k, rgb('000000'), .42)); c.ell(12, 12, 8.6, 8.6, k); c.ell(10, 8.6, 5, 3.6, mix(k, rgb('ffffff'), .32)); mata(c); mulut(c)
            if tambah: tambah(c)
        return f
    titik = lambda c: (c.rect(8, 9, 2, 3, HT), c.rect(14, 9, 2, 3, HT)); garis_ = lambda c: (c.rect(7, 11, 3, 1, HT), c.rect(14, 11, 3, 1, HT)); besar = lambda c: (c.ell(8.6, 10, 2.6, 2.8, PT), c.ell(15.4, 10, 2.6, 2.8, PT), c.rect(8, 9, 2, 2, HT), c.rect(15, 9, 2, 2, HT))
    senyum = lambda c: (c.line(8, 15, 10, 17, HT), c.line(10, 17, 14, 17, HT), c.line(14, 17, 16, 15, HT)); murung = lambda c: (c.line(8, 17, 10, 15, HT), c.line(10, 15, 14, 15, HT), c.line(14, 15, 16, 17, HT)); datar_ = lambda c: c.rect(9, 16, 6, 1, HT); bulat_ = lambda c: c.ell(12, 16.4, 2, 2.4, HT); air = rgb('8fd8f4')
    ic('tawa', raut('f0c23a', lambda c: (c.line(7, 10, 8, 8, HT), c.line(8, 8, 10, 10, HT), c.line(14, 10, 15, 8, HT), c.line(15, 8, 17, 10, HT)), lambda c: (c.poly([(7, 13), (17, 13), (14, 19), (10, 19)], rgb('5a1a1c')), c.rect(8, 13, 8, 2, PT), c.rect(10, 17, 4, 2, MR)), lambda c: (c.ell(4, 11, 1.6, 2, air), c.ell(20, 11, 1.6, 2, air))))
    ic('marah', raut('e0522f', lambda c: (c.line(6, 7, 10, 9, HT, 2), c.line(18, 7, 14, 9, HT, 2), c.rect(8, 10, 2, 3, HT), c.rect(14, 10, 2, 3, HT)), lambda c: (c.rect(8, 15, 8, 3, PT), c.d.rectangle((8, 15, 15, 17), outline=(*HT, 255)))))
    ic('tersinggung', raut('e08a3a', lambda c: (c.line(6, 8, 10, 9, HT, 1), c.line(18, 8, 14, 9, HT, 1), c.rect(9, 10, 2, 2, HT), c.rect(15, 10, 2, 2, HT)), lambda c: c.line(9, 17, 15, 15, HT)))
    ic('kaget', raut('f0c23a', besar, bulat_, lambda c: (c.line(5, 2, 7, 5, KN), c.line(12, 0, 12, 2, KN), c.line(19, 2, 17, 5, KN))))
    ic('sedih', raut('7fa8d0', lambda c: (c.line(6, 9, 9, 7, HT), c.line(18, 9, 15, 7, HT), c.rect(8, 10, 2, 2, HT), c.rect(14, 10, 2, 2, HT)), murung, lambda c: (c.ell(8, 14.6, 1.4, 2.2, rgb('d8f2fc')))))
    ic('kecewa', raut('9aa8b4', garis_, murung)); ic('bosan', raut('c8b88a', lambda c: (c.rect(7, 9, 4, 1, HT), c.rect(8, 10, 2, 2, HT), c.rect(13, 9, 4, 1, HT), c.rect(14, 10, 2, 2, HT)), datar_))
    ic('takut', raut('b8a8d8', besar, lambda c: [c.line(7 + i * 2, 16 + i % 2, 9 + i * 2, 17 - i % 2, HT) for i in range(5)], lambda c: c.ell(19, 7, 1.6, 2.4, air)))
    ic('malu', raut('f0b08a', lambda c: (c.line(7, 10, 9, 11, HT), c.line(15, 11, 17, 10, HT)), senyum, lambda c: (c.ell(6.6, 14, 2.2, 1.3, rgb('d8504a')), c.ell(17.4, 14, 2.2, 1.3, rgb('d8504a')))))
    ic('bangga', raut('f0c23a', garis_, senyum, lambda c: c.poly([(12, 0), (13.6, 3), (17, 3.4), (14.4, 5.4), (15, 8), (12, 6.6), (9, 8), (9.6, 5.4), (7, 3.4), (10.4, 3)], KUN[4])))
    ic('curiga', raut('c0c47a', lambda c: (c.rect(7, 8, 4, 1, HT), c.line(14, 7, 17, 6, HT), c.rect(8, 10, 3, 1, HT), c.rect(14, 9, 2, 3, HT)), lambda c: c.line(10, 16, 15, 17, HT)))
    ic('bingung', raut('f0c23a', titik, lambda c: (c.line(9, 17, 12, 15, HT), c.line(12, 15, 15, 17, HT)), lambda c: (c.rect(18, 1, 4, 1, PT), c.rect(21, 2, 1, 3, PT), c.rect(19, 5, 2, 1, PT), c.rect(19, 6, 1, 2, PT), c.rect(19, 9, 1, 1, PT))))
    ic('kantuk', raut('a8b4d0', garis_, lambda c: c.ell(12, 16, 1.4, 1.6, HT), lambda c: (c.rect(17, 1, 5, 1, PT), c.line(21, 2, 18, 5, PT), c.rect(17, 6, 5, 1, PT))))
    # telepon genggam dan urusannya
    ic('hp', lambda c: (c.rect(6, 1, 12, 22, HT), c.rect(5, 2, 14, 20, HT), c.rect(6, 2, 12, 20, M[2]), c.rect(7, 4, 10, 15, BR), c.poly([(7, 4), (17, 4), (7, 15)], rgb('6fb0d6')), *[c.rect(8 + i % 3 * 3, 6 + i // 3 * 4, 2, 3, (KN, HJ, MR, PT, KN, HJ, PT, MR, KN)[i]) for i in range(9)], c.rect(11, 20, 2, 1, M[4])))
    ic('kontak', lambda c: (c.rect(3, 2, 18, 20, rgb('2f5f8a')), c.rect(3, 2, 18, 1, rgb('6fb0d6')), c.rect(5, 4, 15, 16, KERTAS[4]), c.ell(12, 9, 3, 3.2, rgb('2f5f8a')), c.ell(12, 16, 5.4, 3, rgb('2f5f8a')), c.rect(5, 19, 15, 2, KERTAS[4]), *[c.rect(1, y, 4, 2, M[3]) for y in (5, 11, 17)]))
    ic('pesan', lambda c: (c.rect(2, 4, 17, 11, rgb('3f9a6a')), c.poly([(5, 14), (11, 14), (5, 19)], rgb('3f9a6a')), c.rect(3, 4, 15, 1, rgb('7fd0a0')), c.rect(5, 8, 11, 1, PT), c.rect(5, 11, 7, 1, PT), c.rect(11, 12, 11, 8, PT), c.poly([(17, 19), (21, 19), (20, 23)], PT), c.rect(13, 15, 7, 1, M[2]), c.rect(13, 17, 5, 1, M[2])))
    ic('telepon', lambda c: (c.line(6, 5, 8, 14, HJ, 4), c.line(8, 14, 17, 18, HJ, 4), c.ell(6.4, 5, 3.4, 2.8, HJ), c.ell(18, 17.4, 2.8, 3.4, HJ), c.d.arc([10, 2, 20, 12], 270, 360, fill=(*KN, 255)), c.d.arc([12, 5, 17, 10], 270, 360, fill=(*KN, 255))))
    ic('pinjam', lambda c: (c.ell(12, 6.6, 5.6, 5.6, KUN[1]), c.ell(12, 6.4, 4.6, 4.6, KN), c.rect(11, 4, 2, 5, KUN[1]), c.poly([(2, 15), (9, 14), (15, 16), (20, 13), (22, 15), (15, 21), (2, 21)], R['skin'][3]), c.poly([(2, 18), (15, 19), (15, 21), (2, 21)], R['skin'][2]), c.rect(0, 14, 3, 8, BR)))
    ic('tujuan', lambda c: (c.ell(12, 12, 10, 10, MR), c.ell(12, 12, 7.6, 7.6, PT), c.ell(12, 12, 5, 5, MR), c.ell(12, 12, 2.2, 2.2, PT), c.line(12, 12, 20, 3, HT, 2), c.poly([(18, 1), (23, 0), (22, 5)], KN)))
    ic('minyak', lambda c: (c.rect(5, 3, 14, 19, rgb('23485a')), c.rect(5, 3, 14, 2, rgb('5f8fa4')), c.rect(5, 9, 14, 1, rgb('5f8fa4')), c.rect(5, 16, 14, 1, rgb('5f8fa4')), c.rect(6, 5, 2, 16, rgb('3f6f84')), c.poly([(12, 9), (15.4, 14), (12, 17.6), (8.6, 14)], KN), c.ell(12, 14, 2.8, 2.8, KN)))
    ic('vila', lambda c: (c.rect(2, 13, 20, 8, PT), c.rect(6, 6, 13, 7, rgb('efe4cc')), c.poly([(4, 7), (7, 2), (18, 2), (21, 7)], rgb('8a4a34')), c.rect(8, 8, 9, 4, BR), c.rect(4, 15, 3, 6, rgb('4a2c1e')), c.rect(9, 15, 7, 4, BR), c.rect(17, 15, 4, 6, M[3]), c.rect(1, 12, 22, 1, M[1])))
    ic('cincin', lambda c: (c.d.ellipse([3, 9, 14, 20], outline=(*KUN[3], 255), width=2), c.d.ellipse([10, 9, 21, 20], outline=(*KUN[4], 255), width=2), c.poly([(5, 6), (8, 3), (11, 6), (8, 10)], rgb('8fe0f4')), c.rect(7, 4, 1, 3, PT)))
    ic('kue', lambda c: (c.rect(3, 13, 18, 8, rgb('b8683a')), c.rect(3, 11, 18, 4, rgb('f0a8b8')), *[c.rect(x, 15, 2, 2, rgb('f0a8b8')) for x in (5, 11, 17)], c.rect(3, 18, 18, 1, PT), *[(c.rect(x, 6, 2, 5, w), c.rect(x, 3, 1, 3, KN)) for x, w in ((6, BR), (11, HJ), (16, MR))], c.rect(1, 21, 22, 1, M[3])))
    ic('longsor', lambda c: (c.poly([(1, 4), (10, 7), (23, 21), (1, 21)], W[2]), c.poly([(1, 4), (10, 7), (14, 12), (1, 10)], HJ), *[c.ell(x, y, r_, r_ * .8, M[3]) for x, y, r_ in ((14, 15, 2.4), (18, 19, 2.6), (10, 18, 2), (20, 13, 1.4))]))
    ic('tanah', lambda c: (c.rect(2, 12, 20, 9, W[2]), c.rect(2, 12, 20, 2, W[3]), *[c.rect(x, y, 2, 1, W[1]) for x, y in ((5, 16), (11, 18), (16, 15), (7, 19), (18, 19))], c.line(12, 12, 12, 5, HJ, 1), c.ell(9, 6, 3, 2, HJ), c.ell(15, 4, 3, 2, rgb('8fcf6a'))))
    ic('ombak', lambda c: (c.ell(17, 6, 4, 4, KN), c.rect(1, 13, 22, 9, BR), *[c.ell(x, 13, 4, 3, BR) for x in (4, 12, 20)], *[c.d.arc([x - 4, 10, x + 4, 18], 200, 330, fill=(*PT, 255)) for x in (4, 12, 20)], c.rect(3, 18, 6, 1, rgb('8fd0ee')), c.rect(13, 19, 7, 1, rgb('8fd0ee'))))
    ic('jerami', lambda c: (c.rect(3, 8, 18, 12, rgb('d9b45a')), c.rect(3, 8, 18, 2, rgb('f0d68a')), *[c.rect(x, 9, 1, 11, W[3]) for x in (7, 16)], *[c.line(x, 11 + i % 3 * 3, x + 3, 12 + i % 3 * 3, rgb('a8803a')) for i, x in enumerate((4, 9, 12, 17, 10))]))
    ic('kandang', lambda c: (c.poly([(1, 10), (12, 2), (23, 10)], MR), c.rect(4, 10, 16, 12, W[3]), c.rect(8, 13, 8, 9, W[1]), c.line(8, 13, 15, 21, W[4], 1), c.line(15, 13, 8, 21, W[4], 1), c.rect(4, 10, 16, 1, W[4])))
    ic('muka_sapi', lambda c: (c.ell(4, 9, 3, 2, W[3]), c.ell(20, 9, 3, 2, W[3]), c.line(6, 6, 4, 2, PT, 2), c.line(17, 6, 19, 2, PT, 2), c.ell(12, 11, 6.6, 7.4, W[3]), c.ell(12, 17.4, 5.4, 4, rgb('e8c4a8')), c.rect(8, 9, 2, 2, HT), c.rect(14, 9, 2, 2, HT), c.rect(9, 17, 2, 2, W[1]), c.rect(13, 17, 2, 2, W[1])))
    ic('muka_ayam', lambda c: (c.ell(12, 13, 7, 7.6, PT), c.ell(9, 5, 2, 2.6, MR), c.ell(12, 4, 2, 3, MR), c.ell(15, 5, 2, 2.6, MR), c.rect(8, 11, 2, 2, HT), c.rect(14, 11, 2, 2, HT), c.poly([(9.6, 14), (14.4, 14), (12, 18)], KN), c.ell(12, 19.6, 1.6, 2, MR)))
    ic('muka_bebek', lambda c: (c.ell(12, 10, 7, 7.6, KN), c.rect(8, 8, 2, 2, HT), c.rect(14, 8, 2, 2, HT), c.ell(12, 15, 6, 2.8, rgb('e0762a')), c.rect(7, 15, 10, 1, rgb('a84a1a')), c.rect(11, 1, 2, 3, KN)))
    ic('muka_kambing', lambda c: (c.line(8, 6, 4, 1, W[3], 2), c.line(16, 6, 20, 1, W[3], 2), c.ell(4, 10, 3, 1.6, PT), c.ell(20, 10, 3, 1.6, PT), c.poly([(6, 6), (18, 6), (15, 19), (9, 19)], PT), c.rect(8, 10, 2, 2, HT), c.rect(14, 10, 2, 2, HT), c.rect(10, 16, 4, 1, rgb('a87a6a')), c.poly([(10, 19), (14, 19), (12, 23)], M[4])))
    ic('muka_kucing', lambda c: (c.poly([(4, 10), (5, 2), (11, 6)], rgb('d9883f')), c.poly([(20, 10), (19, 2), (13, 6)], rgb('d9883f')), c.ell(12, 13, 8.4, 7.4, rgb('d9883f')), c.rect(8, 11, 2, 3, HT), c.rect(14, 11, 2, 3, HT), c.rect(11, 15, 2, 1, rgb('b8504a')), c.line(2, 15, 7, 16, PT), c.line(21, 15, 17, 16, PT), c.rect(10, 6, 1, 3, W[1]), c.rect(13, 6, 1, 3, W[1])))
    ic('muka_anjing', lambda c: (c.ell(12, 12, 7.4, 8, rgb('b98a54')), c.ell(4.6, 11, 2.6, 5, W[1]), c.ell(19.4, 11, 2.6, 5, W[1]), c.ell(12, 16, 4, 3.6, PT), c.rect(8, 10, 2, 2, HT), c.rect(14, 10, 2, 2, HT), c.ell(12, 14.4, 1.8, 1.2, HT), c.rect(11, 18, 2, 3, rgb('d8606a'))))
    return o


def kecil(cv, n=16):
    """Perkecil ikon dengan rata-rata luas, lalu kembalikan ke warna aslinya supaya tidak buram."""
    A = cv.arr().astype('float32'); al = A[..., 3:] / 255; pm = np.concatenate([A[..., :3] * al, al], -1)
    B = np.stack([np.asarray(Image.fromarray(pm[..., c]).resize((n, n), Image.BOX)) for c in range(4)], -1)
    a2 = B[..., 3]; rgb_ = B[..., :3] / np.maximum(a2[..., None], 1e-4); pal = np.unique(A[A[..., 3] > 200][:, :3], axis=0)
    rgb_ = pal[((rgb_[:, :, None] - pal[None, None]) ** 2).sum(-1).argmin(-1)]
    o = np.zeros((n, n, 4), 'uint8'); o[..., :3] = rgb_; o[..., 3] = (a2 > .42) * 255; return Cv(n, n).setarr(o)


def semua():
    from ikon_hidup import ikon_hidup
    return {**{'ui/' + k: v for k, v in kulit().items()}, **{'ikon/' + k: v for k, v in {**ikon(), **ikon_hidup()}.items()}}


if __name__ == '__main__':
    import sys
    a = semua(); im = Image.new('RGB', (900, 420), (86, 110, 90)); x = y = 8; t = 0
    for k, c in a.items():
        p = c.im.resize((c.w * 3, c.h * 3), 0)
        if x + p.width > 890: x = 8; y += t + 8; t = 0
        im.paste(p, (x, y), p); x += p.width + 8; t = max(t, p.height)
    im.save(sys.argv[1])
