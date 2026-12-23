"""Tile 32 px. Setiap medan punya tekstur 128x128 yang menyambung; tepi memakai 16 topeng sudut (marching squares)."""
import random
from px import *

T = 32
N = 4            # fase 4x4 tile
S = T * N


def tex_grass(rp, seed, flowers=True, contrast=1.0):
    n1, n2 = vnoise(S, S, 32, seed), vnoise(S, S, 8, seed + 1)
    rnd = random.Random(seed)
    cv = Cv(S, S)
    A = np.zeros((S, S, 4), np.uint8); A[..., 3] = 255
    v = n1 * .65 + n2 * .35
    ys, xs = np.mgrid[0:S, 0:S]
    dith = ((xs + ys) % 2) * .035
    A[..., :3] = rp[2]
    A[v + dith < .40] = (*mix(rp[2], rp[1], .42 * contrast), 255)
    A[v + dith < .30] = (*mix(rp[2], rp[1], .75 * contrast), 255)
    A[v - dith > .66] = (*mix(rp[2], rp[3], .40 * contrast), 255)
    cv.setarr(A)

    def put(x, y, c):
        cv.px(x % S, y % S, c)
    for _ in range(170):
        x, y = rnd.randrange(S), rnd.randrange(S)
        k = rnd.random()
        dk, lt = mix(rp[1], rp[2], .15), mix(rp[2], rp[3], .8)
        if k < .6:
            put(x, y, dk); put(x, y - 1, lt); put(x + 2, y, dk); put(x + 2, y - 1, lt); put(x + 1, y + 1, dk)
        else:
            put(x, y, lt); put(x, y - 1, lt); put(x + 1, y, dk)
    if flowers:
        for _ in range(7):
            x, y = rnd.randrange(S), rnd.randrange(S)
            c = rnd.choice([rgb('fff4d0'), rgb('f7c95c'), rgb('f3a0b0')])
            for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
                put(x + dx, y + dy, c)
            put(x, y, rgb('e59a34')); put(x, y + 2, rp[1])
    return cv


def tex_dirt(rp, seed, pebbles=70, tracks=False):
    n1, n2 = vnoise(S, S, 32, seed), vnoise(S, S, 8, seed + 1)
    rnd = random.Random(seed)
    A = np.zeros((S, S, 4), np.uint8); A[..., 3] = 255
    v = n1 * .6 + n2 * .4
    ys, xs = np.mgrid[0:S, 0:S]
    d = ((xs + ys) % 2) * .03
    A[..., :3] = rp[2]
    A[v + d < .40] = (*mix(rp[2], rp[1], .45), 255)
    A[v - d > .62] = (*mix(rp[2], rp[3], .5), 255)
    cv = Cv(S, S).setarr(A)
    for _ in range(pebbles):
        x, y = rnd.randrange(S), rnd.randrange(S)
        cv.px(x, y, rp[1]); cv.px((x + 1) % S, y, rp[3])
        if rnd.random() < .3:
            cv.px(x, (y - 1) % S, rp[4]); cv.px((x + 1) % S, (y - 1) % S, rp[3]); cv.px(x, (y + 1) % S, rp[1])
    return cv


def tex_soil(seed):
    """Tanah kebun: alur gulud mendatar dan sisa daun."""
    rp = R['soil']
    cv = tex_dirt(rp, seed, 40)
    rnd = random.Random(seed)
    for y in range(0, S, 8):
        for x in range(S):
            w = int(math.sin(x * 2 * math.pi / 64 + y) * 1.2)
            g = cv.get(x, (y + w) % S)
            cv.px(x, (y + w) % S, mix(g, rp[1], .7)); cv.px(x, (y + w - 1) % S, mix(cv.get(x, (y + w - 1) % S), rp[3], .55))
    for _ in range(46):
        x, y = rnd.randrange(S), rnd.randrange(S)
        c = rnd.choice([R['grass'][2], R['grass'][1], R['frondold'][3]])
        cv.px(x, y, c); cv.px((x + 1) % S, y, c)
        if rnd.random() < .5:
            cv.px(x, (y - 1) % S, R['grass'][3])
    return cv


def tex_water(seed):
    rp = R['water']
    n = vnoise(S, S, 32, seed) * .6 + vnoise(S, S, 16, seed + 3) * .4
    A = np.zeros((S, S, 4), np.uint8); A[..., 3] = 255
    A[..., :3] = rp[1]
    A[n < .40] = (*mix(rp[1], rp[0], .28), 255)
    A[n > .64] = (*mix(rp[1], rp[2], .28), 255)
    return Cv(S, S).setarr(A)


