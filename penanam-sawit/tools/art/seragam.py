"""Seragam dan orang-orang di luar tokoh lama: murid, guru, polisi, pemadam, dokter, koki, nelayan, penambang, dan warga kota.

Dimuat otomatis oleh orang.py. Setiap fungsi di sini menambah satu lapisan ke tubuh yang sama, jadi semua animasi langsung berlaku.
"""
from orang import *

EMAS = ramp('6b4a18 9c7224 d2a53a f0d06a fff0b0')


# ------------------------------------------------------------------ tutup kepala
def topi_dinas(g, sp, b, at, Rh, hs, mw):
    """Topi pet: pita gelap, mahkota lebar yang naik ke depan, lidah hitam, lencana emas."""
    P = Bahan(kain(sp['kain'])); D = Bahan(ramp('08090c 101217 1b1e26 2c313c 474e5c'))
    g.loft([(at(0, .3, 2.2), Rh, 5.75 * mw * hs, 5.9 * hs), (at(0, .3, 4.0), Rh, 5.7 * mw * hs, 5.8 * hs)], D)
    g.loft([(at(0, .3, 4.0), Rh, 5.8 * mw * hs, 5.9 * hs), (at(0, -.4, 6.6), Rh @ rx(-.22), 7.4 * mw * hs, 7.2 * hs), (at(0, -.3, 7.4), Rh @ rx(-.22), 6.6 * mw * hs, 6.5 * hs), (at(0, -.2, 7.7), Rh @ rx(-.22), 3.0 * hs, 3.0 * hs)], P)
    g.bagian(); g.putar([(0, 4.6 * hs), (.7 * hs, 4.3 * hs)], at(0, -4.6, 2.0), Rh @ rx(.30), D, sq=.8)
    g.elips(at(0, -6.1, 5.0), np.array([1.2, .6, 1.3]) * hs, Bahan(EMAS, dasar=.5), Rh)


def helm_damkar(g, sp, b, at, Rh, hs, mw):
    k = b['kain']; g.elips(at(0, .3, 3.0), np.array([6.2 * mw, 6.8, 5.8]) * hs, k, Rh)
    g.putar([(0, 7.6 * hs), (.7 * hs, 6.9 * hs)], at(0, .6, 2.4), Rh @ rx(-.10), k, 20, 1.12)
    g.elips(at(0, 5.6, 1.4), np.array([5.2, 3.4, 1.2]) * hs, k, Rh @ rx(-.5))
    g.elips(at(0, .3, 4.2), np.array([1.3, 7.0, 5.2]) * hs, Bahan(kain(sp.get('jambul_helm', 'f0ece0'))), Rh)
    g.bagian(); g.elips(at(0, -6.4, 4.6), np.array([1.9, .7, 2.0]) * hs, Bahan(EMAS, dasar=.3), Rh)


def topi_koki(g, sp, b, at, Rh, hs, mw):
    K = Bahan(ramp('8f959c b9bec2 dcded9 f3f2ea ffffff'))
    g.loft([(at(0, .3, 2.2), Rh, 5.7 * mw * hs, 5.8 * hs), (at(0, .3, 5.0), Rh, 5.5 * mw * hs, 5.6 * hs)], K)
    g.bagian(); g.elips(at(0, .5, 7.4), np.array([6.6 * mw, 6.3, 3.9]) * hs, K, Rh)
    for s in (-1, 1): g.elips(at(s * 3.0, -1.8, 8.2), np.array([3.0, 2.8, 2.7]) * hs, K, Rh)


