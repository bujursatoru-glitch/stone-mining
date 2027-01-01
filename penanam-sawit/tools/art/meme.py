"""Tokoh Semesta Meme: Spadermen Kampung, monyet dan bonekanya, geng buah Kebun Jodoh, dan kucing hitam. Dirakit oleh susun_meme.py.

Semua sosoknya rancangan sendiri. Spadermen adalah warga yang membuat kostum dari barang rumah: sarung jadi topeng, terpal jadi jubah,
kacamata renang, sepatu bot, dan gambar sekop (spade) di dada. Tidak ada rancangan, lambang, atau warna pahlawan milik orang lain.
"""
import math
import numpy as np
import gerak
from gerak import *
import orang
from orang import ORANG, O, _ik
from pahat import Bahan, Bentuk, kain, rupa, rx, ry, rz
from px import mix, ramp, rgb

V = lambda *a: np.array(a, float)
_P = {}


def pl(c, **k):
    q = (c, tuple(sorted(k.items())))
    if q not in _P: _P[q] = Bahan(kain(c), **k)
    return _P[q]


# ================================================================== Spadermen Kampung
KEADAAN = {'mata': 'buka', 'kibar': 0.}
SARUNG = Bahan(kain('5f8f3a'), lambda u, v, x, y, z: np.where((np.floor(u * 18).astype(int) % 4 == 0) | (np.floor(z / 1.7).astype(int) % 4 == 0), 1.1, 0.) - .55 * ((np.floor(u * 18).astype(int) % 4 == 2) * 1.))
TERPAL = Bahan(kain('d9652b'), lambda u, v, x, y, z: np.where(np.floor(v / 2.4).astype(int) % 2 == 0, .3, -.15))


def topeng(g, sp, b, at, Rh, hs, mw):
    """Sarung dililit menutup kepala, ujungnya diikat di belakang, kacamata renang di depan."""
    g.elips(at(0, .75, 1.1), np.array([6.1 * mw, 6.2, 6.5]) * hs, SARUNG, Rh); g.elips(at(0, -.9, -2.6), np.array([4.5 * mw, 4.7, 3.7]) * hs, SARUNG, Rh)
    g.bagian(); g.putar([(-.7 * hs, 6.5 * hs), (.7 * hs, 6.5 * hs)], at(0, .7, .8), Rh, pl('2b313c'), 20, 1.02)
    g.bagian(); k = 1.25 if KEADAAN['mata'] == 'kaget' else 1.
    for s in (-1, 1): g.bagian(); g.elips(at(s * 2.45 * mw, -5.4, .7), np.array([2.15 * k, 1.1, 1.75 * k]) * hs, pl('2b313c'), Rh); g.bagian(); g.elips(at(s * 2.45 * mw, -6.3, .75), np.array([1.5 * k, .8, (.5 if KEADAAN['mata'] == 'tutup' else 1.2) * k]) * hs, pl('d9f0ee', dasar=1.2), Rh)
    g.bagian(); g.elips(at(0, 7.0, 1.4), np.array([1.5, 1.4, 1.5]) * hs, SARUNG, Rh)
    for s in (-1, 1): g.kapsul(at(s * .6, 7.4, 1.2), at(s * 3.2, 8.4 + 1.6 * KEADAAN['kibar'], -2.6 + 2.0 * KEADAAN['kibar']), 1.15 * hs, .7 * hs, SARUNG, 7)


orang.KEPALA['topeng_sarung'] = topeng


def jubah(g, sp, b, J, p):
    """Jubah dari terpal, diikat tali rafia di leher."""
    if 'jubah' not in sp: return
    C, Rc, k = J['C'], J['Rc'], KEADAAN['kibar']; g.bagian(); dx = .9 * k; baris = []
    for i, (w, y, z) in enumerate(((5.0, 3.6, .9), (6.8, 5.2, -3.5), (8.0, 6.4 + 2.5 * k, -9.0), (9.2, 7.0 + 6.0 * k, -15.0 + 3.5 * k), (10.0, 7.4 + 10.0 * k, -20.5 + 8.0 * k))): baris.append([C + Rc @ V(x * w + dx * i, y + .9 * math.sin(x * 4 + i), z) for x in np.linspace(-1, 1, 7)])
    for a, c in zip(baris, baris[1:]):
        for i in range(6): g.segi([a[i], a[i + 1], c[i + 1], c[i]], TERPAL)
    g.bagian(); g.putar([(-.6, 4.0), (.5, 3.8)], C + Rc @ V(0, -.1, 1.0), Rc, pl('e9dfc4'), 14, .86)


orang.PAKAIAN.append(jubah)


def sekop(cap, sp, J, dep):
    """Lambang sekop di dada."""
    if dep <= .2 or 'jubah' not in sp: return
    P = lambda x, z: J['C'] + J['Rc'] @ V(x, -4.4 - sp['perut'] * .35 + abs(x) * .14, z); T = rgb('2c2a1f')
    for z in np.arange(-3.4, -.6, .5): cap(P(0, z), T, 4.4)
    for z, w in ((-3.6, 1.7), (-4.2, 1.9), (-4.8, 1.8), (-5.4, 1.4), (-6.0, .8)):
        for x in np.arange(-w, w + .1, .5): cap(P(x, z), T, 4.4)
    for x in (-.9, 0, .9): cap(P(x, -.5), T, 4.4)


orang.RINCI.append(sekop)
ORANG['spadermen'] = O(kulit='sawo', kepala='topeng_sarung', baju='e6c23f', kaos='e6c23f', celana='4f7a34', lengan='panjang', sepatu='bot', perut=1.5, lebar=1.06, tinggi=.98, jubah=True, sabuk=False)


def s_gaya(u):
    """Bertolak pinggang, dada membusung, jubah berkibar."""
    b = math.sin(TAU * u); return pose(h=(0, 0, -.4), pr=(0, -.06, 0), cr=(0, -.10 - .02 * b, 0), hr=(.10, -.10, 0), kl=(5.0, -.6, 0, 0), kk=(-5.0, .2, 0, 0), tl=('ik', (6.6, -.8, 23.4), (1, .5, .2)), tk=('ik', (-6.6, -.8, 23.4), (-1, .5, .2)), kibar=.55 + .25 * b), None


def s_lempar(u):
    """Mengayun jaring ikan di atas kepala lalu melemparnya ke langit."""
    i = int(u * 4) % 4; t = ((-9.5, 3, 34), (-7, 5.0, 45), (-2.0, -9.0, 50), (-2.5, -8.0, 49))[i]
    p = pose(h=(0, (1, 1.6, -1.6, -1.2)[i], (-1.5, -2.2, 0, 0)[i]), cr=((.3, .36, -.22, -.18)[i], (-.02, -.14, .02, 0)[i], 0), hr=(0, -.34, 0), kl=(4.0, -3.4, 0, 0), kk=(-3.6, 3.0, 0, .25), tk=('ik', t, (-1, .3, -.2)), tl=('ik', ((8.5, -7, 30), (9, -7, 32), (6, 1, 24), (7, 0, 23))[i], (1, .6, -.3)), kibar=(.2, .35, .6, .4)[i])
    return p, (lambda g, J, b: jaring(g, J['tK'] + V(0, 0, -1), .9)) if i < 2 else None


