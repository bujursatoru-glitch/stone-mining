"""Peta Desa Sotek (fiksi). Keluaran: game/data/map.json. Satuan rancangan: petak 32 px."""
import json, sys, random, math
import numpy as np

W, H, T = 128, 76, 32
rnd = random.Random(20)
TERR = ['hutan', 'jalan', 'kebun', 'bata', 'air']
V = {t: np.zeros((H + 1, W + 1), np.uint8) for t in TERR}
objs, solids, bld, spots, parcels, places, lots, lamps = [], [], [], [], [], {}, [], []
busy = np.zeros((H, W), np.uint8)         # petak yang tidak boleh diisi hiasan


def terr(t, x0, y0, x1, y1, v=1):
    V[t][y0:y1 + 1, x0:x1 + 1] = v
    busy[max(0, y0 - 1):y1 + 1, max(0, x0 - 1):x1 + 1] = 1


def block(x0, y0, x1, y1):
    busy[max(0, int(y0)):int(math.ceil(y1)), max(0, int(x0)):int(math.ceil(x1))] = 1


def solid(x, y, w, h):
    solids.append([round(x), round(y), round(w), round(h)])


def obj(name, tx, ty, sol=None, layer=0):
    """sol = (lebar, tinggi) kotak padat dalam pixel, berpusat di kaki benda."""
    x, y = tx * T, ty * T
    objs.append([name, round(x), round(y), layer])
    if sol:
        solid(x - sol[0] / 2, y - sol[1], sol[0], sol[1])


SIZE = json.load(open(sys.argv[1] + '/atlas.json'))


def building(id_, sprite, tx, base, label=None, depth=1.35, door=0):
    w = SIZE['bgn/' + sprite][2]
    x, y = tx * T, base * T
    bld.append(dict(id=id_, sprite=sprite, x=round(x), y=round(y), nama=label or '', pintu=[round(x + door), round(y + 14)]))
    solid(x - w / 2 + 12, y - depth * T, w - 24, depth * T - 2)
    block(tx - w / 64 - .4, base - 3.4, tx + w / 64 + .4, base + 1)


# --- sungai berkelok di tengah peta
def river_x(y):
    return 74.5 + 1.7 * math.sin(y * .11 + .6) + 1.1 * math.sin(y * .27)


for y in range(H + 1):
    c = river_x(y); a, b = int(round(c - 3)), int(round(c + 3))
    V['air'][y, a:b + 1] = 1
    busy[min(H - 1, y), a - 3:b + 4] = 1

# --- hutan lindung di utara
for y in range(0, 20):
    for x in range(0, 72):
        lim = 16.5 + 1.4 * math.sin(x * .35) + math.sin(x * .13)
        if y < lim: V['hutan'][y, x] = 1
for y in range(0, 12):
    for x in range(78, W + 1):
        if y < 8.5 + 1.5 * math.sin(x * .3): V['hutan'][y, x] = 1

# --- jalan
terr('jalan', 4, 36, 124, 38)                    # jalan utama
terr('jalan', 51, 9, 53, 37)                     # ke hutan
terr('jalan', 45, 7, 58, 12)                     # tanah lapang hutan
terr('jalan', 32, 37, 34, 72)                    # jalan kebun
terr('jalan', 5, 46, 69, 48)                     # jalan belakang desa
terr('jalan', 54, 37, 56, 53)
terr('jalan', 5, 53, 33, 54)
terr('jalan', 33, 53, 69, 54)
terr('jalan', 97, 13, 99, 71)                    # jalan kabupaten
terr('jalan', 97, 23, 122, 25)
terr('jalan', 82, 57, 98, 59)
terr('jalan', 98, 49, 122, 50)
terr('bata', 101, 28, 120, 36)                   # lantai pasar
terr('bata', 83, 32, 96, 36)                     # halaman kantor
terr('bata', 41, 31, 50, 36)                     # balai desa
V['air'][36:39, :] = 0 if False else V['air'][36:39, :]

