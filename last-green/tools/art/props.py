"""Properti jalanan dan interior. Tiap fungsi mengembalikan (mesh, opsi). foot = (lebar, kedalaman) tabrakan; None = bisa dilewati."""
from env_kit import *
import buildings

PROPS = {}
mat("winday", ["#5a86a8", "#86b4c4", "#bfdccf", "#f2f0cf"], emit=True, line="#2a3044")


def prop(foot=None, **o):
    def d(f): PROPS[f.__name__] = (f, dict(foot=foot, **o)); return f
    return d


def wheel(m, x, y, z, r=6, M=None):
    X = T(x, y, z) @ R("x", 90); X = X if M is None else M @ X; m.add(cyl(), "rubber", X @ T(0, 0, -1.8) @ S(r, r, 3.6), m.new_part()); m.add(cyl(), "metal", X @ T(0, 0, -2.2) @ S(r * .5, r * .5, 4.4), m.new_part())


def car(m, r, body, L=78, van=False, M=None, sign_=None):
    """Mobil menghadap kiri-kanan (sumbu x)."""
    H0 = 7; D = 34
    prof = [(-L / 2, 9), (-L / 2 + 2, 19), (-L * .22, 21), (-L * .10, 33), (L * .24, 34), (L * .38, 22), (L / 2 - 2, 20), (L / 2, 10)] if not van else [(-L / 2, 8), (-L / 2 + 1, 20), (-L / 2 + 13, 41), (L / 2 - 4, 42), (L / 2, 38), (L / 2, 9)]
    part = m.new_part(); X = np.eye(4) if M is None else M
    for y0, s in ((0, 1), (-D, -1)):
        pts = [(x, y0, z) for x, z in prof] + [(L / 2 - 2, y0, H0), (-L / 2 + 2, y0, H0)]; c = (0, y0, 16)
        for i in range(len(pts)): m.add(poly([c, pts[i], pts[(i + 1) % len(pts)]], (0, s, .12)), body, X, part)
    for (x0, z0), (x1, z1) in zip(prof[:-1], prof[1:]): m.add(poly([(x0, 0, z0), (x1, 0, z1), (x1, -D, z1), (x0, -D, z0)], (-(z1 - z0), 0, x1 - x0)), body, X, part)
    g = m.new_part()
    if not van:
        m.add(poly([(-L * .19, .5, 21.5), (-L * .085, .5, 31), (L * .05, .5, 31.5), (L * .05, .5, 21.5)], (0, 1, .15)), "carglass", X, g); m.add(poly([(L * .08, .5, 21.5), (L * .08, .5, 31.5), (L * .225, .5, 32), (L * .33, .5, 22)], (0, 1, .15)), "carglass", X, g)
        m.add(poly([(-L * .215, -2, 21.8), (-L * .105, -4, 33.0), (-L * .105, -D + 4, 33.0), (-L * .215, -D + 2, 21.8)], (-.7, 0, .7)), "carglass", X, m.new_part())
        m.add(poly([(L * .25, -4, 34.4), (L * .37, -2, 22.8), (L * .37, -D + 2, 22.8), (L * .25, -D + 4, 34.4)], (.7, 0, .7)), "carglass", X, m.new_part())
    else:
        for a, b in ((-L / 2 + 14, -L / 2 + 27), (-L / 2 + 31, -2), (2, L / 2 - 20), (L / 2 - 16, L / 2 - 4)): m.add(poly([(a, .5, 24), (a + 2, .5, 37), (b, .5, 37), (b, .5, 24)], (0, 1, .15)), "carglass", X, m.new_part())
        m.add(poly([(-L / 2 + 2.5, -2, 21), (-L / 2 + 13, -3, 40), (-L / 2 + 13, -D + 3, 40), (-L / 2 + 2.5, -D + 2, 21)], (-.75, 0, .6)), "carglass", X, m.new_part())
        B(m, body, 0, .4, 21.4, L - 4, .8, 1.2, M=X)
    B(m, "frame", 0, .2, 8, L - 4, 1.2, 2.2, M=X); B(m, "gog", -L / 2 + 2, 0, 15, 3, 1.4, 3, M=X); B(m, "red", L / 2 - 2, 0, 15, 3, 1.4, 4, M=X)
    for wx in (-L * .3, L * .3): m.add(cyl(), "void", X @ T(wx, -1.2, 6.5) @ R("x", 90) @ T(0, 0, -2) @ S(8, 8, 1.2), m.new_part()); wheel(m, wx, .4, 5.6, 5.8, X)
    B(m, "black", 0, -D / 2, 3, L - 8, D - 4, 6, M=X)


@prop((78, 26))
def sedan(m, r): car(m, r, "blue"); bush(m, r, 16, -14, 33, 6, "leafB", .5); bush(m, r, -30, -10, 19, 5, "leafB", .5)
@prop((78, 26))
def sedan_red(m, r): car(m, r, "red"); bush(m, r, -4, -20, 33, 8, "leafB", .5)
@prop((78, 26))
def sedan_wreck(m, r): car(m, r, "rusty"); bush(m, r, -31, -14, 17, 9, "leafB", .7); bush(m, r, 6, -16, 33, 8, "leafA", .6); bush(m, r, 34, -4, 0, 8, "leafA")
@prop((92, 28))
def angkot(m, r): car(m, r, "green", 92, True); B(m, "whiteC", -6, -17, 42, 30, 6, 9); bush(m, r, 26, -18, 41, 9, "leafB", .5)
angkot_t = ("05", -6, -13.8, 46.6, "#1f4a3a", dict(size=10))


@prop((92, 28))
def pickup(m, r):
    car(m, r, "yellow", 92, True); B(m, "void", 18, -17, 22, 50, 30, 22)
    B(m, "wood", 18, -17, 20, 50, 30, 5); bush(m, r, 14, -14, 24, 11, "leafB"); bush(m, r, 32, -20, 24, 9, "leafA")


@prop((26, 10))
def motor(m, r):
    wheel(m, -12, 0, 6, 6); wheel(m, 13, 0, 6, 6); tb(m, "red", [(-9, 0, 14), (0, 0, 13), (8, 0, 16), (17, 0, 17)], [2.4, 3, 3, 1.4]); tb(m, "black", [(0, 0, 17.5), (13, 0, 19)], [2.6, 2.2], flat=.6); tb(m, "metal", [(-12, 0, 6), (-8, 0, 22)], 1.1); tb(m, "black", [(-9, -5, 23), (-8, 5, 23)], .9); bl(m, "gog", -11, 0, 18, 2.2); tb(m, "metal", [(2, 2, 6), (16, 2.6, 7)], 1.3)


