"""Pembuat suara orang dari nol: denyut pita suara, tabung resonansi, dan desis. Tidak memakai rekaman siapa pun.

ucap("a-ku sa-lah a-pa?", SUARA["auditore"], nada=[...]) menghasilkan gelombang. Ejaan mengikuti bahasa Indonesia; "ê" untuk e pada "enak",
"e" untuk e pada "kenapa", dan huruf berulang ("aaa") untuk memanjangkan.
"""
import math, re
import numpy as np
from numba import njit
from synth import SR, save

FR = 250                                   # langkah kendali per detik
V = {'a': (760, 1330, 2560), 'i': (300, 2250, 2950), 'u': (330, 790, 2350), 'ê': (500, 1900, 2560), 'e': (490, 1420, 2450), 'o': (520, 920, 2480)}
# konsonan: (F1, F2, F3), lama, suara, hembus, desis, pusat desis, lebar desis, sengau
K = {
    'm': ((280, 1000, 2200), .075, .62, 0, 0, 0, 0, 1), 'n': ((280, 1600, 2600), .062, .62, 0, 0, 0, 0, 1), 'N': ((280, 2050, 2700), .075, .6, 0, 0, 0, 0, 1), 'Y': ((280, 2200, 2950), .075, .62, 0, 0, 0, 0, 1),
    'l': ((360, 1250, 2750), .058, .75, 0, 0, 0, 0, 0), 'r': ((430, 1350, 2150), .066, .7, 0, 0, 0, 0, 0), 'w': ((310, 720, 2250), .062, .7, 0, 0, 0, 0, 0), 'y': ((290, 2200, 3000), .060, .75, 0, 0, 0, 0, 0),
    's': ((330, 1650, 2650), .100, 0, 0, .55, 6200, 2600, 0), 'S': ((330, 1900, 2650), .100, 0, 0, .55, 3300, 1500, 0), 'h': (None, .070, .12, .85, 0, 0, 0, 0), 'f': ((330, 1100, 2400), .085, 0, 0, .28, 5200, 5000, 0),
    'b': ((250, 850, 2200), .055, .16, 0, .30, 900, 900, 0), 'd': ((230, 1750, 2700), .068, .12, 0, .62, 3900, 2000, 0), 'g': ((230, 1900, 2350), .070, .13, 0, .75, 1900, 500, 0), 'j': ((260, 2100, 2800), .055, .14, 0, .50, 3300, 1600, 0),
    'p': ((250, 850, 2200), .075, 0, 0, .55, 900, 1200, 0), 't': ((250, 1700, 2600), .070, 0, 0, .75, 4300, 2600, 0), 'k': ((250, 1850, 2350), .085, 0, 0, 1.3, 1900, 450, 0), 'c': ((260, 2100, 2800), .080, 0, 0, .95, 3500, 1500, 0),
    '?': (None, .045, 0, 0, 0, 0, 0, 0),
}
LETUP = set('bdgjptkc'); TAK = set('ptkc')

# dua pengisi suara rekaan. skala = panjang tabung suara (kecil = lebih dalam)
SUARA = {
    'auditore': dict(f0=128., skala=1.045, serak=.10, napas=.055, geram=.0, terang=1.10, goyang=.011, laju=1.10),
    'ladesh': dict(f0=101., skala=.955, serak=.26, napas=.045, geram=.22, terang=.92, goyang=.015, laju=.98),
}


def fonem(teks):
    """Ejaan menjadi daftar (bunyi, pengali lama). Huruf hidup berulang memanjang; tanda baca menjadi jeda."""
    s = teks.lower(); o = []; i = 0; ganti = (('ngg', 'Ng'), ('ng', 'N'), ('ny', 'Y'), ('sy', 'S'), ('kh', 'h'))
    for a, b in ganti: s = s.replace(a, b)
    while i < len(s):
        c = s[i]; n = 1
        while i + n < len(s) and s[i + n] == c: n += 1
        if c in V: o.append((c, 1 + .9 * (n - 1))); i += n; continue
        if c in K: o.append((c, 1 + .6 * (n - 1))); i += n; continue
        if c in ',;': o.append(('_', 1.3))
        elif c in '.…': o.append(('_', 1.8 * n)); i += n; continue
        elif c == '-' or c == ' ': o.append((' ', 1))
        i += 1
    return o


