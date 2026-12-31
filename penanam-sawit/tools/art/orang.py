"""Orang: rangka bersendi (panggul, tulang belakang, bahu, siku, lutut, telapak) dengan pose per frame.

Tangan dan kaki dicari dengan IK, jadi telapak menapak di tanah dan tangan selalu menggenggam alat.
Satuan pixel. Depan = -y, atas = +z, kiri badan = +x.
"""
import math, random
import numpy as np
from PIL import Image
from px import Cv, INK, mix, rgb, ramp, R as RP
from pahat import *

TAU = 2 * math.pi
KULIT = {
    'sawo': ramp('4a2a26 7a4836 a86c4a c98e63 e3b184'), 'gelap': ramp('38211f 5f392e 87563f aa7653 ca9a70'),
    'langsat': ramp('5c3630 94604a c48a64 e0ae84 f4cfa6'), 'matang': ramp('422522 6d3f30 976043 bb8259 d8a578'),
}
RAMBUT = {'hitam': ramp('0d0e14 16181f 23262f 343944 4d5562'), 'uban': ramp('45494f 6a6f74 92979a b6b9b8 d6d8d3'), 'coklat': ramp('1a0f0c 2c1a14 432a1f 5e3d2b 80573c'), 'abu': ramp('25272c 3a3d43 54585e 72777c 979b9d')}
CAPING = ramp('5a3d20 8a6432 b98d4c d9b46e f0d797')


def anyam(u, v, x, y, z):
    """Anyaman bambu pada caping: lingkar dan jari-jari berselang."""
    a = np.floor(v / 1.9).astype(int); b = np.floor(u * 22 + (a % 2) * .5).astype(int)
    return np.where((a + b) % 2 == 0, .35, -.45)


def garis_v(n, amt):
    return lambda u, v, x, y, z: np.where(np.floor(v / n).astype(int) % 2 == 0, amt, 0.)


def kotak2(n, amt):
    return lambda u, v, x, y, z: -amt * ((np.floor(v / n).astype(int) % 2 == 0) * 1. + (np.floor(u * 40 / n).astype(int) % 2 == 0) * 1.) + amt * .8


def batik(u, v, x, y, z):
    q = np.floor(u * 26).astype(int); w = np.floor(v / 2).astype(int)
    return np.where((q + w) % 3 == 0, .9, np.where((q * 2 + w) % 5 == 0, -.9, 0))


# ------------------------------------------------------------------ siapa saja
def O(**k):
    d = dict(kulit='sawo', rambut='hitam', kepala='rambut', baju='4c7f72', celana='3c4256', sepatu='bot', lebar=1., tinggi=1., perut=0., bahu=1., muka=1., rok=None, lengan='panjang')
    d.update(k); return d


ORANG = {
    'petani': O(kepala='caping', baju='5b8a78', celana='4a4a52', handuk='d9cfb4', parang=True, saku=True),
    'pak_tani': O(kulit='gelap', rambut='uban', kepala='caping_tua', baju='a4643c', celana='54503f', kumis='uban', tinggi=.95, lebar=.94, bungkuk=.16, lengan='gulung', sepatu='sandal', saku=True),
    'pak_kades': O(kulit='sawo', kepala='peci', baju='c3a873', celana='2f3440', kumis='hitam', lebar=1.08, perut=1.1, sepatu='kulit', batik=True, tinggi=1.0),
    'bu_sari': O(kulit='langsat', kepala='kerudung', kain='b5485f', baju='d8a08c', rok='6c3148', lebar=1.05, perut=.8, tinggi=.93, bahu=.88, muka=1.06, sepatu='sandal', celemek='e6dcc0', lentik=True),
    'pak_joko': O(kulit='gelap', kepala='topi', kain='9c3a30', baju='d9d2bd', celana='46566a', lebar=1.22, perut=2.4, tinggi=.98, muka=1.12, lengan='pendek', kumis='hitam', sepatu='sandal', handuk='b5483c'),
    'pak_budi': O(kulit='sawo', kepala='helm', kain='e8b93a', baju='3f678f', celana='343b48', rompi='d9732e', lebar=1.02, tinggi=1.05, sepatu='bot_coklat', bahu=1.06),
    'rina': O(kulit='langsat', rambut='coklat', kepala='kuncir', baju='7da04e', celana='5a4a63', celemek='d9c99a', lebar=.88, bahu=.84, tinggi=.95, muka=.94, sepatu='bot', lengan='gulung', lentik=True),
    'andi': O(kulit='sawo', kepala='jambul', baju='414b5c', celana='414b5c', tinggi=1.04, lebar=.98, bahu=1.1, lengan='pendek', noda=True, sepatu='bot_coklat', kaos='d8d2c4'),
    'pak_rahmat': O(kulit='langsat', kepala='belah', baju='9aa386', celana='3d4038', kaca=True, tinggi=1.02, lebar=.9, sepatu='kulit', tanda='c9b04a', lengan='panjang'),
    'bu_maya': O(kulit='matang', kepala='kerudung', kain='2f7a74', baju='ddcb98', rok=None, celana='35544f', lebar=.94, bahu=.9, tinggi=.99, sepatu='bot', tas='7a5434', lentik=True),
    'dimas': O(kulit='gelap', kepala='topi_mundur', kain='4a6f38', baju='c98f36', celana='4c5464', lebar=.86, bahu=.88, tinggi=.86, muka=1.02, lengan='pendek', sepatu='kets'),
    'pekerja_a': O(kulit='gelap', kepala='caping', baju='7d8444', celana='474650', lengan='panjang', lebar=1.04, bahu=1.05, sepatu='bot', handuk='c8bfa8'),
    'pekerja_b': O(kulit='sawo', kepala='helm', kain='ddd6c4', baju='b8603a', celana='3a4354', rompi='c9c04a', sepatu='bot', tinggi=1.02),
    'pekerja_c': O(kulit='matang', kepala='kain_topi', kain='c46a4a', baju='6f86a0', rok=None, celana='5b4838', lebar=.95, bahu=.88, tinggi=.93, sepatu='bot', lengan='panjang', lentik=True),
    'warga_a': O(kulit='langsat', kepala='kerudung', kain='76609a', baju='b9a6c9', rok='4c3f63', lebar=.98, bahu=.88, tinggi=.92, sepatu='sandal', lentik=True),
    'warga_b': O(kulit='sawo', rambut='coklat', kepala='cepak', baju='c9694c', celana='3f5a70', tinggi=.70, lebar=.80, bahu=.80, muka=1.12, lengan='pendek', sepatu='sandal', pendek=True),
    'warga_c': O(kulit='matang', rambut='abu', kepala='sanggul', baju='8a9c62', rok='7c5236', batik_rok=True, tinggi=.88, lebar=1.0, bahu=.86, perut=.7, sepatu='sandal', bungkuk=.12, lentik=True),
    'warga_d': O(kulit='gelap', kepala='peci', kain='2a2c33', baju='e0dccd', rok='48603f', sarung=True, kumis='abu', rambut='abu', tinggi=.97, lebar=.96, sepatu='sandal'),
    'warga_e': O(kulit='sawo', kepala='belah', baju='a83f3a', celana='2f3542', tinggi=1.0, lebar=.92, lengan='pendek', sepatu='kets'),
    'gadis': O(kulit='langsat', kepala='kepang', baju='e2b04f', rok='a9503f', tinggi=.68, lebar=.78, bahu=.76, muka=1.12, sepatu='sandal', lengan='pendek', lentik=True),
}


