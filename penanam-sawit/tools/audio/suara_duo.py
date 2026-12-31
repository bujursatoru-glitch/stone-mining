"""Bank suara Reza Auditore dan Ladesh Gimank, plus bunyi galon: python3 suara_duo.py <folder game/audio>

Semua suara di sini buatan mesin dan orisinal. Rekaman asli orang di video acuan TIDAK dipakai. Kalau pemiliknya memberi izin,
rekamannya bisa dipasang tanpa mengubah kode (lihat bagian suara di README).
"""
import json, os, sys
from vokal import *
from synth import noise, band, t_

R, L = 'auditore', 'ladesh'
naik = ((0, 1), (.6, 2), (1, 7)); datar = ((0, 1), (.7, 0), (1, -3))


def rangkai(*x):
    o = []
    for q in x: o.append(np.zeros(int(q * SR)) if isinstance(q, (int, float)) else q)
    return np.concatenate(o)


def ngik(o, n=4, f=26., benih=2): return tawa(o, n, f, 3., .16, 'i', .15, False, 1.2, benih)


# nama -> (teks takarir, pembuat gelombang)
BANK = {
    R: {
        'tawa0': ('HAHAHAHA!', lambda: tawa(R, 7, 20.5, 8., .205, benih=3)), 'tawa1': ('Hahaha... aduh... hahaha!', lambda: rangkai(tawa(R, 4, 19, 5., .19, benih=5), tawa(R, 6, 22, 9., .20, benih=6))),
        'tawa2': ('Hihihi-HAHAHA!', lambda: rangkai(ngik(R, 5, 24), tawa(R, 6, 21, 9., .21, benih=8))), 'tawa3': ('Hah... hah... hahaha...', lambda: rangkai(hisapan(R, .3, 4), .05, tawa(R, 3, 14, 5., .26, teriak=.1, benih=9), tawa(R, 3, 11, 5., .28, teriak=0, benih=10))),
        'cekikik0': ('Hihihi...', lambda: ngik(R, 6, 22, 11)), 'kaget0': ('HAH?!', lambda: ucap('haaah?', R, ((0, 12), (.4, 17), (1, 20)), teriak=.55)), 'kaget1': ('EH! EH! EH!', lambda: ucap('êh, êh, êh', R, ((0, 9), (.3, 12), (.6, 15), (1, 18)), teriak=.4, laju=1.2, akhir=1.2)),
        'panik0': ('AAAAAAH!', lambda: ucap('aaaaaaaaah', R, ((0, 18), (.15, 27), (.7, 26), (1, 19)), teriak=.8)), 'panik1': ('Udahlah! Udahlah! Udahlah!', lambda: ucap('udah lah, udah lah, udah lah', R, ((0, 8), (.3, 13), (.36, 10), (.65, 17), (.7, 14), (.95, 21), (1, 18)), teriak=.35, laju=1.2)),
        'panik2': ('Tolong! Tolong!', lambda: ucap('toloooong, toloooong', R, ((0, 10), (.35, 17), (.5, 12), (.9, 21), (1, 17)), teriak=.6)), 'kesal0': ('Aduuuh!', lambda: ucap('aduuuh', R, ((0, 6), (.3, 11), (1, 1)), teriak=.25)), 'kesal1': ('Aku udah muak!', lambda: ucap('aku udah muaak', R, ((0, 5), (.4, 7), (.75, 13), (1, 4)), teriak=.25, laju=.9)),
        'kesal2': ('Kok aku lagi?!', lambda: ucap('kok aku lagii?', R, ((0, 5), (.5, 8), (1, 16)), teriak=.2, laju=.88)), 'panggil0': ('Deeesh!', lambda: ucap('dêêêêsh', R, ((0, 6), (.4, 12), (1, 7)), teriak=.3)), 'panggil1': ('Ladesh, sini!', lambda: ucap('ladês, sini', R, ((0, 3), (.4, 8), (.6, 5), (1, 11)), teriak=.2)),
        'debat0': ('Aku salah apa?', lambda: ucap('aku salah apa?', R, ((0, 3), (.5, 6), (.8, 13), (1, 10)), teriak=.15, laju=.92)), 'debat1': ('Enak aja!', lambda: ucap('ênak, ajaa', R, ((0, 6), (.35, 12), (1, 3)), teriak=.15, laju=.95)), 'debat2': ('Percuma! Percuma!', lambda: ucap('percuma, percumaa', R, ((0, 5), (.35, 10), (.5, 7), (.85, 14), (1, 6)), teriak=.2, laju=.9)),
        'komentar0': ('Lah...', lambda: ucap('laaah', R, ((0, 4), (.5, 1), (1, -3)))), 'komentar1': ('Waduh, waduh.', lambda: ucap('waduh, waduh', R, ((0, 3), (.3, 6), (.5, 2), (.8, 5), (1, -2)))), 'komentar2': ('Santai, Bos.', lambda: ucap('santaai, bos', R, ((0, 2), (.5, 4), (1, -3)))),
        'hening0': ('...ehem.', lambda: ucap('êhêm', R, ((0, 2), (1, -2)), napas=.2)), 'kantuk0': ('Hoaaahm...', lambda: ucap('hooaaaahm', R, ((0, 2), (.35, 9), (1, -4)), napas=.3)),
    },
    L: {
        'tawa0': ('Huahahaha!', lambda: tawa(L, 7, 17.5, 8., .225, benih=13)), 'tawa1': ('Hehehe... HAHAHA!', lambda: rangkai(tawa(L, 4, 9, 2., .19, 'ê', .05, False, 1., 14), tawa(L, 6, 19, 8., .21, benih=15))),
        'tawa2': ('Wakakakak!', lambda: rangkai(ucap('wa', L, ((0, 10), (1, 16)), akhir=1.), tawa(L, 7, 20, 7., .165, benih=16))), 'cekikik0': ('Hehehe...', lambda: tawa(L, 5, 7, 3., .18, 'ê', 0., False, 1., 17)), 'cekikik1': ('Khikhikhi...', lambda: tawa(L, 6, 14, 3., .15, 'i', 0., False, 1.5, 18)),
        'kaget0': ('Lho?!', lambda: ucap('looo?', L, ((0, 5), (.4, 9), (1, 16)), teriak=.3)), 'kaget1': ('WADAW!', lambda: ucap('wadaaaw', L, ((0, 9), (.45, 18), (1, 8)), teriak=.55)), 'panik0': ('WOOOI!', lambda: ucap('wooooooi', L, ((0, 10), (.3, 19), (.8, 18), (1, 13)), teriak=.7)),
        'kesal0': ('Hadeh.', lambda: ucap('hadêêh', L, ((0, 3), (.4, 5), (1, -4)))), 'kesal1': ('Kamu yang gila!', lambda: ucap('kamu yang gilaa', L, ((0, 6), (.4, 8), (.75, 15), (1, 5)), teriak=.2, laju=.9)), 'kesal2': ('Galon siapa ini?!', lambda: ucap('galon siapa inii?', L, ((0, 6), (.4, 9), (1, 17)), teriak=.4)),
        'panggil0': ('Zaaa! Reza!', lambda: ucap('zaaaa, rêzaa'.replace('z', 's'), L, ((0, 5), (.4, 12), (.5, 7), (.8, 14), (1, 8)), teriak=.35)), 'panggil1': ('Woi, sini!', lambda: ucap('woi, sini', L, ((0, 6), (.3, 10), (1, 5)), teriak=.25)),
        'debat0': ('Lah, kamu juga!', lambda: ucap('lah, kamu juga', L, ((0, 5), (.4, 8), (.8, 12), (1, 3)), teriak=.25)), 'debat1': ('Bukan aku!', lambda: ucap('bukan akuu', L, ((0, 5), (.5, 11), (1, 6)), teriak=.12, laju=.88)), 'debat2': ('Mana buktinya?', lambda: ucap('mana buktinya?', L, ((0, 4), (.5, 7), (1, 14)), teriak=.1, laju=.86)),
        'komentar0': ('Cie, ngambek.', lambda: ucap('ciêêêê, ngambêk', L, ((0, 4), (.35, 11), (.5, 5), (1, 0)), laju=.9)), 'komentar1': ('Lemah!', lambda: ucap('lemaaah', L, ((0, 3), (.5, 7), (1, -3)))), 'komentar2': ('Mantap.', lambda: ucap('mantaap', L, ((0, 2), (.5, 5), (1, -4)))),
        'percuma0': ('Percuma aku nge-gym!', lambda: ucap('percuma, aku ngê jiiim', L, ((0, 4), (.35, 9), (.5, 5), (.85, 12), (1, 3)), teriak=.3, laju=.92)),
        'hening0': ('...hmm.', lambda: ucap('hmmmmm', L, ((0, 1), (.5, 3), (1, -3)))), 'kantuk0': ('Ngrook... fiuh...', lambda: ngorok()),
    },
}
SUKU = ('ba', 'da', 'ga', 'ma', 'na', 'la', 'ya', 'wa', 'ti', 'ku', 'lo', 'nê')          # suku kata untuk gumam: mengiringi dialog yang tidak punya rekaman


