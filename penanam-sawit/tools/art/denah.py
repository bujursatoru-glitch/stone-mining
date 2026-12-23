"""Denah Desa Sotek dan sekitarnya (fiksi), Kalimantan Timur. python3 denah.py <game/art> <map.json> [pratinjau.png]

Satuan rancangan: petak 32 px. Keluaran: map.json, potongan tanah art/bumi/<x>_<y>.png, art/peta.png.
"""
import json, math, os, random, sys
from bumi import *
from PIL import Image

T, WT, HT = 32, 176, 112
W, H = WT * T, HT * T
AT = json.load(open(sys.argv[1] + '/atlas.json')); REC, INFO = AT['rec'], AT['bangunan']
rnd = random.Random(20); B = Bumi(W, H)
objs, solids, bld, petak, lots, lamps, tempat = [], [], [], [], [], [], {}
sibuk = np.zeros((HT * 2, WT * 2), bool)          # sel 16 px yang tidak boleh diisi hiasan
pohon_bayang = []


def blok(x0, y0, x1, y1): sibuk[max(0, int(math.floor(y0 * 2))):int(math.ceil(y1 * 2)), max(0, int(math.floor(x0 * 2))):int(math.ceil(x1 * 2))] = True
def padat(x, y, w, h): solids.append([round(x), round(y), round(w), round(h)])


def obj(nama, x, y, sol=None, lapis=0, bersih=None):
    """sol = (lebar, tinggi) kotak padat dalam pixel, berpusat di kaki benda."""
    objs.append([nama, round(x * T), round(y * T), lapis])
    if sol: padat(x * T - sol[0] / 2, y * T - sol[1], *sol)
    if bersih: blok(x - bersih, y - bersih, x + bersih, y + bersih * .6)


# ---------------------------------------------------------------- air
def sungai_x(y): return 97 + 4.2 * math.sin(y * .052 + .5) + 1.5 * math.sin(y * .16)
def sungai_w(y): return 4.1 + .5 * math.sin(y * .21) + .6 * math.sin(y * .083 + 2)


KALI = [(-1, 64), (12, 65.6), (26, 64), (38, 66), (50, 67.2), (64, 65.6), (78, 68), (88, 70), (98, 71)]
ds = np.full((H, W), 1e4, np.float32); buang = np.zeros_like(ds); s_ = np.zeros_like(ds)
for y in range(H):
    c, w = sungai_x(y / T) * T, sungai_w(y / T) * T; x = np.arange(W, dtype=np.float32); ds[y] = np.abs(x - c) - w
dk = np.full((H, W), 1e4, np.float32); jejak(dk, buang, s_, rapat(KALI), 90); D = np.minimum(ds, dk - 34 - 8 * np.sin(s_ / 170)) + B.gel * .55; B.sungai = D; air = D < 0

# ---------------------------------------------------------------- hutan, pasir
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); tx, ty = xx / T, yy / T; g = B.gel / 7
B.K[(ty + g < 25 + 1.6 * np.sin(tx * .33) + 1.8 * np.sin(tx * .11 + 1)) & (tx + g < 89)] = HUTAN; B.K[(ty + g < 7.5 + 1.4 * np.sin(tx * .3)) & (tx + g > 101)] = HUTAN; B.K[(tx + g > 160 + 2 * np.sin(ty * .3)) & (ty < 40)] = HUTAN; B.K[(ty + g > 108.5) & (tx > 104)] = HUTAN
pasir = (D < 26 + 30 * (B.n200 - .35)) & (B.n200 > .45); B.K[pasir] = PASIR

# ---------------------------------------------------------------- petak kebun: tanam mata lima, 112 x 100 px
DX, DY = 112, 100
PETAK = [('pemula', 'Kebun Pemula', 27.4, 33.0, 4, 3, (25.2, 43.6)), ('barat', 'Lahan Barat', 7.4, 77.2, 6, 4, (28.6, 74.0)), ('selatan', 'Lahan Selatan', 43.6, 77.2, 6, 4, (42.2, 74.0)), ('tua', 'Kebun Tua', 71.6, 77.2, 4, 4, (70.2, 74.0)), ('timur', 'Lahan Timur', 130.6, 80.2, 7, 6, (128.6, 78.6))]
titik = []; pel = []; hijau = {}
for id_, nm, x0, y0, nx, ny, sg in PETAK:
    tk = [[round(x0 * T + (c + .5 * (r % 2)) * DX), round(y0 * T + r * DY)] for r in range(ny) for c in range(nx)]; titik += tk; pel.append((x0 * T, y0 * T, nx, ny, DX, DY)); r_ = (x0 - 1.7, y0 - 1.9, x0 + (nx - .5) * 3.5 + 1.7, y0 + (ny - 1) * DY / T + 1.5); hijau[id_] = r_
    B.bidang(*r_, KEBUN, 40); blok(*r_); petak.append(dict(id=id_, nama=nm, rect=[round(v * T) for v in (r_[0], r_[1], r_[2] - r_[0], r_[3] - r_[1])], papan=[round(sg[0] * T), round(sg[1] * T)], titik=tk)); padat(sg[0] * T - 15, sg[1] * T - 6, 30, 7); blok(sg[0] - 1.2, sg[1] - 1, sg[0] + 1.2, sg[1] + 1)