def _ik(a, c, l1, l2, pole):
    a, c = np.asarray(a, float), np.asarray(c, float); d = c - a; L = np.linalg.norm(d)
    L2 = min(max(L, abs(l1 - l2) + .05), l1 + l2 - .02); u = d / (L + 1e-9)
    x = (l1 * l1 - l2 * l2 + L2 * L2) / (2 * L2); h = math.sqrt(max(0, l1 * l1 - x * x))
    p = np.asarray(pole, float); p = p - u * (p @ u); p /= np.linalg.norm(p) + 1e-9
    return a + u * x + p * h, a + u * L2


# ------------------------------------------------------------------ sambungan untuk seragam.py
KEPALA = {}         # nama tutup kepala -> fungsi(g, sp, b, at, Rh, hs, mw)
PAKAIAN = []        # fungsi(g, sp, b, J, pose): lapisan luar, tas punggung, dan sejenisnya
RINCI = []          # fungsi(cap, sp, J, menghadap): pixel kecil di dada


# ------------------------------------------------------------------ tubuh
def pose(**k):
    """geser panggul, putaran (belok, condong, miring), kaki [x, y, z, ujung], lengan ('fk', ayun, buka, siku) atau ('ik', titik, kutub)"""
    d = dict(h=(0, 0, 0), pr=(0, 0, 0), cr=(0, 0, 0), hr=(0, 0, 0), kl=(3.1, 0, 0, 0), kk=(-3.1, 0, 0, 0), tl=('fk', .08, .10, .22), tk=('fk', .08, .10, .22),
             alat=None, mata='buka', mulut=0, sarung_tangan=False, bawa=None, duduk=False)
    d.update(k); return d


