"""Perabot kafe, laundry, kamar mandi rumah, dan pernak-pernik kehidupan sehari-hari."""
from perabot_desa import *

KY = Bahan(ramp('4d3221 7a5236 a5754a c99a66 e6c08c'), lambda u, v, x, y, z: np.where(np.mod(x * .5 + y * .1, 5) < .5, -.8, .1)); HTM = polos('2f343b')


def meja_kafe(isi=1):
    g = Bgn(); g.bagian(); g.kapsul((0, 0, 1), (0, 0, 12), 1.0, 1.0, HTM, 6); g.elips((0, 0, .8), (5, 4.4, .9), HTM); g.bagian(); g.silinder((0, 0, 12), (0, 0, 13.6), 9.5, KY, 20)
    if isi:
        for x, y, c in ((-4, -2, 'f4f1ea'), (4.4, 1, 'd9718c')): g.bagian(); g.silinder((x, y, 13.6), (x, y, 16.6), 1.7, polos(c), 10); g.elips((x, y, 16.6), (1.3, 1.2, .5), polos('6f3b1c'))
        g.bagian(); g.silinder((1, -5, 13.6), (1, -5, 14.4), 3, PUTIH, 12); g.elips((1, -5, 15), (2, 1.6, 1), polos('d9a05a'))
    return R(g, 60, 60, 30, 44)


def kursi_kafe(balik=False):
    """Kursi rotan. balik: sandaran di sisi kamera (penghuninya menghadap ke atas)."""
    g = Bgn(); [g.k(x - .6, x + .6, y - .6, y + .6, 0, 8, HTM) for x in (-4.4, 4.4) for y in (-3, 4)]; g.k(-5.4, 5.4, -4, 5, 8, 9.6, KY); y = -4 if balik else 5
    g.bagian(); g.kapsul((-5, y, 9), (-4.6, y, 20), .8, .7, KY, 6); g.kapsul((5, y, 9), (4.6, y, 20), .8, .7, KY, 6); [g.kapsul((-4.8, y, z), (4.8, y, z), .7, .7, KY, 6) for z in (13, 16.6, 20)]
    return R(g, 40, 50, 20, 38)


def papan_a(baris, c='2f343b', kepala='ffd98a'):
    """Papan menu berdiri."""
    g = Bgn(); L = math.hypot(4, 22); g.bagian(); g.segi([(-8, -4, 0), (8, -4, 0), (8, 0, 22), (-8, 0, 22)], KY, n=(0, -.98, .18)); g.bagian(); g.segi([(-6.6, -4.2, 3), (6.6, -4.2, 3), (6.6, -.8, 20.4), (-6.6, -.8, 20.4)], polos(c), n=(0, -.98, .18)); g.bagian(); g.segi([(-8, 4, 0), (8, 4, 0), (8, 0, 22), (-8, 0, 22)], KAYU_P, n=(0, .98, .18))
    for i, (w, k) in enumerate(baris): z = 17.4 - i * 3.2; y = -4.2 + 3.4 * (z - 3) / 17.4 - .3; g.bagian(); g.k(-5.2, -5.2 + w, y - .2, y, z, z + 1.3, polos(k))
    return R(g, 50, 56, 25, 42)


def jemuran_warna():
    """Dua baris tali jemuran penuh pakaian bersih."""
    g = Bgn(); W_ = ('d9718c', 'f4f1ea', '5fa0c0', 'e8b53a', '7fb86a', 'f4f1ea', '8a6aa8', 'd9622a', '4f7fae', 'f0c8d0')
    for x in (-34, 0, 34): g.bagian(); g.kapsul((x, 0, 0), (x, 0, 33), 1.1, .9, HTM, 6); g.k(x - .8, x + .8, -7, 7, 31, 32.4, HTM)
    for y in (6, -6):
        for i in range(2): g.bagian(); g.kapsul((-34 + 34 * i, y, 32), (34 * i, y, 32), .4, .4, PUTIH, 4)
        for i in range(9):
            if (i + (y > 0)) % 9 == 4: continue
            x = -30 + i * 7.4; c = W_[(i + (3 if y > 0 else 0)) % 10]; t = (13, 17, 10, 15)[(i * 3 + (y > 0)) % 4]; b = polos(c); g.bagian(); g.k(x - 2.8, x + 2.8, y - .5, y + .5, 32 - t, 32, b)
            if t == 13: g.k(x - 4.4, x + 4.4, y - .5, y + .5, 27, 31.4, b)
    return R(g, 100, 80, 50, 62)


