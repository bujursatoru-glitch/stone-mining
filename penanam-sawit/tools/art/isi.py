"""Perabot bernama, garis lapangan, pagar, lampu, tiang listrik, dan pohon tetap di semua wilayah. Satuan petak."""
from wilayah import *

# ================================================================ desa lama
S('sumur', 22.4, 42.2, (28, 14)); S('gerobak', 11.4, 44.6, (28, 8)); S('jemuran', 11.8, 41.6, (60, 5)); S('pisang0', 9.4, 42.2, (10, 7)); S('pisang1', 8.4, 44.8, (10, 7)); S('bangku', 20.6, 44.6, (32, 7)); S('ember', 21.4, 42.8); S('drum', 13.4, 44.2, (13, 8)); S('karung', 25.8, 44.4, (24, 8))
S('papan_info', 54.2, 45.2, (44, 8)); S('bendera/0', 56.4, 44.8, (12, 6)); S('bangku', 66.4, 45, (32, 7)); S('peti', 41.8, 45.2, (30, 9)); S('karung', 50, 45.2, (28, 9)); S('tumpuk_tbs', 33, 56, (40, 10)); S('drum', 47, 55.6, (13, 8)); S('drum_merah', 47.6, 56, (13, 8)); S('gerobak', 40, 56.4, (28, 8)); S('keranjang0', 69.8, 56, (14, 8)); S('keranjang1', 70.4, 56.4, (14, 8)); S('bangku', 73, 57.6, (32, 7)); S('jemuran', 76.8, 44.6, (60, 5)); S('jemuran', 70.6, 35.4, (60, 5)); S('kucing/duduk/0', 76.2, 56.2)
S('papan_hutan', 49.4, 29.4, (56, 6), 1.2); S('petunjuk', 49, 50, (6, 5)); S('petunjuk', 119.4, 49.6, (6, 5)); S('petunjuk', 23, 71, (6, 5)); S('petunjuk', 55.4, 20, (6, 5)); S('tph', 31, 74.6, (44, 8)); S('tph', 40.4, 79, (44, 8)); S('tph', 67, 74.8, (44, 8)); S('tph', 128.6, 84, (44, 8)); S('tumpuk_tbs', 20, 91, (40, 10)); S('tumpuk_tbs', 72, 91.2, (40, 10))
S('peti', 118, 72.8, (30, 9)); S('drum', 116.6, 73, (13, 8)); S('drum', 105.2, 72.2, (13, 8)); S('karung', 106.6, 72.4, (28, 9)); S('tumpuk_tbs_besar', 130.6, 24.4, (70, 12)); S('kerucut', 129, 27); S('kerucut', 158.6, 27.6); S('drum_merah', 118.4, 43, (13, 8)); S('drum_merah', 119, 43.4, (13, 8)); S('bangku', 140.4, 44.4, (32, 7)); S('bendera/0', 127.8, 44.2, (12, 6)); S('peti', 163, 45, (30, 9)); S('keranjang2', 144, 44.6, (14, 8)); S('keranjang0', 161.2, 44.8, (14, 8)); S('jemuran', 156.2, 65.4, (60, 5)); S('sumur', 137, 65.6, (28, 14)); S('jemuran', 142.2, 54.6, (60, 5))
for x, y in ((23.6, 45.4), (52.6, 45), (68.4, 45), (77.6, 45), (86, 45), (40.2, 57.9), (55, 58.4), (70.2, 58.2), (81.8, 58), (32, 58), (56, 37.4), (70.8, 37.4), (84.6, 37.4), (9.6, 55.9), (16, 55.9), (120, 45.2), (128.6, 45.2), (143, 45.4), (156, 45.6), (166.8, 45.2), (126.4, 27.4), (139.6, 30.8), (152, 30.8), (105.2, 76), (119, 71.6), (134, 58.4), (149.6, 58.4), (138.8, 68.8), (155.4, 68.8), (45, 17.6), (57.6, 17.4), (92.2, 45.4), (104, 45.2), (28, 73.9), (120.2, 61), (120.6, 36)): lampu(x, y)
for x in np.arange(26, 41, 1.0): obj('pagar_h', x + .5, hijau['pemula'][1] - .1, (32, 8))
for y in np.arange(hijau['pemula'][1], 40.6, 1.0): obj('pagar_v', 25.4, y + 1, None); padat(25.4 * T - 3, y * T, 6, 32)


def pagar_bambu(a, b, y, pintu=1.1, tengah=None):
    m = (a + b) / 2 if tengah is None else tengah
    for x in np.arange(a, b, 1.0):
        if abs(x + .5 - m) > pintu: obj('pagar_bambu', x + .5, y - .2, (32, 6)); blok(x, y - .7, x + 1, y + .1)


for a, b, y in ((68.4, 73.6, 46), (79.6, 85, 45.8), (57, 63, 38.2), (127, 133, 58.7), (135, 141, 58.7)): pagar_bambu(a, b, y)
for y in (6, 12, 21, 30, 38, 58, 66, 80, 92, 104, 116, 124, 137): objs.append([f'teratai{rnd.randrange(3)}', round((sungai_x(y) + rnd.choice((-1, 1)) * (sungai_w(y) - 1)) * T), round(y * T), 2])
objs.append(['klotok', round((sungai_x(70.6) + 1) * T), round(70.6 * T), 2])

