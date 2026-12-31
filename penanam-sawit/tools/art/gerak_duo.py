"""Gerak komedi Reza Auditore dan Ladesh Gimank. Dimuat otomatis oleh gerak.py.

Rancangannya mengikuti bahasa tubuh video acuan: ngakak sampai membungkuk memegang perut, membanting galon kosong,
mengangkat TV di atas kepala, dan mengintip dari kusen pintu. Tiap gerak punya ancang-ancang, puncak, lalu tenang lagi.
"""
import gerak
from gerak import *
import duo

KR = np.array([-1., 1., 1.])


def f_ngakak(u):
    """Ngakak sampai membungkuk: kedua tangan memeluk perut, bahu berguncang, lalu kepala terangkat menghirup napas."""
    s = math.sin(TAU * u * 3); b = abs(s); a = float(kunci([(0, 1), (.55, 1), (.75, .25), (.88, .3), (1, 1)], u))
    p = pose(h=(.5 * s, 2.6 * a, -2.0 - 1.4 * a - .9 * b), pr=(.05 * s, .10 + .22 * a, 0), cr=(.04 * s, .10 + .42 * a - .09 * b, .04 * s), hr=(.08 * s, .10 * a - .34 * (1 - a), .06 * s), kl=(4.6, -2.4, 0, 0, .3), kk=(-4.4, 1.8, 0, 0, -.3),
             tk=('dad', (1.2, -5.0, -9.4 + .7 * b), (-1, .5, -.3)), tl=('dad', (-1.4, -5.6, -7.6 + .7 * b), (1, .5, -.3)), mata='tutup', mulut=2)
    return p, None


def f_guling(u):
    """Sudah tidak kuat berdiri: berlutut dan menepuk-nepuk tanah sambil tertawa."""
    s = math.sin(TAU * u * 2); b = max(0., s); q = abs(math.sin(TAU * u * 3))
    p = pose(h=(0, 4.0, -12.4), pr=(0, .34, 0), cr=(.05 * s, .42 - .08 * q, 0), hr=(.08 * s, -.30 + .22 * q, .08 * s), kl=(4.6, 2.0, 1.4, .9, .3), kk=(-4.6, 3.0, 1.4, .9, -.3), tl=('dad', (-1.0, -5.2, -8.4), (1, .5, -.3)), tk=('ik', (-6.4, -13.0, 4.4 + 11 * b), (-1, .6, .2)), mata='tutup', mulut=2)
    return p, None


def f_tawa_duduk(u):
    """Duduk sambil tertawa: badan terlempar ke sandaran lalu tangan memukul paha."""
    s = math.sin(TAU * u); b = .5 + .5 * s; q = abs(math.sin(TAU * u * 3)); p, _ = f_duduk(u)
    p['cr'] = (.05 * s, -.20 + .42 * b, .05 * s); p['hr'] = (.06 * s, -.32 + .30 * b, .05 * s); p['h'] = (0, 5.5, -11.2 - .5 * q); p['tk'] = ('ik', (-4.8, -5.6, 17.0 + 9.5 * (1 - b)), (-1, .7, .1)); p['tl'] = ('dad', (-1.0, -5.4, -8.0 + .6 * q), (1, .5, -.3)); p['mata'] = 'tutup'; p['mulut'] = 2
    return p, None


def f_kesal(u):
    """Mengangkat kedua tangan karena kesal, menjatuhkannya ke samping badan, lalu berkacak pinggang."""
    a = float(kunci([(0, 0), (.22, 1), (.45, .9), (.62, 0), (1, 0)], u)); q = float(kunci([(0, 0), (.62, 0), (.8, 1), (.9, 1), (1, 0)], u)); s = math.sin(TAU * u * 2)
    p = pose(h=(0, .6 * a, -1.2 - 1.0 * q), pr=(0, .02, 0), cr=(.08 * s, -.14 * a + .10 * q, 0), hr=(.10 * s, -.24 * a + .08 * q, .04 * s), kl=(4.2, -1.8, 0, 0), kk=(-4.2, 1.8, 0, 0), mata='tutup' if .3 < u < .5 else 'buka', mulut=2 if a > .5 else 1)
    A, B, C = np.array([9.6, -6.0, 49.]), np.array([8.0, -3.0, 20.]), np.array([7.0, -.4, 22.6]); v = A * a + (B * (1 - q) + C * q) * (1 - a)
    p['tl'] = ('ik', v, (1, .7, .1)); p['tk'] = ('ik', v * KR, (-1, .7, .1)); return p, None


def f_tepuk_bahu(u):
    """Menepuk bahu teman di depannya dua kali."""
    b = abs(math.sin(TAU * u)); p = diam(u); p['tk'] = ('ik', (-4.6, -13.4, 34.0 + 4.6 * b), (-1, .3, -.6)); p['cr'] = (.14, .05, 0); p['hr'] = (0, -.03, .08); p['mulut'] = 1; return p, None