def s_gantung(u):
    """Bergelantungan dengan dua tangan, kakinya mengayun."""
    s = math.sin(TAU * u); return pose(h=(0, 1.5 + 1.5 * s, 3.0), pr=(0, .16 + .18 * s, 0), cr=(0, -.10, 0), hr=(0, -.12, 0), kl=(3.0, -6.5 - 4.0 * s, 8.5 + 1.5 * s, .3), kk=(-3.0, -2.5 - 3.5 * s, 6.5 + 1.5 * s, .5), tl=('ik', (1.3, -3.5, 53), (1, .5, .1)), tk=('ik', (-1.0, -3.5, 50), (-1, .5, .1)), mata='kaget', mulut=2, kibar=.9), None


def s_jemur(u):
    """Tersangkut di tali jemuran: kedua lengan baju dijepit seperti cucian, kepala terkulai."""
    s = math.sin(TAU * u); p = pose(h=(1.6 * s, 0, 2.5), pr=(0, .04, .07 * s), cr=(0, .06, -.03 * s), hr=(.12 * s, .34, .10 * s), kl=(2.6 + 1.2 * s, -1.0, 4.5, .9), kk=(-2.6 + 1.2 * s, -.6, 4.5, .9), tl=('ik', (14.5, 0, 41.5), (.2, .6, -1)), tk=('ik', (-14.5, 0, 41.5), (-.2, .6, -1)), mata='tutup' if u > .4 else 'buka', kibar=.05)
    def jepit(g, J, b):
        for k in 'LK': g.bagian(); g.kotak(J['t' + k] + V(0, -1.4, 1.2), (1.8, 1.6, 4.6), pl('d8b06a'))
    return p, jepit


def s_kaki(u):
    """Separuh badan terbenam: hanya pinggang dan kaki yang menendang-nendang. Gambarnya dibalik di dalam permainan."""
    s = math.sin(TAU * u); return pose(h=(0, 0, 2), kl=(4.5, -5.0 * s, 1.5 + 2.5 * abs(s), .3 * s), kk=(-4.5, 5.0 * s, 1.5 + 2.5 * abs(s), -.3 * s), tl=('fk', .1, .06, .1), tk=('fk', .1, .06, .1), kibar=0.), None


def s_terbang(u):
    """Di udara tanpa rencana: lengan dan kaki berputar-putar."""
    s, c = math.sin(TAU * u), math.cos(TAU * u); return pose(h=(0, 0, 4), pr=(0, .12, .12 * s), cr=(0, -.10, -.1 * s), kl=(6.5, -5 * s, 7.5 + 3 * c, .4), kk=(-6.5, 5 * s, 7.5 - 3 * c, .4), tl=('ik', (13, -5 * c, 33 + 9 * s), (1, .4, -.2)), tk=('ik', (-13, 5 * c, 33 - 9 * s), (-1, .4, -.2)), mata='kaget', mulut=2, kibar=1.), None


def s_siul(u):
    """Tangan di belakang, menatap langit, bersiul, seolah tidak terjadi apa-apa."""
    s = math.sin(TAU * u); return pose(h=(1.2 * s, 0, -.2), cr=(.05 * s, -.06, .03 * s), hr=(.42, -.30, .12 * s), kl=(2.8, 0, 0, 0), kk=(-2.8, -1.2, .6 * max(0, s), .2 * max(0, s)), tl=('ik', (2.5, 5.5, 22.5), (1, 1, 0)), tk=('ik', (-2.0, 5.5, 22.5), (-1, 1, 0)), kibar=.05), None


def s_bersih(u):
    """Menepuk-nepuk jerami dari bahu dan dada."""
    s = math.sin(TAU * u); p = diam(u); p['tk'] = ('ik', (4.0 + 1.6 * s, -6.8, 33.5 + 1.4 * s), (-1, .4, -.6)); p['hr'] = (.30, .20, .06); p['mata'] = 'tutup' if s > .6 else 'buka'; return p, None


SPADERMEN = {
    'diam': (lambda: [(diam(i / 4), None) for i in range(4)], ('d', 'sd', 's', 'u')), 'jalan': (lambda: [(langkah(i / 8), None) for i in range(8)], ('d', 's', 'u')), 'lari': (lambda: [(langkah(i / 6, 27., 7.5, .95, .24, 2.6, siku=1.35), None) for i in range(6)], ('d', 's', 'u')),
    'bicara': (lambda: seri(f_bicara, 4), DUA), 'gaya': (lambda: seri(s_gaya, 4), ('d', 's')), 'lempar': (lambda: seri(s_lempar, 4), ('s',)), 'gantung': (lambda: seri(s_gantung, 4), ('s',)), 'jemur': (lambda: seri(s_jemur, 4), ('d',)),
    'kaki': (lambda: seri(s_kaki, 4), ('d',)), 'terbang': (lambda: seri(s_terbang, 4), ('d',)), 'siul': (lambda: seri(s_siul, 4), ('d',)), 'bersih': (lambda: seri(s_bersih, 3), ('d',)), 'lambai': (lambda: seri(f_lambai, 4), ('d',)), 'kaget': (lambda: seri(f_kaget, 2), ('d', 's')),
}


def gambar_spadermen(p, ar, al):
    KEADAAN['mata'] = p.get('mata', 'buka'); KEADAAN['kibar'] = p.pop('kibar', .12)
    return orang.gambar('spadermen', p, ar, al)


# ================================================================== satwa berbadan empat anggota: monyet dan kucing
BULU = Bahan(ramp('2b1b14 4a3022 73503a 9a7350 c39a70')); PERUT = Bahan(ramp('6b4a36 94705a c29c7c e0c19e f3ddc0')); MUKA = Bahan(ramp('7a4a3e a87060 d29c84 ecc0a4 f8dcc6'), dasar=.3)
HITAM = Bahan(ramp('0a0a10 15151d 25252f 3c3c4a 62627a'), dasar=.15); MERAHMUDA = pl('d98a8a')
BATIK = Bahan(kain('b23a34'), lambda u, v, x, y, z: np.where((np.floor(u * 16).astype(int) + np.floor(v / 1.3).astype(int)) % 3 == 0, 1.7, 0.))


