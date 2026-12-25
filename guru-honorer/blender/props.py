"""Properti: perabot sekolah dan rumah, motor bebek, pepohonan, perahu, dan seterusnya."""
import numpy as np
from kit import K, V, rot
R = np.random.default_rng(4)
def desk():
    k = K(); k.box('lacquer', (-.6, .70, -.25), (.6, .735, .25), uvrot=True); k.box('lacquer', (-.55, .50, -.21), (.55, .515, .20), skip='', uvrot=True); k.box('lacquer', (-.55, .50, .18), (.55, .70, .20), uvrot=True)
    for x in (-.55, .51):
        for z in (-.22, .18): k.box('lacquer', (x, 0, z), (x + .04, .70, z + .04), uvrot=True)
        k.box('lacquer', (x + .01, .12, -.2), (x + .03, .16, .2), uvrot=True)
    k.collide((-.6, 0, -.25), (.6, .74, .25)); return k
def chair(broken=False):
    k = K(); h = .43
    k.box('lacquer', (-.19, h, -.19), (.19, h + .022, .19), uvrot=True)
    for i, (x, z) in enumerate([(-.18, -.18), (.15, -.18), (-.18, .15), (.15, .15)]):
        if broken and i == 3: k.push((.17, 0, .30), rz=80, ry=30); k.box('lacquer', (0, 0, 0), (.03, .40, .03), uvrot=True); k.pop(); continue
        k.box('lacquer', (x, 0, z), (x + .03, h if z > 0 else .86, z + .03), uvrot=True)
    for y in (.60, .74): k.box('lacquer', (-.15, y, -.175), (.15, y + .07, -.160), uvrot=True)
    k.box('lacquer', (-.15, .18, -.17), (.15, .21, -.155), uvrot=True); return k
def tdesk():
    k = K(); k.box('lacquer', (-.65, .74, -.32), (.65, .775, .32), uvrot=True); k.box('lacquer', (-.62, .1, -.30), (.62, .74, -.28), uvrot=True)
    for x in (-.62, .24): k.box('lacquer', (x, .06, -.28), (x + .38, .74, .28), uvrot=True)
    for x in (-.60, .26):
        for y in (.12, .33, .54): k.box('papan', (x, y, .28), (x + .34, y + .17, .292), uvrot=True); k.box('metal', (x + .13, y + .08, .292), (x + .21, y + .095, .31))
    k.collide((-.65, 0, -.32), (.65, .78, .32)); return k
def cupboard():
    k = K(); k.box('lacquer', (-.5, .06, -.22), (.5, 1.75, .20), uvrot=True, c=True); k.box('lacquer', (-.53, 1.75, -.24), (.53, 1.79, .23), uvrot=True)
    for x in (-.49, .005): k.box('papan', (x, .10, .20), (x + .485, 1.71, .218), uvrot=True)
    for x in (-.05, .03): k.box('metal', (x, .9, .218), (x + .02, 1.02, .24))
    for x in (-.5, .44): k.box('lacquer', (x, 0, -.22), (x + .06, .06, .2))
    return k
def shelf():
    k = K(); C = [(.62, .22, .20), (.20, .34, .52), (.82, .70, .40), (.26, .42, .30), (.86, .84, .78), (.46, .28, .20), (.30, .30, .36)]
    for x in (-.6, .57): k.box('lacquer', (x, 0, -.15), (x + .03, 1.7, .15), uvrot=True)
    for y in (.08, .5, .92, 1.34, 1.67):
        k.box('lacquer', (-.57, y, -.15), (.57, y + .025, .15), uvrot=True); x = -.55
        while x < .5 and y < 1.6:
            w = R.uniform(.018, .05); h = R.uniform(.20, .33)
            if R.random() < .85: k.tint = C[R.integers(7)]; k.box('paint', (x, y + .025, -.10), (x + w, y + .025 + h, .09), skip='b'); k.tint = (1, 1, 1)
            x += w + .002
    k.collide((-.6, 0, -.15), (.6, 1.7, .15)); return k
def papers(n=6, spread=.03):
    k = K()
    for i in range(n): k.push((R.normal(0, spread), .004 * i, R.normal(0, spread)), R.normal(0, 9)); k.tint = (.96, .95, .90); k.box('paint', (-.105, 0, -.148), (.105, .004, .148)); k.pop()
    k.tint = (1, 1, 1); return k
def books():
    k = K(); y = 0
    for c, w, h in (((.18, .30, .50), .20, .03), ((.70, .24, .18), .19, .022), ((.88, .80, .60), .17, .026), ((.24, .42, .32), .18, .018)): k.push((R.normal(0, .008), y, 0), R.normal(0, 7)); k.tint = c; k.box('paint', (-w / 2, 0, -.13), (w / 2, h, .13)); k.tint = (.95, .93, .86); k.box('paint', (-w / 2 + .006, .003, -.127), (w / 2 + .002, h - .003, .127)); k.pop(); y += h
    k.tint = (1, 1, 1); return k