def f_bingung(u):
    """Menggaruk kepala, kepala miring, mata ke mana-mana."""
    s = math.sin(TAU * u * 2); c = math.sin(TAU * u); p = diam(u); p['tk'] = ('kep', (-4.8 + .7 * s, .6, 6.4 + .7 * s), (-1, .2, -.3)); p['tl'] = ('ik', (6.6, -.8, 22.6), (1, .9, .2)); p['hr'] = (.16 * c, .02, .24); p['cr'] = (0, .02, -.05); p['mulut'] = 0; return p, None


def f_tatap(u):
    """Mendadak diam: badan kaku, kedua tangan lurus, kepala maju pelan, tidak berkedip."""
    a = float(kunci([(0, 0), (.5, 1), (1, 0)], u)); return pose(h=(0, 0, 0), cr=(0, .02 + .06 * a, 0), hr=(0, -.02 + .05 * a, 0), kl=(2.6, 0, 0, 0), kk=(-2.6, 0, 0, 0), tl=('fk', .02, .05, .04), tk=('fk', .02, .05, .04), mata='kaget'), None


def f_panik(u):
    """Lari panik: badan condong ke belakang, kedua tangan melambai di atas kepala."""
    s, c = math.sin(TAU * u * 2), math.cos(TAU * u * 2); p = langkah(u, 25., 8.5, 0, -.05, 2.4); p['cr'] = (.10 * math.cos(TAU * u), -.10, .10 * math.sin(TAU * u)); p['hr'] = (0, -.16, .10 * math.sin(TAU * u))
    p['tl'] = ('ik', (9.0 + 1.6 * s, -2.0, 51 + 2.4 * c), (1, .3, -.4)); p['tk'] = ('ik', (-9.0 + 1.6 * s, -2.0, 51 - 2.4 * c), (-1, .3, -.4)); p['mata'] = 'kaget'; p['mulut'] = 2; return p, None


def f_ngobrol_jalan(u):
    """Berjalan sambil mengobrol: satu tangan bergerak menjelaskan sesuatu."""
    s = math.sin(TAU * u); p = langkah(u, 15., 3.0, .30, .02, 1.5); p['tk'] = ('ik', (-7.4 - 1.8 * s, -9.0 - 1.4 * s, 30.0 + 3.0 * abs(s)), (-1, .5, -.5)); p['hr'] = (-.22 + .14 * s, -.02, .06 * s); p['mulut'] = 2 if s > .3 else (1 if s > -.4 else 0); return p, None


def _pegang(g, J, o, R=None): duo.galon(g, o, R)


def f_banting(u):
    """Membanting galon: diangkat tinggi, ditahan sekejap, lalu dihempas ke bawah. Galon lepas pada gambar ke-7."""
    k = [(0, (0, -11, 15)), (.24, (0, -9.5, 34)), (.42, (0, -2.0, 57)), (.55, (0, 1.0, 59)), (.68, (0, -14, 30)), (.76, (0, -15.5, 12)), (1, (0, -9, 24))]; q = kunci(k, u); a = float(kunci([(0, .55), (.24, .2), (.42, -.22), (.55, -.28), (.68, .55), (.76, .85), (1, .1)], u)); z = float(kunci([(0, -4.5), (.24, -1), (.55, .4), (.76, -6.0), (1, -.6)], u))
    p = pose(h=(0, 1.8 * max(0, a), z), pr=(0, a * .4, 0), cr=(0, a * .7, 0), hr=(0, -a * .3, 0), kl=(5.0, -3.0, 0, 0, .3), kk=(-5.0, 2.4, 0, 0, -.3), tl=('ik', q + (5.0, 0, 0), (1, .6, -.1)), tk=('ik', q - (5.0, 0, 0), (-1, .6, -.1)), mata='tutup' if .6 < u < .85 else 'buka', mulut=2 if u > .4 else 1)
    if u >= .72: p['tl'] = ('ik', q + (7.5, 0, 0), (1, .6, -.1)); p['tk'] = ('ik', q - (7.5, 0, 0), (-1, .6, -.1))
    def al(g, J, b):
        if u < .72: _pegang(g, J, (J['tL'] + J['tK']) / 2 + np.array([0, -.6, 1.0]), rx(.35 * a))
    return p, al


def f_angkat_galon(u):
    """Berdiri mengancam dengan galon di atas kepala."""
    s = math.sin(TAU * u); p = diam(u); p['tl'] = ('ik', (5.2, -.6, 56 + .6 * s), (1, .5, -.1)); p['tk'] = ('ik', (-5.2, -.6, 56 + .6 * s), (-1, .5, -.1)); p['cr'] = (.05 * s, -.10, 0); p['hr'] = (0, .08, 0); p['mulut'] = 2 if s > 0 else 1
    return p, lambda g, J, b: _pegang(g, J, (J['tL'] + J['tK']) / 2 + np.array([0, 0, 2.0]), ry(.10 * s))


