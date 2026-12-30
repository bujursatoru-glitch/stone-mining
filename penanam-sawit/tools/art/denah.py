"""Melukis dunia dan menulis map.json. python3 denah.py <game/art> <map.json> [pratinjau.png] [jendela pratinjau: x0,y0,x1,y1 petak]

Tahap 1: medan tiap jendela (air, hutan, jalan). Tahap 2: benda dan tumbuhan untuk seluruh dunia. Tahap 3: lukis tiap jendela dan simpan potongannya.
Rancangannya ada di wilayah.py dan isi.py.
"""
import os, time
from multiprocessing import get_context
from isi import *
import numba
from PIL import Image

W, H, PX, PY = WT * T, HT * T, X0 * T, Y0 * T; M = 96; N = 512; JW, JH = 3 * N, 2 * N
JENDELA = [(PX + i * JW, PY + j * JH, min(JW, W - i * JW), min(JH, H - j * JH)) for j in range(math.ceil(H / JH)) for i in range(math.ceil(W / JW))]
URUT = ('setapak', 'lumpur', 'kebun', 'desa', 'aspal', 'kota')
GARIS_JALAN = {nm: [rapat(q) for q in gr] for nm, (tp, hw, gr) in JL.items()}; GARIS_KALI = [rapat(q) for q in KALI]

# suasana tiap daerah menentukan musik dan suara latar
SUASANA = {n: k for k, v in {'kota': ['Kawasan Bisnis Timur', 'Ladang Minyak Bayu', 'Panggung Pantai', 'Taman Kota', 'Alun-alun Etam', 'Terminal Etam', 'Pusat Kota Etam', 'Kota Utara', 'Kota Kabupaten', 'Pelabuhan', 'Pabrik', 'Tambang Etam Mineral'], 'hutan': ['Hutan Bakau', 'Hutan Lindung', 'Bukit Utara', 'Hutan Konservasi', 'Bukit Sotek', 'Pedalaman Sotek'], 'kebun': ['Kebun Pemula', 'Perkebunan Rakyat', 'Pekarangan Usaha', 'Lahan Timur', 'Kebun Inti', 'Kebun Riski', 'Kebun Bian', 'Persawahan Sotek']}.items() for n in v}


# ---------------------------------------------------------------- jaringan jalan untuk lalu lintas dan warga
def jaringan():
    G = [(nm, JL[nm][0], JL[nm][1], P) for nm, gr in GARIS_JALAN.items() for P in gr]; simpul = []; tanda = [[] for _ in G]
    def di(p):
        for i, s in enumerate(simpul):
            if math.hypot(s[0] - p[0], s[1] - p[1]) < 46: return i
        simpul.append([float(p[0]), float(p[1])]); return len(simpul) - 1
    for i in range(len(G)):
        for j in range(len(G)):
            if i == j: continue
            A, B = G[i][3], G[j][3]
            if A[:, 0].min() > B[:, 0].max() + 90 or B[:, 0].min() > A[:, 0].max() + 90 or A[:, 1].min() > B[:, 1].max() + 90 or B[:, 1].min() > A[:, 1].max() + 90: continue
            D = np.hypot(A[:, None, 0] - B[None, :, 0], A[:, None, 1] - B[None, :, 1])
            for k in (0, len(A) - 1):                                          # ujung A bertemu badan B
                b = int(D[k].argmin())
                if D[k, b] < 74: s = di(B[b]); tanda[i].append((k, s)); tanda[j].append((b, s))
            if i < j:                                                          # saling potong
                q = np.nonzero(D.min(1) < 5)[0]
                for g in np.split(q, np.nonzero(np.diff(q) > 6)[0] + 1):
                    if len(g): k = int(g[D[g].min(1).argmin()]); b = int(D[k].argmin()); s = di(B[b]); tanda[i].append((k, s)); tanda[j].append((b, s))
    ruas = []; jb = (jemb['x0'] * T, jemb['x1'] * T + T)
    for (nm, tp, hw, P), td in zip(G, tanda):
        td = sorted(set(td)); ks = [k for k, _ in td]
        if not any(k < 12 for k in ks): td.insert(0, (0, di(P[0])))
        if not any(k > len(P) - 13 for k in ks): td.append((len(P) - 1, di(P[-1])))
        for (a, s), (b, u) in zip(td, td[1:]):
            if s == u and b - a < 30: continue
            Q = [simpul[s]] + [[float(x), float(y)] for x, y in P[a + 7:max(a + 7, b - 6):7]] + [simpul[u]]
            ruas.append([s, u, tp if nm != 'jejak' else 'kaki', hw, [[round(x), round(y)] for x, y in Q], int(nm == 'utama' and min(q[0] for q in Q) < jb[0] and max(q[0] for q in Q) > jb[1])])
    return [[round(x), round(y)] for x, y in simpul], ruas


