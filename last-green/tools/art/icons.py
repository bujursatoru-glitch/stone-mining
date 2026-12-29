"""Ikon item 24x24 dan ikon antarmuka 16x16, dirender dari model kecil dengan bahan yang sama dengan dunia."""
from env_kit import *
from render import MATS

ICONS = {}
def ic(f): ICONS[f.__name__] = f; return f
def can(m, top, lab, x=0, y=0, z=0, r=6.4, h=13): m.add(cyl(), "metal", T(x, y, z) @ S(r, r, h), m.new_part()); m.add(cyl(), lab, T(x, y, z + 2) @ S(r + .3, r + .3, h - 4), m.new_part()); m.add(cyl(), top, T(x, y, z + h) @ S(r - 1.4, r - 1.4, .4), m.new_part())
def bottle(m, liq): m.add(lathe([(0, 0), (5.2, .3), (5.6, 2), (5.2, 6), (5.6, 8), (5.2, 13), (2.2, 16), (2.2, 18), (0, 18)], 16), liq, None, m.new_part()); m.add(cyl(), "blueC", T(0, 0, 17.4) @ S(2.8, 2.8, 2.6), m.new_part()); m.add(cyl(), "whiteC", T(0, 0, 7) @ S(5.8, 5.8, 3.6), m.new_part())