def satwa(j, p):
    """j = 'kera' | 'kucing'. p: q panggul, d dada, k kepala, hr putaran kepala, tangan tl/tk, kaki kl/kk, ekor, mata, mulut."""
    g = Bentuk(); kera = j == 'kera'; B = BULU if kera else HITAM; q, d, k = (V(*p[n]) for n in ('q', 'd', 'k')); y, c, r = p.get('hr', (0, 0, 0)); R = rz(y) @ rx(c) @ ry(r)
    g.bagian(); g.kapsul(q, d, 4.1 if kera else 3.5, 3.6 if kera else 3.1, B)
    u = d - q; u /= np.linalg.norm(u); dp = np.cross(V(1, 0, 0), u); dp = dp if dp[1] < 0 or abs(dp[1]) < .2 and dp[2] < 0 else -dp
    if kera: g.kapsul(q + dp * 1.5 + u * .6, d + dp * 1.5 - u * .6, 3.3, 2.8, PERUT)
    # ekor
    e = p.get('ekor', 0.); pts = [q - u * 2.4 + V(0, 1.6, .2)]
    for i in range(6): a = (.35 + .30 * i + .30 * math.sin(e + i * .8)) if kera else (.5 + .18 * i + .22 * math.sin(e + i * .9)); pts.append(pts[-1] + V(.9 * math.sin(e + i * .7), math.cos(a) * 2.5, math.sin(a) * 2.5))
    g.bagian(); [g.kapsul(a, b, 1.05 - .05 * i, 1.0 - .05 * i, B, 7) for i, (a, b) in enumerate(zip(pts, pts[1:]))]
    l1, l2 = (5.2, 5.2) if kera else (4.3, 4.3)
    for n, pangkal, kt in (('tl', d, V(.9, .5, -.5)), ('tk', d, V(-.9, .5, -.5)), ('kl', q, V(.5, -1, .3)), ('kk', q, V(-.5, -1, .3))):
        s = 1 if n[1] == 'l' else -1; a = pangkal + V(s * (3.1 if n[0] == 't' else 2.7) * (1 if kera else .78), 0, .4 if n[0] == 't' else -.4); t = V(*p[n]); m, t = _ik(a, t, l1, l2, kt)
        g.bagian(); g.kapsul(a, m, 1.75 if kera else 1.55, 1.35 if kera else 1.2, B, 8); g.kapsul(m, t, 1.35 if kera else 1.2, 1.15, B, 8); g.elips(t + V(0, -.5, 0), (1.35, 1.7, 1.1), MUKA if kera else pl('ece8e4', dasar=.5), None, 9, 6)
    # kepala
    at = lambda x, y_, z: k + R @ V(x, y_, z); g.bagian(); kp = g.part
    if kera:
        g.elips(k, (4.7, 4.5, 4.5), B, R); g.elips(at(0, -.6, 4.0), (2.0, 2.2, 1.3), B, R)
        for s in (-1, 1): g.elips(at(s * 4.9, .4, .6), (1.7, 1.0, 2.0), MUKA, R)
        g.bagian(); g.elips(at(0, -2.5, -.1), (3.7, 2.6, 3.3), MUKA, R); g.elips(at(0, -4.0, -1.7), (2.3, 1.9, 1.7), MUKA, R)
    else:
        g.elips(k, (4.7, 4.1, 4.1), B, R)
        for s in (-1, 1): g.bagian(); g.putar([(0, 2.0), (3.8, .15)], at(s * 2.9, .2, 2.5), R @ ry(s * .25), B, 8, .6); g.putar([(.2, 1.1), (2.6, .1)], at(s * 2.9, -.9, 2.6), R @ ry(s * .25), MERAHMUDA, 6, .4)
        g.bagian(); g.elips(at(0, -3.4, -1.3), (2.1, 1.4, 1.3), B, R)
        m = d + (k - d) * .38; g.bagian(); g.putar([(-1.3, 3.9), (0, 4.3), (1.2, 3.6)], m, k - d, BATIK, 14); f = m + V(0, -3.4, -.4); g.bagian(); g.segi([f + V(-2.9, .2, .6), f + V(2.9, .2, .6), f + V(0, -1.0, -4.4)], BATIK)
    for a, al in ((p.get('boneka'), boneka), (p.get('pisang'), pisang_kecil)):
        if a is not None: al(g, *a)
    return g, at, R, kp


def boneka(g, c, R=None, u=1.):
    """Boneka perca berbentuk tandan sawit: jambul daun, mata kancing, tangan dan kaki kain."""
    c = V(*c); R = np.eye(3) if R is None else R; T = lambda x, y, z: c + R @ (V(x, y, z) * u); K = Bahan(kain('d8572c'), lambda a, v, x, y, z: np.where((np.floor(a * 9).astype(int) + np.floor(v * 7).astype(int)) % 2 == 0, .9, -.5))
    g.bagian(); g.elips(T(0, 0, 0), V(3.0, 2.5, 3.3) * u, K, R, 12, 7); g.bagian(); g.elips(T(0, -1.9, .5), V(2.0, 1.1, 1.7) * u, pl('f2e3c0'), R, 10, 6)
    for s in (-1, 1): g.bagian(); g.kapsul(T(s * 2.6, 0, .6), T(s * 4.5, -.3, -.8), .8 * u, .7 * u, pl('e9cf9a'), 6); g.kapsul(T(s * 1.3, 0, -2.8), T(s * 1.7, -.6, -5.0), .9 * u, .8 * u, pl('e9cf9a'), 6)
    for a in (-.7, 0, .7): g.bagian(); g.kapsul(T(0, 0, 3.0), T(2.6 * math.sin(a), .2, 3.0 + 3.0 * math.cos(a)), .75 * u, .25 * u, pl('4f9a44'), 5)
    _MATA.append((T(-.8, -3.1, .9), T(.8, -3.1, .9)))


def pisang_kecil(g, c, u=1.):
    c = V(*c); g.bagian(); pt = [c + V(3.0 * math.sin(a), 0, 2.6 - 3.0 * math.cos(a)) * u for a in np.linspace(-.95, .95, 5)]; [g.kapsul(a, b, 1.0 * u, 1.0 * u, pl('f0cb3c'), 7) for a, b in zip(pt, pt[1:])]; g.kapsul(pt[-1], pt[-1] + V(.9, 0, .8) * u, .5 * u, .4 * u, pl('6a4a24'), 5)


def jaring(g, c, u=1.):
    """Jaring ikan yang digulung."""
    J_ = Bahan(kain('e8e0c6'), lambda a, v, x, y, z: np.where((np.floor((x + z) / 1.3).astype(int) % 2 == 0) | (np.floor((x - z) / 1.3).astype(int) % 2 == 0), .5, -2.2)); g.bagian(); g.elips(V(*c) + V(0, 0, -2.5) * u, V(3.6, 2.8, 3.6) * u, J_, None, 12, 7)


def jaring_kepala():
    """Jaring yang mendarat di kepala: kubah tembus pandang, tepinya melebar dan bergelombang, dengan pemberat timah di ujungnya."""
    from px import Cv
    W_, H_ = 28, 34; cv = Cv(W_, H_); tali, gelap, timah = rgb('f4ecd2'), rgb('8f8468'), rgb('5b6470')
    for y in range(H_ - 3):
        r = 12.6 * (math.sqrt(max(0, 1 - ((y - 11) / 11.5) ** 2)) if y < 11 else 1 + .012 * (y - 11)) * .82 + (.05 * max(0, y - 12)); x0, x1 = round(13.5 - r), round(13.5 + r)
        for x in range(x0, x1 + 1):
            u = (x - 13.5) / max(r, 1); k = round(8 * math.asin(max(-1, min(1, u)))) ; m = (k * 2 + y) % 6 == 0 or (k * 2 - y) % 6 == 0
            if y > H_ - 7 + 2 * math.sin(x * .9): continue
            if x in (x0, x1) or y == 0: cv.px(x, y, gelap)
            elif m: cv.px(x, y, tali)
            elif (x + y) % 2 == 0: cv.px(x, y, (*mix(tali, gelap, .35), 70))
    for x in range(4, 25, 4): y = int(H_ - 7 + 2 * math.sin(x * .9)); cv.px(x, y, timah); cv.px(x, y + 1, timah)
    return cv