@prop((54, 26))
def gerobak(m, r):
    B(m, "wood", 0, -13, 8, 50, 24, 20); B(m, "greenC" if "greenC" in MATS else "green", 0, -.6, 11, 46, 1.4, 13); B(m, "carglass", -6, -13, 28, 34, 18, 13)
    for x in (-23, 23):
        for y in (-3, -23): tb(m, "wood", [(x, y, 28), (x, y, 54)], 1.1)
    m.add(poly([(-31, 6, 51), (31, 6, 51), (29, -14, 59), (-29, -14, 59)], (0, .3, 1)), "tarpR"); m.add(poly([(-29, -14, 59), (29, -14, 59), (31, -31, 51), (-31, -31, 51)], (0, -.3, 1)), "tarpR"); m.add(poly([(-31, 6, 51), (31, 6, 51), (31, 6, 46), (-31, 6, 46)], (0, 1, 0)), "tarpR"); wheel(m, 14, 1.4, 7, 7.4)


PROPS["gerobak"][1]["texts"] = [("BAKSO", 0, .6, 18, "#ffe9b0", dict(size=10, wear=.05, seed=1))]
PROPS["angkot"][1]["texts"] = [angkot_t]


@prop((12, 10), cov=5)
def tiang_listrik(m, r):
    tb(m, "conc", [(0, 0, 0), (0, 0, 128)], [3.2, 2.2], 10); B(m, "frame", 0, 0, 116, 44, 3, 3); B(m, "frame", 0, 0, 104, 34, 3, 3)
    for x in (-20, -10, 10, 20): bl(m, "whiteC", x, 0, 121, 1.6)
    m.add(cyl(), "zinc", T(9, 3, 82) @ S(6, 6, 15), m.new_part())
    for k in range(5): x0, x1 = r.uniform(-20, 20, 2); tb(m, "rubber", [(x0, 1, 116), ((x0 + x1) / 2, 4, 90 + r.uniform(-10, 8)), (x1 * .3, 3, 70 + r.uniform(-20, 14))], .55, 5)
    ivy(m, r, -4, 4, 0, 60, 2, 3.2)


@prop((8, 8), cov=6)
def lampu_jalan(m, r):
    tb(m, "frame", [(0, 0, 0), (0, 0, 84), (4, 0, 92), (20, 0, 95)], [2.4, 1.7, 1.5, 1.2]); B(m, "frame", 25, 0, 92.6, 16, 7, 3.4); B(m, "winlit", 25, 1, 91.4, 12, 6, 1.6); m.add(cyl(), "conc", S(4.4, 4.4, 5))


@prop((8, 8), cov=6)
def lampu_mati(m, r):
    tb(m, "frame", [(0, 0, 0), (0, 0, 70), (-6, 0, 84), (-20, 0, 82)], [2.4, 1.7, 1.5, 1.2]); m.add(box(), "frame", T(-25, 0, 78) @ R("y", 18) @ S(16, 7, 3.4)); m.add(cyl(), "conc", S(4.4, 4.4, 5)); ivy(m, r, -3, 3, 0, 62, 1.6, 3.4)


@prop((8, 8), cov=6)
def lampu_merah(m, r):
    tb(m, "frame", [(0, 0, 0), (0, 0, 78)], 2); B(m, "black", 0, 1, 58, 11, 8, 27)
    for z, c in ((78, "red"), (70, "yellow"), (62, "green")): m.add(ball(), c, T(0, 5.2, z) @ S(3, 1, 3), m.new_part())


@prop((16, 12))
def tong_sampah(m, r): m.add(lathe([(7, 0), (8.4, 20), (9, 21), (0, 21.4)], 16), "green", T(0, -8)); m.add(lathe([(9.4, 0), (8, 3), (3, 5), (0, 5.2)], 16), "frame", T(1, -8, 21) @ R("y", 10), m.new_part())


@prop((22, 12))
def kantong(m, r):
    for x, y, s in ((-7, -6, 8), (6, -8, 9), (1, 0, 7)): m.add(ball(8, 10), "black", T(x, y, s * .7) @ S(s, s * .9, s * .8), m.new_part()); tb(m, "black", [(x, y, s * 1.3), (x + 1, y, s * 1.3 + 4)], [2, .8])


@prop((26, 16))
def kardus(m, r): B(m, "cardb", -5, -9, 0, 18, 15, 14); m.add(box(), "cardb", T(9, -6, 0) @ R("z", 18) @ S(13, 12, 11)); m.add(box(), "cardb", T(-6, -9, 14) @ R("z", -12) @ S(13, 11, 9)); B(m, "whiteC", -5, -1.4, 6, 4, .6, 5)


@prop((46, 14))
def barrier(m, r):
    m.add(poly([(-23, 0, 0), (23, 0, 0), (23, -4, 8), (-23, -4, 8)], (0, 1, .4)), "conc"); B(m, "conc", 0, -7, 0, 46, 6, 24); B(m, "conc", 0, -7, 0, 46, 13, 5)
    for k in range(5): m.add(poly([(-22 + k * 9.4, -3.7, 13), (-17 + k * 9.4, -3.7, 13), (-14 + k * 9.4, -3.7, 21), (-19 + k * 9.4, -3.7, 21)], (0, 1, 0)), "hazard")


@prop((8, 6))
def kerucut(m, r): B(m, "orange", 0, -5, 0, 13, 12, 2); m.add(lathe([(4.6, 2), (1.2, 19), (0, 19.2)], 12), "orange", T(0, -5)); m.add(lathe([(3.4, 8), (2.4, 13)], 12), "whiteC", T(0, -5) @ S(1.08, 1.08, 1), m.new_part())


@prop((64, 6), cov=6)
def pagar(m, r):
    for x in np.arange(-31, 32, 6.2): tb(m, "frame", [(x, -3, 0), (x, -3, 30)], .85, 6); m.add(ball(6, 8), "frame", T(x, -3, 31) @ S(1.3, 1.3, 2.4))
    for z in (6, 25): B(m, "frame", 0, -3, z, 64, 1.6, 2)
    ivy(m, r, -32, 10, 0, 28, -1.6, .8)