def rangka(sp, p):
    """Posisi semua sendi."""
    t = sp['tinggi']; J = {'t': t}
    leg1, leg2 = 10.0 * t, 9.8 * t
    hz = 3.75 + 19.62 * t
    H = np.array([p['h'][0], p['h'][1], hz + p['h'][2]], float)
    y, c, r = p['pr']; Rp = rz(y) @ rx(c) @ ry(r)
    y, c, r = p['cr']; Rc = Rp @ rz(y) @ rx(c + sp.get('bungkuk', 0)) @ ry(r)
    y, c, r = p['hr']; Rh = rz(p['pr'][0] * .4 + p['cr'][0] * .4 + y) @ rx((p['pr'][1] + p['cr'][1]) * .35 + c) @ ry(r)
    W = H + Rp @ np.array([0, 0, 4.0 * t]); C = W + Rc @ np.array([0, 0, 9.2 * t])
    sw = 6.0 * sp['bahu'] * (.5 + .5 * t)
    J.update(H=H, Rp=Rp, Rc=Rc, Rh=Rh, W=W, C=C, SL=C + Rc @ np.array([sw, .2, -.3]), SK=C + Rc @ np.array([-sw, .2, -.3]))
    N = C + Rc @ np.array([0, -.2, 2.2 * t]); J['N'] = N
    hs = (.50 + .50 * t) * 1.12; J['hs'] = hs
    J['K'] = N + Rh @ np.array([0, -.5, 6.0 * hs])
    for s, k in (('L', 'kl'), ('K', 'kk')):
        sx = 3.0 * (.6 + .4 * sp['lebar']) * (1 if s == 'L' else -1)
        hip = H + Rp @ np.array([sx, 0, -.6]); f = p[k]
        ank = np.array([f[0], f[1], f[2] + 3.2]); pole = Rp @ np.array([(.12 if s == 'L' else -.12) + (f[4] if len(f) > 4 else 0), -1, 0])
        kn, an = _ik(hip, ank, leg1, leg2, pole)
        J['h' + s], J['l' + s], J['a' + s], J['ujung' + s] = hip, kn, an, f[3]
    a1, a2 = 7.6 * t, 7.4 * t
    for s, k in (('L', 'tl'), ('K', 'tk')):
        sh = J['S' + s]; q = p[k]; sg = 1 if s == 'L' else -1
        if q[0] == 'fk':
            _, sw_, op, el = q
            D = Rc @ (ry(-sg * op) @ rx(sw_) @ np.array([0, 0, -1.])) if False else Rc @ np.array([math.sin(op) * sg, -math.sin(sw_) * math.cos(op), -math.cos(sw_) * math.cos(op)])
            e = sh + D * a1
            D2 = Rc @ np.array([math.sin(op * .35) * sg, -math.sin(sw_ + el), -math.cos(sw_ + el)])
            hnd = e + D2 / np.linalg.norm(D2) * a2
        else:
            pole = q[2] if len(q) > 2 else (.8 * sg, .7, -.8); v = np.asarray(q[1], float)
            if q[0] == 'kep': v = J['K'] + Rh @ v * hs
            elif q[0] == 'dad': v = C + Rc @ v * t
            e, hnd = _ik(sh, v, a1, a2, Rc @ np.asarray(pole, float))
        J['e' + s], J['t' + s] = e, hnd
    return J


_B = {}


def bahan(sp):
    k = tuple(sorted((a, str(v)) for a, v in sp.items()))      # isi, bukan id(): alamat memori bisa terpakai ulang
    if k in _B: return _B[k]
    b = {}
    b['kulit'] = Bahan(KULIT[sp['kulit']], dasar=.55, teduh=.35)
    tx = batik if sp.get('batik') else None
    b['baju'] = Bahan(kain(sp['baju']), tx)
    b['celana'] = Bahan(kain(sp['celana']))
    b['rambut'] = Bahan(RAMBUT[sp['rambut']])
    b['sarung'] = Bahan(kain('cdbf9c'))
    if 'kain' in sp: b['kain'] = Bahan(kain(sp['kain']))
    if sp.get('rok'): b['rok'] = Bahan(kain(sp['rok']), kotak2(3, .7) if sp.get('sarung') else (batik if sp.get('batik_rok') else (lambda u, v, x, y, z: np.where(np.floor(u * 15).astype(int) % 3 == 0, -.6, 0.))))
    for q in ('celemek', 'handuk', 'rompi', 'tas', 'kaos'):
        if q in sp: b[q] = Bahan(kain(sp[q]))
    b['caping'] = Bahan(CAPING, anyam, .1)
    b['caping_tua'] = Bahan([mix(c, (96, 88, 76), .34) for c in CAPING], anyam, -.1)
    st = sp['sepatu']
    b['sepatu'] = Bahan({'bot': ramp('10151a 1a2329 2a363c 44545a 6d7f82'), 'bot_coklat': ramp('1c1210 32201a 503427 74503a 9c7355'), 'kulit': ramp('0f0d0e 1c181a 2d2728 473e3c 6e605a'), 'kets': ramp('4a4a50 7a7a80 a9a9aa d2d0ca f2efe6'), 'sandal': ramp('241710 3e281a 5e3f29 81593a a57a52')}[st])
    b['kayu'] = Bahan(ramp('2b1c17 4a3123 6d4b33 937047 bb966a')); b['besi'] = Bahan(ramp('262d36 465260 707f8c a2b1ba e0eaec'), kuat=1.1)
    b['gelap'] = Bahan(ramp('0c0f14 151a20 222930 353f47 505d66')); b['gembor'] = Bahan(ramp('16323c 23505e 357687 58a0aa 97cfcf')); b['tangki'] = Bahan(ramp('2a4a24 3e6b30 5c9040 84b558 b7da84'))
    b['karung'] = Bahan(ramp('6a5a42 94805c bfa97e dccba2 f3e9c9')); b['buah'] = Bahan(ramp('2e1015 5e1a1c 9a2f1e cf5328 f29140 fccb72'), lambda u, v, x, y, z: np.where((np.floor(u * 13).astype(int) + np.floor(v * 8).astype(int)) % 2 == 0, .8, -.7)); b['pelepah'] = Bahan(RP['frond'][:5])
    _B[k] = b; return b