def topi_lebar(g, sp, b, at, Rh, hs, mw):
    k = b['kain']; g.loft([(at(0, .3, 3.0), Rh, 5.7 * mw * hs, 5.9 * hs), (at(0, .3, 7.2), Rh, 4.7 * mw * hs, 5.0 * hs), (at(0, .3, 8.0), Rh, 3.2 * mw * hs, 3.6 * hs)], k)
    g.putar([(0, 5.95 * hs), (1.3 * hs, 5.8 * hs)], at(0, .3, 3.3), Rh, Bahan(kain(sp.get('pita_topi', '3a2a20'))), 18)
    g.bagian(); g.putar([(0, 9.6 * hs), (.7 * hs, 9.2 * hs), (1.0 * hs, 5.4 * hs)], at(0, .3, 2.5), Rh @ rx(-.06), k, 24, .96)
    g.putar([(0, 9.4 * hs), (.1, 4.)], at(0, .3, 2.4), Rh @ rx(-.06), Bahan(kain(sp['kain'])[:3], dasar=-1.2), 20)


def ikat(g, sp, b, at, Rh, hs, mw):
    g.elips(at(0, -1.7, 4.2), np.array([4.7 * mw, 3.5, 2.0]) * hs, b['rambut'], Rh)
    g.bagian(); g.putar([(0, 5.75 * hs), (1.9 * hs, 5.6 * hs)], at(0, .4, 2.2), Rh @ rx(-.12), b['kain'], 18, mw); g.kapsul(at(1.5, 5.8, 3.0), at(3.4, 7.0, -.4), 1.0 * hs, .7 * hs, b['kain'])


KEPALA.update(topi_dinas=topi_dinas, helm_damkar=helm_damkar, topi_koki=topi_koki, topi_lebar=topi_lebar, ikat=ikat)


# ------------------------------------------------------------------ lapisan pakaian
def lapisan(g, sp, b, J, p):
    H_, Rp, Rc, W_, C, t, w = J['H'], J['Rp'], J['Rc'], J['W'], J['C'], J['t'], sp['lebar']; bw = sp['bahu'] * (.5 + .5 * t); cw = .45 + .55 * w; pr = sp['perut']
    if sp.get('jas_panjang') and not p['duduk']:            # jas dokter sampai paha, belahannya di depan
        m = (J['lL'] + J['lK']) / 2; g.bagian()
        g.loft([(H_ * .35 + m * .65, Rp, 6.5 * w, 4.9), (H_ + Rp @ np.array([0, 0, -1.0]), Rp, 6.1 * w, 4.5), (H_ + Rp @ np.array([0, -pr * .4, 3.6 * t]), Rp, 5.5 * w, 4.1 + pr * .4)], b['baju'])
    if sp.get('jas'):                                       # jas setelan: dada lebih tebal dan ujungnya menutup ikat pinggang
        g.bagian(); g.loft([(H_ + Rp @ np.array([0, 0, -2.6]), Rp, 5.9 * w, 4.4), (W_ + Rc @ np.array([0, -.2 - pr * .5, 1.0]), Rc, 5.5 * w, 4.2 + pr * .5), (W_ + Rc @ np.array([0, -.25, 5.0 * t]), Rc, 6.1 * cw, 4.4), (C + Rc @ np.array([0, 0, -1.2]), Rc, 6.3 * bw, 4.2), (C + Rc @ np.array([0, .1, .9]), Rc, 5.0 * bw, 3.2)], b['baju'])
    if 'ransel' in sp and not p['duduk']:
        k = Bahan(kain(sp['ransel'])); g.bagian(); u = .55 + .45 * t
        g.loft([(C + Rc @ np.array([0, 6.0, -9.5]) * u, Rc, 4.3 * u, 2.6 * u), (C + Rc @ np.array([0, 6.4, -5]) * u, Rc, 4.6 * u, 3.0 * u), (C + Rc @ np.array([0, 5.8, -.8]) * u, Rc, 3.8 * u, 2.2 * u), (C + Rc @ np.array([0, 5.6, .2]) * u, Rc, 1.6 * u, 1.0 * u)], k)
        g.elips(C + Rc @ np.array([0, 8.6, -7.0]) * u, np.array([2.9, 1.1, 2.2]) * u, Bahan(kain(sp['ransel']), dasar=.7), Rc)
        for s in (-1, 1): g.kapsul(C + Rc @ np.array([s * 3.4, -3.4, -.4]) * u, C + Rc @ np.array([s * 4.2, -3.2, -6.5]) * u, .7 * u, .6 * u, k)