# ================================================================ pusat desa: kopdes, puskesmas, pasar
S('bendera/0', -8.4, 44.6, (12, 6)); S('papan_info', 2.2, 43.6, (44, 8)); S('bangku', -.4, 44.7, (32, 7)); S('karung', -9.2, 43.9, (28, 9)); S('peti', -13.8, 44, (30, 9)); S('karung', -9.6, 44.3, (24, 8)); S('gerobak', -12.8, 44.9, (28, 8)); S('pot_besar', -6.8, 44, (30, 9)); S('rambu_parkir', 3.6, 45.6, (6, 5))
S('bangku', -20.6, 44.4, (32, 7)); S('bangku', -16, 44.4, (32, 7)); S('pot_besar', -21.4, 43.9, (30, 9)); S('tong_sampah', -14.6, 44.2, (30, 8)); S('bendera/0', -22, 44.8, (12, 6))
for i, (x, y) in enumerate(((-19, 52.7), (-16.2, 52.5), (-13.2, 52.7), (-10.2, 52.5))): S(f'tenda{i}', x, y, (54, 20), 1.1)
S('keranjang0', -17.4, 53, (14, 8)); S('keranjang2', -14.6, 53, (14, 8)); S('karung', -11.6, 53.1, (28, 9)); S('gerobak', -7.8, 52.4, (28, 8)); S('meja_payung0', -5, 52.6, (40, 10)); S('meja_payung1', -2.4, 52.8, (40, 10)); S('bak_sampah', -21.8, 57.4, (50, 14)); S('keranjang1', -11, 57.4, (14, 8)); S('peti', -20.4, 57.2, (30, 9)); S('tong_sampah', -.8, 58.6, (30, 8)); S('kucing/duduk/0', -9.9, 58)
S('peti', -33.2, 57, (30, 9)); S('karung', -31.4, 57, (28, 9)); S('tong_sampah', -34, 58.6, (30, 8)); S('hidran', -25.6, 57.2, (10, 7)); S('pot_besar', -26.4, 59.2, (30, 9)); S('rambu_parkir', -25.4, 59, (6, 5))
kotak_garis(-31.4, 57.5, -26.6, 59.1, w=2); garis(-29, 57.5, -29, 59.1, 2)
S('sumur', -76.4, 41.6, (28, 14)); S('bangku', -67, 44.7, (32, 7)); S('bangku', -73.6, 44.7, (32, 7)); S('pot_besar', -75, 44.2, (30, 9)); S('bangku', -61.6, 45.2, (32, 7)); S('petunjuk', -58.6, 49.8, (6, 5)); S('petunjuk', -26, 49.9, (6, 5)); S('petunjuk', -88.2, 50, (6, 5))
# SDN 005: lapangan, taman bermain
kotak_garis(-51.6, 39.4, -40.6, 43.8); garis(-46.1, 39.4, -46.1, 43.8); lingkar(-46.1, 41.6, 1.1); S('gawang_kiri', -51.6, 42.4, (14, 50), .4); S('gawang_kanan', -40.6, 42.4, (14, 50), .4); S('bendera/0', -46.1, 38.6, (12, 6)); S('rak_sepeda', -55.4, 43.8, (56, 10)); S('tong_sampah', -32.4, 38, (30, 8)); S('pot_besar', -38.6, 37.6, (30, 9)); S('pot_besar', -51, 37.6, (30, 9)); S('bangku', -38.9, 38.6, (32, 7)); S('bangku', -28, 43.4, (32, 7)); S('bangku', -30.6, 43.8, (32, 7))
S('ayunan', -35.6, 40.8, (62, 14), 1.2); S('perosotan', -34.8, 43.4, (52, 14), 1.2); S('jungkat', -37.4, 43.6, (54, 8), 1); S('rambu_sekolah', -49, 45.9, (6, 5)); S('rambu_sekolah', -39.4, 45.9, (6, 5))
# lapangan bola dan panggung
blok(-57, 50, -42.2, 58.6)
kotak_garis(-55.6, 50.7, -43.6, 57.9, w=2.6); garis(-49.6, 50.7, -49.6, 57.9, 2.6); lingkar(-49.6, 54.3, 1.5, w=2.6); [kotak_garis(a, 52.5, b, 56.1, w=2.6) for a, b in ((-55.6, -53.6), (-45.6, -43.6))]; S('gawang_kiri', -55.6, 55.1, (14, 50), .4); S('gawang_kanan', -43.6, 55.1, (14, 50), .4); S('bangku', -50.6, 49.9, (32, 7)); S('bangku', -47.6, 49.9, (32, 7)); S('bangku', -36, 58.6, (32, 7)); S('bangku', -39.4, 58.6, (32, 7)); S('tong_sampah', -42, 49.9, (30, 8))
for x, y in ((-93, 45.4), (-82.6, 45.4), (-75.6, 45.5), (-65.4, 45.4), (-58.8, 45.4), (-52, 46), (-36, 46), (-25.8, 45.4), (-22.2, 45.4), (-14, 45.6), (-5.6, 45.4), (-42.2, 59.2), (-33.6, 49.8), (-26, 53), (-21.9, 54), (-7, 59.4), (-15, 59.6), (-62, 58.6), (-70, 59.2), (-80, 59.2), (-88.8, 58.6), (-86, 35), (-73.4, 34.9), (-62.2, 34.2), (-15.4, 34.7), (-3.6, 34.4), (-26, 66), (-62, 72)): lampu(x, y)
# pekarangan warga
for x, y in ((-82.8, 42.4), (-74.6, 32.2), (-65.8, 34.2), (-15.2, 32.6), (-2.4, 32.4), (-82.8, 56.2), (-69.6, 56.4), (-5.4, 77.4)): S('jemuran', x, y, (60, 5))
S('kandang', -88.8, 42.2, (44, 20)); S('kandang', -10.8, 77.8, (44, 20)); S('kandang', -26.8, 83, (44, 20)); S('kandang', -87.4, 32.2, (44, 20)); S('kandang', -76, 56.2, (44, 20)); S('gerobak', -65, 44, (28, 8)); S('sumur', -8.8, 32, (28, 14)); S('drum', -88.6, 56, (13, 8)); S('ember', -9.4, 32.6); S('pisang0', -76.2, 57.4, (10, 7)); S('pisang1', -89, 33.4, (10, 7)); S('pisang0', -22, 32.4, (10, 7)); S('pisang1', -3, 34, (10, 7)); S('kucing/duduk/0', -66.4, 34.6)
pagar_bambu(-83.4, -76.8, 45.4, tengah=-80); pagar_bambu(-89, -83.4, 45.4, tengah=-86.7); pagar_bambu(-87.8, -81.4, 35.1, tengah=-85.2); pagar_bambu(-22, -15.6, 35, tengah=-19.8); pagar_bambu(-82.4, -76.2, 59.4, tengah=-78.2)
# sawah dan ladang
S('orang_sawah', -84.6, 68.4); S('orang_sawah', -52, 69); S('orang_sawah', -70.4, 87.2); S('jerami', -78.2, 74, (28, 10)); S('jerami', -61.4, 80.6, (28, 10)); S('jerami', -45, 74.4, (28, 10)); S('jerami', -26, 62, (28, 10)); S('orang_sawah', -34.6, 66); S('gerobak', -61.6, 69.2, (28, 8)); S('karung', -78.8, 71, (28, 9))
listrik([(x, 49.9) for x in (-94, -85, -76.4, -67, -57.4, -41.4, -31, -20.6, -11, -1.6, 9.6, 18.6, 29.6, 37.6, 46.4, 58, 66.4, 75, 84.6, 92)]); listrik([(-62.4, y) for y in (52, 63, 73)])