# --- petak kebun
PAR = [('pemula', 'Kebun Pemula', 9, 25, 4, 3), ('barat', 'Lahan Barat', 7, 57, 6, 4), ('selatan', 'Lahan Selatan', 37, 57, 6, 4),
       ('tua', 'Kebun Tua', 58, 57, 4, 4), ('timur', 'Lahan Timur', 101, 53, 7, 6)]
for id_, nm, x0, y0, nx, ny in PAR:
    x1, y1 = x0 + nx * 3, y0 + ny * 3
    terr('kebun', x0 - 1, y0 - 1, x1, min(H - 3, y1))
    sp = []
    for r in range(ny):
        for c in range(nx):
            sx, sy = x0 + c * 3 + 1, y0 + r * 3 + 1.6
            sp.append([round(sx * T), round(sy * T)])
    sign = {'pemula': (21.6, 35.2), 'barat': (31.0, 55.6), 'selatan': (35.6, 55.6), 'tua': (56.6, 55.6), 'timur': (100, 51.6)}[id_]
    parcels.append(dict(id=id_, nama=nm, rect=[(x0 - 1) * T, (y0 - 1) * T, (x1 - x0 + 1) * T, (y1 - y0 + 1) * T], papan=[round(sign[0] * T), round(sign[1] * T)], titik=sp))
    solid(sign[0] * T - 14, sign[1] * T - 5, 28, 6)
    block(sign[0] - 1, sign[1] - 1, sign[0] + 1, sign[1] + 1)

# pagar kebun pemula (sisi atas dan kiri)
for x in range(8, 21): obj('pagar_h', x + .5, 23.9, (32, 8))
for y in range(24, 34, 1): obj('pagar_v', 7.7, y + 1, (6, 32))

# --- bangunan desa
building('rumah', 'rumah1', 26.5, 34.4, 'Rumahmu')
building('toko', 'toko', 38, 34.4, 'Toko Bu Sari', door=36)
building('balai', 'balai', 45.5, 33.0, 'Balai Desa')
building('rumah_a', 'rumah_a', 60, 34.4, 'Rumah Warga')
building('rumah_b', 'rumah_b', 66.5, 34.4, 'Rumah Warga')
building('penyuluh', 'pos_penyuluh', 58.5, 27.2, 'Pos Penyuluh Bu Maya', door=-22)
building('rumah_c', 'rumah_c', 36, 27, 'Rumah Warga')
building('rumah_d', 'rumah_b', 65.5, 26, 'Rumah Warga')
building('lapak', 'lapak', 38.6, 44.6, 'Lapak Timbang Pak Joko')
building('bengkel', 'bengkel', 45, 44.6, 'Bengkel Andi')
building('pembibitan', 'pembibitan', 60.2, 44.6, 'Pembibitan Rina')
building('rumah_tani', 'rumah_c', 66.6, 44.6, 'Rumah Pak Tani')
building('kantor_kab', 'kantor_kab', 89.5, 33.4, 'Kantor Kabupaten', depth=1.7)
building('pabrik', 'pabrik', 112, 22.6, 'Pabrik Sawit Borneo Lestari', depth=2.2, door=-10)
building('kios0', 'kios0', 104, 31.4, 'Pasar Kabupaten'); building('kios1', 'kios1', 108.5, 31.4, 'Pasar Kabupaten'); building('kios2', 'kios2', 113, 31.4, 'Pasar Kabupaten')
building('gudang_pelabuhan', 'gudang_pelabuhan', 90, 56.4, 'Gudang Pelabuhan')
building('rumah_e', 'rumah_a', 118.5, 34.6, 'Rumah Warga'); building('rumah_f', 'rumah_b', 87.5, 44, 'Rumah Warga'); building('rumah_g', 'rumah_c', 105, 44, 'Rumah Warga'); building('rumah_h', 'rumah_a', 113, 44, 'Rumah Warga')

# --- lahan fasilitas usaha pemain
for id_, x, y in (('gudang', 8.5, 44.6), ('timbang', 14.2, 44.6), ('garasi', 19.8, 44.6), ('kantor', 25.6, 44.6), ('mess', 9.5, 52.2), ('pabrik_mini', 17.5, 52.2)):
    lots.append(dict(id=id_, x=round(x * T), y=round(y * T)))
    block(x - 2.8, y - 4, x + 2.8, y + 1)
    solid(x * T - 14, y * T - 5, 28, 6)