def f_gotong_galon(u):
    """Berjalan memikul galon di bahu."""
    p = langkah(u, 14., 2.8, .42, .06, 1.6); p['tk'] = ('ik', (-9.0, -4.8, 47), (-1, .4, -.3)); p['cr'] = (p['cr'][0], .04, .10); p['hr'] = (0, .04, .16)
    return p, lambda g, J, b: _pegang(g, J, J['SK'] + np.array([-1.6, .6, 7.4]), rx(math.pi / 2 - .1) @ rz(.3))


def f_angkat_tv(u):
    """Mengejar sambil mengangkat TV di atas kepala. TV-nya tidak pernah jadi dilempar."""
    s = math.sin(TAU * u * 2); p = langkah(u, 22., 6.0, 0, .10, 2.2); p['tl'] = ('ik', (8.4, -1.0, 54 + .8 * s), (1, .5, -.2)); p['tk'] = ('ik', (-8.4, -1.0, 54 + .8 * s), (-1, .5, -.2)); p['hr'] = (0, .06, 0); p['mulut'] = 2
    return p, lambda g, J, b: duo.layar(g, (J['tL'] + J['tK']) / 2 + np.array([0, .4, 5.4]), ry(.12 * math.sin(TAU * u)) @ rx(-.25))


def f_barbel(u):
    """Olahraga memakai galon: angkat dari bahu, gemetar di puncak, turun."""
    a = float(kunci([(0, 0), (.4, 1), (.6, 1), (1, 0)], u)); s = math.sin(u * 60) * (1 if .35 < u < .65 else 0); q = np.array([0, -8.8, 31.5]) * (1 - a) + np.array([0, -1.5, 55.5]) * a + (.5 * s, 0, 0)
    p = pose(h=(0, .6, -2.8 + 1.8 * a), cr=(0, -.12, .03 * s), hr=(0, -.10, .04 * s), kl=(5.2, -.8, 0, 0, .3), kk=(-5.2, .4, 0, 0, -.3), tl=('ik', q + (5.4, 0, 0), (1, .4, -.5)), tk=('ik', q - (5.4, 0, 0), (-1, .4, -.5)), mata='tutup' if .25 < u < .7 else 'buka', mulut=1)
    return p, lambda g, J, b: _pegang(g, J, (J['tL'] + J['tK']) / 2, ry(math.pi / 2))


def f_intip(u):
    """Mengintip dari balik kusen: badan condong ke samping, satu tangan memegang tepi."""
    s = math.sin(TAU * u); return pose(h=(-1.4, 0, -2.0), pr=(0, .04, .10), cr=(.04 * s, .12, .26 + .04 * s), hr=(.12 * s, 0, .10), kl=(4.0, -.6, 0, 0), kk=(-3.0, 1.0, 0, 0), tl=('ik', (10.6, -7.0, 33), (1, .4, -.6)), tk=('ik', (4.0, -9.0, 27), (-1, .4, -.6)), mata='kaget'), None


def f_cekikik(u):
    """Menahan tawa: tangan menutup mulut, bahu berguncang cepat."""
    b = abs(math.sin(TAU * u * 2)); p = diam(0); p['h'] = (0, 0, -.8 - .8 * b); p['tk'] = ('kep', (-1.0, -6.8, -3.4), (-1, .3, -.8)); p['tl'] = ('dad', (-.6, -5.6, -7.0), (1, .5, -.3)); p['cr'] = (0, .10 + .08 * b, 0); p['hr'] = (0, .14 - .05 * b, .10); p['mata'] = 'tutup'; return p, None


def f_tepok_jidat(u):
    """Menepuk dahi lalu menggeleng pelan."""
    s = math.sin(TAU * u); p = diam(0); p['tk'] = ('kep', (-1.6, -6.4, 3.4), (-1, .3, -.6)); p['tl'] = ('ik', (6.6, -.8, 22.6), (1, .9, .2)); p['hr'] = (.20 * s, .22, 0); p['cr'] = (0, .12, 0); p['mata'] = 'tutup'; return p, None


def f_pundung(u):
    """Ngambek: jongkok memeluk lutut, membuang muka."""
    b = .5 - .5 * math.cos(TAU * u); return pose(h=(0, 3.4, -14.0), pr=(0, .14, 0), cr=(0, .30 + .03 * b, 0), hr=(.40, .14, .08), kl=(3.6, -4.6, 0, 0, .3), kk=(-3.6, -4.2, 0, 0, -.3), tl=('ik', (-2.6, -11.6, 14.0), (1, .5, -.1)), tk=('ik', (2.6, -11.0, 15.4), (-1, .5, -.1))), None