PAKAIAN.append(lapisan)


def dada(cap, sp, J, dep):
    """Dasi, kerah, stetoskop, rantai, pita pantul: pixel yang menempel di permukaan badan."""
    Rc, C, W_ = J['Rc'], J['C'], J['W']; pr = sp['perut']; at = lambda x, y, z: C + Rc @ np.array([x, y - pr * .35, z])
    if 'pita' in sp:
        c = rgb(sp['pita']); w = sp['lebar']
        for x in np.linspace(-6.6 * w, 6.6 * w, 29):
            for sy in (-1, 1):
                y = sy * 4.4 * math.sqrt(max(0, 1 - (x / (6.8 * w)) ** 2)); cap(W_ + Rc @ np.array([x, y - (pr * .5 if sy < 0 else 0), 1.2]), c, 2.8); cap(W_ + Rc @ np.array([x, y - (pr * .3 if sy < 0 else 0), 5.4]), c, 2.8)
        for s, e, h in (('L', 'eL', 'tL'), ('K', 'eK', 'tK')):
            q = J[e] * .5 + J[h] * .5
            for k in np.linspace(0, TAU, 14): cap(q + np.array([1.9 * math.cos(k), 1.9 * math.sin(k), 0]), c, 2.4)
    if dep <= .35: return
    if 'dalam' in sp:                                       # segitiga kemeja di balik jas
        c = kain(sp['dalam'])
        for i, z in enumerate(np.arange(.4, -5.6, -.9)):
            for x in np.arange(-1.9 + i * .3, 2.0 - i * .3, .8): cap(at(x, -4.3, z), c[3 if x < .5 else 2], 3.4)
    if 'dasi' in sp:
        c = kain(sp['dasi']); u = .5 + .5 * J['t']
        for z in np.arange(-.2, -7.4 * u, -.8): cap(at(0, -4.4, z), c[2], 3.6); (-5.8 * u < z < -2.2 * u) and cap(at(.9, -4.4, z), c[1], 3.6)
        for x in (-1, 1): cap(at(x, -3.8, .3), c[2], 3.2)
    if sp.get('stetoskop'):
        for x, z in ((-2.4, .4), (-2.7, -.8), (-2.5, -2.0), (-1.8, -3.1), (2.4, .4), (2.7, -.8), (2.5, -2.0), (1.8, -3.1), (.9, -4.0), (-.9, -4.0), (0, -4.8)): cap(at(x, -4.2, z), rgb('2b3442'), 3.4)
        for x, z in ((0, -5.8), (.9, -5.8), (0, -6.6), (.9, -6.6)): cap(at(x, -4.4, z), rgb('b9c6ce'), 3.4)
    if sp.get('rantai'):
        for x, z in ((-2.2, .2), (-1.6, -1.0), (-.8, -1.8), (0, -2.2), (.8, -1.8), (1.6, -1.0), (2.2, .2)): cap(at(x, -4.0, z), EMAS[3 if x < 1 else 2], 3.4)
    if 'kartu' in sp:
        for x, z in ((2.4, -5), (3.3, -5), (2.4, -5.9), (3.3, -5.9), (2.4, -6.8), (3.3, -6.8)): cap(at(x, -4.0, z), rgb('f3f1e6') if z < -5.2 else rgb(sp['kartu']), 3.4)
    if 'pangkat' in sp:
        for s in (-1, 1):
            for x in (3.9, 4.8): cap(at(s * x, -1.4, .9), rgb(sp['pangkat']), 3.0)


RINCI.append(dada)