def tubuh(sp, p):
    """Susun bentuk tubuh. Kembali (Bentuk, sendi)."""
    b = bahan(sp); J = rangka(sp, p); t = J['t']; g = Bentuk(); w = sp['lebar']; hs = J['hs']
    baju, cel = b['baju'], b['celana']
    baju_l = b['kaos'] if 'kaos' in sp else baju
    # kaki
    for s in 'LK':
        g.bagian()
        h, l, a = J['h' + s], J['l' + s], J['a' + s]
        d = l + (a - l) * .30
        if sp.get('rok') and not p['duduk']:
            g.kapsul(l + (a - l) * .45, a, 1.8 * w, 1.5, b['kulit'])
        else:
            g.kapsul(h, l, 3.35 * (.5 + .5 * w), 2.55 * (.6 + .4 * w), cel)
            if sp.get('pendek'): g.kapsul(l, a, 2.0, 1.6, b['kulit'])
            else: g.kapsul(l, a, 2.5 * (.6 + .4 * w), 2.0, cel)
        fr = rz(p['pr'][0] * .5) @ rx(J['ujung' + s])
        toe = a + fr @ np.array([0, -4.3 * (.5 + .5 * t), -2.0]); heel = a + fr @ np.array([0, 1.0, -1.9])
        if sp['sepatu'].startswith('bot'):
            g.kapsul(d + (a - d) * .15, a, 2.75, 2.3, b['sepatu']); g.kapsul(heel, toe, 1.75, 1.6, b['sepatu'])
        elif sp['sepatu'] == 'sandal':
            g.kapsul(heel, toe, 1.35, 1.35, b['kulit']); g.kotak((heel + toe) / 2 - np.array([0, 0, 1.2]), (3.4, 6.6, .9), b['sepatu'], fr)
        else:
            g.kapsul(heel, toe, 1.65, 1.55, b['sepatu'])
    # panggul dan badan
    g.bagian()
    H, Rp, Rc, W, C = J['H'], J['Rp'], J['Rc'], J['W'], J['C']
    pr = sp['perut']; bw = sp['bahu'] * (.5 + .5 * t)
    if sp.get('rok'):
        if p['duduk']:
            g.loft([(H + Rp @ np.array([0, -7, -3.2]), Rp @ rx(1.2), 6.4 * w, 3.6), (H + Rp @ np.array([0, -1, -1]), Rp @ rx(.6), 6.4 * w, 4.4), (H + Rp @ np.array([0, 0, 2.5]), Rp, 5.3 * w, 3.9)], b['rok'])
        else:
            m = (J['aL'] + J['aK']) / 2; sp_ = abs(J['aL'][1] - J['aK'][1]) * .32; sx = abs(J['aL'][0] - J['aK'][0]) * .22
            g.loft([(np.array([m[0], m[1], 4.6 * t + 1.2]), np.eye(3), 5.9 * w + sx, 4.2 + sp_), (H * .55 + np.array([m[0], m[1], 5.0]) * .45, np.eye(3), 5.9 * w, 4.1 + sp_ * .5), (H + Rp @ np.array([0, 0, 0]), Rp, 5.8 * w, 4.1), (H + Rp @ np.array([0, 0, 3.6 * t]), Rp, 4.9 * w, 3.6)], b['rok'])
    else:
        g.loft([(H + Rp @ np.array([0, 0, -2.4]), Rp, 4.4 * w, 3.3), (H + Rp @ np.array([0, 0, .4]), Rp, 5.1 * w, 3.7), (H + Rp @ np.array([0, 0, 2.8 * t]), Rp, 4.9 * w, 3.5)], cel)
    g.bagian()
    bd = baju_l
    cw = (.45 + .55 * w)
    ln = 1 if not sp.get('rok') else .3
    g.loft([(H + Rp @ np.array([0, -pr * .5, 1.4 - ln * 1.5]), Rp, 5.4 * w, 3.9 + pr * .45), (W + Rc @ np.array([0, -pr * .6, .6]), Rc, 5.2 * w, 3.8 + pr * .6), (W + Rc @ np.array([0, -.25 - pr * .25, 4.6 * t]), Rc, 5.7 * cw * (.4 + .6 * bw), 4.0 + pr * .3), (C + Rc @ np.array([0, 0, -1.6]), Rc, 6.1 * bw, 3.8), (C + Rc @ np.array([0, .1, .6]), Rc, 5.0 * bw, 3.0), (C + Rc @ np.array([0, 0, 1.6]), Rc, 2.6, 2.2)], bd)
    if 'rompi' in sp:
        g.loft([(H + Rp @ np.array([0, 0, 1.0]), Rp, 5.8 * w, 4.3), (W + Rc @ np.array([0, -.2, 4.6 * t]), Rc, 6.1 * cw, 4.4), (C + Rc @ np.array([0, 0, -1.2]), Rc, 6.0 * bw, 4.1), (C + Rc @ np.array([0, .1, .9]), Rc, 4.4 * bw, 3.1)], b['rompi'])
    if 'celemek' in sp:
        q = [(-3.6, 5.4), (3.6, 5.4), (4.3, 0), (4.2, -6.5), (-4.2, -6.5), (-4.3, 0)]
        g.bagian(); g.segi([W + Rc @ np.array([x * w, -4.6 - pr * .9, z * t]) for x, z in q], b['celemek'], n=Rc @ np.array([-.1, -1, .15]))
    if 'tas' in sp:
        g.bagian(); g.kotak(H + Rp @ np.array([5.6 * w, .6, 1]), (2.6, 5.5, 5.5), b['tas'], Rp); g.kapsul(H + Rp @ np.array([5.2, -2, 3]), C + Rc @ np.array([-3.4, -2.6, .4]), .6, .6, b['tas'])
    if sp.get('parang') and not p['duduk']:
        g.bagian(); q = H + Rp @ np.array([5.6, .8, 2]); r = H + Rp @ np.array([6.4, 5.2, -7]); g.kapsul(q, r, .95, .8, b['kayu']); g.kapsul(q, q + (q - r) * .28, .7, .8, b['gelap'])
    if p['alat'] == 'semprot':
        g.bagian(); g.kapsul(C + Rc @ np.array([0, 5.8, -8]), C + Rc @ np.array([0, 5.6, -1.6]), 3.4, 3.2, b['tangki']); g.kapsul(C + Rc @ np.array([0, 5.6, 1]), C + Rc @ np.array([0, 5.6, 2]), 1.3, 1.3, b['gelap'])
    for f in PAKAIAN: f(g, sp, b, J, p)
    # leher dan kepala
    K, Rh = J['K'], J['Rh']; mw = sp['muka']
    g.bagian(); g.kapsul(C + Rc @ np.array([0, .2, .6]), K + Rh @ np.array([0, .8, -4.0 * hs]), 2.1, 2.0, b['kulit'])
    if 'handuk' in sp:
        g.bagian(); g.putar([(-1.1, 3.5), (0, 4.0), (1.3, 3.1)], C + Rc @ np.array([0, -.1, 1.2]), Rc, b['handuk'], sq=.86); g.kapsul(C + Rc @ np.array([-2.5, -3.6, .6]), C + Rc @ np.array([-3.0, -4.3, -5.2]), 1.15, 1.25, b['handuk'])
    g.bagian(); J['part_kepala'] = g.part
    g.elips(K + Rh @ np.array([0, .1, .5]) * hs, np.array([5.1 * mw, 5.3, 5.7]) * hs, b['kulit'], Rh)
    q = sp.get('pipi', 0)                                   # pipi tembam: rahang lebih lebar dan bulat
    g.elips(K + Rh @ np.array([0, -1.0 + .15 * q, -2.6]) * hs, np.array([(3.9 + 1.15 * q - .3 * bool(sp.get('tirus'))) * mw, 4.0 + .3 * q, 3.5 + .35 * q]) * hs, b['kulit'], Rh)
    g.elips(K + Rh @ np.array([0, -5.5, -.6]) * hs, np.array([.85, 1.0, 1.0]) * hs, b['kulit'], Rh)
    hd = sp['kepala']
    if hd != 'kerudung':
        for sg in (-1, 1): g.elips(K + Rh @ np.array([sg * 5.0 * mw, .5, -.3]) * hs, np.array([.8, 1.2, 1.5]) * hs, b['kulit'], Rh)
    kep(g, sp, b, K, Rh, hs, mw, C, Rc)
    # lengan
    for s in 'LK':
        g.bagian()
        S, e, h = J['S' + s], J['e' + s], J['t' + s]
        st = b['sarung'] if p['sarung_tangan'] else b['kulit']; lg = sp['lengan']; rw = .5 + .5 * w
        g.kapsul(S, e, 2.35 * rw, 2.0 * rw, baju)
        if lg == 'panjang': g.kapsul(e, e + (h - e) * .82, 1.95 * rw, 1.7, baju); g.kapsul(e + (h - e) * .82, h, 1.35, 1.35, st)
        elif lg == 'gulung': g.kapsul(e, e + (h - e) * .25, 2.1 * rw, 2.1 * rw, baju); g.kapsul(e, h, 1.55, 1.35, b['kulit'])
        elif lg == 'buntung': g.kapsul(S, e, 2.5 * rw, 2.15 * rw, b['kulit']); g.kapsul(e, h, 1.95 * rw, 1.4, b['kulit'])
        else: g.kapsul(S, S + (e - S) * .72, 2.55 * rw, 2.6 * rw, baju); g.kapsul(S + (e - S) * .7, e, 1.7, 1.6, b['kulit']); g.kapsul(e, h, 1.6, 1.35, b['kulit'])
        u = (h - e) / (np.linalg.norm(h - e) + 1e-9)
        g.kapsul(h, h + u * 1.5, 1.6, 1.45, st)
    return g, J


