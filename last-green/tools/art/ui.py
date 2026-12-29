"""Seni antarmuka LAST GREEN: panel 9-patch, tombol, bar, ikon 16x16, tombol sentuh, ikon HELIX, logo, ikon aplikasi."""
import os
from PIL import Image, ImageDraw, ImageFont
from render import hexc, fbm, render, Mesh, T, R, S, ball, tube, lathe, cyl, box
from vfx import cv, grid, glyph, BAY
import numpy as np

K = "#12141d"; BG = "#16141c"; BG2 = "#201c27"; ED = "#4b3c49"; HI = "#8c6f7a"; AC = "#b52a36"; AH = "#f0705e"; AD = "#64141f"; GR = "#5aa84a"; GH = "#a8dc6a"; GD = "#2f6b3a"; CREAM = "#f3ead2"; AMB = "#f0a93a"; RED = "#d23a45"
FONT = os.path.join(os.path.dirname(__file__), "Jersey10-Regular.ttf")
C = lambda h, a=255: (*hexc(h).astype(int), a)


def rr(w, h, r):
    """Jarak ke dalam persegi bersudut potong (piksel)."""
    x, y = grid(w, h); dx = np.minimum(x, w - x); dy = np.minimum(y, h - y); return np.minimum(np.minimum(dx, dy), (dx + dy - r) * .75)


def frame9(w, h, r, layers, a=255):
    o = cv(w, h); d = rr(w, h, r)
    for t, c in layers: m = d > t; o[m] = C(c, a if c in (BG, BG2) else 255)
    return o


def sprout(o, x, y, f=1):
    for j, r in enumerate(["..hh...", ".hggh..", ".hggd.h", "..gd.hg", "...dggd", "...dd..", "...d..."]):
        for i, c in enumerate(r):
            if c != ".": X = x + (i if f > 0 else 6 - i); o[y + j, X] = C({"h": GH, "g": GR, "d": GD}[c])


def panels():
    P = {}
    p = frame9(48, 48, 5, [(0, K), (1, ED), (2, HI), (3, ED), (4, K), (5, BG)], 244)
    for sx, sy in ((3, 3), (41, 3), (3, 41), (41, 41)): p[sy + 1:sy + 3, sx + 1:sx + 3] = C(AMB)
    P["panel"] = p
    p = frame9(48, 48, 5, [(0, K), (1, ED), (2, K), (3, BG)], 236); P["panel_tipis"] = p
    p = frame9(48, 48, 5, [(0, K), (1, "#3a2f3c"), (2, BG2)], 255); P["kartu"] = p
    p = frame9(48, 48, 5, [(0, K), (1, AH), (2, AC), (3, "#3a1a24")], 255); P["kartu_pilih"] = p
    p = frame9(64, 48, 7, [(0, K), (1, HI), (2, ED), (3, K), (4, "#121018")], 248); sprout(p, 3, 1); sprout(p, 54, 1, -1); P["dialog"] = p
    p = frame9(48, 24, 9, [(0, K), (1, AH), (2, AD)]); p[12:22, 3:45][p[12:22, 3:45, 1] == int(hexc(AD)[1])] = C("#5a1420"); P["nama"] = p
    for n, e, t, b in (("normal", HI, "#332a38", "#282130"), ("hover", CREAM, "#4a3a4a", "#3a2d3c"), ("tekan", AH, "#5a1822", "#6e1e2a"), ("mati", "#332c36", "#1c1922", "#18161e"), ("utama", AH, "#9c2430", "#7a1a26"), ("utama_tekan", CREAM, "#5a121c", "#7a1a26")):
        o = frame9(32, 24, 5, [(0, K), (1, e), (2, t)]); d = rr(32, 24, 5); m = (d > 2) & (grid(32, 24)[1] > 13); o[m] = C(b); m = (d > 1) & (d <= 2.2) & (grid(32, 24)[1] > 20); o[m] = C(ED if n not in ("utama", "tekan") else AD); P["tombol_" + n] = o
    P["fokus"] = frame9(32, 24, 5, [(0, AMB), (1, K)]); d = rr(32, 24, 5); P["fokus"][d > 2] = 0
    for n, e, t in (("slot", "#43374a", "#141119"), ("slot_pilih", AH, "#3a1620"), ("slot_kosong", "#2a2430", "#110f16")): o = frame9(32, 32, 4, [(0, K), (1, e), (2, t)]); d = rr(32, 32, 4); m = (d > 2) & (d < 3.2) & (grid(32, 32)[1] < 16); o[m] = C("#0b0a10"); P[n] = o
    # bar
    P["bar"] = frame9(24, 10, 3, [(0, K), (1, "#0c0a10")]); o = P["bar"]; o[1, 3:21] = C("#2a2430")
    for n, a, b, c in (("merah", "#ff8a7a", "#e2433f", "#9c2438"), ("hijau", "#d6f58a", "#7cc24a", "#3f8a42"), ("jingga", "#ffd98a", "#f0a93a", "#b8652a"), ("biru", "#a8ecf5", "#4fb4d8", "#2f6fa8"), ("putih", "#ffffff", "#f3ead2", "#c8bfae")): o = cv(8, 6); o[0:1] = C(a); o[1:4] = C(b); o[4:] = C(c); P["isi_" + n] = o
    P["geser"] = frame9(24, 8, 3, [(0, K), (1, "#0c0a10")]); P["geser_isi"] = frame9(24, 8, 3, [(0, K), (1, AC)]); P["geser_knob"] = frame9(12, 16, 3, [(0, K), (1, CREAM), (2, "#c8bfae")]); P["geser_knob"][3:13, 5:7] = C(ED)
    P["cek_off"] = frame9(16, 16, 3, [(0, K), (1, ED), (2, "#141119")]); o = frame9(16, 16, 3, [(0, K), (1, GH), (2, GD)])
    for x, y in ((4, 8), (5, 9), (6, 10), (7, 9), (8, 8), (9, 7), (10, 6), (11, 5)): o[y:y + 2, x] = C(CREAM)
    P["cek_on"] = o; o = cv(9, 9); [o.__setitem__((slice(k, 9 - k), k + 2), C(CREAM)) for k in range(5)]; P["panah"] = o; o2 = cv(9, 9); [o2.__setitem__((k + 2, slice(k, 9 - k)), C(CREAM)) for k in range(5)]; P["lanjut"] = o2
    # penanda tujuan di dunia & layar
    o = cv(15, 17); x, y = grid(15, 17); d = np.abs(x - 7.5) + np.abs(y - 7.5) * .9; o[d < 7.4] = C(K); o[d < 6] = C(AMB); o[(d < 6) & (y > 8)] = C("#c8752a"); o[d < 2.6] = C("#fff6d8"); P["penanda"] = o
    o = cv(16, 16); x, y = grid(16, 16); m = (np.abs(y - 8) < (15 - x) * .62) & (x > 3); o[m] = C(K); m = (np.abs(y - 8) < (12.4 - x) * .62) & (x > 5); o[m] = C(AMB); P["penanda_arah"] = o
    o = cv(20, 20); x, y = grid(20, 20); d = np.maximum(np.abs(x - 10), np.abs(y - 10)); o[(d > 7) & (d < 9.6) & (np.minimum(np.abs(x - 10), np.abs(y - 10)) > 3.4)] = C(CREAM); P["bidik"] = o
    return P


