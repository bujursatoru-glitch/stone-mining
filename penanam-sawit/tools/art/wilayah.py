"""Rancangan Desa Sotek dan sekitarnya (fiksi), Kalimantan Timur. Sekolah, kantor, dan jalan di sini rekaan, bukan salinan tempat sebenarnya."""
from denah_alat import *

# ================================================================ air
def sungai_x(y): return 97 + 4.2 * math.sin(y * .052 + .5) + 1.5 * math.sin(y * .16)
def sungai_w(y): return 4.1 + .5 * math.sin(y * .21) + .6 * math.sin(y * .083 + 2) + max(0., y - 139) * .95 + min(1., max(0., y - 141) / 6) * (1.3 * math.sin(y * .62) + .7 * math.sin(y * 1.45))


def laut_x(y): return 310 + 1.6 * np.sin(y * .11) + 1.0 * np.sin(y * .29 + 1) + np.maximum(0., 34 - y) * 1.1 - np.maximum(0., y - 78) * .16 - 3.4 * np.exp(-((y - 96) / 7.) ** 2)          # garis pantai timur; di utara tertutup bukit


KALI += [[(-98, 80.4), (-86, 79), (-72, 80.2), (-60, 78.4), (-46, 77), (-32, 74), (-18, 69.4), (-6, 65), (6, 64.6), (16, 65.8), (26, 64), (38, 66), (50, 67.2), (64, 65.6), (78, 68), (88, 70), (98, 71)],
         [(23, 147.8), (29, 146.4), (36, 147.4), (44, 144.6), (52, 142.6), (68, 144), (82, 139), (99, 139.6)]]
# kolam: (bentuk, x, y, setengah lebar, setengah tinggi)
KOLAM += [('kotak', -19.6, 63.4, 2.3, 1.25), ('kotak', -13.9, 63.2, 2.3, 1.25), ('elips', 149, 136.6, 6.4, 3.3), ('elips', 219.6, 55.9, 3.1, 1.6), ('elips', -74, 14.4, 5, 2.4), ('elips', 23.4, 148, 3.2, 1.7), ('kotak', 302.6, 21.4, 1.9, 1.3)]


# ================================================================ hutan
def zona(tx, ty, g):
    """Lantai hutan di utara, perbukitan timur laut, dan kawasan konservasi di selatan."""
    m = (ty + g < 25 + 1.6 * np.sin(tx * .33) + 1.8 * np.sin(tx * .11 + 1)) & (tx + g < 89)
    m |= (ty + g < 7.5 + 1.4 * np.sin(tx * .3)) & (tx + g > 101); m |= (tx + g > 160 + 2 * np.sin(ty * .3)) & (ty + g < 19.5 + 1.6 * np.sin(tx * .35)) & (tx + g < 184)
    m |= (tx + g > 27 + 1.5 * np.sin(ty * .4)) & (tx + g < 90) & (ty + g > 113.6 + 1.5 * np.sin(tx * .3)); m |= (tx + g > 267.6) & (ty + g > 119.4 + 1.2 * np.sin(tx * .5)); m |= (tx + g > 271 + 1.5 * np.sin(ty * .4)) & (ty + g > 104.6 + 1.2 * np.sin(tx * .4)); m |= (tx + g > 268) & (ty + g < 8.6 + 1.4 * np.sin(tx * .33)); m |= (tx + g > 305.6 + .8 * np.sin(ty)) & (ty + g < 34)
    return m


# ================================================================ kebun: tanam mata lima, 112 x 100 px
DX, DY = 112, 100
PETAK = [('pemula', 'Kebun Pemula', 27.4, 33.0, 4, 3, (25.2, 43.6)), ('barat', 'Lahan Barat', 7.4, 77.2, 6, 4, (28.6, 74.0)), ('selatan', 'Lahan Selatan', 43.6, 77.2, 6, 4, (42.2, 74.0)), ('tua', 'Kebun Tua', 71.6, 77.2, 4, 4, (70.2, 74.0)), ('timur', 'Lahan Timur', 130.6, 80.2, 7, 6, (128.6, 78.6))]
hijau = {}
for id_, nm, x0, y0, nx, ny, sg in PETAK:
    tk = [[round(x0 * T + (c + .5 * (r % 2)) * DX), round(y0 * T + r * DY)] for r in range(ny) for c in range(nx)]; TITIK += tk; PELEPAH.append((x0 * T, y0 * T, nx, ny, DX, DY)); r_ = (x0 - 1.7, y0 - 1.9, x0 + (nx - .5) * 3.5 + 1.7, y0 + (ny - 1) * DY / T + 1.5); hijau[id_] = r_
    KEBUNAN.append((*r_, None)); blok(*r_); petak.append(dict(id=id_, nama=nm, rect=[round(v * T) for v in (r_[0], r_[1], r_[2] - r_[0], r_[3] - r_[1])], papan=[round(sg[0] * T), round(sg[1] * T)], titik=tk)); padat(sg[0] * T - 15, sg[1] * T - 6, 30, 7); blok(sg[0] - 1.2, sg[1] - 1, sg[0] + 1.2, sg[1] + 1)
# kebun inti dan perkebunan besar: pokok hiasan dalam skala besar
INTI = [(6.4, 95.4, 17, 5), (69.8, 95.4, 6, 5), (161.4, 78.4, 4, 9), (106.4, 88.2, 4, 7),
        (-92.6, 96.6, 9, 8), (-54.2, 109.4, 9, 4), (-16.2, 96.6, 6, 8), (-92.6, 127.6, 9, 8), (-54.4, 127.6, 9, 8), (-16.2, 127.6, 8, 8),          # Riski
        (187.8, 121.6, 11, 4), (188, 137.6, 11, 5), (229.8, 121.6, 11, 4), (230, 137.6, 11, 5)]                                                     # Bian
for x0, y0, nx, ny in INTI: KEBUNAN.append((x0 - 1.8, y0 - 1.8, x0 + (nx - .5) * 3.5 + 1.8, y0 + (ny - 1) * DY / T + 1.6, (RUMPUT, HUTAN, PASIR))); PELEPAH.append((x0 * T, y0 * T, nx, ny, DX, DY)); blok(x0 - 1.4, y0 - 1.6, x0 + (nx - .5) * 3.5 + 1.4, y0 + (ny - 1) * DY / T + 1)

