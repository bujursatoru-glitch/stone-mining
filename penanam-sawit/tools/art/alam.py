"""Tumbuhan Kalimantan: sawit per tahap dan mutasi, pohon hutan, pohon kampung, semak, dan batu."""
from bangunan import *
import palms as lama

HIJAU = {'hutan': ramp('0f2a24 1a4032 2a5a3c 417848 67995a 93b86c'), 'tua': ramp('0d2623 163a33 235043 356a50 528763 7da77a'), 'muda': ramp('1f3d22 33592b 4f7a36 74a045 a0c25e c9dd86'), 'kuning': ramp('3a3f1c 5a5c26 82803a aba44e cfc66c e9e299'), 'zaitun': ramp('26301b 3c4a26 596a34 7d8c48 a5b066 ccd08d'), 'bambu': ramp('2c4420 47662a 6b8c38 96b04e c1cf74 e2e6a0')}
KULITKAYU = {'coklat': Bahan(ramp('2a1c16 44301f 64492f 876744 ac8b60'), lambda u, v, x, y, z: np.where(np.mod(np.floor(u * 11) + np.floor(v / 5), 3) < 1, -.8, .2)), 'abu': Bahan(ramp('3a3833 5a574e 7f7a6c a49d8a c7bfa8'), lambda u, v, x, y, z: np.where(np.sin(u * 40 + v * .35) > .55, -.8, np.where(np.mod(v, 13) < 1, -.5, .1))), 'pucat': Bahan(ramp('4a463d 6f6a5c 979080 bbb39d dad2ba'), lambda u, v, x, y, z: np.where(np.sin(u * 30 + v * .2) > .6, -.7, .1))}
DAUNB = {k: Bahan(v, None, .1, 1.0) for k, v in HIJAU.items()}


def pelepah(g, o, az, naik, L, b, rn, helai=.30, tebal=1.5, lengkung=1.0, tulang=None, rapat=2.0, lipat=.55):
    """Satu pelepah melengkung 3D dengan anak daun di dua sisi. az = arah, naik = sudut pangkal (radian)."""
    n = max(6, int(L / rapat)); H = np.array([math.cos(az), math.sin(az), 0.]); S = np.array([-math.sin(az), math.cos(az), 0.]); Z = np.array([0, 0, 1.]); p = np.asarray(o, float); a = naik; st = L / n; P = [p]
    for i in range(n): a -= lengkung * (1.9 * naik + 1.0) / n * (.35 + 1.3 * i / n); p = p + (H * math.cos(a) + Z * math.sin(a)) * st; P.append(p)
    T = []; N = []; F = []; U = []
    for s in (-1, 1):
        for i in range(max(1, int(n * .14)), n + 1):
            t = i / n; q = P[i]; d = P[i] - P[i - 1]; d /= np.linalg.norm(d); ll = L * helai * max(.12, math.sin(math.pi * min(1, .16 + t * .80))) ** .8 * rn.uniform(.86, 1.1); up = np.cross(d, S) * -1; up = up if up[2] > 0 else -up
            e = S * s * .80 + d * .62 + up * rn.uniform(.05, .3); e /= np.linalg.norm(e); m = q + e * ll * .55; c = q + e * ll * .96 - Z * ll * lipat; w = d * tebal * .5
            k = len(T); T += [q - w, q + w, m + w * .9, m - w * .9, c]; nn = up * .85 + S * s * .35 + Z * .2; nn /= np.linalg.norm(nn); N += [nn] * 4 + [nn * .7 + S * s * .5]; U += [(t, 0), (t, 0), (t, .55), (t, .55), (t, 1)]; F += [(k, k + 1, k + 2), (k, k + 2, k + 3), (k + 3, k + 2, k + 4)]
    g.bagian(); N = np.array(N); N /= np.linalg.norm(N, axis=1, keepdims=True); g._add(np.array(T), N, np.array(U, float), np.array(F), b)
    if tulang is not None:
        for i in range(0, n, 2): g.kapsul(P[i], P[min(n, i + 2)], .95 * (1 - .6 * i / n), .95 * (1 - .6 * min(n, i + 2) / n), tulang, 5)
    return P