_MATA = []


def titik(h, q, c, tol=1.6, w=1, t=1):
    """Cap kotak kecil w x t pixel di titik q kalau tidak tertutup bentuk lain."""
    x, y, z = h.titik(q); x, y = int(math.floor(x)), int(math.floor(y))
    for i in range(w):
        for j in range(t):
            if 0 <= x + i < h.cv.w and 0 <= y + j < h.cv.h and h.I[y + j, x + i] >= 0 and h.Z[y + j, x + i] - z < tol: h.cv.px(x + i, y + j, c)


SUDUT = {'d': 0., 's': math.radians(78), 'u': math.pi}


def gambar_satwa(j, p, ar):
    _MATA.clear(); g, at, R, kp = satwa(j, p); h = rupa(g, 64, 64, 32, 52, SUDUT[ar], pitch=math.radians(22)); m = p.get('mata', 'buka'); gelap = (28, 18, 20)
    if ar != 'u':
        for s in (-1, 1):
            if ar == 's' and s > 0: continue           # mata yang membelakangi
            if j == 'kera':
                e = at(s * 1.55 - (.5 if ar == 'd' else 0), -5.0, .9)
                if m == 'tutup': titik(h, e, rgb('7a4a3e'), 3, 1, 1); titik(h, e + V(1, 0, 0) * (ar == 'd'), rgb('7a4a3e'), 3)
                else: titik(h, e, (250, 244, 232) if m == 'kaget' else gelap, 3, 1, 2); m == 'kaget' and titik(h, e, gelap, 3, 1, 1)
                if m == 'sedih': titik(h, at(s * 2.1 - .5, -4.9, 2.6 - .2), rgb('4a3022'), 3); titik(h, at(s * 1.0 - .5, -4.9, 3.4), rgb('4a3022'), 3)
            else:
                e = at(s * 1.9 - (.5 if ar == 'd' else 0), -3.9, .6)
                if m == 'tutup': titik(h, e, (150, 150, 168), 3, 2 if ar == 'd' else 1, 1)
                else: titik(h, e, (214, 230, 96), 3, 1 if ar == 's' else 1, 2); titik(h, e + V(-.9 * s, 0, 0), (120, 150, 50), 3, 1, 2) if ar == 'd' else None; m == 'kaget' and titik(h, e + V(0, 0, 1), (240, 246, 170), 3, 1, 1)
        if j == 'kera':
            if p.get('mulut'): titik(h, at(-.9, -5.6, -2.2), rgb('5a1f22'), 3, 2, 2)
            else: titik(h, at(-.9, -5.6, -2.3), rgb('9a5f54'), 3, 2, 1)
            titik(h, at(-.4, -5.8, -.9), rgb('7a4a3e'), 3, 1, 1)
        else:
            titik(h, at(-.4, -4.7, -.8), rgb('e59a9a'), 3, 1, 1)
            if p.get('mulut'): titik(h, at(-.9, -4.6, -2.2), rgb('c2505a'), 3, 2, 2)
        for a in _MATA: [titik(h, q, gelap, 2.2) for q in a]
    return h.cv


TAU_ = math.tau
LANTAI = (V(-2.6, -2.4, 1.1), V(2.6, -2.4, 1.1))


def k_diri(u, **k):
    """Monyet berdiri dengan dua kaki."""
    b = math.sin(TAU_ * u); p = dict(q=(0, 1.0, 8.0 + .15 * b), d=(0, -.2, 14.6 + .3 * b), k=(0, -1.4, 21.2 + .3 * b), hr=(0, .05, 0), tl=(5.0, -3.0, 8.5), tk=(-5.0, -3.0, 8.5), kl=(3.0, -.6, 1.1), kk=(-3.0, -.6, 1.1), ekor=TAU_ * u); p.update(k); return p


def k_empat(u, pegang):
    """Berjalan dengan empat anggota; kalau memeluk boneka, satu tangannya tidak dipakai melangkah."""
    f = lambda o: (4.0 * math.cos(TAU_ * (u + o)), 1.1 + 2.2 * max(0, math.sin(TAU_ * (u + o)))); b = abs(math.sin(TAU_ * u)) * .7; a1, a2, c1, c2 = f(0), f(.5), f(.5), f(0)
    p = dict(q=(0, 4.6, 9.4 + b), d=(0, -2.6, 10.6 - b * .3), k=(0, -7.4, 15.4 + .4 * b), hr=(0, .02, .05 * math.sin(TAU_ * u)), tl=(2.6, -4.2 - a1[0], a1[1]), tk=(-2.6, -4.2 - a2[0], a2[1]), kl=(2.8, 4.0 - c1[0], c1[1]), kk=(-2.8, 4.0 - c2[0], c2[1]), ekor=TAU_ * u)
    if pegang: p['tl'] = (2.4, -8.0, 9.6); p['boneka'] = ((3.6, -7.4, 7.6), rx(.5) @ ry(.5), .92)
    return p


def k_duduk(u, **k):
    b = math.sin(TAU_ * u); p = dict(q=(0, 1.4, 3.9), d=(0, 0, 10.6 + .2 * b), k=(0, -1.6, 17.0 + .3 * b), hr=(0, .06, 0), tl=(3.2, -5.6, 6.0), tk=(-3.2, -5.6, 6.0), kl=(4.6, -5.6, 1.1), kk=(-4.6, -5.6, 1.1), ekor=TAU_ * u); p.update(k); return p