def kep(g, sp, b, K, Rh, hs, mw, C, Rc):
    """Rambut dan tutup kepala."""
    hd = sp['kepala']; r = b['rambut']; nk = sp.get('naik_topi', 0); at = lambda x, y, z: K + Rh @ (np.array([x, y, z + (nk if z > 1.7 else 0)]) * hs)
    def topi_rambut(z0=1.2, tebal=1.0):
        # rambut membungkus belakang dan atas kepala, dahi tetap terbuka
        g.elips(at(0, .9, 1.4), np.array([5.35 * mw, 5.2, 5.6 * tebal]) * hs, r, Rh)
        for sg in (-1, 1): g.elips(at(sg * 4.7 * mw, -.2, .6), np.array([.9, 1.7, 2.4]) * hs, r, Rh)
    if hd in KEPALA: g.bagian(); topi_rambut(); g.bagian(); KEPALA[hd](g, sp, b, at, Rh, hs, mw)
    elif hd in ('rambut', 'belah', 'jambul', 'cepak', 'kuncir', 'sanggul', 'kepang'):
        g.bagian(); topi_rambut()
        if hd == 'belah': g.elips(at(1.6, -2.3, 4.6), np.array([3.9 * mw, 3.0, 2.0]) * hs, r, Rh @ ry(.25)); g.elips(at(-3, -2, 4.3), np.array([2.4, 2.8, 1.7]) * hs, r, Rh)
        elif hd == 'jambul': g.elips(at(0, -2.4, 5.4), np.array([4.3 * mw, 3.2, 2.5]) * hs, r, Rh); g.elips(at(1.4, -3.4, 6.2), np.array([2.6, 1.9, 1.9]) * hs, r, Rh)
        elif hd == 'cepak': g.elips(at(0, -1.7, 4.4), np.array([4.7 * mw, 3.5, 2.0]) * hs, r, Rh)
        else:
            g.elips(at(0, -2.0, 4.3), np.array([4.8 * mw, 3.4, 2.2]) * hs, r, Rh)
            for sg in (-1, 1): g.elips(at(sg * 4.8 * mw, -1.4, -.6), np.array([.9, 1.4, 3.2]) * hs, r, Rh)
            pita = Bahan(kain('c9473f'))
            if hd == 'kuncir':
                g.bagian(); g.elips(at(0, 6.2, 2.6), np.array([1.5, 1.2, 1.5]) * hs, pita, Rh); g.kapsul(at(0, 7.0, 2.4), at(0, 7.8, -5.5), 2.0 * hs, 1.1 * hs, r)
            elif hd == 'sanggul':
                g.bagian(); g.elips(at(0, 5.8, 2.2), np.array([3.0, 2.4, 2.8]) * hs, r, Rh)
            else:
                for sg in (-1, 1): g.bagian(); g.kapsul(at(sg * 5.2, 1, -1.5), at(sg * 5.8, .6, -7.5), 1.7 * hs, 1.0 * hs, r); g.elips(at(sg * 5.9, .6, -7.2), np.array([1.4, 1.4, 1.0]) * hs, pita, Rh)
    elif hd in ('caping', 'caping_tua'):
        g.bagian(); topi_rambut()
        g.bagian(); H_ = 8.2 if hd == 'caping' else 6.8; Rk = 10.6 if hd == 'caping' else 11.2; Rm = Rh @ rx(-.20)
        g.putar([(0, Rk * hs), (.5, Rk * hs * .985), (H_ * .42, Rk * hs * .60), (H_ * .78, Rk * hs * .24), (H_, .35)], at(0, .9, 3.7), Rm, b[hd], 26)
        g.putar([(0, Rk * hs * .98), (.2, 3.)], at(0, .9, 3.6), Rm, Bahan(CAPING[:3], dasar=-1.4), 20)
    elif hd == 'peci':
        g.bagian(); topi_rambut(); g.bagian()
        P = Bahan(ramp('07080c 0f1118 1a1e28 2b3140 454d5e')); g.loft([(at(0, .3, 2.2), Rh, 5.75 * mw * hs, 5.9 * hs), (at(0, .4, 7.4), Rh, 5.1 * mw * hs, 5.5 * hs), (at(0, .4, 7.8), Rh, 4.6 * mw * hs, 5.0 * hs)], P)
    elif hd in ('topi', 'topi_mundur'):
        g.bagian(); topi_rambut(); g.bagian(); s = -1 if hd == 'topi' else 1
        g.elips(at(0, .4, 3.0), np.array([5.8 * mw, 5.9, 4.9]) * hs, b['kain'], Rh)
        g.bagian(); g.putar([(0, 4.8 * hs), (.9 * hs, 4.5 * hs)], at(0, s * 5.2, 2.5), Rh @ rx(-.12 * s), b['kain'], sq=1.0)
        g.putar([(0, 4.8 * hs), (.01, .1)], at(0, s * 5.2, 2.5), Rh @ rx(-.12 * s), Bahan(kain(sp['kain'])[:3], dasar=-1), sq=1.0)
        if s < 0: g.elips(at(0, -5.1, 4.6), np.array([1.5, .5, 1.2]) * hs, Bahan(kain('e8dcb8')), Rh)
    elif hd == 'helm':
        g.bagian(); topi_rambut(); g.bagian()
        g.elips(at(0, .3, 3.0), np.array([6.3 * mw, 6.7, 5.6]) * hs, b['kain'], Rh); g.putar([(0, 7.3 * hs), (.8 * hs, 6.6 * hs)], at(0, -.4, 2.6), Rh, b['kain'], 20, .98)
        g.kapsul(at(0, -5.4, 5.4), at(0, 5.4, 6.0), 1.2 * hs, 1.2 * hs, b['kain']) if False else g.elips(at(0, .3, 4.0), np.array([1.4, 6.9, 5.1]) * hs, b['kain'], Rh)
    elif hd == 'kain_topi':
        # topi lebar perempuan pekerja kebun dengan kain menutup leher
        g.bagian(); topi_rambut(); g.bagian(); g.loft([(at(0, 2.0, -7), Rh, 6.0 * hs, 3.4 * hs), (at(0, 1.6, -2), Rh, 6.0 * mw * hs, 4.8 * hs), (at(0, .6, 3), Rh, 5.7 * mw * hs, 5.6 * hs)], b['kain'])
        g.bagian(); H2 = Bahan(ramp('6b5a3c 93804f bfa76c dcc88f f3e6bb'), anyam); g.elips(at(0, .4, 3.4), np.array([5.6, 5.7, 4.3]) * hs, H2, Rh); g.putar([(0, 9.6 * hs), (.8, 9.0 * hs), (1.2, 5 * hs)], at(0, .2, 2.4), Rh, H2, 22); g.putar([(0, 5.9 * hs), (1.0, 5.8 * hs)], at(0, .3, 3.6), Rh, b['kain'], 18)
    elif hd == 'kerudung':
        k = b['kain']; g.bagian()
        g.elips(at(0, 1.5, .9), np.array([6.1 * mw, 5.8, 6.6]) * hs, k, Rh)
        # bingkai muka: cincin kain mengelilingi wajah
        F = Rh @ rx(math.pi / 2 - .10)
        g.putar([(0, 5.9 * mw * hs), (1.7 * hs, 5.75 * mw * hs), (3.1 * hs, 4.75 * mw * hs)], at(0, -2.2, .4), F, k, 20, 1.10 / mw)
        g.loft([(C + Rc @ np.array([0, -.3, -5.6]), Rc, 6.6 * sp['bahu'], 4.9), (C + Rc @ np.array([0, -.3, -2.2]), Rc, 6.9 * sp['bahu'], 4.7), (C + Rc @ np.array([0, -.2, 1.2]), Rc, 5.0 * sp['bahu'], 4.0), (at(0, .2, -3.0), Rh, 4.4 * mw * hs, 4.3 * hs)], k)