# ================================================================ jalan
JL.update({
    'utama': ('desa', 45, [[(-98, 47.4), (-84, 47.8), (-70, 47), (-56, 47.4), (-42, 47), (-28, 47.6), (-12, 47.2), (0, 47.8), (9, 47.6), (18, 47.2), (30, 46.6), (44, 48), (58, 47.2), (72, 46.6), (84, 47.6), (94, 47.6), (104, 47.6), (113, 47.2), (122, 47)]]),
    'desa2': ('desa', 34, [[(-90, 47.6), (-90.4, 54), (-91.6, 60.4)], [(-91.6, 60.4), (-76, 60.8), (-60.4, 60.3), (-42, 60.7), (-24.2, 60.3), (-10, 60.7), (-2, 60.4)], [(-60.6, 35.5), (-60.2, 41), (-60.4, 47.2), (-60.2, 54), (-60.4, 60.3), (-60.6, 68), (-60.4, 76), (-60, 84), (-58.4, 92.2)],
                         [(-24.2, 35.5), (-23.8, 41), (-24, 47.4), (-23.6, 54), (-24.2, 60.3), (-24.4, 67), (-24.4, 72.4), (-23, 82), (-20, 92.4)], [(-89, 47.7), (-88.6, 41), (-88.4, 35.8), (-74, 35.9), (-60.6, 35.5)], [(-24.2, 35.5), (-12, 35.7), (-1, 35.4), (5.6, 37), (7.4, 42), (7, 47.6)],
                         [(123.6, 66), (116, 66.2), (105.4, 66)], [(119.2, 134.4), (115, 137.4), (109.8, 141), (108.8, 145)], [(115, 137.4), (120, 143), (122.8, 148)]]),
    'kebun': ('kebun', 38, [[(26.2, 46.8), (24.8, 53), (25.4, 60), (26, 66), (28.6, 72.6)], [(-24.4, 72.4), (-10, 73.2), (4, 73), (16, 72.8), (28.6, 72.6), (40, 73), (56, 72.6), (70, 72.8), (86, 73.4)], [(50.8, 47.6), (51.4, 56), (50, 64), (50.6, 72.8)], [(78.8, 46.8), (79.6, 56), (78.4, 66), (78.6, 73)], [(38.4, 73), (38, 82), (38.6, 91.8)],
                         [(-20, 92.4), (-8, 92.2), (3.6, 92.2), (20, 92.4), (38.6, 91.8), (54, 92.4), (70, 92.2), (88, 92.4)], [(69.4, 72.8), (68.6, 82), (69, 92.2)], [(123, 77), (134, 76.4), (146, 76.8), (158.6, 76.6)], [(158, 76.8), (158.6, 90), (158, 106)], [(123, 105.8), (140, 106.2), (158, 105.8), (172, 105), (184.2, 104)], [(123, 88), (119.4, 88), (104.8, 87)],
                         [(-97, 92.3), (-78, 92.6), (-58.4, 92.2), (-38, 92), (-20, 92.4)], [(-58.4, 92.2), (-58.6, 108), (-58, 124), (-58.4, 140), (-58, 154.4)], [(-20, 92.4), (-20.4, 108), (-20, 124), (-20.2, 140), (-20, 154.4)], [(-94, 124), (-76, 124.2), (-58, 124), (-39, 124.2), (-20, 124), (-2, 124), (14.4, 124.4)], [(14, 110.8), (14.4, 124.4), (13.4, 138), (14, 154)], [(-94, 154.4), (-58, 154.4), (-39, 154.6), (-20, 154.4), (-2, 154.4), (14, 154)],
                         [(5.4, 92.2), (5, 102), (6, 110.4), (14, 110.8), (40, 111.4), (68, 110.8), (68.6, 102), (69, 92.2)], [(68, 110.8), (66.4, 118), (62.4, 127)],
                         [(184.2, 104), (184, 118), (184.4, 134.4), (184, 154)], [(284, 90), (284.4, 98), (283.6, 108), (283.6, 117.6)], [(184, 118), (206, 118.4), (227, 118), (250, 118.4), (268, 118), (283.6, 117.6)], [(184.4, 134.4), (206, 134.2), (227, 134.4), (250, 134.2), (268, 134.4)], [(227, 118), (227.4, 134.4), (227, 154)], [(184, 154), (206, 154.4), (227, 154), (250, 154.4), (268, 154)], [(172.6, 121), (178, 118.8), (184, 118)]]),
    'hutan': ('lumpur', 34, [[(52.6, 47.4), (53.6, 38), (51, 30), (52.4, 21), (53.4, 17.6)]]),
    'tambang': ('lumpur', 46, [[(122.2, 118), (134, 118.8), (146, 120), (160, 119.2), (172.6, 121), (175, 133), (171, 146), (157, 152), (141, 151.4), (129.6, 145), (126.8, 132), (130, 119)], [(149.6, 151.8), (150.4, 147.6), (149.6, 143.6)]]),
    'lorong': ('setapak', 25, [[(30, 56.8), (40, 57), (51.4, 56.4), (64, 57.2), (79.6, 56.6), (88, 57)], [(53.4, 36.6), (64, 36.2), (76, 36.6), (88, 36.2)], [(123, 57.4), (136, 57), (156, 57.6), (164, 59.6), (172, 61)], [(-2, 60.4), (4, 61), (14, 61.2), (25.2, 60.6)], [(6, 55), (14, 55.2), (24.8, 55)], [(24.8, 44), (24.6, 47)], [(122.4, 67.8), (136, 68), (160, 67.6), (184, 69)], [(284, 24.8), (274, 24.6), (268.6, 24.8)], [(284, 24.8), (292, 24.6), (301, 24.8)], [(284, 16), (292, 16.2), (301, 16)], [(4, 61), (4.4, 55.2), (6, 55)], [(-60.2, 77), (-76, 76.4), (-92, 76)]]),
    'jejak': ('setapak', 15, [[(52, 21), (44, 19), (34, 20), (24, 18.6), (12, 20.6), (0, 19.4), (-12, 21), (-24, 22)], [(24, 18.8), (23, 13), (21, 8.6), (12, 7.4)], [(21, 8.6), (30, 6.4), (36, 8.4)], [(54, 15), (64, 13.4), (73, 15), (80, 12)], [(73, 15), (72.4, 10), (70, 5.6)], [(54, 15), (50, 9.6), (44, 7)], [(86, 57), (90, 54)], [(64, 57), (64.6, 60.6)], [(38, 57), (37.4, 62.4)], [(62, 36), (61.2, 28.8)], [(88, 36), (90.4, 40), (91.6, 45.6)],
                            [(-24.2, 35.5), (-24, 28), (-24, 22), (-36, 19), (-46, 21), (-60.4, 24), (-60.6, 35.5)], [(-60.4, 24), (-66, 19), (-72, 18.4), (-82, 19), (-88, 13)], [(-36, 19), (-36, 12), (-32, 7)], [(62.4, 127), (52, 131), (42, 129), (35, 134)], [(62.4, 127), (72, 132), (82, 130.4)], [(52, 131), (52, 139), (52, 147.4), (47, 151)], [(72, 132), (75, 137), (75.2, 146), (73, 151)], [(283.6, 117.6), (284.4, 123), (289, 127), (294.6, 128), (300, 127.6)], [(289, 127), (287, 134), (281.6, 138), (278.6, 143)], [(287, 134), (292.6, 139), (293, 146)]]),
    'aspal': ('aspal', 62, [[(124, -2), (123, 14), (121.4, 30), (122.4, 47), (124, 62), (122.4, 78), (123.4, 96), (122.4, 114), (121.6, 126), (119.2, 134.4)], [(122.4, 47), (140, 46.6), (158, 47)]]),
    'pabrik': ('aspal', 50, [[(121.6, 29), (134, 29.4), (146, 29.2), (158, 29.4)], [(123, 73.4), (113, 73.6), (106, 74)]]),
    'kota': ('kota', 54, [[(158, 47), (184, 47), (212, 47), (240, 47), (264, 47), (284, 47), (303.4, 47)], [(158, 29.4), (170, 29), (184, 29), (212, 29), (240, 29), (264, 29), (284, 29), (301, 29.2)], [(172, 61), (184, 61), (212, 61), (240, 61), (264, 61), (284, 61), (303.4, 61)], [(184, 75.6), (212, 75.6), (240, 75.6), (264, 75.6), (284, 75.6)], [(158.4, 89), (170, 89), (184, 89), (212, 89), (240, 89), (264, 89)],
                        [(184, 29), (184, 47), (184, 61), (184, 75.6), (184, 89), (184.2, 104)], [(212, 29), (212, 47), (212, 61), (212, 75.6), (212, 89)], [(240, 29), (240, 47), (240, 61), (240, 75.6), (240, 89)], [(264, 29), (264, 47), (264, 61), (264, 75.6), (264, 89)], [(284, -2), (284, 14), (284, 29), (284, 47), (284, 61), (284, 75.6), (284, 90)]]),
})
RUAS += [(51.6, 26, 130, 'lumpur'), (52.8, 40, 90, 'lumpur'), (25.4, 61, 110, 'lumpur'), (50.6, 62, 100, 'lumpur'), (38.2, 84, 130, 'lumpur'), (14, 72.8, 120, 'rusak'), (60, 72.6, 130, 'rusak'), (78.6, 60, 110, 'rusak'), (88, 47.6, 110, 'rusak'), (109, 47.4, 100, 'rusak'), (122.8, 20, 120, 'rusak'), (123.2, 90, 130, 'rusak'), (134, 76.4, 110, 'lumpur'), (158.4, 92, 130, 'rusak'), (70, 46.6, 80, 'rusak'),
         (-60.3, 66, 110, 'lumpur'), (-23, 80, 120, 'lumpur'), (-78, 92.6, 130, 'rusak'), (-58.2, 116, 130, 'lumpur'), (-20.2, 132, 130, 'lumpur'), (-39, 124.2, 120, 'rusak'), (66, 119, 120, 'lumpur'), (184.2, 127, 120, 'rusak'), (227, 145, 130, 'lumpur'), (283.8, 104, 110, 'lumpur'), (146, 120, 130, 'lumpur'), (174, 134, 130, 'lumpur'), (128, 138, 130, 'lumpur'), (-80, 47.6, 90, 'rusak'), (122, 108, 120, 'rusak')]

