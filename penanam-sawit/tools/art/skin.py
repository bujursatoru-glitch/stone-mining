"""Tokoh baru (Tante Lisya, kafe, anak kampung) dan skin pemain. Dimuat otomatis oleh orang.py.

Skin presiden adalah karakter fiksi bergaya kartun yang menghormati tokohnya: dibedakan lewat pakaian, rambut, dan perawakan umum.
Bukan potret resmi, tidak berisi ajakan politik, dan tidak memakai gambar milik orang lain. Rincian teksnya ada di data/skin.json.
"""
from seragam import *
import seragam

RAMBUT['pirang'] = ramp('3a2412 6b4522 9c6c34 c99650 e8c582')


def ikal(g, sp, b, at, Rh, hs, mw):
    """Rambut panjang bergelombang sampai bahu dengan bando."""
    r = b['rambut']; g.elips(at(0, -1.8, 4.5), np.array([5.0 * mw, 3.5, 2.4]) * hs, r, Rh); g.elips(at(2.6, -3.6, 3.6), np.array([2.4, 1.8, 2.2]) * hs, r, Rh)
    for s in (-1, 1):
        for y, z, w in ((-1.0, -.6, 1.9), (-.4, -3.8, 2.3), (.2, -7.2, 2.2), (.2, -9.6, 1.6)): g.elips(at(s * (5.0 + .35 * math.sin(z)) * mw, y, z), np.array([w, 2.2, 2.4]) * hs, r, Rh)
    for z, w in ((0, 5.4), (-4, 5.6), (-7.6, 4.8), (-10, 3.4)): g.elips(at(0, 3.6, z), np.array([w * mw, 2.9, 3.0]) * hs, r, Rh)
    if 'kain' in sp: g.bagian(); g.putar([(0, 5.7 * hs), (1.3 * hs, 5.75 * hs)], at(0, 1.0, 3.6), Rh @ rx(-.75), b['kain'], 20, mw)


def bob(g, sp, b, at, Rh, hs, mw):
    """Rambut pendek mengembang yang disisir ke belakang."""
    r = b['rambut']; g.elips(at(0, 1.0, 2.6), np.array([6.3 * mw, 6.0, 6.2]) * hs, r, Rh); g.elips(at(0, -2.2, 5.6), np.array([4.9 * mw, 3.4, 2.4]) * hs, r, Rh)
    for s in (-1, 1): g.elips(at(s * 5.4 * mw, .4, -.4), np.array([1.7, 3.0, 3.8]) * hs, r, Rh)


def sisir(g, sp, b, at, Rh, hs, mw):
    """Rambut disisir rapi ke samping dengan belahan yang jelas dan dahi lebar."""
    r = b['rambut']; g.elips(at(0, 1.0, 2.2), np.array([5.5 * mw, 5.5, 5.4]) * hs, r, Rh); g.elips(at(1.4, -2.0, 5.3), np.array([4.4 * mw, 3.0, 1.7]) * hs, r, Rh @ ry(.20)); g.elips(at(-3.4, -1.6, 4.8), np.array([2.0, 2.8, 1.4]) * hs, r, Rh)


def tandan_kepala(g, sp, b, at, Rh, hs, mw):
    """Kostum maskot tandan sawit: kepala menyembul dari tumpukan buah, pelepah di puncaknya."""
    B1, B2 = Bahan(ramp('3a1216 7a2018 c2421f ee7a2c ffc35a')), Bahan(ramp('2a0f18 541a22 96301f d45a26 f7a648'))
    for k in range(38):
        a = k * 2.399963; t = k / 37; z = 9.5 - 15 * t; q = 4.4 + 4.4 * math.sin(math.pi * min(1, .18 + t * .72)); x, y = q * math.cos(a), q * math.sin(a) * .92
        if y < -3.2 and -6.5 < z < 5.2 and abs(x) < 5.4: continue
        g.elips(at(x * mw, y + .8, z), np.array([2.5, 2.5, 2.8]) * hs, B1 if k % 3 else B2, Rh, 9, 6)
    D = Bahan(RP['frond'][:5]); g.bagian()
    for a in (.4, 1.6, 2.8, 4.0, 5.3):
        pr = at(0, .8, 11)
        for i in range(1, 5): t = i / 4; q = at(math.cos(a) * 8.5 * t, .8 + math.sin(a) * 6.5 * t, 11 + 5.2 * math.sin(t * 2.2)); g.kapsul(pr, q, (1.5 - t * .7) * hs, (1.4 - t * .8) * hs, D, 6); pr = q


KEPALA.update(ikal=ikal, bob=bob, sisir=sisir, tandan=tandan_kepala)