def laptop():
    k = K(); k.tint = (.16, .16, .18); k.box('metal', (-.17, 0, -.11), (.17, .018, .12)); k.tint = (.08, .08, .09); k.box('metal', (-.145, .018, -.08), (.145, .020, .03)); k.push((0, .018, -.11), rx=-18); k.tint = (.16, .16, .18); k.box('metal', (-.17, 0, -.012), (.17, .23, 0)); k.tint = (1, 1, 1); k.box('screen', (-.155, .015, 0), (.155, .218, .001)); k.pop(); return k
def bucket():
    k = K(); k.tint = (.16, .36, .62); k.cyl('paint', (0, 0, 0), (0, .26, 0), .11, .145, 16, cap=False); k.cyl('paint', (0, .26, 0), (0, .005, 0), .142, .107, 16, cap=False); k.cyl('paint', (0, 0, 0), (0, .006, 0), .11, .11, 16); k.tint = (.5, .55, .55); k.cyl('paint', (0, .06, 0), (0, .062, 0), .118, .118, 16); k.tint = (1, 1, 1); a = np.linspace(0, np.pi, 9); k.tube('metal', [(np.cos(t) * .145, .25 + np.sin(t) * .06, .10 * np.sin(t)) for t in a], .003, 5); return k
def broom():
    k = K(); k.cyl('papan', (0, .32, 0), (0, 1.35, 0), .011, .011, 7)
    for i in range(26): a = R.uniform(0, 6.28); r = R.uniform(.02, .085); c = R.uniform(.8, 1.1); k.tint = (.60 * c, .43 * c, .22 * c); k.cyl('paint', (0, .36, 0), (np.cos(a) * r, 0, np.sin(a) * r * .5), .008, .004, 4, cap=False)
    k.tint = (.7, .2, .2); k.cyl('paint', (0, .30, 0), (0, .38, 0), .022, .018, 8); k.tint = (1, 1, 1); return k
def bed():
    k = K(); k.box('lacquer', (-.55, .16, -.98), (.55, .28, .98), uvrot=True); k.box('lacquer', (-.55, 0, -1.0), (.55, .82, -.96), uvrot=True)
    for z in (-.95, .91):
        for x in (-.55, .50): k.box('lacquer', (x, 0, z), (x + .05, .2, z + .05))
    k.tint = (.70, .74, .70); rings = [];
    for z in np.linspace(-.93, .95, 9):
        a = np.linspace(0, 2 * np.pi, 20, endpoint=False); e = .985 if abs(z) < .9 else .93; rings.append([(np.sign(np.cos(t)) * abs(np.cos(t)) ** .35 * .52 * e, .37 + np.sign(np.sin(t)) * abs(np.sin(t)) ** .5 * .09 * e, z) for t in a])
    k.loft('fabric', rings); k.tint = (.90, .86, .78); rings = []
    for x in np.linspace(-.28, .28, 8): s = np.sqrt(max(0, 1 - (x / .30) ** 6)); rings.append([(x, .50 + np.sin(t) * .055 * s, -.72 + np.cos(t) * .17 * (.6 + .4 * s)) for t in np.linspace(0, 2 * np.pi, 14, endpoint=False)])
    k.loft('fabric', rings); k.tint = (.44, .24, .22); k.box('fabric', (-.54, .455, .10), (.54, .475, .93)); k.box('fabric', (-.545, .28, .12), (-.53, .47, .92)); k.box('fabric', (.53, .28, .12), (.545, .47, .92)); k.tint = (1, 1, 1); k.collide((-.55, 0, -1), (.55, .5, 1)); return k
def stove():
    k = K(); k.box('papan', (-.6, 0, -.28), (.6, .72, .28), uvrot=True, c=True); k.box('tile', (-.62, .72, -.30), (.62, .75, .30)); k.tint = (.22, .22, .24); k.box('metal', (-.32, .75, -.17), (.32, .83, .17))
    for x in (-.16, .16): k.cyl('metal', (x, .83, 0), (x, .85, 0), .07, .07, 12)
    k.tint = (.66, .66, .68); k.cyl('metal', (.16, .85, 0), (.16, .97, 0), .10, .115, 16); k.cyl('metal', (.16, .97, 0), (.16, .985, 0), .118, .06, 16); k.tint = (.18, .18, .18); a = np.linspace(0, 1, 7); k.loft('metal', [[(-.16 + np.cos(t) * r, .85 + h, np.sin(t) * r) for t in np.linspace(0, 2 * np.pi, 16, endpoint=False)] for r, h in ((.06, 0), (.10, .02), (.135, .05), (.15, .075))]); k.tint = (.30, .56, .32); k.cyl('paint', (-.45, .05, .0), (-.45, .36, 0), .13, .13, 14); k.tint = (1, 1, 1); return k