# ================================================================ halaman dan lantai
for q in ((9.6, 40.6, 23.6, 47), (3.4, 49.4, 27, 55.6), (3.4, 56.4, 21.6, 61.4), (42, 41, 50.4, 47), (55.6, 40, 67.4, 47), (67.8, 42, 92, 47), (57, 32.4, 87, 36.6), (33, 52.4, 48.6, 57), (53.6, 52.4, 76, 57.2), (82, 53, 92, 57.4), (42.6, 12.6, 63, 18), (126, 53.6, 156, 57.8), (134, 63.4, 160, 68), (30, 41.4, 36, 44.6),
          # desa barat
          (-22.4, 40.6, 1.6, 47), (-58, 35, -26.8, 45.8), (-75.8, 40, -61.6, 47), (-88.4, 41, -76.4, 47), (-87.4, 31, -65, 35.8), (-22, 31, -1.6, 35.6), (-21.4, 49.6, -.6, 59.6), (-41.6, 49, -26, 60), (-88.6, 54, -62, 60), (-22.6, 61, -11, 65.4), (-63, 24, -58, 28),
          # perkebunan Riski, Bian, tambang, konservasi, pesisir
          (-56.6, 95, -22.4, 107.4), (186.4, 107, 226, 117), (54, 122.6, 69, 128.4), (105.8, 131, 122, 147.4), (30.6, 132.6, 42, 140),
          # kawasan timur dan pekarangan kandang
          (266.6, 17, 282, 26.6), (286, 17, 305.4, 26.6), (286, 9.6, 304, 17.4), (268, 9.6, 282, 16), (9.6, 32.6, 21.6, 39.4), (274, 112, 282.4, 117)): halaman(*q)
for q, b in (((142.4, 35.6, 168, 45.2), PAVING), ((127.4, 40.4, 141.2, 45.2), PAVING), ((104.6, 38.6, 120.6, 45.4), BETON), ((130, 22.4, 160, 28.4), BETON), ((104.6, 70.4, 118.6, 76.2), BETON),
             ((-54.4, 37.6, -28.4, 44.8), PAVING), ((104, 55.4, 119, 64.8), PAVING), ((187.4, 17.4, 208.8, 26.8), PAVING), ((-33.2, 57.2, -26, 59.4), BETON),
             # kota: blok demi blok
             ((163, 23, 181.6, 27.2), PAVING), ((168.4, 41.4, 181.8, 45.2), PAVING), ((186, 38.4, 210, 45.2), BETON), ((214.2, 38.6, 238, 45.2), BETON), ((242, 38, 262, 45.2), BETON), ((163.6, 55.4, 181.8, 59.2), BETON), ((186, 55.6, 210, 59.2), PAVING), ((226.4, 55, 238, 59.2), PAVING), ((242, 55, 262, 59.2), PAVING),
             ((163.4, 68.6, 181.8, 87), BETON), ((186, 70.6, 210, 73.8), PAVING), ((214, 70.4, 238, 73.8), PAVING), ((242, 70.4, 262, 73.8), PAVING), ((214, 23, 238, 27.2), PAVING), ((242, 23, 262, 27.2), PAVING), ((186, 84.6, 210, 87.2), PAVING), ((215, 92.6, 238, 102), PAVING), ((214, 84.6, 238, 87.2), PAVING), ((242, 84.6, 262, 87.2), PAVING),
             ((266.4, 37.4, 282, 45.2), PAVING), ((286, 37.4, 301.4, 45.2), PAVING), ((266.4, 55.4, 282, 59.2), PAVING), ((286, 49.4, 304.8, 59.2), PAVING), ((286, 63, 304.8, 73.6), PAVING), ((302, 45, 305, 74), PAVING), ((267.4, 78.4, 281.2, 102.4), DASAR), ((286.8, 78.4, 300.4, 102.4), DASAR),
             ((126.6, 112.4, 172, 116.6), DASAR), ((-49.6, 100.6, -26, 106.8), KERIKIL)): lantai(*q, b)
lantai(52.8, 48.8, 57.4, 52, HALAMAN, 30, 1.)
lantai(130.4, 122, 171.6, 149, DASAR, 200, 1.6)

# ================================================================ bukit: (x, y, rx, ry, gelombang)
BUKIT += [(19, 6.4, 20.5, 8.4, .32), (73, 4.6, 13.6, 6.4, .32), (151, 5.4, 18, 7.2, .3), (-20, 5, 14, 6.6, .32), (-56, 6.4, 17, 8, .32), (-86, 5, 12, 7, .32), (44, 153.4, 13, 5.4, .3), (80, 119.6, 8, 5, .3), (206, 5, 22, 5.6, .3), (250, 6, 20, 7, .3)]
# tanggul teras tambang: (x, y, rx dalam, ry dalam, rx luar, ry luar, batas bawah)
TERAS = [(149.5, 136, 14.6, 8.6, 18.6, 12.4, 134), (149.5, 137, 9.4, 5.2, 12.2, 7.6, 136)]