# kebun inti perusahaan: pokok hiasan dalam skala besar
inti = []
for x0, y0, nx, ny in ((6.4, 95.4, 17, 5), (69.8, 95.4, 6, 5), (161.4, 78.4, 4, 9), (106.4, 88.2, 4, 7)):
    for r in range(ny):
        for c in range(nx):
            x, y = x0 + (c + .5 * (r % 2)) * 3.5, y0 + r * DY / T
            if D[min(H - 1, int(y * T)), min(W - 1, int(x * T))] < 60 or x > WT - 1.5: continue
            inti.append((x, y)); titik.append([x * T, y * T])
    pel.append((x0 * T, y0 * T, nx, ny, DX, DY)); B.bidang(x0 - 1.8, y0 - 1.8, x0 + (nx - .5) * 3.5 + 1.8, y0 + (ny - 1) * DY / T + 1.6, KEBUN, 40, hanya=(RUMPUT, HUTAN, PASIR)); blok(x0 - 1.4, y0 - 1.6, x0 + (nx - .5) * 3.5 + 1.4, y0 + (ny - 1) * DY / T + 1)

# ---------------------------------------------------------------- jalan
JL = {
    'utama': ('desa', 45, [[(9, 47.6), (18, 47.2), (30, 46.6), (44, 48), (58, 47.2), (72, 46.6), (84, 47.6), (94, 47.6), (104, 47.6), (113, 47.2), (122, 47)]]),
    'kebun': ('kebun', 38, [[(26.2, 46.8), (24.8, 53), (25.4, 60), (26, 66), (28.6, 72.6)], [(4, 73), (16, 72.8), (28.6, 72.6), (40, 73), (56, 72.6), (70, 72.8), (86, 73.4)], [(50.8, 47.6), (51.4, 56), (50, 64), (50.6, 72.8)], [(78.8, 46.8), (79.6, 56), (78.4, 66), (78.6, 73)], [(38.4, 73), (38, 82), (38.6, 91.8)], [(3.6, 92.2), (20, 92.4), (38.6, 91.8), (54, 92.4), (70, 92.2), (88, 92.4)], [(69.4, 72.8), (68.6, 82), (69, 92.2)], [(123, 77), (134, 76.4), (146, 76.8), (158.6, 76.6)], [(158, 76.8), (158.6, 90), (158, 106)], [(123, 105.8), (140, 106.2), (158, 105.8)], [(123, 88), (119.4, 88), (104.8, 87)]]),
    'hutan': ('lumpur', 34, [[(52.6, 47.4), (53.6, 38), (51, 30), (52.4, 21), (53.4, 17.6)]]),
    'lorong': ('setapak', 25, [[(30, 56.8), (40, 57), (51.4, 56.4), (64, 57.2), (79.6, 56.6), (88, 57)], [(53.4, 36.6), (64, 36.2), (76, 36.6), (88, 36.2)], [(123, 57.4), (136, 57), (156, 57.6)], [(6, 55), (14, 55.2), (24.8, 55)], [(6, 61), (14, 61.2), (25.2, 60.6)], [(24.8, 44), (24.6, 47)], [(122.4, 67.8), (136, 68), (160, 67.6)]]),
    'jejak': ('setapak', 15, [[(52, 21), (44, 19), (34, 20), (24, 18.6), (12, 20.6)], [(24, 18.8), (23, 13), (21, 8.6), (12, 7.4)], [(21, 8.6), (30, 6.4), (36, 8.4)], [(54, 15), (64, 13.4), (73, 15), (80, 12)], [(73, 15), (72.4, 10), (70, 5.6)], [(54, 15), (50, 9.6), (44, 7)], [(86, 57), (90, 54)], [(64, 57), (64.6, 60.6)], [(38, 57), (37.4, 62.4)], [(62, 36), (61.2, 28.8)], [(88, 36), (90.4, 40), (91.6, 45.6)]]),
    'aspal': ('aspal', 62, [[(124, -2), (123, 14), (121.4, 30), (122.4, 47), (124, 62), (122.4, 78), (123.4, 96), (122.4, 114)], [(122.4, 47), (140, 46.6), (158, 47.2), (178, 46.6)]]),
    'pabrik': ('aspal', 50, [[(121.6, 29), (134, 29.4), (146, 29.2), (158, 29.4)], [(123, 73.4), (113, 73.6), (106, 74)]]),
}
B.lebar = []; rute = {}
for nm, (tp, hw, gr) in JL.items():
    G = [rapat(q) for q in gr]; B.jalan(nm, G, hw + 40); B.lebar.append((nm, hw, tp)); rute[nm] = [[[round(float(a)), round(float(b))] for a, b in q[::14]] + [[round(float(q[-1][0])), round(float(q[-1][1]))]] for q in G]
B.lebar.sort(key=lambda e: ('setapak', 'lumpur', 'kebun', 'desa', 'aspal').index(e[2]))
B.ruas = [(51.6, 26, 130, 'lumpur'), (52.8, 40, 90, 'lumpur'), (25.4, 61, 110, 'lumpur'), (50.6, 62, 100, 'lumpur'), (38.2, 84, 130, 'lumpur'), (14, 72.8, 120, 'rusak'), (60, 72.6, 130, 'rusak'), (78.6, 60, 110, 'rusak'), (88, 47.6, 110, 'rusak'), (109, 47.4, 100, 'rusak'), (122.8, 20, 120, 'rusak'), (123.2, 90, 130, 'rusak'), (134, 76.4, 110, 'lumpur'), (158.4, 92, 130, 'rusak'), (70, 46.6, 80, 'rusak')]
for nm, hw, tp in B.lebar:
    m = B.D[nm][0] < hw + (14 if tp != 'aspal' else 24); sibuk |= m[4::16, 4::16] | m[12::16, 12::16] | m[4::16, 12::16] | m[12::16, 4::16]