def lamp():
    k = K(); k.tint = (.8, .8, .78); k.cyl('metal', (0, 0, 0), (0, .02, 0), .07, .06, 14); k.tube('metal', [(0, .02, 0), (0, .16, 0), (.02, .27, .02), (.08, .33, .05)], .007, 6); k.tint = (.16, .34, .50); k.cyl('paint', (.07, .36, .045), (.13, .27, .085), .025, .075, 14, cap=False); k.tint = (1, .95, .8); k.cyl('lampon', (.105, .30, .068), (.12, .285, .078), .03, .035, 10); k.tint = (1, 1, 1); return k
def stool():
    k = K(); k.box('papan', (-.6, .42, -.14), (.6, .45, .14), uvrot=True)
    for x in (-.5, .46): k.box('papan', (x, 0, -.12), (x + .04, .42, .12), uvrot=True)
    k.box('papan', (-.5, .15, -.01), (.5, .19, .01), uvrot=True); k.collide((-.6, 0, -.14), (.6, .45, .14)); return k
def table():
    k = K(); k.box('papan', (-.7, .70, -.35), (.7, .735, .35), uvrot=True)
    for x in (-.64, .59):
        for z in (-.30, .25): k.box('papan', (x, 0, z), (x + .05, .70, z + .05), uvrot=True)
    k.box('papan', (-.6, .60, -.28), (.6, .70, -.26), uvrot=True); k.box('papan', (-.6, .60, .26), (.6, .70, .28), uvrot=True); k.collide((-.7, 0, -.35), (.7, .74, .35)); return k
def motor():
    """bebek lama generik tanpa merek. Depan = +Z"""
    k = K(); red = (.52, .07, .07); blk = (.07, .07, .075); ch = (.72, .72, .74)
    def wheel(z):
        a = np.linspace(0, 2 * np.pi, 25)[:-1]; k.tint = blk; k.tube('rubber', [(0, .275 + np.sin(t) * .245, z + np.cos(t) * .245) for t in a], .036, 8, closed=True); k.tint = ch; k.tube('chrome', [(0, .275 + np.sin(t) * .212, z + np.cos(t) * .212) for t in a], .014, 6, closed=True); k.cyl('chrome', (-.055, .275, z), (.055, .275, z), .035, .035, 10)
        for i in range(14): t = i * np.pi / 7; k.cyl('chrome', (.03 * (-1) ** i, .275, z), (0, .275 + np.sin(t) * .21, z + np.cos(t) * .21), .0025, .0025, 3, cap=False)
    wheel(.60); wheel(-.58)
    el = lambda w, h, n=18, p=.75: [(np.sign(np.cos(t)) * abs(np.cos(t)) ** p * w, np.sign(np.sin(t)) * abs(np.sin(t)) ** p * h) for t in np.linspace(0, 2 * np.pi, n, endpoint=False)]
    k.tint = red; sec = [(.02, .10, -.92, .74), (.075, .085, -.80, .71), (.115, .12, -.55, .65), (.12, .14, -.28, .60), (.085, .11, -.05, .55), (.06, .075, .14, .50), (.05, .07, .28, .55), (.05, .09, .38, .68), (.055, .085, .43, .80)]
    k.loft('gloss', [[(x, cy + y, z) for x, y in el(w, h)] for w, h, z, cy in sec])
    k.loft('gloss', [[(x, cy + y * .5, cz + y) for x, y in el(w, h)] for w, h, cz, cy in ((.03, .03, .41, .76), (.10, .055, .43, .82), (.135, .075, .43, .90), (.12, .06, .43, .97), (.06, .03, .42, 1.0))])
    for s in (-1, 1): k.loft('gloss', [[(s * (w0 + np.cos(t) * .012), y, z0 + np.sin(t) * .10) for t in np.linspace(0, 2 * np.pi, 10, endpoint=False)] for w0, y, z0 in ((.05, .80, .40), (.15, .70, .40), (.20, .52, .37), (.19, .36, .34), (.12, .27, .28))])
    k.loft('gloss', [[(np.cos(t) * w, .275 + np.sin(a) * .315 + np.sin(t) * .016 * np.sin(a), .60 + np.cos(a) * .315 + np.sin(t) * .016 * np.cos(a)) for t in np.linspace(0, 2 * np.pi, 10, endpoint=False)] for a, w in ((.35, .035), (.8, .055), (1.3, .06), (1.8, .06), (2.3, .055), (2.7, .04))])
    k.tint = blk; k.loft('seat', [[(x, cy + y, z) for x, y in el(w, h, 16, .6)] for w, h, z, cy in ((.05, .02, -.74, .80), (.12, .045, -.68, .80), (.135, .05, -.40, .785), (.13, .055, -.15, .765), (.10, .045, .03, .75), (.04, .02, .09, .74))])
    k.tint = (.4, .4, .42); k.loft('metal', [[(x, .33 + y, z) for x, y in el(w, h)] for w, h, z in ((.05, .06, -.18), (.11, .10, -.10), (.12, .11, .05), (.09, .09, .18), (.05, .05, .24))]); k.cyl('metal', (0, .36, .16), (0, .40, .34), .055, .06, 12)
    k.tint = ch; k.tube('chrome', [(.09, .30, .20), (.13, .20, .12), (.15, .19, -.10), (.16, .24, -.40), (.165, .30, -.75)], .026, 8, rs=[.016, .018, .02, .036, .040]); k.tint = blk
    for s in (-1, 1): k.tube('metal', [(s * .06, .90, .42), (s * .065, .60, .52), (s * .065, .275, .60)], .017, 7); k.tube('metal', [(s * .10, .62, -.45), (s * .10, .275, -.58)], .022, 7); k.cyl('rubber', (s * .12, .27, .02), (s * .24, .27, .02), .014, .014, 6); k.cyl('rubber', (s * .10, .36, -.42), (s * .20, .36, -.42), .012, .012, 6)
    k.tube('metal', [(-.33, .98, .30), (-.20, 1.0, .36), (0, .97, .42), (.20, 1.0, .36), (.33, .98, .30)], .011, 6)
    for s in (-1, 1): k.cyl('rubber', (s * .22, .998, .352), (s * .34, .978, .297), .017, .017, 8); k.tube('chrome', [(s * .20, 1.0, .37), (s * .25, 1.16, .36)], .005, 5); k.loft('metal', [[(s * .27 + np.cos(t) * r * 1.3, 1.20 + np.sin(t) * r, .36 + z) for t in np.linspace(0, 2 * np.pi, 12, endpoint=False)] for r, z in ((.02, .018), (.042, .010), (.046, -.004))])
    k.tint = (.96, .95, .88); k.loft('headlight', [[(np.cos(t) * r * 1.15, .915 + np.sin(t) * r * .85, z) for t in np.linspace(0, 2 * np.pi, 16, endpoint=False)] for r, z in ((.085, .47), (.075, .515), (.045, .535), (.005, .540))]); k.tint = (.75, .06, .05); k.loft('taillight', [[(x, .745 + y, z) for x, y in el(w, h, 12)] for w, h, z in ((.06, .035, -.90), (.055, .032, -.94), (.02, .015, -.955))]); k.tint = (.94, .94, .92); k.push((0, .57, -.96), rx=14); k.box('paint', (-.10, -.04, 0), (.10, .04, -.004)); k.pop(); k.tint = blk; k.tube('metal', [(-.05, .24, .02), (-.16, .05, -.08), (-.20, .008, -.10)], .010, 5); k.tint = (1, 1, 1); k.collide((-.25, 0, -.9), (.25, 1.0, .85)); return k