def f_debat(u):
    """Berdebat: tangan menghitung alasan di telapak, badan makin maju."""
    s = math.sin(TAU * u * 2); b = .5 + .5 * s; p = diam(u); p['tl'] = ('ik', (3.2, -10.6, 28.0), (1, .5, -.5)); p['tk'] = ('ik', (-1.4, -10.8, 29.6 + 5.2 * b), (-1, .4, -.6)); p['cr'] = (.08 * s, .14, 0); p['hr'] = (-.08 * s, -.02, .07 * s); p['mulut'] = 2 if s > 0 else 1; return p, None


def f_rebahan(u):
    """Tidur telentang di mana saja, satu tangan di perut yang naik turun."""
    b = .5 - .5 * math.cos(TAU * u); p = pose(h=(0, 3.0, -20.2), pr=(0, -1.50, 0), cr=(0, -.02 * b, 0), hr=(.30, .10, 0), kl=(4.4, -17.6, -1.2, -1.3), kk=(-3.4, -17.0, -1.2, -1.3), tl=('dad', (-.5, -5.2 - .6 * b, -7.0), (1, .2, -.4)), tk=('fk', .2, .9, .3), mata='tutup', mulut=1 if b > .5 else 0); return p, None


def f_lompat(u):
    """Melompat kaget ke belakang dengan kedua kaki."""
    z = float(kunci([(0, -3), (.25, 6), (.45, 8), (.7, -2.5), (1, -.6)], u)); a = float(kunci([(0, .2), (.25, 1), (.6, 1), (1, .3)], u)); f = max(0., z)
    return pose(h=(0, 1.4 * a, z), cr=(0, -.16 * a, 0), hr=(0, -.12 * a, 0), kl=(4.6, -2.2, f, .2 * a), kk=(-4.6, 2.0, f, .5 * a), tl=('ik', (9.0, -6.0, 34 + 10 * a), (1, .5, -.5)), tk=('ik', (-9.0, -6.0, 34 + 10 * a), (-1, .5, -.5)), mata='kaget', mulut=2), None


KANTOR = ('d', 's', 'u')
TAMBAH.update({
    'ngakak': (lambda: seri(f_ngakak, 9), DUA), 'guling': (lambda: seri(f_guling, 6), DUA), 'tawa_duduk': (lambda: seri(f_tawa_duduk, 6), DUA), 'kesal': (lambda: seri(f_kesal, 8), DUA), 'tepuk_bahu': (lambda: seri(f_tepuk_bahu, 4), ('s',)),
    'bingung': (lambda: seri(f_bingung, 6), DUA), 'tatap': (lambda: seri(f_tatap, 4), DUA), 'panik': (lambda: seri(f_panik, 8), KANTOR), 'ngobrol_jalan': (lambda: seri(f_ngobrol_jalan, 8), KANTOR), 'banting': (lambda: [f_banting(q) for q in (0, .14, .28, .42, .54, .64, .76, .84, .94)], DUA),
    'angkat_galon': (lambda: seri(f_angkat_galon, 4), DUA), 'gotong_galon': (lambda: seri(f_gotong_galon, 8), KANTOR), 'angkat_tv': (lambda: seri(f_angkat_tv, 8), KANTOR), 'barbel': (lambda: seri(f_barbel, 7), DUA), 'intip': (lambda: seri(f_intip, 4), DUA), 'cekikik': (lambda: seri(f_cekikik, 4), DUA),
    'tepok_jidat': (lambda: seri(f_tepok_jidat, 4), ('d',)), 'pundung': (lambda: seri(f_pundung, 3), DUA), 'debat': (lambda: seri(f_debat, 6), DUA), 'rebahan': (lambda: seri(f_rebahan, 4), ('s',)), 'lompat': (lambda: [f_lompat(q) for q in (0, .2, .42, .7, .95)], DUA),
})
BIASA = ('duduk', 'lari', 'lambai', 'tunjuk', 'olok', 'ngopi', 'main_hp', 'joget', 'tergelincir', 'semangat', 'lelah', 'ngemil', 'tepuk')
KHAS = ('ngakak', 'guling', 'tawa_duduk', 'kesal', 'tepuk_bahu', 'bingung', 'tatap', 'panik', 'ngobrol_jalan', 'gotong_galon', 'cekikik', 'tepok_jidat', 'pundung', 'debat', 'rebahan', 'lompat', 'banting', 'angkat_galon')
KEGIATAN['auditore'] = BIASA + KHAS + ('intip', 'barbel'); KEGIATAN['ladesh'] = BIASA + KHAS + ('angkat_tv', 'intip')
gerak.LENGKAP |= set(duo.DUO)