# ---------------------------------------------------------------- halaman dan lantai
for q in ((9.6, 40.6, 23.6, 47), (3.4, 49.4, 27, 55.6), (3.4, 56.4, 21.6, 61.4), (42, 41, 50.4, 47), (55.6, 40, 67.4, 47), (67.8, 42, 92, 47), (57, 32.4, 87, 36.6), (33, 52.4, 48.6, 57), (53.6, 52.4, 76, 57.2), (82, 53, 92, 57.4), (42.6, 12.6, 63, 18), (126, 53.6, 156, 57.8), (134, 63.4, 160, 68), (30, 41.4, 36, 44.6)): B.bidang(*q, HALAMAN, 34, 1., (RUMPUT, HUTAN, PASIR)); blok(q[0], q[3] - 2.2, q[2], q[3])
for q, b in (((142.4, 35.6, 168, 45.2), PAVING), ((127.4, 40.4, 141.2, 45.2), PAVING), ((104.6, 38.6, 120.6, 45.4), BETON), ((130, 22.4, 160, 28.4), BETON), ((104.6, 70.4, 118.6, 76.2), BETON), ((52.8, 48.8, 57.4, 52), HALAMAN)): B.bidang(*q, b, 10 if b != HALAMAN else 30, .12 if b != HALAMAN else 1., None); blok(*q)
B.K[air] = AIR

# ---------------------------------------------------------------- bukit dan tebing
def gundukan(cx, cy, rx, ry): return ((tx - cx) / rx) ** 2 + ((ty - cy) / ry) ** 2
P = (gundukan(19, 6.4, 20.5, 8.4) + (B.n60 - .5) * .32 + (B.n18 - .5) * .10 < 1) | (gundukan(73, 4.6, 13.6, 6.4) + (B.n60 - .5) * .32 < 1) | (gundukan(151, 5.4, 18, 7.2) + (B.n60 - .5) * .3 < 1) | (gundukan(170, 20, 8, 9) + (B.n60 - .5) * .3 < 1); P &= ~air
tangga = B.D['jejak'][0] < 21

# ---------------------------------------------------------------- bangunan
def gedung(id_, sprite, x, y, nama='', pintu=0, muka=None, kotak=None):
    """x, y = titik tengah dinding depan (petak)."""
    r = INFO[sprite]; px, py = x * T, y * T; a, b, dl = r['tapak']; bld.append(dict(id=id_, sprite=sprite, x=round(px), y=round(py), nama=nama, pintu=[round(px + pintu), round(py + max(16, r['muka'] + 9))])); asap[id_] = r['asap']
    for q in kotak or [(a + 3, -dl, b - a - 6, dl - 1)]: padat(px + q[0], py + q[1], q[2], q[3])
    tapak.append((px + a, py - dl, px + b, py + 2)); blok(x + a / T - .4, y - dl / T - 1.2, x + b / T + .4, y + max(1.2, r['muka'] / T + .8)); rc = REC['bgn/' + sprite]; tinggi.append((px + rc[5], py + rc[6], rc[3], rc[4]))


asap, tapak, tinggi = {}, [], []
gedung('rumah', 'rumah1', 17, 43.2, 'Rumahmu', 2); gedung('toko', 'toko', 46.2, 44.4, 'Toko Bu Sari', 54); gedung('balai', 'balai', 61.4, 43.6, 'Balai Desa'); gedung('rumah_a', 'rumah_a', 71, 43.8, 'Rumah Warga', -26); gedung('rumah_b', 'rumah_b', 77.4 - 1.2 + 6.4, 43.9, 'Rumah Warga', 40); gedung('surau', 'surau', 89.4, 43.4, 'Surau Al-Ikhlas')
gedung('rumah_c', 'rumah_c', 60, 34.2, 'Rumah Warga'); gedung('penyuluh', 'pos_penyuluh', 67.4, 34.4, 'Pos Penyuluh Bu Maya', -26); gedung('rumah_d', 'rumah_d', 74.2, 34.2, 'Rumah Warga', 20); gedung('rumah_i', 'rumah_e', 81.6, 34.4, 'Rumah Warga', -30)
gedung('lapak', 'lapak', 36.4, 55, 'Lapak Timbang Pak Joko'); gedung('bengkel', 'bengkel', 43.8, 55, 'Bengkel Andi'); gedung('pembibitan', 'pembibitan', 58.6, 55.2, 'Pembibitan Rina'); gedung('rumah_tani', 'rumah_d', 66.4, 55, 'Rumah Pak Tani', 20); gedung('warung', 'warung', 73, 55, 'Warung Mak Ijah'); gedung('walet', 'rumah_walet', 86.8, 54.8, 'Rumah Walet', 20)
gedung('kantor_kab', 'kantor_kab', 134.4, 42.8, 'Kantor Kabupaten'); gedung('spbu', 'spbu', 111.8, 43.6, 'SPBU Sotek', -70, kotak=[(-128, -24, 116, 16), (64, -40, 80, 24)]); gedung('pasar_los', 'pasar_los', 152.6, 40.4, 'Pasar Kabupaten'); gedung('kios0', 'kios0', 147, 44.4, 'Pasar Kabupaten'); gedung('kios1', 'kios1', 152.6, 44.4, 'Pasar Kabupaten'); gedung('kios2', 'kios2', 158.2, 44.4, 'Pasar Kabupaten')
gedung('pabrik', 'pabrik', 145.6, 27, 'Pabrik Sawit Borneo Lestari', -107); gedung('peron', 'peron', 134, 26.8, 'Pelataran Muat TBS'); gedung('gudang_pelabuhan', 'gudang_pelabuhan', 112.4, 71.8, 'Gudang Pelabuhan', -60)
gedung('rumah_e', 'rumah_a', 164.4, 43.4, 'Rumah Warga', -26); gedung('rumah_f', 'rumah_b', 130, 55.4, 'Rumah Warga', 40); gedung('rumah_g', 'rumah_c', 138, 55.2, 'Rumah Warga'); gedung('rumah_h', 'rumah_e', 146, 55.4, 'Rumah Warga', -30); gedung('rumah_j', 'rumah_a', 153, 55.4, 'Rumah Warga', -26); gedung('barak', 'barak', 146.6, 66, 'Barak Pekerja', -108)
gedung('pos_hutan', 'pos_hutan', 47, 15.6, 'Pos Jaga Hutan', -20); gedung('menara', 'menara', 60.4, 16.2, 'Menara Pantau Api', kotak=[(-24, -20, 48, 18)]); gedung('gapura', 'gapura', 50.4, 60.2, 'Gerbang Desa', kotak=[(-74, -5, 16, 9), (58, -5, 16, 9)])
bld = [b for b in bld if b['id'] != 'gapura'] + [b for b in bld if b['id'] == 'gapura']
for id_, x, y in (('gudang', 6.4, 53.6), ('timbang', 12.4, 53.6), ('garasi', 18.8, 53.6), ('kantor', 6.4, 60), ('mess', 12.6, 60), ('pabrik_mini', 18.8, 60)): lots.append(dict(id=id_, x=round(x * T), y=round(y * T))); blok(x - 3, y - 4, x + 3, y + 1); padat(x * T - 15, y * T - 6, 30, 7)

