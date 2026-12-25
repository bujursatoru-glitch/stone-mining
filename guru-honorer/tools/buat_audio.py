"""Seluruh audio disintesis dari nol (numpy) -> assets/audio/*.ogg. Tanpa sampel pihak lain, tanpa sulih suara.
Jalankan: python3 tools/buat_audio.py [nama ...]"""
import numpy as np, os, subprocess, sys, wave, tempfile
from scipy.signal import butter, sosfilt, fftconvolve, lfilter
from concurrent.futures import ProcessPoolExecutor
OUT = os.path.dirname(os.path.abspath(__file__)) + '/../assets/audio/'; SR = 44100
def R(s): return np.random.default_rng(s)
def T(d): return np.arange(int(d * SR)) / SR
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo, hi], 'band', fs=SR, output='sos'), x)
def lp(x, f, o=2): return sosfilt(butter(o, f, 'low', fs=SR, output='sos'), x)
def hp(x, f, o=2): return sosfilt(butter(o, f, 'high', fs=SR, output='sos'), x)
def hz(m): return 440 * 2 ** ((m - 69) / 12)
def simpan(n, x, q=4, puncak=.89):
    x = np.atleast_2d(x.T).T if x.ndim == 1 else x; x = x / max(1e-9, np.abs(x).max()) * puncak
    f = tempfile.mktemp('.wav'); w = wave.open(f, 'wb'); w.setnchannels(x.shape[1]); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f, '-c:a', 'libvorbis', '-q:a', str(q), OUT + n + '.ogg'], check=True); os.remove(f)
def putar(x, f=1.2):
    """jahit ujung ke awal supaya bisa diulang tanpa sambungan"""
    k = int(f * SR); w = np.sin(np.linspace(0, np.pi / 2, k)); w = w[:, None] if x.ndim > 1 else w; y = x[:-k].copy(); y[:k] = x[:k] * w + x[-k:] * np.sqrt(1 - w ** 2); return y
def ruang(x, d=2.6, basah=.28, s=3, gelap=4200):
    r = R(s); t = T(d); ir = np.stack([lp(r.normal(size=len(t)), gelap) * np.exp(-t * 5.2 / d) for _ in (0, 1)], 1); ir[:int(.012 * SR)] *= .2; ir /= np.sqrt((ir ** 2).sum(0)); x = x if x.ndim > 1 else np.stack([x, x], 1)
    return x * (1 - basah) + np.stack([fftconvolve(x[:, c], ir[:, c])[:len(x)] for c in (0, 1)], 1) * basah
# ---------- instrumen ----------
def piano(m, d, v=.7):
    f = hz(m); t = T(d + 1.6); x = np.zeros(len(t)); B = .00035
    for k in range(1, 14):
        fk = f * k * np.sqrt(1 + B * k * k)
        if fk > 9000: break
        a = (1 / k ** (1.35 + .9 * (1 - v))) * (.55 if k % 7 == 0 else 1); x += a * np.sin(2 * np.pi * fk * t + k) * (.75 * np.exp(-t * (1.1 + .42 * k) * (f / 260) ** .35) + .25 * np.exp(-t * (.35 + .1 * k)))
    n = lp(R(m).normal(size=len(t)), 900) * np.exp(-t * 60) * .10; e = np.minimum(t / .006, 1) * np.where(t < d, 1, np.exp(-(t - d) * 7)); return (x + n) * e * v
def petik(m, d, v=.7, cerah=.5):
    """dawai petik ala sape' (Karplus-Strong)"""
    f = hz(m); N = int(round(SR / f - .5)); L = int((d + 1.2) * SR); r = R(m * 7 + int(v * 100)); b = lp(r.uniform(-1, 1, N + 64), 2200 + 5200 * cerah * v)[64:]; b = b - np.roll(b, int(N * .22)); x = np.zeros(L); x[:N] = b; a = .4985
    y = lfilter([1.], np.r_[1., np.zeros(N - 1), -a * .999, -a * .999 + .0006], x); y = np.interp(np.arange(L) * f * (N + .5) / SR, np.arange(L), y); t = np.arange(L) / SR; y = y + .35 * bp(y, 180, 420); return y / (np.abs(y).max() + 1e-9) * v * np.where(t < d, 1, np.exp(-(t - d) * 6))
