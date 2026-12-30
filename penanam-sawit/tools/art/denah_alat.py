"""Alat rancang peta. Satuan: petak 32 px, koordinat dunia. Titik (0, 0) adalah sudut barat laut peta versi 2, jadi letak lama dan simpanan lama tetap berlaku.

Rancangan (wilayah.py) hanya mengisi daftar di sini; denah.py yang melukis dan menulis map.json.
"""
import json, math, random, sys
import numpy as np
from bumi import *

T = 32
X0, Y0, X1, Y1 = -96, 0, 320, 160
WT, HT = X1 - X0, Y1 - Y0
AT = json.load(open((sys.argv[1] if len(sys.argv) > 1 else '../../game/art') + '/atlas.json')); REC, INFO = AT['rec'], AT['bangunan']
rnd = random.Random(20)
objs, solids, bld, petak, lots, lamps, tempat, area, parkir = [], [], [], [], [], [], {}, {}, {}
asap, tapak, tinggi = {}, [], []
sibuk = np.zeros((HT * 2, WT * 2), bool)          # sel 16 px yang tidak boleh diisi hiasan
pohon_bayang = []
# lapisan tanah, dilukis berurutan
KEBUNAN, HALAMAN_, LANTAI, HUTAN_, KOLAM, GARIS, RUAS, BUKIT, PLOT, TITIK, PELEPAH = [], [], [], [], [], [], [], [], [], [], []
JL, KALI = {}, []
C8 = {}                                            # contoh 8 px dari tahap medan: K, D (air), J (jalan)


def blok(x0, y0, x1, y1): sibuk[max(0, int(math.floor((y0 - Y0) * 2))):max(0, int(math.ceil((y1 - Y0) * 2))), max(0, int(math.floor((x0 - X0) * 2))):max(0, int(math.ceil((x1 - X0) * 2)))] = True
def padat(x, y, w, h): solids.append([round(x), round(y), round(w), round(h)])


def obj(nama, x, y, sol=None, lapis=0, bersih=None):
    """sol = (lebar, tinggi) kotak padat dalam pixel, berpusat di kaki benda."""
    objs.append([nama, round(x * T), round(y * T), lapis])
    if sol: padat(x * T - sol[0] / 2, y * T - sol[1], *sol)
    if bersih: blok(x - bersih, y - bersih, x + bersih, y + bersih * .6)


def S(n, x, y, s=None, b=.8): obj(n, x, y, s, 0, b)


# Bangunan yang gambarnya dibangun ulang. Sebaran tumbuhan tetap memakai ukuran lamanya, supaya pohon di seluruh dunia tidak berpindah
UKURAN_LAMA = {'kopdes': (dict(tapak=[-122, 122, 43], muka=11), [264, 114, -132, -108]), 'dapur_mbg': (dict(tapak=[-122, 122, 45], muka=7), [250, 124, -125, -116])}


def gedung(id_, sprite, x, y, nama='', pintu=0, kotak=None, toko=None):
    """x, y = titik tengah dinding depan (petak). toko = [(id, nama, geser pintu)] untuk bangunan berpintu banyak."""
    r = INFO[sprite]; px, py = x * T, y * T; a, b, dl = r['tapak']; k = max(16, r['muka'] + 9)
    d = dict(id=id_, sprite=sprite, x=round(px), y=round(py), nama=nama, pintu=[round(px + pintu), round(py + k)])
    if toko: d['toko'] = [[i, n, round(px + g), round(py + k)] for i, n, g in toko]
    bld.append(d); asap[id_] = r['asap']
    for q in kotak or [(a + 3, -dl, b - a - 6, dl - 1)]: padat(px + q[0], py + q[1], q[2], q[3])
    tapak.append((px + a, py - dl, px + b, py + 2)); l, rc = UKURAN_LAMA.get(sprite, (r, REC['bgn/' + sprite][3:])); a, b, dl = l['tapak']
    blok(x + a / T - .4, y - dl / T - 1.2, x + b / T + .4, y + max(1.2, l['muka'] / T + .8)); tinggi.append((px + rc[2], py + rc[3], rc[0], rc[1]))
    tempat.setdefault(id_, [x + pintu / T, y + k / T + .5])


