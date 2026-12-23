"""Benda untuk kejadian dan acara besar: motor terjatuh, ember air, ring tinju, dan tenda tamu."""
from perabot_acara import *
from kendaraan import motor_b, MIRING_K
from pahat import Bentuk, rupa as _rupa

TALI = {'m': polos('c5342e'), 'p': polos('f2ead6'), 'b': polos('3568a8')}


def motor_rebah(yaw=1.05):
    """Motor yang sama dengan di jalan, direbahkan ke samping lalu diangkat sampai menyentuh tanah."""
    g = Bentuk(); motor_b(g, 0); a = math.radians(74); c, s = math.cos(a), math.sin(a); R_ = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], float)
    T = [t.copy().reshape(-1, 8) for t in g.t]
    for q in T: q[:, :3] = q[:, :3] @ R_.T; q[:, 3:6] = q[:, 3:6] @ R_.T
    dasar = min(q[:, 2].min() for q in T); tengah = np.concatenate([q[:, 0] for q in T]).mean()
    for q in T: q[:, 2] -= dasar; q[:, 0] -= tengah
    g.t = [q.reshape(-1, 24) for q in T]
    return _rupa(g, 80, 70, 40, 44, yaw, pitch=MIRING_K).cv


def ember():
    g = Bgn()
    for x, y, w in ((-10, 0, '3f7fae'), (0, 3, 'c5342e'), (10, -1, '3f7fae')):
        g.bagian(); g.putar([(0, 3.4), (4, 4.0), (8.6, 4.8)], (x, y, 0), (0, 0, 1), polos(w), 14); g.bagian(); g.elips((x, y, 8.4), (4.2, 4.2, .8), polos('8fc6d6')); g.bagian(); g.kapsul((x - 4.4, y, 8.6), (x, y - 2.4, 5.2), .5, .5, KROM, 5); g.kapsul((x, y - 2.4, 5.2), (x + 4.4, y, 8.6), .5, .5, KROM, 5)
    return R(g, 60, 50, 30, 34)


def ring_tinju():
    g = Bgn(); g.k(-46, 46, -30, 30, 0, 9, polos('2c3f63')); g.k(-44, 44, -28, 28, 9, 10, polos('d9d3bf')); g.k(-46, 46, -30.6, -30, 2, 7, polos('c5342e'))
    for x, y, w in ((-43, -27, 'm'), (43, -27, 'b'), (-43, 27, 'b'), (43, 27, 'm')): g.bagian(); g.k(x - 1.6, x + 1.6, y - 1.6, y + 1.6, 9, 30, TALI[w])
    for z, w in ((16, 'm'), (21, 'p'), (26, 'b')):
        for y in (-27, 27): g.bagian(); g.kapsul((-43, y, z), (43, y, z), .55, .55, TALI[w], 5)
        for x in (-43, 43): g.bagian(); g.kapsul((x, -27, z), (x, 27, z), .55, .55, TALI[w], 5)
    return R(g, 130, 110, 65, 74)


def tenda_acara():
    g = Bgn()
    for x in (-52, 52):
        for y in (-16, 16): g.bagian(); g.k(x - 1.3, x + 1.3, y - 1.3, y + 1.3, 0, 50, polos('d8dcd6'))
    n = 8
    for i in range(n):
        a, b = -54 + i * 108 / n, -54 + (i + 1) * 108 / n; w = polos(('c5342e', 'f2ead6')[i % 2]); g.bagian()
        g.segi([(a, -18, 50), (b, -18, 50), (b, 0, 62), (a, 0, 62)], w, n=(0, -.55, .83)); g.segi([(a, 0, 62), (b, 0, 62), (b, 18, 50), (a, 18, 50)], w, n=(0, .55, .83)); g.k(a, b, -18.6, -18, 44, 50, w)
    return R(g, 150, 130, 75, 92)


def perabot_gawat():
    o = {}

    def A(n, c, a=None): o[n] = (c, a or (c.im.width // 2, c.im.height * 2 // 3))
    A('motor_rebah', motor_rebah(), (40, 44)); A('ember', ember(), (30, 34)); A('ring_tinju', ring_tinju(), (65, 74)); A('tenda_acara', tenda_acara(), (75, 92))
    return o


if __name__ == '__main__':
    import sys
    from PIL import Image
    o = perabot_gawat(); x = 0; im = Image.new('RGBA', (440, 140), (122, 150, 86, 255))
    for n, (c, a) in o.items(): im.alpha_composite(c.im, (x, 0)); x += c.im.width
    im.resize((1320, 420), 0).save(sys.argv[1])