@ic
def sarden(m, r): can(m, "metal", "redC", r=7.4, h=11); B(m, "yellow", 0, 7.8, 4, 6, .6, 3)
@ic
def biskuit(m, r): m.add(box(), "food1", R("z", 12) @ S(14, 8, 15)); m.add(box(), "whiteC", R("z", 12) @ T(0, 4.2, 5) @ S(9, .6, 5))
@ic
def air_bersih(m, r): bottle(m, "water")
@ic
def air_kotor(m, r): mat("waterD", ["#2e3323", "#4a4f2e", "#6e6f3c", "#94904e", "#c0b873"]); bottle(m, "waterD")
@ic
def sup_hangat(m, r): m.add(lathe([(4, 0), (8.6, 7), (8.2, 7.6), (0, 7)], 18), "blueC"); m.add(cyl(), "food1", T(0, 0, 6.6) @ S(7.4, 7.4, .5), m.new_part()); bl(m, "plant", -2, 1, 7.4, 2, 1.6, .9); bl(m, "whiteC", 3, -1, 7.4, 2, 1.6, .9); [tb(m, "whiteC", [(x, 0, 10), (x + 1.6, 0, 13), (x, 0, 16)], [.9, .8, .4], 5) for x in (-3, 3)]
@ic
def teh_herbal(m, r): m.add(cyl(), "rooft", S(6, 6, 10)); m.add(cyl(), "food3", T(0, 0, 9.8) @ S(4.8, 4.8, .4), m.new_part()); tb(m, "rooft", [(6, 0, 8), (9.4, 0, 6.6), (6, 0, 3)], 1.2, 6); m.add(ball(), "plant", T(-1, 1, 11) @ R("y", 24) @ S(3, 1.8, 1))
@ic
def perban(m, r): m.add(cyl(), "cloth1", T(0, 5, 7) @ R("x", 90) @ S(7, 7, 10)); m.add(cyl(), "cardb", T(0, 5.4, 7) @ R("x", 90) @ S(2.6, 2.6, 1), m.new_part()); B(m, "cloth1", 6, 2, 0, 8, 8, 1.6)
@ic
def obat(m, r): B(m, "whiteC", 0, 0, 0, 18, 9, 13); B(m, "redC", 0, 4.6, 4.6, 8, .7, 3); B(m, "redC", 0, 4.7, 2.2, 3, .7, 8); tb(m, "frame", [(-4, 0, 13), (-3, 0, 16), (3, 0, 16), (4, 0, 13)], 1.0, 6)
@ic
def penenang(m, r): X = R("y", 40); m.add(cyl(), "glass", X @ T(0, 0, -6) @ S(3.4, 3.4, 13)); m.add(cyl(), "blueC", X @ T(0, 0, -5) @ S(3.0, 3.0, 8), m.new_part()); m.add(cyl(), "metal", X @ T(0, 0, 7) @ S(2.0, 2.0, 2.4), m.new_part()); tb(m, "metal", [(0, 0, 9), (0, 0, 15)], .5, 6, M=X); tb(m, "whiteC", [(0, 0, -11), (0, 0, -6)], 1.2, 7, M=X); tb(m, "whiteC", [(-3.4, 0, -11.4), (3.4, 0, -11.4)], 1.1, 7, M=X)
@ic
def peti_medis(m, r): B(m, "whiteC", 0, 0, 0, 20, 11, 14); B(m, "redC", 0, 5.6, 3, 10, .7, 3.2); B(m, "redC", 0, 5.7, 0, 3.2, .7, 9.6); tb(m, "steelD", [(-5, 0, 14), (-4, 0, 18), (4, 0, 18), (5, 0, 14)], 1.2, 6); B(m, "screenC", 7, 5.6, 9, 3.4, .7, 2.4)
@ic
def berkas_sam(m, r): X = R("z", 8) @ R("x", 38); m.add(box(), "cardb", X @ S(16, 1.4, 18)); m.add(box(), "cloth1", X @ T(0, .9, 1.4) @ S(13, .6, 14), m.new_part()); m.add(box(), "redC", X @ T(-3, 1.4, 11) @ S(5, .5, 2.6), m.new_part()); m.add(box(), "black", X @ T(3, 1.4, 4) @ S(5, .5, 5), m.new_part())
@ic
def kain(m, r): B(m, "cloth3", 0, 0, 0, 17, 12, 4); B(m, "cloth2", 1, 0, 4, 15, 11, 4); B(m, "cloth1", -1, 0, 8, 13, 10, 3)
@ic
def besi(m, r): m.add(box(), "metal", T(-2, 0, 0) @ R("z", 24) @ S(15, 8, 3)); m.add(box(), "rusty", T(2, 1, 3) @ R("z", -32) @ R("y", 8) @ S(13, 6, 3)); m.add(cyl(), "steelD", T(4, 4, 0) @ S(3.4, 3.4, 4), m.new_part()); m.add(cyl(), "void", T(4, 4, 4) @ S(1.4, 1.4, .3), m.new_part())
@ic
def kabel(m, r): [m.add(tube([(np.cos(t) * q, np.sin(t) * q * .9, z + 1.4) for t in np.linspace(0, 6.28, 17)], [1.5] * 17, 7, cap=False), c, None, m.new_part()) for q, z, c in ((7, 0, "redC"), (7.2, 2.6, "blueC"), (6.8, 5.2, "redC"))]; tb(m, "redC", [(6, 3, 4), (10, 5, 3), (9, 6, 9)], 1.3, 6); bl(m, "gog", 9, 6, 10, 1.4)
@ic
def plastik(m, r): m.add(lathe([(0, 0), (6, .4), (7, 9), (7.4, 12), (0, 12)], 16), "blueC", T(-2, 0)); m.add(cyl(), "water", T(-2, 0, 12) @ S(6, 6, .3), m.new_part()); B(m, "whiteC", 5, 3, 0, 8, 6, 5)
@ic
def kayu(m, r): [m.add(cyl(), "wood", T(x, 7, z) @ R("x", 90) @ S(3.6, 3.6, 14), m.new_part()) for x, z in ((-4, 3.6), (4, 3.6), (0, 9.6))]; [m.add(cyl(), "woodL", T(x, 7.4, z) @ R("x", 90) @ S(2.4, 2.4, 1), m.new_part()) for x, z in ((-4, 3.6), (4, 3.6), (0, 9.6))]
@ic
def baterai(m, r): m.add(cyl(), "black", S(5.2, 5.2, 12)); m.add(cyl(), "gog", T(0, 0, 11) @ S(5.3, 5.3, 4), m.new_part()); m.add(cyl(), "metal", T(0, 0, 15) @ S(2, 2, 2), m.new_part()); B(m, "whiteC", 0, 5, 5.6, 4, .6, 1.2); B(m, "whiteC", 0, 5.1, 4.2, 1.2, .6, 4)
@ic
def daun_obat(m, r): [m.add(ball(), "plant", T(x, y, z) @ R("y", a) @ S(5, 3, 1.8), m.new_part()) for x, y, z, a in ((-4, 1, 8, 30), (4, 1, 9, -30), (0, 0, 14, 0), (-3, 2, 4, 20), (3, 2, 4, -20))]; tb(m, "plant", [(0, 0, 0), (0, 0, 14)], .8)
@ic
def obeng(m, r): tb(m, "redC", [(-7, 4, 2), (0, 0, 5)], [3, 2.6], 10); tb(m, "metal", [(0, 0, 5), (9, -5, 9)], 1.1, 7); bl(m, "metal", 9.4, -5.2, 9.2, 1.6, 1, 1)
@ic
def kartu_akses(m, r): m.add(box(), "ceram", R("z", 10) @ R("x", 38) @ S(17, 1.6, 12)); m.add(box(), "screenC", R("z", 10) @ R("x", 38) @ T(-4, 1.2, 5.4) @ S(5, .6, 4)); m.add(box(), "joint", R("z", 10) @ R("x", 38) @ T(0, 1.2, 1.4) @ S(15, .6, 2))
@ic
def inti_daya(m, r): m.add(cyl(), "joint", S(7, 7, 3)); m.add(cyl(), "core", T(0, 0, 3) @ S(5, 5, 10), m.new_part()); m.add(cyl(), "joint", T(0, 0, 13) @ S(7, 7, 3), m.new_part()); [tb(m, "metal", [(x, 3, 2), (x, 3, 14)], .9, 6) for x in (-5.6, 5.6)]
@ic
def sekring(m, r): m.add(cyl(), "metal", T(-8, 0, 5) @ R("y", 90) @ S(4, 4, 4)); m.add(cyl(), "glass", T(-4, 0, 5) @ R("y", 90) @ S(3.6, 3.6, 8), m.new_part()); m.add(cyl(), "metal", T(4, 0, 5) @ R("y", 90) @ S(4, 4, 4), m.new_part())
@ic
def tongkat_mekanik(m, r): X = R("z", 0) @ R("y", 45); tb(m, "steelD", [(0, 0, -11), (0, 0, 8)], 1.5, 8, M=X); tb(m, "scarf", [(0, 0, -4), (0, 0, 1)], 1.9, 8, M=X); tb(m, "metal", [(0, 0, 6), (0, 0, 8), (0, 0, 13), (0, 0, 14.6)], [1.6, 3, 3, 1.6], 10, M=X); tb(m, "glow", [(0, 0, 9), (0, 0, 11.6)], 3.3, 10, M=X)
@ic
def tongkat_kejut(m, r): X = R("y", 45); tb(m, "steelD", [(0, 0, -11), (0, 0, 8)], 1.5, 8, M=X); tb(m, "gog", [(0, 0, -4), (0, 0, 1)], 1.9, 8, M=X); tb(m, "metal", [(0, 0, 6), (0, 0, 8), (0, 0, 12)], [1.6, 3, 2.4], 10, M=X); [tb(m, "glowO", [(s * 2, 0, 11), (s * 3.6, 0, 14), (s * 1.6, 0, 18)], [1.2, 1.2, .5], 7, M=X) for s in (-1, 1)]; tb(m, "glowO", [(0, 0, 8), (0, 0, 10)], 3.3, 10, M=X)
@ic
def emp(m, r): m.add(ball(), "steelD", T(0, 0, 7) @ S(7, 7, 7)); m.add(lathe([(7.2, -1.6), (7.7, 0), (7.2, 1.6)], 18), "glow", T(0, 0, 7), m.new_part()); m.add(cyl(), "metal", T(0, 0, 13.4) @ S(2.6, 2.6, 3), m.new_part()); m.add(tube([(np.cos(t) * 2.6 + 3, 0, np.sin(t) * 2.6 + 16) for t in np.linspace(0, 6.28, 11)], [.6] * 11, 5), "gog", None, m.new_part())
@ic
def umpan_suara(m, r): B(m, "orange", 0, 0, 0, 17, 8, 12); [m.add(cyl(), "black", T(x, 4, 6) @ R("x", -90) @ S(3.4, 3.4, .8), m.new_part()) for x in (-4.2, 4.2)]; [bl(m, "metal", x, 5, 6, 1.2) for x in (-4.2, 4.2)]; tb(m, "metal", [(6, 0, 12), (9, 0, 20)], .7, 5)
@ic
def tas_besar(m, r): m.add(ball(), "pack", T(0, 0, 8) @ S(8.4, 6, 8.6)); m.add(ball(), "pack", T(0, 5, 5) @ S(6, 3, 4.4), m.new_part()); tb(m, "scarf", [(-8, 0, 16), (8, 0, 16)], 2.6, 10); bl(m, "gog", 0, 8, 7, 1.2)
@ic
def grip(m, r): X = R("y", 50); tb(m, "scarf", [(0, 0, -9), (0, 0, 8)], 3.6, 12, M=X); [tb(m, "leather", [(0, 0, z), (0, 0, z + 1.4)], 4.2, 12, M=X) for z in (-8, -3, 2, 7)]
@ic
def rompi(m, r): m.add(lathe([(7, 0), (8.4, 8), (7, 14), (4, 15)], 16, .7), "olive"); [B(m, "olive", x, 6, z, 5, 2, 4) for x in (-4, 4) for z in (2, 8)]; B(m, "void", 0, 4.4, 13, 5, 3, 4); B(m, "leather", 0, 6.2, 0, 14, 1, 2)
@ic
def foto_ayah(m, r): m.add(box(), "cardb", R("z", 7) @ R("x", 38) @ S(15, 1, 18)); m.add(box(), "food3", R("z", 7) @ R("x", 38) @ T(0, .9, 5) @ S(11, .5, 11)); m.add(ball(), "skin", R("z", 7) @ R("x", 38) @ T(0, 1.4, 10) @ S(2.6, .6, 2.6)); m.add(box(), "metal", R("z", 7) @ R("x", 38) @ R("y", 40) @ T(6, 1.8, 4) @ S(1.6, .6, 9))
@ic
def catatan(m, r): m.add(box(), "cloth1", R("z", 8) @ R("x", 38) @ S(14, 1, 17)); [m.add(box(), "cardb", R("z", 8) @ R("x", 38) @ T(0, .9, z) @ S(9, .5, 1)) for z in (4, 7, 10, 13)]
@ic
def foto(m, r): m.add(box(), "whiteC", R("z", -8) @ R("x", 38) @ S(16, 1, 16)); m.add(box(), "food2", R("z", -8) @ R("x", 38) @ T(0, .9, 5) @ S(12, .5, 9)); m.add(ball(), "skin", R("z", -8) @ R("x", 38) @ T(-2, 1.4, 8) @ S(2, .6, 2)); m.add(ball(), "skin", R("z", -8) @ R("x", 38) @ T(3, 1.4, 7.6) @ S(2, .6, 2))
@ic
def tunas(m, r): m.add(cyl(), "glass", S(5.6, 5.6, 8)); m.add(cyl(), "soil", T(0, 0, .4) @ S(5, 5, 4), m.new_part()); [m.add(ball(), "plant", T(x, 1, z) @ R("y", a) @ S(4.4, 2.6, 2), m.new_part()) for x, z, a in ((-4, 12, 26), (4, 13, -26), (0, 17, 0))]; tb(m, "plant", [(0, 0, 4), (0, 0, 16)], .8)
@ic
def benih(m, r): B(m, "cardb", 0, 0, 0, 13, 4, 16); B(m, "green", 0, 2.2, 5, 9, .6, 7); bl(m, "plant", 0, 3, 9, 2.6, .8, 2); B(m, "redC", 0, 0, 13.4, 13.4, 4.4, 3)
@ic
def lampu(m, r): m.add(cyl(), "frame", S(5, 5, 3)); m.add(cyl(), "winlit", T(0, 0, 3) @ S(4, 4, 7), m.new_part()); m.add(lathe([(5, 0), (2, 4)], 12), "frame", T(0, 0, 10), m.new_part()); m.add(tube([(np.cos(t) * 4, 0, np.sin(t) * 4 + 14) for t in np.linspace(0, 3.14, 9)], [.7] * 9, 5), "metal")


