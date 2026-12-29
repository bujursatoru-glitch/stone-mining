"""Properti v2: bagian musuh, metro, taman, rumah kaca, mal, laboratorium HELIX, dan rumah aman."""
from props import *

mat("ceramP", ["#5a6072", "#8c949c", "#c4c9c2", "#e9ead8", "#fdfdf0"], pattern="panel", moss=.10)
mat("rootA", ["#2a1c22", "#46302c", "#684a38", "#8d6a49", "#b9966a"], pattern="wood", moss=.30)
mat("rootD", ["#1c1420", "#33222c", "#52343a", "#744a48", "#9b6a5a"], moss=.10, noise=.1)
mat("cap", ["#4c1a3a", "#84304c", "#bd5059", "#e8836a", "#ffc49a"], bias=.05); mat("cap2", ["#1f3a5a", "#2f6a86", "#4aa3a6", "#86d8bc", "#d8ffdc"], emit=True, line="#16283c")
mat("spot", ["#7a9a2a", "#c2dc4a", "#f0ff9a", "#ffffe0"], emit=True, line="#33401c")
mat("trainW", ["#4a5266", "#7a8694", "#aeb9ba", "#d6dcd0", "#f4f4e4"], moss=.30, rust=.30); mat("trainB", ["#152a4a", "#214873", "#33709e", "#5a9cbd", "#9acdd6"], moss=.24, rust=.30)
mat("gravel", ["#22222f", "#343444", "#4c4b59", "#69656c", "#8b8580"], noise=.4); mat("asp", ["#2c2f42", "#3b3f55", "#4d5266", "#62687a", "#7d8490"], noise=.1)
mat("glassG", ["#1b3a44", "#2c6064", "#4f948a", "#8dcbb0", "#dcf8de"], spec=.5); mat("tube", ["#123c44", "#1c6a6c", "#36a79a", "#84e2c0", "#e4ffe6"], emit=True, line="#0f2530")
mat("neonP", ["#6a1a52", "#c23a84", "#ff7ab4", "#ffd8ec"], emit=True, line="#2c1026"); mat("neonB", ["#1c3a7a", "#3a7ad0", "#7ac4ff", "#e0f8ff"], emit=True, line="#101c34")
mat("skinM", ["#6a5a5c", "#a08c86", "#cdbcae", "#ece0cf", "#fdf8ea"])


def root(m, r, x, y, z0, z1, w, lean=0.0, mt="rootA"):
    n = 5; P = [(x + lean * k / (n - 1) * (z1 - z0) + r.uniform(-1.5, 1.5) * (0 < k < n - 1) * w * .5, y + r.uniform(-1, 1), z0 + (z1 - z0) * k / (n - 1)) for k in range(n)]; tb(m, mt, P, list(np.linspace(w, w * .35, n)), 9, m.new_part())


def sprawl(m, r, n, R0, R1, w=2.2, mt="rootA", x=0, y=0):
    for k in range(n):
        a = r.uniform(0, 6.283); l = r.uniform(R0, R1); q = a + r.uniform(-.5, .5); tb(m, mt, [(x, y, 2), (x + np.cos(a) * l * .5, y + np.sin(a) * l * .35, 3), (x + np.cos(q) * l, y + np.sin(q) * l * .7, .5)], [w, w * .8, w * .3], 7, m.new_part())


def shroom(m, r, x, y, h, R_, mt="cap", spots=5):
    tb(m, "skinM", [(x, y, 0), (x + r.uniform(-1, 1), y, h * .5), (x, y, h)], [R_ * .30, R_ * .22, R_ * .26], 9, m.new_part()); m.add(lathe([(R_, 0), (R_ * .97, R_ * .14), (R_ * .74, R_ * .34), (R_ * .34, R_ * .47), (0, R_ * .5)], 18), mt, T(x, y, h - 1) @ R("x", r.uniform(-8, 8)), m.new_part())
    for _ in range(spots): a = r.uniform(0, 3.14); q = r.uniform(.2, .8); bl(m, "spot" if mt == "cap" else "cream", x + np.cos(a) * R_ * q, y + np.sin(a) * R_ * q * .8 + 1, h + R_ * .50 * (1 - q * q) + .3, R_ * .15, lo=True)


# ---------------------------------------------------------------- bagian medan musuh
@prop((44, 24))
def sarang(m, r):
    sprawl(m, r, 11, 20, 34); bl(m, "rootA", 0, -10, 9, 20, 13, 11)
    for k in range(9): a = k * .7; tb(m, "rootA", [(np.cos(a) * 18, -10 + np.sin(a) * 11, 4), (np.cos(a + .5) * 15, -10 + np.sin(a + .5) * 9, 17), (np.cos(a + 1) * 8, -10 + np.sin(a + 1) * 5, 24)], [2.2, 1.8, 1], 7, m.new_part())
    for x, z, s in ((-9, 13, 6), (3, 16, 7.5), (12, 11, 5), (-2, 7, 5)): bl(m, "spot", x, 0 - abs(x) * .3, z, s, s * .8, s * 1.1, m.new_part())
    bush(m, r, -18, -2, 2, 6, "leafA"); bush(m, r, 19, -4, 2, 5, "leafA")
@prop((22, 14))
def relai(m, r):
    B(m, "frame", 0, -8, 0, 24, 16, 5); m.add(cyl(), "steelD", T(0, -8, 5) @ S(7, 7, 30), m.new_part()); m.add(cyl(), "glowR", T(0, -8, 16) @ S(7.6, 7.6, 4), m.new_part()); m.add(cyl(), "glowR", T(0, -8, 26) @ S(7.6, 7.6, 3), m.new_part())
    m.add(lathe([(9, 0), (10, 2), (5, 7), (0, 8)], 14), "metal", T(0, -8, 35), m.new_part()); tb(m, "metal", [(0, -8, 42), (0, -8, 56)], 1.1); bl(m, "ledR", 0, -8, 57, 2.2); [tb(m, "metal", [(-6, -8, z), (6, -8, z)], .8) for z in (47, 51)]
    for s in (-1, 1): tb(m, "black", [(s * 11, -4, 3), (s * 17, 0, 1), (s * 22, -2, .8)], 1.2)
@prop((40, 16))
def dinding_akar(m, r):
    for k, x in enumerate((-17, -10, -3, 4, 11, 17)): root(m, r, x, -8 + (k % 2) * 4, 0, (34, 46, 40, 50, 38, 30)[k], 4.6, r.uniform(-.14, .14)); tb(m, "rootD", [(x, 0, 14 + k), (x + 4, 2, 17 + k), (x + 7, 0, 22)], [1.4, 1, .4], 6)
    sprawl(m, r, 6, 16, 26, 1.8); bl(m, "spot", -6, 1, 20, 2.6); bl(m, "spot", 9, 1, 27, 2.2); bush(m, r, 14, 2, 0, 5, "leafB")