def medali(cap, sp, J, dep):
    if dep <= .35 or 'medali' not in sp: return
    Rc, C = J['Rc'], J['C']; w = ('c8372f', 'e8c65a', '3f7f63', '4a78b8')
    for i in range(int(sp['medali'])):
        for q in range(4): cap(C + Rc @ np.array([-1.7 - q * .9, -4.4 - sp['perut'] * .3, -2.4 - i * 1.0]), rgb(w[(i + q // 2) % 4]), 3.6)


def empat_saku(cap, sp, J, dep):
    """Kemeja safari: garis tutup saku di dada dan pinggul, dan kerah lebar."""
    if dep <= .35 or not sp.get('safari'): return
    Rc, C, W_ = J['Rc'], J['C'], J['W']; c = kain(sp['baju']); pr = sp['perut']
    for s in (-1, 1):
        for x in (2.0, 2.9, 3.8, 4.7):
            cap(C + Rc @ np.array([s * x, -4.2 - pr * .3, -3.2]), c[1], 3.6); cap(W_ + Rc @ np.array([s * x, -4.4 - pr * .8, 1.2]), c[1], 3.8)
        cap(C + Rc @ np.array([s * 1.6, -3.9, .5]), c[4], 3.2); cap(C + Rc @ np.array([s * 2.4, -3.7, -.3]), c[4], 3.2)


RINCI.extend((medali, empat_saku))

ANAK_K = dict(lebar=.80, bahu=.80, muka=1.12)
WARGA_BARU = {
    'lisya': O(kulit='langsat', rambut='coklat', kepala='ikal', kain='f4c04e', baju='e27a98', celana='3d4a6b', celemek='fbeef0', lebar=1.0, perut=.3, bahu=.88, tinggi=.96, lengan='gulung', sepatu='sandal', lentik=True),
    'barista': O(kulit='sawo', kepala='jambul', baju='2f353c', celana='3a3f4c', celemek='a8683a', kaca=True, lebar=.94, tinggi=1.02, lengan='gulung', sepatu='kets'),
    'pelayan': O(kulit='langsat', kepala='kerudung', kain='c98a4a', baju='f1ece2', celana='4a4a52', celemek='3b4046', lebar=.90, bahu=.86, tinggi=.94, sepatu='kets', lentik=True),
    'bocah_l': O(kulit='gelap', kepala='cepak', baju='e8b53a', celana='3f6a8a', tinggi=.66, lengan='pendek', pendek=True, sepatu='sandal', **ANAK_K),
    'bocah_p': O(kulit='sawo', kepala='kuncir', baju='7fb8c9', rok='c9566e', tinggi=.65, lengan='pendek', sepatu='sandal', lentik=True, lebar=.78, bahu=.76, muka=1.12),
}
HIJAU = '5b8a78'                                   # baju berwarna ini bisa diganti warnanya di permainan
SKIN = {
    'putri': O(kulit='langsat', kepala='kain_topi', kain='d9b36a', baju=HIJAU, celana='5a4a63', lebar=.92, bahu=.88, tinggi=.96, lentik=True, saku=True),
    'santai': O(kulit='sawo', kepala='topi', kain='c9473f', baju=HIJAU, celana='4f5f7a', lengan='pendek', pendek=True, sepatu='kets', tas='7a5434'),
    'batik': O(kulit='sawo', kepala='peci', muda=True, baju='8a4a2c', batik=True, celana='262b38', sepatu='kulit'),
    'juragan': O(kulit='matang', kepala='topi_lebar', kain='ece0c4', pita_topi='7a2f2a', baju='f0ebe0', celana='4a3a30', rompi='7a3b2c', polos=True, rantai=True, kaca='hitam', kumis='hitam', lebar=1.10, perut=1.3, sepatu='bot_coklat', lengan='gulung'),
    'tandan': O(kulit='sawo', kepala='tandan', baju='d9622a', celana='3f7a42', lebar=1.10, perut=1.4, sepatu='bot_coklat'),
    # tamu dari Istana: penghormatan bergaya kartun
    'soekarno': O(kulit='sawo', kepala='peci', muda=True, baju='ebe7da', celana='e2ddcf', jas=True, dalam='f7f4ea', dasi='22262e', medali=3, pangkat='d8b84a', lebar=1.02, bahu=1.10, tinggi=1.04, sepatu='kulit', pipi=.25, khas=('orasi',)),
    'soeharto': O(kulit='langsat', rambut='uban', kepala='peci', baju='7d4c2a', batik=True, celana='2a2622', lebar=1.08, perut=1.0, tinggi=1.0, muka=1.06, pipi=.6, sepatu='kulit', ramah=True),
    'habibie': O(kulit='sawo', rambut='abu', kepala='sisir', baju='2f3d57', celana='28344a', jas=True, dalam='f6f3ea', dasi='b23a3a', kaca=True, tanda='c23a30', lebar=.94, bahu=.94, tinggi=.92, muka=1.10, sepatu='kulit', khas=('pesawat',)),
    'gusdur': O(kulit='sawo', rambut='abu', kepala='peci', baju='4f6f4a', batik=True, celana='2b2b33', kaca=True, lebar=1.18, perut=2.1, bahu=1.02, tinggi=.95, muka=1.16, pipi=.8, sepatu='sandal'),
    'megawati': O(kulit='langsat', kepala='bob', baju='b52a30', rok='4a2320', batik_rok=True, lebar=1.06, perut=.7, bahu=.92, tinggi=.95, muka=1.10, pipi=.6, sepatu='kulit', lentik=True, tanda='e8c65a'),
    'sby': O(kulit='sawo', kepala='sisir', baju='2f4f86', batik=True, celana='20242e', lebar=1.12, perut=.8, bahu=1.12, tinggi=1.08, muka=1.08, pipi=.5, sepatu='kulit', khas=('gitar',)),
    'jokowi': O(kulit='sawo', kepala='belah', baju='f1f0ea', celana='1f232c', lengan='gulung', lebar=.88, bahu=.94, tinggi=1.03, muka=.94, sepatu='kets', saku=True, tirus=True),
    'prabowo': O(kulit='langsat', rambut='abu', kepala='peci', baju='d9c89f', celana='cdbb90', safari=True, tanda='c8372f', lebar=1.16, perut=1.5, bahu=1.10, tinggi=1.0, muka=1.12, pipi=1., sepatu='kulit'),
}
ORANG.update(WARGA_BARU); seragam.BARU |= set(WARGA_BARU)
ORANG.update({'skin_' + k: v for k, v in SKIN.items()})
# Presiden yang berkunjung memakai rancangan yang sama dengan skinnya
ORANG['presiden'] = dict(SKIN['prabowo'])
PENGENDARA_SKIN = {}
for _k, _v in SKIN.items():
    PENGENDARA_SKIN[_k] = dict(_v, kepala='helm', kain='c9473f')