# ------------------------------------------------------------------ sawit
TAHAP = lama.STAGES
SPEK = {'bibit': (0, 11, 5, 0), 'kecambah': (0, 20, 8, 0), 'muda': (3, 38, 15, 0), 'berkembang': (18, 52, 21, 13), 'dewasa': (38, 60, 26, 15), 'produktif': (58, 64, 30, 16), 'tua': (92, 52, 22, 12.5)}   # tinggi batang, panjang pelepah, jumlah, tebal
RSAWIT = ramp('0f2d25 1a4632 296238 418148 6ea553 a3c869'); RTUA = ramp('24331f 3a4c27 586a30 808a42 aaab5a d3cc80'); RKERING = ramp('3a2f1a 5a4a26 80703a a8964e cdbb70 e9dc9c')
RMENTAH = ramp('120f16 211a24 35293a 4f3a4a 74525c 9c7672')


def _tx_daun(u, v, x, y, z): return np.where(v < .10, .9, np.where(v > .8, -.55, 0)) + np.where(np.floor(u * 30).astype(int) % 3 == 0, .35, -.12)


def _tx_batang(u, v, x, y, z):
    a = np.mod(u * 7 + v / 7., 1); b = np.mod(-u * 7 + v / 7., 1); return np.where((a < .16) | (b < .16), -1.4, np.where((a > .5) & (b < .5), .7, 0))


def buah(rp_): return Bahan(rp_, lambda u, v, x, y, z: np.where((np.floor(u * 15).astype(int) + np.floor(v * 9).astype(int)) % 2 == 0, .85, -.8), .25)


def sawit(tahap, mut='normal', isi=0, benih=0, kering=False):
    """isi: 0 kosong, 1 mentah, 2 matang."""
    tb, L, n, w = SPEK[tahap]; rn = random.Random(benih * 131 + TAHAP.index(tahap) * 17 + 5); g = Bentuk(); fr, fu = lama.MUT[mut]
    if mut == 'normal': fr = RKERING if kering == 2 else ([mix(a, b, .55) for a, b in zip(RSAWIT, RKERING)] if kering else (RTUA if tahap == 'tua' else RSAWIT)); fu = R_BUAH
    bd = [Bahan(fr, _tx_daun, d * .28) for d in (-1, 0, 1)] if fr else None; tl = Bahan([mix(c, (214, 206, 120), .35) for c in (fr or RSAWIT)], dasar=.5)
    if mut == 'giant': L *= 1.08; tb *= 1.05
    if tahap in ('bibit', 'kecambah', 'muda'): g.bagian(); g.elips((0, 0, .2), (7 + tb * 2.2 if tahap == 'muda' else 6.5 + (tahap == 'kecambah') * 3, 5 + tb, 2.2), Bahan(RP['soil'], dasar=-.2))
    else:
        g.bagian(); bt = Bahan(ramp('241812 3c281c 5b402b 80603f a7865a') if tahap != 'tua' else ramp('302b26 4b443b 6d6455 938872 b9ad92'), _tx_batang if tahap != 'tua' else (lambda u, v, x, y, z: np.where(np.mod(v + np.sin(u * 6.3) * 1.2, 6) < 1.3, -1.1, .15)))
        if mut == 'ancient': bt = Bahan(ramp('26241e 403c2f 646049 908a68 c2b98c'), _tx_batang)
        ln = rn.uniform(-.05, .05); g.loft([(np.array([ln * z_, 0, z_]), np.eye(3), r_, r_) for z_, r_ in ((0, w * .66), (3, w * .56), (tb * .4, w * .50), (tb * .8, w * .54), (tb + 3, w * .62))], bt, 16); g.elips((ln * tb, 0, tb + 3), (w * .58, w * .58, 5), bt)
        for i in range(int(tb / 7) if tahap != 'tua' else 0):        # sisa pangkal pelepah
            a = i * 2.4 + rn.random(); z_ = tb * .25 + i * 6; c = np.array([math.cos(a) * w * .5, math.sin(a) * w * .5, z_]); z_ < tb and g.kapsul(c, c + np.array([math.cos(a) * 2.4, math.sin(a) * 2.4, 3.4]), 1.7, 1.2, bt, 6)
    o = np.array([0, 0, tb + 3.5]) if tb else np.array([0, 0, 1.5])
    tul = Bahan([mix(c, (170, 140, 60), .3) for c in (fr or RSAWIT)], dasar=.4)
    for i in range(n):
        t = (i + .5) / n; az = i * 2.39996 + rn.uniform(-.12, .12); naik = (1.32 - 1.42 * t ** 1.15) if tb > 10 else (1.36 - 1.0 * t); l = L * (.62 + .42 * min(1, t * 1.5)) * rn.uniform(.93, 1.05)
        if tb > 10 and math.sin(az) < -.42:             # pelepah depan dipangkas (kastrasi), tandan terlihat dari jalan panen
            if naik < .62 or (math.sin(az) < -.80 and naik < .95): continue
            l *= .62 if math.sin(az) >= -.80 else .40
        b = bd[0 if t > .72 else (2 if t < .30 else 1)] if bd else None
        if mut == 'rainbow': h_ = lama.HUES[int((az % TAU) / TAU * 6) % 6]; b = Bahan([RSAWIT[0], mix(RSAWIT[1], h_[0], .55), mix(RSAWIT[2], h_[1], .7), h_[1], h_[2], h_[3]], _tx_daun)
        pelepah(g, o + np.array([math.cos(az), math.sin(az), 0]) * (w * .28), az, naik, l, b, rn, .31 if tb else .36, 1.7 if tb else 1.5, 1.0 if tahap != 'tua' else 1.2, tul, 2.1)
    if tahap in ('dewasa', 'produktif', 'tua') and isi:
        k = {'dewasa': 3, 'produktif': 5, 'tua': 3}[tahap]; r = {'dewasa': 6.4, 'produktif': 7.6, 'tua': 5.8}[tahap] * (.80 if isi == 1 else 1) * (1.34 if mut == 'giant' else 1)
        for i in range(k):
            a = -math.pi / 2 + (i - (k - 1) / 2) * (.72 if k > 3 else .85); c = np.array([math.cos(a) * (w * .60 + r * .62), math.sin(a) * (w * .60 + r * .62), tb - 1.5 - (i % 2) * 4.2 - r * .45]); hue = lama.HUES[(i * 2) % 6]; ru = RMENTAH if isi == 1 else (fu or [hue[0], *hue, lama.HUES[(i * 2 + 1) % 6][3]])
            g.bagian(); g.elips(c, (r, r * .9, r * 1.08), buah(ru), rz(i * 1.3), 18, 11)
    h = rupa(g, 190, 220, 95, 176, tajam=2.4, garis=False, pitch=math.radians(26)); rapih(h)
    if mut == 'crystal': kristal(h.cv, rn)
    garis_luar(h.cv, g, h.I, .34); return h.cv