# ---------------------------------------------------------------- jembatan, titian, dermaga
jemb = dict(x0=int(sungai_x(47.5) - sungai_w(47.5) - 1.2), x1=int(sungai_x(47.5) + sungai_w(47.5) + 1.2), y0=46, y1=48); buka = []
for xc in (25.8, 50.2, 78.5):
    ym = [y / 2 for y in range(120, 146) if D[int(y * 16), int(xc * 32)] < 6]; y0, y1 = min(ym) - .5, max(ym) + .9; n = int(math.ceil(y1 - y0))
    for j in range(n):
        for i in (-1.5, -.5, .5): objs.append(['papan_dermaga', round((xc + i) * T), round((y0 + j) * T), 1])
        for i in (-1.55, 1.55): obj('pagar_v', xc + i, y0 + j + 1, None); padat((xc + i) * T - 3, (y0 + j) * T, 6, 32)
    buka.append([round((xc - 1.45) * T), round((y0 - .4) * T), 93, round((n + .8) * T)])
dermaga = [(x, y) for x in range(int(sungai_x(74) + sungai_w(74)) - 3, int(sungai_x(74) + sungai_w(74)) + 1) for y in (73, 74)] + [(x, y) for x in range(int(sungai_x(53) - sungai_w(53)), int(sungai_x(53) - sungai_w(53)) + 3) for y in (53,)] + [(x, y) for x in range(int(sungai_x(87) + sungai_w(87)) - 2, int(sungai_x(87) + sungai_w(87)) + 1) for y in (86,)]
tambat = [[round((x) * T), round(y * T)] for x, y in ((sungai_x(75.8) + sungai_w(75.8) - 2.2, 75.8), (sungai_x(54.8) - sungai_w(54.8) + 1.8, 54.8), (sungai_x(87.6) + sungai_w(87.6) - 1.6, 87.6))]
tempat.update(rumah=[17, 45], kebun=[24.6, 38], toko=[47.6, 46], balai=[61.4, 45.4], lapak=[36.4, 56.2], bengkel=[43.8, 56.4], pembibitan=[58.6, 56.4], penyuluh=[66.6, 36], rumah_tani=[66.4, 57], hutan=[53.4, 16.8], jembatan=[jemb['x0'] - 1.4, 47.4], kantor_kab=[134.4, 45], pabrik=[142.2, 28.8], pasar_kab=[152.6, 42.4], pelabuhan=[107.4, 74.4], lapangan=[55, 50.4],
              sawah=[64.4, 60.8], kebun_barat=[29.4, 74.8], kebun_selatan=[41.6, 75.6], lahan_timur=[128.4, 77.4], sungai=[90.4, 53.6], warung=[73, 56.8], surau=[89.4, 45.2], barak=[146.6, 68], spbu=[108.4, 45.6], peron=[134, 28.4], pos_hutan=[47, 17.2], menara=[60.4, 17.6], sumur=[25.6, 41.6], kebun_tua=[69, 80], kebun_inti=[20, 92.4], pasar_desa=[47.6, 46.4], kota=[139, 47], dermaga_desa=[sungai_x(53) - sungai_w(53) - .8, 53.6])