I16 = dict(
abyss=["................","..k..k..k..k....",".krkkrkkrkkrk...",".krkkrkkrkkrk...","..krrrrrrrrk....",".krRRRRRRRRrk...","krRRkkkkkkRRrk..","kRRkwwkkwwkRRk..","kRRkwwkkwwkRRk..","krRRkkkkkkRRrk..",".krRRRRRRRRrk...","..krrrrrrrrk....","...kkkkkkkk.....","................","................","................"],
retak=["................","......kkkk......","....kkRRRRkk....","...kRRRkRRRRk...","..kRRRRkkRRRRk..","..kRRRRRkRRRRk..",".kRRRkkkkRRRRrk.",".kRRkkRRRRRRRrk.",".kRRkRRRkkRRrrk.",".kRRkkRRRkkRrrk.","..kRRkkRRRkrrk..","..kRRRkRRRRrrk..","...kRkkRRrrrk...","....kkrrrrkk....","......kkkk......","................"],
bintang=[".......kk.......","......kYyk......","......kYyk......",".....kYyyyk.....",".....kYyyyk.....","kkkkkkYyyykkkkkk","kYYyyyyyyyyyyyok",".kYyyyyyyyyyyok.","..kyyyyyyyyyok..","...kyyyyyyyok...","...kYyyyyyyok...","..kYyyyyoyyyok..","..kYyyokkkyyok..",".kYyokk...kkyok.",".kkkk.......kkk.","................"],
spora=["................",".....kkkkkk.....","...kkGGggggkk...","..kGGgggwwggfk..","..kGgwwgwwgggk..",".kGggwwggggggfk.",".kGgggggggwwgfk.",".kggwwgggwwwwfk.",".kkkkkkkkkkkkkk.","....kCccccdk....","..g.kCcccdk.g...","....kCccccdk....",".g..kCcccdk...g.","....kCccccdk....",".....kkkkkk.....","................"],
suara=["................","......kk........",".....kCk....k...","....kCck.k..ky..",".kkkkcck.ky..yk.",".kCccccky.yk.ky.",".kCccccky..y..yk",".kccccck.y.yk.yk",".kccccck.y.yk.yk",".kccccdky..y..yk",".kccccdky.yk.ky.",".kkkkcdk.ky..yk.","....kcdk.k..ky..",".....kdk....k...","......kk........","................"],
tengkorak=["................","....kkkkkkkk....","...kCCccccccdk..","..kCccccccccdk..","..kCccccccccdk..","..kCkkkcckkkdk..","..kckrkcckrkdk..","..kckkkcckkkdk..","..kccccckccccdk.","...kcccckcccdk..","....kccccccdk...","....kckckckdk...","....kckckckdk...",".....kkkkkkk....","................","................"],
perisai=["................","..kkkkkkkkkkkk..","..kBBbbbbbbbnk..","..kBbbbbbbbbnk..","..kBbbCCccbbnk..","..kBbbCcccbbnk..","..kBbbCcccbbnk..","..kbbbbccbbbnk..","..kbbbbccbbbnk..","...kbbbbbbbnk...","...kbbbbbbbnk...","....kbbbbbnk....",".....kbbbnk.....","......kbnk......",".......kk.......","................"],
awan=["................","......kkkk......","....kkCCcckk....","...kCCcccccdk...","..kCccccccccdkk.",".kCcccccccccccdk",".kCcccccccccccdk",".kccccccccccccdk","..kkkkkkkkkkkkk.","...b..b..b..b...","..b..b..b..b....","...b..b..b..b...","..b..b..b..b....","................","................","................"],
hati=["................","..kkkk....kkkk..",".kRrrrk..kRrrrk.","kRwwrrrkkRrrrrdk","kRwrrrrrrrrrrrdk","kRrrrrrrrrrrrrdk","kRrrrrrrrrrrrddk",".krrrrrrrrrrrdk.","..krrrrrrrrrdk..","...krrrrrrrdk...","....krrrrrdk....",".....krrrdk.....","......krdk......",".......kk.......","................","................"],
petir=["......kkkkkk....",".....kYYyyk.....",".....kYyyk......","....kYYyk.......","....kYyyk.......","...kYYyykkk.....","...kYyyyyyk.....","...kkkkyyk......",".....kyyok......","....kyyok.......","....kyok........","...kyok.........","...kok..........","...kk...........","................","................"],
makan=["................","...kkkkkkkkkk...","..kmmmmmmmmmmk..","..kMmmmmmmmmdk..","..kkkkkkkkkkkk..","..kRrrrrrrrrdk..","..kRrrwwwwrrdk..","..kRrwwyywwrdk..","..kRrwyyyywrdk..","..kRrwwyywwrdk..","..kRrrwwwwrrdk..","..kRrrrrrrrrdk..","..kkkkkkkkkkkk..","..kmmmmmmmmmdk..","...kkkkkkkkkk...","................"],
air=[".......kk.......","......kBbk......","......kBbk......",".....kBbbbk.....",".....kBbbbk.....","....kBbbbbbk....","...kBbbbbbbbk...","...kBwbbbbbnk...","..kBwbbbbbbbnk..","..kBwbbbbbbbnk..","..kBbbbbbbbbnk..","..kbbbbbbbbnnk..","...kbbbbbbnnk...","....kbbbnnnk....",".....kkkkkk.....","................"],
lelah=["................",".....kkkkkk.....","...kkppppppkk...","..kpPPppppppqk..","..kpPpppppppqk..",".kppppppppppqqk.",".kpkkkppkkkpqqk.",".kppppppppppqqk.",".kpppppppppqqqk.",".kppppkkkppqqqk.","..kpppkkkpqqqk..","..kppppppqqqqk..","...kkqqqqqqkk...",".....kkkkkk.....","................","................"],
tas=["......kkkk......",".....kLllLk.....",".....kl..lk.....","....kkkkkkkk....","...kLLllllldk...","..kLlllllllldk..","..kLlllllllldk..","..kkkkkkkkkkkk..","..kLlllyyllldk..","..kLlllyyllldk..","..kLlllllllldk..","..kLlkkkkkkldk..","..kLlkLlllkldk..","..kLlkllldkldk..","...kkkkkkkkkk...","................"],
peta=["................",".kkkk..kkkk..kk.",".kCcckkCcckkCck.",".kCcccccccccgck.",".kCrccccccgggck.",".kcrrccccggggck.",".kccrccbbgggcdk.",".kccrrbbbbccrdk.",".kcccrrbbccrrdk.",".kccccrrrcrrcdk.",".kcgcccccrrccdk.",".kgggccccccccdk.",".kkkcckkcckkcck.","....kk..kk..kkk.","................","................"],
gir=["................","......kkkk......","..kk.kMmmk.kk...",".kMmkkMmmkkmmk..",".kmmmmmmmmmmdk..","..kmmmkkkkmmk...",".kkmmk....kmmkk.","kMmmk......kmmdk","kmmmk......kmmdk",".kkmmk....kmmkk.","..kmmmkkkkmmk...",".kmmmmmmmmmmdk..",".kmmkkmmdkkmdk..","..kk.kmmdk.kk...","......kkkk......","................"],
misi=["................","...kkkkkkkkkk...","..kCccccccccdk..","..kCccccccccdk..","..kCckkkkkccdk..","..kCccccccccdk..","..kCckkkkkkcdk..","..kCccccccccdk..","..kCckkkkccgdk..","..kCccccccggdk..","..kCccgccggcdk..","..kCccggggccdk..","..kCcccggcccdk..","...kkkkkkkkkk...","................","................"],
simpan=["................",".kkkkkkkkkkkk...",".kGgkwwwwkkgGk..",".kGgkwwwwkkgggk.",".kGgkwwwwkkgggk.",".kGgkkkkkkkgggk.",".kGgggggggggggk.",".kGgkkkkkkkkggk.",".kGgkccccccdkgk.",".kGgkckkkkcdkgk.",".kGgkccccccdkgk.",".kGgkckkkkcdkgk.",".kggkccccccdkgk.",".kkkkkkkkkkkkkk.","................","................"],
rakit=["................","...kkk....kkk...","..kMmk...kMmmk..","..kmmkk..kmk....",".kkmmmmkkmmk....",".kmmkmmmmmmk....","..kk.kmmmmk.....","......kllmk.....",".....kllkmmk....","....kllkkmmmkk..","...kllk..kmmmmk.","..kllk....kmkmk.",".kllk.....kmmk..",".kdk.......kk...","..k.............","................"],
kunci=["................",".....kkkkkk.....","....kMmmmmdk....","...kMmkkkkmdk...","...kmmk..kmdk...","...kmmk..kmdk...","..kkkkkkkkkkkk..","..kYyyyyyyyyok..","..kYyyykkyyyok..","..kYyyykkyyyok..","..kYyyykkyyyok..","..kyyyyyyyyyok..","..kooooooooook..","...kkkkkkkkkk...","................","................"],
kembali=["................","................","......kk........",".....kCk........","....kCck........","...kCcckkkkkkk..","..kCccccccccck..",".kCcccccccccck..",".kccccccccccdk..","..kcccccccccdk..","...kccckkkkkkk..","....kcck........",".....kdk........","......kk........","................","................"],
rumah=["................",".......kk.......","......kRrk......",".....kRrrdk.....","....kRrrrrdk....","...kRrrrrrrdk...","..kRrrrrrrrrdk..",".kkkkkkkkkkkkkk.","...kCcccccccck..","...kCckkcyyyck..","...kCclkcyyyck..","...kCclkcccccdk.","...kCclkcccccdk.","...kkkkkkkkkkk..","................","................"],
jeda=["................","................","...kkkk..kkkk...","..kCccdkkCccdk..","..kCccdkkCccdk..","..kCccdkkCccdk..","..kCccdkkCccdk..","..kCccdkkCccdk..","..kCccdkkCccdk..","..kCccdkkCccdk..","..kCccdkkCccdk..","..kCccdkkCccdk..","...kkkk..kkkk...","................","................","................"],
main=["................","....kk..........","....kGkk........","....kGggkk......","....kGggggkk....","....kGggggggkk..","....kGggggggggk.","....kGggggggggk.","....kgggggggfk..","....kgggggfkk...","....kgggfkk.....","....kgfkk.......","....kkk.........","................","................","................"],
silang=["................","................","..kkk......kkk..",".kRrrk....kRrrk.",".krrrrk..kRrrdk.","..krrrrkkRrrdk..","...krrrrrrrdk...","....krrrrrdk....","....kRrrrrrk....","...kRrrrrrrrk...","..kRrrdkkrrrrk..",".kRrrdk..krrrdk.",".krrdk....krddk.","..kkk......kkk..","................","................"],
buku=["................",".kkkkkkkkkkkkkk.",".kCccccckCccccdk",".kCkkkkckckkkcdk",".kCccccckcccccdk",".kCkkkkckckkkcdk",".kCccccckcccccdk",".kCkkkcckckkccdk",".kCccccckcccccdk",".kCkkkkckckkkcdk",".kCccccckcccccdk",".kccccccdccccddk",".kkkkkkkkkkkkkk.","................","................","................"],
)
PAL = {"k": K, "R": "#ff9a8a", "r": "#e2433f", "d": "#8f8478", "w": "#fffdf0", "Y": "#fff0a8", "y": "#f6c445", "o": "#c8752a", "M": "#e6eef0", "m": "#a9b8c0", "B": "#b8f0fa", "b": "#4fb4d8", "n": "#2f6fa8", "p": "#b9a4d8", "P": "#ded0f0", "q": "#7f6aa8", "L": "#d89a5a", "l": "#a8683a", "C": "#fffbe8", "c": "#e6dcc0", "g": GR, "G": GH, "f": GD}


