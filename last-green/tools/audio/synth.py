"""Synthesizer kecil: instrumen, drum, dan gema sirkular (supaya musik berulang tanpa sambungan)."""
import numpy as np
SR = 44100
N = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}; N.update({"Db": 1, "Eb": 3, "Gb": 6, "Ab": 8, "Bb": 10})
rng = np.random.default_rng(11)


def hz(n): return 440 * 2 ** ((N[n[:-1]] + 12 * (int(n[-1]) + 1) - 69) / 12) if isinstance(n, str) else 440 * 2 ** ((n - 69) / 12)
def tt(d): return np.arange(int(d * SR)) / SR


def filt(x, lo=0, hi=20000, soft=.5):
    """Saringan FFT halus (turunan ~12 dB/okt)."""
    n = len(x); f = np.fft.rfftfreq(n, 1 / SR); X = np.fft.rfft(x); g = 1 / np.sqrt(1 + (f / hi) ** 4); g = g * (1 / np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** 4) if lo else 1); return np.fft.irfft(X * g, n)


def env(n, a, r, s=1.0, d=0.0):
    e = np.ones(n) * s; a = max(1, int(a * SR)); r = max(1, int(r * SR)); d = int(d * SR); e[:a] = np.linspace(0, 1, a)[:n]
    if d: e[a:a + d] = np.linspace(1, s, d)[:max(0, n - a)][:len(e[a:a + d])]
    r = min(r, n); e[-r:] *= np.linspace(1, 0, r) ** 1.5; return e


def piano(f, d, v=.8):
    t = tt(d + 1.6); o = np.zeros_like(t)
    for k in range(1, 9):
        fk = f * k * np.sqrt(1 + .0004 * k * k)
        if fk > 9000: break
        o += np.sin(2 * np.pi * fk * t + k) * np.exp(-t * (1.1 + .55 * k) * (f / 262) ** .45) * (.9 ** k) / k ** (1.25 + .6 * (1 - v))
    ham = filt(rng.normal(0, 1, len(t)) * np.exp(-t * 90), 200, 2200) * .22; e = np.minimum(1, t / .004); rel = np.where(t > d, np.exp(-(t - d) * 4.5), 1); return (o * .5 + ham) * e * rel * v


def kalimba(f, d, v=.6): t = tt(1.7); return (np.sin(2 * np.pi * f * t) * np.exp(-t * 3.2) + .35 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 9) + .16 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 20)) * np.minimum(1, t / .002) * v * .5
def pluck(f, d, v=.6):
    """Senar petik (Karplus-Strong lewat penjumlahan parsial)."""
    t = tt(d + .9); o = sum(np.sin(2 * np.pi * f * k * t) * np.exp(-t * (1.6 + k * .9)) * abs(np.sin(k * .72)) / k ** 1.1 for k in range(1, 12) if f * k < 9000); return o * np.minimum(1, t / .003) * np.where(t > d + .3, np.exp(-(t - d - .3) * 6), 1) * v * .55
def saws(f, t, det=(-.07, .0, .08), hi=1400, ph=0):
    """Gergaji lembut berlapis; f boleh berupa deret waktu (vibrato)."""
    o = np.zeros_like(t); fm = float(np.mean(f)); base = np.cumsum(np.broadcast_to(f, t.shape)) / SR
    for j, c in enumerate(det):
        q = 2 ** (c / 12)
        for k in range(1, 26):
            if fm * q * k > 9000: break
            o += np.sin(2 * np.pi * q * k * base + ph + j * 2 + k * .3) / k / np.sqrt(1 + (fm * q * k / hi) ** 4)
    return o / len(det)