R_BUAH = ramp('3a1012 6e1c18 aa331c da5b22 f49a38 fdd176')


def rapih(h):
    m = h.I >= 0; q = np.pad(m, 1).astype(int); k = q[:-2, 1:-1] + q[2:, 1:-1] + q[1:-1, :-2] + q[1:-1, 2:]; h.I[m & (k == 0)] = -1; A = h.cv.arr(); A[h.I < 0] = 0; h.cv.setarr(A)


def kristal(cv, rn):
    A = cv.arr(); ys, xs = np.where((A[..., 3] > 0)); lim = ys.min() + (ys.max() - ys.min()) * .55
    for _ in range(26):
        k = rn.randrange(len(xs)); x, y = int(xs[k]), int(ys[k])
        if y < lim: [cv.px(x, y - d, (255, 255, 255)) for d in range(3)]; cv.px(x + 1, y - 1, rgb('c8f2fa')); cv.px(x - 1, y - 1, rgb('c8f2fa'))


def tunggul_sawit():
    g = Bentuk(); g.bagian(); bt = Bahan(ramp('302b26 4b443b 6d6455 938872 b9ad92'), _tx_batang); g.silinder((0, 0, 0), (0, 0, 11), 8, bt, 18, Bahan(ramp('7a5c3a 9c7a4e c09a66 dcbd88 f0dcae'), lambda u, v, x, y, z: np.where(np.mod(np.hypot(u, v), 2.6) < 1, -.9, .2))); rn = random.Random(3)
    for i in range(6): pelepah(g, (13, -2, 1), i * 1.05, 1.0, 15, Bahan(RSAWIT, _tx_daun), rn, .34, 1.4)
    return rupa(g, 120, 100, 60, 70, pitch=math.radians(26)).cv