def dawai(m, d, v=.5):
    f = hz(m); t = T(d + 1.4); x = np.zeros(len(t))
    for i, c in enumerate((-.10, -.04, .03, .09)):
        ph = 2 * np.pi * np.cumsum(hz(m + c + .06 * np.sin(2 * np.pi * (4.6 + .3 * i) * t + i) * np.minimum(t / 1.2, 1))) / SR
        for k in range(1, 11): x += np.sin(k * ph + i) / k ** 1.5
    return lp(x, 1900 + 900 * v) * np.minimum(t / .9, 1) * np.where(t < d, 1, np.exp(-(t - d) * 3.2)) * v * .16
def suling(m, d, v=.5):
    t = T(d + .35); vib = .12 * np.sin(2 * np.pi * 5.1 * t) * np.clip((t - .35) / .5, 0, 1); gl = -.5 * np.exp(-t * 28); ph = 2 * np.pi * np.cumsum(hz(m + vib + gl)) / SR; e = np.minimum(t / .07, 1) * np.where(t < d, 1, np.exp(-(t - d) * 14)); br = bp(R(m).normal(size=len(t)), hz(m) * .9, hz(m) * 2.3) * .16
    return (np.sin(ph) + .28 * np.sin(2 * ph) + .11 * np.sin(3 * ph) + br) * e * v * .55
class Lagu:
    def __init__(s, bpm, ketuk): s.b = 60 / bpm; s.x = np.zeros((int((ketuk * s.b + 5) * SR), 2)); s.n = int(ketuk * s.b * SR); s.r = R(int(bpm * ketuk))
    def main(s, alat, ketuk, m, d, v=.6, pan=0.):
        y = alat(m, d * s.b, v * s.r.uniform(.92, 1.05)); i = max(0, int((ketuk * s.b + s.r.normal(0, .006)) * SR)); y = y[:len(s.x) - i]; s.x[i:i + len(y), 0] += y * np.sqrt((1 - pan) / 2); s.x[i:i + len(y), 1] += y * np.sqrt((1 + pan) / 2)
    def melodi(s, alat, mulai, nada, v, pan=0.):
        k = mulai
        for m, d in nada:
            if m: s.main(alat, k, m, d * .96, v, pan)
            k += d
    def hasil(s, basah=.3, ulang=True):
        y = ruang(s.x, 3.0, basah)
        if ulang: y[:len(y) - s.n] += y[s.n:]; return y[:s.n]
        y[-SR:] *= np.linspace(1, 0, SR)[:, None]; return y
# akor (nada dasar, isi)
D, A, Bm, G, Em, Fm, Asus = (38, [54, 57, 62, 66]), (33, [52, 57, 61, 64]), (35, [54, 59, 62, 66]), (31, [55, 59, 62, 67]), (28, [55, 59, 64, 67]), (30, [54, 57, 61, 66]), (33, [52, 57, 62, 64])
TEMA = [(66, 1.5), (69, .5), (71, 2), (69, 1), (66, 1), (64, 2), (62, 1.5), (64, .5), (66, 2), (64, 1), (62, 1), (59, 2), (62, 1.5), (64, .5), (66, 1), (69, 1), (71, 3), (74, 1), (73, 2), (69, 2), (66, 1.5), (64, .5), (62, 4), (0, 2)]
def mus_judul():
    L = Lagu(70, 64); r = R(4)
    for i, (b, c) in enumerate([D, Bm, G, A, D, Em, G, Asus, D, Fm, Bm, G, D, Bm, G, D]):
        k = i * 4; L.main(piano, k, b + 12, 3.8, .42, -.15); pola = [0, 2, 1, 3, 2, 1, 3, 2]
        for j, q in enumerate(pola): L.main(petik, k + j * .5, c[q] + (12 if q == 0 and i % 4 == 3 else 0), 1.6, .30 + .06 * (j % 4 == 0), .35)
        for m in c[:3]: L.main(dawai, k, m, 3.9, .32 + .012 * i, r.uniform(-.5, .5))
    L.melodi(piano, 0, TEMA, .52, -.05); L.melodi(suling, 32, TEMA, .30, .12); return L.hasil(.32)
