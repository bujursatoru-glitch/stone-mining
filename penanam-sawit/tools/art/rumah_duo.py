"""Rumah Reza Auditore dan rumah Ladesh Gimank: dua rumah kayu kecil berdempetan, plus perabot halaman bersama mereka."""
from bangunan import *
import duo


def rumah_auditore():
    """Rumah Reza: rapi di depan, tiga gembok di pintu, dan jemuran kaus putih yang semuanya sama."""
    g = rumah_kayu('8fb4c4', seng('b0473a', .15), 92, 70, 10, 44, 24, jend=(26,), pintu=-20, tirai='c8372f', cp='3d5a6a', kolong=5)
    for z in (22, 27, 32): g.k(-13.2, -11.2, -1.8, -.6, z, z + 2, polos('e8c65a'))
    g.papan(-20, -4, 62, 34, 10, 'REZA', '2f4a5c', 'fbf3e0'); g.k(12, 40, -9, -2, 0, 7, polos('b8604a')); g.bagian()
    for x in (16, 23, 30, 37): g.elips((x, -5.5, 10), (4, 3.4, 4.4), DAUN())
    return g


def rumah_ladesh():
    """Rumah Ladesh: atap tambal sulam, parabola miring, dan galon di mana-mana."""
    g = rumah_kayu('d9a441', seng('8d9a96', .7), 92, 70, 10, 44, 24, jend=(-26,), pintu=20, tirai='6f9a4a', cp='6b3f2a', kolong=5)
    for x, y, c in ((-30, 4, 'c9473f'), (8, 18, '3f7f9c'), (34, 0, 'e0c060')): z = 54 + 24 * (1 - abs(y - 33) / 46); g.k(x - 8, x + 8, y - 5, y + 5, z - 1, z + 2.4, polos(c))
    g.papan(20, -4, 62, 42, 10, 'LADESH', '5a3a22', 'ffe08a'); g.parabola(-34, 30, 74); g.bagian(); duo.galon(g, np.array([40, -8, 7.2])); duo.galon(g, np.array([-40, -7, 7.2])); duo.galon(g, np.array([-29, -8, 7.2])); duo.galon(g, np.array([-34.5, -7, 22.0]))
    return g


BANGUNAN.update(rumah_auditore=rumah_auditore, rumah_ladesh=rumah_ladesh)


def perabot_duo():
    """nama -> (kanvas, jangkar): sofa abu tua, menara galon, papan nama, dan jemuran kaus putih."""
    q = duo.properti(); o = {'duo_sofa': q['sofa_abu'], 'duo_galon': q['galon/susun'], 'duo_papan': q['papan_duo'], 'duo_galon1': q['galon/tegak']}
    from pahat import rupa
    g = Bgn(); T_ = polos('6b5a48')
    for x in (-24, 24): g.bagian(); g.kapsul((x, 0, 0), (x, 0, 34), 1.1, .9, T_, 6)
    g.bagian(); g.kapsul((-24, 0, 33), (24, 0, 33), .4, .4, PUTIH, 4)
    for i in range(4):
        x = -17 + i * 11.4; g.bagian(); g.k(x - 3.4, x + 3.4, -.5, .5, 20, 32.6, polos('f2f1ec')); g.k(x - 5.2, x + 5.2, -.5, .5, 27.6, 32.6, polos('f2f1ec')); g.k(x - .5, x + .5, -.8, -.5, 24, 29.5, polos('c8372f' if i % 2 == 0 else '2a2a30'))
    o['duo_jemuran'] = (rupa(g, 70, 60, 35, 46).cv, (35, 46)); return o


if __name__ == '__main__':
    import sys
    from PIL import Image
    a = [bangunan(n)[0].im for n in ('rumah_auditore', 'rumah_ladesh')] + [c.im for c, _ in perabot_duo().values()]
    im = Image.new('RGBA', (sum(q.width for q in a), max(q.height for q in a)), (98, 140, 96, 255)); x = 0
    for q in a: im.alpha_composite(q, (x, im.height - q.height)); x += q.width
    im.resize((im.width * 3, im.height * 3), 0).convert('RGB').save(sys.argv[1])