# --- jembatan (y 36..38) dan dermaga
bx0 = int(round(river_x(37) - 4)); bx1 = int(round(river_x(37) + 4))
jemb = dict(x0=bx0, x1=bx1, y0=36, y1=38)
dock = [(x, y) for x in range(int(round(river_x(58))) + 1, 83) for y in (57, 58)]
places.update(rumah=[26.5, 35.6], kebun=[22.5, 31], toko=[39.2, 35.6], balai=[45.5, 34.4], lapak=[38.6, 45.8], bengkel=[45, 45.8], pembibitan=[60.2, 45.8], penyuluh=[57.8, 28.4], rumah_tani=[66.6, 45.8],
              hutan=[52, 10], jembatan=[bx0 - 1.2, 37.2], kantor_kab=[89.5, 34.8], pabrik=[111.6, 24.2], pasar_kab=[108.5, 32.9], pelabuhan=[86, 58.2], lapangan=[52.2, 35], sawah=[47, 52.2],
              kebun_barat=[31, 60], kebun_selatan=[35.4, 62], lahan_timur=[99.6, 58], sungai=[70.2, 41], warung=[41.6, 37.2])

# --- benda bernama / hiasan tetap
obj('sumur', 30.6, 34.2, (32, 14)); obj('gerobak', 23.2, 34.8, (26, 8)); obj('jemuran', 29.6, 31.4, (58, 5)); obj('pisang', 23.4, 32, (10, 7)); obj('pisang', 31.4, 30.8, (10, 7))
obj('papan_info', 53.9, 35.3, (44, 8)); obj('bendera', 41.6, 34.8, (12, 6)); obj('bangku', 49, 35.4, (32, 7)); obj('peti', 41.2, 45.2, (28, 9)); obj('tumpuk_tbs', 35.4, 45.2, (36, 12)); obj('drum', 48.1, 45, (13, 8)); obj('drum', 48.6, 45.3, (13, 8))
obj('papan_hutan', 50.2, 18.2, (34, 6)); obj('petunjuk', 30.6, 39.6, (6, 5)); obj('petunjuk', 100.2, 39.6, (6, 5)); obj('peti', 93.8, 57, (28, 9)); obj('drum', 95, 56.8, (13, 8)); obj('tumpuk_tbs', 106.4, 23.2, (36, 12)); obj('tumpuk_tbs', 118.4, 23.2, (36, 12))
obj('bangku', 101.6, 34.6, (32, 7)); obj('bendera', 94.6, 34.6, (12, 6)); obj('peti', 116.4, 32, (28, 9))
for x, y in ((24.4, 35.4), (43.4, 35.6), (56.9, 35.4), (68.6, 35.4), (42.2, 45.4), (52.9, 45.4), (63.4, 45.4), (22.8, 45.4), (11.8, 45.4), (84, 35.6), (96.2, 35.4), (101.8, 28.8), (119.2, 30.2), (99.8, 21.8), (88, 59.8), (100.2, 48.4), (34.6, 55.4), (50.4, 18.9)):
    obj('lampu', x, y, (8, 5)); lamps.append([round(x * T), round(y * T) - 50]); block(x - .5, y - 1, x + .5, y + .3)
for t in ((30.6, 34.2, 1.4), (29.6, 31.4, 1.4), (53.9, 35.3, 1), (41.6, 34.8, 1), (23.4, 32, 1), (31.4, 30.8, 1), (23.2, 34.8, 1)): block(t[0] - t[2], t[1] - 1.6, t[0] + t[2], t[1] + .6)
# sawah kecil
for y in range(49, 53):
    for x in range(37, 53):
        if x not in (45,): objs.append(['padi', x * T, y * T, 1]); busy[y, x] = 1
block(36, 48, 54, 53)