# ------------------------------------------------------------------ pohon hutan dan kampung
def tajuk(g, pts, b, rn, r=1.):
    for x, y, z, rr, k in pts: g.bagian(); g.elips((x, y, z), (rr * r, rr * .92 * r, rr * k * r), b, rz(rn.uniform(0, 3)), 18, 11)


def pohon(jenis, benih=0):
    rn = random.Random(benih * 97 + sum(map(ord, jenis))); g = Bentuk(); j = lambda a, b: rn.uniform(a, b); ds = []; W, H, OX, OY = 220, 260, 110, 220
    if jenis == 'meranti':          # pohon menjulang: batang pucat tinggi, tajuk payung
        t = j(118, 138); k = KULITKAYU['pucat']; lx = j(-6, 6); g.bagian(); g.loft([(np.array([lx * (z / t) ** 2, 0, z]), np.eye(3), r, r) for z, r in ((0, 8), (6, 6.2), (t * .5, 5), (t, 3.8))], k, 14)
        for i in range(5): a = i * TAU / 5 + .3; g.bagian(); g.segi([(math.cos(a) * 14, math.sin(a) * 14, 0), (math.cos(a) * 4, math.sin(a) * 4, 0), (math.cos(a) * 4.6, math.sin(a) * 4.6, 19)], k)
        b = DAUNB['hutan']; ds = [b]; P = []
        for i in range(9): a = i * 2.4; r = 30 * math.sqrt((i + .3) / 9); P.append((lx + math.cos(a) * r, math.sin(a) * r, t + 7 - r * .28 + j(-3, 4), j(14, 19), .62))
        for x, y, z, _, _ in P[::2]: g.bagian(); g.kapsul((lx * .8, 0, t * .80), (x * .8, y * .8, z - 6), 2.2, 1.2, k, 6)
        tajuk(g, P, b, rn)
    elif jenis in ('ulin', 'rimbun', 'mangga', 'rambutan', 'jengkol', 'karet'):
        spek = dict(ulin=(52, 'tua', 'coklat', 25, 1.05), rimbun=(44, 'hutan', 'coklat', 30, .82), mangga=(30, 'muda', 'coklat', 29, .86), rambutan=(26, 'zaitun', 'coklat', 26, .9), jengkol=(48, 'muda', 'abu', 23, .72), karet=(62, 'kuning' if benih % 3 == 2 else 'muda', 'abu', 18, .9))[jenis]; t, dn, kk, R0, pip = spek; t *= j(.92, 1.1); k = KULITKAYU[kk]; b = DAUNB[dn]; ds = [b]; lx = j(-5, 5)
        rb = 5.4 if jenis != 'karet' else 3.6; g.bagian(); g.loft([(np.array([lx * (z / t) ** 1.6, 0, z]), np.eye(3), r, r) for z, r in ((0, rb * 1.5), (5, rb * 1.08), (t * .6, rb * .86), (t, rb * .7))], k, 12)
        m = 11 if jenis != 'karet' else 8; P = []
        for i in range(m): a = i * 2.4 + j(-.2, .2); q = (i + .5) / m; r = R0 * math.sqrt(q) * 1.05; P.append((lx + math.cos(a) * r, math.sin(a) * r * .9, t + R0 * pip * (1.02 - q * 1.25) + j(-3, 3), R0 * j(.46, .60), pip * j(.88, 1.05)))
        P.append((lx, 0, t + R0 * pip * .30, R0 * .74, pip))
        for x, y, z, _, _ in P[2:m:3]: g.bagian(); g.kapsul((lx * .7, 0, t * .72), (x * .75, y * .75, z - 6), 2.2, 1.2, k, 6)
        tajuk(g, P, b, rn)
        if jenis == 'karet': g.bagian(); g.kotak((-1, -4.4, 20), (4, 1, 8), Bahan(ramp('b89a68 d9c08e efe0b8 fbf4dc ffffff'))); g.silinder((0, -5.4, 12), (0, -5.4, 16), 2.4, HITAM, 8, Bahan(ramp('e8e8e0 f4f4ee ffffff ffffff ffffff')))
    elif jenis == 'pisang':
        b = Bahan(HIJAU['muda'], lambda u, v, x, y, z: np.where(np.abs(u) < .10, 1.2, np.where(np.floor(v * 16).astype(int) % 3 == 0, -.5, .1)), .15)
        for q, (bx, by, s) in enumerate(((0, 0, 1.), (13, 5, .74), (-12, 7, .62))[:2 + benih % 2]):
            t = 40 * s; g.bagian(); g.loft([(np.array([bx, by, z]), np.eye(3), r * s, r * s) for z, r in ((0, 4.8), (t * .5, 4), (t, 2.6))], Bahan(ramp('43512a 647038 8b944d b1b36c d2d095'), lambda u, v, x, y, z: np.where(np.mod(np.floor(u * 9), 2) < 1, -.4, .2)), 10)
            for i in range(8):
                az = i * 2.4 + q; L = 33 * s * j(.9, 1.1); up = 1.25 - i * .12; P = [np.array([bx, by, t])]; a = up
                for z in range(8): a -= .26; P.append(P[-1] + np.array([math.cos(az) * math.cos(a), math.sin(az) * math.cos(a), math.sin(a)]) * L / 8)
                S = np.array([-math.sin(az), math.cos(az), 0]); T = []; U = []; F = []; N = []
                for z, p in enumerate(P): w_ = 6.2 * s * math.sin(math.pi * min(1, .10 + z / 8 * .88)) ** .6; [T.append(p + S * e * w_ - np.array([0, 0, abs(e) * w_ * .4])) or U.append((e, z / 8)) or N.append(np.array([S[0] * e * .5, S[1] * e * .5, 1.]) / math.hypot(1, .5 * e)) for e in (-1, 0, 1)]
                for z in range(8): e = z * 3; F += [(e, e + 1, e + 3), (e + 1, e + 4, e + 3), (e + 1, e + 2, e + 4), (e + 2, e + 5, e + 4)]
                g.bagian(); g._add(np.array(T), np.array(N), np.array(U, float), np.array(F), b)
            if q == 0:
                g.bagian(); g.kapsul((bx, by - 3, t - 2), (bx + 1, by - 10, t - 6), 1, .8, b, 6)
                for z in range(3): g.bagian(); g.putar([(0, 3.4), (3.6, 4), (4.4, 3)], (bx + 1, by - 10, t - 11 - z * 4), (0, 0, 1), Bahan(ramp('6a6a20 94902c c4b83c e4d85c f6f09a'), lambda u, v, x, y, z: np.where(np.floor(u * 10).astype(int) % 2 == 0, .6, -.7)), 10)
                g.elips((bx + 1, by - 10, t - 25), (2, 2, 3.4), polos('7a2f4a'))
    elif jenis == 'bambu':
        b = DAUNB['bambu']; ds = [b]; bb = Bahan(HIJAU['bambu'][:5], lambda u, v, x, y, z: np.where(np.mod(v, 9) < 1.2, -1.3, .2))
        for i in range(13):
            a = i * 2.4; r = 9 * math.sqrt((i + .4) / 13); o = np.array([math.cos(a) * r, math.sin(a) * r, 0]); L = j(78, 118); lx, ly = math.cos(a) * j(9, 26), math.sin(a) * j(6, 18); p = o
            for z in range(1, 7): q = o + np.array([lx * (z / 6) ** 2.2, ly * (z / 6) ** 2.2, L * z / 6 * (1 - .06 * z / 6)]); g.bagian() if z == 1 else None; g.kapsul(p, q, 1.5 - z * .10, 1.4 - z * .10, bb, 6); p = q
            tajuk(g, [(p[0] + j(-5, 5), p[1], p[2] - e * 11, 7.5 - e * .6, .6) for e in range(3)], b, rn)
    elif jenis in ('kelapa', 'pinang'):
        t = j(96, 118) if jenis == 'kelapa' else j(82, 96); lx = j(-20, 20) if jenis == 'kelapa' else 0; k = Bahan(ramp('3b3228 5c5040 82745c a8997c ccbf9e'), lambda u, v, x, y, z: np.where(np.mod(v, 5) < 1.2, -1.0, .15)); w = 3.6 if jenis == 'kelapa' else 2.2; g.bagian()
        g.loft([(np.array([lx * (z / t) ** 1.8, 0, z]), np.eye(3), r, r) for z, r in ((0, w * 1.7), (5, w * 1.1), (t * .5, w * .9), (t, w * .75))], k, 10); o = np.array([lx, 0, t]); b = Bahan(HIJAU['muda'] if jenis == 'kelapa' else HIJAU['hutan'], _tx_daun)
        for i in range(17 if jenis == 'kelapa' else 9): pelepah(g, o, i * 2.4, 1.25 - 1.5 * i / 17 if jenis == 'kelapa' else 1.2 - i * .11, j(38, 44) if jenis == 'kelapa' else 24, b, rn, .27, 1.6, 1.0, Bahan(HIJAU['kuning']), 2.2)
        for i in range(5): a = i * 1.26; g.bagian(); g.elips(o + (math.cos(a) * 4.4, math.sin(a) * 4.4, -3.4), (2.9, 2.9, 3.3) if jenis == 'kelapa' else (1.6, 1.6, 2), polos('8fa04a' if jenis == 'kelapa' else 'd9742f'))
    elif jenis == 'nipah':
        b = Bahan(HIJAU['hutan'], _tx_daun)
        for i in range(11): pelepah(g, (math.cos(i * 2.4) * 3, math.sin(i * 2.4) * 2, 0), i * 2.4, 1.38 - i * .045, j(46, 62), b, rn, .22, 1.7, .55, Bahan(HIJAU['muda']), 2.2)
    elif jenis == 'mati':
        k = KULITKAYU['abu']; g.bagian(); g.loft([(np.array([z * .05, 0, z]), np.eye(3), r, r) for z, r in ((0, 6), (20, 4), (58, 2.6))], k, 10)
        for a, z, l in ((.3, 40, 22), (2.7, 48, 18), (1.6, 56, 20), (4.2, 34, 14)): g.bagian(); e = np.array([math.cos(a) * l, math.sin(a) * l * .5, z + l * .8]); g.kapsul((z * .05, 0, z), e, 1.7, .8, k, 6); g.kapsul((np.array([z * .05, 0, z]) + e) / 2, e + (4, 0, 7), 1, .6, k, 5)
    h = rupa(g, W, H, OX, OY, tajam=2.6, garis=False, tepi=.34, pitch=math.radians(26))
    if ds:
        if jenis != 'karet': daunkan(h, ds, rn, .13, .55)
        else: daunkan(h, ds, rn, .2, .6)
    if jenis in ('rambutan', 'mangga'):
        A = h.cv; m = [i for i, b in enumerate(h.bahan) if b in ds]; ys, xs = np.where(np.isin(h.I, m))
        for _ in range(26 if jenis == 'rambutan' else 13):
            q = rn.randrange(len(xs)); x, y = int(xs[q]), int(ys[q]); c = ('c8402c', '8a2420', 'f0805a') if jenis == 'rambutan' else ('d9a23a', '94702a', 'f4d070'); A.px(x, y, rgb(c[0])); A.px(x + 1, y, rgb(c[0])); A.px(x, y + 1, rgb(c[1])); A.px(x + 1, y + 1, rgb(c[1])); A.px(x, y, rgb(c[2]))
    rapih(h); garis_luar(h.cv, g, h.I, .34); return h.cv


