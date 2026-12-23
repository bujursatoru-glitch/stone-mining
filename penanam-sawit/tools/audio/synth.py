"""Alat bunyi: instrumen, saringan, gema, dan penulis OGG. Hanya butuh numpy dan ffmpeg."""
import os, subprocess, wave
import numpy as np

SR = 32000
rng = np.random.default_rng(7)
NAMES = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def hz(n):
    """'E5' -> frekuensi."""
    return 440.0 * 2 ** ((NAMES[n[:-1]] + (int(n[-1]) + 1) * 12 - 69) / 12)


def t_(d):
    return np.arange(int(d * SR)) / SR


def env(n, a=0.005, r=0.05):
    e = np.ones(n)
    a, r = max(1, int(a * SR)), max(1, int(r * SR))
    e[:a] = np.linspace(0, 1, a)[: n]
    e[-r:] *= np.linspace(1, 0, r)[-n:]
    return e


def band(x, lo=0.0, hi=1e9, soft=0.25):
    """Saringan lolos-pita lewat FFT. Melingkar, jadi suara latar tetap menyambung saat diulang."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = np.ones_like(f)
    if lo > 0:
        g *= 1 / (1 + (lo / np.maximum(f, 1e-6)) ** (1 / soft))
    if hi < SR / 2:
        g *= 1 / (1 + (f / hi) ** (1 / soft))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def noise(d):
    return rng.standard_normal(int(d * SR))


# ------------------------------------------------------------------ instrumen
_cache = {}


def petik(f, d, bright=0.55, damp=0.996):
    """Senar petik Karplus-Strong: sape' dan gitar."""
    k = ("p", round(f, 2), round(d, 2), bright, damp)
    if k not in _cache:
        n = int(d * SR)
        N = max(4, int(SR / f - 0.5))
        b = np.random.default_rng(int(f * 10)).uniform(-1, 1, N)
        s = np.fft.rfft(b)
        s *= 1 / (1 + (np.arange(len(s)) / (len(s) * bright)) ** 4)
        b = np.fft.irfft(s, N)
        b -= b.mean()
        out = np.zeros(n + N)
        prev = b
        for i in range(0, n, N):
            out[i:i + N] = prev[: len(out[i:i + N])]
            prev = damp * 0.5 * (prev + np.roll(prev, 1))
        x = out[:n] * env(n, 0.001, min(0.12, d * 0.4))
        # penalaan halus: periode bulat digeser ke nada yang tepat
        real = SR / (N + 0.5)
        idx = np.arange(n) * f / real
        x = np.interp(np.minimum(idx, n - 1), np.arange(n), x)
        _cache[k] = x / (np.abs(x).max() + 1e-9)
    return _cache[k]


def suling(f, d, breath=0.12):
    t = t_(d)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.18) * 4, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    x = np.sin(ph) + 0.32 * np.sin(2 * ph) + 0.1 * np.sin(3 * ph)
    air = band(noise(d), f * 0.8, f * 2.6) if d > 0.02 else 0
    return (x + breath * air) * env(len(t), 0.045, min(0.12, d * 0.4)) * 0.7


def bilah(f, d, soft=False):
    """Bilah logam: saron dan kalimba."""
    t = t_(d)
    parts = [(1, 1, 3.2), (2.76, 0.34, 6), (5.4, 0.14, 11)] if not soft else [(1, 1, 3.6), (3.0, 0.12, 9), (6.1, 0.05, 16)]
    x = sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t * k) for m, a, k in parts if f * m < SR * 0.45)
    return x * env(len(t), 0.002, 0.04)


def kayu(f, d):
    t = t_(d)
    return (np.sin(2 * np.pi * f * t) * np.exp(-t * 9) + 0.3 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t * 24)) * env(len(t), 0.001, 0.02)


def bas(f, d):
    t = t_(d)
    x = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t) + 0.12 * np.sin(6 * np.pi * f * t)
    return x * np.exp(-t * 1.6) * env(len(t), 0.008, 0.06)


def pad(f, d, warm=5):
    t = t_(d)
    x = 0
    for det in (-0.004, 0.0, 0.005):
        for h in range(1, warm + 1):
            if f * h < SR * 0.4:
                x = x + np.sin(2 * np.pi * f * (1 + det) * h * t + det * 900 * h) / h ** 1.6
    return x * env(len(t), min(0.5, d * 0.35), min(0.6, d * 0.4)) * 0.35