DKP = lambda s=0., z=0.: dict(tl=(1.9, -6.4, 9.2 + z), tk=(-1.9, -6.4, 7.8 + z), boneka=((.4 * s, -5.4, 8.8 + z), ry(.16 * s), 1.0))
KERA = {
    'diam': (lambda: [k_duduk(i / 4, **DKP()) for i in range(4)], ('d', 's')), 'berdiri': (lambda: [k_diri(i / 2, **DKP(0, 4.2)) for i in range(2)], ('d', 's', 'u')),
    'jalan': (lambda: [k_empat(i / 6, True) for i in range(6)], ('d', 's', 'u')), 'jalan_k': (lambda: [k_empat(i / 6, False) for i in range(6)], ('d', 's', 'u')),
    'garuk': (lambda: [k_duduk(i / 3, tk=(-5.2, -1.0 + 1.2 * math.sin(TAU_ * i / 3), 19.4 + math.cos(TAU_ * i / 3)), hr=(.1, .06, .24), tl=(2.0, -6.0, 7.2), boneka=((2.2, -5.0, 6.6), ry(.25), .95), mata='tutup' if i == 1 else 'buka') for i in range(3)], ('d',)),
    'peluk': (lambda: [k_duduk(i / 4, **{**DKP(math.sin(TAU_ * i / 4), 1.4), 'hr': (0, .26, .18 * math.sin(TAU_ * i / 4)), 'mata': 'tutup', 'k': (.5 * math.sin(TAU_ * i / 4), -2.2, 16.6)}) for i in range(4)], ('d',)),
    'lihat': (lambda: [k_duduk(0, **{**DKP(), 'hr': (0, -.10, r), 'mata': 'kaget' if r > 0 else 'buka'}) for r in (.26, -.26)], ('d',)),
    'pamer': (lambda: [k_diri(i / 3, tl=(1.8, -4.5, 25.5 + 1.4 * math.sin(TAU_ * i / 3)), tk=(-1.8, -4.5, 25.5 + 1.4 * math.sin(TAU_ * i / 3)), boneka=((0, -4.6, 29.0 + 1.4 * math.sin(TAU_ * i / 3)), ry(.2 * math.sin(TAU_ * i / 3)), 1.), mulut=1, hr=(0, -.12, 0)) for i in range(3)], ('d',)),
    'sedih': (lambda: [k_duduk(i / 2, d=(0, -.8, 10.0), k=(0, -3.2, 15.2 - .4 * i), hr=(0, .40, 0), tl=(2.6, -5.6, 1.6), tk=(-2.6, -5.6, 1.6), mata='sedih') for i in range(2)], ('d', 's')),
    'cari': (lambda: [k_diri(0, hr=(a, .08, 0), tk=(-3.4, -5.4, 23.0) if a else (-5, -3, 8.5), mata='sedih') for a in (-.7, 0, .7)], ('d',)),
    'lompat': (lambda: [k_diri(0, q=(0, 1, 8.0 + z), d=(0, -.2, 14.6 + z), k=(0, -1.4, 21.2 + z), tl=(5.5, -2.5, 23 + z), tk=(-5.5, -2.5, 23 + z), kl=(3.4, -.6, 1.1 + max(0, z)), kk=(-3.4, -.6, 1.1 + max(0, z)), mulut=1) for z in (-1.6, 3.0, 5.0)], ('d',)),
    'makan': (lambda: [k_duduk(i / 3, tl=(2.0, -6.0, 6.4), boneka=((2.4, -5.0, 6.2), ry(.25), .95), tk=(-1.2, -6.6, 13.6 - i * .6), pisang=((-1.0, -7.4, 13.2 - i * .6), .8), mulut=i % 2) for i in range(3)], ('d',)),
}


def c_empat(u):
    f = lambda o: (3.2 * math.cos(TAU_ * (u + o)), .9 + 1.6 * max(0, math.sin(TAU_ * (u + o)))); b = abs(math.sin(TAU_ * u)) * .4; a1, a2 = f(0), f(.5)
    return dict(q=(0, 5.0, 7.6 + b), d=(0, -3.4, 7.9), k=(0, -7.4, 12.6 + b * .5), tl=(1.9, -3.8 - a1[0], a1[1]), tk=(-1.9, -3.8 - a2[0], a2[1]), kl=(2.0, 4.6 - a2[0], a2[1]), kk=(-2.0, 4.6 - a1[0], a1[1]), ekor=TAU_ * u)


def c_duduk(u, **k):
    b = math.sin(TAU_ * u); p = dict(q=(0, 3.0, 3.6), d=(0, -.8, 9.2 + .2 * b), k=(0, -3.0, 15.0 + .2 * b), tl=(1.8, -4.0, .9), tk=(-1.8, -4.0, .9), kl=(3.4, -1.6, .9), kk=(-3.4, -1.6, .9), ekor=TAU_ * u); p.update(k); return p


def c_tegak(a, b=0., **k):
    """Berdiri dengan dua kaki belakang; a = 0 tangan bertemu, 1 terbuka."""
    p = dict(q=(0, 1.0, 6.6 + b), d=(0, .2, 13.4 + b), k=(0, -1.4, 19.2 + b), hr=(0, -.04, .10 * (a - .5)), tl=(.7 + 5.4 * a, -6.2, 14.6 + 1.6 * a + b), tk=(-.7 - 5.4 * a, -6.2, 14.6 + 1.6 * a + b), kl=(2.4, -.4, .9), kk=(-2.4, -.4, .9), ekor=3 * a); p.update(k); return p


KUCING = {
    'jalan': (lambda: [c_empat(i / 6) for i in range(6)], ('d', 's', 'u')), 'diam': (lambda: [c_duduk(i / 4) for i in range(4)], ('d', 's', 'u')), 'kedip': (lambda: [c_duduk(0, mata='tutup')], ('d', 's')),
    'tepuk': (lambda: [c_tegak(a, b, mata=m, mulut=x) for a, b, m, x in ((0, 0, 'tutup', 0), (.7, .5, 'buka', 1), (1, .8, 'buka', 1), (.5, .3, 'buka', 0))], ('d', 's')), 'tatap': (lambda: [c_tegak(.15), c_tegak(.15, .3)], ('d',)),
    'meong': (lambda: [c_duduk(0, hr=(0, -.28, 0), mulut=1, mata='tutup'), c_duduk(.25, hr=(0, -.06, 0))], ('d', 's')), 'kaget': (lambda: [c_duduk(0, q=(0, 3, 5.6), d=(0, -.8, 11.4), k=(0, -2.6, 17.0), mata='kaget', mulut=1)], ('d',)),
    'jilat': (lambda: [c_duduk(0, tk=(-1.0, -6.6, 12.4 + z), hr=(-.1, .34, .1), mata='tutup') for z in (0, 1.2)], ('d',)), 'joget': (lambda: [c_tegak(.9, b, tl=(5.5, -3.5, 20 if i else 9), tk=(-5.5, -3.5, 9 if i else 20), hr=(0, 0, .22 * (1 if i else -1))) for i, b in ((0, 0), (0, .8), (1, 0), (1, .8))], ('d',)),
}


# ================================================================== geng buah "Kebun Jodoh"
LENGAN = pl('5d4632'); SANDAL = pl('3e5a8a')
DURI = Bahan(ramp('3d4a1c 5f702a 8b9a3c b3bd56 d8dd84')); NANAS_K = Bahan(kain('e0962e'), lambda u, v, x, y, z: np.where((np.floor((u * 30 + v * 12) / 2).astype(int) % 2 == 0) ^ (np.floor((u * 30 - v * 12) / 2).astype(int) % 2 == 0), .75, -.75)); SEMANGKA_K = Bahan(kain('4b9a46'), lambda u, v, x, y, z: np.where(np.floor(u * 22 + .9 * np.sin(v * 15)).astype(int) % 3 == 0, -1.9, .35))
MANGGIS_K = Bahan(ramp('1f0d1c 3d1832 642a4e 8e4470 bb74a0')); NIPIS_K = Bahan(kain('8cc03c'), lambda u, v, x, y, z: np.where((np.floor(u * 40).astype(int) * 7 + np.floor(v * 26).astype(int) * 5) % 11 == 0, -.7, 0.)); PISANG_K = Bahan(ramp('7a5a14 b38a20 e6bf36 f8dd62 fdf0a4'), dasar=.3); DAUN = pl('4b9440')
# nama -> (jari-jari badan, tinggi pusat badan)
BUAH = {'durian': ((8.0, 7.2, 8.8), 16.0), 'pisang': ((5.0, 4.8, 10.0), 17.0), 'nanas': ((6.8, 6.2, 8.8), 15.5), 'manggis': ((7.6, 7.2, 7.2), 14.5), 'semangka': ((9.2, 8.2, 9.0), 16.0), 'nipis': ((6.4, 6.2, 6.4), 13.5)}


