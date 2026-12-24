"""Musik latar video, memakai alat bunyi yang sama dengan musik gamenya. python3 iringan.py keluaran.wav [folder suara]
Setiap bagian lagu mengikuti bagian naskah, jadi pergantian suasananya jatuh tepat pada pergantian gambar."""
import os, sys, wave
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio"))
from synth import *
from musik import CH, root, low, arp
import naskah


def main(keluar, folder=None):
    r = naskah.susun(folder)
    k = naskah.KETUK
    bag = [round(x / k) for x in r["bagian"]]
    puncak = r["kalimat"][15][0] / k
    s = Lagu(84, int(r["total"] / k) + 16)

    def akor(i, urut):
        a, b = bag[i], bag[i + 1] if i + 1 < len(bag) else puncak
        out, t, j = [], a, 0
        while t < b - 0.1:
            out.append((t, min(4, b - t), urut[j % len(urut)]))
            t, j = t + 4, j + 1
        return out

    def alas(ak, vol, warm=5, basah=0.55):
        for t, d, c in ak:
            for j, n in enumerate(CH[c].split()):
                s.put(pad(hz(n), (d + 0.7) * k, warm), t, vol, (j - 1.5) * 0.4, basah)

    def petikan(ak, pola, vol, langkah=0.5):
        for t, d, c in ak:
            ns = CH[c].split()
            for i in range(int(d / langkah)):
                p = pola[i % len(pola)]
                if p >= 0: s.put(petik(hz(ns[p]), 2.2 * k, 0.55, 0.997), t + i * langkah + rng.uniform(-.008, .008), vol * (1.15 if i % 4 == 0 else .85), -0.35 + .1 * p, 0.3)

    def dasar(ak, pukul, vol):
        for t, d, c in ak:
            for at, p in pukul:
                if at < d: s.put(bas(hz(low(root(c))), p * k), t + at, vol, 0, 0.05)

    def irama(a, b, kuat):
        for i in range(int((b - a) * 2)):
            s.put(kocok(), a + i * .5, (0.06 if i % 2 else 0.03) * kuat, 0.4, 0.06)
        for i in range(int(b - a)):
            if i % 4 == 0: s.put(dut(up=False), a + i, 0.30 * kuat, -0.05, 0.08)
            if i % 4 == 2: s.put(tak(), a + i, 0.08 * kuat, 0.2, 0.15)
            if i % 8 == 7: s.put(dut(), a + i + .5, 0.18 * kuat, -0.15, 0.08)

    # 1. pembukaan: lapang, petikan jarang, suling jauh
    ak = akor(0, ["G", "Em", "C", "G", "D"])
    alas(ak, 0.055, 4, 0.7)
    petikan(ak, [0, -1, 2, -1, 3, -1, -1, -1], 0.17)
    s.tune(suling, "D5 3 G5 1 A5 2 B5 2 G5 3 r 1", 4, 0.10, 0.2, 0.85)
    s.tune(bilah, "r 2 B5 1 r 5 D6 1 r 5 G5 1 r 5 ", 1, 0.05, -0.4, 0.8, ring=3, soft=True)
    # 2. judul pertama
    t = bag[1]
    s.put(gong(5, 98), t, 0.2, 0, 0.5)
    ak = akor(1, ["G"])
    alas(ak, 0.09, 6)
    dasar(ak, [(0, 3.4)], 0.32)
    s.tune(petik, "D5 .5 G5 .5 A5 .5 B5 2.5", t, 0.4, 0.15, 0.4, ring=2.6, bright=0.75, damp=0.998)
    s.tune(bilah, "D6 .5 G6 .5 r .5 B6 2", t, 0.07, -0.3, 0.6, ring=3, soft=True)
    # 3. desa: tema utama
    ak = akor(2, ["G", "D", "Em", "C"])
    alas(ak, 0.05)
    petikan(ak, [0, 2, 1, 3, 2, 1, 3, 2], 0.18)
    dasar(ak, [(0, 2.2), (2.5, 1.2)], 0.28)
    s.tune(suling, "D5 2 G5 1 A5 1 B5 1.5 A5 .5 F#5 2 G5 1 E5 1 B4 1 D5 1 E5 3 r 1", bag[2], 0.15, 0.2, 0.55)
    # 4. bekerja di kebun: berirama
    a, b = bag[3], bag[4]
    ak = akor(3, ["C", "G", "Em", "D", "C", "D"])
    alas(ak, 0.04)
    petikan(ak, [0, 2, 1, 3, 2, 3, 1, 2], 0.2)
    dasar(ak, [(0, 1.6), (2, 1), (3.5, .5)], 0.36)
    irama(a, b, 1.0)
    s.tune(petik, "E5 1 G5 1 C6 1 B5 1 D5 .5 E5 .5 G5 1 B4 2 G5 .5 A5 .5 B5 1 G5 1 E5 1 D5 1 E5 .5 F#5 .5 A5 2 G5 1 E5 1", a, 0.32, 0.2, 0.3, ring=2.2, bright=0.75, damp=0.998)
    # 5. tantangan: gelap, denyut rendah
    a, b = bag[4], bag[5]
    ak = akor(4, ["Em", "C", "Am", "Em", "Bm"])
    s.put(gong(6, 62), a, 0.24, 0, 0.6)
    alas(ak, 0.085, 5, 0.6)
    dasar(ak, [(0, 1.8), (2, 1.8)], 0.34)
    for i in range(int(b - a)):
        s.put(dut(.4, False), a + i, 0.26 if i % 2 == 0 else 0.13, 0, 0.35)
    s.tune(bilah, "E5 1.5 G5 .5 B5 2 r 4 A5 1.5 G5 .5 E5 2 r 4", a + 2, 0.12, 0.25, 0.7, ring=3, soft=True)
    s.tune(suling, "B4 3 r 1 C5 3 r 1", a + 8, 0.08, -0.25, 0.85, breath=0.2)
    # 6. dunia yang hidup: penuh dan hangat
    a, b = bag[5], bag[6]
    ak = akor(5, ["G", "D", "Em", "C", "G", "Am", "D"])
    alas(ak, 0.055)
    petikan(ak, [0, 2, 1, 3, 2, 3, 1, 2], 0.2)
    dasar(ak, [(0, 1.6), (2, 1), (3.5, .5)], 0.38)
    irama(a, b, 1.15)
    s.tune(suling, "B5 1.5 A5 .5 G5 2 A5 1 F#5 1 D5 2 E5 1 G5 1 B5 2 A5 1 G5 1 E5 2 D5 2 G5 1 B5 1", a, 0.17, 0.25, 0.5)
    s.tune(bilah, "G5 .5 B5 .5 D6 1 B5 1 G5 1 F#5 .5 A5 .5 D6 1 A5 2 G5 .5 B5 .5 E6 1 B5 2 G5 .5 C6 .5 E6 1 C6 2 ", a, 0.09, -0.35, 0.45, ring=2.2)
    # 7. harapan: menipis lagi
    ak = akor(6, ["C", "G", "Am", "D"])
    alas(ak, 0.065, 5, 0.6)
    petikan(ak, [0, 1, 2, 3, 2, 3, 1, 2], 0.18)
    dasar(ak, [(0, 3)], 0.26)
    s.tune(petik, "G5 1.5 E5 .5 C5 2 D5 1 G5 1 B5 2 A5 1.5 G5 .5 E5 2", bag[6], 0.32, 0.15, 0.4, ring=2.6, bright=0.7, damp=0.998)
    # 8. penutup: menahan napas, lalu judul
    ak = akor(7, ["C", "D"])
    alas(ak, 0.08, 6, 0.6)
    petikan(ak, [0, 1, 2, 3, 2, 3, 1, 2], 0.15)
    t = puncak
    s.put(gong(6, 98), t, 0.3, 0, 0.55)
    s.put(dut(.7, False), t, 0.4, 0, 0.4)
    for n in "G2 D3 G3 B3 D4 G4".split():
        s.put(pad(hz(n), 8 * k, 6), t, 0.10, rng.uniform(-.6, .6), 0.55)
    s.put(bas(hz("G2"), 6 * k), t, 0.4, 0, 0.1)
    s.tune(tiup, "D5 1 G5 1 A5 1 B5 4", t, 0.10, 0, 0.6)
    s.tune(petik, "D5 .5 G5 .5 A5 .5 B5 .5 D6 1 B5 1 G5 3", t, 0.36, 0.2, 0.45, ring=2.8, bright=0.75, damp=0.998)
    s.tune(bilah, "G6 1 D6 1 B5 1 G6 3", t + .5, 0.08, -0.35, 0.7, ring=3.5, soft=True)

    x = s.done(2.8)[: int((r["total"]) * SR)]
    x -= x.mean(0)
    x = np.tanh(x / np.sqrt((x ** 2).mean()) * 0.13 * 1.1) / 1.1
    n = int(2.2 * SR); x[-n:] *= np.linspace(1, 0, n)[:, None] ** 1.5
    x[: SR // 2] *= np.linspace(0, 1, SR // 2)[:, None]
    x *= min(1, .89 / np.abs(x).max())
    with wave.open(keluar, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    main(*sys.argv[1:])