def boat():
    k = K(); n = 14; rings = []
    for u in np.linspace(-1, 1, 13):
        w = .52 * (1 - abs(u) ** 2.6) + .03; h = .40 + .30 * abs(u) ** 3; b = .02 + .28 * abs(u) ** 3; a = np.linspace(0, np.pi, 9); out = [(-np.cos(t) * w, h - (h - b) * np.sin(t) ** .7, u * 2.9) for t in a]; inn = [(-np.cos(t) * w * .90, h - (h - b - .04) * np.sin(t) ** .7, u * 2.82) for t in a[::-1]]; rings.append(out + inn)
    k.tint = (.72, .80, .82); k.loft('ulin', rings, cap=False); k.tint = (1, 1, 1)
    for z in (-1.4, 0, 1.3): k.box('papan', (-.44, .30, z - .11), (.44, .325, z + .11), uvrot=True)
    k.tint = (.2, .2, .22); k.push((0, .52, -2.55)); k.box('metal', (-.13, 0, -.16), (.13, .22, .16)); k.cyl('metal', (0, .05, -.1), (0, -.45, -1.5), .016, .016, 6); k.pop(); k.tint = (1, 1, 1); return k
def fish():
    k = K(); k.tint = (.72, .76, .80); k.cyl('zinc', (0, 0, 0), (0, .16, 0), .22, .27, 18, cap=False); k.cyl('zinc', (0, .16, 0), (0, .01, 0), .265, .215, 18, cap=False); k.cyl('zinc', (0, 0, 0), (0, .01, 0), .22, .22, 18)
    for i in range(9): k.push((R.uniform(-.11, .11), .06 + i * .012, R.uniform(-.08, .08)), R.uniform(0, 180)); k.tint = (.50, .56, .60); k.loft('gloss', [[(x, np.sin(t) * h, np.cos(t) * w) for t in np.linspace(0, 2 * np.pi, 8, endpoint=False)] for x, h, w in ((-.14, .002, .002), (-.09, .022, .010), (-.02, .032, .015), (.06, .018, .009), (.10, .008, .004), (.14, .034, .002))]); k.pop()
    k.tint = (1, 1, 1); return k