def badan_buah(g, n, c, R):
    r, _ = BUAH[n]; T = lambda x, y, z: c + R @ V(x, y, z); g.bagian(); kp = g.part
    if n == 'pisang':
        pt = [T(3.4 * (1 - math.cos(a)) - 1.2, 0, 11.0 * math.sin(a)) for a in np.linspace(-1.15, 1.15, 9)]; w = (2.0, 3.6, 4.5, 4.9, 5.0, 4.8, 4.2, 3.2, 1.7); [g.kapsul(a, b, p, q, PISANG_K, 12) for a, b, p, q in zip(pt, pt[1:], w, w[1:])]
        g.bagian(); g.kapsul(pt[-1], pt[-1] + R @ V(1.6, 0, 3.0), 1.2, .9, pl('6a4f26'), 8); g.bagian(); g.putar([(-1.2, 4.9), (0, 5.4), (1.0, 4.7)], T(-1.2, 0, -4.6), R, pl('c94f5a'), 14, .97); g.kapsul(T(2.0, -4.6, -4.8), T(2.9, -5.3, -9.0), 1.1, .9, pl('c94f5a'), 7)   # syal
        return kp
    b = {'durian': DURI, 'nanas': NANAS_K, 'manggis': MANGGIS_K, 'semangka': SEMANGKA_K, 'nipis': NIPIS_K}[n]; g.elips(c, r, b, R, 20, 12)
    if n == 'durian':
        for i in range(84):                    # duri tersebar rata di permukaan, muka dibiarkan lebih bersih
            z = 1 - 2 * (i + .5) / 84; a = i * 2.39996; q = V(math.sqrt(1 - z * z) * math.cos(a), math.sqrt(1 - z * z) * math.sin(a), z)
            if q[1] < -.62 and -.42 < q[2] < .5: continue
            n_ = q / V(*r); n_ /= np.linalg.norm(n_); g.putar([(-.4, 1.25), (2.3, .08)], c + R @ (q * V(*r)), R @ n_, DURI, 5)
        g.bagian(); g.kapsul(T(0, 0, 8.6), T(.8, 0, 12.2), 1.3, 1.1, pl('6d5430'), 8)
    elif n == 'nanas':
        g.bagian()
        for i in range(13): a = i * 2.39996; k = i / 13; g.kapsul(T(0, 0, 8.0), T(math.cos(a) * (5.8 - 4.4 * k), math.sin(a) * (4.6 - 3.4 * k), 12.4 + 5.2 * k), 1.35, .3, DAUN, 6)
    elif n == 'manggis':
        g.bagian()
        for i in range(4): a = i * math.pi / 2 + .6; g.elips(T(3.0 * math.cos(a), 3.0 * math.sin(a), 6.6), (2.7, 2.7, .9), pl('7fa04a'), R @ rz(a), 10, 6)
        g.bagian(); g.kapsul(T(0, 0, 6.8), T(0, 0, 9.4), .9, .8, pl('6d5430'), 7); g.bagian(); [g.elips(T(5.6 * math.sin(a), -6.6 * math.cos(a) * .98, -4.4 - .5 * math.cos(a)), (.75, .75, .75), pl('f4ecdc', dasar=.6), None, 7, 5) for a in np.linspace(-1.2, 1.2, 9)]     # kalung mutiara
    elif n == 'semangka':
        g.bagian(); g.kapsul(T(0, 0, 8.8), T(1.8, 0, 11.4), .9, .6, pl('6f8f3a'), 6); g.bagian(); g.putar([(-1.0, 8.9), (.8, 8.3)], T(0, 0, 4.0), R, pl('e6e0cf'), 20, .9)      # bando olahraga
    else:
        g.bagian(); g.kapsul(T(0, 0, 6.2), T(0, 0, 8.0), .7, .6, pl('6d5430'), 6); g.elips(T(2.6, 0, 8.2), (2.8, 1.5, .7), DAUN, R @ ry(-.35), 10, 6)
    return kp


def buah(n, p):
    """p: z naik turun, r miring, c condong, y belok, tl/tk tangan, kl/kk kaki (x, y, z), raut, mulut."""
    g = Bentuk(); r, z0 = BUAH[n]; R = rz(p.get('y', 0)) @ rx(p.get('c', 0)) @ ry(p.get('r', 0)); c = V(p.get('x', 0), 0, z0 + p.get('z', 0)); g_kp = badan_buah(g, n, c, R); w = r[0] - (1.2 if n == 'pisang' else 0)
    for k, s in (('kl', 1), ('kk', -1)):
        f = V(*p.get(k, (s * 3.0, 0, 0))); a = c + R @ V(s * 2.9, 0, -r[2] * .78 if n != 'pisang' else -9.0); t = f + V(0, 0, 1.4); m, t = _ik(a, t, 4.4, 4.4, (s * .3, -1, 0)); g.bagian(); g.kapsul(a, m, 1.15, 1.05, LENGAN, 7); g.kapsul(m, t, 1.05, 1.0, LENGAN, 7); g.bagian(); g.kotak(t + V(0, -1.0, -.9), (3.0, 5.0, 1.3), SANDAL)
    for k, s in (('tl', 1), ('tk', -1)):
        a = c + R @ V(s * w * .92, -.4, .6); t = c + R @ V(*p.get(k, (s * (w + 2.2), -1.5, -5.6))); m, t = _ik(a, t, 4.8, 4.8, (s, .5, -.6)); g.bagian(); g.kapsul(a, m, 1.05, .95, LENGAN, 7); g.kapsul(m, t, .95, .9, LENGAN, 7); g.elips(t, (1.35, 1.35, 1.35), pl('f3ead6'), None, 9, 6)
    return g, c, R