def halaman(x0, y0, x1, y1): HALAMAN_.append((x0, y0, x1, y1)); blok(x0, y1 - 2.2, x1, y1)
def lantai(x0, y0, x1, y1, bahan=BETON, r=10, gel=.12): LANTAI.append((x0, y0, x1, y1, bahan, r, gel)); blok(x0, y0, x1, y1)
def garis(x0, y0, x1, y1, w=2.2, c='f2efe2', k=.72): GARIS.append((x0 * T, y0 * T, x1 * T, y1 * T, w, c, k))
def kotak_garis(x0, y0, x1, y1, **k): garis(x0, y0, x1, y0, **k); garis(x0, y1, x1, y1, **k); garis(x0, y0, x0, y1, **k); garis(x1, y0, x1, y1, **k)


def lingkar(cx, cy, r, **k):
    P = [(cx + math.cos(i * math.tau / 20) * r, cy + math.sin(i * math.tau / 20) * r) for i in range(21)]
    for a, b in zip(P, P[1:]): garis(*a, *b, **k)


def zebra(x, y, arah='v', n=6, p=1.5):
    """Zebra cross. arah 'v': orang menyeberang ke utara-selatan (jalannya timur-barat)."""
    for i in range(n):
        d = (i - (n - 1) / 2) * .5
        if arah == 'v': garis(x - p / 2, y + d, x + p / 2, y + d, 7, 'efece0', .8)
        else: garis(x + d, y - p / 2, x + d, y + p / 2, 7, 'efece0', .8)


def pagar(n, x0, y0, x1, y1, celah=()):
    """Pagar lurus mendatar atau tegak, dengan celah [(dari, sampai)]."""
    if y0 == y1:
        for x in np.arange(x0, x1 - .01, 1.):
            if not any(a <= x + .5 <= b for a, b in celah): obj(f'pagar_{n}_h', x + .5, y0, (32, 7))
        blok(x0, y0 - .6, x1, y0 + .4)
    else:
        for y in np.arange(y0, y1 - .01, 1.):
            if not any(a <= y + .5 <= b for a, b in celah): obj(f'pagar_{n}_v', x0, y + 1); padat(x0 * T - 3, y * T, 6, 32)
        blok(x0 - .4, y0, x0 + .4, y1)


def bersihkan(x0, y0, x1, y1):
    """Cabut tumbuhan liar di dalam bidang ini beserta kotak padat dan bayangannya. Dipakai saat bangunan baru menempati lahan yang sudah ditumbuhi."""
    k = [i for i, o in enumerate(objs) if o[0].startswith(('pohon_', 'semak', 'rumput', 'batu', 'ilalang', 'pakis', 'keladi', 'pisang', 'bambu', 'jerami')) and x0 * T <= o[1] <= x1 * T and y0 * T <= o[2] <= y1 * T]
    for i in reversed(k):
        n, x, y, _ = objs.pop(i); solids[:] = [s for s in solids if not (s[2] <= 26 and s[3] <= 9 and abs(s[0] + s[2] / 2 - x) <= 1.5 and abs(s[1] + s[3] - y) <= 1.5)]
        pohon_bayang[:] = [p for p in pohon_bayang if abs(p[0] - x) > 1 or abs(p[1] - y) > 1]


def lampu(x, y): obj('lampu', x, y, (8, 5), 0, .7); lamps.append([round(x * T), round(y * T) - 58])


kabel = []


def listrik(titik):
    """Jajaran tiang listrik. Kabelnya digambar permainan dari daftar `kabel`."""
    for a, b in zip([None] + titik[:-1], titik):
        obj('tiang_listrik', *b, (9, 6), 0, .5)
        if a: kabel.append([round(a[0] * T), round(a[1] * T) - 88, round(b[0] * T), round(b[1] * T) - 88])


def titian(xc, y0, n):
    """Titian papan tiga petak melintasi kali, dari y0 sepanjang n petak."""
    for j in range(n):
        for i in (-1.5, -.5, .5): objs.append(['papan_dermaga', round((xc + i) * T), round((y0 + j) * T), 1])
        for i in (-1.55, 1.55): obj('pagar_v', xc + i, y0 + j + 1, None); padat((xc + i) * T - 3, (y0 + j) * T, 6, 32)
    return [round((xc - 1.45) * T), round((y0 - .4) * T), 93, round((n + .8) * T)]


def c8(nm, x, y): A = C8[nm]; return A[min(A.shape[0] - 1, max(0, int((y - Y0) * 4))), min(A.shape[1] - 1, max(0, int((x - X0) * 4)))]