def flagpole():
    k = K(); k.box('concrete', (-.9, 0, -.9), (.9, .18, .9), c=True); k.box('concrete', (-.55, .18, -.55), (.55, .36, .55), c=True); k.tint = (.92, .92, .92); k.cyl('metal', (0, .36, 0), (0, 8.2, 0), .045, .03, 10); k.tint = (.85, .7, .3); k.cyl('metal', (0, 8.2, 0), (0, 8.32, 0), .05, .01, 8); k.tint = (1, 1, 1); k.at('flag', (0, 8.0, 0)); return k
def pole():
    k = K(); k.cyl('concrete', (0, 0, 0), (0, 8, 0), .15, .10, 8); k.box('metal', (-.9, 7.4, -.05), (.9, 7.5, .05))
    for x in (-.8, -.3, .3, .8): k.cyl('paint', (x, 7.5, 0), (x, 7.62, 0), .035, .03, 6)
    k.collide((-.15, 0, -.15), (.15, 3, .15)); return k
def fence():
    k = K(); k.box('dado', (-1.5, 0, -.07), (1.5, .55, .07)); k.box('concrete', (-1.5, .55, -.09), (1.5, .60, .09)); k.box('dado', (-1.5, .6, -.10), (-1.30, 1.45, .10)); k.box('concrete', (-1.53, 1.45, -.13), (-1.27, 1.52, .13)); k.tint = (.18, .30, .28)
    for x in np.arange(-1.15, 1.5, .15): k.box('metal', (x - .008, .60, -.008), (x + .008, 1.38, .008))
    for y in (.68, 1.26): k.box('metal', (-1.3, y, -.012), (1.5, y + .03, .012))
    k.tint = (1, 1, 1); k.collide((-1.5, 0, -.1), (1.5, 1.6, .1)); return k
def pot():
    k = K(); k.tint = (.62, .34, .24); k.cyl('concrete', (0, 0, 0), (0, .28, 0), .12, .18, 12, cap=False); k.cyl('concrete', (0, .24, 0), (0, .25, 0), .165, .165, 12); k.tint = (1, 1, 1)
    for i in range(9): a = i * .7; k.push((0, .24, 0), np.degrees(a), rx=R.uniform(10, 38)); k.card((0, .5, .25, .74), [(-.14, 0, 0), (.14, 0, 0), (.14, .42, .02), (-.14, .42, .02)], (0, 1, .3)); k.pop()
    return k
# ---------- tumbuhan ----------
def frond(k, base, yaw, pitch, L, w, droop, cell, seg=5, tw=0):
    p = V(*base); a = np.radians(yaw); f = V(np.sin(a), 0, np.cos(a)); s = V(np.cos(a), 0, -np.sin(a)); e = np.radians(pitch); pts = [p]; n = []
    for i in range(seg): d = f * np.cos(e) + V(0, 1, 0) * np.sin(e); p = p + d * L / seg; pts.append(p); e -= np.radians(droop) / seg * (.5 + i / seg)
    pts = np.array(pts); u0, v0, u1, v1 = cell; wd = lambda t: w * (.35 + .65 * np.sin(np.pi * min(1, .15 + .8 * t)))
    for i in range(seg):
        t0, t1 = i / seg, (i + 1) / seg; q = [pts[i] - s * wd(t0) + V(0, -.10 * w * 0, 0), pts[i] + s * wd(t0), pts[i + 1] + s * wd(t1), pts[i + 1] - s * wd(t1)]; vb, vt = v1 + (v0 - v1) * t0, v1 + (v0 - v1) * t1; up = V(0, 1, 0) * .8 + f * .25; hw = (u1 - u0) / 2; um = (u0 + u1) / 2; r0, r1 = .5, .5
        for sd in (-1, 1):  # dua sisi tulang daun, sedikit menekuk
            dn = V(0, -w * .28, 0); A = [pts[i], pts[i] + sd * s * wd(t0) + dn, pts[i + 1] + sd * s * wd(t1) + dn, pts[i + 1]]; U = [[um, vb], [um + sd * hw, vb], [um + sd * hw, vt], [um, vt]]; nn = up + sd * s * .35; nn /= np.linalg.norm(nn); k.poly('leaves', A if sd > 0 else A[::-1], U if sd > 0 else U[::-1], smooth=[nn] * 4)