# ------------------------------------------------------------------ siapa saja
PUTIH = 'eeece2'
LAMA = set(ORANG)
ANAK = dict(lebar=.80, bahu=.80, muka=1.12)
ORANG.update({
    # delapan tokoh baru
    'vina': O(kulit='langsat', kepala='kerudung', kain='d4577c', baju='f0bd58', rok='7a3b68', batik_rok=True, lebar=.95, bahu=.88, tinggi=.95, muka=1.0, sepatu='sandal', tas='b93636', lentik=True),
    'tio': O(kulit='gelap', kepala='helm', kain='eceee6', baju='b99c66', celana='3a3e4a', rompi='de6d2b', kumis='hitam', lebar=1.2, perut=2.1, bahu=1.12, tinggi=1.02, muka=1.10, sepatu='bot_coklat', rantai=True, lengan='gulung'),
    'afan': O(kulit='langsat', kepala='belah', baju='e9eeee', celana='36455a', jas_panjang=True, dalam='8fb9d6', stetoskop=True, kaca=True, lebar=.94, tinggi=1.03, sepatu='kulit'),
    'reza': O(kulit='sawo', kepala='jambul', baju='7b3040', celana='2a2e3a', jas=True, dalam='f2ede1', lebar=.98, bahu=1.05, tinggi=1.05, sepatu='kulit', saku=True),
    'ariski': O(kulit='sawo', kepala='topi_dinas', kain='4d3a2a', baju='93754e', celana='4b392a', tanda='e8c65a', pangkat='e8c65a', lebar=1.0, bahu=1.10, tinggi=1.05, sepatu='kulit', saku=True),
    'bian': O(kulit='langsat', kepala='topi_lebar', kain='ece0c4', pita_topi='2f6b57', baju=PUTIH, celana='4a3a30', rompi_kain='2f6b57', kumis='hitam', lebar=1.12, perut=1.5, tinggi=1.0, muka=1.06, sepatu='kulit', rantai=True),
    'riski': O(kulit='matang', kepala='topi_lebar', kain='7b5b36', pita_topi='2b2019', baju='c5b078', celana='4b5439', janggut='hitam', lebar=.99, bahu=1.06, tinggi=1.04, sepatu='bot_coklat', lengan='gulung', saku=True),
    'geral': O(kulit='gelap', kepala='cepak', baju='c23a33', celana='23272f', lengan='buntung', lebar=1.02, bahu=1.22, tinggi=1.08, sepatu='kets'),
    # tokoh perluasan kehidupan: maling sawit yang jenaka, bos minyak, dan pengusaha kaya. Semuanya rekaan
    'haqi': O(kulit='gelap', rambut='coklat', kepala='topi_mundur', kain='b8862f', baju='4b5a3a', celana='39322b', janggut='hitam', lengan='gulung', lebar=.92, bahu=.98, tinggi=.99, sepatu='sandal', tas='7a6a48', noda=True),
    'bayu': O(kulit='sawo', kepala='belah', baju='23485a', celana='23303c', jas=True, dalam='f1ece2', dasi='d2902c', kumis='hitam', lebar=1.10, perut=1.3, bahu=1.10, tinggi=1.04, muka=1.05, sepatu='kulit', kartu='d2902c'),
    'iky': O(kulit='langsat', rambut='coklat', kepala='jambul', baju='e9dfc6', celana='d6c8a8', jas=True, dalam='1f2b3c', kaca='hitam', rantai=True, lebar=.97, bahu=1.06, tinggi=1.05, sepatu='kulit', saku=True),
    # aparat dan kesehatan
    'polisi_a': O(kulit='matang', kepala='topi_dinas', kain='4d3a2a', baju='93754e', celana='4b392a', tanda='e8c65a', pangkat='c9b26a', lebar=.98, bahu=1.04, tinggi=1.02, sepatu='kulit'),
    'polisi_b': O(kulit='langsat', kepala='kerudung', kain='5b4531', baju='93754e', celana='4b392a', tanda='e8c65a', lebar=.92, bahu=.92, tinggi=.98, sepatu='kulit', lentik=True),
    'damkar_a': O(kulit='sawo', kepala='helm_damkar', kain='d9b126', baju='d8a02c', celana='c18a24', pita='eef0dc', lebar=1.08, bahu=1.08, tinggi=1.03, sepatu='bot'),
    'damkar_b': O(kulit='gelap', kepala='helm_damkar', kain='c23a2e', jambul_helm='f0d060', baju='3a4a66', celana='33415a', pita='eef0dc', lebar=1.04, bahu=1.06, tinggi=1.0, sepatu='bot', kumis='hitam'),
    'satpam': O(kulit='gelap', kepala='topi_dinas', kain='27314c', baju='dde1e2', celana='27314c', tanda='d8b84a', pangkat='27314c', kumis='hitam', lebar=1.06, perut=1.0, tinggi=1.0, sepatu='kulit', lengan='pendek'),
    'perawat_a': O(kulit='langsat', kepala='kerudung', kain='f0f2ee', baju='8fc9c4', celana='7fb8b4', lebar=.92, bahu=.88, tinggi=.95, sepatu='kets', lentik=True, kartu='4a8fd0'),
    'perawat_b': O(kulit='sawo', kepala='cepak', baju='6fa9c4', celana='5f97b2', lebar=.96, tinggi=1.0, sepatu='kets', lengan='pendek', kartu='d0504a'),
    # sekolah
    'guru_a': O(kulit='sawo', kepala='belah', baju='c4ab7c', celana='a58c5c', kaca=True, tanda='e3cf83', lebar=.96, tinggi=1.0, sepatu='kulit', saku=True),
    'guru_b': O(kulit='langsat', kepala='kerudung', kain='a5764a', baju='c9b184', rok='a08656', lebar=.96, bahu=.88, tinggi=.95, sepatu='kulit', lentik=True),
    'kepsek': O(kulit='matang', kepala='peci', rambut='abu', baju='a4533b', celana='2c3140', batik=True, kumis='abu', kaca=True, lebar=1.06, perut=1.0, tinggi=.99, sepatu='kulit'),
    'murid_sd_l': O(kulit='sawo', kepala='topi', kain='b8322e', baju=PUTIH, celana='b3322f', dasi='c23a35', ransel='3f6fa0', tinggi=.70, lengan='pendek', pendek=True, sepatu='kets', **ANAK),
    'murid_sd_p': O(kulit='langsat', kepala='kerudung', kain='f1efe6', baju=PUTIH, rok='b3322f', ransel='d4708f', tinggi=.69, sepatu='kets', lentik=True, lebar=.80, bahu=.78, muka=1.10),
    'murid_sd_q': O(kulit='gelap', kepala='kepang', baju=PUTIH, rok='b3322f', dasi='c23a35', tinggi=.67, lengan='pendek', sepatu='kets', lentik=True, lebar=.78, bahu=.76, muka=1.12),
    'murid_smp_l': O(kulit='matang', kepala='cepak', baju=PUTIH, celana='2b3a66', dasi='2b3a66', ransel='33363f', tinggi=.85, lebar=.86, bahu=.88, muka=1.05, lengan='pendek', sepatu='kets'),
    'murid_smp_p': O(kulit='sawo', kepala='kerudung', kain='f1efe6', baju=PUTIH, rok='2b3a66', ransel='7a5aa8', tinggi=.84, lebar=.86, bahu=.84, muka=1.04, sepatu='kets', lentik=True),
    'murid_sma_l': O(kulit='sawo', kepala='jambul', baju=PUTIH, celana='757b86', dasi='757b86', tinggi=.97, lebar=.90, bahu=.96, lengan='pendek', sepatu='kets', tas='2f3440'),
    'murid_sma_p': O(kulit='langsat', kepala='kuncir', baju=PUTIH, rok='757b86', dasi='757b86', tinggi=.92, lebar=.88, bahu=.84, lengan='pendek', sepatu='kets', lentik=True, tas='a8574a'),
    # dapur, koperasi, angkutan, dagang
    'koki_a': O(kulit='langsat', kepala='topi_koki', baju=PUTIH, celana='39404c', celemek='d2513e', lebar=1.02, perut=.6, bahu=.90, tinggi=.95, sepatu='kets', lentik=True),
    'koki_b': O(kulit='sawo', kepala='topi_koki', baju=PUTIH, celana='39404c', celemek='3f7f63', kumis='hitam', lebar=1.10, perut=1.4, tinggi=1.0, sepatu='kets', lengan='gulung'),
    'kopdes_a': O(kulit='sawo', kepala='peci', muda=True, baju='bf3a30', celana='2d3340', dalam=PUTIH, tanda='f3efe2', lebar=1.0, tinggi=1.0, sepatu='kulit'),
    'kopdes_b': O(kulit='langsat', kepala='kerudung', kain='f1efe6', baju='bf3a30', rok='8a2b27', lebar=.94, bahu=.88, tinggi=.95, sepatu='kulit', lentik=True, kartu='bf3a30'),
    'sopir_a': O(kulit='gelap', kepala='topi', kain='5a6472', baju='6286a6', celana='2f3542', handuk='e6dfc8', lebar=1.06, perut=1.0, tinggi=.98, lengan='pendek', sepatu='sandal'),
    'sopir_b': O(kulit='sawo', kepala='kerudung', kain='2f5f8a', baju='4f9a6a', celana='38404e', lebar=.95, bahu=.90, tinggi=.95, sepatu='kets', lentik=True),
    'pedagang_a': O(kulit='matang', kepala='kain_topi', kain='c9663a', baju='7fa05a', rok='5c4838', celemek='e6e2cf', lebar=1.02, perut=.6, bahu=.88, tinggi=.92, sepatu='sandal', lentik=True),
    'pedagang_b': O(kulit='gelap', kepala='topi', kain='c9a33c', baju='4f8f6c', celana='3c4250', handuk='e8e1cb', lebar=.96, tinggi=.98, lengan='pendek', sepatu='sandal', kumis='hitam'),
    # pekerja
    'penambang': O(kulit='gelap', kepala='helm', kain='e6b538', baju='4c6888', celana='3b4d66', rompi='de6d2b', lebar=1.06, bahu=1.08, tinggi=1.02, sepatu='bot'),
    'pabrik': O(kulit='matang', kepala='helm', kain='e9ebe4', baju='5b7a58', celana='4a6448', pita='e9ecc8', lebar=1.02, tinggi=1.0, sepatu='bot_coklat'),
    'nelayan': O(kulit='gelap', kepala='ikat', kain='c24a35', baju='ded6bd', celana='3f5a70', pendek=True, lebar=.98, bahu=1.08, tinggi=.99, lengan='pendek', sepatu='sandal', noda=True),
    'tukang': O(kulit='sawo', kepala='helm', kain='d9812f', baju='a99a76', celana='4c4a46', handuk='c9563f', lebar=1.02, bahu=1.06, tinggi=1.0, lengan='gulung', sepatu='bot_coklat', noda=True),
    'kebersihan': O(kulit='matang', kepala='topi', kain='3f7f4a', baju='4f8f4c', celana='3d4a3a', rompi='de7a2b', lebar=.98, bahu=.94, tinggi=.95, sepatu='bot', lentik=True),
    'jurnalis': O(kulit='langsat', rambut='coklat', kepala='kuncir', baju='3f5878', celana='3a3630', rompi_kain='b59d66', tas='4a3a2a', kartu='3f8fc0', lebar=.90, bahu=.88, tinggi=.97, sepatu='kets', lentik=True),
    'kantor_a': O(kulit='langsat', kepala='belah', baju='e6eaee', celana='2c3444', dasi='35568c', lebar=.95, tinggi=1.01, sepatu='kulit', kartu='35568c'),
    'kantor_b': O(kulit='sawo', kepala='kuncir', baju='32405f', rok='262c3c', jas=True, dalam='f1ece4', lebar=.90, bahu=.88, tinggi=.96, sepatu='kulit', lentik=True, kartu='c9a640'),
    # warga
    'ibu_a': O(kulit='matang', kepala='sanggul', baju='c9574a', rok='c9574a', batik=True, batik_rok=True, lebar=1.06, perut=.9, bahu=.88, tinggi=.92, lengan='pendek', sepatu='sandal', lentik=True),
    'ibu_b': O(kulit='langsat', kepala='kerudung', kain='3f8f86', baju='a9d0b8', rok='2f5f66', lebar=.98, bahu=.88, tinggi=.94, sepatu='sandal', lentik=True),
    'ibu_c': O(kulit='sawo', kepala='kerudung', kain='6a4a86', baju='d99a5a', rok='5a3a60', lebar=1.14, perut=1.4, bahu=.92, tinggi=.91, muka=1.08, sepatu='sandal', lentik=True),
    'bapak_a': O(kulit='gelap', kepala='cepak', baju='e2dcc6', rok='6a3a3a', sarung=True, lebar=1.10, perut=1.6, tinggi=.98, lengan='pendek', sepatu='sandal', kumis='hitam'),
    'bapak_b': O(kulit='sawo', kepala='topi', kain='7a4a30', baju='5f7f9a', celana='4a4438', lebar=1.0, tinggi=.99, lengan='gulung', sepatu='sandal', saku=True),
    'nenek': O(kulit='matang', rambut='uban', kepala='sanggul', baju='7a94a8', rok='6a4a38', batik_rok=True, lebar=.94, bahu=.82, tinggi=.84, bungkuk=.22, sepatu='sandal', lentik=True),
    'kakek': O(kulit='gelap', rambut='uban', kepala='peci', baju='efe9d6', rok='3f5a4a', sarung=True, janggut='uban', lebar=.90, bahu=.90, tinggi=.90, bungkuk=.18, sepatu='sandal'),
    'remaja_a': O(kulit='sawo', rambut='coklat', kepala='jambul', baju='4a5f8f', celana='3a3f4c', lebar=.88, bahu=.94, tinggi=.95, sepatu='kets', tas='c98a3a'),
    'remaja_b': O(kulit='langsat', kepala='kerudung', kain='d0a040', baju='8a5f7a', celana='4a5a78', lebar=.88, bahu=.86, tinggi=.92, sepatu='kets', lentik=True),
    # tamu negara dan rombongan: sosok umum yang sopan, bukan tiruan wajah siapa pun
    'presiden': O(kulit='langsat', rambut='abu', kepala='peci', baju='d8c79e', celana='cab88e', lebar=1.10, perut=.9, bahu=1.06, tinggi=1.0, muka=1.06, sepatu='kulit', saku=True, tanda='c23a30'),
    'pejabat': O(kulit='sawo', rambut='abu', kepala='belah', baju='5a4a7a', batik=True, celana='262b38', kaca=True, lebar=1.04, perut=.8, tinggi=1.0, sepatu='kulit', kartu='c23a30'),
    'pengawal': O(kulit='matang', kepala='cepak', baju='262a34', celana='20242d', jas=True, dalam='eeece4', dasi='8a2b2b', kaca='hitam', lebar=1.06, bahu=1.14, tinggi=1.09, sepatu='kulit'),
})
BARU = set(ORANG) - LAMA
for _k in ORANG.values():
    if 'rompi_kain' in _k: _k['rompi'] = _k.pop('rompi_kain'); _k['polos'] = True