@njit(cache=True)
def _tabung(n, f0, av, ah, af, ff, fb, F, B, serak, geram, goyang, terang, benih):
    """Sampel demi sampel: denyut suara dan hembusan lewat lima resonator berurutan, desis lewat satu resonator."""
    np.random.seed(benih); y = np.zeros(n); P = F.shape[0]; s1 = np.zeros(P); s2 = np.zeros(P); q1 = 0.; q2 = 0.; ph = 0.; jt = 1.; sh = 1.; lp = 0.; selang = 0; w1 = 0.; rn = 0.
    for i in range(n):
        ph += f0[i] * jt / SR
        if ph >= 1.:
            ph -= 1.; selang ^= 1; jt = 1. + goyang * np.random.randn() + (geram * .10 if selang else -geram * .10); sh = 1. + serak * .35 * np.random.randn() - (geram * .45 if selang else 0.)
        oq = .62; g = 0.
        if ph < oq: x = ph / oq; g = math.sin(math.pi * x) * (1. - 1.0 * x) * 1.6 - (2.4 * math.exp(-((x - .97) / .045) ** 2))     # turunan aliran: naik pelan, menutup tajam
        k = min(.95, .52 * terang[i]); lp += k * (g * sh - lp); r = np.random.randn(); rn = .6 * rn + .4 * r
        e = av[i] * lp + ah[i] * .55 * r * (.45 + .55 * (ph < oq)) + av[i] * serak * .30 * r * (ph < oq); v = e
        for p in range(P):
            c = -math.exp(-2 * math.pi * B[p, i] / SR); b = 2 * math.exp(-math.pi * B[p, i] / SR) * math.cos(2 * math.pi * F[p, i] / SR); a = 1 - b - c; o = a * v + b * s1[p] + c * s2[p]; s2[p] = s1[p]; s1[p] = o; v = o
        if af[i] > 1e-4 or abs(q1) > 1e-6:
            fc = max(300., ff[i]); bw = max(300., fb[i]); c = -math.exp(-2 * math.pi * bw / SR); b = 2 * math.exp(-math.pi * bw / SR) * math.cos(2 * math.pi * min(fc, SR * .47) / SR); o = (1 + c) * .5 * (af[i] * r) + b * q1 + c * q2; q2 = q1; q1 = o; v += o * 2.4
        y[i] = v
    return y


def _halus(x, d):
    k = max(1, int(d * FR)); w = np.hanning(k * 2 + 1)[1:-1] if k > 1 else np.ones(1); w /= w.sum(); return np.convolve(np.pad(x, k, mode='edge'), w, 'same')[k:-k] if k > 1 else x