# ================================================================ SMPN 7
kotak_garis(108.6, 57.2, 115, 63.6); garis(108.6, 60.4, 115, 60.4); lingkar(111.8, 60.4, 1); S('ring_kiri', 108.4, 60.9, (12, 8)); S('ring_kanan', 115.3, 60.9, (12, 8)); S('bendera/0', 111.8, 56.4, (12, 6)); S('rak_sepeda', 105.4, 63.6, (56, 10)); S('tong_sampah', 118, 61.4, (30, 8)); S('pot_besar', 105.8, 55.6, (30, 9)); S('pot_besar', 117.6, 55.6, (30, 9)); S('bangku', 117, 62.8, (32, 7)); S('rambu_sekolah', 116.6, 65.4, (6, 5)); S('rambu_sekolah', 106.6, 65.4, (6, 5)); [lampu(x, y) for x, y in ((104.4, 64.2), (118.8, 64.2), (121, 67.4))]

# ================================================================ kota
def jalan_kota(y, x0, x1, simpang, utara=True, langkah=8.4, geser=0.):
    """Lampu, pohon, dan pot di trotoar. Jauh dari pintu dan persimpangan."""
    x = x0 + geser; i = 0
    while x < x1:
        yy = y - 2.05 if utara else y + 2.5
        if min(abs(x - s) for s in simpang) > 3.6 and all(abs(x * T - b['pintu'][0]) > 44 for b in bld if abs(b['y'] - yy * T) < 130):
            if i % 2 == 0: lampu(x, yy)
            elif utara: S('pot_besar', x, yy, (30, 9), .5)
            else: S(('pohon_pinang0', 'pot_besar', 'pohon_kelapa0', 'pohon_pinang0')[i // 2 % 4], x, yy, (12, 8), .5)
        x += langkah / 2; i += 1


SX = (184, 212, 240, 264)
for y, x0 in ((29, 162), (47, 164), (61, 176), (75.6, 188), (89, 162)): jalan_kota(y, x0, 263, SX); jalan_kota(y, x0, 263, SX, False, geser=2.1)
for x in SX:
    for y in (29, 47, 61, 75.6, 89):
        if x < 264: zebra(x + 3.4, y, n=6)
        zebra(x - 3.4, y, n=6) if x > 184 or y in (29, 47, 61, 89) else None
        if y in (47, 61): zebra(x, y + 3.4, 'h', n=6); zebra(x, y - 3.4, 'h', n=6)
    for y in (47, 61):
        if x < 264: S('lampu_merah/0', x - 2.3, y - 2.3, (9, 6), .4); S('lampu_merah/1', x + 2.3, y + 2.6, (9, 6), .4)
listrik([(x, 49.6) for x in (164, 172, 180.6, 188, 196.6, 205, 215.4, 224, 232.6, 244, 252.6, 260.6)]); listrik([(x, 63.6) for x in (188.4, 197, 205.6, 216, 225, 234, 244.4, 253, 260.4)]); listrik([(120, y) for y in (6, 13.6, 21.4, 28, 40, 51.6, 60, 70, 79.6, 92, 102)])
S('hidran', 187.8, 44.6, (10, 7)); S('hidran', 209, 44.4, (10, 7)); S('hidran', 243, 44.4, (10, 7)); S('hidran', 187.6, 58.8, (10, 7)); S('hidran', 215, 73.4, (10, 7)); S('hidran', 165, 58.6, (10, 7))
for x, y in ((195.6, 44.2), (225.8, 44.2), (238, 45), (170.6, 44.9), (175, 44.9), (228.4, 58.8), (243.2, 58.8), (201, 58.8)): S('bangku', x, y, (32, 7))
for x, y in ((190.6, 58.7), (208.8, 58.6), (248.8, 44.3), (229, 44.2), (182.6, 58.6), (170, 75.2), (196, 73.6), (235, 58.8)): S('tong_sampah', x, y, (30, 8))
S('bak_sampah', 260.4, 58.6, (50, 14)); S('bak_sampah', 208.4, 73.4, (50, 14)); S('bak_sampah', 181, 85.4, (50, 14)); S('gerobak', 253, 58.6, (28, 8))
for x, y, k in ((194.6, 58.8, 0), (203.2, 58.9, 1), (227, 58.6, 0), (234.2, 58.5, 1)): S(f'meja_payung{k}', x, y, (40, 10), .6)
S('bendera/0', 187.2, 43.2, (12, 6)); S('bendera/0', 207.8, 43.2, (12, 6)); S('bendera/0', 261, 58.6, (12, 6)); S('papan_info', 196.4, 42.8, (44, 8)); S('kerucut', 199.4, 44.8); S('kerucut', 206.4, 44.8); S('rambu_parkir', 226, 45, (6, 5)); S('rambu_parkir', 243.4, 43.2, (6, 5)); S('rambu_stop', 187, 45.2, (6, 5)); S('rambu_parkir', 163.8, 76, (6, 5))
S('reklame0', 128.6, 51.6, (70, 9), 1.8); S('reklame1', 165.4, 51.8, (70, 9), 1.8); S('reklame2', 179.4, 51.8, (70, 9), 1.8); S('reklame1', 118.6, 104, (70, 9), 1.8)
# parkir rumah sakit, pasar modern, polisi, terminal
for x in np.arange(223.6, 229.2, 1.8): garis(x, 43.2, x, 45, 2)
for x in np.arange(244.4, 262, 1.8): garis(x, 43, x, 44.8, 2)
for x in np.arange(194.4, 199.4, 1.8): garis(x, 42.8, x, 44.4, 2)
for x in np.arange(165.6, 181, 3.6): garis(x, 77.4, x, 80.6, 2.4); garis(x, 83, x, 86, 2.4)
for x, y in ((164.4, 71), (181, 71), (172.6, 82), (181.2, 80)): lampu(x, y)
S('bangku', 168, 74, (32, 7)); S('bangku', 177, 74, (32, 7)); S('peti', 181, 72.6, (30, 9)); S('papan_info', 165.6, 72.4, (44, 8)); S('karung', 179.6, 72.8, (28, 9))
# taman kota
S('air_mancur', 223.4, 53.4, (62, 34), 1.4); [S('bangku', x, y, (32, 7)) for x, y in ((216, 52.6), (222.8, 57.8), (216.4, 57.9), (225, 56.4))]; S('ayunan', 215.8, 55, (62, 14), 1.2); S('perosotan', 224.6, 58.8, (52, 14), 1.2); S('pot_besar', 217.4, 50.2, (30, 9)); S('pot_besar', 221.4, 50.2, (30, 9)); [lampu(x, y) for x, y in ((214.8, 50.2), (225.8, 50.4), (219.6, 58.8))]; S('tong_sampah', 221, 59, (30, 8))
# SMAN 10
kotak_garis(193.4, 19.2, 202.6, 24.8); garis(198, 19.2, 198, 24.8); lingkar(198, 22, 1.1); S('ring_kiri', 193.2, 22.5, (12, 8)); S('ring_kanan', 202.9, 22.5, (12, 8)); S('bendera/0', 198, 18.2, (12, 6)); S('rak_sepeda', 189, 25, (56, 10)); S('tong_sampah', 208, 21.8, (30, 8)); S('pot_besar', 194.4, 17.8, (30, 9)); S('pot_besar', 201.8, 17.8, (30, 9)); S('bangku', 206.2, 24.6, (32, 7)); S('bangku', 191.6, 18.6, (32, 7)); S('rambu_sekolah', 203, 27.2, (6, 5)); S('rambu_sekolah', 192.8, 27.2, (6, 5))
# rumah kota
for x, y in ((223, 24.6), (249, 24.4), (221, 71.4), (228, 71.6), (249.2, 71.4), (256, 71.4), (193.4, 84.8), (221.6, 85), (236, 84.6)): S('jemuran', x, y, (60, 5))
for x, y in ((230.4, 25.4), (242.8, 25.2), (204, 72.6), (214.8, 72.4), (243, 72.4), (200.2, 86), (214.6, 86.2), (254.2, 86)): S('pot_besar', x, y, (30, 9))
S('tumpuk_tbs', 243.4, 86, (40, 10)); S('karung', 252, 86.2, (28, 9)); S('peti', 244.6, 86.4, (30, 9))
# kebun sayur kota di selatan jalan
for x in np.arange(188, 208, 5.4): KEBUNAN.append((x, 92.6, x + 4.6, 99.6, (RUMPUT,))); blok(x, 92.6, x + 4.6, 99.6); [S('bibit_rak', x + 2.3, y, (52, 12), .4) for y in (94.6, 97.4)]
# Griya Etam: tiga rumah yang dibangun selama permainan berjalan. Gambarnya diganti dunia menurut tahapnya
BEDENG = [('rumah%d' % i, x, y) for i, (x, y) in enumerate(((10.9, 42.7), (12.6, 42.7), (10.9, 43.7), (12.6, 43.7)))] + [('sd%d' % i, -33 + i * 1.75, 44.75) for i in range(4)]
for _, x, y in BEDENG: padat(x * T - 22, y * T - 8, 44, 14)
PROYEK = [(191.2, 103.6, 'rumah_h'), (198.4, 103.6, 'rumah_g'), (205.6, 103.6, 'rumah_f')]; HALAMAN_.append((187.8, 100.2, 211.4, 106.7)); blok(187.6, 100, 211.6, 107)
for x, y, _ in PROYEK: padat(x * T - 68, y * T - 40, 136, 40)
S('papan_griya', 188.6, 106.2, (62, 7)); S('bata', 209.4, 102.4, (44, 14)); S('bata1', 209.8, 103.8, (44, 14)); S('semen', 209.2, 106.1, (52, 14)); S('molen', 194.8, 105.9, (34, 12)); S('gerobak', 202.2, 106.3, (28, 8)); S('kerucut', 187.4, 104.2); S('kerucut', 187.4, 102.6); objs.append(['pasir', round(207.4 * T), round(105.6 * T), 1]); lampu(201.8, 103.8)
# alun-alun kota
S('bianglala/0', 221.4, 97.8, (90, 26), 2.2); lingkar(231.4, 98, 2.6); [S(f'tenda{i}', x, 93.9, (54, 20), 1.1) for i, x in enumerate((227.6, 230.4, 233.2, 236))]; [S('bangku', x, y, (32, 7)) for x, y in ((217, 101), (226.6, 101.2), (236, 101.2), (227, 97.6))]; [S(f'umbul{i % 3}', x, y, (6, 5), .5) for i, (x, y) in enumerate(((215.6, 93), (225.8, 93), (237.4, 93), (215.6, 101.6), (237.4, 101.6)))]; [lampu(x, y) for x, y in ((216, 96.6), (226, 95), (237, 97.4), (231.4, 101.6))]; S('pot_besar', 229, 99.8, (30, 9)); S('pot_besar', 234, 96.4, (30, 9)); S('tong_sampah', 224.6, 101.4, (30, 8))

# ================================================================ perkebunan besar
S('papan_info', -56.4, 100.6, (44, 8)); S('tumpuk_tbs_besar', -46, 102.6, (70, 12)); S('tumpuk_tbs', -38, 102.8, (40, 10)); S('karung', -48, 101, (28, 9)); S('drum', -23.6, 106, (13, 8)); S('drum_merah', -23, 106.4, (13, 8)); S('kerucut', -35.8, 101); S('jemuran', -39, 106, (60, 5)); S('bendera/0', -55.6, 102.2, (12, 6))
for x, y in ((-60.6, 118), (-22.4, 112), (-22.2, 134), (-60.2, 146), (-40, 122.4), (12, 130), (186.4, 124), (225, 124), (229.6, 146), (182, 146), (-76, 122.6), (-2, 122.6), (206, 136), (250, 136)): S('tph', x, y, (44, 8))
for x, y in ((-60.8, 104), (-22.6, 146), (186, 128), (229.4, 128), (-90, 122.8)): S('tumpuk_tbs', x, y, (40, 10))
for x, y in ((-54, 101.8), (-36.6, 104.8), (-24.6, 100), (-46.8, 107.2), (-57, 93.8), (187.6, 113.8), (197, 114.2), (207, 114.4), (216, 114.2), (225.4, 113.6), (182.4, 116.4)): lampu(x, y)
S('papan_info', 197.4, 113.4, (44, 8)); S('tumpuk_tbs_besar', 214.8, 113.2, (70, 12)); S('karung', 207.8, 113.2, (28, 9)); S('drum', 224.6, 112.8, (13, 8)); S('bendera/0', 205, 113, (12, 6)); S('pot_besar', 188.4, 113.2, (30, 9)); S('pot_besar', 194.4, 113.2, (30, 9)); S('petunjuk', 181.6, 102.8, (6, 5)); S('petunjuk', -61, 90.6, (6, 5)); S('petunjuk', -18, 90.8, (6, 5))
pagar('kawat', 187, 107.4, 226, 107.4)

# ================================================================ tambang
pagar('kawat', 126, 110.6, 172, 110.6); pagar('kawat', 172, 110.6, 172, 117); S('batubara1', 158.6, 115.4, (66, 20), 1.4); S('batubara1', 163.4, 114.8, (66, 20), 1.4); S('batubara0', 160.6, 117, (36, 14), 1); S('batubara1', 167.8, 115.2, (66, 20), 1.4); S('batubara0', 144.6, 116.2, (36, 14), 1)
S('ekskavator', 142, 142.8, (56, 20), 2); S('ekskavator', 157.6, 141.6, (56, 20), 2); S('ekskavator', 150, 147, (56, 20), 2) if False else None; S('ekskavator', 164.6, 118.4, (56, 20), 2) if False else None; S('batubara0', 146, 143.6, (36, 14), 1); S('batubara0', 161.6, 143, (36, 14), 1); S('batubara1', 138.6, 146, (66, 20), 1.4); S('batubara0', 154, 146.4, (36, 14), 1)
for x, y in ((127.4, 117.6), (133.4, 116.8), (140.6, 116.4), (156, 117.2), (170.6, 117.8), (131.6, 128), (171.6, 138), (136, 149.6), (163, 149)): lampu(x, y)
S('drum', 136, 115.4, (13, 8)); S('drum_merah', 135.4, 115.8, (13, 8)); S('drum_merah', 141.4, 115, (13, 8)); S('papan_info', 127.6, 115.6, (44, 8)); S('barikade', 132.4, 121.4, (40, 8)); S('barikade', 168.4, 122.4, (40, 8)); S('barikade', 147, 149.8, (40, 8)); S('barikade', 152.6, 149.8, (40, 8)); [S('kerucut', x, y) for x, y in ((128.6, 119.8), (172, 127), (171.2, 140), (130.4, 138))]
for x, y in ((136, 128), (165.6, 126), (134.4, 141), (166, 145), (143, 125.6), (160, 147.6), (138.6, 133.4)): S('batu3', x, y, (22, 9)); S('batu0', x + 1.4, y + .6)
# bibit penghijauan bekas tambang
[S('bibit_rak', x, 153.8, (52, 12), .6) for x in (134.6, 137.4)]

# ================================================================ konservasi dan bekas pembalakan
S('papan_hutan', 64.6, 121.8, (56, 6), 1.2); S('papan_hutan', 16.6, 123, (56, 6), 1.2); S('bibit_rak', 64.4, 125.4, (52, 12)); S('bibit_rak', 64.4, 127, (52, 12)); S('bibit_rak', 56, 125.6, (52, 12)); S('bangku', 58, 127.6, (32, 7)); S('petunjuk', 54, 130.2, (6, 5)); S('petunjuk', 70.6, 130.6, (6, 5)); lampu(62.6, 127.4); lampu(56.4, 127.8)
for x, y in ((32.4, 133.8), (34.6, 134.6), (36.6, 133.4), (38.8, 134.8), (40.4, 133.4), (33.2, 136.6), (39.8, 137), (32, 138.8), (35, 138.6), (38, 139.2), (41, 139), (30.8, 135.6)): S(f'tunggul{rnd.randrange(2)}', x, y, (20, 9), .7)
S('gelondongan', 34.8, 136.4, (72, 22), 1.4); S('gelondongan', 38.2, 137.6, (72, 22), 1.4)

# ================================================================ kampung nelayan
for n, x, y, s in (('jaring', 108.4, 139.6, (56, 7)), ('jaring', 113.6, 139.4, (56, 7)), ('jaring', 116, 145.6, (56, 7)), ('rak_ikan', 111.6, 137.4, (58, 18)), ('rak_ikan', 118.6, 136.4, (58, 18)), ('rak_ikan', 113.2, 145.6, (58, 18)), ('peti', 109, 134, (30, 9)), ('peti', 117, 133.8, (30, 9)), ('drum', 117.8, 134.2, (13, 8)), ('keranjang0', 110, 134.4, (14, 8)), ('keranjang2', 116.2, 134.5, (14, 8)), ('jemuran', 105.8, 138, (60, 5)), ('bangku', 112.2, 135.4, (32, 7)), ('petunjuk', 118.4, 132.4, (6, 5))): S(n, x, y, s)
for x, y in ((107.4, 134.6), (118.4, 134.8), (110.4, 142.4), (117.6, 140.4), (121.4, 142.6)): lampu(x, y)
for x, y in ((kanan(142.4) - 2.6, 142.4), (kanan(147.4) - 4, 147.4), (kiri(133.6) + 2, 133.6)): objs.append(['klotok', round(x * T), round(y * T), 2])

# ================================================================ kawasan timur
for y in (47, 61):
    zebra(284 + 3.4, y, n=6); zebra(284 - 3.4, y, n=6); zebra(284, y + 3.4, 'h', n=6); zebra(284, y - 3.4, 'h', n=6)
for x, y in ((267.4, 45), (274.2, 45.2), (282, 45), (287.2, 45.2), (295, 45), (301.4, 45.4), (282, 59), (287, 59.4), (296.8, 59.4), (282, 31.4), (293, 31.6), (270, 31.6), (287, 26.4), (280.6, 26.4), (301.4, 26), (269, 26.2), (287, 17.6), (299, 17.8), (281, 77.6), (287, 77.6), (305.2, 55), (305.2, 62.6), (305.2, 69), (287, 73.8), (299, 73.8), (281, 91), (287.4, 91), (268.4, 90), (299.6, 99.4), (282, 63.8), (274, 74), (275, 116.6)): lampu(x, y)
listrik([(x, 49.8) for x in (268.6, 276.6, 288, 296)]); listrik([(281.6, y) for y in (6, 13, 20, 33.4)])
# Bukit Kencana: taman, kolam, gardu pandang
S('air_mancur', 275, 12.4, (62, 34), 1.4); [S('bangku', x, y, (32, 7)) for x, y in ((271, 13.4), (279, 13.4), (275, 15.6))]; [S('pot_besar', x, y, (30, 9)) for x, y in ((270, 11), (280, 11), (267.6, 23), (300.6, 23.4), (288.6, 23.4), (300.6, 14.6), (289, 14.6))]; S('payung0', 300.4, 20.2, (30, 9)); S('payung2', 300.2, 22.6, (30, 9))
# pantai: payung, kursi, perahu bebek, jaring
[S(f'payung{i % 3}', x, y, (30, 9), .9) for i, (x, y) in enumerate(((306.6, 53.6), (307.6, 56), (306.4, 58.2), (307.4, 63.2), (306.4, 69.2), (307.4, 71.6)))]; S('meja_payung0', 288.2, 59, (40, 10), .6); S('meja_payung1', 293, 59, (40, 10), .6); S('meja_payung0', 297.4, 59, (40, 10), .6); [S('bangku', x, y, (32, 7)) for x, y in ((302.6, 55), (302.6, 64), (302.6, 70), (288, 71.6), (296.6, 71.6))]
[S('tong_sampah', x, y, (30, 8)) for x, y in ((302.8, 57), (302.8, 66.4), (300.6, 58.8), (279.6, 44.8))]; [objs.append([n, round(x * T), round(y * T), 2]) for n, x, y in (('perahu_bebek0', 312.6, 57), ('perahu_bebek1', 313.4, 59.4), ('perahu_bebek0', 312.8, 70.4), ('klotok', 315.4, 63))]; S('rambu_parkir', 287, 65, (6, 5)); S('papan_info', 301.6, 53, (44, 8)); S('jaring', 306.4, 73.6, (56, 7)); S('reklame2', 296.6, 51.6, (70, 9), 1.8); S('reklame0', 272.6, 51.6, (70, 9), 1.8)
[S(f'umbul{i % 3}', x, 74.2, (6, 5), .5) for i, x in enumerate((287.4, 291.4, 295.4, 299.4))]; [garis(x, 63.6, x, 65.4, 2) for x in np.arange(296, 302, 1.8)]
# ladang minyak: pompa angguk digerakkan dunia, pipa mengalir ke tangki di seberang jalan
POMPA = [(271.6, 88.4), (277.4, 93.6), (271.8, 98), (279, 100.4), (291, 97.2)]
[S('pompa/0', x, y, (70, 14), 1.6) for x, y in POMPA]; S('tangki0', 297.2, 93.4, (60, 26), 1.6); S('tangki0', 297.2, 100.6, (60, 26), 1.6); S('tangki1', 292.4, 101, (40, 20), 1.2); S('suar', 289, 80.6, (16, 9), 1); [S('pipa_h', x + .5, 95.4) for x in range(287, 295)]; [S('drum', x, y, (13, 8)) for x, y in ((280.4, 82.4), (279.8, 82.9), (300, 85))]; S('drum_merah', 299.4, 84.6, (13, 8)); S('kerucut', 281.8, 84); S('kerucut', 281.8, 91); S('papan_info', 279.6, 84, (44, 8)); S('bendera/0', 269.4, 84.6, (12, 6)); S('peti', 299.4, 86.8, (30, 9))
# hutan bakau: papan petunjuk, bangku, bibit
S('papan_hutan', 281.4, 119.6, (56, 6), 1.2); S('petunjuk', 290.4, 126, (6, 5)); S('petunjuk', 285.4, 134, (6, 5)); S('bibit_rak', 275.6, 118.8, (52, 12)); S('bangku', 281.6, 116.4, (32, 7)); S('bangku', 296.6, 126.6, (32, 7)); S('bangku', 280, 141.8, (32, 7))
# pekarangan kandang di utara rumah pemain
for x in np.arange(10, 21, 1.0):
    if not 14.4 < x + .5 < 16.6: obj('pagar_h', x + .5, 39.2, (32, 8))
for x in (10, 21):
    for y in np.arange(33.4, 39.2, 1.0): obj('pagar_v', x, y + 1, None); padat(x * T - 3, y * T, 6, 32)
S('palung', 11.8, 37.4, (30, 8)); S('palung_air', 19.4, 37.4, (30, 8)); S('jerami', 19.6, 35, (28, 10))

# ================================================================ pohon tetap
POHON = [(302.4, 49.4, 'pohon_kelapa0'), (305, 50, 'pohon_kelapa1'), (305.2, 60.4, 'pohon_kelapa0'), (307.2, 66.6, 'pohon_kelapa1'), (305.4, 72, 'pohon_kelapa0'), (287, 50.4, 'pohon_pinang0'), (300, 50.2, 'pohon_kelapa1'), (280.6, 36.4, 'pohon_hutan1'), (299.6, 38.4, 'pohon_mangga0'), (302.6, 41.4, 'pohon_kelapa0'), (286.6, 20, 'pohon_pinang0'), (286.8, 12, 'pohon_kelapa1'), (281.6, 19, 'pohon_pinang0'), (268, 14, 'pohon_hutan1'), (281, 14.2, 'pohon_rambutan0'), (287.4, 69.6, 'pohon_kelapa0'), (298.6, 68, 'pohon_kelapa1'),
         (8.6, 37.4, 'pohon_mangga0'), (23.4, 38.4, 'pohon_rambutan0'), (7.4, 41.6, 'pohon_kelapa0'), (40.4, 43.2, 'pohon_mangga1'), (53.2, 41.4, 'pohon_kelapa1'), (67.6, 40.4, 'pohon_rambutan1'), (76.6, 41, 'pohon_jengkol0'), (87, 39.4, 'pohon_kelapa0'), (59.6, 50.6, 'pohon_hutan1'), (30.4, 53, 'pohon_mangga0'), (50, 53.4, 'pohon_pinang0'), (54.4, 53.6, 'pohon_pinang0'), (63, 52.6, 'pohon_rambutan0'), (79.4, 33, 'pohon_mangga1'), (56, 33.4, 'pohon_kelapa1'), (141.4, 41, 'pohon_hutan2'), (126.6, 42.4, 'pohon_pinang0'), (142.6, 52.4, 'pohon_mangga0'), (134, 53, 'pohon_kelapa0'), (158.4, 54, 'pohon_rambutan1'), (133.4, 63.6, 'pohon_jengkol1'), (160.6, 63.8, 'pohon_mangga1'),
         (-56.4, 37.4, 'pohon_jengkol0'), (-39.4, 41.2, 'pohon_mangga1') if False else (-27.6, 38.6, 'pohon_mangga1'), (-23.2, 41.4, 'pohon_kelapa1') if False else (-8.6, 41.6, 'pohon_pinang0'), (-14.2, 40.6, 'pohon_kelapa0'), (-75.6, 39.6, 'pohon_kelapa0'), (-64.8, 40.4, 'pohon_kelapa1'), (-90.4, 39.6, 'pohon_mangga0') if False else (-83, 39.8, 'pohon_mangga0'), (-58.2, 51.6, 'pohon_jengkol1'), (-41.6, 52.8, 'pohon_hutan1'), (-33.6, 52.4, 'pohon_mangga0'), (-22, 51, 'pohon_kelapa0'), (-7.4, 55, 'pohon_mangga1') if False else (-.6, 54.6, 'pohon_rambutan0'), (-89, 53.4, 'pohon_rambutan1'), (-63.4, 55.4, 'pohon_pinang0'), (-73, 30.6, 'pohon_rambutan0'), (-9, 30, 'pohon_mangga0'), (-15.4, 30.4, 'pohon_kelapa1'),
         (104.8, 57.6, 'pohon_mangga0'), (118.6, 57.2, 'pohon_kelapa0'), (188, 17.4, 'pohon_mangga1'), (208.2, 18, 'pohon_jengkol0'), (214.8, 53.4, 'pohon_hutan1'), (217.4, 53.8, 'pohon_rambutan0'), (221.6, 53, 'pohon_pinang0'), (225.6, 54.8, 'pohon_hutan2'), (214.6, 58.6, 'pohon_mangga0'), (222.6, 24, 'pohon_kelapa1'), (241.4, 23.6, 'pohon_mangga0') if False else (248.8, 22.8, 'pohon_mangga0'), (199.6, 82.6, 'pohon_rambutan1'), (229, 82.8, 'pohon_kelapa0'), (196, 110.4, 'pohon_kelapa1'), (186.8, 111.6, 'pohon_kelapa0'), (-56, 98, 'pohon_kelapa1'), (-47, 98.6, 'pohon_mangga0'), (107, 131.6, 'pohon_kelapa0'), (120.8, 132, 'pohon_kelapa1'), (112.2, 144.2, 'pohon_kelapa0'), (121.8, 145, 'pohon_kelapa1'), (171, 42.4, 'pohon_hutan3') if False else (167.8, 41.8, 'pohon_hutan3')]

# ================================================================ barang hutan, sampah, sempadan. Urutan lama jangan diubah: simpanan menyebut nomornya.
hutan = [[round(x * T), round(y * T)] for x, y in ((44.4, 6.4), (50, 9), (38, 9.2), (29, 6), (12.8, 8.2), (10.6, 20.8), (18, 19.4), (30, 19.4), (39.4, 20.4), (64, 12.4), (70, 6.2), (80.6, 11.6), (76, 15.6), (57.6, 21), (-24.4, 20), (-46, 19.4), (-72, 21.4), (-33, 9), (45, 128), (74, 136), (50, 146), (80, 133), (75.4, 146))]
sampah = []; sempadan = []
for y in (32, 39, 44, 58, 63, 77, 81, 85, 89, 96): sampah.append([round((kiri(y) - 1.6) * T), round(y * T + 8)])
for y in (30, 34, 37, 41, 55.6, 60, 65, 75, 79, 83, 87, 91): sempadan.append([round((kiri(y) - 2.4) * T), round(y * T - 4)])
for q in hutan: blok(q[0] / T - 1.1, q[1] / T - 1.1, q[0] / T + 1.1, q[1] / T + 1.1)
for q in sampah + sempadan: blok(q[0] / T - .6, q[1] / T - .6, q[0] / T + .6, q[1] / T + .6)
for x, y in ((123.4, 2), (-94.6, 46.4), (-94.6, 48.2), (-94.6, 92.4), (-93, 124.1), (-93, 154.4), (283.2, 2), (285.2, 2), (267, 134.4), (267, 154)): obj('palang', x, y)
WIL = [('Pantai Etam', 301, 45, 320, 78), ('Mercusuar Teluk Sotek', 302, 34, 320, 45), ('Bukit Kencana', 266, 8, 320, 31), ('Panggung Pantai', 285, 62, 301, 76), ('Kawasan Bisnis Timur', 266, 31, 303, 62), ('Permukiman Timur', 266, 62, 285, 77), ('Ladang Minyak Bayu', 266, 77, 303, 104), ('Hutan Bakau', 272, 104, 320, 160), ('Teluk Sotek', 301, 77, 320, 160),
       ('SDN 005 Penajam', -57.6, 35, -26.4, 46), ('SMPN 7 Penajam', 103.6, 52, 119.6, 65.4), ('SMAN 10 Penajam', 186.6, 15, 209.6, 27.6), ('Lapangan Desa', -57.6, 49, -34, 59.4), ('Pasar Desa Sotek', -22.6, 49.4, 0, 59.6), ('Taman Kota', 214, 48.8, 226.4, 59.4), ('Alun-alun Etam', 214, 92, 239, 103), ('Terminal Etam', 163, 63.8, 182, 87.4),
       ('Kampung Nelayan', 104, 126, 123, 160), ('Hutan Konservasi', 27, 112.6, 90, 160), ('Tambang Etam Mineral', 123, 109, 180, 160), ('Kebun Riski', -96, 91, 1, 160), ('Kebun Bian', 180, 103, 272, 160), ('Pusat Kota Etam', 160, 34, 272, 103), ('Kota Utara', 160, 12, 272, 34), ('Desa Sotek Barat', -96, 27, 9, 61.6), ('Persawahan Sotek', -96, 61.6, -4, 91), ('Bukit Sotek', -96, 0, 0, 27),
       ('Hutan Lindung', 0, 0, 89, 27), ('Kebun Pemula', 24, 27, 41.6, 46), ('Pekarangan Usaha', 2, 38, 28, 63), ('Desa Sotek', 28, 28, 92, 64), ('Perkebunan Rakyat', 0, 64, 92, 93), ('Sungai Sotek', 91.5, 0, 103.5, 160), ('Pabrik', 124, 8, 176, 34), ('Kota Kabupaten', 103, 34, 176, 62), ('Permukiman Pekerja', 125, 61.9, 176, 70), ('Pelabuhan', 103, 62, 122, 80), ('Lahan Timur', 122, 70, 160, 108), ('Kebun Inti', 0, 92, 176, 112), ('Bukit Utara', 100, 0, 320, 12), ('Pedalaman Sotek', -96, 0, 320, 160)]