for k in range(3): obj('klotok' if k == 0 else 'teratai', *(((river_x(60) + .4), 61.6), (river_x(20) - 1.4, 21), (river_x(66) + 1, 67))[k], None, 2)
for y in (6, 14, 27, 47, 52, 70): obj('teratai', river_x(y) + rnd.uniform(-1.8, 1.8), y, None, 2)

# --- tempat menemukan barang, sampah, dan titik tanam sempadan
forage = [[round(x * T), round(y * T)] for x, y in ((46, 8.6), (56.6, 8.4), (57.2, 11.6), (45.4, 11.4), (40.6, 9.8), (62.4, 9.6), (54.6, 14.6), (48.4, 14.8), (35.8, 13.4), (65.6, 14), (28.4, 11), (20.6, 14), (12.4, 12.6), (6.6, 17.4))]
trash, bank = [], []
for y in (22, 26, 30, 42, 45, 50, 56, 61, 66, 70): trash.append([round((river_x(y) - 4.6) * T), round(y * T + 10)])
for y in (20, 24, 28, 32, 41, 44, 48, 52, 59, 64, 68, 72): bank.append([round((river_x(y) - 4.2) * T), round(y * T - 6)])
clear = [(f[0] / T, f[1] / T, 1.2) for f in forage]
for x, y, r in clear: busy[int(y - r):int(y + r) + 1, int(x - r):int(x + r) + 1] = 1
# lorong hutan supaya setiap barang bisa dicapai
def lane(x0, y0, x1, y1):
    n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
    for i in range(n + 1):
        x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n; busy[int(y - .9):int(y + .9) + 1, int(x - .9):int(x + .9) + 1] = 1
lane(45, 10, 6, 15); lane(58, 10, 66, 14); lane(28, 11, 28, 13); lane(6, 15, 6.6, 22); lane(52, 13, 55, 15); lane(52, 13, 48, 15); lane(35.8, 13, 40, 10)

# --- tepi peta: pepohonan rapat
def tree(x, y, kinds=('pohon0', 'pohon1', 'pohon2')):
    obj(rnd.choice(kinds), x, y, (14, 9))

for x in range(0, W, 2):
    tree(x + rnd.random(), H - .3)
    if not (72 <= x <= 78): tree(x + rnd.random(), 1.6 + rnd.random() * .6)
for y in range(3, H, 2):
    tree(.7, y + rnd.random()); tree(W - .7, y + rnd.random())
solid(0, 0, W * T, 40); solid(0, H * T - 26, W * T, 26); solid(0, 0, 40, H * T); solid(W * T - 40, 0, 40, H * T)
# --- sebaran acak
def free(x, y, r=1):
    x, y = int(x), int(y)
    if x < 2 or y < 2 or x >= W - 2 or y >= H - 2: return False
    return not busy[y - (r - 1):y + r, x - (r - 1):x + r].any()

taken = []
def far(x, y, d): return all((a - x) ** 2 + (b - y) ** 2 > d * d for a, b in taken)
for _ in range(9000):
    x, y = rnd.uniform(2, W - 2), rnd.uniform(3, H - 2)
    inf = V['hutan'][int(y), int(x)]
    if inf and free(x, y) and far(x, y, 2.05): tree(x, y, ('pohon0', 'pohon0', 'pohon1', 'pohon2')); taken.append((x, y))
for _ in range(1600):
    x, y = rnd.uniform(3, W - 3), rnd.uniform(19, H - 2)
    if free(x, y, 2) and far(x, y, 4.2) and len(taken) < 520:
        k = rnd.random()
        if k < .55: tree(x, y, ('pohon1', 'pohon3', 'pohon0'))
        elif k < .75: obj('pisang', x, y, (10, 7))
        elif k < .87: obj('bambu', x, y, (34, 9))
        else: obj('batu1', x, y, (26, 12))
        taken.append((x, y))