def rakit(bunyi, orang, nada, laju=1., teriak=0., napas=None, akhir=1.55, benih=7, keras=None):
    """bunyi: [(fonem, pengali)], nada: [(waktu relatif 0..1, setengah nada)] atau fungsi(t detik, u). Kembali gelombang."""
    sp = SUARA[orang] if isinstance(orang, str) else orang; lj = laju * sp['laju']; T = []; hidup = [i for i, (c, _) in enumerate(bunyi) if c in V]; ter = hidup[-1] if hidup else -1
    for i, (c, m) in enumerate(bunyi):
        if c == ' ': continue
        if c == '_': T.append((c, .11 * m, i)); continue
        d = (.055 if c == 'e' else .098) if c in V else K[c][1]; d *= m / lj * (akhir if i == ter else 1) * (1.12 if i > ter > 0 and c not in V else 1); T.append((c, d, i))
    tot = sum(d for _, d, _ in T) + .10; n = int(tot * FR) + 2; F = np.zeros((3, n)); av, ah, af, ff, fb, ng = (np.zeros(n) for _ in range(6)); x = .02; letup = []
    def hidup_dekat(j):
        for r in list(range(j + 1, len(T))) + list(range(j - 1, -1, -1)):
            if T[r][0] in V: return V[T[r][0]]
        return V['e']
    for j, (c, d, _) in enumerate(T):
        a, b = int(x * FR), max(int(x * FR) + 1, int((x + d) * FR)); s = slice(a, b)
        if c == '_': F[:, s] = np.array(hidup_dekat(j))[:, None]
        elif c in V: F[:, s] = np.array(V[c])[:, None]; av[s] = 1.
        else:
            f, _, su, hb, ds, dc, dl, sg = K[c]; F[:, s] = np.array(f or hidup_dekat(j))[:, None]; av[s] = su; ah[s] = hb; ng[s] = sg
            if c in LETUP:
                if c in 'kg':                               # letupan langit-langit mengikuti huruf hidup sesudahnya
                    dk = V[next((T[r][0] for r in range(j + 1, len(T)) if T[r][0] in V), 'e')][1]; dc = min(2900, dk * 1.12 + 60); F[1, s] = dk * 1.10 + 60; F[2, s] = max(dk * 1.10 + 420, 2000)
                if j + 1 < len(T) and T[j + 1][0] in K: ds *= .35
                letup.append((x + d, c, ds, dc, dl))
            elif ds: af[s], ff[s], fb[s] = ds, dc, dl
            if c == 'r':                                    # getar lidah
                q = np.arange(a, b) / FR; av[s] = su * (.45 + .55 * (np.sin(2 * np.pi * 27 * (q - x) + 1.2) > -.2))
        x += d
    F[:, int(x * FR):] = F[:, max(0, int(x * FR) - 1)][:, None]
    for q in range(3): F[q] = _halus(F[q], .026)
    av = _halus(av, .012); ah = _halus(ah, .014); af = _halus(af, .010)
    for t0, c, ds, dc, dl in letup:
        a = int(t0 * FR); e = {'c': 15, 'j': 12, 'k': 6, 'g': 4}.get(c, 4 if c in TAK else 3); af[a:a + e] = np.maximum(af[a:a + e], ds * np.linspace(1, .35, len(af[a:a + e]))); ff[a:a + e] = dc; fb[a:a + e] = dl
        if c in TAK: q = 9 if c == 'k' else 6; ah[a:a + q] = np.maximum(ah[a:a + q], .42); av[a:a + q - 3] *= .15
    t = np.arange(n) / FR; u = t / tot
    if callable(nada): st = np.array([nada(a, b) for a, b in zip(t, u)])
    else: st = np.interp(u, [q[0] for q in nada], [q[1] for q in nada])
    f0 = sp['f0'] * 2 ** (_halus(st, .03) / 12) * (1 + .010 * np.sin(2 * np.pi * 5.3 * t) + .006 * np.sin(2 * np.pi * 1.7 * t + 1))
    N = int(n * SR / FR); I = lambda a: np.interp(np.arange(N) / SR * FR, np.arange(n), a); sk = sp['skala']; T_ = np.asarray(teriak(u) if callable(teriak) else np.full(n, float(teriak)))
    G = np.zeros((6, N)); L = np.zeros((6, N)); F1 = np.maximum(F[0] * (1 + .22 * T_), f0 * 1.02)
    for q, (f, l) in enumerate(((F1, 70 + 60 * ng + 40 * T_), (F[1], 95 + 80 * ng), (F[2], 140 + 60 * ng), (np.full(n, 3450.), 240), (np.full(n, 4500.), 320), (np.full(n, 5600.), 500))): G[q] = I(f * sk); L[q] = I(np.broadcast_to(np.asarray(l, float), (n,)))
    kr = np.ones(n) if keras is None else np.interp(u, [q[0] for q in keras], [q[1] for q in keras]); nap = sp['napas'] if napas is None else napas
    y = _tabung(N, I(f0), I(av * kr * (1 - .25 * ng)), I((ah + av * nap) * kr), I(af * kr), I(ff), I(np.maximum(fb, 400)), G, L, sp['serak'] + .35 * float(np.max(T_)), sp['geram'] * (1 - .6 * float(np.max(T_))), sp['goyang'] * (1 + 2 * float(np.max(T_))), I(sp['terang'] * (1 + .8 * T_)), benih)
    y = y - np.concatenate([[0], y[:-1]]) * .55                       # pancaran bibir
    m = np.abs(y).max() + 1e-9; y = np.tanh(y / m * (1.6 + 2.2 * float(np.max(T_)))); k = int(.012 * SR); y[:k] *= np.linspace(0, 1, k); y[-k * 2:] *= np.linspace(1, 0, k * 2); return ruang(y)