def tex_pave(seed):
    rp = R['stone']
    cv = Cv(S, S); rnd = random.Random(seed)
    cv.rect(0, 0, S, S, rp[2])
    for y in range(0, S, 16):
        off = 8 if (y // 16) % 2 else 0
        for x in range(-16, S, 16):
            c = mix(rp[2], rp[rnd.choice((1, 3, 3, 2))], .45)
            cv.rect(x + off, y, 15, 15, c); cv.rect(x + off, y, 15, 1, mix(c, rp[4], .35)); cv.rect(x + off, y + 14, 15, 1, mix(c, rp[1], .5))
            if x + off + 15 >= S:
                cv.rect(x + off - S, y, 15, 15, c)
    A = cv.arr(); m = A[..., 3] == 0; A[m] = (*rp[1], 255)
    return cv.setarr(A)


def corner_field(mask, noise, amp, ox, oy):
    """mask bit: 1 kiri-atas, 2 kanan-atas, 4 kanan-bawah, 8 kiri-bawah. Kembali medan 0..1."""
    ys, xs = np.mgrid[0:T, 0:T]
    u, v = (xs + .5) / T, (ys + .5) / T
    a, b, c, d = [(1.0 if mask & k else 0.0) for k in (1, 2, 4, 8)]
    f = (a * (1 - u) + b * u) * (1 - v) + (d * (1 - u) + c * u) * v
    return f + (noise[oy:oy + T, ox:ox + T] - .5) * amp


TERR = ['hutan', 'jalan', 'kebun', 'bata', 'air']


def build():
    """Kembali: gambar atlas tile (kolom 16 topeng x fase) dan daftar medan."""
    gr = tex_grass(R['grass'], 11)
    fo = tex_grass(R['forest'], 23, False, 1.0)
    rd = tex_dirt(R['laterit'], 31)
    so = tex_soil(41)
    pv = tex_pave(5)
    wa = tex_water(61)
    noise = vnoise(S, S, 8, 77) * .6 + vnoise(S, S, 4, 78) * .4
    rows = []
    base = Image.new('RGBA', (S * N, T))     # 16 tile rumput sebaris
    for py in range(N):
        for px_ in range(N):
            base.paste(gr.im.crop((px_ * T, py * T, px_ * T + T, py * T + T)), ((py * N + px_) * T, 0))
    rows.append(base)
    texs = {'hutan': fo, 'jalan': rd, 'kebun': so, 'bata': pv, 'air': wa}
    amp = {'hutan': .75, 'jalan': .5, 'kebun': .3, 'bata': .10, 'air': .42}
    for name in TERR:
        tx = texs[name].arr()
        for mask in range(1, 16):
            row = Image.new('RGBA', (S * N, T))
            for py in range(N):
                for px_ in range(N):
                    ox, oy = px_ * T, py * T
                    f = corner_field(mask, noise, amp[name] if mask != 15 else 0, ox, oy)
                    A = np.zeros((T, T, 4), np.uint8)
                    m = f > .5
                    A[m] = tx[oy:oy + T, ox:ox + T][m]
                    if mask != 15:
                        if name == 'air':
                            wet = f > .62
                            bank = m & ~wet
                            A[bank] = (*R['soil'][3], 255)
                            A[(f > .5) & (f < .535)] = (*R['soil'][4], 255)
                            # sisi bayangan tebing
                            up = np.roll(f, 1, 0); up[0] = f[0]
                            edge = wet & (f < .70)
                            A[edge & (up < f)] = (*R['water'][0], 255)
                            A[edge & (up >= f)] = (*R['water'][3], 255)
                        else:
                            r0 = {'hutan': mix(R['forest'][1], R['grass'][1], .4), 'jalan': R['laterit'][1], 'kebun': R['soil'][1], 'bata': R['stone'][1]}[name]
                            up = np.roll(f, 1, 0); up[0] = f[0]
                            rim = m & (f < (.60 if name != 'bata' else .56))
                            A[rim & (up < f)] = (*r0, 255)
                            if name in ('jalan', 'kebun'):
                                A[rim & (up >= f)] = (*(R['laterit'][3] if name == 'jalan' else R['soil'][3]), 255)
                    row.paste(Image.fromarray(A, 'RGBA'), ((py * N + px_) * T, 0))
            rows.append(row)
    im = Image.new('RGBA', (S * N, T * len(rows)))
    for i, r in enumerate(rows):
        im.paste(r, (0, i * T))
    # lipat menjadi 2 kolom blok supaya teksturnya mendekati persegi (tinggi < 2048)
    half = (len(rows) + 1) // 2
    out = Image.new('RGBA', (S * N * 2, T * half))
    out.paste(im.crop((0, 0, S * N, T * half)), (0, 0)); out.paste(im.crop((0, T * half, S * N, T * len(rows))), (S * N, 0))
    return out, half


if __name__ == '__main__':
    import sys
    im, half = build(); print(im.size, half)
    # contoh peta kecil
    rnd = random.Random(2)
    W_, H_ = 20, 12
    V = {t: np.zeros((H_ + 1, W_ + 1), bool) for t in TERR}
    V['hutan'][0:4, :] = True; V['jalan'][6:8, :] = True; V['kebun'][8:12, 2:9] = True; V['air'][:, 14:17] = True; V['jalan'][3:8, 10:12] = True; V['bata'][3:6, 17:21] = True
    V['air'][6:8, :] = False
    out = Image.new('RGBA', (W_ * T, H_ * T))
    rows = lambda i: (0 if i < half else S * N, (i % half) * T)
    for y in range(H_):
        for x in range(W_):
            ph = (y % N) * N + x % N
            bx, by = rows(0)
            out.alpha_composite(im.crop((bx + ph * T, by, bx + ph * T + T, by + T)), (x * T, y * T))
            for ti, t in enumerate(TERR):
                g = V[t]; m = g[y, x] * 1 + g[y, x + 1] * 2 + g[y + 1, x + 1] * 4 + g[y + 1, x] * 8
                if m:
                    bx, by = rows(1 + ti * 15 + int(m) - 1)
                    out.alpha_composite(im.crop((bx + ph * T, by, bx + ph * T + T, by + T)), (x * T, y * T))
    out.resize((out.width * 2, out.height * 2), Image.NEAREST).save(sys.argv[1] + '/tiles.png')