def mus_prolog():
    L = Lagu(64, 48)
    for i, (b, c) in enumerate([Bm, G, D, A, Bm, Em, G, Asus, D, Bm, G, D]):
        k = i * 4; L.main(dawai, k, b + 12, 3.9, .5, -.2)
        for m in c[:3]: L.main(dawai, k, m, 3.9, .30 + .02 * i, .3 - .2 * (m % 4))
        if i > 1:
            for j, q in enumerate([0, 1, 2, 3, 2, 1]): L.main(petik, k + j * .667, c[q], 1.8, .34, .3)
    L.melodi(suling, 8, [(66, 3), (64, 1), (62, 4), (59, 3), (62, 1), (64, 4), (66, 3), (69, 1), (71, 4), (69, 2), (66, 2), (64, 4)], .34, -.1); L.melodi(piano, 32, TEMA[:12], .5); return L.hasil(.36)
def mus_malam():
    L = Lagu(58, 48)
    for i, (b, c) in enumerate([Bm, G, Em, Fm, Bm, G, D, A, G, Em, Bm, Bm]):
        k = i * 4; L.main(piano, k, b + 12, 3.9, .40, -.2)
        for j, q in enumerate([1, 2, 3, 2]): L.main(piano, k + .5 + j * .75, c[q] - (12 if c[q] > 64 else 0), 2, .22, .1)
        L.main(dawai, k, c[0], 3.9, .22, .3); L.main(dawai, k, c[2], 3.9, .18, -.3)
    L.melodi(piano, 4, [(74, 3), (73, 1), (71, 4), (69, 3), (66, 1), (66, 4), (0, 4), (71, 2), (69, 2), (66, 4), (64, 3), (66, 1), (59, 6)], .42, .05); return L.hasil(.34)
def mus_sungai():
    L = Lagu(66, 40); P = [59, 62, 64, 66, 69, 71, 74]; r = R(9)
    for i in range(10):
        k = i * 4; b, c = [Bm, Bm, D, D, Em, G, Bm, A, G, Bm][i]; L.main(dawai, k, b + 12, 4, .42, -.3); L.main(dawai, k, c[1], 4, .24, .3)
        for j in range(8):
            if r.random() < .72: L.main(petik, k + j * .5, P[(j * 2 + i + r.integers(0, 2)) % 7], 1.8, .30 + .12 * (j == 0), .15 * (-1) ** j)
    L.melodi(suling, 8, [(71, 3), (69, 1), (66, 4), (0, 4), (64, 2), (66, 2), (62, 4), (59, 6)], .26, .2); return L.hasil(.36)
def mus_akhir():
    L = Lagu(56, 80)
    for i, (b, c) in enumerate([Bm, G, D, A, Bm, Em, Fm, Fm, G, D, Em, Bm, G, A, Bm, G, D, A, G, Bm]):
        k = i * 4; L.main(piano, k, b + 12, 3.9, .42, -.2); t = min(1., max(0., (i - 3) / 8))
        for j, q in enumerate([0, 2, 1, 3]): L.main(piano, k + j, c[q] - (12 if c[q] > 65 else 0), 2.4, .24 + .06 * t, .12)
        if i > 3:
            for m in c[:4]: L.main(dawai, k, m, 3.95, .20 + .26 * t, .4 - .25 * (m % 4))
            L.main(dawai, k, b + 12, 3.95, .3 * t + .1, 0)
    L.melodi(piano, 0, [(66, 3), (64, 1), (62, 4), (66, 3), (69, 1), (64, 4), (62, 3), (61, 1), (59, 4), (57, 4), (54, 4)], .50, .05); L.melodi(dawai, 32, [(71, 3), (69, 1), (69, 4), (67, 3), (66, 1), (62, 4), (74, 3), (73, 1), (73, 4), (71, 4), (71, 3), (69, 1)], .62, .1); L.melodi(suling, 60, [(74, 4), (73, 2), (69, 2), (66, 4), (64, 4), (62, 2), (59, 6)], .26, -.1); return L.hasil(.38)
