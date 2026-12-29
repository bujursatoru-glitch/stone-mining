"""Bangun semua aset gambar LAST GREEN ke folder assets/.

Pakai:  python3 build_all.py            semua
        python3 build_all.py karakter   satu bagian (karakter robot properti ubin potret ikon ui efek latar)
Butuh: python3, numpy, Pillow, gcc.
"""
import json, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__)); A = os.path.join(HERE, "../../assets"); DATA = os.path.join(HERE, "../../data")
DIRS = ["s", "se", "e", "ne", "n", "nw", "w", "sw"]


def trim(a):
    ys, xs = np.where(a[..., 3] > 0)
    if len(xs) == 0: return a[:1, :1] * 0, 0, 0
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1], int(xs.min()), int(ys.min())


def pack(imgs, width, pad=1):
    """Pengepakan rak sederhana. imgs: {kunci: array}. Kembalikan (atlas, {kunci: [x,y,w,h]})."""
    pos, x, y, rh, seen = {}, pad, pad, 0, {}
    for k, a in sorted(imgs.items(), key=lambda t: (-t[1].shape[0], -t[1].shape[1])):
        h, w = a.shape[:2]; key = (h, w, a.tobytes())
        if key in seen: pos[k] = seen[key]; continue
        if x + w + pad > width: x = pad; y += rh + pad; rh = 0
        pos[k] = seen[key] = [x, y, w, h]; x += w + pad; rh = max(rh, h)
    o = np.zeros((y + rh + pad, width, 4), np.uint8)
    for k, a in imgs.items(): px, py, w, h = pos[k]; o[py:py + h, px:px + w] = a
    return o, pos