PALM = (.03, .01, .47, .49); BAN = (.62, .01, .88, .49); CLU = (.01, .51, .24, .74 + .24); BLA = (.5, .52, 1., 1.)
CLUS = (.005, .505, .245, .745); 
def oilpalm(seed=1, n=24, seg=5, h=3.2):
    r = np.random.default_rng(seed); k = K(); k.cyl('bark', (0, -.2, 0), (0, h, 0), .34, .27, 9, uvt=1.); k.tint = (.8, .72, .6)
    for i in range(16 if seg > 3 else 0): a = i * 2.4; y = h * (.35 + .62 * i / 16); k.push((np.sin(a) * .24, y, np.cos(a) * .24), np.degrees(a), rx=38); k.box('bark', (-.07, 0, -.03), (.07, .34, .04)); k.pop()
    k.tint = (1, 1, 1)
    for i in range(n): t = i / n; k.tint = (1.0 - .25 * t,) * 3; frond(k, (0, h + .05, 0), i * 137.5 + r.normal(0, 6), 74 - 78 * t + r.normal(0, 5), r.uniform(2.9, 3.6), .58, 75 + 25 * t, PALM, seg)
    k.tint = (1, 1, 1); k.collide((-.35, 0, -.35), (.35, 2.5, .35)); return k
def coconut(seed=2):
    r = np.random.default_rng(seed); k = K(); pts = [(0, -.2, 0), (.10, 1.5, 0), (.32, 3.5, .05), (.68, 5.6, .1), (1.0, 7.4, .12)]; k.tube('bark', pts, .15, 8, rs=[.21, .16, .13, .115, .11]); top = pts[-1]
    for i in range(18): t = i / 18; k.tint = (1.05 - .25 * t,) * 3; frond(k, top, i * 137.5, 70 - 95 * t + r.normal(0, 4), r.uniform(2.7, 3.3), .46, 80, PALM, 5)
    k.tint = (.45, .52, .22)
    for i in range(7): a = i * .9; c = V(*top) + V(np.cos(a) * .22, -.22, np.sin(a) * .22); k.loft('paint', [[c + V(np.cos(t) * q, y, np.sin(t) * q) for t in np.linspace(0, 2 * np.pi, 8, endpoint=False)] for q, y in ((.02, -.14), (.09, -.08), (.11, 0), (.08, .09), (.02, .13))], cap=False)
    k.tint = (1, 1, 1); k.collide((-.2, 0, -.2), (.2, 2.5, .2)); return k
def banana(seed=3):
    r = np.random.default_rng(seed); k = K()
    for s, (x, z) in enumerate(((0, 0), (.55, .3), (-.35, .5))):
        h = (2.0, 1.4, 1.1)[s]; k.tint = (.62, .72, .42); k.cyl('bark', (x, -.1, z), (x, h, z), .12, .075, 8); k.tint = (1, 1, 1)
        for i in range(8): t = i / 8; k.tint = (1.05 - .2 * t,) * 3; frond(k, (x, h, z), i * 137.5 + s * 40, 78 - 60 * t, r.uniform(1.3, 1.9) * (.6 + .2 * h), .30, 90, BAN, 4)
    k.tint = (1, 1, 1); return k
def tree(seed=5, h=5.5, spread=2.4, cards=90):
    r = np.random.default_rng(seed); k = K(); k.tube('bark', [(0, -.2, 0), (.05, h * .25, .03), (.12, h * .5, -.05), (.05, h * .75, 0)], .2, 8, rs=[.26, .19, .15, .08]); C = V(.05, h * .78, 0); E = V(spread, h * .30, spread)
    for i in range(6): a = i * 1.05 + r.normal(0, .2); e = V(np.cos(a) * spread * .7, h * r.uniform(.62, .95), np.sin(a) * spread * .7); m = V(np.cos(a) * spread * .25, h * .58, np.sin(a) * spread * .25); k.tube('bark', [(.1, h * (.36 + .05 * i), 0), m, e], .05, 5, rs=[.09, .06, .02])
    for i in range(cards):
        d = r.normal(size=3); d /= np.linalg.norm(d); d[1] = abs(d[1]) * .9 - .25; p = C + d * E * r.uniform(.55, 1.0) ** .6; q = r.uniform(.75, 1.25); u = np.cross(d, r.normal(size=3)); u /= np.linalg.norm(u); w = np.cross(d, u); w = w * .8 + d * .3; k.tint = (np.clip(.62 + .38 * (p[1] - C[1] + E[1]) / (2 * E[1]), .5, 1.05),) * 3; nn = d * .75 + V(0, .5, 0); nn /= np.linalg.norm(nn); k.card(CLUS, [p - u * q - w * q, p + u * q - w * q, p + u * q + w * q, p - u * q + w * q], nn)
    k.tint = (1, 1, 1); k.collide((-.25, 0, -.25), (.25, 2.5, .25)); return k