def mus_harapan():
    L = Lagu(76, 64)
    for i, (b, c) in enumerate([D, D, G, D, Bm, G, Em, A, D, A, Bm, G, D, A, G, D]):
        k = i * 4; L.main(piano, k, b + 12, 3.8, .44, -.2); L.main(piano, k + 2, b + 19, 1.8, .30, -.2)
        for j, q in enumerate([0, 1, 2, 3, 1, 2, 3, 2]): L.main(petik, k + j * .5, c[q], 1.5, .34, .3)
        for m in c[:3]: L.main(dawai, k, m, 3.95, .22 + .018 * i, .4 - .25 * (m % 4))
    L.melodi(suling, 0, TEMA, .34, -.05); L.melodi(piano, 32, [(m + 12 if m else 0, d) for m, d in TEMA], .40, .1); return L.hasil(.32)
def mus_hari():
    L = Lagu(74, 32)
    for i, (b, c) in enumerate([D, G, D, A, Bm, G, Asus, D]):
        k = i * 4; L.main(petik, k, b + 12, 3.5, .40, -.2)
        for j, q in enumerate([1, 2, 3, 2, 1, 2]): L.main(petik, k + .667 * j, c[q], 1.4, .28, .25)
    L.melodi(piano, 0, TEMA[:20], .34); return L.hasil(.3, False)
# ---------- suasana ----------
def kicau(r, x, i, jenis):
    d, fs = [(.09, (3200, 4300)), (.16, (2400, 3000)), (.05, (4600, 5600)), (.35, (1500, 1750))][jenis]; n = [r.integers(3, 7), r.integers(2, 4), r.integers(6, 14), 2][jenis]; p = r.uniform(.15, .85); g = r.uniform(.25, 1) * [.5, .55, .3, .5][jenis]
    for k in range(n):
        t = T(d); u_ = t / d; f = fs[0] + (fs[1] - fs[0]) * (np.sin(np.pi * u_) if jenis != 1 else 1 - u_) + 60 * np.sin(2 * np.pi * 30 * t); y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * u_) ** 1.5 * g; a = i + int(k * d * [1.5, 1.9, 1.35, 1.6][jenis] * SR)
        if a + len(y) < len(x): x[a:a + len(y), 0] += y * (1 - p); x[a:a + len(y), 1] += y * p
def amb_siang():
    r = R(1); N = 34 * SR; x = np.zeros((N, 2))
    for _ in range(30): kicau(r, x, r.integers(0, N - 3 * SR), int(r.choice([0, 0, 1, 2, 3])))
    x = ruang(x, 1.6, .45, 5, 6000) * .5; t = T(34); w = np.stack([lp(r.normal(size=N), 420) * (1 + .5 * np.sin(2 * np.pi * t / 17 + c)) for c in (0, 1.3)], 1) * .28; s = np.stack([bp(r.normal(size=N), 5200, 7400) for _ in (0, 1)], 1) * .035 * (1 + .6 * np.sin(2 * np.pi * t / 11))[:, None]; return putar(x + w + s, 2)
def amb_malam():
    r = R(2); N = 26 * SR; t = T(26); x = np.zeros((N, 2))
    for f, rate, duty, p, g in [(4300, 15, .5, .2, .20), (4720, 13, .45, .8, .16), (5250, 21, .5, .45, .10), (3650, 9, .3, .65, .10)]:
        am = np.clip(np.sin(2 * np.pi * rate * t) - (1 - 2 * duty), 0, 1) * (.35 + .65 * (np.sin(2 * np.pi * t * r.uniform(.25, .5) + r.uniform(0, 6)) > -.3)); am = lp(am, 160); y = np.sin(2 * np.pi * f * t + 1.5 * np.sin(2 * np.pi * 7 * t)) * am * g; x[:, 0] += y * (1 - p); x[:, 1] += y * p
    for _ in range(16):
        i = r.integers(0, N - SR); d = .28; q = T(d); y = np.sin(2 * np.pi * 480 * q + 4 * np.sin(2 * np.pi * 62 * q)) * np.sin(np.pi * q / d) * .22; p = r.uniform(.1, .9); x[i:i + len(y), 0] += y * (1 - p); x[i:i + len(y), 1] += y * p
    return putar(ruang(x, 1.2, .3, 6) + np.stack([lp(r.normal(size=N), 300) for _ in (0, 1)], 1) * .25, 1.5)