@prop((64, 10))
def tembok(m, r): B(m, "wallB", 0, -5, 0, 64, 8, 36); B(m, "concL", 0, -5, 36, 66, 11, 4); B(m, "conc", 0, -5, 0, 64, 10, 6); ivy(m, r, -32, 32, 4, 38, .2, .8)
@prop((64, 10))
def tembok2(m, r):
    B(m, "wallB", -14, -5, 0, 36, 8, 36); B(m, "concL", -14, -5, 36, 37, 11, 4); B(m, "brick", 9, -5, 0, 12, 8, 24); B(m, "brick", 21, -5, 0, 14, 8, 12); B(m, "conc", 0, -5, 0, 64, 10, 6)
    for _ in range(8): m.add(box(), "brick", T(r.uniform(6, 34), r.uniform(-2, 7), 0) @ R("z", r.uniform(0, 90)) @ S(6, 4, 3.4))
    ivy(m, r, -32, 0, 4, 38, .2, 1)
@prop((10, 64), cov=7)
def tembok_v(m, r): B(m, "wallB", 0, -32, 0, 8, 64, 36); B(m, "concL", 0, -32, 36, 11, 66, 4); ivy(m, r, -4, 4, 2, 38, .2, 2)


@prop((44, 14))
def bangku(m, r):
    for x in (-17, 17): B(m, "conc", x, -7, 0, 5, 13, 10)
    for y in (-3, -7, -11): B(m, "woodL", 0, y, 10, 44, 3.4, 2.4)
    for z in (15, 20): B(m, "woodL", 0, -13.4, z, 44, 2, 3.8)
    for x in (-17, 17): B(m, "frame", x, -14.6, 9, 2.4, 2, 16)


@prop((34, 22), cov=6, shadow_max=60)
def beringin(m, r):
    """Pohon beringin tua: akar gantung dan tajuk lebar."""
    tb(m, "bark", [(0, -12, -2), (-2, -13, 26), (3, -14, 52), (2, -14, 74)], [16, 11, 10, 7], 14)
    for a in np.linspace(0, 6.28, 9)[:-1]: tb(m, "bark", [(np.cos(a) * 9, -12 + np.sin(a) * 7, 12), (np.cos(a) * 18, -12 + np.sin(a) * 12, 3), (np.cos(a) * 29, -12 + np.sin(a) * 18, -1)], [6, 4, 1], 8)
    for a, l in ((.4, 44), (2.6, 46), (1.6, 30), (3.6, 38), (5.6, 36)): tb(m, "bark", [(2, -14, 58), (np.cos(a) * l * .5, -14 + np.sin(a) * 14, 78), (np.cos(a) * l, -14 + np.sin(a) * 24, 90)], [6, 4.4, 2], 8)
    for x, y, z, s in ((0, -14, 104, 34), (-40, -10, 92, 27), (40, -12, 94, 27), (-20, 6, 88, 24), (22, 6, 90, 25), (-20, -34, 112, 26), (22, -34, 112, 26), (0, 10, 84, 20), (-58, -16, 84, 17), (58, -16, 86, 17)): bush(m, r, x, y, z, s, r.choice(["leafA", "leafA", "leafB"]), .78, 46)
    for _ in range(26): x, y = r.uniform(-58, 58), r.uniform(-20, 20); z = 82 + r.uniform(-4, 6); tb(m, "ivy", [(x, y, z), (x + r.uniform(-2, 2), y, z - r.uniform(14, 40))], [.9, .4], 5)


def tree(m, r, h, s, mt):
    tb(m, "bark", [(0, -8, -1), (r.uniform(-3, 3), -8, h * .5), (r.uniform(-4, 4), -8, h)], [6, 4.4, 3], 10)
    for a in (0.3, 2.0, 4.0, 5.4): tb(m, "bark", [(0, -8, 6), (np.cos(a) * 10, -8 + np.sin(a) * 6, 0)], [3.4, .8], 7)
    for k in range(7): a = k * 2.4; q = s * .62 * (k > 0); bush(m, r, np.cos(a) * q, -8 + np.sin(a) * q * .6, h + s * .3 + r.uniform(-6, 8) + (6 if k == 0 else 0), s * r.uniform(.55, .74), mt if r.random() < .75 else "leafB", .8, 26)


@prop((12, 10), shadow_max=44)
def pohon1(m, r): tree(m, r, 46, 26, "leafA")
@prop((12, 10), shadow_max=44)
def pohon2(m, r): tree(m, r, 56, 22, "leafB")
@prop((12, 10), shadow_max=44)
def pohon3(m, r): tree(m, r, 42, 23, "leafC")


@prop((14, 10), cov=6)
def pisang(m, r):
    tb(m, "banana", [(0, -6, 0), (1, -6, 26)], [4.6, 3], 10)
    for k in range(9):
        a = k * 2.399; L = r.uniform(24, 34); up = r.uniform(10, 24); c, s = np.cos(a), np.sin(a) * .75; rows = []
        for i in range(7):
            t = i / 6; x, y, z = 1 + c * L * t, -6 + s * L * t, 26 + up * np.sin(t * 2.4) - 4 * t; w = 5.4 * np.sin(np.pi * min(1, .12 + t * .9)) + .3
            rows.append([(x - s * w * 1.3, y + c * w, z - 1.6), (x, y, z), (x + s * w * 1.3, y - c * w, z - 1.6)])
        m.add(sheet(rows), "banana", None, m.new_part())


@prop(None)
def semak1(m, r): bush(m, r, 0, -7, 0, 13, "leafA", 1.0); bush(m, r, 11, -4, 0, 8, "leafB", 1.0)
@prop(None)
def semak2(m, r): bush(m, r, 0, -5, 0, 10, "leafB", 1.0); [bl(m, "flowerP", r.uniform(-9, 9), r.uniform(-3, 4), r.uniform(5, 13), 1.3, lo=True) for _ in range(9)]
@prop(None)
def semak3(m, r): bush(m, r, 0, -6, 0, 11, "leafC", .9)