# ---------------------------------------------------------------- perabot bernama
S = lambda n, x, y, s=None, b=.8: obj(n, x, y, s, 0, b)
S('sumur', 22.4, 42.2, (28, 14)); S('gerobak', 11.4, 44.6, (28, 8)); S('jemuran', 11.8, 41.6, (60, 5)); S('pisang0', 9.4, 42.2, (10, 7)); S('pisang1', 8.4, 44.8, (10, 7)); S('bangku', 20.6, 44.6, (32, 7)); S('ember', 21.4, 42.8); S('drum', 13.4, 44.2, (13, 8)); S('karung', 25.8, 44.4, (24, 8))
S('papan_info', 54.2, 45.2, (44, 8)); S('bendera/0', 56.4, 44.8, (12, 6)); S('bangku', 66.4, 45, (32, 7)); S('peti', 41.8, 45.2, (30, 9)); S('karung', 50, 45.2, (28, 9)); S('tumpuk_tbs', 33, 56, (40, 10)); S('drum', 47, 55.6, (13, 8)); S('drum_merah', 47.6, 56, (13, 8)); S('gerobak', 40, 56.4, (28, 8)); S('keranjang0', 69.8, 56, (14, 8)); S('keranjang1', 70.4, 56.4, (14, 8)); S('bangku', 73, 57.6, (32, 7)); S('jemuran', 76.8, 44.6, (60, 5)); S('jemuran', 70.6, 35.4, (60, 5)); S('kucing/duduk/0', 76.2, 56.2)
S('papan_hutan', 49.4, 29.4, (56, 6), 1.2); S('petunjuk', 49, 50, (6, 5)); S('petunjuk', 119.4, 49.6, (6, 5)); S('petunjuk', 23, 71, (6, 5)); S('petunjuk', 55.4, 20, (6, 5)); S('tph', 31, 74.6, (44, 8)); S('tph', 40.4, 79, (44, 8)); S('tph', 67, 74.8, (44, 8)); S('tph', 128.6, 84, (44, 8)); S('tumpuk_tbs', 20, 91, (40, 10)); S('tumpuk_tbs', 72, 91.2, (40, 10))
S('peti', 118, 72.8, (30, 9)); S('drum', 116.6, 73, (13, 8)); S('drum', 105.2, 72.2, (13, 8)); S('karung', 106.6, 72.4, (28, 9)); S('tumpuk_tbs_besar', 130.6, 24.4, (70, 12)); S('kerucut', 129, 27); S('kerucut', 158.6, 27.6); S('drum_merah', 118.4, 43, (13, 8)); S('drum_merah', 119, 43.4, (13, 8)); S('bangku', 140.4, 44.4, (32, 7)); S('bendera/0', 127.8, 44.2, (12, 6)); S('peti', 163, 45, (30, 9)); S('keranjang2', 144, 44.6, (14, 8)); S('keranjang0', 161.2, 44.8, (14, 8)); S('jemuran', 156.2, 65.4, (60, 5)); S('sumur', 137, 65.6, (28, 14)); S('jemuran', 142.2, 54.6, (60, 5))
for x, y in ((23.6, 45.4), (52.6, 45), (68.4, 45), (77.6, 45), (86, 45), (40.2, 57.9), (55, 58.4), (70.2, 58.2), (81.8, 58), (32, 58), (56, 37.4), (70.8, 37.4), (84.6, 37.4), (9.6, 55.9), (16, 55.9), (120, 45.2), (128.6, 45.2), (143, 45.4), (156, 45.6), (166.8, 45.2), (126.4, 27.4), (139.6, 30.8), (152, 30.8), (105.2, 76), (119, 71.6), (134, 58.4), (149.6, 58.4), (138.8, 68.8), (155.4, 68.8), (45, 17.6), (57.6, 17.4), (92.2, 45.4), (104, 45.2), (28, 73.9), (120.2, 61), (120.6, 36)):
    obj('lampu', x, y, (8, 5), 0, .7); lamps.append([round(x * T), round(y * T) - 58])
for x in np.arange(26, 41, 1.0): obj('pagar_h', x + .5, hijau['pemula'][1] - .1, (32, 8))
for y in np.arange(hijau['pemula'][1], 40.6, 1.0): obj('pagar_v', 25.4, y + 1, None); padat(25.4 * T - 3, y * T, 6, 32)
for a, b, y in ((68.4, 73.6, 46), (79.6, 85, 45.8), (57, 63, 38.2), (127, 133, 58.7), (135, 141, 58.7)):
    for x in np.arange(a, b, 1.0):
        if abs(x + .5 - (a + b) / 2) > 1.1: obj('pagar_bambu', x + .5, y - .2, (32, 6))
PLOT = [(56, 59.4, 61.4, 62.0, 1), (62, 59.2, 67.6, 61.9, 0), (68.2, 59.4, 73.4, 62.2, 2), (56.4, 62.5, 61.8, 64.4, 0), (62.4, 62.4, 67.4, 64.0, 2), (30.2, 59.4, 35.4, 61.8, 0), (36, 59.4, 41.6, 62, 1), (42.2, 59.4, 47, 62.2, 1), (31, 62.3, 36, 64, 2)]
for q in PLOT: blok(q[0] - .5, q[1] - .5, q[2] + .5, q[3] + .5)
for y in (6, 12, 21, 30, 38, 58, 66, 80, 92, 104): objs.append([f'teratai{rnd.randrange(3)}', round((sungai_x(y) + rnd.choice((-1, 1)) * (sungai_w(y) - 1)) * T), round(y * T), 2])
objs.append(['klotok', round((sungai_x(70.6) + 1) * T), round(70.6 * T), 2])