def wajah(h, sp, p, J):
    """Mata, alis, hidung, mulut, kumis, kaca mata: dicap satu per satu di letak kepala yang sebenarnya."""
    cv = h.cv; K, Rh, hs, mw = J['K'], J['Rh'], J['hs'], sp['muka']; sk = KULIT[sp['kulit']]; hr = RAMBUT[sp['rambut']]
    fw = h.R @ Rh @ np.array([0, -1, 0]); a = math.atan2(fw[0], -fw[1])       # 0 = menghadap kamera, + = ke kanan
    if abs(a) > 2.0: return
    part = J['part_kepala']
    def at(x, y, z):
        q = h.titik(K + Rh @ (np.array([x, y, z]) * hs)); return int(math.floor(q[0])), int(math.floor(q[1]))
    def cap(x, y, c, paksa=False):
        if 0 <= x < cv.w and 0 <= y < cv.h and (paksa or h.P[y, x] == part): cv.px(x, y, c)
    bola = (244, 238, 226); iris = (34, 22, 24); alis = hr[1] if sp['rambut'] != 'uban' else hr[1]
    for sg in (-1, 1):
        x3 = sg * 2.25 * mw; d3 = -math.sqrt(max(.1, 1 - (x3 / (5.1 * mw)) ** 2)) * 5.0
        nrm = h.R @ Rh @ np.array([sg * .42, -1, 0]); 
        if -nrm[1] < .22: continue
        x, y = at(x3, d3, .15); near = -nrm[1] > .8
        # dua kolom mata: iris di sisi arah pandang
        k = 1 if a > .3 else (-1 if a < -.3 else (1 if sg < 0 else -1))
        x2 = x + k if near else None
        if p['mata'] == 'tutup':
            cap(x, y + 1, sk[0]); x2 is not None and cap(x2, y + 1, sk[0])
        else:
            cap(x, y, iris); cap(x, y + 1, iris)
            if x2 is not None: cap(x2, y, mix(iris, sk[1], .35)); cap(x2, y + 1, bola)
            if sp.get('lentik'): cap(x - k, y, mix(iris, sk[1], .5))
        naik = 2 if p['mata'] != 'kaget' else 3
        cap(x, y - naik, mix(alis, sk[1], .2)); x2 is not None and cap(x2, y - naik, mix(alis, sk[1], .1)); near and cap(x - k, y - naik + (0 if sp.get('lentik') else 0), mix(alis, sk[1], .45))
        if sp.get('kaca') == 'hitam':
            for q in (-k, 0, k, 2 * k):
                for w_ in (0, 1): cap(x + q, y + w_, (22, 25, 33) if (q + w_) != 0 else (70, 82, 100))
        elif sp.get('kaca'):
            fr = (52, 56, 66)
            for q in (0, k): cap(x + q, y + 2, fr)
            cap(x - k, y, fr); cap(x - k, y + 1, fr); cap(x + 2 * k, y, fr); cap(x + 2 * k, y + 1, fr); cap(x2 if x2 is not None else x, y, (214, 232, 236))
        # pipi
        cx_, cy_ = at(sg * 3.5 * mw, -3.6, -2.2); cap(cx_, cy_, mix(sk[3], rgb('c8553f'), .30 if sp.get('lentik') else .16))
    x, y = at(0, -5.9, -1.4); cap(x if a > -.2 else x, y, sk[1]); 
    if abs(a) < .3: cap(x - 1, y, mix(sk[1], sk[2], .5))
    x, y = at(0, -4.7, -3.5)
    bib = mix(sk[1], rgb('a03a34'), .45); w = 1 if abs(a) < .3 else 0
    if p['mulut'] == 0:
        for q in range(-1 - (0 if not w else 0), 1 + w): cap(x + q, y, bib if not sp.get('lentik') else mix(bib, rgb('c24a4a'), .4))
    else:
        for q in range(-1, 1 + w): cap(x + q, y, rgb('4a1a1c')); cap(x + q, y + 1, rgb('4a1a1c') if p['mulut'] > 1 else bib)
    if 'janggut' in sp:
        c = RAMBUT[sp['janggut']]
        for q in range(-2, 3 if w else 2): cap(x + q, y + 1 + (abs(q) < 2), c[2]); cap(x + q, y + 2, c[1 if abs(q) == 2 else 2])
        cap(x - 2, y, c[1]); cap(x + 2, y, c[1])
    if 'kumis' in sp and not sp.get('tipis'):
        c = RAMBUT[sp['kumis']]
        for q in range(-2, 3 if w else 2): cap(x + q, y - 1, c[2 if abs(q) < 2 else 1])
        if sp['kumis'] == 'uban':
            for q in range(-1, 2): cap(x + q, y + 2, c[2])