def blades(m, r, n, w, h, fl=None):
    for _ in range(n): x, y = r.uniform(-w, w), r.uniform(-w * .4, w * .3); l = h * r.uniform(.55, 1); b = r.uniform(-6, 6); tb(m, "grassb", [(x, y, 0), (x + b * .3, y, l * .6), (x + b, y, l)], [1.0, .9, .25], 5)
    if fl:
        for _ in range(5): bl(m, fl, r.uniform(-w, w), r.uniform(-w * .4, w * .3), h * r.uniform(.6, 1), 1.4, lo=True)


@prop(None, cov=6, shadow=False)
def rumput1(m, r): blades(m, r, 16, 9, 11)
@prop(None, cov=6, shadow=False)
def rumput2(m, r): blades(m, r, 22, 12, 15)
@prop(None, cov=6, shadow=False)
def bunga1(m, r): blades(m, r, 14, 9, 10, "flowerW")
@prop(None, cov=6, shadow=False)
def bunga2(m, r): blades(m, r, 14, 9, 10, "flowerP")


@prop((12, 8))
def pot(m, r): m.add(lathe([(4.4, 0), (6.4, 9), (7, 9.4), (6.8, 11), (0, 11)], 14), "rooft", T(0, -6)); bush(m, r, 0, -6, 10, 7, "leafA", 1.1)


@prop((56, 6), cov=5)
def jemuran(m, r):
    for x in (-27, 27): tb(m, "frame", [(x, -3, 0), (x, -3, 38)], 1.1)
    tb(m, "frame", [(-27, -3, 37), (0, -3, 34.5), (27, -3, 37)], .5, 5)
    for x, w, h, c in ((-22, 11, 17, "cloth1"), (-7, 13, 20, "cloth2"), (11, 10, 15, "cloth3")): m.add(poly([(x, -3, 35.4), (x + w, -3, 35.4), (x + w - 1, -2, 35 - h), (x + 1.5, -2, 36 - h)], (0, 1, .2)), c)


@prop((22, 18))
def tandon(m, r): toren(m, 0, -10, 0)


@prop((26, 18))
def mesin_minuman(m, r):
    B(m, "red", 0, -10, 0, 27, 19, 50); B(m, "void", -3, .2, 14, 17, .8, 30); B(m, "whiteC", 9.6, .2, 24, 5, .8, 14); B(m, "void", -3, .3, 4, 15, .8, 6)
    for z in (17, 27, 36):
        for k in range(4): B(m, ("food1", "food2", "food3")[(k + z) % 3], -9 + k * 4, .8, z, 2.6, .8, 5)


@prop((92, 8), cov=6)
def billboard(m, r):
    for x in (-30, 30): tb(m, "frame", [(x, -5, 0), (x, -5, 54)], 2.4)
    B(m, "frame", 0, -5, 50, 96, 5, 52); B(m, "black", 0, -2.6, 53, 90, 1, 46); m.add(poly([(20, -1.8, 99), (45, -1.8, 99), (45, -1.8, 76)], (0, 1, 0)), "void"); ivy(m, r, 10, 48, 52, 102, -1.4, .9)


PROPS["billboard"][1]["texts"] = [("HELIX", -12, -2, 84, "#5fe0dc", dict(size=20, wear=.06, seed=3)), ("MENJAGA ANDA", -12, -2, 66, "#8fa8b4", dict(size=10, wear=.08, seed=4))]


@prop(None)
def puing1(m, r):
    for _ in range(17): s = r.uniform(3, 9); m.add(box(), r.choice(["conc", "concL", "brick"]), T(r.normal(0, 11), r.uniform(-12, 3), 0) @ R("z", r.uniform(0, 90)) @ R("x", r.uniform(-24, 24)) @ S(s * 1.4, s, s * .7))


@prop((50, 22))
def puing2(m, r):
    for _ in range(36): s = r.uniform(5, 15); x = r.normal(0, 16); m.add(box(), r.choice(["conc", "concL", "conc", "brick"]), T(x, r.uniform(-24, 0), max(0, 13 - abs(x) * .5) * r.random()) @ R("z", r.uniform(0, 90)) @ R("x", r.uniform(-30, 30)) @ S(s * 1.5, s, s * .7))
    for k in range(5): x = r.uniform(-20, 20); tb(m, "rusty", [(x, -10, 8), (x + r.uniform(-8, 8), -10, 24), (x + r.uniform(-14, 14), -8, 30)], .7, 5)
    bush(m, r, -20, 0, 0, 8, "leafA"); bush(m, r, 16, -2, 2, 9, "leafB")


@prop((50, 10), cov=5)
def ayunan(m, r):
    for x in (-25, 25): tb(m, "red", [(x, 5, 0), (x, -6, 46)], 1.5); tb(m, "red", [(x, -17, 0), (x, -6, 46)], 1.5)
    tb(m, "yellow", [(-26, -6, 46), (26, -6, 46)], 1.7)
    for x, s in ((-12, 0), (12, 7)):
        for q in (-4, 4): tb(m, "frame", [(x + q, -6, 46), (x + q + s, -6 + s, 12 + abs(s) * .5)], .5, 5)
        B(m, "blue", x + s, -6 + s, 11 + abs(s) * .5, 12, 5, 1.8)


@prop((60, 14))
def perosotan(m, r):
    m.add(poly([(-26, 0, 1), (-26, -14, 1), (12, -14, 34), (12, 0, 34)], (-.6, 0, .8)), "yellow"); m.add(poly([(-26, 0, 1), (12, 0, 34), (12, 0, 39), (-26, 0, 6)], (0, 1, 0)), "orange"); B(m, "blue", 18, -7, 32, 14, 15, 3)
    for y in (0, -14): tb(m, "red", [(25, y, 0), (25, y, 50)], 1.4); tb(m, "red", [(12, y, 0), (12, y, 50)], 1.4)
    for z in (8, 16, 24): tb(m, "red", [(25, 0, z), (25, -14, z)], 1.1)
    B(m, "red", 18, -7, 50, 17, 18, 2.4)