# ---------------------------------------------------------------- barang hutan, sampah, sempadan
hutan = [[round(x * T), round(y * T)] for x, y in ((44.4, 6.4), (50, 9), (38, 9.2), (29, 6), (12.8, 8.2), (10.6, 20.8), (18, 19.4), (30, 19.4), (39.4, 20.4), (64, 12.4), (70, 6.2), (80.6, 11.6), (76, 15.6), (57.6, 21))]
sampah = []; sempadan = []
for y in (32, 39, 44, 58, 63, 77, 81, 85, 89, 96): sampah.append([round((sungai_x(y) - sungai_w(y) - 1.6) * T), round(y * T + 8)])
for y in (30, 34, 37, 41, 55.6, 60, 65, 75, 79, 83, 87, 91): sempadan.append([round((sungai_x(y) - sungai_w(y) - 2.4) * T), round(y * T - 4)])
for q in hutan: blok(q[0] / T - 1.1, q[1] / T - 1.1, q[0] / T + 1.1, q[1] / T + 1.1)
for q in sampah + sempadan: blok(q[0] / T - .6, q[1] / T - .6, q[0] / T + .6, q[1] / T + .6)

# ---------------------------------------------------------------- kisi 16 px: jenis permukaan dan tebing
yt = turun(P); bibir = ~P & (yt <= 34); tepi = samping(P, 4) & ~P; bibir |= tepi; bibir &= ~(B.D['jejak'][0] < 20)
def sel(m): return m[:H // 16 * 16, :W // 16 * 16].reshape(H // 16, 16, W // 16, 16).mean((1, 3))
tebing = (sel(bibir) > .30); tebing[:3] = False
sibuk |= sel(air) > .05; sibuk |= sel(bibir) > .02; sibuk |= sel(P) * (1 - sel(P)) > .03

# ---------------------------------------------------------------- vegetasi
ambil = []; kisi = {}
def jauh(x, y, d):
    a, b = int(x // 4), int(y // 4)
    return all((u - x) ** 2 + (v - y) ** 2 > d * d for i in range(a - 1, a + 2) for j in range(b - 1, b + 2) for u, v in kisi.get((i, j), ()))
def taruh(x, y): kisi.setdefault((int(x // 4), int(y // 4)), []).append((x, y))
def bebas(x, y, r=0):
    i, j = int(x * 2), int(y * 2)
    return r <= i < WT * 2 - r and 5 <= j < HT * 2 - r and not sibuk[j - r:j + r + 1, i - r:i + r + 1].any()
def bhn(x, y): return B.K[min(H - 1, int(y * T)), min(W - 1, int(x * T))]
def pohon(n, x, y, sol=(14, 9), r=22): obj(n, x, y, sol); taruh(x, y); pohon_bayang.append((x * T, y * T, r))
def tutup_bangunan(x, y, n):
    """Tajuk tidak boleh menutupi pintu dan papan nama."""
    r = REC['obj/' + n]; a, b, c, d = x * T + r[5] + 14, y * T + r[6] + 10, x * T + r[5] + r[3] - 14, y * T + r[6] + r[4] * .62
    return any(a < q[0] + q[2] and c > q[0] and b < q[1] + q[3] and d > q[1] + q[3] * .35 for q in tinggi)


jln = np.minimum.reduce([B.D[n][0] - h for n, h, _ in B.lebar])
for x, y in inti:
    if jln[min(H - 1, int(y * T)), min(W - 1, int(x * T))] < 34: continue
    k = rnd.random(); objs.append([f"sawit/produktif/normal/{rnd.choice((0, 2, 2, 1))}{'b' if k < .5 else ''}", round(x * T), round(y * T), 0]); padat(x * T - 8, y * T - 8, 16, 9); taruh(x, y)
# karet warga: larikan rapi di antara desa dan sungai
for r in range(5):
    for c in range(3):
        x, y = 88.4 + c * 2.3 + rnd.uniform(-.15, .15), 25.6 + r * 1.95
        if bebas(x, y): pohon(f'pohon_karet{rnd.randrange(3)}', x, y, (10, 7), 14)
for x, y, n in ((13, 39.4, 'pohon_mangga0'), (22, 38.4, 'pohon_rambutan0'), (7.4, 41.6, 'pohon_kelapa0'), (40.4, 43.2, 'pohon_mangga1'), (53.2, 41.4, 'pohon_kelapa1'), (67.6, 40.4, 'pohon_rambutan1'), (76.6, 41, 'pohon_jengkol0'), (87, 39.4, 'pohon_kelapa0'), (58.6, 50.2, 'pohon_rimbun') if False else (59.6, 50.6, 'pohon_hutan1'), (30.4, 53, 'pohon_mangga0'), (50, 53.4, 'pohon_pinang0'), (54.4, 53.6, 'pohon_pinang0'), (63, 52.6, 'pohon_rambutan0'), (79.4, 33, 'pohon_mangga1'), (56, 33.4, 'pohon_kelapa1'), (141.4, 41, 'pohon_hutan2'), (126.6, 42.4, 'pohon_pinang0'), (142.6, 52.4, 'pohon_mangga0'), (134, 53, 'pohon_kelapa0'), (158.4, 54, 'pohon_rambutan1'), (133.4, 63.6, 'pohon_jengkol1'), (160.6, 63.8, 'pohon_mangga1'), (171, 43, 'pohon_hutan3')): pohon(n, x, y)


def sebar(n, uji, jenis, d, x0=1, y0=2.6, x1=WT - 1, y1=HT - .6, r=1, sol=(14, 9), rb=22, kecil=False):
    k = 0
    for _ in range(n):
        x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        if not bebas(x, y, r) or not uji(x, y): continue
        if not jauh(x, y, d): continue
        nm = rnd.choice(jenis)
        if not kecil and tutup_bangunan(x, y, nm): continue
        if kecil: obj(nm, x, y, sol(nm) if callable(sol) else sol); taruh(x, y)
        else: pohon(nm, x, y, sol, rb)
        k += 1
    return k


dH = lambda x, y: bhn(x, y) == HUTAN; dekat = lambda x, y: 14 < D[int(y * T), int(x * T)] < 150; padang = lambda x, y: bhn(x, y) in (RUMPUT, KERING)
sebar(26000, dH, ['pohon_hutan0', 'pohon_hutan1', 'pohon_hutan2', 'pohon_hutan3', 'pohon_ulin0', 'pohon_ulin1', 'pohon_ulin2', 'pohon_meranti0', 'pohon_meranti1', 'pohon_meranti2', 'pohon_jengkol0', 'pohon_mati0'], 1.72)
sebar(900, dekat, ['bambu0', 'bambu1', 'pohon_nipah0', 'pohon_nipah1', 'pohon_hutan2', 'pohon_nipah0'], 3.4, sol=(26, 9)); sebar(1500, lambda x, y: padang(x, y) and (x < 4 or y > 109 or x > WT - 5 or 26 < y < 31 or (y < 30 and x > 100)), ['pohon_hutan0', 'pohon_hutan3', 'pohon_jengkol1', 'pohon_ulin1', 'pohon_mangga0', 'pohon_karet0'], 2.5)
sebar(1100, padang, ['pohon_mangga0', 'pohon_mangga1', 'pohon_rambutan0', 'pohon_rambutan1', 'pohon_kelapa0', 'pohon_kelapa1', 'pisang0', 'pisang1', 'pisang0', 'pohon_jengkol0', 'pohon_jengkol1', 'pohon_pinang0', 'pohon_hutan1'], 4.6, r=2)
K_ = lambda n: (22, 9) if n.startswith('batu') and n != 'batu0' else ((64, 9) if n == 'kayu_rebah' else None)
sebar(16000, dH, ['pakis0', 'pakis1', 'pakis1', 'keladi0', 'keladi1', 'semak1', 'semak0', 'batu1', 'batu2', 'rumput0', 'kayu_rebah', 'pakis0', 'semak_bunga2'], .95, kecil=True, sol=K_)
sebar(2600, dekat, ['ilalang0', 'keladi0', 'keladi1', 'rumput0', 'batu0', 'batu1', 'semak2', 'ilalang1', 'rumput1'], 1.1, kecil=True, sol=K_, r=0)
sebar(9000, padang, ['semak0', 'semak2', 'semak3', 'semak_bunga0', 'semak_bunga1', 'semak_bunga3', 'ilalang0', 'ilalang1', 'rumput0', 'rumput1', 'rumput1', 'batu0', 'batu3', 'pakis0'], 1.45, kecil=True, sol=K_, r=0)
# tanaman hias di depan rumah
for b in bld:
    if b['id'].startswith('rumah') or b['id'] in ('penyuluh', 'surau', 'balai', 'kantor_kab'):
        a = INFO[b['sprite']]['tapak']
        for x in range(a[0] + 12, a[1] - 8, 24):
            if abs(b['x'] + x - b['pintu'][0]) > 34 and rnd.random() < .62: objs.append([rnd.choice(('semak_bunga0', 'semak_bunga1', 'semak_bunga2', 'semak_bunga3', 'keladi0', 'semak2')), b['x'] + x, b['y'] + INFO[b['sprite']]['muka'] + rnd.randrange(3, 7), 0])
padat(0, 0, W, 44); padat(0, H - 22, W, 22); padat(0, 0, 26, H); padat(W - 26, 0, 26, H)
for x, y in ((123.4, 2), (122.8, 111.2), (174.6, 46.2), (174.6, 47.6)): obj('palang', x, y)

# ---------------------------------------------------------------- lukis
img = B.lukis(P, tangga, titik, pel, PLOT, tapak, pohon_bayang); K = B.K
MUKA = {RUMPUT: 'r', KERING: 'r', HUTAN: 'h', KEBUN: 'k', JALAN: 't', LUMPUR: 'l', SETAPAK: 's', HALAMAN: 'y', ASPAL: 'a', PAVING: 'b', BETON: 'b', SAWAH: 'p', PEMATANG: 'p', PASIR: 'i', AIR: 'w', TEBING: 'r', KERIKIL: 'u'}
kd = np.array([ord(MUKA.get(i, 'r')) for i in range(18)], np.uint8)[K]; blk = kd[:H, :W].reshape(H // 16, 16, W // 16, 16).transpose(0, 2, 1, 3).reshape(H // 16, W // 16, 256); m16 = np.zeros((H // 16, W // 16), np.uint8); best = np.zeros_like(m16, int)
for c in 'rhktlsyabpiu': n = (blk == ord(c)).sum(-1); q = n > best; best[q] = n[q]; m16[q] = ord(c)
jl = np.zeros((H, W), bool)
for nm, hw, tp in B.lebar:
    if tp != 'setapak': q = sel((B.D[nm][0] < hw) & ~air) > .5; g_ = q & ~np.isin(m16, [ord(c) for c in 'alub']); m16[g_] = ord('t')
for x, y, r, jenis in B.ruas:
    yy_, xx_ = np.mgrid[0:H // 16, 0:W // 16]; q = (np.hypot(xx_ * 16 + 8 - x * 32, yy_ * 16 + 8 - y * 32) < r * .86) & np.isin(m16, [ord(c) for c in 'tau']); m16[q] = ord('l' if jenis == 'lumpur' else 'u')
wr = sel(air) > .42; m16[wr] = ord('w'); m16[tebing & ~wr] = ord('x')
wil = [('Hutan Lindung', 0, 0, 89, 27), ('Kebun Pemula', 24, 27, 41.6, 46), ('Pekarangan Usaha', 2, 38, 28, 63), ('Desa Sotek', 28, 28, 92, 64), ('Perkebunan Rakyat', 0, 64, 92, 93), ('Sungai Sotek', 91.5, 0, 103.5, 112), ('Pabrik', 124, 8, 176, 34), ('Kota Kabupaten', 103, 34, 176, 62), ('Permukiman Pekerja', 125, 61.9, 176, 70), ('Pelabuhan', 103, 62, 122, 80), ('Lahan Timur', 122, 70, 160, 108), ('Kebun Inti', 0, 92, 176, 112), ('Bukit Utara', 100, 0, 176, 12)]
data = dict(w=WT, h=HT, muka=[bytes(r).decode() for r in m16], benda=objs, padat=solids, bangunan=bld, asap=[[b['x'] + q[0], b['y'] + q[1], b['id']] for b in bld for q in asap[b['id']]], petak=petak, lot=lots, lampu=lamps, jembatan=jemb, buka=buka, dermaga=[[int(x), int(y)] for x, y in dermaga], tambat=tambat, tempat={k: [round(a * T), round(b * T)] for k, (a, b) in tempat.items()}, hutan=hutan, sampah=sampah, sempadan=sempadan, rute=rute, sungai=[[round(sungai_x(y) * T), round(sungai_w(y) * T)] for y in range(0, HT + 1, 2)], wilayah=[dict(nama=n, rect=[round(a * T), round(b * T), round((c - a) * T), round((d - b) * T)]) for n, a, b, c, d in wil])
json.dump(data, open(sys.argv[2], 'w'), separators=(',', ':'), ensure_ascii=False); print('benda', len(objs), 'padat', len(solids), 'titik', sum(len(p['titik']) for p in petak), 'inti', len(inti))
os.makedirs(sys.argv[1] + '/bumi', exist_ok=True); N = 512; uk = 0
def simpan(q):
    i, j = q; c = img[j * N:(j + 1) * N, i * N:(i + 1) * N]; u, inv = np.unique(c.reshape(-1, 4), axis=0, return_inverse=True); f = f'{sys.argv[1]}/bumi/{i}_{j}.png'; Image.fromarray(c, 'RGBA').save(f, compress_level=9); return os.path.getsize(f)
from concurrent.futures import ThreadPoolExecutor
with ThreadPoolExecutor(4) as ex: uk = sum(ex.map(simpan, [(i, j) for j in range(math.ceil(H / N)) for i in range(math.ceil(W / N))]))
print('bumi MB', round(uk / 1e6, 1))
# peta kecil: rata-rata 8 px, warna disederhanakan
k = img[..., :3].astype(np.float32); k[air] = rgb('3f7f8c'); k[(K == HUTAN)] = k[(K == HUTAN)] * .5 + np.array(rgb('24503a')) * .5; mini = k.reshape(H // 16, 16, W // 16, 16, 3).mean((1, 3))
for a, b, c, d in tapak: mini[int(b // 16) - 1:int(d // 16) + 1, int(a // 16):int(c // 16) + 1] = rgb('b0503a')
Image.fromarray(np.clip(mini * 1.06, 0, 255).astype(np.uint8)).save(sys.argv[1] + '/peta.png')
if len(sys.argv) > 3:
    A = [Image.open(f'{sys.argv[1]}/{l}.png') for l in AT['lembar']]; q = img.copy(); wa = (q[..., 3] < 195); q[wa, :3] = (q[wa, :3] * .45 + np.array(rgb('4f7f78')) * .55).astype(np.uint8); q[..., 3] = 255; out = Image.fromarray(q, 'RGBA')
    def put(n, x, y):
        if n not in REC: print('tidak ada', n); return
        r = REC[n]; px, py = int(x + r[5]), int(y + r[6]); im = A[r[0]].crop((r[1], r[2], r[1] + r[3], r[2] + r[4])); cx, cy = max(0, -px), max(0, -py)
        if cx < im.width and cy < im.height and px < W and py < H: out.alpha_composite(im.crop((cx, cy, im.width, im.height)), (px + cx, py + cy))
    nm = lambda n: n if n.startswith('sawit') else 'obj/' + n
    for o in objs:
        if o[3]: put(nm(o[0]), o[1], o[2])
    for x in range(jemb['x0'], jemb['x1'] + 1):
        for y in range(46, 49): put('obj/papan_jembatan', x * T, y * T)
    for x, y in dermaga: put('obj/papan_dermaga', x * T, y * T)
    dl = [(o[2], nm(o[0]), o[1], o[2]) for o in objs if not o[3]] + [(b['y'], 'bgn/' + b['sprite'], b['x'], b['y']) for b in bld]
    for p in petak:
        dl.append((p['papan'][1], 'bgn/papan_lot', *p['papan']))
        for i, (a, b) in enumerate(p['titik']): dl.append((b, 'sawit/' + ('produktif' if p['id'] != 'tua' else 'tua') + '/normal/' + str(i % 3), a, b))
    for l in lots: dl.append((l['y'], 'bgn/' + l['id'], l['x'], l['y']))
    dl.append((46 * T, 'petani/diam/d/0', 18.5 * T, 46.4 * T))
    for d in sorted(dl, key=lambda d: d[0]): put(d[1], d[2], d[3])
    out.convert('RGB').save(sys.argv[3], compress_level=1)