def semak(benih=0, warna='hutan', bunga=None, besar=1.):
    rn = random.Random(benih * 31 + 7); g = Bentuk(); b = DAUNB[warna]; tajuk(g, [(rn.uniform(-9, 9) * besar, rn.uniform(-5, 5) * besar, rn.uniform(4, 8) * besar, rn.uniform(5.5, 8) * besar, .82) for _ in range(6)], b, rn); h = rupa(g, 80, 70, 40, 50, garis=False, tepi=.34, pitch=math.radians(26)); daunkan(h, [b], rn, .16, .6)
    if bunga:
        ys, xs = np.where(h.I >= 0)
        for _ in range(11): q = rn.randrange(len(xs)); x, y = int(xs[q]), int(ys[q]); c = rgb(bunga); h.cv.px(x, y, mix(c, (255, 255, 255), .45)); h.cv.px(x + 1, y, c); h.cv.px(x, y + 1, c); h.cv.px(x + 1, y + 1, mix(c, INK, .3))
    rapih(h); garis_luar(h.cv, g, h.I, .34); return h.cv


def pakis(benih=0, L=17, n=9, warna='hutan'):
    rn = random.Random(benih + 60); g = Bentuk(); b = Bahan(HIJAU[warna], _tx_daun, .2)
    for i in range(n): pelepah(g, (0, 0, .5), i * TAU / n + rn.uniform(-.2, .2), rn.uniform(.7, 1.15), L * rn.uniform(.85, 1.1), b, rn, .28, 1.4, 1.0, None, 1.9)
    return rupa(g, 70, 60, 35, 42, pitch=math.radians(26)).cv