for _ in range(5200):
    x, y = rnd.uniform(2, W - 2), rnd.uniform(3, H - 2)
    if free(x, y) and far(x, y, 1.05):
        inf = V['hutan'][int(y), int(x)]
        nm = rnd.choice(('pakis', 'semak1', 'pakis', 'batu0', 'ilalang')) if inf else rnd.choice(('semak0', 'semak2', 'bunga0', 'bunga1', 'bunga2', 'ilalang', 'ilalang', 'pakis', 'batu0'))
        obj(nm, x, y, (18, 7) if nm == 'batu0' else None); taken.append((x, y))
        if len(taken) > 1500: break

regions = [('Hutan Lindung', 0, 0, 71, 19), ('Kebun Pemula', 6, 22, 33, 35), ('Pekarangan Usaha', 4, 39, 31, 52), ('Desa Sotek', 34, 20, 70, 48), ('Perkebunan Rakyat', 4, 53, 70, 76), ('Sungai Sotek', 70, 0, 80, 76), ('Kota Kabupaten', 81, 26, 122, 48), ('Pabrik', 99, 10, 126, 26), ('Pelabuhan', 79, 49, 97, 66), ('Lahan Timur', 98, 49, 126, 74)]
data = dict(w=W, h=H, medan={t: [''.join(map(str, r)) for r in V[t]] for t in TERR}, benda=objs, padat=solids, bangunan=bld, petak=parcels, lot=lots, lampu=lamps, jembatan=jemb, dermaga=[[x, y] for x, y in dock], tempat={k: [round(a * T), round(b * T)] for k, (a, b) in places.items()},
            hutan=forage, sampah=trash, sempadan=bank, wilayah=[dict(nama=n, rect=[a * T, b * T, (c - a) * T, (d - b) * T]) for n, a, b, c, d in regions])
json.dump(data, open(sys.argv[2], 'w'), separators=(',', ':'), ensure_ascii=False)
print('benda', len(objs), 'padat', len(solids), 'titik', sum(len(p['titik']) for p in parcels))

if len(sys.argv) > 3:
    from PIL import Image
    at = Image.open(sys.argv[1] + '/atlas.png'); tl = Image.open(sys.argv[1] + '/tiles.png'); half = tl.height // T
    out = Image.new('RGBA', (W * T, H * T))
    rows = lambda i: (0 if i < half else 512, (i % half) * T)
    for y in range(H):
        for x in range(W):
            ph = (y % 4) * 4 + x % 4
            out.paste(tl.crop((ph * T, 0, ph * T + T, T)), (x * T, y * T))
            for ti, t in enumerate(TERR):
                g = V[t]; m = int(g[y, x] + g[y, x + 1] * 2 + g[y + 1, x + 1] * 4 + g[y + 1, x] * 8)
                if m: bx, by = rows(1 + ti * 15 + m - 1); out.alpha_composite(tl.crop((bx + ph * T, by, bx + ph * T + T, by + T)), (x * T, y * T))
    def put(n, x, y):
        r = SIZE[n]; px, py = int(x + r[4]), int(y + r[5]); im = at.crop((r[0], r[1], r[0] + r[2], r[1] + r[3])); cx, cy = max(0, -px), max(0, -py)
        if cx < im.width and cy < im.height: out.alpha_composite(im.crop((cx, cy, im.width, im.height)), (px + cx, py + cy))
    for x in range(jemb['x0'], jemb['x1']):
        for y in (36, 37): put('obj/papan_jembatan', x * T, y * T)
    for x, y in dock: put('obj/papan_jembatan', x * T, y * T)
    dl = [(o[2] if o[3] == 0 else -1, 'obj/' + o[0], o[1], o[2]) for o in objs] + [(b['y'], 'bgn/' + b['sprite'], b['x'], b['y']) for b in bld]
    for p in parcels:
        dl.append((p['papan'][1], 'bgn/papan_lot', *p['papan']))
        for i, (sx, sy) in enumerate(p['titik']): dl.append((sy, 'sawit/' + ('produktif' if p['id'] != 'tua' else 'tua') + '/normal/' + str(i % 3), sx, sy))
    for l in lots: dl.append((l['y'], 'bgn/' + l['id'], l['x'], l['y']))
    for d in sorted(dl, key=lambda d: d[0]): put(d[1], d[2], d[3])
    out.save(sys.argv[3])