@ic
def parang_kebun(m, r): X = R("y", 45); tb(m, "wood", [(0, 0, -11), (0, 0, -3)], 2.2, 8, M=X); m.add(box(), "metal", X @ T(0, 0, -3) @ S(4.6, 1.2, 15)); m.add(box(), "metal", X @ T(1.4, 0, 9) @ R("y", 16) @ S(5.4, 1.2, 5)); m.add(box(), "leafB", X @ T(-1.6, .4, 0) @ S(1.4, 1.4, 11))
@ic
def suar(m, r): X = R("y", 34); m.add(cyl(), "redC", X @ T(0, 0, -8) @ S(3.4, 3.4, 14)); m.add(cyl(), "yellow", X @ T(0, 0, -2) @ S(3.7, 3.7, 3), m.new_part()); m.add(cyl(), "whiteC", X @ T(0, 0, 6) @ S(2.6, 2.6, 2), m.new_part()); m.add(lathe([(2.4, 0), (3.6, 3), (1.4, 7), (0, 9)], 10), "glowO", X @ T(0, 0, 8), m.new_part())
@ic
def masker(m, r): m.add(ball(), "teal", T(0, 0, 8) @ S(8.4, 6, 7)); [m.add(cyl(), "steelD", T(s * 7, 3, 4) @ R("x", -70) @ R("y", s * 24) @ S(4, 4, 5), m.new_part()) for s in (-1, 1)]; [m.add(cyl(), "food3", T(s * 8.6, 7.4, 5.6) @ R("x", -70) @ R("y", s * 24) @ S(3, 3, 1), m.new_part()) for s in (-1, 1)]; m.add(ball(), "carglass", T(0, 4, 11) @ S(6.4, 2.6, 3.2), m.new_part())
@ic
def penawar(m, r): m.add(cyl(), "glass", S(4.2, 4.2, 14)); m.add(cyl(), "glow", T(0, 0, .6) @ S(4.4, 4.4, 8), m.new_part()); m.add(cyl(), "metal", T(0, 0, 14) @ S(4.8, 4.8, 3), m.new_part()); m.add(ball(), "plant", T(0, 4.4, 4) @ S(2, .8, 2.6), m.new_part()); tb(m, "metal", [(0, 0, 17), (0, 0, 21)], .7, 6)
@ic
def spesimen(m, r): m.add(lathe([(6, 0), (6.6, 3), (6, 12), (0, 13)], 16), "glass"); [bl(m, "leafA", x, 2, z, 3.2, 2, 3.4, lo=True) for x, z in ((-2, 5), (2.4, 7))]; bl(m, "glowO", 0, 5.4, 6, 1.8); m.add(cyl(), "steelD", T(0, 0, 13) @ S(6, 6, 3), m.new_part())
@ic
def benih_verdant(m, r): m.add(ball(), "bark", T(0, 0, 7) @ S(6, 5, 8)); [tb(m, "glow", [(x, 4.2, 2), (x * 1.6, 4.8, 7), (x * .6, 3.6, 13)], .8, 6) for x in (-2.2, 0, 2.2)]; [m.add(ball(), "plant", T(x, 0, 16) @ R("y", a) @ S(4.4, 2.4, 1.8), m.new_part()) for x, a in ((-3.6, 26), (3.6, -26))]
@ic
def data_verdant(m, r): m.add(box(), "ceramB" if "ceramB" in MATS else "ceram", R("z", 10) @ R("x", 38) @ S(15, 2.4, 15)); m.add(box(), "screenC", R("z", 10) @ R("x", 38) @ T(0, 1.6, 7) @ S(10, .6, 5)); m.add(box(), "metal", R("z", 10) @ R("x", 38) @ T(0, 1.6, 1) @ S(8, .6, 3)); m.add(box(), "plant", R("z", 10) @ R("x", 38) @ T(0, 2, 8.4) @ S(3, .6, 2.6))
@ic
def kaset(m, r): m.add(box(), "black", R("z", 6) @ R("x", 38) @ S(19, 2.4, 13)); m.add(box(), "cloth1", R("z", 6) @ R("x", 38) @ T(0, 1.4, 4.4) @ S(15, .6, 6.4)); [m.add(cyl(), "void", R("z", 6) @ R("x", 38) @ T(x, 2, 7.4) @ R("x", -90) @ S(2, 2, .7), m.new_part()) for x in (-4, 4)]; m.add(box(), "redC", R("z", 6) @ R("x", 38) @ T(0, 1.9, 9.6) @ S(15, .5, 1.4))
@ic
def kunci_mal(m, r): m.add(tube([(np.cos(t) * 4 - 5, 0, np.sin(t) * 4 + 12) for t in np.linspace(0, 6.283, 13)], [1.3] * 13, 6), "gog"); tb(m, "gog", [(-2, 0, 9), (7, 0, 2)], 1.3, 7); tb(m, "gog", [(5, 0, 3.6), (7.4, 0, 6.4)], 1.1, 6); tb(m, "gog", [(2.4, 0, 5.6), (4.6, 0, 8.2)], 1.1, 6); B(m, "neonP" if "neonP" in MATS else "redC", -9, 1, 2, 7, 1.4, 6)
@ic
def pelat(m, r): m.add(box(), "ceram", R("y", 12) @ S(17, 5, 11)); m.add(box(), "steelD", T(1, 2, 6) @ R("y", -14) @ S(14, 4, 9)); [bl(m, "metal", x, 5, 9, 1.1) for x in (-4, 5)]


def make(n):
    m = Mesh(); ICONS[n](m, np.random.default_rng(3)); img, ax, ay = shot(m, seed=5, shadow=False, min_cov=7, inner=1.3, ambient=.36, pad=4); h, w = img.shape[:2]
    if max(h, w) > 24:  # perkecil modelnya, bukan gambarnya
        k = 23.0 / max(h, w); q = Mesh(); q.merge(m, S(k)); img, ax, ay = shot(q, seed=5, shadow=False, min_cov=7, inner=1.1, ambient=.36, pad=4); h, w = img.shape[:2]
    o = np.zeros((24, 24, 4), np.uint8); h, w = min(h, 24), min(w, 24); y, x = (24 - h) // 2, (24 - w) // 2; o[y:y + h, x:x + w] = img[:h, :w]; return o


if __name__ == "__main__":
    import sys
    contact([make(n) for n in ICONS], f"{sys.argv[1]}/icons.png", 5, 11, (52, 56, 72)); print(len(ICONS))