# ---------------------------------------------------------------- metro
def _train(m, r, L, dead):
    D = 40; H = 58; B(m, "black", 0, -D / 2, 0, L - 10, D - 6, 8); B(m, "trainW", 0, -D / 2, 8, L, D, H - 12); m.add(box(), "trainW", T(0, -D / 2, H - 4) @ S(L - 3, D - 5, 5)); B(m, "trainB", 0, .4, 14, L, 1, 9); B(m, "trainB", 0, .4, H - 9, L, 1, 5)
    n = int(L // 58)
    for k in range(n):
        x = -L / 2 + 58 * k + 29 + (L - 58 * n) / 2
        B(m, "frame", x, .6, 9, 22, 1.6, 41); (B(m, "void", x, 1.2, 9, 19, 1.2, 39) if dead and k % 2 else [B(m, "trainW", x + s * 4.9, 1.2, 10, 9, 1.4, 38) for s in (-1, 1)] + [B(m, "win", x + s * 4.9, 1.8, 27, 6, 1.2, 17) for s in (-1, 1)])
        for s in (-1, 1): window(m, r, x + s * 21, 28, 13, 16, y=.2, state="broken" if r.random() < .35 else "ok", sill=False)
    for x in (-L / 2 + 14, L / 2 - 14): m.add(cyl(), "rusty", T(x, -2, 6) @ R("x", 90) @ T(0, 0, -2) @ S(6, 6, 4), m.new_part()); m.add(cyl(), "rusty", T(x + (16 if x < 0 else -16), -2, 6) @ R("x", 90) @ T(0, 0, -2) @ S(6, 6, 4), m.new_part())
    ivy(m, r, -L / 2, -L / 2 + L * .4, 14, H, 1.4, 1.0); ivy(m, r, L * .22, L / 2, 20, H, 1.4, .7)
@prop((228, 38), box=True)
def kereta(m, r): _train(m, r, 232, True)
@prop((112, 38), box=True)
def kereta_pendek(m, r):
    _train(m, r, 116, False)
    for x, y, h, q in ((40, 4, 16, 9), (50, 7, 9, 6), (32, 8, 7, 5)): shroom(m, r, x, y, h, q)
@prop((26, 12))
def gerbang_tiket(m, r): [B(m, "steelD", s * 11, -7, 0, 6, 14, 24) for s in (-1, 1)]; [B(m, "blueC", s * 11, -7, 24, 7, 15, 2.5) for s in (-1, 1)]; [tb(m, "metal", [(-8, -6, 17), (-1 + k * 3, -3, 17 - k * 5)], 1.1) for k in range(3)]; B(m, "ledR", 11, .6, 16, 3, 1, 3)
@prop((30, 14))
def mesin_tiket(m, r): B(m, "blue", 0, -8, 0, 32, 15, 50); B(m, "whiteC", 0, .2, 42, 28, 1, 6); B(m, "win", -3, .4, 26, 18, 1, 13); B(m, "black", 10, .4, 24, 6, 1, 15); B(m, "void", 0, .4, 9, 20, 1, 7); ivy(m, r, 4, 16, 6, 50, .8, 1.1)
@prop((22, 16), box=True)
def pilar(m, r): B(m, "concL", 0, -9, 0, 26, 18, 6); B(m, "tileW", 0, -9, 6, 21, 15, 62); B(m, "blueC", 0, -1, 40, 21, 1, 7); B(m, "conc", 0, -9, 68, 27, 19, 8); ivy(m, r, -10, 10, 6, 68, -.8, .7)
@prop((40, 20))
def pompa(m, r): _pump(m, r, False)
@prop((40, 20))
def pompa_on(m, r): _pump(m, r, True)
def _pump(m, r, on):
    B(m, "conc", 0, -11, 0, 44, 22, 5); m.add(cyl(), "blue", T(-4, -11, 13) @ R("y", 90) @ T(0, 0, -13) @ S(9, 9, 24), m.new_part()); m.add(cyl(), "steelD", T(14, -11, 13) @ R("y", 90) @ S(11, 11, 6), m.new_part()); tb(m, "rusty", [(-14, -11, 20), (-14, -11, 38), (-22, -16, 44)], 4, 10, m.new_part())
    B(m, "frame", 6, -2, 18, 14, 4, 15); bl(m, "ledG" if on else "ledR", 3, .6, 28, 2); bl(m, "ledG" if on else "black", 9, .6, 28, 2); m.add(tube([(np.cos(a) * 7 - 4, 0, 13 + np.sin(a) * 7) for a in np.linspace(0, 6.283, 13)], [1.1] * 13, 6), "redC", T(0, .6, 0), m.new_part())
    if not on: bush(m, r, -16, 1, 2, 5, "leafB"); shroom(m, r, 20, 1, 8, 5)
@prop((26, 12))
def jamur1(m, r): shroom(m, r, 0, -6, 26, 14); shroom(m, r, -13, -2, 11, 7, "cap", 3); shroom(m, r, 12, 0, 8, 5.5, "cap", 3); sprawl(m, r, 5, 10, 18, 1.3, "rootD")
@prop(None)
def jamur2(m, r): shroom(m, r, 0, -3, 12, 6, "cap2", 3); shroom(m, r, 8, 0, 7, 4, "cap2", 2); shroom(m, r, -7, 1, 5, 3.4, "cap2", 2)
@prop((44, 24))
def jamur3(m, r): shroom(m, r, 0, -12, 46, 24, "cap", 9); shroom(m, r, -20, -6, 20, 11, "cap", 4); shroom(m, r, 19, -4, 14, 9, "cap2", 3); shroom(m, r, 8, 1, 8, 5, "cap2", 2); sprawl(m, r, 8, 16, 32, 2, "rootD", 0, -10)
@prop((56, 12))
def bangku_metro(m, r): [B(m, "steelD", x, -7, 0, 3, 10, 9) for x in (-22, 22)]; [B(m, "blueC" if k != 2 else "rusty", -21 + k * 14, -7, 9, 12, 11, 2.4) for k in range(4)]; [B(m, "blueC", -21 + k * 14, -12, 11, 12, 2, 11) for k in (0, 1, 3)]
@prop(None, shadow=False)
def papan_metro(m, r): B(m, "frame", 0, .5, 30, 74, 2, 20); B(m, "blueC", 0, 1.6, 32, 70, 1, 16)
PROPS["papan_metro"][1]["texts"] = [("BLOK C", 0, 2.4, 40, "#eaf4f0", dict(size=10, wear=.02, seed=3))]
@prop(None, shadow=False)
def peta_metro(m, r): B(m, "frame", 0, .5, 22, 44, 1.6, 32); B(m, "cloth1", 0, 1.3, 24, 40, 1, 28); [tb(m, c, [(-17, 2, z), (-4, 2, z), (4, 2, z + d), (17, 2, z + d)], .8, 5) for c, z, d in (("redC", 30, 8), ("blueC", 45, -10), ("green", 36, 6))]; [bl(m, "black", x, 2.6, z, 1.2) for x, z in ((-10, 30), (0, 36), (10, 42), (-8, 45), (10, 35))]
@prop(None, shadow=False)
def neon(m, r): B(m, "frame", 0, 1, 50, 40, 3, 5); B(m, "winlit", 0, 2.6, 49.4, 36, 1.6, 2.6)
@prop(None, shadow=False)
def neon_mati(m, r): m.add(box(), "frame", T(0, 1, 47) @ R("y", 9) @ S(40, 3, 5)); m.add(box(), "win", T(0, 2.6, 46.4) @ R("y", 9) @ S(36, 1.6, 2.6)); tb(m, "black", [(-14, 1, 52), (-13, 1, 58)], .5, 4)


# ---------------------------------------------------------------- taman kota, rumah kaca
@prop((96, 56))
def air_mancur(m, r):
    m.add(lathe([(50, 0), (50, 11), (46, 13), (44, 11), (43, 5), (0, 5)], 30), "concL", T(0, -28) @ S(1, .62, 1)); m.add(lathe([(43, 0), (0, .4)], 30), "glassG", T(0, -28, 8) @ S(1, .62, 1), m.new_part()); m.add(lathe([(7, 0), (5, 18), (19, 26), (21, 29), (17, 28), (4, 27), (3, 40), (9, 44), (0, 45)], 20), "conc", T(0, -28, 6), m.new_part())
    for a in np.linspace(.2, 6.0, 9): bush(m, r, np.cos(a) * 45, -28 + np.sin(a) * 28, 11, r.uniform(4, 8), ("leafB", "leafA")[r.integers(2)])
    bush(m, r, 0, -28, 32, 13, "leafB"); [bl(m, "flowerP", r.uniform(-12, 12), -18, r.uniform(34, 46), 1.4) for _ in range(6)]
@prop((30, 20))
def patung(m, r):
    B(m, "concL", 0, -11, 0, 34, 22, 6); B(m, "conc", 0, -11, 6, 26, 17, 16); X = T(0, -11, 22); m.add(lathe([(8, 0), (6.5, 12), (7.5, 22), (3, 27), (0, 28)], 14), "conc", X, m.new_part()); bl(m, "conc", 0, -11, 54, 5.2, part=m.new_part())
    tb(m, "conc", [(-6, -11, 44), (-13, -6, 38), (-9, -1, 34)], [2.6, 2.2, 2], 8, m.new_part()); tb(m, "conc", [(6, -11, 44), (14, -10, 52), (16, -10, 64)], [2.6, 2.2, 1.8], 8, m.new_part()); bush(m, r, 16, -10, 64, 5, "leafB"); ivy(m, r, -13, 13, 4, 40, -1.5, 1.2)
@prop((66, 24))
def bedeng(m, r):
    B(m, "wood", 0, -13, 0, 70, 26, 12); B(m, "soil", 0, -13, 12, 64, 20, 1.4)
    for k in range(7): x = -27 + k * 9; bush(m, r, x, -16 + (k % 2) * 7, 13, 5.4, "leafB", 1.1); (bl(m, "redC", x + 2, -8 + (k % 2) * 4, 18, 1.7) if k % 3 == 0 else bl(m, "yellow", x - 1, -9, 20, 1.6))
@prop((66, 24))
def bedeng_mati(m, r): B(m, "wood", 0, -13, 0, 70, 26, 12); B(m, "soil", 0, -13, 12, 64, 20, 1.4); [root(m, r, -28 + k * 8, -14 + (k % 2) * 6, 12, r.uniform(20, 32), 1.3, r.uniform(-.3, .3), "rootD") for k in range(8)]
@prop((36, 20))
def bunga_raksasa(m, r):
    sprawl(m, r, 7, 14, 26, 2.2); root(m, r, 0, -10, 0, 34, 5)
    for k in range(9): a = k * .698; m.add(ball(), "flowerP", T(np.cos(a) * 13, -8 + np.sin(a) * 5, 38 + np.sin(a) * 9) @ R("z", 0) @ R("y", -np.degrees(a)) @ S(10, 3, 5.4), m.new_part())
    bl(m, "spot", 0, -2, 38, 7, 4, 7); bush(m, r, -12, 0, 2, 7, "leafA"); bush(m, r, 13, -2, 2, 6, "leafA")
@prop((60, 30))
def tenda(m, r):
    W, D, H = 66, 40, 34
    for s in (-1, 1): m.add(poly([(s * W / 2, 0, 0), (0, 0, H), (0, -D, H), (s * W / 2, -D, 0)], (s, 0, .8)), "orange" if s > 0 else "tarpB", part=m.new_part())
    m.add(poly([(-W / 2, 0, 0), (W / 2, 0, 0), (0, 0, H)], (0, 1, .1)), "cloth1", part=m.new_part()); m.add(poly([(-10, .6, 0), (10, .6, 0), (0, .6, H - 7)], (0, 1, .1)), "void", part=m.new_part()); [tb(m, "wood", [(s * W / 2, 2, 0), (s * (W / 2 + 9), 7, 0)], .5, 4) for s in (-1, 1)]
@prop((22, 12))
def api_unggun(m, r):
    for k in range(8): a = k * .785; bl(m, "conc", np.cos(a) * 11, -7 + np.sin(a) * 7, 2, 3.2, lo=True, part=m.new_part())
    for a in (20, 80, 140): m.add(box(), "wood", T(0, -7, 4) @ R("z", a) @ S(17, 3, 3), m.new_part())
    for x, h, c in ((-3, 10, "glowO"), (2, 15, "glowO"), (5, 9, "winlit")): m.add(lathe([(3.4, 0), (4, 3), (1.6, h * .7), (0, h)], 10), c, T(x, -6, 5), m.new_part())
@prop((130, 14), box=True)
def gerbang_taman(m, r):
    for s in (-1, 1): B(m, "brick", s * 58, -8, 0, 18, 16, 60); B(m, "concL", s * 58, -8, 60, 23, 20, 5); bush(m, r, s * 58, -6, 65, 9, "leafB"); ivy(m, r, s * 58 - 9, s * 58 + 9, 4, 60, 1, 1.1)
    m.add(tube([(np.cos(a) * 52, -8, 58 + np.sin(a) * 22) for a in np.linspace(0, 3.14, 13)], [2.2] * 13, 8), "frame", part=m.new_part()); B(m, "green", 0, -7, 62, 74, 3, 15); ivy(m, r, -44, 44, 60, 80, -4, .5)
PROPS["gerbang_taman"][1]["texts"] = [("TAMAN KOTA", 0, -5, 69.5, "#fff0c0", dict(size=10, wear=.03, seed=5))]
@prop((34, 16))
def kereta_makanan(m, r): B(m, "yellow", 0, -9, 7, 36, 17, 16); B(m, "redC", 0, .2, 12, 36, .8, 5); awning(m, 0, 46, 44, 18, "tarpR", 6, -10); [tb(m, "wood", [(s * 16, -3, 22), (s * 16, -3, 42)], 1) for s in (-1, 1)]; wheel(m, -11, 0, 6, 6); wheel(m, 11, 0, 6, 6)
@prop(None, shadow=False)
def kaca_dinding(m, r): B(m, "wframe", 0, .4, 4, 58, 2, 56); [B(m, "glassG", -19 + k * 19, 1.4, 6 + j * 18, 16, 1.2, 16) for k in range(3) for j in range(3) if (k + j * 2) % 5 != 3]; ivy(m, r, -28, 28, 4, 60, 2, .5)


# ---------------------------------------------------------------- mal
@prop((70, 34), box=True)
def eskalator(m, r):
    for s in (-1, 1): m.add(poly([(s * 24, 0, 6), (s * 24, 0, 22), (s * 24, -52, 58), (s * 24, -52, 42)], (s, 0, 0)), "win"); tb(m, "rubber", [(s * 25, 2, 18), (s * 25, 0, 24), (s * 25, -52, 60), (s * 25, -56, 58)], 2.4, 8, m.new_part())
    for k in range(10): B(m, "metal", 0, -2 - k * 5.4, 0, 44, 5.4, 4 + k * 4.4); B(m, "black", 0, .1 - k * 5.4, 2 + k * 4.4, 44, 1, 1.4)
    B(m, "steelD", 0, 4, 0, 52, 10, 2.4); ivy(m, r, -24, -8, 4, 26, 3, .9); bush(m, r, 20, 4, 2, 6, "leafB")
@prop((56, 20), box=True)
def etalase(m, r): B(m, "woodL", 0, -11, 0, 58, 22, 8); B(m, "carglass", 0, -11, 8, 56, 20, 34); B(m, "frame", 0, -11, 42, 60, 23, 4); [B(m, "frame", x, .3, 8, 1.6, 1, 34) for x in (-28, 0, 28)]; [B(m, c, x, .2, 9, w, .6, h) for c, x, w, h in (("cloth3", -16, 9, 14), ("cloth2", -4, 7, 10), ("yellow", 13, 11, 8))]
@prop((14, 10))
def manekin(m, r): _manekin(m, r, "cloth3", -12)
@prop((14, 10))
def manekin2(m, r): _manekin(m, r, "cloth2", 10)
def _manekin(m, r, c, tilt):
    B(m, "frame", 0, -6, 0, 16, 11, 2.4); tb(m, "metal", [(0, -6, 2), (0, -6, 16)], 1.2); m.add(lathe([(6, 0), (5, 8), (6.4, 18), (3, 23), (0, 24)], 12), c, T(0, -6, 15) @ S(1, .7, 1), m.new_part()); bl(m, "skinM", 0, -6, 46, 4.4, 4.2, 5.4, m.new_part())
    tb(m, "skinM", [(-6, -6, 35), (-11, -4, 28), (-10, 0, 21)], 1.7, 7, m.new_part()); tb(m, "skinM", [(6, -6, 35), (12, -5, 38), (14, -4, 46)], 1.7, 7, m.new_part())
@prop((58, 22))
def meja_makan(m, r): [m.add(cyl(), "steelD", T(x, -11, 0) @ S(2, 2, 17), m.new_part()) for x in (0,)]; m.add(cyl(), "whiteC", T(0, -11, 17) @ S(18, 12, 2.4), m.new_part()); [(B(m, "redC", s * 25, -11, 9, 11, 10, 2), B(m, "steelD", s * 25, -11, 0, 2, 2, 9), B(m, "redC", s * 30, -11, 10, 2, 10, 12)) for s in (-1, 1)]; B(m, "food1", 5, -9, 19.6, 4, 4, 5); bush(m, r, -4, -12, 19, 4, "leafB")
@prop((76, 20), box=True)
def kios(m, r): B(m, "woodL", 0, -11, 0, 78, 22, 24); B(m, "yellow", 0, .3, 6, 78, .8, 10); B(m, "concL", 0, -11, 24, 80, 24, 2.4); [B(m, "frame", s * 37, -19, 26, 3, 3, 28) for s in (-1, 1)]; B(m, "tarpR", 0, -14, 53, 86, 18, 3); B(m, "black", -20, -13, 26.4, 16, 12, 9); m.add(lathe([(6, 0), (7, 9), (0, 9)], 12), "zinc", T(8, -10, 26.4), m.new_part()); B(m, "food2", 26, -9, 26.4, 6, 6, 8)
@prop(None, shadow=False)
def papan_neon(m, r): B(m, "black", 0, .6, 34, 68, 2, 20); [B(m, "neonP", x, 2, z, w, 1, h) for x, z, w, h in ((0, 35.6, 64, 1.4), (0, 51, 64, 1.4), (-31.4, 36, 1.4, 16), (31.4, 36, 1.4, 16))]
PROPS["papan_neon"][1]["texts"] = [("PASAR MALAM", 0, 3.4, 44, "#a8ecff", dict(size=10, wear=.01, seed=5))]
@prop(None, shadow=False)
def rolling(m, r): B(m, "frame", 0, .5, 0, 64, 2, 58); B(m, "shutter", 0, 1.6, 0, 60, 1.6, 52); B(m, "yellow", 0, 2, 50, 62, 2, 6); ivy(m, r, 6, 32, 10, 58, 2.6, .7)
@prop(None, shadow=False)
def sekat_kayu(m, r): [m.add(box(), "plankv", T(-24 + k * 8, 1.4, 0) @ R("y", r.uniform(-4, 4)) @ S(7, 2, r.uniform(44, 54))) for k in range(7)]; [m.add(box(), "wood", T(0, 3, z) @ R("y", a) @ S(60, 2, 5)) for z, a in ((14, 4), (36, -5))]


# ---------------------------------------------------------------- HELIX
def _tank(m, r, state):
    m.add(cyl(), "ceramB", T(0, -12) @ S(16, 13, 9), m.new_part()); m.add(cyl(), "hazard" if state == "x" else "joint", T(0, -12, 9) @ S(14, 11, 2), m.new_part())
    if state == "x": [m.add(poly([(np.cos(a) * 12, -12 + np.sin(a) * 9, 11), (np.cos(a + .5) * 12, -12 + np.sin(a + .5) * 9, 11), (np.cos(a + .25) * 12, -12 + np.sin(a + .25) * 9, 11 + r.uniform(8, 24))], (np.cos(a), np.sin(a), .1)), "glassG", part=m.new_part()) for a in np.arange(0, 6.2, .55)]; root(m, r, 2, -10, 10, 40, 2.6, .3); bush(m, r, 8, 0, 2, 8, "leafB")
    else: m.add(cyl(), "tube", T(0, -12, 11) @ S(12, 9.5, 38), m.new_part()); (_seed(m, r) if state == "o" else None)
    m.add(cyl(), "ceramB", T(0, -12, 49) @ S(15, 12, 8), m.new_part()); tb(m, "black", [(0, -14, 57), (0, -18, 66)], 2.4); B(m, "ledR" if state == "x" else "ledG", 0, 1.4, 3, 8, 1, 2.4)
def _seed(m, r): root(m, r, 0, -2, 13, 30, 1.6, 0, "rootD"); bush(m, r, 0, -2, 28, 6, "leafA"); bl(m, "spot", 0, .6, 32, 2.2)
@prop((30, 20))
def tabung(m, r): _tank(m, r, "o")
@prop((30, 20))
def tabung_pecah(m, r): _tank(m, r, "x")
@prop((40, 18), box=True)
def server(m, r):
    B(m, "black", 0, -10, 0, 42, 19, 60); B(m, "joint", 0, .1, 3, 38, .8, 54)
    for k in range(8): B(m, "steelD", 0, .8, 5 + k * 6.6, 35, 1, 4.8); [B(m, r.choice(["ledG", "glow", "ledG", "black"]), -14 + j * 4, 1.6, 6.6 + k * 6.6, 2, .6, 1.6) for j in range(5) if r.random() < .8]; B(m, "void", 9, 1.6, 6 + k * 6.6, 12, .5, 2.6)
@prop((40, 18), box=True)
def server_mati(m, r): B(m, "black", 0, -10, 0, 42, 19, 60); B(m, "joint", 0, .1, 3, 38, .8, 54); [B(m, "steelD", r.uniform(-1, 1), .8, 5 + k * 6.6, 35, 1, 4.8) for k in range(8) if k not in (2, 5)]; ivy(m, r, -20, 20, 0, 60, 1.6, 1.3); [tb(m, c, [(x, 1, 38), (x + 3, 5, 22), (x + 9, 6, 2)], .8, 5) for x, c in ((-6, "redC"), (2, "blueC"))]
@prop((36, 24))
def lengan(m, r):
    m.add(cyl(), "steelD", T(0, -13) @ S(17, 12, 7), m.new_part()); m.add(cyl(), "yellow", T(0, -13, 7) @ S(11, 9, 9), m.new_part()); P = [(0, -13, 16), (-10, -13, 48), (22, -8, 62), (30, -4, 40)]
    for a, b, w in zip(P[:-1], P[1:], (5.5, 4.4, 3.2)): tb(m, "yellow", [a, b], w, 10, m.new_part())
    for p in P[:-1]: bl(m, "joint", *p, 6.4, part=m.new_part())
    for s in (-1, 1): tb(m, "metal", [(30, -4, 40), (30 + s * 5, -4, 35), (30 + s * 3, -4, 28)], 1.5, 6, m.new_part())
@prop((96, 24))
def konveyor(m, r): [B(m, "steelD", x, -13, 0, 5, 22, 13) for x in (-42, 0, 42)]; B(m, "rubber", 0, -13, 13, 98, 24, 3); B(m, "hazard", 0, .1, 12, 98, 1.6, 5); [B(m, "black", -45 + k * 10, -13, 16, 1.4, 22, .5) for k in range(10)]; m.add(box(), "ceram", T(-22, -13, 16.4) @ R("z", 14) @ S(18, 12, 10)); bl(m, "glowR", -22, -5, 22, 2); m.add(ball(), "ceram", T(22, -12, 21) @ S(8, 7, 6), m.new_part()); tb(m, "joint", [(22, -10, 21), (32, -6, 18)], 2)
@prop((50, 24))
def meja_lab(m, r):
    B(m, "ceramP", 0, -13, 0, 54, 24, 20); B(m, "joint", 0, -13, 20, 56, 26, 2); m.add(cyl(), "tube", T(-17, -11, 22) @ S(4, 4, 11), m.new_part()); m.add(cyl(), "glassG", T(-7, -9, 22) @ S(3, 3, 7), m.new_part()); B(m, "black", 13, -15, 22, 20, 4, 15); B(m, "screenC", 13, -12.8, 24, 17, .6, 11); B(m, "cloth1", 6, -5, 22, 12, 8, .8); bush(m, r, -17, -11, 32, 3.4, "leafB")
@prop((40, 22), box=True)
def kapsul(m, r): m.add(cyl(), "ceramP", T(0, -13) @ S(20, 12, 8), m.new_part()); m.add(lathe([(17, 0), (18, 20), (16, 42), (9, 52), (0, 54)], 20), "ceramP", T(0, -13, 8) @ S(1, .66, 1), m.new_part()); m.add(lathe([(12, 0), (12.6, 16), (10, 30), (0, 34)], 16), "glassG", T(0, -7, 16) @ S(1, .66, 1), m.new_part()); B(m, "glow", 0, 1, 10, 14, 1, 2)
@prop((120, 50))
def inti_helix(m, r):
    m.add(lathe([(62, 0), (60, 7), (50, 10), (44, 16), (0, 17)], 34), "ceramP", T(0, -28) @ S(1, .56, 1), m.new_part()); m.add(cyl(), "joint", T(0, -28, 17) @ S(30, 18, 10), m.new_part()); m.add(cyl(), "tube", T(0, -28, 27) @ S(20, 13, 74), m.new_part())
    for z in (42, 62, 82): m.add(cyl(), "ceramB", T(0, -28, z) @ S(23, 15, 5), m.new_part())
    m.add(lathe([(30, 0), (32, 8), (20, 20), (0, 22)], 26), "ceramP", T(0, -28, 100) @ S(1, .62, 1), m.new_part())
    for k in range(7): a = .3 + k * .42; tb(m, "black", [(np.cos(a) * 26, -28 + np.sin(a) * 15, 104), (np.cos(a) * 44, -28 + np.sin(a) * 26, 66), (np.cos(a) * 56, -28 + np.sin(a) * 31, 6)], 2.2, 7, m.new_part())
    for x in (-30, -36, 34, 28): root(m, r, x, -10, 6, r.uniform(50, 92), 3.4, -x * .004); bush(m, r, x, -8, 20 + abs(x), 6, "leafB")
    ivy(m, r, -20, 20, 26, 60, -12, .7)
@prop((30, 20))
def kursi_ibu(m, r):
    B(m, "ceramB", 0, -11, 0, 30, 20, 6); B(m, "ceramP", 0, -10, 6, 20, 16, 11); m.add(box(), "ceramP", T(0, -18, 14) @ R("x", 12) @ S(21, 5, 34)); B(m, "leather", 0, -9, 17, 16, 13, 2.4); [B(m, "joint", s * 11, -9, 17, 4, 15, 7) for s in (-1, 1)]; m.add(tube([(np.cos(a) * 11, -14, 48 + np.sin(a) * 7) for a in np.linspace(-.3, 3.44, 11)], [1.5] * 11, 7), "glow", part=m.new_part())
    [tb(m, "black", [(x, -18, 50), (x * 2, -20, 58), (x * 3, -22, 64)], 1.2, 5) for x in (-5, 0, 5)]; bush(m, r, -13, -3, 4, 5, "leafB"); B(m, "scarf", 6, -4, 19.6, 9, 4, 1.6)
@prop(None, shadow=False)
def jendela_helix(m, r): B(m, "ceramB", 0, .4, 14, 70, 2, 40); B(m, "tube", 0, 1.5, 18, 64, 1, 32); [B(m, "ceramB", x, 2.2, 18, 2.6, 1, 32) for x in (-16, 16)]; [root(m, r, x, 3, 18, r.uniform(28, 44), 1.4, r.uniform(-.2, .2), "rootD") for x in (-24, -4, 8, 25)]
@prop(None, shadow=False)
def panel_helix(m, r): B(m, "ceramB", 0, .5, 18, 34, 2, 30); B(m, "screenC", 0, 1.6, 26, 28, 1, 18); [B(m, "joint", 0, 2.2, 28 + k * 4, 22 - k * 4, .6, 1.2) for k in range(4)]; B(m, "glow", 0, 1.8, 20, 24, 1, 2)
@prop(None, shadow=False)
def pipa_dinding(m, r): [tb(m, c, [(-32, 2, z), (32, 2, z)], w, 8) for c, z, w in (("rusty", 52, 2.6), ("steelD", 46, 1.8), ("blue", 40, 1.4))]; [B(m, "frame", x, 1.4, 38, 3, 4, 17) for x in (-22, 4, 25)]; tb(m, "rusty", [(12, 2, 52), (12, 3, 20), (18, 3, 12)], 2, 8)


# ---------------------------------------------------------------- rumah aman dan akhir cerita
@prop((18, 14))
def kursi_raka(m, r): _chair(m, r, True)
@prop((18, 14))
def kursi_kosong(m, r): _chair(m, r, False)
def _chair(m, r, coat):
    for x in (-7, 7): tb(m, "wood", [(x, -2, 0), (x, -3, 14)], 1.3); tb(m, "wood", [(x, -14, 0), (x, -15, 32)], 1.3)
    B(m, "woodL", 0, -8, 14, 18, 14, 2.4); [B(m, "woodL", 0, -15, z, 15, 1.6, 4) for z in (20, 27)]
    if coat: m.add(box(), "olive", T(0, -13.4, 17) @ S(20, 4, 15), m.new_part()); B(m, "olive", -9, -12, 9, 4, 4, 18); B(m, "olive", 9, -12, 9, 4, 4, 18); B(m, "orange", 0, -11, 26, 18, 1.4, 2.4)
@prop((36, 16))
def rak_obat(m, r): B(m, "whiteC", 0, -9, 0, 38, 17, 48); B(m, "redC", 0, .2, 38, 10, .8, 3); B(m, "redC", 0, .2, 34.6, 3, .9, 10); [B(m, "win", 0, .2, 4 + k * 14, 34, .8, 11) for k in range(2)]; [B(m, r.choice(["food2", "food3", "redC", "whiteC"]), -13 + j * 5, .9, 5 + k * 14, 3.4, .6, r.uniform(5, 9)) for k in range(2) for j in range(6)]
@prop((46, 18))
def meja_riset(m, r): B(m, "woodL", 0, -11, 18, 50, 22, 3); [B(m, "wood", x, -11, 0, 4, 18, 18) for x in (-21, 21)]; B(m, "black", -12, -15, 21, 18, 4, 14); B(m, "screenC", -12, -12.8, 23, 15, .6, 10); m.add(cyl(), "tube", T(10, -12, 21) @ S(4.6, 4.6, 14), m.new_part()); root(m, r, 10, -6, 22, 33, 1, 0, "rootD"); B(m, "cloth1", 18, -5, 21, 10, 7, .7); B(m, "cardb", 0, -4, 21, 9, 7, 1.4)
@prop((44, 8))
def papan_misi(m, r):
    [tb(m, "wood", [(x, -4, 0), (x, -4, 44)], 1.8) for x in (-20, 20)]; B(m, "wood", 0, -4, 16, 48, 3, 28); B(m, "cardb", 0, -2, 18, 43, 1, 24); [m.add(box(), c, T(x, -1, z) @ R("y", a) @ S(9, .8, 9)) for c, x, z, a in (("cloth1", -13, 29, 5), ("cloth1", 1, 27, -6), ("food2", 13, 30, 4), ("cloth1", -9, 19, -4), ("yellow", 9, 19, 7))]; tb(m, "redC", [(-13, .4, 37), (1, .6, 34), (13, .4, 38)], .5, 4)
@prop((70, 14), box=True)
def barikade(m, r): [m.add(box(), ("plankv", "zinc", "wood")[k % 3], T(-28 + k * 9.5, -7 + (k % 2) * 3, 0) @ R("y", r.uniform(-5, 5)) @ S(9, 4, r.uniform(26, 38))) for k in range(7)]; [m.add(box(), "wood", T(0, -1, z) @ R("y", a) @ S(72, 3, 5)) for z, a in ((9, 2), (22, -3))]; [tb(m, "metal", [(-30 + k * 12, 0, 24), (-31 + k * 12, 9, 28)], [1.4, .2], 6) for k in range(6)]
@prop((30, 12))
def makam(m, r):
    for k in range(9): a = k * .698; bl(m, "conc", np.cos(a) * 16, -8 + np.sin(a) * 8, 2, 3.4, lo=True, part=m.new_part())
    bl(m, "soil", 0, -8, 1, 14, 7, 5); tb(m, "wood", [(0, -13, 0), (0, -13, 30)], 2); tb(m, "wood", [(-9, -13, 23), (9, -13, 23)], 1.8); B(m, "scarf", 0, -11, 19, 6, 3, 8); [bl(m, c, x, 1, 5, 1.6) for x, c in ((-8, "flowerW"), (-4, "flowerP"), (5, "flowerW"), (9, "yellow"))]; bush(m, r, -6, 0, 0, 4, "leafB"); bush(m, r, 7, 0, 0, 4, "leafB")
@prop(None, shadow=False)
def foto17(m, r): B(m, "wood", 0, .4, 20, 60, 1.4, 32); B(m, "cardb", 0, 1.2, 22, 56, .8, 28); [(m.add(box(), "cloth1", T(-23 + (k % 6) * 9.2, 2, 24 + (k // 6) * 9) @ R("y", r.uniform(-6, 6)) @ S(7, .8, 7.4)), B(m, ("food2", "cloth3", "cloth2", "food3")[k % 4], -23 + (k % 6) * 9.2, 2.8, 26 + (k // 6) * 9, 5, .5, 4)) for k in range(17)]
@prop(None, shadow=False)
def pohon_muda(m, r): root(m, r, 0, -6, 0, 26, 2.2, .04); bush(m, r, 1, -5, 24, 10, "leafB"); bush(m, r, -5, -4, 18, 6, "leafB"); [bl(m, "flowerW", x, 2, z, 1.4) for x, z in ((-5, 24), (4, 30), (7, 22))]; bush(m, r, -4, -2, 0, 4, "grassb")
@prop(None)
def lentera(m, r): m.add(cyl(), "frame", T(0, -4) @ S(4, 4, 2), m.new_part()); m.add(cyl(), "winlit", T(0, -4, 2) @ S(3.2, 3.2, 7), m.new_part()); m.add(lathe([(4, 0), (2, 3), (0, 3.4)], 12), "frame", T(0, -4, 9), m.new_part()); tb(m, "frame", [(-3, -4, 12), (0, -4, 16), (3, -4, 12)], .6, 5)


# ---------------------------------------------------------------- bangunan taman
def _mal(r):
    m = Mesh(); W, D, H = 300, 90, 104; B(m, "wallB", 0, -D / 2, 0, W, D, H); buildings.flat_roof(m, W, D, H, r, "wallB"); B(m, "concL", 0, 2, 44, W + 4, 6, 6)
    for x in (-110, -66, 66, 110): B(m, "frame", x, .6, 6, 38, 2, 36); B(m, "win", x, 1.6, 8, 34, 1.4, 32); [B(m, "frame", x + q, 2.2, 8, 1.6, 1, 32) for q in (-9, 9)]
    for x in np.arange(-126, 127, 36): window(m, r, x, 62, 24, 26, state=r.choice(["ok", "broken", "ok"]))
    door(m, 0, 60, 40, glass=True, frame="frame"); awning(m, 0, 58, 86, 22, "tarpR", 6); B(m, "black", 0, 1.4, 64, 128, 3, 26); [B(m, "neonP", 0, 3, z, 122, 1, 1.6) for z in (66, 87)]
    ivy(m, r, -W / 2, -80, 0, H, 1.6, .9); ivy(m, r, 90, W / 2, 20, H, 1.6, 1.0); ivy(m, r, -40, 30, 90, H + 6, 2, .7)
    return buildings._b(m, (W, D), texts=[("MAL MELATI", 0, 4.6, 77.5, "#ffd8ec", dict(size=20, wear=.02, seed=4))])
def _kaca(r):
    m = Mesh(); W, D, H = 230, 100, 62; B(m, "brick", 0, -D / 2, 0, W, D, 13)
    P = [(-W / 2, H), (-W / 4, H + 30), (0, H + 42), (W / 4, H + 30), (W / 2, H)]
    for k in range(9): x0 = -W / 2 + k * W / 9; x1 = x0 + W / 9; (B(m, "glassG", (x0 + x1) / 2, -2, 13, W / 9 - 3, 2, H - 14) if k != 4 and k != 6 else B(m, "void", (x0 + x1) / 2, -3, 13, W / 9 - 3, 2, H - 14))
    for (x0, z0), (x1, z1) in zip(P[:-1], P[1:]):
        m.add(poly([(x0, 0, z0), (x1, 0, z1), (x1, -D, z1), (x0, -D, z0)], (-(z1 - z0), 0, x1 - x0)), "glassG", part=m.new_part()); m.add(poly([(x0, 0, H), (x1, 0, H), (x1, 0, z1), (x0, 0, z0)], (0, 1, .1)), "glassG", part=m.new_part())
        for y in (0, -D / 3, -D * 2 / 3, -D): tb(m, "wframe", [(x0, y, z0 + .6), (x1, y, z1 + .6)], 1.4, 6)
    for x in np.arange(-W / 2, W / 2 + 1, W / 9): B(m, "wframe", x, -.6, 0, 3, 3, H)
    B(m, "wframe", 0, 0, H - 2, W + 4, 4, 4); door(m, 0, 40, 48, frame="wframe", glass=True)
    for x, z in ((-70, H + 24), (54, H + 34), (90, H + 14)): bush(m, r, x, -40, z, 17, "leafB"); root(m, r, x + 8, -20, z - 24, z + 10, 4, .2)
    ivy(m, r, -W / 2, -30, 6, H + 12, 1.4, 1.3); ivy(m, r, 40, W / 2, 10, H + 20, 1.4, 1.2); [bl(m, "flowerP", r.uniform(-100, 100), 3, r.uniform(20, 70), 2) for _ in range(12)]
    return buildings._b(m, (W, D), texts=[])
def _helix(r):
    m = Mesh(); W, D, H = 260, 96, 150; B(m, "ceramP", 0, -D / 2, 0, W, D, 60); B(m, "ceramP", 0, -D / 2 - 6, 60, W - 70, D - 24, H - 60)
    for z in (24, 46): B(m, "glow", 0, .6, z, W - 10, 1, 1.6)
    for x in np.arange(-84, 85, 24): B(m, "win", x, -17.4, 72, 16, 1.4, 62); B(m, "joint", x, -17, 100, 16, 1.4, 2)
    for s in (-1, 1): B(m, "joint", s * 62, 1, 0, 40, 3, 58); B(m, "ceramB", s * 62, 2.6, 4, 32, 2, 48); B(m, "ledR", s * 62, 4, 40, 18, 1, 3)
    B(m, "ceramB", 0, 3, 0, 72, 7, 62); B(m, "joint", 0, 6, 0, 62, 2, 56); B(m, "void", 0, 7, 0, 54, 1.4, 52); B(m, "black", 0, 7, 59, 86, 16, 16); B(m, "glow", 0, 15.4, 60, 80, 1, 1.6)
    m.add(tube([(np.cos(a) * 17, -15, 122 + np.sin(a) * 17) for a in np.linspace(0, 6.283, 25)], [2.4] * 25, 8), "glow", part=m.new_part()); m.add(tube([(np.sin(z * .4) * 8, -14, 108 + z) for z in np.linspace(0, 28, 15)], [1.8] * 15, 7), "glowR", part=m.new_part())
    for x in (-118, -104, 100, 116): root(m, r, x, 2, 0, r.uniform(70, 120), 6, -x * .001); bush(m, r, x, 4, 40, 12, "leafB")
    ivy(m, r, -W / 2, -90, 0, 60, 2, 1.1); ivy(m, r, 84, W / 2, 0, 60, 2, 1.1); ivy(m, r, 20, 95, 60, H, -15, .7)
    return buildings._b(m, (W, D), texts=[("HELIX", 0, 16.6, 68.5, "#bff8ee", dict(size=20, wear=.0, seed=4))])
def _rs(r):
    m = Mesh(); W, D, H = 224, 88, 112; B(m, "wallC", 0, -D / 2, 0, W, D, H); buildings.flat_roof(m, W, D, H, r, "wallC"); B(m, "concL", 0, 2, 50, W + 4, 6, 6); B(m, "concL", 0, 1, 0, W + 2, 3, 6)
    for x in (-88, -54, 54, 88):
        for z in (14, 66): window(m, r, x, z, 24, 26, state=r.choice(["ok", "broken"]))
    [window(m, r, x, 66, 20, 26, state="broken") for x in (-20, 20)]
    B(m, "black", 0, 5, 0, 60, 4, 48); B(m, "void", 0, 7, 0, 46, 1.4, 42); B(m, "whiteC", 0, 14, 47, 78, 26, 6); B(m, "redC", 0, 27.4, 48, 78, .8, 3); [tb(m, "metal", [(x, 25, 0), (x, 25, 48)], 1.8) for x in (-35, 35)]
    B(m, "whiteC", 0, 3, 96, 26, 2, 26); B(m, "redC", 0, 4.4, 106, 20, 1, 6); B(m, "redC", 0, 4.4, 99, 6, 1, 20)
    [(m.add(box(), "yellow", T(0, 8.4, z) @ R("y", a) @ S(54, 1, 4)), m.add(box(), "black", T(0, 8.8, z) @ R("y", a) @ S(52, .6, 1))) for z, a in ((14, 17), (30, -13))]
    ivy(m, r, -W / 2, -64, 0, H + 4, 1.6, 1.2); ivy(m, r, 62, W / 2, 30, H + 6, 1.6, 1.0); [root(m, r, x, 3, 0, r.uniform(50, 96), 5, -x * .001) for x in (-100, -72, 74, 104)]; [bush(m, r, x, 6, 0, 9, "leafB") for x in (-98, -66, 70, 100)]
    return buildings._b(m, (W, D), texts=[("RS KARANTINA", 0, 28.6, 52, "#ffdede", dict(size=9, wear=.05, seed=9))])
buildings.BUILD.update(mal=_mal, rumah_kaca=_kaca, helix=_helix, rumah_sakit=_rs)


# ---------------------------------------------------------------- rumah sakit karantina, reaktor, dan rumah yang jatuh
@prop((22, 34))
def ranjang_rs(m, r): [tb(m, "metal", [(x, y, 0), (x, y, 12)], 1.1) for x in (-10, 10) for y in (-3, -33)]; B(m, "metal", 0, -18, 11, 24, 38, 2); B(m, "mattress", 0, -18, 13, 21, 35, 4); m.add(box(), "cloth1", T(0, -11, 15) @ S(22, 21, 3)); m.add(ball(), "cloth1", T(0, -31, 18) @ S(8, 4, 2.6), m.new_part()); [tb(m, "metal", [(x, -37, 10), (x, -37, 25)], 1) for x in (-10, 10)]; tb(m, "metal", [(-10, -37, 25), (10, -37, 25)], 1)
@prop((14, 22))
def ranjang_kecil(m, r): [tb(m, "metal", [(x, y, 0), (x, y, 14)], .9) for x in (-7, 7) for y in (-2, -22)]; B(m, "metal", 0, -12, 9, 16, 24, 1.6); B(m, "mattress", 0, -12, 10.6, 13, 21, 3); m.add(box(), "cloth3", T(0, -8, 13) @ S(14, 12, 2)); B(m, "cardb", 0, .6, 8, 8, .8, 5); tb(m, "redC", [(-3, 1.4, 12.4), (3, 1.4, 8.6)], .6, 4)
@prop((8, 8))
def infus(m, r): tb(m, "metal", [(0, -4, 0), (0, -4, 46)], .9); tb(m, "metal", [(-6, -4, 46), (6, -4, 46)], .8); m.add(ball(), "glassG", T(-5, -3, 38) @ S(3, 2, 5)); tb(m, "whiteC", [(-5, -2, 33), (-7, 1, 20), (-3, 3, 9)], .5, 4); [tb(m, "metal", [(0, -4, 1.4), (np.cos(a) * 7, -4 + np.sin(a) * 5, .6)], .8, 5) for a in (.5, 2.6, 4.7)]
@prop((52, 6))
def tirai(m, r): tb(m, "metal", [(-27, -3, 52), (27, -3, 52)], .9); [m.add(cyl(), "cloth1" if k % 2 else "concL", T(-24 + k * 6, -3 + (k % 2), 6 + (k * 7 % 5)) @ S(3.4, 2, 45 - (k * 7 % 5)), m.new_part()) for k in range(9) if k not in (5,)]; tb(m, "redC", [(-12, .6, 30), (-9, .8, 24)], .8, 4)
@prop((86, 34), shadow=False)
def lubang(m, r):
    m.add(cyl(), "void", T(0, -17, .1) @ S(46, 21, .5)); [m.add(box(), r.choice(["conc", "concL", "ceramP"]), T(np.cos(a) * 46, -17 + np.sin(a) * 21, 0) @ R("z", r.uniform(0, 90)) @ R("y", r.uniform(-20, 20)) @ S(r.uniform(8, 15), r.uniform(5, 9), r.uniform(2, 6)), m.new_part()) for a in np.linspace(0, 6, 13)]
    for x, h in ((-30, 34), (-12, 52), (9, 40), (27, 58)): tb(m, "black", [(x * .5, -17, -4), (x * .8, -15, h * .5), (x * 1.1, -12, h * .85), (x * 1.3 + 3, -8, h * .6)], [3.4, 2.6, 1.6, .6], 9); bl(m, "ledR", x * 1.3 + 3, -7.6, h * .6, 1)
@prop((26, 16))
def panci_sup(m, r): B(m, "wood", 0, -8, 0, 28, 16, 3); m.add(cyl(), "metal", T(0, -8, 3) @ S(9, 9, 10), m.new_part()); m.add(cyl(), "food2", T(0, -8, 12.4) @ S(8, 8, .8), m.new_part()); tb(m, "metal", [(-9, -8, 11), (-13, -8, 11)], 1.4); tb(m, "metal", [(9, -8, 11), (13, -8, 11)], 1.4); tb(m, "woodL", [(3, -8, 11), (9, -10, 24)], .9)
@prop((60, 60))
def tabung_reaktor(m, r):
    m.add(cyl(), "black", T(0, -30) @ S(34, 34, 10), m.new_part()); m.add(cyl(), "frame", T(0, -30, 10) @ S(29, 29, 5), m.new_part()); m.add(cyl(), "glowR", T(0, -30, 15) @ S(16, 16, 92), m.new_part()); m.add(cyl(), "black", T(0, -30, 107) @ S(30, 30, 12), m.new_part())
    for a in np.linspace(.4, 5.9, 6): tb(m, "frame", [(np.cos(a) * 25, -30 + np.sin(a) * 25, 12), (np.cos(a) * 25, -30 + np.sin(a) * 25, 108)], 2)
    for k in range(7): a = k * .9; tb(m, "void", [(np.cos(a) * 52, -26 + np.sin(a) * 38, 0), (np.cos(a + .3) * 32, -28 + np.sin(a + .3) * 28, 26), (np.cos(a + .9) * 22, -30 + np.sin(a + .9) * 22, 62), (np.cos(a + 1.5) * 20, -30 + np.sin(a + 1.5) * 20, 90)], [4.4, 3.4, 2.4, 1], 12)


if __name__ == "__main__":
    import sys
    from render import contact
    from multiprocessing import Pool
    names = sys.argv[2].split(",") if len(sys.argv) > 2 else [n for n, (f, o) in PROPS.items() if f.__module__ in ("__main__", "props2")]
    fs = []
    for n in names:
        im, ax, ay, d = (buildings if n in buildings.BUILD else sys.modules["__main__"] if False else __import__("props")).make(n) if n in buildings.BUILD or n in __import__("props").PROPS else (None,) * 4
        if im is None: continue
        fn = f"{sys.argv[1]}/q_{n}.png"; Image.fromarray(im, "RGBA").save(fn); fs.append(fn)
    print(len(fs), " ".join(fs))