def rumput_tinggi(benih=0, warna='muda', n=26, t=17, bunga=False):
    rn = random.Random(benih + 90); g = Bentuk(); b = Bahan(HIJAU[warna], None, .1)
    for i in range(n):
        a = rn.uniform(0, TAU); r = 8 * math.sqrt(rn.random()); o = np.array([math.cos(a) * r, math.sin(a) * r * .7, 0]); l = t * rn.uniform(.65, 1.1); e = o + np.array([math.cos(a) * l * .35 + rn.uniform(-2, 2), math.sin(a) * l * .2, l]); g.bagian(); m = (o + e) / 2 + (0, 0, l * .08); g.kapsul(o, m, .8, .7, b, 5); g.kapsul(m, e, .7, .5, b, 5)
        if bunga and i % 2 == 0: g.kapsul(e, e + (e - m) * .55, .9, .8, Bahan(ramp('b7ad98 d6cdb8 ece6d6 f8f5ea ffffff')), 5)
    return rupa(g, 60, 60, 30, 46, pitch=math.radians(26)).cv


def keladi(benih=0):
    rn = random.Random(benih + 4); g = Bentuk(); b = Bahan(HIJAU['muda'], lambda u, v, x, y, z: np.where(np.abs(u - .5) < .08, .9, np.where(np.floor(v * 7).astype(int) % 2 == 0, -.3, .2)), .1)
    for i in range(7):
        a = i * 2.4; l = rn.uniform(10, 18); e = np.array([math.cos(a) * l * .7, math.sin(a) * l * .5, l * .95]); g.bagian(); g.kapsul((0, 0, 0), e, .8, .7, Bahan(HIJAU['zaitun']), 5); d = np.array([math.cos(a), math.sin(a) * .8, -.55]); d /= np.linalg.norm(d); s = np.array([-d[1], d[0], 0]); s /= np.linalg.norm(s); w = rn.uniform(5, 7); q = [e - d * w * .8 + s * w * .7, e - d * w * .3 + s * w * .95, e + d * w * .7 + s * w * .5, e + d * w * 1.6, e + d * w * .7 - s * w * .5, e - d * w * .3 - s * w * .95, e - d * w * .8 - s * w * .7]
        n = np.cross(s, d); n = n if n[2] > 0 else -n; g.segi(q, b, [(1, 0), (1, .3), (.8, .7), (.5, 1), (.2, .7), (0, .3), (0, 0)], n)
    return rupa(g, 70, 60, 35, 42, pitch=math.radians(26)).cv