# ---------------------------------------------------------------- medan satu jendela
def medan(ox, oy, w, h):
    B = Bumi(w, h, ox, oy); yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); xx += ox; yy += oy; tx, ty = xx / T, yy / T; g = B.gel / 7; x1 = np.arange(w, dtype=np.float32) + ox
    D = np.empty((h, w), np.float32)
    for j in range(h): y = (j + oy) / T; D[j] = np.abs(x1 - sungai_x(y) * T) - sungai_w(y) * T
    LX = laut_x((np.arange(h, dtype=np.float32) + oy) / T)[:, None] * T; D = np.minimum(D, LX - xx + B.gel * .9)
    dk = np.full((h, w), 1e4, np.float32); buang = np.zeros_like(dk); s_ = np.zeros_like(dk)
    for P in GARIS_KALI:
        if B.kena(P[:, 0].min(), P[:, 1].min(), P[:, 0].max(), P[:, 1].max(), 100): jejak(dk, buang, s_, P - np.array([ox, oy], float), 90)
    D = np.minimum(D, dk - 34 - 8 * np.sin(s_ / 170)) + B.gel * .55
    for jn, cx, cy, rx, ry in KOLAM:
        if not B.kena((cx - rx) * T, (cy - ry) * T, (cx + rx) * T, (cy + ry) * T, 80): continue
        if jn == 'kotak': D = np.minimum(D, bulat(xx, yy, (cx - rx) * T, (cy - ry) * T, (cx + rx) * T, (cy + ry) * T, 12) + B.gel * .12)
        else: D = np.minimum(D, (np.hypot((tx - cx) / rx, (ty - cy) / ry) - 1) * min(rx, ry) * T + B.gel * .5)
    B.sungai = D; air = D < 0
    B.K[zona(tx, ty, g)] = HUTAN; pasir = (D < 26 + 30 * (B.n200 - .35)) & (B.n200 > .45); pasir |= (D < 90 + 60 * (B.n200 - .5)) & (ty + g > 138.5) & (tx + 1.6 * g > 78) & (tx < 140); pasir |= (D < 176 + 60 * (B.n200 - .5)) & (tx > 290) & (ty + g > 47) & (ty + g < 76); B.K[pasir] = PASIR
    for x0, y0, x1_, y1_, hanya in KEBUNAN:
        if B.kena(x0 * T, y0 * T, x1_ * T, y1_ * T, 60): B.bidang(x0, y0, x1_, y1_, KEBUN, 40, 1., hanya)
    B.lebar = []
    for nm, (tp, hw, gr) in JL.items():
        if any(B.kena(P[:, 0].min(), P[:, 1].min(), P[:, 0].max(), P[:, 1].max(), hw + 50) for P in GARIS_JALAN[nm]): B.jalan(nm, GARIS_JALAN[nm], hw + 44); B.lebar.append((nm, hw, tp))
    B.lebar.sort(key=lambda e: URUT.index(e[2]))
    for q in HALAMAN_:
        if B.kena(*[v * T for v in q], 60): B.bidang(*q, HALAMAN, 34, 1., (RUMPUT, HUTAN, PASIR))
    for x0, y0, x1_, y1_, b, r, gl in LANTAI:
        if B.kena(x0 * T, y0 * T, x1_ * T, y1_ * T, 60): B.bidang(x0, y0, x1_, y1_, b, r, gl, None)
    B.K[air] = AIR; P = np.zeros((h, w), bool)
    for cx, cy, rx, ry, gl in BUKIT: P |= ((tx - cx) / rx) ** 2 + ((ty - cy) / ry) ** 2 + (B.n60 - .5) * gl + (B.n18 - .5) * .1 < 1
    for cx, cy, ax, ay, bx, by, bts in TERAS: P |= (((tx - cx) / bx) ** 2 + ((ty - cy) / by) ** 2 + (B.n60 - .5) * .14 < 1) & (((tx - cx) / ax) ** 2 + ((ty - cy) / ay) ** 2 + (B.n60 - .5) * .2 + (B.n18 - .5) * .08 > 1) & (ty < bts)
    P &= ~air; jj = B.D['jejak'][0] if 'jejak' in B.D else np.full((h, w), 1e4, np.float32)
    B.ruas = RUAS; B.garis = GARIS; B.simpang = SIMPANG; return B, P, jj < 21, air, jj