def png(a, *p):
    f = os.path.join(A, *p); os.makedirs(os.path.dirname(f), exist_ok=True); Image.fromarray(np.asarray(a).astype(np.uint8), "RGBA").save(f, optimize=True); print(os.path.relpath(f, A), a.shape[1], "x", a.shape[0], os.path.getsize(f) // 1024, "KB")


def dump(o, *p):
    f = os.path.join(*p); os.makedirs(os.path.dirname(f), exist_ok=True); json.dump(o, open(f, "w"), separators=(",", ":"), default=lambda v: v.item())


def _char(t):
    import chars, cast2, abyss
    who, an, i, d = t
    if who == "abyss": return t, trim(abyss.frame(who, abyss.anims()[an][i], d))
    return t, trim(chars.frame(who, chars.anims(who)[an][i], d))


def _set(n):
    import monsters, robots
    from functools import lru_cache
    if not hasattr(robots, "old"): robots.old = lru_cache(None)(robots.sets)
    return monsters.get(n) if n in monsters.MONSTERS else robots.old()[n]


def _robot(t):
    import robots
    n, an, i, d = t; an_, w, h, ox, oy = _set(n); return t, trim(robots.rframe(an_[an][i], d, w, h, ox, oy))


def sheet(out, folder, name, size, origin, width):
    im = {}; meta = {}
    for (_, an, i, d), (a, x, y) in out: im[(an, i, d)] = a; meta.setdefault(an, {}).setdefault(DIRS[d], {})[i] = (x, y)
    atlas, pos = pack(im, width); png(atlas, folder, name + ".png")
    dump({"size": size, "origin": origin, "anims": {an: {d: [pos[(an, i, DIRS.index(d))] + list(f[i]) for i in sorted(f)] for d, f in ds.items()} for an, ds in meta.items()}}, HERE, "out", name + ".json")


def karakter(only=None):
    import chars, cast2
    with Pool() as p:
        for who, w in (("player", 1536), ("mira", 768), ("raka", 1024), ("laras", 768), ("ibu", 768), ("jaya", 768)):
            if only and who not in only: continue
            jobs = [(who, an, i, d) for an, ps in chars.anims(who).items() for i in range(len(ps)) for d in (range(8) if an != "climb" else (0, 4)) if not (who != "player" and an in ("work", "guard", "brace", "hurt") and d not in (0, 1, 2, 6, 7))]
            sheet(p.map(_char, jobs, 8), "characters", who, [96, 80], [48, 62], w)
        if not only or "abyss" in only:
            import abyss
            sheet(p.map(_char, [("abyss", an, i, d) for an, ps in abyss.anims().items() for i in range(len(ps)) for d in range(8)], 8), "characters", "abyss", [abyss.W, abyss.H], [abyss.OX, abyss.OY], 1536); mirror()


def mirror():
    """ABYSS Mirror memakai lembar gambar yang sama dengan wujud Sam (warnanya dibalik oleh shader), hanya nama animasinya yang dipetakan."""
    o = json.load(open(os.path.join(HERE, "out", "abyss.json"))); M = dict(idle="idle", move="walk", charge="run", windup="roar", attack="attack2", crouch="guard", hurt="hurt", stun="fall", disabled="fall", lash="lash", dodge="dodge", attack3="attack3")
    o["anims"] = {k: {d: (f[1:2] * 2 if k == "stun" else f) for d, f in o["anims"][v].items()} for k, v in M.items()}; dump(o, HERE, "out", "mirror.json")


def robot(only=None):
    import monsters
    old = {"drone": 512, "crawler": 640, "sentinel": 1024, "brute": 2048}
    with Pool() as p:
        for n in only or [*old, *monsters.MONSTERS]:
            an_, w, h, ox, oy = _set(n); dirs = (0,) if n in monsters.ONE_SIDE else range(8)
            sheet(p.map(_robot, [(n, an, i, d) for an, ms in an_.items() for i in range(len(ms)) for d in dirs], 4), "enemies", n, [w, h], [ox, oy], old.get(n) or monsters.WIDTH.get(n, 2048))


def _make(t):
    import buildings, props, props2
    k, n = t; return t, (buildings if k == "b" else props).make(n)


def properti():
    import buildings, props, props2
    with Pool() as p: R = p.map(_make, [("b", n) for n in buildings.BUILD] + [("p", n) for n in props.PROPS], 1)
    for kind, name, width in (("b", "bangunan", 1024), ("p", "properti", 1024)):
        im = {}; me = {}
        for (k, n), (a, ax, ay, o) in R:
            if k != kind: continue
            im[n] = a; o = {q: v for q, v in o.items() if v not in (None, False)}; me[n] = dict(a=[int(ax), int(ay)], **o)
        atlas, pos = pack(im, width, 2); png(atlas, "environment", name + ".png")
        for n in me: me[n]["r"] = pos[n]
        dump(me, DATA, "world", name + ".json")


def ubin():
    import tiles
    a, names = tiles.build(); png(a, "environment", "ubin.png"); dump(names, DATA, "world", "ubin.json")
    d = {k: (v[0] if isinstance(v, (tuple, list)) else v) for k, v in tiles.decals().items()}; atlas, pos = pack(d, 256); png(atlas, "environment", "dekal.png"); dump({k: {"r": v, "a": [v[2] // 2, v[3] // 2]} for k, v in pos.items()}, DATA, "world", "dekal.json")


def _pot(t):
    import portraits, cast2
    return t, portraits.WHO[t[0]](t[1])


def potret():
    import portraits, cast2, ui
    with Pool() as p: R = p.map(_pot, [(w, e) for w in portraits.WHO for e in portraits.EXPR], 1)
    for w in portraits.WHO: png(np.concatenate([np.asarray(a) for (q, _), a in R if q == w], 1), "characters", "potret_" + w + ".png")
    png(np.concatenate([ui.helix_portrait(0), ui.helix_portrait(1)], 1), "characters", "potret_helix.png")


def ikon():
    import icons
    im = {n: np.asarray(icons.make(n)) for n in icons.ICONS}; names = list(im); cols = 8; o = np.zeros((26 * ((len(names) + cols - 1) // cols), 26 * cols, 4), np.uint8)
    for i, n in enumerate(names): y, x = i // cols * 26 + 1, i % cols * 26 + 1; o[y:y + 24, x:x + 24] = im[n]
    png(o, "ui", "ikon_item.png"); dump({n: [i % cols * 26 + 1, i // cols * 26 + 1, 24, 24] for i, n in enumerate(names)}, HERE, "out", "ikon_item.json")


def ui():
    import ui as U
    I = U.icons16(); P = U.panels(); T_ = U.touch(I)
    for k, a in P.items(): png(a, "ui", "panel", k + ".png")
    atlas, pos = pack({**I, **T_}, 512); png(atlas, "ui", "ikon_ui.png"); dump(pos, HERE, "out", "ikon_ui.json")
    png(U.veins(), "ui", "urat.png"); png(U.logo(), "ui", "logo.png"); b, f, q = U.app_icon()
    up = lambda a, k: np.repeat(np.repeat(a, k, 0), k, 1); png(up(b, 4), "ui", "ikon_app_belakang.png")
    png(up(f, 2), "ui", "ikon_app_depan.png")
    c = np.asarray(Image.alpha_composite(Image.fromarray(b, "RGBA"), Image.fromarray(q, "RGBA")))[6:102, 6:102]; png(up(c, 2), "ui", "ikon_app.png")


def efek():
    import vfx
    im = {}; me = {}
    for n, F in vfx.build().items():
        for i, a in enumerate(F): t, x, y = trim(a); im[(n, i)] = t; me.setdefault(n, dict(size=[a.shape[1], a.shape[0]], f=[]))["f"].append([x, y])
    atlas, pos = pack(im, 1024); png(atlas, "vfx", "efek.png")
    for n, m in me.items(): m["f"] = [pos[(n, i)] + q for i, q in enumerate(m["f"])]
    dump(me, HERE, "out", "efek.json"); png(vfx.fog(), "vfx", "kabut.png")


def _cg(n):
    import cg2
    return n, cg2.make(n)


def latar():
    import backdrops, cg2
    with Pool() as p: [png(a, "ui", "latar", n + ".png") for n, a in p.map(_cg, cg2.CG, 1)]
    for k, a in backdrops.layers().items(): png(a, "ui", "latar", k + ".png")
    a, _, _ = trim(np.asarray(backdrops.tunas_cg())); png(a, "ui", "latar", "cg_tunas.png")


if __name__ == "__main__":
    for n in sys.argv[1:] or ["karakter", "robot", "properti", "ubin", "potret", "ikon", "ui", "efek", "latar"]: globals()[n]()
