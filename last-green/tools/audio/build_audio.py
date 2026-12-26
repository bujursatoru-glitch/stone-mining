"""Bangun semua audio ke assets/audio/. Butuh numpy dan ffmpeg (libvorbis)."""
import os, subprocess, sys, zlib
from multiprocessing import Pool
import numpy as np
import synth, music, sfx
SR = synth.SR; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/audio")


def write(x, path, q=None):
    x = np.clip(x, -1, 1); ch = 1 if x.ndim == 1 else 2; pcm = (x * 32767).astype("<i2").tobytes(); os.makedirs(os.path.dirname(path), exist_ok=True)
    if q is None:
        import wave
        with wave.open(path, "wb") as w: w.setnchannels(ch); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm)
    else: subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", str(ch), "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", path], input=pcm, check=True)
    return path


def job(t):
    k, n = t; synth.rng = music.rng = sfx.rng = np.random.default_rng(zlib.crc32(n.encode()))
    if k == "m": x = music.ALL[n](); write(x, f"{OUT}/musik/{n}.ogg", 2.5); return n, len(x) / SR
    if k == "a":
        for a, x in sfx.suasana().items(): write(x / np.abs(x).max() * .7, f"{OUT}/suasana/{a}.ogg", 1.5)
        return n, 0
    f, p = sfx.O[n]; x = f(); x = x / max(1e-9, np.abs(x).max()) * p; e = min(len(x), 200); x[-e:] *= np.linspace(1, 0, e); write(x, f"{OUT}/sfx/{n}.wav"); return n, len(x) / SR


if __name__ == "__main__":
    J = [("m", n) for n in music.ALL] + [("a", "suasana")] + [("s", n) for n in sfx.O]
    if len(sys.argv) > 1: J = [j for j in J if j[1] in sys.argv[1:]]
    with Pool() as p:
        for n, d in p.imap_unordered(job, J, 1): print(f"{n} {d:.1f}s", end="  ")