def amb_hujan():
    r = R(3); N = 18 * SR; o = []
    for c in (0, 1):
        x = bp(r.normal(size=N), 500, 9000) * .5 + bp(r.normal(size=N), 1800, 4200) * .35 + lp(r.normal(size=N), 220) * .9; k = np.zeros(N); k[r.integers(0, N, 5200)] = r.uniform(.2, 1, 5200) ** 3; q = T(.03); tk = np.sin(2 * np.pi * 2300 * q) * np.exp(-q * 260) + .6 * np.sin(2 * np.pi * 3900 * q) * np.exp(-q * 380); o.append(x + fftconvolve(k, tk)[:N] * 2.4)
    return putar(np.stack(o, 1), 1.5)
def amb_kelas():
    r = R(4); N = 22 * SR; x = np.zeros((N, 2))
    for _ in range(11):
        p = r.uniform(.1, .9); f0 = r.uniform(230, 330); i = 0
        while i < N - SR:
            i += int(r.exponential(.9) * SR)
            for _s in range(r.integers(3, 9)):
                d = r.uniform(.09, .22); t = T(d); F1, F2 = r.uniform(350, 850), r.uniform(1100, 2500); ph = 2 * np.pi * np.cumsum(f0 * (1 + .12 * np.sin(2 * np.pi * r.uniform(1, 4) * t + r.uniform(0, 6)))) / SR; y = sum(np.sin(k * ph) * (np.exp(-((k * f0 - F1) / 160) ** 2) + .5 * np.exp(-((k * f0 - F2) / 240) ** 2) + .02) for k in range(1, 12)) * np.sin(np.pi * t / d); j = i + len(t)
                if j < N: x[i:j, 0] += y * (1 - p); x[i:j, 1] += y * p
                i = j + int(.015 * SR)
    y = ruang(x, 1.5, .8, 7, 1900); return putar(np.stack([lp(y[:, c], 1700) for c in (0, 1)], 1), 1.5)
def amb_sungai():
    r = R(5); N = 20 * SR; t = T(20); o = []
    for c in (0, 1): x = bp(r.normal(size=N), 180, 900) * (1 + .35 * np.sin(2 * np.pi * t * .21 + c)) + bp(r.normal(size=N), 900, 3200) * .28; o.append(x)
    x = np.stack(o, 1)
    for _ in range(150):
        i = r.integers(0, N - SR); d = r.uniform(.03, .09); q = T(d); f = r.uniform(420, 1100); y = np.sin(2 * np.pi * (f * q + f * 3 * q * q)) * np.sin(np.pi * q / d) * r.uniform(.1, .6); p = r.uniform(0, 1); x[i:i + len(y), 0] += y * (1 - p); x[i:i + len(y), 1] += y * p
    return putar(x, 1.5)
# ---------- efek ----------
def env(t, a, k): return np.minimum(t / a, 1) * np.exp(-t * k)
def tambah(x, i, y): i = int(i * SR); y = y[:len(x) - i]; x[i:i + len(y)] += y
def marimba(m, d=.6, v=1): t = T(d); f = hz(m); return v * (np.sin(2 * np.pi * f * t) * env(t, .002, 9) + .35 * np.sin(2 * np.pi * f * 3.93 * t) * env(t, .001, 24))
def bel():
    x = np.zeros(int(4.2 * SR)); r = R(1)
    for k in range(5):
        t = T(2.2); y = sum(a * np.sin(2 * np.pi * f * t + p) * np.exp(-t * q) for f, a, q, p in [(742, 1, 2.4, 0), (1216, .8, 3.1, 1), (1893, .55, 4.4, 2), (2764, .42, 6, 3), (3871, .25, 9, 4), (5230, .15, 14, 5)]); y += hp(r.normal(size=len(t)), 2500) * np.exp(-t * 180) * .8; tambah(x, k * .36, y * (.9 if k % 2 else 1))
    return ruang(x, 1.8, .22)
