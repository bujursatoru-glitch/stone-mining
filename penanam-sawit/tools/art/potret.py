"""Potret dialog 96x96: model orang yang sama diperbesar, wajah digambar ulang dengan rincian dan lima raut muka."""
from orang import *

RAUT = ('biasa', 'senang', 'cemas', 'marah', 'kaget')
IRIS = {'sawo': 'matang'}


def potret(nama, raut='biasa', S=96):
    tidur = raut == 'tidur'; sp = dict(ORANG[nama]); sp['kepala'] = 'rambut' if tidur else sp['kepala']; sp['naik_topi'] = {'helm': 2.0, 'topi': .8, 'kain_topi': .9, 'topi_mundur': .5, 'helm_damkar': 2.0, 'topi_dinas': 1.0, 'topi_koki': .8, 'topi_lebar': 1.1, 'ikat': .3}.get(sp['kepala'], 0); k = 3.15 / (.55 + .45 * sp['tinggi']); p = pose(hr=(.0, .02, .03 if raut != 'cemas' else -.05), tl=('fk', .05, .12, .15), tk=('fk', .05, .12, .15))
    g, J = tubuh(sp, p); c = J['K'] + np.array([0, 0, -3.4 * J['hs']])
    T = []
    for t in g.t: q = np.array(t, float).reshape(-1, 8); q[:, :3] = (q[:, :3] - c) * k; T.append(q.reshape(np.shape(t)))
    g.t = T; yaw = .30; h = rupa(g, S, S, S // 2 - 1, S // 2 + 6, yaw, pitch=math.radians(8), tajam=3.4, tepi=.30); cv = h.cv
    K, Rh, hs, mw = J['K'], J['Rh'], J['hs'], sp['muka']; sk = KULIT[sp['kulit']]; hr = RAMBUT[sp['rambut']]; part = J['part_kepala']; pr = bool(sp.get('lentik')); tua = sp['rambut'] in ('uban', 'abu'); muda = sp['tinggi'] < .87
    at = lambda x, y, z: h.titik((K + Rh @ (np.array([x, y, z]) * hs) - c) * k)[:2]
    M = h.P == part; B = h.cv.arr().copy()

    def cap(x, y, col, a=1., paksa=False):
        x, y = int(math.floor(x)), int(math.floor(y))
        if 0 <= x < S and 0 <= y < S and (paksa or M[y, x]): o = cv.get(x, y); cv.px(x, y, col if a >= 1 else mix(o[:3], col, a))

    def oval(cx, cy, rx_, ry_, col, a=1.):
        for y in range(int(cy - ry_) - 1, int(cy + ry_) + 2):
            for x in range(int(cx - rx_) - 1, int(cx + rx_) + 2):
                if ((x + .5 - cx) / rx_) ** 2 + ((y + .5 - cy) / ry_) ** 2 <= 1: cap(x, y, col, a)

    def garis(pts, col, w=1, a=1.):
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = int(max(abs(x1 - x0), abs(y1 - y0)) * 1.5) + 1
            for i in range(n + 1):
                x, y = x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n
                for q in range(w): cap(x, y + q, col, a)
    f = lambda x, z: at(x * mw, -math.sqrt(max(.05, 1 - (x / 5.1) ** 2 - (z / 7.5) ** 2)) * 5.4, z)
    pipi = mix(sk[3], rgb('cf5a48'), .34 if pr else .16)
    for s in (-1, 1): x, y = f(s * 3.1, -1.9); oval(x, y, 4.2 if s < 0 else 3.6, 2.8, pipi, .55)
    class L: pass
    q = L(); q.cv, q.Z, q.R = cv, h.Z, h.R; q.titik = lambda v: h.titik((np.asarray(v) - c) * k); kancing(q, sp, p, J, 3)
    # mata
    for s in (-1, 1):
        x, y = f(s * 2.05, .35); w = 3.7 if s < 0 else 3.3; hgt = 2.7 if not muda else 3.2
        oval(x, y - .2, w + 1, hgt + 1.1, sk[1], .45)
        if tidur:
            garis([(x - w, y - .3), (x - w * .4, y + 1.2), (x + w * .4, y + 1.2), (x + w, y - .3)], INK, 1); garis([(x - w * .6, y + 2.4), (x + w * .6, y + 2.4)], sk[1], 1, .5)
        elif raut == 'senang':
            garis([(x - w, y + 1.2), (x - w * .4, y - .9), (x + w * .4, y - .9), (x + w, y + 1.2)], INK, 2 if pr else 1); garis([(x - w + 1, y + 1.6), (x + w - 1, y + 1.6)], sk[1])
        else:
            oval(x, y, w, hgt, (246, 240, 230)); garis([(x - w + .5, y - hgt + .9), (x + w - .5, y - hgt + .9)], mix((246, 240, 230), sk[1], .5))
            ix = x + .8; oval(ix, y, 2.1 + .2 * muda - .5 * (raut == 'kaget'), hgt - .7 * (raut == 'kaget'), rgb('3a2218')); oval(ix, y + .3, 1.2, 1.4, rgb('120b0c')); cap(ix - 1.2, y - 1.4, (255, 255, 255)); cap(ix - .2, y - 1.4, (255, 255, 255)); cap(ix + 1, y + 1.2, rgb('7a4a30'))
            garis([(x - w - .4, y - hgt * .35), (x - w * .5, y - hgt - .3), (x + w * .5, y - hgt - .3), (x + w + .4, y - hgt * .3)], INK, 2 if pr else 1); garis([(x - w * .7, y + hgt + .1), (x + w * .7, y + hgt + .1)], sk[1])
            if pr: cap(x + s * (w + .8), y - hgt * .7, INK); cap(x + s * (w + 1.6), y - hgt * .7 - 1, INK)
        if sp.get('kaca') == 'hitam':
            oval(x, y + .3, w + 2.2, hgt + 2, (20, 23, 31)); garis([(x - 2.4, y - 1.6), (x + .4, y - 1.6)], (92, 106, 126)); garis([(x - 3, y - .6), (x - 1.4, y - .6)], (64, 76, 94))
        elif sp.get('kaca'):
            fr = (46, 50, 60)
            for a_ in np.linspace(0, TAU, 60): cap(x + math.cos(a_) * (w + 2), y + math.sin(a_) * (hgt + 2.2), fr, 1, True)
            for q in range(3): cap(x - 2 + q, y - 3 + (2 - q), (255, 255, 255), .5)
        # alis
        bx, by = f(s * 2.1, 2.55); by += {'marah': 1.2, 'kaget': -2.2}.get(raut, 0); d = {'biasa': .4, 'senang': -.4, 'cemas': -1.6, 'tidur': -.5, 'marah': 2.4, 'kaget': -.2}[raut] * s; q = 4.6 if not pr else 4.0; al = hr[1] if not tua else hr[2]
        garis([(bx - q, by + (1 if s < 0 else 0) + d), (bx - q * .2, by - 1), (bx + q, by + (1 if s > 0 else 0) - d)], al, 2 if not pr else 1, .92)
    if sp.get('kaca'): a_, b_ = f(-.7, .5), f(.7, .5); garis([a_, b_], (46, 50, 60))
    # hidung
    x, y = at(.1, -6.2, -1.25); garis([(x + 1.6, y - 5), (x + 2.6, y - 1)], sk[1], 1, .7); garis([(x - 2, y + 1.2), (x - .4, y + 2), (x + 1.2, y + 2), (x + 2.6, y + 1)], sk[0], 1, .75); cap(x - .2, y - 1.4, sk[4]); cap(x + .8, y - 1.4, sk[4]); cap(x - .2, y - 2.4, sk[4], .7)
    # mulut
    x, y = f(.15, -3.55); bb = mix(sk[1], rgb('b0403c'), .5 if not pr else .72); w = 4.4
    if raut == 'senang':
        garis([(x - w - 1, y - 1.6), (x - w * .5, y), (x + w * .5, y), (x + w + 1, y - 1.6)], rgb('4a1a1c')); garis([(x - w * .7, y), (x + w * .7, y)], (246, 240, 230)); garis([(x - w * .7, y + 1), (x + w * .7, y + 1)], rgb('4a1a1c')); garis([(x - w * .4, y + 2), (x + w * .4, y + 2)], bb)
    elif raut == 'marah': garis([(x - w * .9, y + 1.6), (x - w * .5, y - .6), (x + w * .5, y - .6), (x + w * .9, y + 1.6)], rgb('4a1a1c')); garis([(x - w * .5, y), (x + w * .5, y)], (246, 240, 230)); garis([(x - w * .6, y + 1), (x + w * .6, y + 1)], rgb('4a1a1c'))
    elif raut == 'kaget': oval(x, y + .8, 2.6, 3.2, rgb('4a1a1c')); oval(x, y + 2.2, 1.6, 1.2, rgb('a8484a'))
    elif raut == 'cemas': garis([(x - w * .8, y + 1), (x - w * .2, y - .4), (x + w * .3, y - .4), (x + w * .9, y + 1)], sk[0]); garis([(x - 1.6, y + 1.6), (x + 1.8, y + 1.6)], bb, 1, .7)
    else: garis([(x - w, y - .6), (x - w * .4, y + .2), (x + w * .5, y + .2), (x + w, y - .8)], mix(sk[0], bb, .35)); garis([(x - w * .5, y + 1.3), (x + w * .6, y + 1.3)], bb, 1, .8)
    garis([(x - 1.6, y + 4.2), (x + 1.8, y + 4.2)], sk[1], 1, .5)
    if 'kumis' in sp:
        c_ = RAMBUT[sp['kumis']]; x, y = f(.15, -2.75)
        tp = bool(sp.get('tipis')); y -= 1.2 * tp
        for q in range(-6 + tp, 7 - tp): t = abs(q) / 6; hh = (2.6 if not tp else .7) * (1 - t ** 2) + (.8 if not tp else .4); [cap(x + q, y + t * t * 2.2 - .4 + z, c_[3 if z == 0 and q < 2 else (2 if z < hh - 1 else 1)]) for z in range(int(hh) + 1)]
        if sp['kumis'] == 'uban':
            x, y = f(.15, -5.4); [cap(x + q, y - 1 + z, c_[2 + (q + z) % 2]) for q in range(-4, 5) for z in range(4 - abs(q) // 2)]
    if 'janggut' in sp:
        c_ = RAMBUT[sp['janggut']]
        for q in range(-9, 10):
            x, y = f(q * .36, -5.0 + abs(q) * .16)
            for z in range(5 - abs(q) // 4): cap(x, y - 1 + z, c_[2 if (q + z) % 3 else 1], .9)
        x, y = f(.15, -2.75); [cap(x + q, y + 1 + (abs(q) > 4), c_[2]) for q in range(-5, 6)]
    if tua or (sp['kepala'] == 'peci' and not sp.get('muda')):
        for s in (-1, 1): x, y = f(s * 3.6, -1.5); garis([(x, y), (x + s * 1.2, y + 4)], sk[1], 1, .6); x, y = f(s * 3.9, .2); garis([(x, y), (x + s * 2, y - 1)], sk[1], 1, .6)
        for z in (3.7, 4.4): a_, b_ = f(-1.8, z), f(1.8, z); garis([a_, b_], sk[1], 1, .5)
    if nama == 'andi': x, y = f(-3.4, -2.6); garis([(x, y), (x + 4, y + 1)], rgb('2b2f36'), 1, .5); garis([(x + 1, y + 2), (x + 3, y + 2)], rgb('2b2f36'), 1, .4)
    if muda:
        for s in (-1, 1): x, y = f(s * 2.7, -1.2); cap(x, y, sk[1]); cap(x + 2, y + 1, sk[1])
    A = cv.arr(); A[A[..., 3] == 0] = 0; cv.setarr(A); return cv


if __name__ == '__main__':
    import sys
    n = list(ORANG); im = Image.new('RGBA', (96 * 10, 96 * (3 + (len(n) - 11) // 10)), (70, 104, 92, 255))
    for i, q in enumerate(n): im.alpha_composite(potret(q).im, (i % 10 * 96, (i // 10 + (i >= 20)) * 96))
    for i, (q, r) in enumerate((('petani', 'senang'), ('petani', 'cemas'), ('bu_sari', 'senang'), ('bu_sari', 'cemas'), ('pak_joko', 'senang'), ('pak_tani', 'cemas'), ('rina', 'senang'), ('warga_b', 'senang'), ('bu_maya', 'cemas'), ('pak_rahmat', 'senang'))): im.alpha_composite(potret(q, r).im, (i * 96, 192))
    im.resize((im.width * 2, im.height * 2), 0).convert('RGB').save(sys.argv[1])