# ================================================================ desa lama
gedung('rumah', 'rumah1', 17, 43.2, 'Rumahmu', 2); gedung('toko', 'toko', 46.2, 44.4, 'Toko Bu Sari', 54); gedung('balai', 'balai', 61.4, 43.6, 'Balai Desa'); gedung('rumah_a', 'rumah_a', 71, 43.8, 'Rumah Warga', -26); gedung('rumah_b', 'rumah_b', 82.6, 43.9, 'Rumah Warga', 40); gedung('surau', 'surau', 89.4, 43.4, 'Surau Al-Ikhlas')
gedung('rumah_c', 'rumah_c', 60, 34.2, 'Rumah Warga'); gedung('penyuluh', 'pos_penyuluh', 67.4, 34.4, 'Pos Penyuluh Bu Maya', -26); gedung('rumah_d', 'rumah_d', 74.2, 34.2, 'Rumah Warga', 20); gedung('rumah_i', 'rumah_e', 81.6, 34.4, 'Rumah Warga', -30)
gedung('lapak', 'lapak', 36.4, 55, 'Lapak Timbang Pak Joko'); gedung('bengkel', 'bengkel', 43.8, 55, 'Bengkel Andi'); gedung('pembibitan', 'pembibitan', 58.6, 55.2, 'Pembibitan Rina'); gedung('rumah_tani', 'rumah_d', 66.4, 55, 'Rumah Pak Tani', 20); gedung('warung', 'warung', 73, 55, 'Warung Mak Ijah'); gedung('walet', 'rumah_walet', 86.8, 54.8, 'Rumah Walet', 20)
gedung('kantor_kab', 'kantor_kab', 134.4, 42.8, 'Kantor Kabupaten'); gedung('spbu', 'spbu', 111.8, 43.6, 'SPBU Sotek', -70, kotak=[(-128, -24, 116, 16), (64, -40, 80, 24)]); gedung('pasar_los', 'pasar_los', 152.6, 40.4, 'Pasar Kabupaten'); gedung('kios0', 'kios0', 147, 44.4, 'Pasar Kabupaten'); gedung('kios1', 'kios1', 152.6, 44.4, 'Pasar Kabupaten'); gedung('kios2', 'kios2', 158.2, 44.4, 'Pasar Kabupaten')
gedung('pabrik', 'pabrik', 145.6, 27, 'Pabrik Sawit Borneo Lestari', -107); gedung('peron', 'peron', 134, 26.8, 'Pelataran Muat TBS'); gedung('gudang_pelabuhan', 'gudang_pelabuhan', 112.4, 71.8, 'Gudang Pelabuhan', -60)
gedung('rumah_e', 'rumah_a', 164.4, 43.4, 'Rumah Warga', -26); gedung('rumah_f', 'rumah_b', 130, 55.4, 'Rumah Warga', 40); gedung('rumah_g', 'rumah_c', 138, 55.2, 'Rumah Warga'); gedung('rumah_h', 'rumah_e', 146, 55.4, 'Rumah Warga', -30); gedung('rumah_j', 'rumah_a', 153, 55.4, 'Rumah Warga', -26); gedung('barak', 'barak', 146.6, 66, 'Barak Pekerja', -108)
gedung('pos_hutan', 'pos_hutan', 47, 15.6, 'Pos Jaga Hutan', -20); gedung('menara', 'menara', 60.4, 16.2, 'Menara Pantau Api', kotak=[(-24, -20, 48, 18)]); gedung('gapura', 'gapura', 50.4, 60.2, 'Gerbang Desa', kotak=[(-74, -5, 16, 9), (58, -5, 16, 9)])
bld[:] = [b for b in bld if b['id'] != 'gapura'] + [b for b in bld if b['id'] == 'gapura']
for id_, x, y in (('gudang', 6.4, 53.6), ('timbang', 12.4, 53.6), ('garasi', 18.8, 53.6), ('kantor', 6.4, 60), ('mess', 12.6, 60), ('pabrik_mini', 18.8, 60)): lots.append(dict(id=id_, x=round(x * T), y=round(y * T))); blok(x - 3, y - 4, x + 3, y + 1); padat(x * T - 15, y * T - 6, 30, 7)

# ================================================================ desa barat: Kopdes, puskesmas, SDN 005, masjid, pasar, dapur MBG
gedung('kopdes', 'kopdes', -3.4, 43.2, 'Kopdes Merah Putih', -39); gedung('gudang_kopdes', 'gudang_kopdes', -11.6, 43, 'Gudang Kopdes'); gedung('puskesmas', 'puskesmas', -18.2, 43, 'Puskesmas Sotek')
gedung('sd_kelas', 'kelas_sd', -45.6, 36.3, 'SDN 005 Penajam', -28 + 88); gedung('sd_kelas2', 'kelas_sd', -33.5, 36.3, 'SDN 005 Penajam', -28); gedung('sd_guru', 'guru_sd', -55, 39.8, 'Ruang Guru SDN 005'); gedung('sd_kantin', 'kantin', -29.6, 41.4, 'Kantin SDN 005'); gedung('sd_gerbang', 'gerbang_sd', -44, 45.2, 'Gerbang SDN 005', kotak=[(-74, -5, 16, 9), (58, -5, 16, 9)])
pagar('sd', -57.6, 45.2, -26.6, 45.2, [(-46.4, -41.6)]); pagar('sd', -57.6, 35.2, -57.6, 45.2); pagar('sd', -26.4, 35.2, -26.4, 45.2)
gedung('halte_desa', 'halte', 3.7, 45, 'Halte Desa'); gedung('masjid', 'masjid', -70.4, 42.8, 'Masjid Jami Sotek'); gedung('rumah_k', 'rumah_i', -80, 43.4, 'Rumah Warga'); gedung('rumah_l', 'rumah_j', -86, 43.4, 'Rumah Warga', -22); gedung('pos_ronda', 'pos_ronda', -63.2, 44.4, 'Pos Ronda')
gedung('rumah_m', 'rumah_h', -84.2, 33.4, 'Rumah Warga', -31); gedung('rumah_n', 'rumah_g', -77.2, 33.4, 'Rumah Warga', -38); gedung('rumah_vina', 'rumah_vina', -69.4, 33.4, 'Rumah Vina', 36)
gedung('rumah_o', 'rumah_f', -18.8, 33.4, 'Rumah Warga', -34); gedung('rumah_p', 'rumah_c', -12, 33.3, 'Rumah Warga'); gedung('rumah_q', 'rumah_a', -5.4, 33.4, 'Rumah Warga', -26)
gedung('los_desa', 'los_desa', -15.4, 56, 'Pasar Desa Sotek'); gedung('kios3', 'kios3', -8.4, 57, 'Kios Sayur'); gedung('kios4', 'kios4', -5.4, 57, 'Kios Buah'); gedung('kios5', 'kios5', -2.4, 57, 'Kios Bumbu')
gedung('dapur_mbg', 'dapur_mbg', -29.8, 56, 'Dapur MBG', 0); gedung('panggung', 'panggung', -37.6, 53, 'Panggung Desa')
gedung('rumah_r', 'rumah_f', -86, 57.2, 'Rumah Warga', -34); gedung('rumah_s', 'rumah_b', -79.4, 57.2, 'Rumah Warga', 40); gedung('rumah_t', 'rumah_d', -72.8, 57.2, 'Rumah Warga', 20); gedung('rumah_u', 'rumah_e', -66.4, 57.2, 'Rumah Warga', -30)
gedung('saung', 'saung', -77.4, 70.4, 'Saung Sawah'); gedung('saung2', 'saung', -43.4, 68.4, 'Saung Sawah'); gedung('rumah_v', 'rumah_i', -8, 78.6, 'Rumah Warga'); gedung('rumah_w', 'rumah_d', -30.6, 84.4, 'Rumah Warga', 20)