def sel(m): h, w = m.shape; return m[:h // 16 * 16, :w // 16 * 16].reshape(h // 16, 16, w // 16, 16).mean((1, 3))
def _tebing(P, jj): yt = turun(P); b = ~P & (yt <= 34); b |= samping(P, 4) & ~P; return b & ~(jj < 20)


def tahap1(q):
    numba.set_num_threads(1); x, y, w, h = q; B, P, tangga, air, jj = medan(x - M, y - M, w + 2 * M, h + 2 * M); c = (slice(M, M + h), slice(M, M + w)); bibir = _tebing(P, jj)[c]; jl = np.full((h, w), 1e4, np.float32); sb = np.zeros((h // 16, w // 16), bool)
    for nm, hw, tp in B.lebar: d = B.D[nm][0][c]; jl = np.minimum(jl, d - hw); m = d < hw + {'aspal': 24, 'kota': 40}.get(tp, 14); sb |= m[4::16, 4::16] | m[12::16, 12::16] | m[4::16, 12::16] | m[12::16, 4::16]
    P = P[c]; sb |= (sel(air[c]) > .05) | (sel(bibir) > .02) | (sel(P) * (1 - sel(P)) > .03); return q, B.K[c][4::8, 4::8].copy(), np.clip(B.sungai[c][4::8, 4::8], -999, 9999).astype(np.int16), np.clip(jl[4::8, 4::8], -999, 9999).astype(np.int16), sb


def petak_sel(m):
    """Bidang benar menjadi sesedikit mungkin persegi [x, y, lebar, tinggi] dalam sel 16 px, supaya permainan tidak perlu memeriksa sel satu per satu."""
    m = m.copy(); out = []; hh, ww = m.shape
    for y in range(hh):
        x = 0
        while x < ww:
            if not m[y, x]: x += 1; continue
            n = 1
            while x + n < ww and m[y, x + n]: n += 1
            t = 1
            while y + t < hh and m[y + t, x:x + n].all(): t += 1
            m[y:y + t, x:x + n] = False; out.append([x + PX // 16, y + PY // 16, n, t]); x += n
    return out


MUKA = {RUMPUT: 'r', KERING: 'r', HUTAN: 'h', KEBUN: 'k', JALAN: 't', LUMPUR: 'l', SETAPAK: 's', HALAMAN: 'y', ASPAL: 'a', PAVING: 'b', BETON: 'b', SAWAH: 'p', PEMATANG: 'p', PASIR: 'i', AIR: 'w', TEBING: 'r', KERIKIL: 'u', DASAR: 'u'}


def tahap3(q):
    numba.set_num_threads(1); x, y, w, h = q; B, P, tangga, air, jj = medan(x - M, y - M, w + 2 * M, h + 2 * M); c = (slice(M, M + h), slice(M, M + w)); bibir = _tebing(P, jj)[c]
    img = B.lukis(P, tangga, TITIK, PELEPAH, PLOT, tapak, pohon_bayang)[c].copy(); K = B.K[c]; a = img[..., 3].astype(int); img[..., 3] = np.where(a > 250, 255, np.where(a > 200, 201 + (a - 201) // 7 * 7, np.where(a >= 170, a // 5 * 5, 100 + (a - 100) // 6 * 6)))      # alfa bertingkat: gambar jauh lebih kecil
    air = air[c]; tebing = sel(bibir) > .30
    kd = np.array([ord(MUKA[i]) for i in range(18)], np.uint8)[K]; hh, ww = h // 16, w // 16; blk = kd.reshape(hh, 16, ww, 16).transpose(0, 2, 1, 3).reshape(hh, ww, 256); m16 = np.zeros((hh, ww), np.uint8); best = np.zeros_like(m16, int)
    for ch in 'rhktlsyabpiu': n = (blk == ord(ch)).sum(-1); k = n > best; best[k] = n[k]; m16[k] = ord(ch)
    for nm, hw, tp in B.lebar:
        if tp not in ('setapak', 'kota', 'aspal'): k = sel((B.D[nm][0][c] < hw) & ~air) > .5; g_ = k & ~np.isin(m16, [ord(v) for v in 'alub']); m16[g_] = ord('t')
        elif tp != 'setapak': k = sel((B.D[nm][0][c] < hw) & ~air) > .5; m16[k & (m16 != ord('u'))] = ord('a')
    for rx, ry, r, jenis in B.ruas:
        yy_, xx_ = np.mgrid[0:hh, 0:ww]; k = (np.hypot(xx_ * 16 + 8 + x - rx * 32, yy_ * 16 + 8 + y - ry * 32) < r * .86) & np.isin(m16, [ord(v) for v in 'tau']); m16[k] = ord('l' if jenis == 'lumpur' else 'u')
    wr = sel(air) > .42; m16[wr] = ord('w'); m16[tebing & ~wr] = ord('x'); uk = 0
    for j in range(math.ceil(h / N)):
        for i in range(math.ceil(w / N)): f = f'{sys.argv[1]}/bumi/{(x - PX) // N + i}_{(y - PY) // N + j}.png'; Image.fromarray(np.ascontiguousarray(img[j * N:(j + 1) * N, i * N:(i + 1) * N]), 'RGBA').save(f, compress_level=9); uk += os.path.getsize(f)
    k = img[..., :3].astype(np.float32); k[air] = rgb('3f7f8c'); hx = K == HUTAN; k[hx] = k[hx] * .5 + np.array(rgb('24503a')) * .5; return q, m16, k.reshape(hh, 16, ww, 16, 3).mean((1, 3)), uk


if __name__ == '__main__':
    t0 = time.time(); simpul, ruas = jaringan(); drj = [0] * len(simpul)
    for a, b, tp, hw, *_ in ruas:
        for s in (a, b): drj[s] += 1
    SIMPANG = [(*simpul[i], 1.45 * max(r[3] for r in ruas if i in r[:2])) for i in range(len(simpul)) if drj[i] > 2]
    KAKI = get_context('fork')
    with KAKI.Pool(4) as pool: hasil = pool.map(tahap1, JENDELA, 1)
    K8, D8, J8 = np.zeros((H // 8, W // 8), np.uint8), np.zeros((H // 8, W // 8), np.int16), np.zeros((H // 8, W // 8), np.int16)
    for (x, y, w, h), k, d, j, sb in hasil: s = (slice((y - PY) // 8, (y - PY + h) // 8), slice((x - PX) // 8, (x - PX + w) // 8)); K8[s], D8[s], J8[s] = k, d, j; sibuk[(y - PY) // 16:(y - PY + h) // 16, (x - PX) // 16:(x - PX + w) // 16] |= sb
    C8.update(K=K8, D=D8, J=J8); print('medan', round(time.time() - t0, 1), 'simpul', len(simpul), 'ruas', len(ruas))
    # titian di atas kali
    for xc, ya, yb in TITIAN:
        ym = [y / 4 for y in range(int(ya * 4), int(yb * 4)) if c8('D', xc, y / 4) < 8]; y0, y1 = min(ym) - .5, max(ym) + .9; buka.append(titian(xc, y0, int(math.ceil(y1 - y0))))
    # ------------------------------------------------------------ tumbuhan
    kisi = {}
    def jauh(x, y, d): a, b = int(x // 4), int(y // 4); return all((u - x) ** 2 + (v - y) ** 2 > d * d for i in range(a - 1, a + 2) for j in range(b - 1, b + 2) for u, v in kisi.get((i, j), ()))
    def taruh(x, y): kisi.setdefault((int(x // 4), int(y // 4)), []).append((x, y))
    def bebas(x, y, r=0): i, j = int((x - X0) * 2), int((y - Y0) * 2); return r <= i < WT * 2 - r and 5 <= j < HT * 2 - r and not sibuk[j - r:j + r + 1, i - r:i + r + 1].any()
    bhn = lambda x, y: c8('K', x, y)
    def pohon(n, x, y, sol=(14, 9), r=22): obj(n, x, y, sol); taruh(x, y); pohon_bayang.append((x * T, y * T, r))
    tk = {}
    for q in tinggi: [tk.setdefault((i, j), []).append(q) for i in range(int(q[0] // 256), int((q[0] + q[2]) // 256) + 1) for j in range(int(q[1] // 256), int((q[1] + q[3]) // 256) + 1)]
    def tutup_bangunan(x, y, n):
        """Tajuk tidak boleh menutupi pintu dan papan nama."""
        r = REC['obj/' + n]; a, b, c, d = x * T + r[5] + 14, y * T + r[6] + 10, x * T + r[5] + r[3] - 14, y * T + r[6] + r[4] * .62
        return any(a < q[0] + q[2] and c > q[0] and b < q[1] + q[3] and d > q[1] + q[3] * .35 for i in range(int(a // 256), int(c // 256) + 1) for j in range(int(b // 256), int(d // 256) + 1) for q in tk.get((i, j), ()))
    inti = 0
    for x0, y0, nx, ny in INTI:
        for r in range(ny):
            for c in range(nx):
                x, y = x0 + (c + .5 * (r % 2)) * 3.5, y0 + r * DY / T
                if not (X0 + 1.5 < x < X1 - 1.5 and 3 < y < Y1 - 1) or c8('D', x, y) < 60 or c8('J', x, y) < 34 or bhn(x, y) != KEBUN: continue
                k = rnd.random(); objs.append([f"sawit/produktif/normal/{rnd.choice((0, 2, 2, 1))}{'b' if k < .5 else ''}", round(x * T), round(y * T), 0]); padat(x * T - 8, y * T - 8, 16, 9); taruh(x, y); TITIK.append([x * T, y * T]); inti += 1
    for r in range(5):                                          # karet warga: larikan rapi di antara desa dan sungai
        for c in range(3):
            x, y = 88.4 + c * 2.3 + rnd.uniform(-.15, .15), 25.6 + r * 1.95
            if bebas(x, y): pohon(f'pohon_karet{rnd.randrange(3)}', x, y, (10, 7), 14)
    for x, y, n in POHON: pohon(n, x, y)
    def sebar(n, uji, jenis, d, x0=X0 + 1, y0=2.6, x1=X1 - 1, y1=Y1 - .6, r=1, sol=(14, 9), rb=22, kecil=False):
        k = 0
        for _ in range(n):
            x, y = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
            if not bebas(x, y, r) or not uji(x, y) or not jauh(x, y, d): continue
            nm = rnd.choice(jenis)
            if not kecil and tutup_bangunan(x, y, nm): continue
            if kecil: obj(nm, x, y, sol(nm) if callable(sol) else sol); taruh(x, y)
            else: pohon(nm, x, y, sol, rb)
            k += 1
        return k
    dH = lambda x, y: bhn(x, y) == HUTAN; dekat = lambda x, y: 14 < c8('D', x, y) < 150 and not pantai_(x, y) and bhn(x, y) != KEBUN; padang = lambda x, y: bhn(x, y) in (RUMPUT, KERING); kota_ = lambda x, y: 160 < x < 303 and 9 < y < 104; pantai_ = lambda x, y: x > 296 and 34 < y < 78
    tepi_ = lambda x, y: padang(x, y) and not kota_(x, y) and (x < X0 + 5 or y > Y1 - 3 or x > X1 - 5 or 26 < y < 31 or (y < 30 and x > 100))
    sebar(79000, dH, ['pohon_hutan0', 'pohon_hutan1', 'pohon_hutan2', 'pohon_hutan3', 'pohon_ulin0', 'pohon_ulin1', 'pohon_ulin2', 'pohon_meranti0', 'pohon_meranti1', 'pohon_meranti2', 'pohon_jengkol0', 'pohon_mati0'], 1.84)
    sebar(9000, lambda x, y: dekat(x, y) and x > 262 and y > 100, ['pohon_nipah0', 'pohon_nipah1', 'pohon_nipah0', 'pohon_mati0'], 2.0, x0=262, y0=100, sol=(20, 9))
    sebar(2600, dekat, ['bambu0', 'bambu1', 'pohon_nipah0', 'pohon_nipah1', 'pohon_hutan2', 'pohon_nipah0'], 3.4, sol=(26, 9)); sebar(4200, tepi_, ['pohon_hutan0', 'pohon_hutan3', 'pohon_jengkol1', 'pohon_ulin1', 'pohon_mangga0', 'pohon_karet0'], 2.5)
    sebar(3300, padang, ['pohon_mangga0', 'pohon_mangga1', 'pohon_rambutan0', 'pohon_rambutan1', 'pohon_kelapa0', 'pohon_kelapa1', 'pisang0', 'pisang1', 'pisang0', 'pohon_jengkol0', 'pohon_jengkol1', 'pohon_pinang0', 'pohon_hutan1'], 4.6, r=2)
    K_ = lambda n: (22, 9) if n.startswith('batu') and n != 'batu0' else ((64, 9) if n == 'kayu_rebah' else None)
    sebar(40700, dH, ['pakis0', 'pakis1', 'pakis1', 'keladi0', 'keladi1', 'semak1', 'semak0', 'batu1', 'batu2', 'rumput0', 'kayu_rebah', 'pakis0', 'semak_bunga2'], 1.12, kecil=True, sol=K_)
    sebar(6000, dekat, ['ilalang0', 'keladi0', 'keladi1', 'rumput0', 'batu0', 'batu1', 'semak2', 'ilalang1', 'rumput1'], 1.2, kecil=True, sol=K_, r=0)
    sebar(27100, padang, ['semak0', 'semak2', 'semak3', 'semak_bunga0', 'semak_bunga1', 'semak_bunga3', 'ilalang0', 'ilalang1', 'rumput0', 'rumput1', 'rumput1', 'batu0', 'batu3', 'pakis0'], 1.6, kecil=True, sol=K_, r=0)
    for b in bld:                                               # tanaman hias di depan rumah
        if b['id'].startswith('rumah') or b['id'] in ('penyuluh', 'surau', 'balai', 'kantor_kab', 'puskesmas', 'masjid', 'konservasi'):
            a = INFO[b['sprite']]['tapak']
            for x in range(a[0] + 12, a[1] - 8, 24):
                if abs(b['x'] + x - b['pintu'][0]) > 34 and rnd.random() < .62: objs.append([rnd.choice(('semak_bunga0', 'semak_bunga1', 'semak_bunga2', 'semak_bunga3', 'keladi0', 'semak2')), b['x'] + x, b['y'] + INFO[b['sprite']]['muka'] + rnd.randrange(3, 7), 0])
    import wilayah; wilayah.susulan()
    padat(PX, PY, W, 44); padat(PX, PY + H - 22, W, 22); padat(PX, PY, 26, H); padat(PX + W - 26, PY, 26, H); print('benda', len(objs), 'padat', len(solids), 'titik', sum(len(p['titik']) for p in petak), 'inti', inti, round(time.time() - t0, 1))
    # ------------------------------------------------------------ lukis
    os.makedirs(sys.argv[1] + '/bumi', exist_ok=True); muka = np.zeros((H // 16, W // 16), np.uint8); mini = np.zeros((H // 16, W // 16, 3), np.float32)
    with KAKI.Pool(4) as pool: hasil = pool.map(tahap3, JENDELA, 1)
    for (x, y, w, h), m, k, _ in hasil: s = (slice((y - PY) // 16, (y - PY + h) // 16), slice((x - PX) // 16, (x - PX + w) // 16)); muka[s] = m; mini[s] = k
    muka[:3][muka[:3] == ord('x')] = ord('h'); print('bumi MB', round(sum(q[3] for q in hasil) / 1e6, 1), round(time.time() - t0, 1)); px = lambda q: [round(v * T) for v in q]
    kode = lambda t: np.isin(muka, [ord(c) for c in t])
    data = dict(x0=X0, y0=Y0, w=WT, h=HT, muka=[bytes(r).decode() for r in muka], buntu=petak_sel(kode('wx')), jalur=petak_sel(kode('abtlsuy')), benda=objs, padat=solids, bangunan=bld, asap=[[b['x'] + q[0], b['y'] + q[1], b['id']] for b in bld for q in asap[b['id']]], petak=petak, lot=lots, lampu=lamps, jembatan=jemb, buka=buka, pompa=[[round(x * T), round(y * T)] for x, y in POMPA], proyek=[[round(x * T), round(y * T), n] for x, y, n in PROYEK], bedeng=[[i, round(x * T), round(y * T)] for i, x, y in BEDENG], dermaga=[[int(x), int(y)] for x, y in dermaga], tambat=tambat, tempat={k: px(v) for k, v in tempat.items()}, area={k: [round(a * T), round(b * T), round((c - a) * T), round((d - b) * T)] for k, (a, b, c, d) in area.items()}, parkir={k: [round(v[0] * T), round(v[1] * T), v[2]] for k, v in parkir.items()}, kabel=kabel, hutan=hutan, sampah=sampah, sempadan=sempadan,
                rute={nm: [[[round(float(a)), round(float(b))] for a, b in q[::14]] + [[round(float(q[-1][0])), round(float(q[-1][1]))]] for q in G] for nm, G in GARIS_JALAN.items()}, jaringan=dict(simpul=simpul, ruas=ruas), sungai=[[round(sungai_x(y) * T), round(sungai_w(y) * T)] for y in range(0, Y1 + 1, 2)], wilayah=[dict(nama=n, suasana=SUASANA.get(n, 'desa'), rect=[round(a * T), round(b * T), round((c - a) * T), round((d - b) * T)]) for n, a, b, c, d in WIL])
    json.dump(data, open(sys.argv[2], 'w'), separators=(',', ':'), ensure_ascii=False); print('map.json KB', os.path.getsize(sys.argv[2]) // 1024)
    for a, b, c, d in tapak: mini[int((b - PY) // 16) - 1:int((d - PY) // 16) + 1, int((a - PX) // 16):int((c - PX) // 16) + 1] = rgb('b0503a')
    Image.fromarray(np.clip(mini * 1.06, 0, 255).astype(np.uint8)).save(sys.argv[1] + '/peta.png')
    ada = {(i, j) for i in range(math.ceil(W / N)) for j in range(math.ceil(H / N))}; print('selesai', len(ada), 'potongan', round(time.time() - t0, 1), 'detik')
