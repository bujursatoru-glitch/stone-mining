"""Gerak pergaulan untuk semua warga: berdebat, meminta maaf, menengok, menahan tawa, bingung, menunjuk, dan berlari.

Lembarnya terpisah (game/art/skin/sosial.png, dirakit susun_sosial.py) supaya hanya dimuat saat dibutuhkan. Tiap gerak dibuat berbeda
sedikit menurut orangnya: yang tua lebih pelan dan rendah, yang muda lebih lebar.
"""
import gerak
from gerak import *
from gerak_hidup import f_tunjuk, f_semangat, f_lelah
from gerak_duo import f_cekikik


def f_debat_w(u, gy=0):
    """Berdebat. Tiga cara menurut orangnya: menghitung alasan, membuka kedua tangan, atau menunjuk-nunjuk sambil berkacak pinggang."""
    s = math.sin(TAU * u); b = .5 + .5 * s; p = diam(u); p['cr'] = (.08 * s, .13, 0); p['hr'] = (-.08 * s, -.03, .08 * s); p['mulut'] = 2 if s > -.2 else 1; p['h'] = (.5 * s, -.8, -.6 - .5 * b)
    if gy == 0: p['tl'] = ('ik', (3.2, -10.6, 28.0), (1, .5, -.5)); p['tk'] = ('ik', (-1.4, -10.8, 29.6 + 5.6 * b), (-1, .4, -.6))
    elif gy == 1: p['tl'] = ('ik', (9.0 + 1.6 * b, -8.0, 27 + 6.0 * b), (1, .5, -.5)); p['tk'] = ('ik', (-9.0 - 1.6 * b, -8.0, 27 + 6.0 * b), (-1, .5, -.5)); p['hr'] = (-.06 * s, -.10 * b, .12 * s)
    else: p['tl'] = ('ik', (6.8, -.6, 22.6), (1, .9, .2)); p['tk'] = ('ik', (-4.4, -12.6 - 1.4 * b, 31 + 6.5 * b), (-1, .4, -.6))
    return p, None


def f_maaf(u):
    """Meminta maaf: kedua telapak bertemu di dada, badan membungkuk, kepala menunduk, lalu naik sedikit untuk melihat reaksinya."""
    a = float(kunci([(0, .55), (.35, 1), (.7, .9), (1, .55)], u)); p = pose(h=(0, 1.6 * a, -.6 * a), pr=(0, .10 * a, 0), cr=(0, .12 + .34 * a, 0), hr=(0, .05 + .20 * a, 0), kl=(2.6, -.4, 0, 0), kk=(-2.6, .4, 0, 0),
        tl=('dad', (.7, -7.6, -4.0), (1, .5, -.6)), tk=('dad', (-.7, -7.6, -4.0), (-1, .5, -.6)), mata='tutup' if .2 < u < .8 else 'buka', mulut=1)
    return p, None


def f_tengok(u):
    """Menengok ke satu sisi, diam sebentar, lalu ke sisi lain. Satu tangan memayungi mata saat melihat jauh."""
    a = (-.72, -.72, .0, .72)[int(u * 4) % 4]; p = diam(0); p['cr'] = (a * .28, .02, 0); p['hr'] = (a, -.05, .05 * np.sign(a)); p['mata'] = 'buka'
    if a > .1: p['tk'] = ('kep', (-3.0, -6.4, 3.6), (-1, .2, -.5))
    return p, None


def f_bingung_w(u):
    """Bingung: satu tangan menggaruk kepala yang miring, tangan lain terbuka bertanya."""
    s = math.sin(TAU * u); p = diam(u); p['tk'] = ('kep', (-4.8 + .8 * s, .6, 6.4 + .8 * s), (-1, .2, -.3)); p['tl'] = ('ik', (9.4, -7.0, 26.5 + .8 * s), (1, .6, -.3)); p['hr'] = (.10 * s, .02, .26); p['cr'] = (0, .02, -.06); p['mulut'] = 1; return p, None


def gaya(n): return sum(map(ord, n)) % 3


def f_suap(u):
    """Menyuap atau meneguk: tangan kanan naik ke mulut, kepala sedikit mundur, lalu turun sambil mengunyah."""
    a = 1. if u < .5 else 0.; p = diam(0); p['tk'] = ('kep', (-.8, -7.0, -2.6), (-1, .5, -.6)) if a else ('ik', (-2.0, -9.4, 27.5), (-1, .6, -.4)); p['tl'] = ('ik', (4.6, -8.0, 24.5), (1, .6, -.3)); p['hr'] = (0, -.10 * a + .06 * (1 - a), 0); p['mulut'] = 2 if a else 0; p['mata'] = 'buka' if a else 'tutup'; return p, None


def f_jabat(u):
    """Menjabat tangan orang di depannya: tangan kanan terulur dan terayun."""
    s = math.sin(TAU * u); p = diam(0); p['tk'] = ('ik', (-1.2, -13.2, 27.5 + 1.8 * s), (-1, .5, -.5)); p['cr'] = (.10, .10, 0); p['hr'] = (0, .04 - .04 * s, 0); p['mulut'] = 1; return p, None


# nama -> (daftar pose per orang, arah -> bingkai yang dipakai). Yang hanya punya satu arah dimainkan menghadap ke sana.
SOSIAL = {
    'debat': (lambda n: [f_debat_w(i / 4, gaya(n)) for i in range(4)], {'d': None, 's': None}), 'maaf': (lambda n: seri(f_maaf, 3), {'d': None, 's': None}), 'tengok': (lambda n: [f_tengok(q) for q in (0, .5, .75)], {'d': None}),
    'cekikik': (lambda n: [f_cekikik(q) for q in (0, .25)], {'d': None, 's': None}), 'bingung': (lambda n: seri(f_bingung_w, 3), {'d': None, 's': None}), 'tunjuk': (lambda n: [f_tunjuk(q) for q in (.1, .6)], {'d': None, 's': None}),
    'lari': (lambda n: [(langkah(i / 12, 27., 7.5, .95, .24, 2.6, siku=1.35), None) for i in range(12)], {'s': (0, 2, 4, 6, 8, 10)}),
    'lambai': (lambda n: [f_lambai(q) for q in (0, .25, .5, .75)], {'d': (0, 1, 3)}), 'semangat': (lambda n: [f_semangat(q) for q in (0, .25)], {'d': None}), 'lelah': (lambda n: [f_lelah(q) for q in (0, .5)], {'d': None}),
    'salam': (lambda n: [f_jabat(q) for q in (.25, .75)], {'s': None}), 'makan_s': (lambda n: [f_suap(q) for q in (0, .5)], {'d': None}),
}
LEWAT = {'presiden', 'pejabat', 'pengawal', 'petani'}          # tamu negara tidak diberi gerak ini, pemain punya lembarnya sendiri


def semua(n):
    """(kunci gambar, pose, arah, alat) untuk satu warga: hanya gerak yang belum dimilikinya."""
    punya = {k.split('/')[1] for k, *_ in gerak.semua(n)}
    for k, (f, ar) in SOSIAL.items():
        if k in punya: continue
        l = f(n)
        for a, pakai in ar.items():
            for i, q in enumerate(pakai or range(len(l))): yield f'{n}/{k}/{a}/{i}', l[q][0], a, l[q][1]