# ================================================================ SMPN 7, kota, SMAN 10
gedung('smp_kelas', 'kelas_smp', 111.6, 54.2, 'SMPN 7 Penajam', -28); gedung('smp_guru', 'guru_smp', 106.6, 59.8, 'Ruang Guru SMPN 7'); gedung('smp_kantin', 'kantin', 117, 59.4, 'Kantin SMPN 7'); gedung('smp_gerbang', 'gerbang_smp', 111.8, 64.8, 'Gerbang SMPN 7', kotak=[(-74, -5, 16, 9), (58, -5, 16, 9)])
pagar('smp', 103.6, 64.8, 119.6, 64.8, [(109.4, 114.2)]); pagar('smp', 103.6, 52.8, 103.6, 64.8); pagar('smp', 119.6, 52.8, 119.6, 64.8)
gedung('sma_kelas', 'kelas_sma', 198, 16.4, 'SMAN 10 Penajam', -28); gedung('sma_guru', 'guru_sma', 189.8, 20.6, 'Ruang Guru SMAN 10'); gedung('sma_kantin', 'kantin', 206.4, 20.2, 'Kantin SMAN 10'); gedung('sma_gerbang', 'gerbang_sma', 198, 26.6, 'Gerbang SMAN 10', kotak=[(-74, -5, 16, 9), (58, -5, 16, 9)])
pagar('sma', 186.6, 26.6, 209.6, 26.6, [(195.6, 200.4)]); pagar('sma', 186.6, 15.6, 186.6, 26.6); pagar('sma', 209.6, 15.6, 209.6, 26.6)
gedung('kantor_tio', 'kantor_tio', 167.4, 25.2, 'Kantor Etam Mineral'); gedung('kantor_bian', 'kantor_bian', 175.8, 25.2, 'Kantor Bian Agro')
gedung('rumah_x', 'rumah_mewah2', 219, 25, 'Rumah Tio'); gedung('rumah_y', 'rumah_g', 227, 25, 'Rumah Warga', -38); gedung('rumah_z', 'rumah_h', 233.6, 25, 'Rumah Warga', -31); gedung('rumah_ka', 'rumah_f', 245.4, 25, 'Rumah Warga', -34); gedung('rumah_kb', 'rumah_g', 252, 25, 'Rumah Warga', -38); gedung('rumah_kc', 'rumah_h', 258.6, 25, 'Rumah Warga', -31)
gedung('ruko_c', 'ruko_c', 172.6, 43.2, 'Ruko', 0, None, [('bank', 'Bank Etam', -39), ('toko_emas', 'Toko Emas', 39)]); gedung('halte', 'halte', 179, 44, 'Halte Kota')
gedung('polisi', 'polisi', 191.6, 41.2, 'Kantor Polisi'); gedung('damkar', 'damkar', 203.6, 41.2, 'Pos Pemadam Kebakaran', 52); gedung('rumah_sakit', 'rumah_sakit', 220.4, 41, 'Rumah Sakit Etam'); gedung('ruko_a', 'ruko_a', 233.6, 43.2, 'Ruko', 0, None, [('apotek', 'Apotek', -78), ('koran', 'Kantor Berita Suara Etam', 0), ('fotokopi', 'Fotokopi', 78)]); gedung('swalayan', 'swalayan', 252.4, 40.4, 'Pasar Modern Etam')
gedung('bengkel_kota', 'bengkel_kota', 168.6, 57, 'Bengkel Kota', 52); gedung('kios6', 'kios3', 176.6, 57.4, 'Kios Gorengan'); gedung('kios7', 'kios5', 179.6, 57.4, 'Kios Es Campur')
gedung('ruko_b', 'ruko_b', 190.6, 57.2, 'Ruko', 0, None, [('toko_baju', 'Toko Baju', -78), ('elektronik', 'Toko Elektronik', 0), ('salon', 'Salon', 78)]); gedung('ruko_d', 'ruko_d', 198.8, 57.2, 'Ruko', 0, None, [('kopi', 'Kopi Etam', -78), ('toko_buku', 'Toko Buku', 0), ('cukur', 'Pangkas Rambut', 78)]); gedung('losmen', 'losmen', 206.4, 57.2, 'Losmen Etam')
gedung('tugu', 'tugu', 219.4, 51.4, 'Taman Kota', kotak=[(-30, -22, 60, 22)]); gedung('rumah_makan', 'rumah_makan', 230.4, 57.2, 'Rumah Makan Selera Etam', 40); gedung('halte2', 'halte', 236.4, 58, 'Halte Taman'); gedung('sasana', 'sasana', 246.4, 57.2, 'Sasana Tinju Geral'); gedung('kantor_dinas', 'kantor_dinas', 256.4, 57.2, 'Kantor Dinas Kebersihan', -10)
gedung('terminal', 'terminal', 172.6, 73, 'Terminal Etam', kotak=[(-60, -46, 120, 22), (-187, -6, 8, 6), (-127, -6, 8, 6), (119, -6, 8, 6), (179, -6, 8, 6), (-187, -46, 8, 6), (179, -46, 8, 6)])
gedung('apartemen', 'apartemen', 191, 72.4, 'Apartemen Reza'); gedung('rumah_kd', 'rumah_g', 200.4, 72, 'Rumah Warga', -38); gedung('rumah_ke', 'rumah_f', 206.8, 72, 'Rumah Warga', -34); gedung('rumah_kf', 'rumah_h', 217.6, 72, 'Rumah Warga', -31); gedung('rumah_kg', 'rumah_g', 224.2, 72, 'Rumah Warga', -38); gedung('rumah_kh', 'rumah_e', 231.4, 72, 'Rumah Warga', -30); gedung('rumah_ki', 'rumah_f', 245.6, 72, 'Rumah Warga', -34); gedung('rumah_kj', 'rumah_h', 252.4, 72, 'Rumah Warga', -31); gedung('rumah_kk', 'rumah_g', 259, 72, 'Rumah Warga', -38)
gedung('rumah_kl', 'rumah_h', 190, 85.6, 'Rumah Warga', -31); gedung('rumah_km', 'rumah_j', 196.6, 85.6, 'Rumah Warga', -22); gedung('rumah_kn', 'rumah_f', 203.4, 85.6, 'Rumah Warga', -34); gedung('rumah_ko', 'rumah_i', 218, 85.6, 'Rumah Warga'); gedung('rumah_kp', 'rumah_g', 225, 85.6, 'Rumah Warga', -38); gedung('rumah_kq', 'rumah_a', 232, 85.6, 'Rumah Warga', -26); gedung('gudang_tani', 'gudang_tani', 248, 85.4, 'Gudang Tani Kota', 40); gedung('rumah_kr', 'rumah_h', 257.6, 85.6, 'Rumah Warga', -31)