def gambar_buah(n, p, ar):
    g, c, R = buah(n, p); h = rupa(g, 72, 72, 36, 58, {'d': 0., 's': math.radians(48)}[ar], pitch=math.radians(20)); r, _ = BUAH[n]; raut = p.get('raut', 'biasa'); G, P_ = (30, 22, 26), (250, 247, 238)
    z0 = {'nanas': -1.0, 'manggis': .4, 'pisang': 2.0}.get(n, .6); dx = -.9 if n == 'pisang' else 0
    def muka(x, z): q = max(.05, 1 - (x / r[0]) ** 2 - (z / r[2]) ** 2); return c + R @ V(x + dx, -r[1] * math.sqrt(q) - .4, z)
    sx = 2.1 if n == 'nipis' else 2.5
    for s in (-1, 1):
        x, y, _ = h.titik(muka(s * sx, z0 + 1.2)); x, y = int(math.floor(x)) - 1, int(math.floor(y)) - 1
        def cap(i, j, w):
            if 0 <= x + i < 72 and 0 <= y + j < 72 and h.I[y + j, x + i] >= 0: h.cv.px(x + i, y + j, w)
        if n == 'nanas' and raut != 'kaget':                # kacamata hitam
            for i in range(-1, 4):
                for j in range(3): (i in (-1, 3) and j == 2) or cap(i, j, (24, 26, 34) if (i, j) != (1, 0) else (110, 126, 150))
            s < 0 and cap(4, 0, (24, 26, 34))
        elif raut in ('senang', 'tutup'):
            for i, j in (((0, 1), (1, 0), (2, 1)) if raut == 'senang' else ((0, 1), (1, 1), (2, 1))): cap(i, j, G)
        else:
            besar = raut == 'kaget'
            for i in range(3):
                for j in range(-1 if besar else 0, 3): cap(i, j, P_)
            i = 1 if ar == 'd' else 2
            cap(i, 1, G); besar or cap(i, 2, G); raut == 'biasa' and cap(1, 0, mix(P_, G, .15))
            if n == 'manggis': cap(-1 if s < 0 else 3, -1, G); cap(0 if s < 0 else 2, -1, G)
        m = 1 if s < 0 else -1; al = {'marah': ((1 - m, -3), (1, -2), (1 + m, -1)), 'sedih': ((1 - m, -1), (1, -2), (1 + m, -3)), 'kaget': ((0, -3), (1, -4), (2, -3))}.get(raut, ((0, -2), (1, -2), (2, -2)))
        if raut != 'biasa' or n in ('durian', 'nipis'): [cap(i, j, G) for i, j in al]
        if raut in ('senang', 'malu'): cap(1 - 2 * m + (0 if m > 0 else 0), 4, (226, 112, 108)); cap(1 - 3 * m, 4, (226, 112, 108))
    x, y, _ = h.titik(muka(0, z0 - 2.6)); x, y = int(math.floor(x)), int(math.floor(y)); ml = p.get('mulut', 0)
    def cm(i, j, w):
        if 0 <= x + i < 72 and 0 <= y + j < 72 and h.I[y + j, x + i] >= 0: h.cv.px(x + i, y + j, w)
    if ml == 2: [cm(i, j, (196, 70, 74) if j == 2 and abs(i) < 2 else (70, 20, 28)) for i in range(-2, 3) for j in range(0, 3) if not (abs(i) == 2 and j == 2)]
    elif ml == 1: [cm(i, j, (70, 20, 28)) for i in (-1, 0, 1) for j in (0, 1)]
    elif raut == 'sedih' or raut == 'marah': [cm(i, 1 if abs(i) == 2 else 0, (70, 20, 28)) for i in range(-2, 3)]
    else: [cm(i, 0 if abs(i) == 2 else 1, (70, 20, 28)) for i in range(-2, 3)]
    return h.cv


def b_jalan(n, u):
    f = lambda o: (3.4 * math.cos(TAU_ * (u + o)), 2.2 * max(0, math.sin(TAU_ * (u + o)))); a, b = f(0), f(.5); s = math.sin(TAU_ * u); w = BUAH[n][0][0]
    return dict(z=.9 * abs(s), r=.10 * s, kl=(3.0, -a[0], a[1]), kk=(-3.0, -b[0], b[1]), tl=(w + 2.2, -1.5 + 2.5 * s, -5.0), tk=(-w - 2.2, -1.5 - 2.5 * s, -5.0))


def _bg(n):
    w = BUAH[n][0][0]; S = lambda u: math.sin(TAU_ * u); t = lambda x, y, z, s=1: (s * (w + x), y, z)
    return {
        'diam': ([dict(z=.35 * S(i / 2 + .25)) for i in range(2)], ('d', 's')), 'jalan': ([b_jalan(n, i / 6) for i in range(6)], ('d', 's')),
        'bicara': ([dict(z=.4 * k, r=.05 * k, tl=t(3.0, -4.5, 1.0 + 3.0 * k), tk=t(1.8, -2.0, -4.6, -1), mulut=m) for k, m in ((0, 1), (1, 2), (.5, 0))], ('d', 's')),
        'tawa': ([dict(z=1.3 * k, c=-.10, tl=t(-2.5, -6.5, -2.0), tk=t(-2.5, -6.5, -2.0, -1), raut='senang', mulut=2) for k in (0, 1)], ('d', 's')),
        'marah': ([dict(z=.6 * k, r=.05 * (k * 2 - 1), c=.10, tl=t(2.0, -3.0, -1.5 + k), tk=t(2.0, -3.0, -1.5 + k, -1), raut='marah', mulut=2 * k) for k in (0, 1)], ('d', 's')),
        'kaget': ([dict(z=1.6, c=-.12, tl=t(2.4, -3.5, 6.5), tk=t(2.4, -3.5, 6.5, -1), raut='kaget', mulut=1)], ('d', 's')), 'sedih': ([dict(z=-1.0, c=.16, tl=t(-.5, -3.0, -6.5), tk=t(-.5, -3.0, -6.5, -1), raut='sedih')], ('d', 's')),
        'gaya': ([dict(z=.5 * k, r=-.14, tl=t(1.2, -2.4, -1.0), tk=t(2.2, -3.2, 7.0 + k, -1), raut='senang') for k in (0, 1)], ('d',)), 'malu': ([dict(z=-.5, r=.12 * k, c=.08, tl=(2.2, -w - 1.6, -1.6), tk=(-2.2, -w - 1.6, -1.6), raut='malu') for k in (-1, 1)], ('d',)),
    }