def keranjang_cucian():
    g = Bgn(); g.bagian(); g.putar([(0, 5.4), (8, 7), (8.6, 7.4)], (0, 0, 0), (0, 0, 1), polos('7fc0d0'), 14, .8); [(g.bagian(), g.elips((x, y, z), (3.4, 2.8, 2), polos(c))) for x, y, z, c in ((-2.4, -1, 9, 'd9718c'), (2.4, 0, 9.6, 'f4f1ea'), (0, 1.6, 11, 'e8b53a'))]; return R(g, 40, 40, 20, 30)


def bilik_mandi():
    """Bilik mandi anyaman setinggi dada dengan pancuran; kepala orang di dalamnya tetap terlihat."""
    g = Bgn(); A = Bahan(ramp('5a4524 86683a b28f56 d4b67c efd9a6'), lambda u, v, x, y, z: np.where((np.floor(x / 3).astype(int) + np.floor(z / 3).astype(int)) % 2 == 0, .5, -.5))
    g.k(-17, 17, -1, 0, 3, 27, A); [g.k(x - 1.4, x + 1.4, -2, .6, 0, 30, KAYU_P) for x in (-17, 0, 17)]; g.k(-18, 18, -2, 0, 27, 29, KAYU_P); g.k(8, 15, -2.4, -1, 14, 30, polos('d9718c'))
    return R(g, 60, 60, 30, 44)


def bilik_belakang():
    """Dinding belakang bilik, pancuran, dan bak air. Digambar di belakang orangnya."""
    g = Bgn(); A = Bahan(ramp('4a3a20 6e5530 977847 b99a64 d6bd8a'), lambda u, v, x, y, z: np.where((np.floor(x / 3).astype(int) + np.floor(z / 3).astype(int)) % 2 == 0, .5, -.5))
    g.k(-17, 17, 0, 1, 2, 46, A); [g.k(x - 1.4, x + 1.4, -.6, 1.4, 0, 52, KAYU_P) for x in (-17, 17)]; g.k(-19, 19, -13, 2, 50, 52, seng_('7d8f96')); g.k(-14, -4, -10, -1, 0, 14, polos('5a9ab0')); g.k(-13, -5, -9, -2, 13.6, 14.4, polos('bfe6ef')); g.k(-18, 18, -14, 1, 0, 1, SEMEN)
    return R(g, 60, 90, 30, 70)


def wastafel():
    g = Bgn(); g.k(-9, 9, 0, 6, 0, 15, polos('d5dcd8')); g.k(-10, 10, -2, 7, 15, 17.4, PUTIH); g.k(-7, 7, -.6, 4.6, 17, 17.8, polos('8fc6d8')); g.bagian(); g.kapsul((0, 5, 17), (0, 5, 23), .9, .9, KROM, 6); g.kapsul((0, 5, 23), (0, 1.4, 22.4), .8, .8, KROM, 6); g.k(-8, 8, 5.4, 6.4, 24, 38, polos('a9ccd6')); g.k(-9, 9, 5.6, 6.6, 23, 39, KY); g.k(5, 7.4, 0, 2, 17.4, 21, polos('e27a98')); return R(g, 50, 70, 25, 56)



def pohon_lampu():
    """Tiang bambu dengan untaian lampu untuk halaman kafe."""
    g = Bgn(); [(g.bagian(), g.kapsul((x, 0, 0), (x, 0, 46), 1.2, 1.0, KAYU_P, 6)) for x in (-44, 44)]
    pr = None
    for i in range(17):
        t = i / 16; q = np.array([-44 + 88 * t, 0, 45 - 15 * math.sin(math.pi * t)])
        if pr is not None: g.bagian(); g.kapsul(pr, q, .4, .4, HTM, 4)
        if i % 2 == 1: g.bagian(); g.elips(q - (0, 0, 2.4), (1.8, 1.8, 2.2), polos('ffe08a'))
        pr = q
    return R(g, 120, 90, 60, 74)


def seng_(c):
    from bangunan import seng
    return seng(c)