def tiup(f, d):
    """Tiup logam lembut untuk malam penghargaan."""
    t = t_(d)
    e = env(len(t), 0.06, min(0.18, d * 0.4))
    x = sum(np.sin(2 * np.pi * f * h * t) / h ** (1.9 - 0.7 * e.max()) for h in range(1, 8) if f * h < SR * 0.4)
    return x * e * 0.5


def dut(d=0.32, up=True):
    t = t_(d)
    f = 72 + 70 * (1 - np.exp(-t * 14)) if up else 150 * np.exp(-t * 9) + 52
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9) * env(len(t), 0.002, 0.03)


def tak(d=0.09):
    t = t_(d)
    return (np.sin(2 * np.pi * 420 * t) * 0.6 + band(noise(d), 1400, 6000)) * np.exp(-t * 48)


def kocok(d=0.07, k=55):
    t = t_(d)
    return band(noise(d), 5200, 14000) * np.exp(-t * k) * env(len(t), 0.006, 0.01)


def gong(d=4.0, f=82):
    t = t_(d)
    return sum(a * np.sin(2 * np.pi * f * m * t + m) * np.exp(-t * k) for m, a, k in [(1, 1, 0.9), (1.52, 0.5, 1.3), (2.31, 0.3, 1.9), (3.7, 0.18, 3)]) * env(len(t), 0.01, 0.3)


# ------------------------------------------------------------------ penata lagu
class Lagu:
    """Penyangga melingkar: ekor nada di akhir lagu jatuh ke awal, jadi pengulangannya tidak terdengar."""

    def __init__(self, bpm, beats):
        self.b = 60 / bpm
        self.n = int(round(beats * self.b * SR))
        self.L = np.zeros(self.n)
        self.R = np.zeros(self.n)
        self.wet = np.zeros(self.n)

    def put(self, x, beat, vol=1.0, pan=0.0, wet=0.2):
        i = int(beat * self.b * SR) % self.n
        idx = (np.arange(len(x)) + i) % self.n
        l, r = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        np.add.at(self.L, idx, x * vol * l)
        np.add.at(self.R, idx, x * vol * r)
        np.add.at(self.wet, idx, x * vol * wet)

    def tune(self, inst, text, at=0.0, vol=0.5, pan=0.0, wet=0.25, ring=1.0, swing=0.0, **kw):
        """'E5 1 G5 .5 r 1': nada dan panjangnya dalam ketuk."""
        w = text.split()
        for n, d in zip(w[::2], w[1::2]):
            d = float(d)
            if n != "r":
                hum = rng.uniform(-0.006, 0.006)
                off = swing if abs((at % 1) - 0.5) < 0.01 else 0
                self.put(inst(hz(n), d * self.b * ring + 0.05, **kw), at + off + hum, vol * rng.uniform(0.88, 1.06), pan, wet)
            at += d
        return at

    def done(self, room=1.6):
        n = int(room * SR)
        out = []
        for k, dry in enumerate((self.L, self.R)):
            ir = np.zeros(self.n)
            g = np.random.default_rng(40 + k)
            m = min(n, self.n)
            ir[:m] = g.standard_normal(m) * np.exp(-np.arange(m) / SR * 4.6 / room)
            ir[: int(0.012 * SR)] = 0
            ir = band(ir, 180, 5200)
            ir /= np.sqrt((ir ** 2).sum())
            out.append(dry + np.fft.irfft(np.fft.rfft(self.wet) * np.fft.rfft(ir), self.n) * 1.1)
        return np.stack(out, 1)


def save(path, x, peak=0.8, q=2.0, loud=None):
    x = np.asarray(x, float)
    if x.ndim == 1:
        x = x[:, None]
    x = x - x.mean(0)
    if loud:
        x = x / (np.sqrt((x ** 2).mean()) + 1e-9) * loud
        x = np.tanh(x * 1.1) / 1.1
        x *= min(1.0, peak / np.abs(x).max())
    else:
        x = x / (np.abs(x).max() + 1e-9) * peak
    tmp = path + ".wav"
    with wave.open(tmp, "wb") as w:
        w.setnchannels(x.shape[1]); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(q), "-map_metadata", "-1", path], check=True)
    os.remove(tmp)
