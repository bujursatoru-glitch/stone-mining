"""Bunyi benda di adegan Reza dan Ladesh: galon, kursi, jangkrik, dan bunyi komedi lain. python3 bunyi_dramok.py <folder game/audio>

Suara orangnya tidak dibuat di sini. Satu-satunya suara mereka ialah rekaman utuh adegan DRAMOK, dan itu hanya ada di paket pribadi
(lihat README).
"""
import os, sys
import numpy as np
from synth import SR, noise, band, save, t_


def _tulis(a):
    out, n = a; save(f'{out}/duo/{n}.ogg', BENDA[n](), .75, 3, loud=None)


def _bilur(f, d, k): t = t_(d); return np.sin(2 * np.pi * f * t) * np.exp(-t * k)


def galon_banting(besar=1., benih=1):
    """Galon plastik kosong menghantam lantai: hantaman, dengung rongga, dan derak dinding tipis."""
    g = np.random.default_rng(benih); d = .62; t = t_(d); o = band(g.standard_normal(len(t)), 60, 3800) * np.exp(-t * 70) * 1.4
    for f, k, a in ((92, 13, 1.3), (148, 11, 1.2), (231, 16, .8), (372, 22, .55), (610, 34, .35), (980, 46, .22)): f *= g.uniform(.94, 1.06) / besar ** .3; o += np.sin(2 * np.pi * f * t * (1 + .05 * np.exp(-t * 30))) * np.exp(-t * k) * a
    o += band(g.standard_normal(len(t)), 700, 3400) * np.exp(-t * 26) * (np.sin(2 * np.pi * 58 * t) > .2) * .45; return np.tanh(o * 1.2)


def galon_pantul(): return galon_banting(.6, 4)[:int(.30 * SR)] * np.exp(-t_(.30) * 6)


def galon_guling():
    d = 1.15; t = t_(d); r = noise(d); ph = np.cumsum(9 - 5 * t / d) / SR; k = np.maximum(0, np.sin(2 * np.pi * ph)) ** 5; o = band(r, 120, 1100) * (.20 + k) * np.exp(-t * 1.6) + .5 * sum(np.sin(2 * np.pi * f * t) for f in (140, 215)) * k * np.exp(-t * 2.2) * .4; o[-int(.1 * SR):] *= np.linspace(1, 0, int(.1 * SR)); return o


def runtuh(): return rangkai_mix([(q, galon_banting(1.0 if i % 2 else .8, 20 + i) * (1 - .06 * i)) for i, q in enumerate((0, .10, .17, .31, .42, .58, .86))] + [(.5, galon_guling() * .5)])


def rangkai_mix(p):
    n = max(int(a * SR) + len(x) for a, x in p); o = np.zeros(n)
    for a, x in p: i = int(a * SR); o[i:i + len(x)] += x
    return o


def jangkrik_sepi():
    """Krik... krik... untuk momen hening."""
    o = []
    for i in range(3):
        for j in range(3): t = t_(.045); o += [np.sin(2 * np.pi * 4300 * t) * np.sin(np.pi * t / .045) * (.7 + .3 * np.sin(2 * np.pi * 180 * t)), np.zeros(int(.022 * SR))]
        o.append(np.zeros(int((.42 if i < 2 else .1) * SR)))
    return np.concatenate(o) * .5


def jeng():
    """Jeng jeng jeng: tiga pukulan dramatis sinetron, dimainkan alat tiup dan genderang rekaan."""
    p = []
    for i, (a, d, ak) in enumerate(((0, .34, (0, 3, 7)), (.38, .34, (0, 3, 6)), (.76, 1.5, (-1, 2, 6, 11)))):
        t = t_(d); e = np.minimum(1, t / .012) * np.exp(-t * (2.2 if i == 2 else 5)); x = sum(sum(np.sin(2 * np.pi * 146.8 * 2 ** (s / 12) * h * t + .3 * np.sin(2 * np.pi * 5.5 * t)) / h ** 1.1 for h in range(1, 9)) for s in ak) * e; p.append((a, x * .22 + _bilur(62, d, 7) * 1.4 + band(noise(d), 200, 6000) * np.exp(-t * 26) * .5))
    return rangkai_mix(p)


def dumtss():
    t = t_(.8); return rangkai_mix([(0, _bilur(150, .16, 26) + band(noise(.16), 300, 3000) * np.exp(-t_(.16) * 40) * .5), (.15, _bilur(104, .22, 20)), (.36, band(noise(.8), 5200, 11000) * np.exp(-t * 6) * .8)])


def gores():
    """Goresan piringan: tanda semua orang mendadak diam."""
    d = .42; t = t_(d); f = 700 + 2300 * np.abs(np.sin(np.pi * t / d * 1.5)) ** 1.5; ph = np.cumsum(f) / SR; r = noise(d); return (band(r, 500, 6000) * np.sin(2 * np.pi * ph) * 1.6 + .5 * np.sin(2 * np.pi * ph)) * np.sin(np.pi * t / d) ** .5


def boing(): d = .5; t = t_(d); return np.sin(2 * np.pi * np.cumsum(170 + 130 * np.exp(-t * 5) * np.sin(2 * np.pi * 13 * t) + 220 * t) / SR) * np.exp(-t * 6) + .3 * np.sin(4 * np.pi * np.cumsum(170 + 220 * t) / SR) * np.exp(-t * 9)


def kursi(): d = .55; t = t_(d); return band(noise(d), 300, 2400) * np.sin(np.pi * t / d) ** .6 * (.5 + .5 * np.sin(2 * np.pi * 21 * t)) * .7 + .25 * np.sin(2 * np.pi * np.cumsum(620 + 260 * np.sin(2 * np.pi * 3 * t)) / SR) * np.sin(np.pi * t / d) ** 2


def tepok(): d = .12; t = t_(d); return band(noise(d), 700, 5200) * np.exp(-t * 60) + _bilur(210, d, 45) * .5


BENDA = dict(galon_banting=galon_banting, galon_pantul=galon_pantul, galon_guling=galon_guling, galon_runtuh=runtuh, krik=jangkrik_sepi, jeng=jeng, dumtss=dumtss, gores=gores, boing=boing, kursi=kursi, tepok=tepok)

if __name__ == '__main__':
    from multiprocessing import Pool
    out = sys.argv[1]; os.makedirs(out + '/duo', exist_ok=True)
    with Pool(4) as p: p.map(_tulis, [(out, n) for n in BENDA])
    print(len(BENDA), 'berkas')