def perabot_hidup():
    o = {}
    def A(n, c, a=None): o[n] = (c, a or (c.im.width // 2, c.im.height * 2 // 3))
    A('meja_kafe', meja_kafe(), (30, 44)); A('meja_kafe_k', meja_kafe(0), (30, 44)); A('kursi_kafe', kursi_kafe(), (20, 38)); A('kursi_kafe_b', kursi_kafe(True), (20, 38))
    A('papan_kafe', papan_a(((7, 'ffd98a'), (9, 'f4f1ea'), (8, 'f4f1ea'), (10, 'f4a7b8'))), (25, 42)); A('papan_laundry', papan_a(((8, 'ffffff'), (6, 'ffe08a'), (9, 'ffffff'), (7, 'ffffff')), 'c25578'), (25, 42))
    A('jemuran_warna', jemuran_warna(), (50, 62)); A('keranjang_cucian', keranjang_cucian(), (20, 30)); A('bilik_mandi', bilik_mandi(), (30, 44)); A('bilik_belakang', bilik_belakang(), (30, 70)); A('wastafel', wastafel(), (25, 56)); A('lampu_untai', pohon_lampu(), (60, 74)); return o


# ------------------------------------------------------------------ aksesori pemain: satu gambar per arah, berpusat di kepala
def aksesori():
    """{nama/arah: Cv}. Digambar dengan kepala tegak; permainan menempelkannya di letak kepala tiap gambar."""
    import orang as o; out = {}
    def pasang(n, f, arah=('d', 'sd', 's', 'su', 'u')):
        for a in arah:
            g = Bentuk(); f(g, lambda x, y, z: np.array([x, y, z]) * 1.12); h = o.rupa(g, 48, 48, 24, 24, o.ARAH[a], pitch=o.MIRING); out[f'{n}/{a}'] = h.cv
    H_ = polos('171a22')
    def kacamata(g, at):
        for s in (-1, 1): g.bagian(); g.kotak(at(s * 2.3, -5.4, .2), (3.6, 1, 2.6), H_); g.kotak(at(s * 2.3 - .6, -6.0, .8), (1.0, .4, .8), polos('8fa6c0')); g.kapsul(at(s * 4.2, -5.0, .6), at(s * 5.4, .4, .6), .45, .45, H_, 4)
        g.kapsul(at(-1, -5.6, .6), at(1, -5.6, .6), .5, .5, H_, 4)
    def masker(g, at): g.bagian(); g.elips(at(0, -3.8, -3.2), np.array([4.0, 2.8, 2.6]) * 1.12, polos('dfeef0')); [g.kapsul(at(s * 3.6, -3.2, -2.4), at(s * 5.4, .2, .2), .4, .4, polos('dfeef0'), 4) for s in (-1, 1)]
    def headset(g, at):
        g.bagian(); pr = None
        for i in range(9): a = math.pi * i / 8; q = at(6.2 * math.cos(a), .6, 1.0 + 7.4 * math.sin(a)); pr is not None and g.kapsul(pr, q, .9, .9, H_, 6); pr = q
        for s in (-1, 1): g.bagian(); g.elips(at(s * 6.2, .4, -.2), (1.6, 2.6, 2.9), polos('d9506a'))
    def mahkota(g, at):
        g.bagian(); pr = None
        for i in range(15):
            a = math.tau * i / 14; q = at(6.2 * math.cos(a), .4 + 6.0 * math.sin(a), 3.6); pr is not None and g.kapsul(pr, q, .7, .7, polos('6b4a24'), 5); pr = q; g.elips(q + (0, 0, 1.2), (1.6, 1.4, 1.8), polos('5f9a45' if i % 2 else '86bd58'))
            if i % 5 == 2: g.elips(q + (0, -.6, 2.0), (1.2, 1.2, 1.2), polos('e8532f'))
    def syal(g, at): g.bagian(); g.putar([(-1.6, 4.6), (0, 5.6), (1.8, 4.8)], at(0, .6, -6.4), np.eye(3), Bahan(kain('c8372f'), lambda u, v, x, y, z: np.where(np.mod(np.floor(u * 14), 2) < 1, 1.6, 0)), 18); g.kapsul(at(2.4, -4.4, -6.6), at(3.0, -5.0, -12), 1.4, 1.3, polos('e9e2d2'), 6)
    def bunga(g, at): g.bagian(); c = at(5.0, -2.6, 3.0); [g.elips(c + (0, 1.5 * math.cos(a), 1.5 * math.sin(a)), (1, 1.2, 1.2), polos('f4f1ea')) for a in np.linspace(0, math.tau, 6)[:-1]]; g.elips(c + (.8, 0, 0), (.8, .8, .8), polos('f2c94c'))
    pasang('kacamata', kacamata, ('d', 'sd', 's')); pasang('masker', masker, ('d', 'sd', 's', 'su')); pasang('headset', headset); pasang('mahkota', mahkota); pasang('syal', syal); pasang('bunga', bunga); return out


if __name__ == '__main__':
    import sys
    from PIL import Image
    im = [c.im for c, _ in perabot_hidup().values()] + [c.im for c in aksesori().values()]; W = 700; o = Image.new('RGBA', (W, 460), (96, 128, 84, 255)); x = y = 4; t = 0
    for i in im:
        i = i.crop(i.getbbox())
        if x + i.width > W: x = 4; y += t + 6; t = 0
        o.alpha_composite(i, (x, y)); x += i.width + 8; t = max(t, i.height)
    o = o.crop((0, 0, W, y + t + 6)); o.resize((o.width * 2, o.height * 2), 0).convert('RGB').save(sys.argv[1])