@prop((130, 12))
def gerbang(m, r):
    """Gerbang taman yang dikunci HELIX: menutup arena mini-boss."""
    for s in (-1, 1): B(m, "conc", s * 60, -7, 0, 15, 14, 52); B(m, "hazard", s * 60, .4, 34, 15.6, 1.2, 7); bl(m, "ledR", s * 60, -7, 55, 3)
    B(m, "ceramB", 0, -7, 3, 106, 7, 40); B(m, "joint", 0, -3, 3, 4, 2, 40); B(m, "hazard", 0, -3.2, 20, 106, 1.2, 6)
    for x in (-34, 34): B(m, "joint", x, -3, 8, 24, 1.4, 8)


PROPS["gerbang"][1]["texts"] = [("ZONA HELIX", 0, -2.4, 35, "#3a3d52", dict(size=10, wear=.06, seed=2))]


@prop((130, 12))
def gerbang_buka(m, r):
    for s in (-1, 1): B(m, "conc", s * 60, -7, 0, 15, 14, 52); B(m, "hazard", s * 60, .4, 34, 15.6, 1.2, 7); bl(m, "ledG", s * 60, -7, 55, 3); B(m, "ceramB", s * 50, -7, 3, 8, 7, 40)


@prop((64, 30))
def bus_halte(m, r):
    for x in (-28, 28): B(m, "frame", x, -24, 0, 3, 3, 46); B(m, "frame", x, -3, 0, 3, 3, 44)
    B(m, "carglass", 0, -25, 8, 52, 1, 32); B(m, "blue", 0, -13, 44, 66, 32, 4); B(m, "woodL", 0, -18, 11, 46, 8, 3); B(m, "frame", -16, -18, 0, 3, 6, 11); B(m, "frame", 16, -18, 0, 3, 6, 11); bush(m, r, 14, -14, 47, 8, "leafB", .5)


# ---------------------------------------------------------------- interior
@prop((34, 52))
def ranjang(m, r): B(m, "wood", 0, -27, 0, 36, 54, 9); B(m, "mattress", 0, -26, 9, 32, 50, 6); m.add(box(), "blanket", T(0, -17, 12) @ S(34, 33, 4)); m.add(ball(), "cloth1", T(0, -45, 16) @ S(12, 5, 3.4), m.new_part()); B(m, "wood", 0, -53, 0, 38, 3, 26)
@prop((30, 48))
def matras(m, r): B(m, "mattress", 0, -24, 0, 30, 48, 5); m.add(box(), "cloth2", T(2, -14, 3) @ R("z", 6) @ S(30, 28, 3.4)); m.add(ball(), "cloth1", T(-1, -42, 7) @ S(10, 4.4, 3), m.new_part())
@prop((44, 22))
def meja(m, r):
    for x in (-19, 19):
        for y in (-3, -19): B(m, "wood", x, y, 0, 3, 3, 18)
    B(m, "woodL", 0, -11, 18, 44, 22, 2.6); B(m, "cloth1", -9, -11, 20.6, 10, 8, .8); m.add(cyl(), "whiteC", T(10, -10, 20.6) @ S(2.4, 2.4, 4))
@prop((12, 10))
def kursi(m, r):
    for x in (-5, 5):
        for y in (-2, -11): B(m, "wood", x, y, 0, 2, 2, 12)
    B(m, "woodL", 0, -6.5, 12, 13, 12, 2.4); B(m, "woodL", 0, -12, 14, 13, 2, 14)
@prop((36, 18), box=True)
def lemari(m, r): B(m, "wood", 0, -10, 0, 38, 20, 56); [B(m, "woodL", s * 9, .4, 3, 16.4, 1, 48) for s in (-1, 1)]; [bl(m, "gog", s * 2.6, 1.4, 27, 1.2) for s in (-1, 1)]
@prop((36, 18), box=True)
def lemari_buka(m, r): B(m, "wood", 0, -10, 0, 38, 20, 56); B(m, "void", 0, .5, 3, 33, 1, 48); B(m, "wood", 0, 1, 26, 33, 1.4, 2); [m.add(box(), "woodL", T(s * 17, 6, 3) @ R("z", s * 62) @ S(15, 1.4, 48)) for s in (-1, 1)]; B(m, "cloth2", -6, 1.4, 28, 9, 1, 7)
@prop((28, 16), box=True)
def laci(m, r): B(m, "wood", 0, -9, 0, 30, 18, 26); [B(m, "woodL", 0, .3, 2 + k * 8, 26, 1, 6.6) for k in range(3)]; [bl(m, "gog", 0, 1.3, 5 + k * 8, 1.1) for k in range(3)]; bl(m, "whiteC", 8, -9, 28, 2.4)
@prop((28, 16), box=True)
def laci_buka(m, r): B(m, "wood", 0, -9, 0, 30, 18, 26); [B(m, "woodL", 0, (.3, 5, .3)[k], 2 + k * 8, 26, (1, 9, 1)[k], 6.6) for k in range(3)]; B(m, "void", 0, 5, 16.0, 23, 7, .8); [bl(m, "gog", 0, (1.3, 10, 1.3)[k], 5 + k * 8, 1.1) for k in range(3)]


def shelf(m, r, full):
    B(m, "whiteC", 0, -9, 0, 58, 16, 4); B(m, "whiteC", 0, -16, 0, 58, 2, 46); [B(m, "whiteC", s * 28, -9, 0, 2, 16, 46) for s in (-1, 1)]
    for z in (4, 18, 32):
        B(m, "whiteC", 0, -9, z - 1.5, 56, 15, 1.8); B(m, "redC", 0, -1.2, z - 2, 57, 1, 2.6); x = -25
        while x < 24:
            w = r.uniform(4, 7)
            if r.random() < full: B(m, r.choice(["food1", "food2", "food3", "cardb", "whiteC"]), x + w / 2, -6, z, w - .8, 7, r.uniform(6, 10))
            x += w


@prop((58, 14), box=True)
def rak(m, r): shelf(m, r, .62)
@prop((58, 14), box=True)
def rak_kosong(m, r): shelf(m, r, .07)
@prop((40, 18), box=True)
def kulkas(m, r):
    B(m, "whiteC", 0, -10, 0, 42, 20, 58); B(m, "blueC", 0, .3, 49, 40, 1, 7)
    for s in (-1, 1): B(m, "win", s * 10, .4, 4, 18, 1, 43); B(m, "frame", s * 2, 1.4, 18, 1.2, 1.2, 14)
    for k in range(6): B(m, ("food2", "food3")[k % 2], -15 + k * 6, 1.2, 6 + (k % 2) * 14, 3, .8, 7)