def ngorok():
    g = np.random.default_rng(5); d = .95; t = t_(d); r = g.standard_normal(len(t)); getar = np.maximum(0, np.sin(2 * np.pi * np.cumsum(31 + 6 * np.sin(np.pi * t / d)) / SR)) ** 2; a = band(r * getar, 140, 1500) * np.sin(np.pi * t / d) ** .8; b = band(noise(.7), 900, 2600) * np.sin(np.pi * t_(.7) / .7) ** 2 * .25; f = np.sin(2 * np.pi * np.cumsum(np.linspace(1500, 700, len(t_(.7)))) / SR) * np.sin(np.pi * t_(.7) / .7) ** 2 * .10
    return rangkai(a / np.abs(a).max(), .12, b + f)


# ---------------------------------------------------------------- bunyi benda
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


def kerja(a):
    out, o, n = a
    if o == 'benda': save(f'{out}/duo/{n}.ogg', BENDA[n](), .75, 3, loud=None); return 0
    y = BANK[o][n][1]() if n in BANK[o] else ucap(n[5:], o, ((0, 3), (.4, 5), (1, 1)), laju=1.35, akhir=1.); save(f'{out}/duo/{o}_{n}.ogg', y, .8, 2.2); return len(y) / SR


if __name__ == '__main__':
    from multiprocessing import Pool
    out = sys.argv[1]; os.makedirs(out + '/duo', exist_ok=True); T = [(out, o, n) for o in BANK for n in (*BANK[o], *('suku_' + s.replace('ê', 'e') for s in SUKU))] + [(out, 'benda', n) for n in BENDA]
    with Pool(4) as p: lama = p.map(kerja, T, 2)
    d = {o: {n: [BANK[o][n][0], round(l, 2)] for (_, q, n), l in zip(T, lama) if q == o and n in BANK[o]} for o in BANK}; json.dump(d, open(out + '/../data/suara_duo.json', 'w'), ensure_ascii=False, indent=1)
    print(len(T), 'berkas', sum(os.path.getsize(f'{out}/duo/{f}') for f in os.listdir(out + '/duo') if f.endswith('.ogg')) // 1024, 'KB', 'detik', round(sum(lama), 1))