def batu(benih=0, r=12, lumut=.4):
    rn = random.Random(benih + 11); g = Bentuk(); B = Bahan(ramp('2f3536 4a5252 6a7471 8f9891 b6bdb2'), lambda u, v, x, y, z: np.sin(x * .9 + benih) * np.cos(z * 1.1 + y * .5) * .55); g.bagian()
    for i in range(4): q = r * rn.uniform(.55, .95); g.elips((rn.uniform(-.6, .6) * r, rn.uniform(-.3, .3) * r, q * .28), (q, q * .8, q * .72), B, rz(rn.uniform(0, 3)) @ rx(rn.uniform(-.3, .3)), 10, 7)
    h = rupa(g, 80, 70, 40, 48, garis=False, pitch=math.radians(26)); A = h.cv.arr(); ys, xs = np.mgrid[0:70, 0:80]; n = vnoise(96, 96, 8, benih + 3)[:70, :80]; m = (h.I >= 0) & (h.lvl >= 2) & (n > 1 - lumut * .75)
    for l in range(5): A[m & (h.lvl == l)] = (*HIJAU['zaitun'][min(5, l + 1)], 255)
    h.cv.setarr(A); rapih(h); garis_luar(h.cv, g, h.I, .3); return h.cv


def kayu_rebah():
    g = Bentuk(); k = KULITKAYU['abu']; g.bagian(); g.silinder((-26, 3, 5), (24, -3, 5), 5.4, k, 14, Bahan(ramp('7a5c3a 9c7a4e c09a66 dcbd88 f0dcae'), lambda u, v, x, y, z: np.where(np.mod(np.hypot(u, v), 2.4) < 1, -.9, .2))); g.kapsul((4, 0, 8), (12, -2, 18), 2, 1.2, k, 6); rn = random.Random(2)
    for i in range(4): g.bagian(); g.elips((-18 + i * 11, -3 + i * .6, 10), (3.4, 2.8, 1.5), Bahan(HIJAU['zaitun']))
    for x in (-10, 8): g.elips((x, -6, 6), (2.6, 2.2, 1.1), polos('d98a4a'))
    return rupa(g, 90, 60, 45, 40, pitch=math.radians(26)).cv