def pad(f, d, v=.4, hi=900): t = tt(d + 1.2); return saws(f, t, (-.09, .0, .10), hi) * env(len(t), .9, 1.8) * (1 + .12 * np.sin(2 * np.pi * .23 * t + f)) * v * .5
def strings(f, d, v=.5, hi=2600): t = tt(d + .12); return saws(f * (1 + .003 * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t / .4)), t, (-.06, .05), hi) * env(len(t), .02 if d < .4 else .10, .12) * v * .6
def brass(f, d, v=.6): t = tt(d + .15); o = saws(f * (1 + .002 * np.sin(2 * np.pi * 5 * t)), t, (-.05, .06), 1100 + f * 1.4); return np.tanh(o * 1.7) * env(len(t), .05, .16, .8, .15) * v * .6
def bass(f, d, v=.7): t = tt(d + .05); o = saws(f, t, (0, .05), 520) + .6 * np.sin(2 * np.pi * f * t); return np.tanh(o * 1.2) * env(len(t), .006, .05, .7, .12) * v * .7
def choir(f, d, v=.3): t = tt(d + 1); o = saws(f * (1 + .004 * np.sin(2 * np.pi * 4.6 * t)), t, (-.12, 0, .12), 6000); return (filt(o, 480, 1050) + .5 * filt(o, 2300, 3000)) * env(len(t), .6, 1.2) * v
def kick(v=1.0): t = tt(.34); return np.tanh(np.sin(2 * np.pi * (46 * t + 92 / 28 * (1 - np.exp(-t * 28)))) * np.exp(-t * 9) * 1.8 + rng.normal(0, .3, len(t)) * np.exp(-t * 300)) * v
def snare(v=.7): t = tt(.26); return (filt(rng.normal(0, 1, len(t)), 1200, 9000) * np.exp(-t * 20) * .9 + np.sin(2 * np.pi * 190 * t) * np.exp(-t * 26) * .7) * v
def hat(v=.3, o=False): t = tt(.24 if o else .06); return filt(rng.normal(0, 1, len(t)), 7000, 15000) * np.exp(-t * (14 if o else 70)) * v
def tom(f=90, v=.9): t = tt(.55); return np.tanh((np.sin(2 * np.pi * (f * t + f * .6 / 20 * (1 - np.exp(-t * 20)))) * np.exp(-t * 7) + filt(rng.normal(0, 1, len(t)), 100, 900) * np.exp(-t * 30) * .5) * 1.5) * v
def metal(v=.5, f=310, d=.7): t = tt(d); return sum(np.sin(2 * np.pi * f * r * t + r) * np.exp(-t * (5 + 3 * r)) / r ** .5 for r in (1, 1.47, 2.09, 2.56, 3.41, 4.62)) * v * .3
def noise(d): return rng.normal(0, 1, int(d * SR))


class Mix:
    """Mixer stereo melingkar: ekor nada yang melewati akhir kembali ke awal."""
    def __init__(s, dur): s.n = int(round(dur * SR)); s.dry = np.zeros((s.n, 2)); s.wet = np.zeros((s.n, 2))
    def add(s, x, at, pan=0.0, send=.3, g=1.0):
        i = (int(at * SR) + np.arange(len(x))) % s.n; l, r = np.cos((pan + 1) * np.pi / 4) * 1.2, np.sin((pan + 1) * np.pi / 4) * 1.2
        for c, k in ((0, l), (1, r)): np.add.at(s.dry[:, c], i, x * k * g); np.add.at(s.wet[:, c], i, x * k * g * send)
    def out(s, rev=2.4, size=.9, lo=180, hi=4200, peak=.86, drive=.62):
        t = tt(min(rev * 1.4, s.n / SR)); o = s.dry.copy(); g = np.random.default_rng(5)
        for c in (0, 1):
            ir = g.normal(0, 1, len(t)) * np.exp(-t * 6.9 / rev) * np.minimum(1, t / .012); ir = filt(ir, lo, hi); ir /= np.sqrt((ir ** 2).sum()); q = np.zeros(s.n); q[:len(ir)] = ir
            o[:, c] += np.fft.irfft(np.fft.rfft(s.wet[:, c]) * np.fft.rfft(q), s.n) * size
        o = np.tanh(o * drive / max(1e-6, np.percentile(np.abs(o), 99.9)) * 1.0); return o / np.abs(o).max() * peak