def ruang(y, w=.10):
    """Pantulan pendek supaya suaranya menempel pada dunia, bukan kering di telinga."""
    o = np.concatenate([y, np.zeros(int(.09 * SR))])
    for d, a in ((.011, .8), (.019, .6), (.031, .45), (.047, .3)): k = int(d * SR); o[k:k + len(y)] += y * a * w
    return o


def ucap(teks, orang, nada=((0, 0), (1, -3)), **k): return rakit(fonem(teks), orang, nada, **k)


def tawa(orang, n=6, puncak=19., jatuh=9., tempo=.205, vokal='a', teriak=.35, hisap=True, lebih=0., benih=3):
    """Tawa: rentetan "ha" yang nadanya melengkung turun, diakhiri tarikan napas. Tempo dan nadanya mengikuti ukuran dari video acuan."""
    b = []; pos = []; g = np.random.default_rng(benih); x = .02; sp = SUARA[orang]; lj = sp['laju']
    for i in range(n):
        q = tempo * (1 + g.uniform(-.08, .10)) * (1 + .25 * (i / max(1, n - 1)) ** 2); h, v = q * .42, q * .58; b += [('h', h / .070 * lj), (vokal, v / .098 * lj / (1.55 if i == n - 1 else 1))]; pos.append((x, x + h, x + q)); x += q
    def nada(t, u):
        for i, (a, m, c) in enumerate(pos):
            if t < c or i == n - 1: p = i / max(1, n - 1); w = min(1., max(0., (t - a) / (c - a))); return puncak - jatuh * p ** 1.2 + (1.6 if i == 1 else 0) + lebih * math.sin(i * 1.9) + 2.4 * math.sin(math.pi * min(1, w * 1.1)) - 3.2 * w
        return puncak
    y = rakit(b, orang, nada, teriak=teriak, napas=.16, keras=((0, .7), (.12, 1), (.6, .9), (1, .45)), benih=benih)
    return np.concatenate([y[:-int(.05 * SR)], hisapan(orang, benih=benih)]) if hisap else y


def hisapan(orang, d=.34, benih=1, bunyi=.0):
    """Tarikan napas di sela tawa."""
    g = np.random.default_rng(benih); n = int(d * SR); r = g.standard_normal(n); t = np.linspace(0, 1, n); o = np.zeros(n); s1 = s2 = 0.; sk = SUARA[orang]['skala']
    for f0, f1, bw, a in ((900, 1500, 260, 1.), (2100, 2700, 420, .7), (3800, 4300, 800, .35)):
        s1 = s2 = 0.
        for i in range(n):
            f = (f0 + (f1 - f0) * t[i]) * sk; c = -math.exp(-2 * math.pi * bw / SR); b = 2 * math.exp(-math.pi * bw / SR) * math.cos(2 * math.pi * f / SR); q = (1 + c) * .5 * r[i] + b * s1 + c * s2; s2 = s1; s1 = q; o[i] += a * q
    return o / (np.abs(o).max() + 1e-9) * np.sin(np.pi * t ** .7) ** 1.3 * .30