def bibit_pohon():
    g = Bentuk(); rn = random.Random(3); g.kapsul((0, 0, 0), (0, 0, 16), 1.2, .9, KULITKAYU['coklat'], 6); g.kapsul((5, 0, 0), (5, 0, 22), .9, .9, KAYU_P, 6); b = DAUNB['muda']; tajuk(g, [(0, 0, 21, 6, .9), (-4, 1, 17, 4.4, .8), (4, -1, 17, 4.4, .8)], b, rn); h = rupa(g, 50, 60, 25, 46, garis=False); daunkan(h, [b], rn, .16, .5); garis_luar(h.cv, g, h.I, .34); return h.cv


def alam():
    """nama -> (gambar, jangkar)"""
    o = {}; P = (110, 220)
    for i in range(4): o[f'pohon_hutan{i}'] = (pohon('rimbun', i), P)
    for i in range(3): o[f'pohon_meranti{i}'] = (pohon('meranti', i), P); o[f'pohon_ulin{i}'] = (pohon('ulin', i), P); o[f'pohon_karet{i}'] = (pohon('karet', i), P)
    for i in range(2):
        for k in ('mangga', 'rambutan', 'jengkol', 'kelapa', 'pisang', 'bambu', 'nipah'): o[f'pohon_{k}{i}' if k not in ('pisang', 'bambu') else f'{k}{i}'] = (pohon(k, i), P)
    o['pohon_pinang0'] = (pohon('pinang'), P); o['pohon_mati0'] = (pohon('mati'), P)
    S = (40, 50); o.update({'semak0': (semak(0, 'hutan'), S), 'semak1': (semak(1, 'tua'), S), 'semak2': (semak(2, 'muda'), S), 'semak3': (semak(3, 'zaitun', None, 1.25), S), 'semak_bunga0': (semak(4, 'hutan', 'd8436a'), S), 'semak_bunga1': (semak(5, 'muda', 'f2c84a'), S), 'semak_bunga2': (semak(6, 'tua', 'e8e4f4'), S), 'semak_bunga3': (semak(7, 'hutan', 'c04fa0', 1.2), S)})
    for i in range(2): o[f'pakis{i}'] = (pakis(i, 17 + i * 4), (35, 42)); o[f'ilalang{i}'] = (rumput_tinggi(i, ('muda', 'zaitun')[i], bunga=True), (30, 46)); o[f'rumput{i}'] = (rumput_tinggi(i + 5, ('hutan', 'muda')[i], 16, 10), (30, 46)); o[f'keladi{i}'] = (keladi(i), (35, 42))
    for i, (r, l) in enumerate(((7, .2), (11, .5), (16, .4), (9, .7))): o[f'batu{i}'] = (batu(i, r, l), (40, 48))
    o['kayu_rebah'] = (kayu_rebah(), (45, 40)); o['bibit_pohon'] = (bibit_pohon(), (25, 46)); o['gulma'] = (rumput_tinggi(9, 'zaitun', 20, 11), (30, 46)); o['gulma_lebat'] = (rumput_tinggi(12, 'muda', 34, 17, True), (30, 46)); return o