@prop((40, 18), box=True)
def kulkas_buka(m, r): B(m, "whiteC", 0, -10, 0, 42, 20, 58); B(m, "blueC", 0, .3, 49, 40, 1, 7); B(m, "void", 0, .4, 4, 37, 1, 43); [B(m, "frame", 0, 1, 15 + k * 12, 37, 1, 1.2) for k in range(3)]; m.add(box(), "carglass", T(-21, 8, 4) @ R("z", -68) @ S(17, 1.6, 43))
@prop((70, 20))
def kasir(m, r): B(m, "woodL", 0, -11, 0, 72, 22, 24); B(m, "redC", 0, .4, 14, 72, 1, 7); B(m, "concL", 0, -11, 24, 74, 24, 2.4); B(m, "black", 18, -12, 26.4, 15, 12, 7); m.add(box(), "black", T(18, -15, 33) @ R("x", -14) @ S(12, 2, 9)); B(m, "food1", -20, -8, 26.4, 8, 6, 5)
@prop((36, 14))
def tv(m, r): B(m, "wood", 0, -9, 0, 44, 16, 14); B(m, "black", 0, -8, 16, 34, 4, 23); B(m, "win", 0, -5.7, 18, 30, .8, 18); B(m, "black", 0, -8, 14, 12, 8, 2)
@prop((56, 22))
def sofa(m, r): B(m, "green", 0, -12, 3, 58, 22, 10); B(m, "green", 0, -21, 8, 58, 7, 19); [B(m, "green", s * 26, -12, 3, 8, 23, 16) for s in (-1, 1)]; [m.add(box(), "greenL" if "greenL" in MATS else "green", T(s * 11, -10, 13) @ S(20, 17, 4)) for s in (-1, 1)]
@prop((66, 18), box=True)
def dapur(m, r):
    B(m, "tileW", 0, -10, 0, 68, 20, 24); B(m, "concL", 0, -10, 24, 70, 22, 2.6); [B(m, "woodL", -24 + k * 16, .4, 3, 13, 1, 17) for k in range(4)]; B(m, "void", -20, -10, 26.7, 18, 12, .5); tb(m, "metal", [(-20, -18, 26), (-20, -18, 35), (-20, -12, 35)], .9)
    B(m, "black", 18, -10, 26.6, 24, 15, 3); [m.add(cyl(), "frame", T(x, -10, 29.6) @ S(4, 4, .8)) for x in (12, 24)]; m.add(lathe([(5, 0), (5.6, 6), (0, 6)], 14), "zinc", T(24, -10, 30.4), m.new_part())
@prop((30, 20))
def mesin_cuci(m, r): B(m, "whiteC", 0, -11, 0, 30, 21, 33); m.add(cyl(), "frame", T(0, .2, 14) @ R("x", -90) @ S(9.4, 9.4, 1)); m.add(cyl(), "carglass", T(0, .9, 14) @ R("x", -90) @ S(7.2, 7.2, 1)); B(m, "blueC", 0, .3, 26, 28, .8, 5); bl(m, "ledG", 9, 1.2, 28.5, 1.1)
@prop((30, 20))
def mesin_cuci_rusak(m, r): B(m, "white", 0, -11, 0, 30, 21, 33); m.add(cyl(), "frame", T(0, .2, 14) @ R("x", -90) @ S(9.4, 9.4, 1)); m.add(cyl(), "void", T(0, .9, 14) @ R("x", -90) @ S(7.2, 7.2, 1)); bush(m, r, 0, 2, 10, 6, "leafA"); bush(m, r, 6, -8, 33, 7, "leafB", .7)


def gen(m, r, on):
    B(m, "frame", 0, -14, 0, 58, 26, 4); B(m, "yellow", -8, -14, 4, 36, 22, 24); B(m, "black", -8, -2.6, 8, 28, 1, 15)
    for k in range(5): B(m, "frame", -18 + k * 5, -2, 9, 1.8, 1, 13)
    m.add(cyl(), "steelD", T(14, -14, 15) @ R("y", 90) @ S(9, 9, 14), m.new_part()); tb(m, "steelD", [(-16, -20, 28), (-16, -20, 44), (-10, -20, 48)], 2.4); B(m, "conc", 22, -2, 6, 11, 2, 14); bl(m, "ledG" if on else "ledR", 22, -.4, 16, 1.8); B(m, "core" if on else "void", 22, -.6, 8, 7, 1, 4.5)
@prop((58, 24))
def generator(m, r): gen(m, r, False)
@prop((58, 24))
def generator_on(m, r): gen(m, r, True)


@prop((62, 22))
def workbench(m, r):
    for x in (-27, 27): B(m, "wood", x, -12, 0, 5, 20, 21)
    B(m, "woodL", 0, -12, 21, 64, 24, 4); B(m, "wood", 0, -12, 7, 52, 18, 2.4); B(m, "plankv", 0, -23, 25, 64, 2, 27); B(m, "cardb", -16, -12, 9.4, 14, 11, 9); B(m, "redC", 14, -12, 9.4, 17, 11, 9)
    for k, z in enumerate((41, 44, 40, 45)): tb(m, "metal", [(-22 + k * 12, -21, z), (-22 + k * 12, -21, z - 9)], [1.7, .8])
    m.add(cyl(), "blueC", T(-20, -8, 25) @ S(3, 3, 8), m.new_part()); m.add(box(), "metal", T(16, -8, 25) @ R("z", 20) @ S(14, 6, 5)); bl(m, "winlit", 2, -18, 48, 2.6); m.add(lathe([(5, 0), (2, 5)], 12), "green", T(2, -18, 47), m.new_part())


@prop((40, 16))
def radio(m, r): B(m, "wood", 0, -9, 0, 42, 18, 18); B(m, "green", 0, -9, 18, 32, 12, 16); m.add(cyl(), "black", T(-8, -2.6, 26) @ R("x", -90) @ S(5.4, 5.4, .8)); B(m, "screenO", 7, -2.6, 27, 11, .8, 4); [bl(m, "metal", 3 + k * 4, -2.4, 22, 1.2) for k in range(3)]; tb(m, "metal", [(12, -12, 34), (19, -13, 56)], .7, 5)
@prop((34, 16), box=True)
def buku(m, r):
    B(m, "wood", 0, -9, 0, 38, 17, 56); B(m, "void", 0, .2, 3, 33, .8, 50)
    for z in (4, 17, 30, 43):
        B(m, "wood", 0, .6, z - 2, 34, 1.4, 2); x = -15.5
        while x < 13: w = r.uniform(2.2, 4); B(m, r.choice(["redC", "blueC", "food3", "cardb", "cloth1", "teal"]), x + w / 2, 1, z, w - .4, 1.4, r.uniform(7, 10)) if r.random() < .8 else 0; x += w