# ================================================================ perkebunan besar, tambang, konservasi, pesisir
gedung('kantor_riski', 'kantor_kebun', -51.6, 100.2, 'Kantor Kebun Riski', -10); gedung('gudang_riski', 'gudang_tbs', -41.6, 100, 'Gudang TBS Riski', 40); gedung('timbang_riski', 'timbang', -32.4, 99.8, 'Timbangan Truk', 40, kotak=[(30, -18, 26, 18)]); gedung('garasi_riski', 'garasi', -27, 105.6, 'Garasi Kebun', kotak=[(-68, -34, 136, 8), (-68, -30, 6, 28), (62, -30, 6, 28)]); gedung('barak_riski', 'barak', -44, 106.4, 'Barak Kebun Riski', -108)
gedung('rumah_bian', 'rumah_mewah', 191.4, 112.6, 'Rumah Bian'); gedung('kantor_kebun_bian', 'kantor_bian2', 201.6, 112.6, 'Kantor Kebun Bian', -10); gedung('gudang_bian', 'gudang_tbs', 211, 112.4, 'Gudang TBS Bian', 40); gedung('garasi_bian', 'garasi', 220.6, 112.4, 'Garasi Kebun Bian', kotak=[(-68, -34, 136, 8), (-68, -30, 6, 28), (62, -30, 6, 28)])
gedung('kantor_tambang', 'kantor_tambang', 130.4, 114.4, 'Tambang Etam Mineral', 0); gedung('bengkel_tambang', 'garasi', 138.6, 114.6, 'Bengkel Alat Berat', kotak=[(-68, -34, 136, 8), (-68, -30, 6, 28), (62, -30, 6, 28)]); gedung('pemecah', 'pemecah', 150.6, 114.4, 'Penggerus Batu Bara', kotak=[(-122, -28, 70, 26), (54, -26, 62, 22)])
gedung('konservasi', 'pos_konservasi', 60, 125.6, 'Pos Konservasi', -26)
gedung('pelelangan', 'pelelangan', 113, 133, 'Pelelangan Ikan', kotak=[(-98, -36, 6, 34), (92, -36, 6, 34), (-90, -20, 180, 14)]); gedung('rumah_na', 'nelayan_a', 108.4, 137, 'Rumah Nelayan', -12); gedung('rumah_nb', 'nelayan_b', 121.4, 139.6, 'Rumah Nelayan', -12); gedung('rumah_nc', 'nelayan_c', 115.6, 142, 'Rumah Nelayan', -12); gedung('rumah_nd', 'nelayan_a', 119.6, 146.6, 'Rumah Nelayan', -12)

# ================================================================ kawasan timur: Bukit Kencana, kawasan bisnis, Pantai Etam, ladang minyak, hutan bakau
gedung('pondok_haqi', 'nelayan_c', 35.6, 70.6, 'Pondok Haqi', -12); gedung('vila_iky', 'vila_iky', 295, 22.2, 'Vila Iky', -100); gedung('vila_a', 'vila_a', 274.4, 22.2, 'Vila Bukit Kencana', -100); gedung('vila_b', 'vila_b', 295, 13.6, 'Vila Bukit Kencana', -100)
gedung('gerbang_bukit', 'gerbang_bukit', 284, 27.6, 'Gerbang Bukit Kencana', kotak=[(-74, -5, 16, 9), (58, -5, 16, 9)])
gedung('graha_iky', 'graha_iky', 269.8, 43, 'Graha Iky'); gedung('showroom', 'showroom', 277.4, 43, 'Etam Motor', 94); gedung('kantor_bayu', 'kantor_bayu', 290.8, 43, 'Kantor Bayu Energi'); gedung('halte3', 'halte', 298, 44, 'Halte Pantai')
gedung('rumah_la', 'rumah_g', 269.6, 57, 'Rumah Warga', -38); gedung('rumah_lb', 'rumah_f', 277, 57, 'Rumah Warga', -34)
gedung('warung_a', 'warung_pantai', 289.4, 57.2, 'Warung Pesisir'); gedung('warung_b', 'warung_pantai', 294.6, 57.2, 'Warung Ikan Bakar'); gedung('kios_pantai', 'kios4', 299.2, 57.4, 'Kios Kelapa Muda')
gedung('gerbang_pantai', 'gerbang_pantai', 303.4, 51.2, 'Gerbang Pantai Etam', kotak=[(-74, -5, 16, 9), (58, -5, 16, 9)]); gedung('panggung_pantai', 'panggung', 292.4, 67.6, 'Panggung Pantai'); gedung('mercusuar', 'mercusuar', 306.6, 41.4, 'Mercusuar Teluk Sotek')
gedung('rumah_lc', 'rumah_h', 270, 72, 'Rumah Warga', -31); gedung('rumah_ld', 'rumah_g', 277, 72, 'Rumah Warga', -38)
gedung('kantor_lapangan', 'kantor_lapangan', 274.4, 82.6, 'Kantor Ladang Minyak', -10); gedung('gudang_bayu', 'gudang_bayu', 293.4, 83, 'Gudang Bayu Energi', 40); gedung('pos_mangrove', 'pos_mangrove', 278, 114.6, 'Wisata Bakau Sotek')
for a, b in ((267.4, 281.2), (286.8, 300.4)):
    kiri_ = a < 280; pagar('kawat', a, 78.4, b, 78.4); pagar('kawat', a, 102.4, b, 102.4); pagar('kawat', a if kiri_ else b, 78.4, a if kiri_ else b, 102.4); pagar('kawat', b if kiri_ else a, 78.4, b if kiri_ else a, 102.4, [(84.4, 90.4)])
lots.append(dict(id='kandang', x=round(15.4 * T), y=round(34.6 * T))); blok(10, 30, 21.4, 39.4); padat(15.4 * T - 15, 34.6 * T - 6, 30, 7)

# ================================================================ jembatan, titian, dermaga
jemb = dict(x0=int(sungai_x(47.5) - sungai_w(47.5) - 1.2), x1=int(sungai_x(47.5) + sungai_w(47.5) + 1.2), y0=46, y1=48); buka = []
TITIAN = [(25.8, 60, 72), (50.2, 60, 72), (78.5, 60, 73), (-60.4, 72, 84), (-24.4, 66, 77), (52, 137, 148), (75.2, 137, 149)]
kanan = lambda y: sungai_x(y) + sungai_w(y); kiri = lambda y: sungai_x(y) - sungai_w(y)
dermaga = [(x, y) for x in range(int(kanan(74)) - 3, int(kanan(74)) + 1) for y in (73, 74)] + [(x, y) for x in range(int(kiri(53)), int(kiri(53)) + 3) for y in (53,)] + [(x, y) for x in range(int(kanan(87)) - 2, int(kanan(87)) + 1) for y in (86,)] + [(x, y) for x in range(int(kanan(141)) - 4, int(kanan(141)) + 2) for y in (140, 141)] + [(x, y) for x in range(int(kanan(146)) - 5, int(kanan(146)) + 2) for y in (145,)] + [(x, y) for x in range(int(kiri(131)) - 1, int(kiri(131)) + 3) for y in (130,)] + [(x, y) for x in range(308, 316) for y in (65, 66)] + [(x, y) for x in range(301, 306) for y in (127,)]
tambat = [[round(x * T), round(y * T)] for x, y in ((kanan(75.8) - 2.2, 75.8), (kiri(54.8) + 1.8, 54.8), (kanan(87.6) - 1.6, 87.6), (kanan(143) - 3.4, 143), (kiri(132) + 1.9, 132))]