def icons16():
    o = {}
    for n, rows in I16.items():
        p = dict(PAL)
        if n in ("hati", "rumah", "silang", "makan"): p["d"] = "#9c2438" if n != "makan" else "#9c2438"
        if n in ("tas", "rakit"): p["d"] = "#6e3f28"
        if n == "gir": p["d"] = "#6a7a88"
        o["i_" + n] = glyph([r.ljust(16, ".")[:16] for r in rows], p)
    return o


def upscale(a, k): return np.repeat(np.repeat(a, k, 0), k, 1)


def touch(icons):
    """Tombol sentuh bulat (56 px) dan joystick."""
    o = {}
    def disc(s, edge, fill, a=170, press=False):
        c = cv(s, s); x, y = grid(s, s); d = np.hypot(x - s / 2, y - s / 2); r = s / 2; c[d < r - .3] = C(K, 210); c[d < r - 1.5] = C(edge, 235); c[d < r - 3.4] = C(fill, 235 if press else a); m = (d < r - 3.4) & (d > r - 5.6) & (y < s * .42); c[m] = C(edge, 120); return c
    def put(c, g, dx=0, dy=0): h, w = g.shape[:2]; X = (c.shape[1] - w) // 2 + dx; Y = (c.shape[0] - h) // 2 + dy; m = g[..., 3] > 0; c[Y:Y + h, X:X + w][m] = g[m]; return c
    def big(rows, pal=PAL): return glyph(rows, pal)
    G = {}
    # ikon aksi 24x24 dari bentuk
    def shape(f, col, hi): s = 28; x, y = grid(s, s); m = f(x - s / 2, y - s / 2); g = cv(s, s); e = m.copy(); e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]; g[e] = C(K); g[m] = C(col); t = m.copy(); t[1:] &= ~m[:-1]; g[t] = C(hi); return g
    rot = lambda x, y, a: (x * np.cos(a) + y * np.sin(a), -x * np.sin(a) + y * np.cos(a))
    def f_serang(x, y): u, v = rot(x + 2, y - 2, -.78); d1 = np.hypot(x + 8, y - 8); d2 = np.hypot(x + 5, y - 5); an = np.degrees(np.arctan2(-(y - 8), x + 8)); return ((np.abs(v) < 1.5) & (np.abs(u) < 9)) | ((np.abs(v) < 3.2) & (np.abs(u - 7) < 2.4)) | ((d1 < 21.5) & (d2 > 14.6) & (an > -14) & (an < 104))
    def f_kuat(x, y): u, v = rot(x, y, -.78); a = np.arctan2(y - 7, x + 5); d = np.hypot(x + 5, (y - 7) * 1.0); return ((np.abs(v) < 1.6) & (u > -6) & (u < 13)) | ((np.abs(v) < 4) & (np.abs(u + 6) < 3)) | ((np.cos(a * 8) > .4) & (d < 9.6) & (d > 6.2) & (y > 2))
    def f_hindar(x, y): return ((np.hypot(x - 3, y + 7) < 3.3)) | ((np.abs((x - 1) + (y - 0) * .35) < 3.0) & (np.abs(y) < 5)) | ((np.abs(y - 5 - (x - 1) * .5) < 1.7) & (np.abs(x - 3) < 5)) | ((np.abs(y - 8 + (x + 3) * .8) < 1.7) & (np.abs(x + 3.4) < 3.6)) | ((np.abs(y + 6) < 1) & (np.abs(x + 9) < 3.4)) | ((np.abs(y + 1) < 1) & (np.abs(x + 10) < 3)) | ((np.abs(y - 4) < 1) & (np.abs(x + 11) < 2.4))
    def f_aksi(x, y): return ((np.abs(x - .5) < 6.6) & (np.abs(y - 5.5) < 4.6)) | sum(((np.abs(x - q) < 1.1) & (y > t) & (y < 4)) for q, t in ((-5, -5), (-1, -9), (3, -9), (7, -6))).astype(bool) | ((np.abs(y - 5 + (x + 8) * -.9) < 1.6) & (np.abs(x + 8) < 3))
    def f_alat(x, y): d = np.hypot(x, y); return ((d < 11.5) & (d > 9)) | (((np.abs(x - y * -.45 + 0) < 2.1) & (y < 0) & (y > -7)) | ((np.abs(x + y * .45) < 2.1) & (y >= 0) & (y < 7)) | ((np.abs(y) < 1.5) & (np.abs(x) < 4.4)))
    G = {"serang": (shape(f_serang, "#e6eef0", "#ffffff"), "#ff9a8a", "#6e2834"), "kuat": (shape(f_kuat, "#ffd98a", "#fff6d8"), "#f6c445", "#6a4420"), "hindar": (shape(f_hindar, "#d6f0fa", "#ffffff"), "#8fd8ea", "#244a62"), "aksi": (shape(f_aksi, "#f0ffc8", "#ffffff"), GH, "#2c5a36"), "alat": (shape(f_alat, "#a8f5e8", "#ffffff"), "#5fe0dc", "#1f4f58")}
    def curve(x, y, pts, w):
        d = np.full(x.shape, 99.0)
        for (ax, ay), (bx, by) in zip(pts[:-1], pts[1:]):
            L = (bx - ax) ** 2 + (by - ay) ** 2 + 1e-6; t_ = np.clip(((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / L, 0, 1); d = np.minimum(d, np.hypot(x - ax - t_ * (bx - ax), y - ay - t_ * (by - ay)))
        return d < w
    def f_abyss(x, y): return ((np.abs(y) < 6.4 * (1 - (x / 12) ** 2)) & (np.abs(x) < 12) & ~((np.hypot(x, y) < 4.6) & (np.hypot(x, y) > 3.2)) & ~((np.abs(x) < 1.2) & (np.abs(y) < 3.4))) | curve(x, y, [(-9, -5), (-11, -11)], 1.2) | curve(x, y, [(0, -7), (0, -12)], 1.2) | curve(x, y, [(9, -5), (11, -11)], 1.2)
    def f_sabet(x, y): d = np.hypot(x + 8, y - 8); d2 = np.hypot(x + 11, y - 5); return (d < 19) & (d2 > 15.4) & (y < 9) | curve(x, y, [(-11, 11), (-6, 6)], 1.6)
    def f_cambuk(x, y): return curve(x, y, [(-11, 9), (-6, 3), (0, 3), (4, -2), (7, -7)], 1.7) | curve(x, y, [(7, -7), (11, -8), (11, -3)], 1.5) | curve(x, y, [(7, -7), (4, -11), (0, -9)], 1.5)
    def f_perisai(x, y): r = np.abs(x) / 10 ; b = (y > -10) & (y < 11) & (r < np.clip(1.08 - ((y + 2) / 13).clip(0, 2) ** 2, 0, 1)); return b & ~((np.abs(x) < 1.0) & (y > -7) & (y < 8)) & ~((np.abs(np.abs(x) - 5) < .8) & (y > -6) & (y < 3))
    def f_rift(x, y): return curve(x, y, [(1, -9), (9, 0), (1, 9)], 2.0) | curve(x, y, [(-6, -7), (1, 0), (-6, 7)], 1.5) | curve(x, y, [(-12, -4), (-8, 0), (-12, 4)], 1.1)
    def f_indra(x, y): d = np.hypot(x, y); return ((d < 11.4) & (d > 9.6)) | ((d < 7.0) & (d > 5.4)) | (d < 2.8) | ((np.abs(x - y * -.0) < .9) & (y < 0) & (y > -11))
    def f_ledak(x, y): a = np.arctan2(y, x); d = np.hypot(x, y); return (d < 6.2 + 5.8 * (np.cos(a * 7 + .6) > .25)) & ~((d < 3.4) & (d > 2.0))
    ab = ("#ff5a4a", "#2a0a12"); G.update({"abyss": (shape(f_abyss, "#ff4a40", "#ffd0b8"), *ab), "sabet": (shape(f_sabet, "#f3e9d2", "#ffffff"), *ab), "cambuk": (shape(f_cambuk, "#d9cbe6", "#ffffff"), "#a98ac8", "#241a34"), "perisai": (shape(f_perisai, "#c9bcd8", "#ffffff"), "#a98ac8", "#241a34"),
        "rift": (shape(f_rift, "#ffb0a0", "#ffffff"), "#d8505a", "#2a0a12"), "indra": (shape(f_indra, "#ffb0a0", "#ffffff"), "#d8505a", "#2a0a12"), "ledak": (shape(f_ledak, "#ffd04a", "#fff6d8"), "#ff7a3a", "#4a1410")})
    for n, (g, e, f) in G.items():
        s = 60 if n in ("serang", "sabet") else 48
        o["b_" + n] = put(disc(s, e, f), g); o["b_" + n + "_tekan"] = put(disc(s, "#ffffff", e, press=True), g)
    o["b_kosong"] = disc(48, HI, BG); o["b_kecil"] = disc(36, HI, BG, 190); o["b_kecil_tekan"] = disc(36, CREAM, ED, press=True)
    s = 104; c = cv(s, s); x, y = grid(s, s); d = np.hypot(x - s / 2, y - s / 2); c[d < 51] = C(K, 120); c[(d < 50) & (d > 47.6)] = C(HI, 200); c[d < 47.6] = C(BG, 92)
    for a in range(4): u, v = rot(x - s / 2, y - s / 2, a * np.pi / 2); c[(u > 36) & (u < 43) & (np.abs(v) < (43 - u) * .9)] = C(CREAM, 170)
    o["stik"] = c; c = disc(46, AH, "#4a141e", 225); d = np.hypot(*(q - 23 for q in grid(46, 46))); c[(d < 11) & (d > 9)] = C(AH, 150); o["stik_knob"] = c
    return o


def helix_portrait(mood=0):
    """HELIX: ikon geometris dingin sebagai potret VN (152x176)."""
    W, H = 152, 176; o = cv(W, H); x, y = grid(W, H); cx, cy = W / 2, 84; X, Y = x - cx, y - cy; hexd = np.maximum(np.abs(X), np.abs(X) * .5 + np.abs(Y) * .866); a = np.arctan2(Y, X); red = mood == 1
    c = ["#0e2a38", "#1c7f8f", "#36c5c9", "#86f5e4", "#f2fffb"] if not red else ["#2a0e1c", "#8a1f3a", "#e2433f", "#ff9a8a", "#fff3e0"]
    o[hexd < 64] = C(c[0], 120)
    for r0, r1, k, g in ((61, 64, 2, 0), (52, 54, 1, .16), (40, 47, 1, .30), (42, 45, 2, .30), (26, 30, 3, 0), (0, 16, 2, 0), (0, 12, 0, 0), (0, 7, 4, 0)):
        m = (hexd < r1) & (hexd >= r0); m &= (np.cos(a * 3 + (0 if r0 != 52 else 1.57)) > -1 + g * 4) if g else True; o[m] = C(c[k])
    for ph in (0, np.pi):
        z = np.sin(Y * .075 + ph) * 16; m = (np.abs(X - z) < 2.4) & (np.abs(Y) > 66) & (np.abs(Y) < 88); o[m] = C(c[3 if ph else 2])
    for k in range(6): u = np.radians(k * 60 + 30); m = np.hypot(X - np.cos(u) * 70, Y - np.sin(u) * 70) < 3; o[m] = C(c[3])
    m = (o[..., 3] > 0) & (y.astype(int) % 4 == 0); o[m, :3] = o[m, :3] * .72; return o


def text_img(t, size, col, spacing=0):
    f = ImageFont.truetype(FONT, size); w = int(sum(f.getlength(c) + spacing for c in t)) + 4; i = Image.new("L", (w, size + 6)); d = ImageDraw.Draw(i); d.fontmode = "1"; x = 1
    for c in t: d.text((x, 0), c, 255, f); x += f.getlength(c) + spacing
    a = np.asarray(i) > 127; ys, xs = np.where(a); return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def dil(m, k=1):
    for _ in range(k): e = m.copy(); e[1:] |= m[:-1]; e[:-1] |= m[1:]; e[:, 1:] |= m[:, :-1]; e[:, :-1] |= m[:, 1:]; m = e
    return m


def logo():
    """Logo judul v3: LAST putih tergores, GREEN merah sapuan kuas, tetesan dan retakan; satu tunas kecil di huruf terakhir."""
    a = upscale(text_img("LAST", 20, 0, 1), 4); b = upscale(text_img("GREEN", 20, 0, 1), 4); g = 18; W = a.shape[1] + b.shape[1] + g + 24; H = a.shape[0] + 44; o = cv(W, H); y0 = 22; x, y = grid(W, H)
    base = np.zeros((H, W), bool); base[y0:y0 + a.shape[0], 10:10 + a.shape[1]] = a; mb0 = np.zeros((H, W), bool); mb0[y0:y0 + b.shape[0], 10 + a.shape[1] + g:10 + a.shape[1] + g + b.shape[1]] = b
    def rough(m, s): dx = np.round((fbm(y * .22, x * .02, 0 * x + s, 4, 3) - .5) * 9).astype(int); yi, xi = np.mgrid[0:H, 0:W]; q = m[yi, np.clip(xi + dx, 0, W - 1)]; st = fbm(x * .035, y * .55, 0 * x + s, 6, 3); return q & ~(st > .70)
    ma, mb = rough(dil(base, 1), 3), rough(dil(mb0, 1), 11); g2 = np.random.default_rng(12)
    for m in (ma, mb):  # ujung sapuan kuas dan tetesan
        ys, xs = np.where(m & ~np.roll(m, -1, 0) & (y > y0 + a.shape[0] - 14))
        for i in g2.choice(len(xs), 13, replace=False): L = int(g2.uniform(3, 15)); w_ = int(g2.integers(1, 4)); m[ys[i]:min(H - 3, ys[i] + L), xs[i]:xs[i] + w_] = True
    allm = ma | mb; sh = np.zeros_like(allm); sh[4:, 2:] = allm[:-4, :-2]; e = dil(allm, 2); o[sh & ~e] = C("#1a060a"); o[e] = C("#050407"); t = (y - y0) / a.shape[0] + (BAY[y.astype(int) % 4, x.astype(int) % 4] - .5) * .3 + (fbm(x * .05, y * .4, 0 * x, 9, 3) - .5) * .9
    for m, r in ((ma, ["#ffffff", "#f2ede6", "#d6cfca", "#a39c9e"]), (mb, ["#ff6a58", "#e0303a", "#b01826", "#6e0d1a"])): k = np.clip((t * 4), 0, 3).astype(int); c = np.array([hexc(q) for q in r]); o[m, :3] = c[k[m]]; o[m, 3] = 255
    sx = int(np.where(mb.any(0))[0].max()) - 16; sy = int(np.where(mb[:, sx])[0].min()); o[sy - 9:sy + 1, sx:sx + 2] = C(GD); [draw_leaf(o, sx + 1, sy - 6, a_, L) for a_, L in ((-2.5, 11), (-.7, 12), (-1.9, 8))]
    return o


def draw_leaf(o, x, y, a, L):
    H, W = o.shape[:2]; yy, xx = np.mgrid[0:H, 0:W]; u = ((xx - x) * np.cos(a) + (yy - y) * np.sin(a)) / L; v = (-(xx - x) * np.sin(a) + (yy - y) * np.cos(a)); w = np.sin(np.clip(u, 0, 1) * np.pi) ** .8 * L * .30; m = (u > 0) & (u < 1) & (np.abs(v) < w); o[dil(m) & ~m] = C(K); o[m & (v < 0)] = C(GH); o[m & (v >= 0)] = C(GR); o[m & (np.abs(v) < .5)] = C(GD)


def veins():
    """Urat ABYSS di tepi layar (640x360): hitam bertepi merah, makin jarang ke tengah."""
    w, h = 640, 360; x, y = grid(w, h); e = np.minimum(np.minimum(x, w - x) / 1.25, np.minimum(y, h - y)); o = cv(w, h); g = np.random.default_rng(31); m = np.zeros((h, w)); q = np.zeros((h, w))
    for _ in range(74):
        side = g.integers(0, 4); p = np.array([[g.uniform(0, w), 0], [g.uniform(0, w), h], [0, g.uniform(0, h)], [w, g.uniform(0, h)]][side], float); c = np.array([w / 2, h / 2]) - p; a = np.arctan2(c[1], c[0]) + g.uniform(-.7, .7); L = g.uniform(26, 92); r = g.uniform(1.6, 4.2); n = int(L / 2)
        for k in range(n):
            u = k / n; a += g.normal(0, .17); p = p + 2 * np.array([np.cos(a), np.sin(a)]); rr = r * (1 - u) + .4; i0, i1, j0, j1 = int(max(0, p[1] - 8)), int(min(h, p[1] + 9)), int(max(0, p[0] - 8)), int(min(w, p[0] + 9))
            if i0 >= i1 or j0 >= j1: break
            d = np.hypot(x[i0:i1, j0:j1] - p[0], y[i0:i1, j0:j1] - p[1]); m[i0:i1, j0:j1] = np.maximum(m[i0:i1, j0:j1], d < rr); q[i0:i1, j0:j1] = np.maximum(q[i0:i1, j0:j1], d < rr + 1.2)
    v = np.clip(1 - e / 74, 0, 1) ** 2.0 + (BAY[y.astype(int) % 4, x.astype(int) % 4] - .5) * .06; o[..., :3] = hexc("#2a040a"); o[..., 3] = np.clip(v * 215, 0, 235).astype(np.uint8) // 24 * 24
    f = np.clip(1.25 - e / 96, .25, 1); k = (q > 0); o[k, :3] = hexc("#a3182a"); o[k, 3] = (f * 235)[k]; k = m > 0; o[k, :3] = hexc("#0a060c"); o[k, 3] = (f * 250)[k]; return o


def app_icon():
    """Ikon aplikasi: mata ABYSS di balik tudung, bulan darah di belakangnya. Mengembalikan (belakang 108, depan 216, isi 108)."""
    import portraits
    s = 108; x, y = grid(s, s); d = np.hypot(x - 54, y - 50); b = cv(s, s); b[..., 3] = 255; bg = np.array([hexc(q) for q in ("#6a1d24", "#3a121b", "#1d0c14", "#0d0910", "#07060b")]); t = d / 20 + BAY[y.astype(int) % 4, x.astype(int) % 4] * .7 - .4; b[..., :3] = bg[np.clip(t.astype(int), 0, 4)]; m = d < 36
    r = np.array([hexc(q) for q in ("#8a1720", "#b52228", "#d83a32", "#f0604a")]); k = np.clip((fbm(x * .07, y * .07, 0 * x, 5, 4) - .25) * 7, 0, 3).astype(int); b[m, :3] = r[k[m]]
    p = portraits.abyss("angry"); n = 216; f = cv(n, n); c = p[4:148, 4:148]; q = cv(s, s); f[(n - 144) // 2 + 10:(n - 144) // 2 + 154, (n - 144) // 2:(n + 144) // 2] = c; q[:] = np.asarray(Image.fromarray(f[4:212, 4:212].astype(np.uint8), "RGBA").resize((s, s), Image.NEAREST)); return b, f, q