def klik(): t = T(.06); return np.sin(2 * np.pi * 1450 * t) * env(t, .001, 110) + .4 * np.sin(2 * np.pi * 620 * t) * env(t, .001, 70)
def ketik(): t = T(.03); return bp(R(2).normal(size=len(t)), 1500, 5000) * env(t, .001, 220)
def notif(): x = np.zeros(int(.9 * SR)); tambah(x, 0, marimba(74)); tambah(x, .11, marimba(81)); return ruang(x, .9, .2)
def pesan(): x = np.zeros(int(.9 * SR)); tambah(x, 0, marimba(79)); tambah(x, .09, marimba(83)); tambah(x, .18, marimba(86, .6, .8)); return ruang(x, .9, .2)
def benar(): x = np.zeros(int(1.1 * SR)); tambah(x, 0, marimba(74)); tambah(x, .10, marimba(78)); tambah(x, .20, marimba(81, .8)); return ruang(x, 1.1, .25)
def salah(): x = np.zeros(int(.8 * SR)); tambah(x, 0, marimba(57, .5, .8)); tambah(x, .13, marimba(54, .6, .8)); return ruang(x, .8, .2)
def dering():
    x = np.zeros(int(2.4 * SR))
    for a in (0, 1.1):
        for i, m in enumerate((78, 81, 86, 81, 78, 81)): tambah(x, a + i * .12, marimba(m, .5, .8))
    return ruang(x, .8, .15)
def ketuk():
    x = np.zeros(int(1.1 * SR)); r = R(3)
    for k in range(3): t = T(.25); tambah(x, k * .23, np.sin(2 * np.pi * 185 * t) * env(t, .001, 34) + .6 * np.sin(2 * np.pi * 412 * t) * env(t, .001, 55) + bp(r.normal(size=len(t)), 300, 2400) * env(t, .001, 90) * .8)
    return ruang(x, .8, .2)
def pop(): t = T(.12); return np.sin(2 * np.pi * (420 * t + 2600 * t * t)) * env(t, .002, 30)
def denyut(): t = T(.42); return np.sin(2 * np.pi * (62 * t - 30 * t * t)) * env(t, .006, 17) + np.pad(np.sin(2 * np.pi * 74 * T(.25)) * env(T(.25), .005, 26) * .6, (int(.17 * SR), 0))[:len(t)]
def tetes():
    x = np.zeros(int(2.6 * SR)); r = R(6)
    for a in (.05, .85, 1.5): t = T(.35); f = r.uniform(620, 900); tambah(x, a, np.sin(2 * np.pi * (f * t + 1700 * t * t)) * env(t, .003, 19) + .4 * np.sin(2 * np.pi * f * 2.7 * t) * env(t, .002, 30))
    return ruang(x, 1.6, .35)
def goresan(s, lo, hi, n, d, ac):
    x = np.zeros(int((n * d * 1.5 + .3) * SR)); r = R(s)
    for k in range(n): q = d * r.uniform(.7, 1.3); t = T(q); y = bp(r.normal(size=len(t)), lo, hi) * np.sin(np.pi * t / q) ** .6 * r.uniform(.6, 1) * (1 + ac * np.sin(2 * np.pi * 140 * t)); tambah(x, k * d * 1.45 + .01, y)
    return x