# ================================================================ tempat bernama
tempat.update(rumah=[17, 45], kebun=[24.6, 38], toko=[47.6, 46], balai=[61.4, 45.4], lapak=[36.4, 56.2], bengkel=[43.8, 56.4], pembibitan=[58.6, 56.4], penyuluh=[66.6, 36], rumah_tani=[66.4, 57], hutan=[53.4, 16.8], jembatan=[jemb['x0'] - 1.4, 47.4], kantor_kab=[134.4, 45], pabrik=[142.2, 28.8], pasar_kab=[152.6, 42.4], pelabuhan=[107.4, 74.4], lapangan=[55, 50.4],
              sawah=[64.4, 60.8], kebun_barat=[29.4, 74.8], kebun_selatan=[41.6, 75.6], lahan_timur=[128.4, 77.4], sungai=[90.4, 53.6], warung=[73, 56.8], surau=[89.4, 45.2], barak=[146.6, 68], spbu=[108.4, 45.6], peron=[134, 28.4], pos_hutan=[47, 17.2], menara=[60.4, 17.6], sumur=[25.6, 41.6], kebun_tua=[69, 80], kebun_inti=[20, 92.4], pasar_desa=[47.6, 46.4], kota=[139, 47], dermaga_desa=[kiri(53) - .8, 53.6],
              halte_desa=[3.7, 46], kopdes=[-4.6, 45], gudang_kopdes=[-11.6, 44.6], puskesmas=[-18.2, 45], sd=[-44, 43], sd_lapangan=[-44, 41], sd_gerbang=[-44, 46], sd_kantin=[-30, 43], sd_main=[-35, 42.6], sd_guru=[-55, 41.4], masjid=[-70.4, 44.8], pos_ronda=[-63.2, 45.4], pasar_baru=[-13, 57.6], kios_desa=[-5.4, 58.4], dapur_mbg=[-29.8, 57.6], dapur_muat=[-27.6, 57.8], panggung=[-37.6, 55.4], lapangan_desa=[-49.6, 54], sawah_barat=[-76, 72], sawah_barat2=[-44, 70], kolam=[-16.8, 65.2], saung=[-77.4, 71.4], ladang=[-34, 86],
              smp=[111.6, 62], smp_lapangan=[112, 61], smp_gerbang=[111.8, 65.6], smp_kantin=[117, 61], smp_guru=[106.6, 61.4], sma=[198, 24.6], sma_lapangan=[198, 22], sma_gerbang=[198, 27.4], sma_kantin=[206.2, 22], sma_guru=[189.8, 22.4],
              polisi=[191.6, 43.4], damkar=[202, 43.6], rumah_sakit=[220.4, 43.6], swalayan=[252.4, 42.8], apotek=[231.2, 44.8], koran=[233.6, 44.8], terminal=[172.6, 75], apartemen=[191, 74], losmen=[206.4, 58.8], rumah_makan=[231, 58.8], bengkel_kota=[168, 58.4], sasana=[246.4, 58.8], taman=[219.4, 53], kantor_tio=[167.4, 26.8], kantor_bian=[175.8, 26.8], bank=[171.4, 44.8], kopi=[196.4, 58.8], halte=[179, 45], halte2=[236.4, 59], kantor_dinas=[256.2, 59], perumahan=[224, 87], alun_alun=[226, 99],
              kantor_riski=[-52, 102], gudang_riski=[-40.6, 101.8], timbang_riski=[-33, 101], kebun_riski=[-58.4, 116], kebun_riski2=[-20.2, 138], kebun_bian=[201, 114.4], gudang_bian=[212, 114], kebun_bian2=[206, 118.4], proyek=[198.4, 104.9], proyek_bata=[207.9, 103.6], tambang=[131, 116.4], tambang_lubang=[146, 131], tambang_timbun=[160, 117.4], konservasi=[59.4, 127.4], pembalakan=[36, 136], hutan_selatan=[52, 131], pelelangan=[113, 134.6], dermaga_nelayan=[kanan(141) + 1.6, 141.2], kampung_nelayan=[115, 138.4], bukit_barat=[-24, 22], telaga=[-70, 18.6],
              kandang=[15.4, 36.6], vila_iky=[291.9, 24.6], vila_a=[271.3, 24.6], vila_b=[291.9, 16], graha_iky=[269.8, 45], kantor_bayu=[290.8, 45], showroom=[280.4, 44.8], pantai=[306.4, 61], pantai2=[306.6, 70], panggung_pantai=[292.4, 70.4], ladang_minyak=[277.6, 88], gudang_bayu=[294.6, 85], mercusuar=[306.6, 43.4], pos_mangrove=[278, 116.4], bakau=[293, 128.4], bakau2=[287.4, 134.6], dek_bakau=[303, 128], dermaga_pantai=[313.4, 66.6], warung_pantai=[292, 59.2], taman_bukit=[275, 14], halte3=[298, 45], gerbang_bukit=[284, 29.6], gerbang_pantai=[303.4, 52.4])

# daerah gerak: kotak tempat orang berkeliaran, bermain, atau berjualan (petak)
area.update(sd_lapangan=(-52, 38.4, -38, 44), sd_main=(-37.6, 40, -31.6, 44.2), smp_lapangan=(108.6, 56.6, 115.4, 64), sma_lapangan=(192.4, 18.6, 204, 25.6), lapangan_desa=(-56.6, 50.2, -42.6, 58), panggung=(-41, 53.8, -34.4, 59), pasar_desa=(-20.6, 50.4, -1, 53.6), pasar_baru=(-20.6, 57, -1, 59.4), taman=(214.6, 49.6, 225.6, 59), alun_alun=(215.6, 94.6, 237.6, 101.6), terminal=(164, 73.6, 181, 76.6), kampung_nelayan=(107, 134, 121, 146), hutan_selatan=(34, 118, 84, 138), pembalakan=(31.6, 133, 41, 139.6), tambang=(132, 124, 168, 148), kota=(186, 43.6, 262, 45), masjid=(-75, 44, -62, 46), kopdes=(-9, 44.4, 1, 46), proyek=(189.2, 104.1, 207.4, 106.4),
            pantai=(304.6, 52.6, 308.4, 72), kandang=(11.4, 35.6, 20, 38.6), panggung_pantai=(286.8, 68.6, 301, 73.4), ladang_minyak=(268.6, 85, 280.4, 101), kawasan_timur=(266.8, 43.8, 301, 45.4), bukit_kencana=(287, 23.6, 300, 26), bakau=(276, 120, 299, 144), lapangan=(53, 49, 57, 52))