def bush(seed=6, s=.8, n=16):
    r = np.random.default_rng(seed); k = K()
    for i in range(n): d = r.normal(size=3); d /= np.linalg.norm(d); d[1] = abs(d[1]); p = d * V(s, s * .7, s) * r.uniform(.4, .9); q = s * r.uniform(.45, .7); u = np.cross(d, [0, 1, .1]); u /= np.linalg.norm(u) + 1e-6; w = np.cross(u, d); w = w * .8 + V(0, .4, 0); k.tint = (.65 + .4 * p[1] / s,) * 3; k.card(CLUS, [p - u * q - w * q, p + u * q - w * q, p + u * q + w * q, p - u * q + w * q], (d + V(0, .7, 0)) / np.linalg.norm(d + V(0, .7, 0)))
    k.tint = (1, 1, 1); return k
def grassclump(seed=7):
    r = np.random.default_rng(seed); k = K()
    for i in range(3): a = i * 60 + r.normal(0, 8); k.push((r.normal(0, .06), 0, r.normal(0, .06)), a); k.poly('leaves', [(-.34, -.03, 0), (.34, -.03, 0), (.34, .42, .03), (-.34, .42, .03)], [[.5, 1], [1, 1], [1, .53], [.5, .53]], smooth=[(0, 1, 0)] * 4); k.pop()
    return k
def pintu(w=.9, h=2.1, tint=(.62, .78, .80)):
    """daun pintu lepas; engsel di titik nol, membuka ke arah +z"""
    k = K(); k.tint = tint; k.box('papan', (0, .01, -.02), (w, h, .02), uvrot=True); k.tint = tuple(np.array(tint) * .86)
    for a, b in ((.12, .95), (1.08, h - .14)):
        for s in (-1, 1): k.box('papan', (.12, a, s * .02), (w - .12, b, s * .028), uvrot=True)
    k.tint = (1, 1, 1)
    for s in (-1, 1): k.box('metal', (w - .12, .96, s * .02), (w - .05, 1.10, s * .026)); k.cyl('chrome', (w - .085, 1.04, s * .02), (w - .085, 1.04, s * .07), .011, .011, 6); k.tube('chrome', [(w - .085, 1.04, s * .07), (w - .13, 1.04, s * .075), (w - .20, 1.035, s * .07)], .010, 6)
    return k
def mading():
    from buildings import mading as m
    k = K(); [k.box('ulin', (x - .04, 0, -.03), (x + .04, 1.95, .03), uvrot=True) for x in (-.8, .8)]; m(k, 0, .03, .75, 1.7); k.box('zinc', (-1.05, 1.95, -.22), (1.05, 1.98, .42)); k.collide((-.85, 0, -.05), (.85, 1.8, .1)); return k
def sepeda():
    """sepeda murid yang diparkir"""
    k = K(); c = (.16, .30, .48)
    for z in (-.52, .52):
        t = np.linspace(0, 2 * np.pi, 19)[:-1]; k.tint = (1, 1, 1); k.tube('rubber', [(0, .33 + np.sin(a) * .31, z + np.cos(a) * .31) for a in t], .019, 5, closed=True); k.tint = (.8, .8, .82); k.tube('chrome', [(0, .33 + np.sin(a) * .285, z + np.cos(a) * .285) for a in t], .008, 4, closed=True); [k.cyl('metal', (0, .33, z), (0, .33 + np.sin(a) * .285, z + np.cos(a) * .285), .003, .003, 3, cap=False) for a in t[::2]]; k.cyl('metal', (-.05, .33, z), (.05, .33, z), .022, .022, 6)
    k.tint = c; T = lambda a, b, q=.016: k.cyl('gloss', a, b, q, q, 6)
    T((0, .30, -.02), (0, .78, -.16)); T((0, .30, -.02), (0, .72, .34)); T((0, .74, -.14), (0, .76, .34)); T((0, .33, -.52), (0, .30, -.02), .011); T((0, .33, -.52), (0, .72, -.15), .010); T((0, .80, .33), (0, .33, .52)); k.tint = (.8, .8, .82); k.cyl('chrome', (0, .76, .33), (0, .98, .29), .012, .012, 6); k.tube('chrome', [(-.27, .99, .16), (-.22, 1.0, .27), (0, .99, .29), (.22, 1.0, .27), (.27, .99, .16)], .011, 6); k.tint = (1, 1, 1); k.box('seat', (-.07, .84, -.28), (.07, .89, -.04)); k.cyl('chrome', (0, .76, -.155), (0, .85, -.17), .012, .012, 6); [k.box('rubber', (s * .06 - .04, .15 if s > 0 else .43, -.06), (s * .06 + .04, .17 if s > 0 else .45, .03)) for s in (-1, 1)]; k.tint = (.5, .5, .5); k.cyl('metal', (.05, .30, -.05), (.18, .02, -.12), .008, .008, 4); k.collide((-.2, 0, -.8), (.2, 1, .8)); return k