def crate(m, open_):
    B(m, "steelD", 0, -11, 0, 34, 21, 15); [B(m, "hazard", s * 11, .2, 0, 4, 1, 15) for s in (-1, 1)]
    if open_: B(m, "void", 0, -11, 14.6, 30, 17, .8); m.add(box(), "steelD", T(0, -21, 15) @ R("x", 22) @ S(34, 3, 17))
    else: B(m, "metal", 0, -11, 15, 35, 22, 4); B(m, "glow", 0, .6, 10, 5, 1.2, 4)
@prop((32, 18), box=True)
def peti(m, r): crate(m, False)
@prop((32, 18), box=True)
def peti_buka(m, r): crate(m, True)


def pbox(m, on): B(m, "frame", 0, -2, 14, 26, 5, 34); B(m, "greyP" if "greyP" in MATS else "conc", 0, .8, 16, 22, 1, 30); [B(m, "ledG" if on else "ledR", -6 + k * 6, 1.6, 38, 3.4, 1, 3.4) for k in range(3)]; tb(m, "redC", [(0, 2, 24), (0, 4, 32 if on else 17)], 1.8); B(m, "hazard", 0, 1.5, 17, 18, .8, 2.4)
@prop(None, shadow=False)
def panel(m, r): pbox(m, False)
@prop(None, shadow=False)
def panel_on(m, r): pbox(m, True)
def swt(m, on): B(m, "frame", 0, -2, 18, 14, 4, 20); B(m, "yellow", 0, .3, 20, 11, 1, 16); tb(m, "black", [(0, 1, 28), (0, 5, 34 if on else 22)], 1.6); bl(m, "ledG" if on else "ledR", 0, 1.6, 41, 1.8)
@prop(None, shadow=False)
def saklar(m, r): swt(m, False)
@prop(None, shadow=False)
def saklar_on(m, r): swt(m, True)


@prop((30, 16))
def terminal(m, r): B(m, "ceramB", 0, -9, 0, 30, 16, 24); m.add(box(), "joint", T(0, -9, 24) @ R("x", -16) @ S(28, 3, 24)); m.add(box(), "screenC", T(0, -6.8, 27) @ R("x", -16) @ S(23, 1, 17)); m.add(box(), "joint", T(0, .4, 21) @ R("x", 30) @ S(24, 9, 1.6))
@prop((30, 16), hidden=True)
def terminal_mati(m, r): B(m, "ceramB", 0, -9, 0, 30, 16, 24); m.add(box(), "joint", T(0, -9, 24) @ R("x", -16) @ S(28, 3, 24)); m.add(box(), "win", T(0, -6.8, 27) @ R("x", -16) @ S(23, 1, 17)); m.add(box(), "joint", T(0, .4, 21) @ R("x", 30) @ S(24, 9, 1.6))
@prop((62, 8))
def pintu_geser(m, r): B(m, "ceramB", 0, -4, 0, 64, 6, 58); B(m, "joint", 0, -.6, 0, 3, 1, 58); B(m, "hazard", 0, -.6, 26, 64, .8, 7); B(m, "ledR", 0, -.4, 44, 10, 1, 4)
@prop(None, shadow=False)
def pintu_geser_buka(m, r): [B(m, "ceramB", s * 30, -4, 0, 5, 6, 58) for s in (-1, 1)]; B(m, "ledG", 0, -4, 60, 10, 3, 4); B(m, "frame", 0, -4, 58, 64, 6, 3)
@prop((60, 18))
def hidroponik(m, r):
    for x in (-28, 28): tb(m, "whiteC", [(x, -9, 0), (x, -9, 46)], 1.6)
    for z in (8, 24, 40):
        tb(m, "whiteC", [(-30, -9 + (z - 24) * .12, z), (30, -9 + (z - 24) * .12, z)], 3.2, 10)
        for k in range(6): bush(m, r, -24 + k * 9.6, -8 + (z - 24) * .12, z + 2, 4.4, "leafB", 1.0, 7)
@prop((18, 14))
def galon(m, r): B(m, "whiteC", 0, -8, 0, 18, 15, 24); m.add(lathe([(3, 0), (7.4, 4), (7.6, 9), (7, 10), (7.6, 11), (7.6, 18), (0, 19)], 16), "carglass", T(0, -8, 24), m.new_part()); [bl(m, c, x, .4, 18, 1.4) for x, c in ((-4, "redC"), (4, "blueC"))]
@prop((34, 34))
def karpet_dummy(m, r): B(m, "red", 0, -17, 0, 34, 34, 1)
@prop((26, 14))
def kompor(m, r): B(m, "black", 0, -8, 0, 24, 14, 6); m.add(lathe([(8, 0), (9, 7), (0, 7)], 16), "zinc", T(0, -8, 8), m.new_part()); m.add(lathe([(9, 0), (4, 2), (0, 2.6)], 16), "zinc", T(0, -8, 15), m.new_part()); [bl(m, "glowO", x, 0, 6.5, 1.8, 1.4, 2) for x in (-4, 0, 4)]
@prop((44, 24))
def meja_peta(m, r):
    for x in (-19, 19):
        for y in (-3, -21): B(m, "wood", x, y, 0, 3, 3, 18)
    B(m, "wood", 0, -12, 18, 46, 25, 2.6); B(m, "cloth1", 0, -12, 20.7, 38, 19, .6); [B(m, c, x, y, 21.3, w, d, .3) for c, x, y, w, d in (("blueC", -6, -12, 3, 18), ("green", 8, -8, 12, 7), ("redC", 9, -17, 4, 4), ("cardb", -13, -8, 7, 6))]