# tempat parkir kendaraan dinas: x, y, arah 0..15 (4 = kanan)
parkir.update(polisi=[197, 43.6, 4], motor_polisi=[187.6, 43.4, 0], damkar=[200.8, 43.4, 0], damkar2=[204.8, 43.4, 0], ambulans=[227.4, 43.4, 4], ambulans_desa=[-14, 45.2, 4], mbg=[-27.6, 58.5, 4], bus_sekolah=[168, 78, 4], angkot=[166, 75.4, 4], angkot2=[177.6, 75.4, 4], bus=[172, 80, 4], pickup_kopdes=[.4, 45.4, 4], truk_riski=[-36, 103.6, 4], truk_bian=[216, 115.6, 4], truk_tambang=[142, 117.2, 4], truk_tambang2=[166, 118, 12], perahu_nelayan=[kanan(143) - 3.4, 143, 8], pickup_bayu=[286.6, 44.2, 4], truk_tangki=[297.6, 86.4, 4], truk_tangki2=[290, 92, 4])

# ================================================================ sawah petak: (x0, y0, x1, y1, tahap 0 baru tanam, 1 hijau, 2 menguning)
PLOT += [(56, 59.4, 61.4, 62.0, 1), (62, 59.2, 67.6, 61.9, 0), (68.2, 59.4, 73.4, 62.2, 2), (56.4, 62.5, 61.8, 64.4, 0), (62.4, 62.4, 67.4, 64.0, 2), (30.2, 59.4, 35.4, 61.8, 0), (36, 59.4, 41.6, 62, 1), (42.2, 59.4, 47, 62.2, 1), (31, 62.3, 36, 64, 2)]
for x0, x1, kolom, y0, baris in ((-94.6, -79.4, 3, 63, 4), (-75.4, -62.4, 2, 63, 4), (-94, -62.6, 6, 82.4, 3), (-57.6, -45.4, 2, 63, 4), (-41.4, -27, 3, 63, 3), (-56.6, -34.6, 4, 81, 3), (243, 262, 4, 93, 3)):
    r = random.Random(int(x0 * 7)); w = (x1 - x0) / kolom
    for i in range(kolom):
        for j in range(baris):
            g_ = .22 * math.sin(i * 1.7 + j); PLOT.append((x0 + i * w + .16, y0 + j * 3.02 + g_, x0 + (i + 1) * w - .16, y0 + (j + 1) * 3.02 - .32 + g_, (i + j * 2 + int(x0)) % 3))
for q in PLOT: blok(q[0] - .5, q[1] - .5, q[2] + .5, q[3] + .5)


# ================================================================ susulan: dipasang setelah tumbuhan disebar, supaya dunia di luar bidangnya tidak berubah
KAFE_MEJA = [(34.0, 43.7), (36.2, 43.7), (34.0, 45.0), (36.2, 45.0)]


def susulan():
    """Kopi Senja, Laundry Lisya, dan bilik mandi di rumah."""
    bersihkan(26.6, 40.8, 43.2, 45.2); bersihkan(22.8, 40.6, 24.8, 42.6)
    HALAMAN_.append((26.8, 41.6, 43.4, 47)); lantai(32.4, 42.9, 37.4, 45.7, PAVING, 12, .3); lantai(26.9, 43.2, 32.6, 44.6, PAVING, 10, .3); lantai(37.6, 43.2, 43, 44.7, PAVING, 10, .3)
    gedung('kafe', 'kafe', 29.8, 43.3, 'Kopi Senja', 0); gedung('laundry', 'laundry', 40.3, 43.3, 'Laundry Lisya', 28)
    for i, (x, y) in enumerate(KAFE_MEJA): S('meja_kafe' if i % 3 != 1 else 'meja_kafe_k', x, y, (16, 7)); S('kursi_kafe', x - .72, y + .02); S('kursi_kafe', x + .72, y + .02)
    S('lampu_untai', 35.1, 42.95, None); padat(35.1 * T - 46, 42.95 * T - 4, 5, 4); padat(35.1 * T + 41, 42.95 * T - 4, 5, 4); S('lampu_untai', 35.1, 45.75, None); padat(35.1 * T - 46, 45.75 * T - 4, 5, 4); padat(35.1 * T + 41, 45.75 * T - 4, 5, 4)
    S('papan_kafe', 32.9, 45.4, (16, 6)); S('wastafel', 33.0, 43.1, (18, 7)); S('pot_besar', 27.4, 44.7, (30, 9)); S('papan_laundry', 38.2, 44.6, (16, 6)); S('keranjang_cucian', 42.3, 44.1, (12, 7)); S('jemuran_warna', 35.4, 41.9, (70, 8)); S('bangku', 41.9, 44.9, (32, 7)); lampu(38, 45.9); lampu(32.2, 45.9)
    S('bilik_belakang', 23.9, 41.84, None); S('bilik_mandi', 23.9, 42.3, None); padat(23.9 * T - 18, 41.84 * T - 6, 36, 5); padat(23.9 * T - 18, 41.84 * T, 3, 14); padat(23.9 * T + 15, 41.84 * T, 3, 14); padat(23.9 * T - 18, 42.3 * T - 3, 36, 3)
    tempat.update(kafe=[29.8, 45], kafe_pesan=[29.0, 44.35], laundry=[41.2, 45], laundry_meja=[41.2, 44.35], laundry_dalam=[40.0, 43.95], jemuran_lisya=[35.4, 42.3], bilik=[23.9, 42.12], mandi=[23.9, 43], wastafel=[33.0, 43.6])
    for i, (x, y) in enumerate(KAFE_MEJA): tempat[f'kafe_{i}a'] = [x - .72, y + .08]; tempat[f'kafe_{i}b'] = [x + .72, y + .08]
    area.update(kafe=(27, 43.6, 37.4, 46), laundry=(38, 44.2, 43, 46))
    # rumah kembar Reza Auditore dan Ladesh Gimank dengan halaman bersama, di seberang Kopi Senja
    bersihkan(26.4, 48.8, 33.8, 56.4); HALAMAN_.append((26.7, 52.0, 33.9, 56.5)); lantai(29.3, 53.6, 31.4, 55.0, PAVING, 10, .35)
    gedung('rumah_auditore', 'rumah_auditore', 28.55, 52.6, 'Rumah Reza Auditore', -20); gedung('rumah_ladesh', 'rumah_ladesh', 32.05, 52.6, 'Rumah Ladesh Gimank', 20)
    S('duo_jemuran', 30.3, 53.0, None); S('duo_sofa', 30.35, 54.1, None); padat(30.35 * T - 24, 54.1 * T - 11, 48, 5); S('duo_galon', 31.75, 53.7, (30, 8)); S('duo_papan', 33.2, 56.0, (20, 5)); lampu(26.95, 55.4)
    tempat.update(duo_sofa_a=[30.05, 54.16], duo_sofa_b=[30.65, 54.16], duo_halaman=[30.3, 55.3], duo_galon=[31.75, 54.2], duo_kiri=[28.6, 54.9], duo_kanan=[32.5, 54.9], duo_jalan=[27.4, 55.9])
    area.update(duo=(26.9, 53.3, 33.6, 56.4))