def ayam(warna=(.62, .34, .16), jantan=False):
    """ayam kampung"""
    k = K(); B = lambda c, rx, ry, rz, n=8: [[(c[0] + np.cos(t) * np.sin(p) * rx, c[1] + np.sin(t) * np.sin(p) * ry, c[2] + np.cos(p) * rz) for t in np.linspace(0, 2 * np.pi, n, endpoint=False)] for p in np.linspace(.12, np.pi - .12, 6)]
    k.tint = warna; k.loft('paint', B((0, .21, 0), .075, .085, .13)); k.loft('paint', B((0, .31, .10), .036, .075, .036)); k.loft('paint', B((0, .375, .125), .030, .030, .036)); k.tint = tuple(np.array(warna) * .55)
    for i in range(6 if jantan else 4): k.push((0, .24, -.10), 0, -38 - 13 * i); k.poly('paint', [(-.02, 0, 0), (.02, 0, 0), (.012, .20 if jantan else .12, -.01 * i), (-.012, .20 if jantan else .12, -.01 * i)]); k.poly('paint', [(-.02, 0, 0), (.02, 0, 0), (.012, .20 if jantan else .12, -.01 * i), (-.012, .20 if jantan else .12, -.01 * i)][::-1]); k.pop()
    k.tint = (.78, .12, .08); h = .05 if jantan else .022; [k.poly('paint', [(0, .395, .10), (0, .395, .155), (0, .395 + h, .125)][::s]) for s in (1, -1)]; k.tint = (.86, .62, .18); k.cyl('paint', (0, .372, .155), (0, .366, .19), .010, .001, 5)
    for s in (-1, 1): k.cyl('paint', (s * .035, .0, .01), (s * .035, .14, 0), .006, .006, 4, cap=False); k.box('paint', (s * .035 - .022, 0, -.01), (s * .035 + .022, .006, .05))
    k.tint = (1, 1, 1); return k
def kardus():
    """kardus berisi buku, tutupnya terbuka sedikit"""
    k = K(); c = (.62, .46, .30); w, h, d = .21, .27, .15; k.tint = c
    for a, b in (((-w, 0, -d), (w, h, -d + .006)), ((-w, 0, d - .006), (w, h, d)), ((-w, 0, -d), (-w + .006, h, d)), ((w - .006, 0, -d), (w, h, d)), ((-w, 0, -d), (w, .006, d))): k.box('paint', a, b)
    for z, rx in ((-d, 24), (d, -31)): k.push((0, h, z), 0, rx); k.box('paint', (-w, 0, -.003), (w, .13, .003)); k.pop()
    q = np.random.default_rng(5); x = -w + .02
    while x < w - .045: t = q.uniform(.018, .034); k.tint = [(.24, .36, .56), (.64, .22, .18), (.88, .84, .70), (.22, .46, .34)][q.integers(4)]; k.box('paint', (x, .008, -d + .015), (x + t, h - q.uniform(.02, .06), d - .02)); x += t + .002
    k.tint = (.80, .74, .60); k.box('paint', (-w - .001, h * .45, -.03), (-w, h * .60, .03)); k.box('paint', (-.09, .10, d), (.09, .19, d + .0015)); k.tint = (1, 1, 1); return k
def tongsampah(): k = K(); k.tint = (.16, .16, .17); k.cyl('rubber', (0, 0, 0), (0, .55, 0), .24, .27, 12, cap=False); k.cyl('rubber', (0, .42, 0), (0, .43, 0), .25, .25, 12); k.tint = (1, 1, 1); return k
def rambu():
    k = K(); k.tint = (.75, .75, .76); k.cyl('metal', (0, 0, 0), (0, 2.3, 0), .03, .03, 7); k.tint = (.93, .70, .10); k.push((0, 2.05, .035), 0, 0, 45); k.box('paint', (-.24, -.24, 0), (.24, .24, .01)); k.pop(); k.tint = (.05, .05, .05)
    for x, h in ((-.09, .20), (.07, .24)): k.box('paint', (x - .025, 1.93, .046), (x + .025, 1.93 + h * .7, .05)); k.cyl('paint', (x, 1.96 + h * .7, .046), (x, 1.96 + h * .7, .05), .03, .03, 8)
    k.tint = (1, 1, 1); return k
def ember_jemur(): return bucket()
ALL = dict(kardus=kardus, pintu=pintu, pintu_rumah=lambda: pintu(.85, 2.0, (.52, .66, .70)), mading=mading, sepeda=sepeda, ayam=ayam, ayam_jago=lambda: ayam((.34, .13, .07), True), rambu=rambu, tongsampah=tongsampah, desk=desk, chair=chair, chair_broken=lambda: chair(True), tdesk=tdesk, cupboard=cupboard, shelf=shelf, papers=papers, books=books, laptop=laptop, bucket=bucket, broom=broom, bed=bed, stove=stove, lamp=lamp, stool=stool, table=table, motor=motor, boat=boat, fish=fish, flagpole=flagpole, pole=pole, fence=fence, pot=pot,
           oilpalm=oilpalm, oilpalm_lo=lambda: oilpalm(1, 14, 3), coconut=coconut, banana=banana)