@prop((60, 14), cov=6)
def troli(m, r):
    for x in (-24, 0):
        for z in (10, 15, 20, 25): B(m, "metal", x + 5, -8, z, 24, 13, .9)
        for q in (-6, 0, 6, 12, 17): B(m, "metal", x + q, -1.6, 9, .9, .9, 17)
        tb(m, "redC", [(x + 18, -2, 29), (x + 18, -15, 29)], 1.1); [bl(m, "rubber", x + q, -2, 2, 2) for q in (-4, 14)]; tb(m, "metal", [(x - 4, -3, 4), (x + 14, -3, 4), (x + 18, -3, 28)], .8, 5)
del PROPS["karpet_dummy"]


# dipasang pada dinding interior: jangkar = kaki dinding
@prop(None, shadow=False)
def jendela(m, r): window(m, r, 0, 22, 26, 26, state="broken")
@prop(None, shadow=False)
def jendela_papan(m, r): window(m, r, 0, 22, 26, 26, state="board")
@prop(None, shadow=False)
def jendela_siang(m, r): B(m, "wframe", 0, .4, 20, 31, 2, 30); B(m, "winday", 0, 1.4, 22, 26, 1.4, 26); B(m, "wframe", 0, 2, 22, 1.6, 1.4, 26); B(m, "wframe", 0, 2, 37, 26, 1.4, 1.6); [m.add(poly([(x, 2.4, 50), (x + 6, 2.4, 50), (x + 5 + s * 2, 3, 18), (x - 1 + s * 2, 3, 18)], (0, 1, .1)), "cloth3") for x, s in ((-19, -.6), (13, .6))]; B(m, "wood", 0, 3, 50, 42, 2, 2)
@prop(None, shadow=False)
def pintu_int(m, r): door(m, 0, 28, 50, frame="wood")
@prop(None, shadow=False)
def pintu_kaca(m, r): door(m, 0, 46, 52, glass=True, frame="frame")
@prop(None, shadow=False)
def pintu_besi(m, r): B(m, "frame", 0, .8, 0, 38, 2.6, 57); B(m, "zinc", 0, 2, 0, 30, 1.6, 52); B(m, "hazard", 0, 3, 40, 30, .8, 6); bl(m, "metal", 11, 4, 24, 1.8); B(m, "concL", 0, 5, 0, 42, 10, 2)
@prop(None, shadow=False)
def poster1(m, r): B(m, "cloth1", 0, .4, 26, 17, .8, 22); B(m, "teal", 0, 1, 34, 13, .6, 11); B(m, "redC", 0, 1, 29, 13, .6, 2)
@prop(None, shadow=False)
def poster2(m, r): B(m, "black", 0, .4, 26, 22, .8, 24); B(m, "screenC", 0, 1, 36, 9, .6, 9); B(m, "whiteC", 0, 1, 30, 16, .6, 2)
@prop(None, shadow=False)
def jam(m, r): m.add(cyl(), "wood", T(0, 0, 40) @ R("x", -90) @ S(8, 8, 2)); m.add(cyl(), "cloth1", T(0, 2, 40) @ R("x", -90) @ S(6.4, 6.4, .6)); tb(m, "black", [(0, 3, 40), (0, 3, 45)], .7, 5); tb(m, "black", [(0, 3, 40), (3.4, 3, 38)], .7, 5)
@prop(None, shadow=False)
def rak_dinding(m, r): B(m, "wood", 0, 5, 32, 42, 9, 2.4); [B(m, r.choice(["food1", "food2", "food3", "redC", "blueC"]), -16 + k * 6, 5, 34.4, 4.6, 5, r.uniform(6, 10)) for k in range(5)]; bush(m, r, 16, 5, 34, 5, "leafB", 1.0)
@prop(None, shadow=False)
def foto_dinding(m, r): [(B(m, "wood", x, .6, z, w + 3, 1.4, h + 3), B(m, c, x, 1.4, z + 1.5, w, .8, h)) for x, z, w, h, c in ((-11, 30, 9, 11, "food2"), (3, 36, 11, 8, "cardb"), (3, 25, 8, 6, "food3"))]
@prop(None, shadow=False)
def akar_dinding(m, r): ivy(m, r, -26, 26, 2, 58, .6, 1.8)


# barang jatuhan (mengambang di tanah)
@prop(None, shadow=False)
def jatuhan(m, r): m.add(ball(), "leather", T(0, -4, 5) @ S(6, 5, 5)); tb(m, "scarf", [(-3, 0, 9), (3, 0, 9)], 1.6); tb(m, "leather", [(0, -3, 9), (0, -3, 12)], [2, 3])
@prop(None, shadow=False)
def surat(m, r): m.add(box(), "cloth1", T(0, -5, .4) @ R("z", 14) @ S(13, 9, .8)); m.add(box(), "cardb", T(-1, -4, 1.4) @ R("z", 14) @ S(9, .9, .4)); m.add(box(), "cardb", T(-1, -6.6, 1.4) @ R("z", 14) @ S(7, .9, .4))
@prop(None, shadow=False)
def tunas(m, r): m.add(cyl(), "glass", T(0, -5) @ S(4.4, 4.4, 7)); m.add(cyl(), "soil", T(0, -5, .4) @ S(4, 4, 3)); [m.add(ball(), "plant", T(x, -5 + y, z) @ R("y", a) @ S(3.4, 2, 1.6), m.new_part()) for x, y, z, a in ((-3, 0, 11, 24), (3, .4, 12, -24), (0, -1, 15, 0))]; tb(m, "plant", [(0, -5, 3), (0, -5, 14)], .7)


def make(name):
    f, o = PROPS[name]; seed = sum(map(ord, name)); m = Mesh(); f(m, np.random.default_rng(seed)); img, ax, ay = shot(m, seed=seed % 97, texts=o.get("texts", ()), min_cov=o.get("cov", 7), shadow=o.get("shadow", True), max_shadow=o.get("shadow_max", 40)); return img, ax, ay, dict(foot=o["foot"], box=o.get("box", False))


if __name__ == "__main__":
    import sys
    fs = []
    for n in PROPS: im, ax, ay, d = make(n); fn = f"{sys.argv[1]}/p_{n}.png"; Image.fromarray(im, "RGBA").save(fn); fs.append(fn)
    open(f"{sys.argv[1]}/plist.txt", "w").write(" ".join(fs)); print(len(fs))