def rapikan(cv):
    """Buang pixel sendirian di tepi supaya siluet bersih."""
    A = cv.arr(); m = A[..., 3] > 0; p = np.pad(m, 1); n = p[:-2, 1:-1].astype(int) + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]
    A[m & (n <= 1)] = 0
    return cv.setarr(A)


W, H, OX, OY = 96, 132, 48, 112
MIRING = math.radians(19)      # orang dilihat sedikit lebih rendah supaya wajahnya terbaca
ARAH = {'d': 0., 'sd': math.radians(45), 's': math.radians(90), 'su': math.radians(135), 'u': math.pi}


def gambar(nama, p, arah='d', tambahan=None, kanvas=(96, 132, 48, 112), miring=None):
    sp = ORANG[nama] if isinstance(nama, str) else nama
    W, H, OX, OY = kanvas; g, J = tubuh(sp, p)
    if tambahan: tambahan(g, J, bahan(sp))
    h = rupa(g, W, H, OX, OY, ARAH[arah] if isinstance(arah, str) else arah, pitch=miring or MIRING)
    wajah(h, sp, p, J)
    kancing(h, sp, p, J)
    for q, c in J.get('butir', ()):
        x, y, z = h.titik(q); x, y = int(math.floor(x)), int(math.floor(y))
        if 0 <= x < W and 0 <= y < H and h.Z[y, x] < z: h.cv.px(x, y, c)
    return h.cv


