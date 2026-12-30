"""Ikon 24 pixel untuk kebutuhan badan, kafe, laundry, lemari, dan TokTok."""
from px import *
from props import mix

HT, PT, KN, HJ, BR, MR, JG, CK = (rgb(c) for c in ('22262e', 'f6f3ea', 'f2c94c', '5fa65a', '3f86c4', 'd8463c', 'ee8a3a', '7a4a2c'))
MD, MT, AB = rgb('e27a98'), rgb('f6c4d0'), rgb('8b98a4')


def ikon_hidup():
    o = {}
    def ic(n, f): cv = Cv(24, 24); f(cv); o[n] = soft_outline(cv, .2)
    def tetes(c, x, y, r, w): c.poly([(x, y - r * 2), (x + r, y), (x - r, y)], w); c.ell(x, y, r, r, w)
    ic('haus', lambda c: (c.poly([(6, 5), (18, 5), (16, 21), (8, 21)], rgb('d8eef4')), c.poly([(7, 10), (17, 10), (16, 20), (8, 20)], BR), c.rect(8, 11, 1, 8, rgb('9fd4ee')), c.line(13, 10, 17, 1, MR, 2), c.rect(6, 5, 12, 1, PT)))
    ic('bersih', lambda c: (c.ell(9, 14, 6.4, 6.4, rgb('8fd0e8')), c.ell(9, 14, 5, 5, rgb('cfeef8')), c.ell(7, 12, 1.4, 1.4, PT), c.ell(17, 7, 4, 4, rgb('8fd0e8')), c.ell(17, 7, 2.8, 2.8, rgb('dff5fb')), c.ell(18, 17, 2.6, 2.6, rgb('8fd0e8')), c.ell(18, 17, 1.6, 1.6, PT)))
    ic('mandi', lambda c: (c.line(4, 21, 4, 4, AB, 2), c.line(4, 4, 13, 4, AB, 2), c.rect(10, 5, 8, 3, AB), *[tetes(c, x, y, 1.4, BR) for x, y in ((10, 13), (14, 12), (18, 14), (12, 18), (16, 19), (20, 20))]))
    ic('lumpur', lambda c: (c.ell(12, 14, 9, 6, CK), c.ell(5, 7, 2.4, 2.4, CK), c.ell(18, 5, 3, 2.6, CK), c.ell(12, 4, 1.6, 1.6, CK), c.ell(10, 12, 3, 1.6, rgb('a87048'))))
    ic('laundry', lambda c: (c.rect(3, 1, 18, 21, PT), c.rect(3, 1, 18, 5, rgb('d3dbdf')), c.rect(5, 3, 6, 1, MD), c.ell(18, 3.4, 1.2, 1.2, BR), c.ell(12, 14, 7, 7, AB), c.ell(12, 14, 5.4, 5.4, rgb('4f8fb0')), c.ell(11, 13, 2.6, 2, MT), c.ell(14, 16, 2, 1.6, KN)))
    ic('cucian', lambda c: (c.poly([(3, 11), (21, 11), (18, 22), (6, 22)], rgb('6fb4c8')), *[c.rect(x, 13, 1, 7, rgb('4a8aa0')) for x in (8, 12, 16)], c.ell(8, 9, 4, 3.4, MD), c.ell(15, 8, 4.4, 4, PT), c.ell(12, 6, 3, 2.6, KN)))
    ic('kafe', lambda c: (c.rect(4, 9, 13, 10, PT), c.rect(4, 9, 13, 2, CK), c.d.arc([14, 10, 21, 17], 270, 90, fill=(*PT, 255), width=2), c.rect(2, 20, 18, 2, AB), c.line(8, 6, 9, 2, AB), c.line(12, 6, 13, 2, AB), c.rect(5, 12, 1, 5, rgb('ffffff')), c.ell(10, 15, 2, 1.8, JG)))
    ic('kopi_susu', lambda c: (c.poly([(6, 7), (18, 7), (16, 22), (8, 22)], rgb('c99a66')), c.poly([(7, 13), (17, 13), (16, 21), (8, 21)], rgb('8a5a38')), c.rect(5, 5, 14, 2, PT), c.line(13, 6, 16, 0, HJ, 2), c.rect(9, 9, 3, 3, PT), c.rect(13, 10, 2, 2, PT)))
    ic('es_teh', lambda c: (c.poly([(6, 6), (18, 6), (16, 22), (8, 22)], rgb('c8622c')), c.rect(9, 9, 3, 3, rgb('f0c8a0')), c.rect(13, 13, 3, 3, rgb('f0c8a0')), c.rect(6, 5, 12, 1, PT), c.line(11, 6, 8, 0, PT, 2), c.ell(18, 6, 3.4, 3.4, KN), c.ell(18, 6, 2, 2, PT)))
    ic('pisang_goreng', lambda c: (c.rect(2, 17, 20, 4, PT), *[(c.ell(x, y, 5, 3.4, rgb('b9702c')), c.ell(x - .6, y - .8, 3.6, 2, rgb('e8a84a'))) for x, y in ((8, 14), (16, 14), (12, 9))], c.rect(3, 21, 18, 1, AB)))
    ic('roti_bakar', lambda c: (c.rect(3, 8, 18, 11, rgb('b9763a')), c.rect(4, 8, 16, 9, rgb('e8b56a')), *[c.line(6 + k * 5, 9, 9 + k * 5, 16, rgb('a8622c')) for k in range(3)], c.rect(3, 13, 18, 1, CK), c.rect(2, 20, 20, 2, PT)))
    ic('mi_goreng', lambda c: (c.poly([(2, 12), (22, 12), (18, 21), (6, 21)], MR), c.rect(2, 11, 20, 2, PT), c.ell(12, 9, 8, 4, rgb('e8b04a')), *[c.d.arc([x, 5, x + 7, 12], 180, 340, fill=(*rgb('b9762a'), 255)) for x in (4, 8, 12)], c.ell(14, 7, 3, 2, PT), c.ell(14, 7, 1.4, 1, JG), c.line(17, 6, 23, 1, CK)))
    ic('toktok', lambda c: (c.rect(2, 2, 20, 20, rgb('1d2434')), c.rect(2, 2, 20, 1, rgb('3f4a66')), c.ell(11, 13, 6, 6.4, PT), c.ell(9, 5.4, 1.8, 2.2, MR), c.ell(12, 4.6, 1.8, 2.6, MR), c.ell(15, 5.6, 1.6, 2, MR), c.rect(12, 10, 2, 2, HT), c.poly([(15, 11), (21, 13.6), (15, 16)], KN), c.ell(14.6, 18, 1.4, 1.8, MR), c.rect(5, 14, 5, 3, rgb('49c3c9'))))
    ic('video', lambda c: (c.rect(2, 5, 14, 14, rgb('3a4358')), c.poly([(16, 10), (22, 6), (22, 18), (16, 14)], rgb('5a6884')), c.poly([(6, 8), (13, 12), (6, 16)], PT)))
    ic('bagikan', lambda c: (c.poly([(13, 3), (22, 10), (13, 17)], BR), c.line(14, 10, 5, 13, BR, 4), c.line(5, 13, 3, 20, BR, 3)))
    ic('ikuti', lambda c: (c.ell(9, 8, 4.4, 4.6, rgb('d9a878')), c.ell(9, 19, 7.4, 5, BR), c.rect(16, 4, 3, 9, HJ), c.rect(13, 7, 9, 3, HJ)))
    ic('lemari', lambda c: (c.rect(3, 1, 18, 21, CK), c.rect(4, 2, 16, 18, rgb('a8703f')), c.rect(11, 2, 2, 18, CK), c.rect(9, 10, 1, 3, KN), c.rect(14, 10, 1, 3, KN), c.rect(5, 3, 5, 1, rgb('c99a66')), c.rect(14, 3, 5, 1, rgb('c99a66')), c.rect(4, 22, 3, 1, HT), c.rect(17, 22, 3, 1, HT)))
    ic('skin', lambda c: (c.ell(12, 7, 4.6, 5, rgb('d9a878')), c.rect(7, 1, 10, 4, HT), c.poly([(4, 22), (6, 13), (18, 13), (20, 22)], rgb('d9c89f')), c.rect(8, 16, 3, 1, rgb('a08f66')), c.rect(13, 16, 3, 1, rgb('a08f66')), c.poly([(20, 1), (21, 4), (24, 5), (21, 6), (20, 9), (19, 6), (16, 5), (19, 4)], KN)))
    ic('kacamata', lambda c: (c.ell(6.5, 12, 5, 4.4, HT), c.ell(17.5, 12, 5, 4.4, HT), c.rect(10, 10, 4, 2, HT), c.line(4, 11, 7, 9, AB), c.line(15, 11, 18, 9, AB)))
    ic('masker', lambda c: (c.poly([(4, 8), (20, 8), (18, 18), (12, 20), (6, 18)], rgb('cfe6ea')), *[c.rect(7, y, 10, 1, rgb('9fc4cc')) for y in (11, 14)], c.d.arc([0, 7, 7, 16], 90, 270, fill=(*AB, 255)), c.d.arc([17, 7, 23, 16], 270, 90, fill=(*AB, 255))))
    ic('headset', lambda c: (c.d.arc([3, 2, 21, 22], 180, 360, fill=(*HT, 255), width=3), c.rect(2, 12, 5, 8, MD), c.rect(17, 12, 5, 8, MD), c.rect(3, 13, 1, 5, MT), c.rect(18, 13, 1, 5, MT)))
    ic('mahkota_daun', lambda c: (c.d.arc([2, 4, 22, 20], 0, 360, fill=(*CK, 255), width=2), *[c.ell(12 + 9.6 * math.cos(a), 12 + 7.6 * math.sin(a), 2.6, 2, HJ if i % 2 else rgb('8cc85c')) for i, a in enumerate([k * .52 for k in range(12)])], *[c.ell(x, y, 1.6, 1.6, MR) for x, y in ((5, 7), (18, 6), (12, 20))]))
    ic('syal', lambda c: (c.ell(12, 8, 9, 5, MR), c.ell(12, 7, 5, 2, rgb('8f2a28')), c.rect(14, 10, 6, 12, MR), *[c.rect(14, y, 6, 2, PT) for y in (13, 18)], c.rect(4, 9, 4, 2, PT)))
    ic('bunga', lambda c: (*[c.ell(12 + 6 * math.cos(k * 1.257), 12 + 6 * math.sin(k * 1.257), 4.2, 4.2, PT) for k in range(5)], c.ell(12, 12, 3.2, 3.2, KN)))
    ic('siap_panen', lambda c: (c.ell(12, 12, 11.4, 11.4, rgb('b9762a')), c.ell(12, 12, 10.2, 10.2, KN), c.ell(12, 11, 8.4, 8.2, rgb('fbe6a0')), *[(c.ell(x, y, 2.6, 2.6, MR), c.ell(x - .5, y - .7, 1.5, 1.4, JG)) for x, y in ((8, 11), (12, 9), (16, 11), (6.6, 15), (10, 14.6), (14, 14.6), (17.4, 15), (9, 18), (12, 18.4), (15, 18))], c.line(12, 7, 7, 3, HJ, 2), c.line(12, 7, 17, 3, HJ, 2), c.line(12, 7, 12, 2, HJ, 2)))
    ic('matahari_senja', lambda c: (c.ell(12, 13, 7, 7, JG), c.ell(12, 13, 5, 5, KN), c.rect(0, 15, 24, 9, rgb('3f5a86')), *[c.rect(5 + k * 2, 17 + k * 2, 14 - k * 4, 1, KN) for k in range(3)], *[c.rect(x, y, 2, 1, JG) for x, y in ((1, 9), (21, 9), (4, 3), (18, 3))], c.rect(11, 2, 2, 2, JG)))
    ic('layar', lambda c: (c.rect(2, 4, 20, 13, HT), c.rect(3, 5, 18, 11, rgb('5fb0d0')), c.poly([(3, 16), (9, 9), (14, 13), (17, 10), (21, 14), (21, 16)], HJ), c.ell(17, 8, 1.6, 1.6, KN), c.rect(9, 18, 6, 2, AB), c.rect(6, 20, 12, 2, AB)))
    ic('sakit', lambda c: (c.ell(12, 12, 9, 9, rgb('a9cf7a')), c.rect(8, 9, 2, 2, HT), c.rect(14, 9, 2, 2, HT), c.d.arc([8, 14, 16, 20], 200, 340, fill=(*HT, 255)), c.line(15, 16, 21, 12, PT, 2), c.ell(21, 12, 1.4, 1.4, MR)))
    ic('pusing', lambda c: (c.ell(12, 14, 8, 8, KN), c.line(8, 11, 10, 14, HT), c.line(10, 11, 8, 14, HT), c.line(14, 11, 16, 14, HT), c.line(16, 11, 14, 14, HT), c.rect(10, 18, 4, 1, HT), *[c.poly([(x, y - 2), (x + 2, y), (x, y + 2), (x - 2, y)], JG) for x, y in ((5, 4), (12, 2), (19, 4))]))
    return o


if __name__ == '__main__':
    import sys
    from PIL import Image
    a = ikon_hidup(); im = Image.new('RGB', (900, 280), (86, 110, 90)); x = y = 8
    for k, c in a.items():
        p = c.im.resize((c.w * 3, c.h * 3), 0)
        if x + p.width > 890: x = 8; y += p.height + 8
        im.paste(p, (x, y), p); x += p.width + 8
    im.save(sys.argv[1])