def tulis(): return ruang(goresan(7, 1700, 5200, 7, .11, .5), .7, .15)
def kuas(): return goresan(8, 600, 2600, 1, .16, 0)
def langkah_ubin(): t = T(.16); return np.sin(2 * np.pi * 145 * t) * env(t, .001, 60) + bp(R(9).normal(size=len(t)), 700, 3800) * env(t, .001, 75) * .7 + np.pad(bp(R(10).normal(size=len(t)), 1200, 4200) * env(t, .002, 90) * .3, (int(.045 * SR), 0))[:len(t)]
def langkah_tanah(): t = T(.24); r = R(11); g = np.zeros(len(t)); g[r.integers(0, int(.15 * SR), 60)] = r.uniform(.2, 1, 60); return lp(r.normal(size=len(t)), 420) * env(t, .006, 30) + bp(r.normal(size=len(t)), 900, 4200) * env(t, .012, 24) * .35 + fftconvolve(g, bp(r.normal(size=400), 1500, 6000) * np.exp(-np.arange(400) / 60))[:len(t)] * .25
def pintu_buka():
    t = T(.9); r = R(21); f = 260 + 90 * np.sin(2 * np.pi * 1.3 * t) + 40 * np.sin(2 * np.pi * 5.1 * t); derit = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * (.5 + .5 * np.sin(2 * np.pi * 31 * t)) * np.sin(np.pi * np.clip(t / .8, 0, 1)) ** 1.5
    x = bp(derit, 500, 2600) * .16 + lp(r.normal(size=len(t)), 500) * np.sin(np.pi * np.clip(t / .8, 0, 1)) * .10; tambah(x, 0, bp(r.normal(size=int(.06 * SR)), 900, 4200) * env(T(.06)[:int(.06 * SR)], .001, 80) * .7); return ruang(x, .9, .15)
def pintu_tutup(): t = T(.45); r = R(22); return ruang(np.sin(2 * np.pi * 92 * t) * env(t, .002, 20) + lp(r.normal(size=len(t)), 900) * env(t, .001, 34) * .9 + np.pad(bp(r.normal(size=len(t)), 1500, 5200) * env(t, .001, 90) * .5, (int(.05 * SR), 0))[:len(t)], .45, .2)
def angkat(): t = T(.35); return bp(R(23).normal(size=len(t)), 500, 3400) * np.sin(np.pi * np.clip(t / .3, 0, 1)) ** 2 * .5
def letak(): t = T(.30); r = R(24); return np.sin(2 * np.pi * 118 * t) * env(t, .002, 34) + lp(r.normal(size=len(t)), 1300) * env(t, .001, 48) * .7
def mesin(d, f0, f1):
    t = T(d); f = f0 + (f1 - f0) * t / d; ph = np.cumsum(f) / SR; p = ph % 1.; r = R(12); y = np.exp(-p * 9) * np.sin(2 * np.pi * p * 3.1) + .5 * np.exp(-p * 5) * np.sin(2 * np.pi * p * 7.3 + .4); return lp(y, 1500) + bp(r.normal(size=len(t)), 250, 1900) * (np.exp(-p * 6)) * .22 + .12 * np.sin(2 * np.pi * ph * 11)
def motor(): f = 30; return mesin(int(1.6 * f) / f, f, f)
def starter():
    x = np.zeros(int(1.7 * SR)); t = T(.62); w = np.sin(2 * np.pi * 95 * t + 3 * np.sin(2 * np.pi * 11 * t)) * (.55 + .45 * np.sin(2 * np.pi * 11 * t)) + bp(R(13).normal(size=len(t)), 500, 2600) * .3 * (.5 + .5 * np.sin(2 * np.pi * 11 * t)); tambah(x, 0, w * .5); m = mesin(1.05, 44, 29); m *= np.minimum(T(1.05)[:len(m)] / .05, 1) * np.exp(-T(1.05)[:len(m)] * 1.2); tambah(x, .58, m * 1.1); return x
SEMUA = {k: v for k, v in list(globals().items()) if k.startswith(('mus_', 'amb_'))}; SEMUA.update({k: globals()[k] for k in 'bel klik ketik notif pesan benar salah dering ketuk pop denyut tetes tulis kuas langkah_ubin langkah_tanah motor starter pintu_buka pintu_tutup angkat letak'.split()})
def kerja(n): x = SEMUA[n](); simpan(n, x, 4 if n[:4] == 'mus_' else 3, .80 if n[:4] in ('mus_', 'amb_') else .89); return n, round(len(x) / SR, 1), round(float(np.sqrt((x ** 2).mean()) / np.abs(x).max()), 3)
if __name__ == '__main__':
    with ProcessPoolExecutor(4) as ex:
        for r in ex.map(kerja, sys.argv[1:] or SEMUA): print(*r)