def kancing(h, sp, p, J, blok=1):
    """Detail kecil pakaian: kancing, kerah, saku, noda oli, garis pantul rompi."""
    cv = h.cv; Rc, C, W_ = J['Rc'], J['C'], J['W']; fw = h.R @ Rc @ np.array([0, -1, 0]); dep = -fw[1]
    b = kain(sp['baju'])
    def cap(v, c, tol=2.2):
        x, y, z = h.titik(v); x, y = int(math.floor(x)), int(math.floor(y))
        for i in range(blok):                      # potret besar: satu titik menjadi kotak kecil supaya garisnya menyambung
            for j in range(blok):
                X, Y = x + i - blok // 2, y + j - blok // 2
                if 0 <= X < cv.w and 0 <= Y < cv.h and abs(h.Z[Y, X] - z) < tol * (1 + .8 * (blok - 1)): cv.px(X, Y, c)
    if dep > .5 and 'celemek' not in sp and 'rompi' not in sp and sp['kepala'] != 'kerudung' and 'kaos' not in sp:
        for z in (-9.5, -7, -4.5): cap(C + Rc @ np.array([0, -4.2 - sp['perut'] * .7, z]), b[0], 3)
        cap(C + Rc @ np.array([-1.2, -3.4, .6]), b[4], 3); cap(C + Rc @ np.array([1.2, -3.4, .6]), b[1], 3)
        if sp.get('saku'):
            for x in (2.2, 3.2, 4.2): cap(C + Rc @ np.array([x, -3.6, -3.6]), b[0], 3)
        if 'tanda' in sp: cap(C + Rc @ np.array([-3, -3.8, -3.2]), rgb(sp['tanda']), 3); cap(C + Rc @ np.array([-2, -3.8, -3.2]), rgb(sp['tanda']), 3)
    if 'rompi' in sp and not sp.get('polos'):
        lebar = np.linspace(-6.4, 6.4, 27)
        for x in lebar:
            for sy in (-1, 1): cap(W_ + Rc @ np.array([x, sy * 4.5 * math.sqrt(max(0, 1 - (x / 6.6) ** 2)), 3.2]), rgb('f1ecc4'), 2.4)
    if sp.get('noda'):
        for x, z in ((-2, 1), (2.6, 3), (.6, -2)): cap(W_ + Rc @ np.array([x, -4.1, z]), b[0], 3)
    for f in RINCI: f(cap, sp, J, dep)
    if 'celemek' not in sp and not sp.get('rok') and 'jas_panjang' not in sp and sp.get('sabuk', True) and dep > .3:
        for x in (-4, -3, -2, -1, 0, 1, 2, 3, 4): cap(J['H'] + J['Rp'] @ np.array([x * sp['lebar'], -3.9 - sp['perut'] * .6, .1]), rgb('2a1d18') if x not in (0,) else rgb('c9a65a'), 2.6)


import skin         # tokoh baru dan skin pemain (skin.py memuat seragam.py lebih dulu)
import duo          # Reza Auditore dan Ladesh Gimank, tokoh parodi sistem dramok
import seragam      # mendaftarkan seragam dan orang-orang kota ke ORANG, KEPALA, PAKAIAN, RINCI