# ================================================================== barang
def barang():
    o = {}
    def R_(g, w, h, ox, oy, yaw=0., m=24): return rupa(g, w, h, ox, oy, yaw, pitch=math.radians(m)).cv, (ox, oy)
    bsi = Bahan(ramp('3a4048 5d666f 8a949d b7c0c6 e6ecee')); BN = pl('3f8f52')
    g = Bentuk(); g.putar([(0, 3.4), (7.5, 4.8), (8.2, 4.9)], V(0, 0, 0), V(0, 0, 1), BN, 16); g.putar([(7.0, 4.5), (7.01, .1)], V(0, 0, 0), V(0, 0, 1), pl('27603a'), 16); g.bagian(); pt = [V(4.7 * math.cos(a), 0, 8.0 + 4.8 * math.sin(a)) for a in np.linspace(0, math.pi, 9)]; [g.kapsul(a, b, .4, .4, bsi, 5) for a, b in zip(pt, pt[1:])]; o['barang/ember'] = R_(g, 32, 32, 16, 24)
    g = Bentuk(); g.kotak(V(0, 0, 4), (4.6, 1.3, 8.4), pl('23262f'), rx(-.2)); g.bagian(); g.kotak(V(0, -.8, 4), (3.6, .4, 6.8), pl('8fd0e6', dasar=1.0), rx(-.2)); o['barang/telepon'] = R_(g, 24, 24, 12, 18)
    KC = Bahan(ramp('7a4a22 a8692e d08f45 eab56c f6dca6'), dasar=.3); g = Bentuk(); g.putar([(0, 2.1), (6.0, 2.7)], V(0, 0, 0), V(0, 0, 1), KC, 12); g.bagian(); g.putar([(6.0, 2.8), (7.2, 2.9)], V(0, 0, 0), V(0, 0, 1), pl('e6f2f2', dasar=.6), 12); g.bagian(); g.kapsul(V(.6, 0, 5), V(2.0, 0, 10.5), .45, .45, pl('e0504a'), 5); o['barang/gelas'] = R_(g, 24, 24, 12, 18)
    BK = Bahan(ramp('7a4214 b06a1e dc9a34 f2c25a fbe39a'), lambda u, v, x, y, z: np.where((np.floor(u * 17).astype(int) * 5 + np.floor(v * 9).astype(int) * 3) % 7 == 0, 1.2, 0.)); g = Bentuk(); g.putar([(0, 3.0), (.8, 5.6), (1.3, 5.8)], V(0, 0, 0), V(0, 0, 1), pl('e9e6de', dasar=.4), 18); g.bagian(); g.elips(V(0, 0, 2.8), (3.9, 3.3, 2.0), BK); g.elips(V(1.8, -.6, 3.2), (2.0, 1.8, 1.4), BK); g.elips(V(-2.0, .5, 3.1), (1.9, 1.7, 1.4), BK); o['barang/bakwan'] = R_(g, 28, 24, 14, 17, 0, 34)
    g = Bentuk(); c = V(0, 0, 5.4); g.elips(c, (4.6, 4.3, 5.0), DURI, None, 14, 9)
    for i in range(54): z = 1 - 2 * (i + .5) / 54; a = i * 2.39996; q = V(math.sqrt(1 - z * z) * math.cos(a), math.sqrt(1 - z * z) * math.sin(a), z); g.putar([(-.3, .9), (1.6, .05)], c + q * V(4.6, 4.3, 5.0), q, DURI, 5)
    g.bagian(); g.kapsul(c + V(0, 0, 4.6), c + V(.5, 0, 7.6), .9, .8, pl('6d5430'), 7); o['barang/durian'] = R_(g, 32, 32, 16, 24)
    _MATA.clear(); g = Bentuk(); boneka(g, (0, 0, 5.2)); h = rupa(g, 32, 32, 16, 24, 0, pitch=math.radians(22)); [titik(h, q, (28, 18, 20), 2.2) for a in _MATA for q in a]; o['barang/boneka'] = h.cv, (16, 24)
    _MATA.clear(); g = Bentuk(); boneka(g, (0, 0, 3.0), rx(-1.25) @ rz(.3)); h = rupa(g, 32, 32, 16, 20, .3, pitch=math.radians(40)); [titik(h, q, (28, 18, 20), 2.2) for a in _MATA for q in a]; o['barang/boneka_rebah'] = h.cv, (16, 20)
    g = Bentuk(); pisang_kecil(g, (0, 0, 2.5), 1.4); o['barang/pisang'] = R_(g, 24, 24, 12, 17)
    g = Bentuk(); jaring(g, (0, 0, 6.5), 1.2); o['barang/jaring'] = R_(g, 24, 24, 12, 18)
    o['barang/jaring_kepala'] = jaring_kepala(), (14, 8)
    # panggung Kebun Jodoh: gapura daun dan janur, papan berhias hati, dan dua bangku batang kelapa
    KY = Bahan(ramp('3b2418 5d3c27 875c3c ae7f55 d0a67a')); g = Bentuk(); [(g.bagian(), g.kapsul(V(s * 34, 0, 0), V(s * 34, 0, 44), 1.9, 1.7, KY, 9)) for s in (-1, 1)]; g.bagian(); pt = [V(-34 + 68 * t, 0, 43 + 11 * math.sin(math.pi * t)) for t in np.linspace(0, 1, 12)]; [g.kapsul(a, b, 1.5, 1.5, KY, 8) for a, b in zip(pt, pt[1:])]
    rnd = np.random.RandomState(7)
    for i, t in enumerate(np.linspace(0, 1, 46)): q = V(-34 + 68 * t, -1.0, 43 + 11 * math.sin(math.pi * t)); a = rnd.uniform(0, math.tau); g.bagian(); g.elips(q + V(2.0 * math.cos(a), rnd.uniform(-1.5, .5), 2.0 * math.sin(a)), (2.3, 1.4, 2.0), DAUN if i % 3 else pl('7fbf52'), ry(a), 8, 5)
    for i, t in enumerate(np.linspace(.04, .96, 9)): q = V(-34 + 68 * t, -2.6, 42 + 11 * math.sin(math.pi * t)); g.bagian(); g.elips(q, (1.7, 1.2, 1.7), pl(('e26a7a', 'f3d15a', 'f4ecdc')[i % 3]), None, 8, 5)
    g.bagian(); g.kotak(V(0, -1.2, 40), (49, 1.6, 12), pl('f2e2b8', dasar=.3)); g.bagian(); g.kotak(V(0, -.9, 40), (52, 1.2, 15), KY)
    h = rupa(g, 96, 84, 48, 70, 0, pitch=math.radians(20)); T_ = lambda x, z: h.titik(V(x, -2.1, z)); MR = rgb('c23b4e')
    H5 = {'K': '101 101 110 101 101', 'E': '111 100 110 100 111', 'B': '110 101 110 101 110', 'U': '101 101 101 101 111', 'N': '1001 1101 1011 1001 1001', 'J': '011 001 001 101 010', 'O': '010 101 101 101 010', 'D': '110 101 101 101 110', 'H': '101 101 111 101 101'}; kt = 'KEBUN JODOH'; lb = sum((len(H5[c].split()[0]) + 1) if c != ' ' else 2 for c in kt) - 1; X, Y, _ = T_(0, 40); X = int(X) - lb // 2; Y = int(Y) - 2
    for c_ in kt:
        if c_ == ' ': X += 2; continue
        for j, br in enumerate(H5[c_].split()): [h.cv.px(X + i, Y + j, MR) for i, b in enumerate(br) if b == '1']
        X += len(H5[c_].split()[0]) + 1
    o['barang/gapura_buah'] = h.cv, (48, 70)
    g = Bentuk(); g.silinder(V(0, 0, 0), V(0, 0, 7.5), 6.2, KY, 18, Bahan(ramp('9a7448 c49c66 dfbd88 f0d8ac fbeccb'), lambda u, v, x, y, z: np.where(np.floor(np.hypot(x, y) / 1.3).astype(int) % 2 == 0, .4, -.6))); o['barang/bangku_buah'] = R_(g, 28, 28, 14, 18)
    return o


def semua(j):
    """Semua gambar satu tokoh: (kunci, kanvas, jangkar)."""
    if j == 'spadermen':
        for k, (f, ar) in SPADERMEN.items():
            for a in ar:
                for i, (p, al) in enumerate(f()): yield f'{j}/{k}/{a}/{i}', gambar_spadermen(p, a, al), (orang.OX, orang.OY)
    elif j in ('kera', 'kucing_hitam'):
        for k, (f, ar) in (KERA if j == 'kera' else KUCING).items():
            for a in ar:
                for i, p in enumerate(f()): yield f'{j}/{k}/{a}/{i}', gambar_satwa('kera' if j == 'kera' else 'kucing', p, a), (32, 52)
    elif j == 'barang':
        for k, (cv, an) in barang().items(): yield k, cv, an
    else:
        for k, (l, ar) in _bg(j).items():
            for a in ar:
                for i, p in enumerate(l): yield f'{j}/{k}/{a}/{i}', gambar_buah(j, p, a), (36, 58)


TOKOH = ('spadermen', 'kera', 'kucing_hitam', *BUAH, 'barang')
