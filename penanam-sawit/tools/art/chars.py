"""Karakter: badan parametrik, pose per animasi, kendaraan, dan potret dialog."""
import math
from px import *


def shade(c):
    c = rgb(c) if isinstance(c, str) else c
    return [mix(c, INK, .62), mix(c, INK, .34), c, mix(c, (255, 244, 214), .28), mix(c, (255, 250, 230), .5)]


SK = {'a': ramp('7a4838 a8694a cc8d64 e6ae82 f4cda0'), 'b': ramp('5e3a2e 8a583f b07a54 cc9a70 e2b98e'), 'c': ramp('8a5444 b97a5c dba27a f0c49c fbdcb8')}
HAIR = {'hitam': ramp('14161c 23262e 383c46 555a64'), 'uban': ramp('5a6068 868c92 b2b7ba dadddc'), 'coklat': ramp('24160f 3d261a 5c3b28 7d543a')}

PEOPLE = {
    'petani': dict(skin='a', hair='hitam', head='caping', top='4c8f7a', bottom='3d4a63', style='celana'),
    'pak_tani': dict(skin='b', hair='uban', head='caping', top='b5643c', bottom='4d4a3f', style='celana', kumis=True),
    'pak_kades': dict(skin='a', hair='hitam', head='peci', top='c9b68a', bottom='3b4048', style='celana', kumis=True),
    'bu_sari': dict(skin='c', hair='hitam', head='kerudung', cloth='c8506a', top='e0a2a6', bottom='7d3550', style='rok'),
    'pak_joko': dict(skin='b', hair='hitam', head='topi', cloth='a83c32', top='e2dccb', bottom='4a5a70', style='celana', gemuk=True),
    'pak_budi': dict(skin='a', hair='hitam', head='helm', cloth='f0c23a', top='3f6fa0', bottom='39414e', style='celana', rompi='f08a32'),
    'rina': dict(skin='c', hair='coklat', head='kuncir', top='7fb24a', bottom='5c4a72', style='celana', apron='e9dcb4'),
    'andi': dict(skin='a', hair='hitam', head='rambut', top='4a5668', bottom='4a5668', style='celana', apron='8a5a36'),
    'pak_rahmat': dict(skin='a', hair='hitam', head='rambut', top='8d9a78', bottom='474a3a', style='celana', kaca=True, dasi='34453a'),
    'bu_maya': dict(skin='b', hair='hitam', head='kerudung', cloth='3f8c86', top='e8d9a8', bottom='35605c', style='rok'),
    'dimas': dict(skin='b', hair='hitam', head='topi', cloth='4f7a3a', top='d9a441', bottom='50586a', style='celana'),
    'pekerja_a': dict(skin='b', hair='hitam', head='caping', top='7d8f4a', bottom='4b4a55', style='celana'),
    'pekerja_b': dict(skin='a', hair='hitam', head='helm', cloth='e8e2d0', top='c46a3a', bottom='3f4a5c', style='celana'),
    'warga_a': dict(skin='c', hair='hitam', head='kerudung', cloth='8a6ab0', top='c7b6dc', bottom='5a4478', style='rok'),
    'warga_b': dict(skin='a', hair='coklat', head='rambut', top='e8795a', bottom='41617c', style='celana', kecil=True),
}

W, H, CX, FY = 72, 100, 36, 93


def P(**k):
    d = dict(bob=0, lf=(0, 0), rf=(0, 0), la=(0, 0), ra=(0, 0), lean=0, tool=None, tp=None, carry=False, blink=False, sit=False)
    d.update(k)
    return d


def walk(n, amp, lift, arm, bob):
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n
        s = math.sin(a)
        out.append(P(bob=-abs(int(round(math.cos(a) * bob))), lf=(round(s * amp), -max(0, round(math.cos(a) * lift))),
                     rf=(round(-s * amp), -max(0, round(-math.cos(a) * lift))), la=(round(-s * arm), 0), ra=(round(s * arm), 0)))
    return out


ANIMS = {
    'idle': [P(), P(bob=1), ],
    'walk': walk(6, 3, 2, 2, 1),
    'run': walk(6, 5, 4, 4, 2),
    'plant': [P(tool='cangkul', tp=-60, la=(1, -6), ra=(1, -6)), P(tool='cangkul', tp=-95, la=(0, -9), ra=(0, -9), bob=-1), P(tool='cangkul', tp=10, la=(3, 1), ra=(3, 1), bob=2, lean=2), P(tool='cangkul', tp=25, la=(3, 2), ra=(3, 2), bob=2, lean=2)],
    'water': [P(tool='gembor', tp=0, la=(3, -1), ra=(3, -1)), P(tool='gembor', tp=25, la=(4, -2), ra=(4, -2), lean=1), P(tool='gembor', tp=32, la=(4, -2), ra=(4, -2), lean=1, bob=1)],
    'harvest': [P(tool='egrek', tp=-78, la=(1, -4), ra=(1, -7)), P(tool='egrek', tp=-86, la=(0, -7), ra=(0, -11), bob=-1), P(tool='egrek', tp=-70, la=(2, -2), ra=(2, -5), bob=1, lean=1), P(tool='egrek', tp=-64, la=(2, 0), ra=(2, -3), bob=1, lean=1)],
    'interact': [P(la=(2, -4), ra=(3, -5)), P(la=(3, -5), ra=(4, -6), lean=1)],
    'carry': [dict(p, carry=True, la=(0, -9), ra=(0, -9)) for p in walk(4, 3, 2, 0, 1)],
}


def body(sp, d, p):
    cv = Cv(W, H)
    sk = SK[sp['skin']]; hr = HAIR[sp['hair']]
    top = shade(sp['top']); bot = shade(sp['bottom'])
    b = p['bob']; ln = p['lean'] if d == 's' else 0
    fat = 1 if sp.get('gemuk') else 0
    small = 2 if sp.get('kecil') else 0
    hipy = FY - 11
    shy = hipy - 12 + b + small       # garis bahu
    hy = shy - 7                        # pusat kepala
    x = CX
    shoes = shade('3a2c28')

    def leg(cx_, off, far):
        r = bot[1:] if not far else bot
        dx, dy = off
        if d != 's':
            dx = 0
        for yy in range(hipy - 1, FY - 2 + dy):
            t = (yy - hipy) / 10
            xx = cx_ + dx * max(0, t)
            cv.rect(round(xx) - 2, yy, 4, 1, r[1])
            cv.px(round(xx) - 2, yy, r[2] if not far else r[1]); cv.px(round(xx) + 1, yy, r[0])
        fx = round(cx_ + dx)
        cv.rect(fx - 2, FY - 2 + dy, 4 + (1 if d == 's' else 0), 2, shoes[2]); cv.rect(fx - 2, FY - 1 + dy, 4 + (1 if d == 's' else 0), 1, shoes[1])

    def arm(sx, off, far, side):
        r = top if not far else [top[0], top[0], top[1], top[2], top[3]]
        s2 = sk if not far else [sk[0], sk[0], sk[1], sk[2], sk[3]]
        dx, dy = off
        ex, ey = sx + side + dx * .5, shy + 5 + dy * .45
        hx, hyy = sx + side * .6 + dx, shy + 10 + dy
        for t in range(9):
            u = t / 8
            if u < .5:
                xx, yy = lerp(sx, ex, u * 2), lerp(shy + 1, ey, u * 2)
            else:
                xx, yy = lerp(ex, hx, (u - .5) * 2), lerp(ey, hyy, (u - .5) * 2)
            col = r if u < .62 else s2
            cv.rect(round(xx) - 1, round(yy), 3, 2, col[2]); cv.px(round(xx) + 1, round(yy) + 1, col[1]); cv.px(round(xx) - 1, round(yy), col[3])
        return hx, hyy + 1

    def torso():
        w = 6 + fat
        cx_ = x + ln
        for yy in range(shy, hipy + 1):
            ww = w - (1 if yy < shy + 1 else 0) + (1 if fat and yy > shy + 5 else 0)
            cv.rect(cx_ - ww, yy, ww * 2, 1, top[2])
            cv.rect(cx_ - ww, yy, 2, 1, top[3]); cv.rect(cx_ + ww - 2, yy, 2, 1, top[1])
        if d == 'd':
            cv.px(cx_ - 1, shy, sk[2]); cv.px(cx_, shy, sk[1]); cv.px(cx_ - 1, shy + 1, sk[1]); cv.px(cx_, shy + 1, sk[1])
            for yy in range(shy + 3, hipy, 3):
                cv.px(cx_, yy, top[1])
            if sp.get('dasi'):
                t = shade(sp['dasi']); cv.rect(cx_ - 1, shy + 1, 2, 7, t[2]); cv.px(cx_, shy + 7, t[1])
        if sp.get('rompi'):
            r = shade(sp['rompi'])
            if d == 'd':
                cv.rect(cx_ - w, shy, 4, hipy - shy, r[2]); cv.rect(cx_ + w - 4, shy, 4, hipy - shy, r[1])
            else:
                cv.rect(cx_ - w, shy, w * 2, hipy - shy, r[2])
            cv.rect(cx_ - w, shy + 6, w * 2, 1, rgb('f6efc8'))
        if sp.get('apron') and d != 'u':
            r = shade(sp['apron']); cv.rect(cx_ - 4 + (2 if d == 's' else 0), shy + 4, 8, hipy - shy - 2, r[2]); cv.rect(cx_ + 2, shy + 4, 2, hipy - shy - 2, r[1])
        cv.rect(cx_ - w, hipy, w * 2, 1, bot[0])

    def skirt():
        for yy in range(hipy, FY - 2):
            t = (yy - hipy) / 9
            ww = 6 + round(t * 2)
            sw = round((p['lf'][0]) * t * .4) if d == 's' else 0
            cv.rect(x - ww + sw, yy, ww * 2, 1, bot[2]); cv.rect(x - ww + sw, yy, 2, 1, bot[3]); cv.rect(x + ww - 3 + sw, yy, 3, 1, bot[1])
            if yy % 3 == 0:
                cv.px(x - 2 + sw, yy, bot[1]); cv.px(x + 2 + sw, yy, bot[1])

    def head():
        cx_ = x + ln
        h = sp['head']
        cl = shade(sp['cloth']) if 'cloth' in sp else None
        cv.ell(cx_ - .5, hy, 6.6, 6.6, sk[2])
        # bayangan bawah dagu dan sisi kanan
        for yy in range(hy - 6, hy + 8):
            for xx in range(cx_ - 7, cx_ + 7):
                if cv.get(xx, yy)[:3] == sk[2] and ((xx - cx_ + 2) ** 2 + (yy - hy + 2) ** 2) > 48:
                    cv.px(xx, yy, sk[1])
                elif cv.get(xx, yy)[:3] == sk[2] and ((xx - cx_ + 2) ** 2 + (yy - hy + 1) ** 2) < 11:
                    cv.px(xx, yy, sk[3])
        eye = rgb('1d1a22')
        if d == 'd':
            for ex in (cx_ - 4, cx_ + 2):
                if p['blink']:
                    cv.rect(ex, hy + 2, 2, 1, sk[0])
                else:
                    cv.rect(ex, hy + 1, 2, 3, eye); cv.px(ex, hy + 1, (255, 255, 255))
            cv.px(cx_ - 5, hy + 4, mix(sk[2], rgb('d8604a'), .45)); cv.px(cx_ + 4, hy + 4, mix(sk[2], rgb('d8604a'), .45))
            cv.rect(cx_ - 1, hy + 5, 2, 1, sk[0])
            if sp.get('kumis'):
                cv.rect(cx_ - 3, hy + 4, 6, 1, hr[1])
            if sp.get('kaca'):
                for ex in (cx_ - 5, cx_ + 1):
                    cv.d.rectangle([ex, hy, ex + 3, hy + 4], outline=(*rgb('30343c'), 255))
                cv.px(cx_ - 1, hy + 1, rgb('30343c')); cv.px(cx_, hy + 1, rgb('30343c'))
        elif d == 's':
            cv.px(cx_ + 6, hy + 2, sk[2])
            if p['blink']:
                cv.rect(cx_ + 2, hy + 2, 2, 1, sk[0])
            else:
                cv.rect(cx_ + 2, hy + 1, 2, 3, eye); cv.px(cx_ + 2, hy + 1, (255, 255, 255))
            cv.px(cx_ + 1, hy + 4, mix(sk[2], rgb('d8604a'), .4))
            cv.rect(cx_ + 4, hy + 5, 2, 1, sk[0])
            if sp.get('kumis'):
                cv.rect(cx_ + 3, hy + 4, 3, 1, hr[1])
            if sp.get('kaca'):
                cv.d.rectangle([cx_ + 1, hy, cx_ + 5, hy + 4], outline=(*rgb('30343c'), 255)); cv.rect(cx_ - 4, hy + 1, 5, 1, rgb('30343c'))

        def hair_cap(low):
            for yy in range(hy - 8, hy + low):
                for xx in range(cx_ - 8, cx_ + 8):
                    r2 = ((xx + .5 - cx_) / 7.6) ** 2 + ((yy + .5 - hy) / 7.6) ** 2
                    if r2 > 1:
                        continue
                    if d == 'u' or yy < hy - 2 - (1 if d == 'd' and abs(xx - cx_) < 3 else 0) or (d == 's' and xx < cx_ - 1 and yy < hy + 4) or (d == 'd' and (xx < cx_ - 5 or xx > cx_ + 4) and yy < hy + 2):
                        l = 2 if (xx - cx_ + 3) ** 2 + (yy - hy + 5) ** 2 < 7 else 1
                        cv.px(xx, yy, hr[l] if yy < hy + 2 else hr[0])
        if h in ('rambut', 'kuncir'):
            hair_cap(6 if d == 'u' else 5)
            if h == 'kuncir':
                if d == 'u':
                    cv.rect(cx_ - 2, hy + 3, 4, 9, hr[1]); cv.rect(cx_ - 2, hy + 3, 4, 1, rgb('e2556a')); cv.px(cx_ - 1, hy + 6, hr[2])
                elif d == 's':
                    cv.ell(cx_ - 8, hy + 3, 2.4, 4.5, hr[1]); cv.rect(cx_ - 8, hy - 1, 2, 2, rgb('e2556a'))
                else:
                    cv.ell(cx_ + 7, hy + 5, 1.8, 4, hr[1]); cv.rect(cx_ + 6, hy + 1, 2, 2, rgb('e2556a'))
        elif h == 'caping':
            hair_cap(4)
            c = ramp('6b4a26 9a7238 c89c50 e4c47a f6e3a8')
            for yy in range(0, 10):
                ww = 1.5 + yy * 1.28
                for xx in range(int(cx_ - ww), int(cx_ + ww)):
                    u = (xx - cx_) / ww
                    i = 3 if u < -.15 else 2
                    if u > .55:
                        i = 1
                    if (yy + int(abs(u) * 3)) % 3 == 0:
                        i -= 1
                    cv.px(xx, hy - 13 + yy, c[max(0, min(4, i + (1 if -.6 < u < -.3 else 0)))])
            cv.rect(cx_ - 12, hy - 3, 24, 1, c[1]); cv.rect(cx_ - 10, hy - 2, 20, 1, c[0])
        elif h == 'peci':
            hair_cap(4)
            c = ramp('0f1116 1b1e26 2c313c 454b58')
            cv.rect(cx_ - 7, hy - 9, 14, 6, c[1]); cv.rect(cx_ - 6, hy - 10, 12, 1, c[2]); cv.rect(cx_ - 7, hy - 9, 3, 6, c[2]); cv.rect(cx_ + 5, hy - 9, 2, 6, c[0])
        elif h == 'topi':
            hair_cap(4)
            for yy in range(hy - 9, hy - 2):
                ww = 7 - max(0, (hy - 6 - yy))
                cv.rect(cx_ - ww, yy, ww * 2, 1, cl[2]); cv.rect(cx_ - ww, yy, 3, 1, cl[3]); cv.rect(cx_ + ww - 2, yy, 2, 1, cl[1])
            if d == 'd':
                cv.rect(cx_ - 7, hy - 3, 14, 2, cl[1]); cv.rect(cx_ - 6, hy - 3, 6, 1, cl[2]); cv.rect(cx_ - 1, hy - 7, 3, 2, rgb('f2e8c8'))
            elif d == 's':
                cv.rect(cx_ + 3, hy - 3, 8, 2, cl[1]); cv.rect(cx_ + 3, hy - 3, 6, 1, cl[2])
        elif h == 'helm':
            hair_cap(4)
            for yy in range(hy - 10, hy - 2):
                ww = 8 - max(0, (hy - 6 - yy)) * 1.1
                cv.rect(round(cx_ - ww), yy, round(ww * 2), 1, cl[2]); cv.rect(round(cx_ - ww), yy, 3, 1, cl[4]); cv.rect(round(cx_ + ww) - 2, yy, 2, 1, cl[1])
            cv.rect(cx_ - 9, hy - 3, 18 + (2 if d == 's' else 0), 1, cl[1]); cv.rect(cx_ - 1, hy - 10, 2, 7, cl[3])
        elif h == 'kerudung':
            for yy in range(hy - 8, hy + 12):
                for xx in range(cx_ - 10, cx_ + 10):
                    r2 = ((xx + .5 - cx_) / 8.2) ** 2 + ((yy + .5 - hy) / 8.2) ** 2
                    drape = yy > hy + 2 and abs(xx + .5 - cx_) < 5.5 + (yy - hy) * .38
                    if r2 <= 1 or drape:
                        fx = (0 if d == 'd' else 3)
                        face = ((xx + .5 - cx_ - fx) / 5.2) ** 2 + ((yy + .5 - hy - .8) / 5.4) ** 2 <= 1
                        if d != 'u' and face and (d == 'd' or xx > cx_ - 2):
                            continue
                        l = 2 + (1 if xx < cx_ - 3 else 0) - (1 if xx > cx_ + 4 else 0) - (1 if (xx * 2 + yy) % 7 == 0 and yy > hy + 4 else 0)
                        cv.px(xx, yy, cl[max(0, min(4, l))])

    def carried(yb):
        import palms
        palms.bunch(cv, x - 4, yb, 5, 5, R['fruit'], 1); palms.bunch(cv, x + 5, yb + 1, 5, 5, R['fruit'], 2)
        cv.rect(x - 11, yb + 5, 22, 2, R['plank'][2]); cv.rect(x - 11, yb + 6, 22, 1, R['plank'][0])

    def tool(hx, hy_, behind=False):
        t = p['tool']; a = math.radians(p['tp'] or 0)
        if d == 'd':
            a = math.radians(90 + (p['tp'] or 0) * .35 - (0 if t != 'egrek' else 150))
        if d == 'u':
            a = math.radians(-90 + (p['tp'] or 0) * .15)
        ca, sa = math.cos(a), math.sin(a)
        if t == 'cangkul':
            for q in range(-5, 14):
                cv.px(hx + ca * q, hy_ + sa * q, R['wood'][4]); cv.px(hx + ca * q, hy_ + sa * q + 1, R['wood'][2])
            ex, ey = hx + ca * 13, hy_ + sa * 13
            for q in range(6):
                for w_ in range(-1, 2):
                    cv.px(ex - sa * -q + ca * w_, ey + ca * q + sa * w_, R['metal'][3 if w_ < 0 else 2])
        elif t == 'egrek':
            for q in range(-8, 40):
                cv.px(hx + ca * q, hy_ + sa * q, R['wood'][4] if q % 5 else R['wood'][2])
            ex, ey = hx + ca * 40, hy_ + sa * 40
            for q in range(9):
                an = a + math.radians(20 + q * 24)
                cv.px(ex + math.cos(an) * 5 - ca * 1, ey + math.sin(an) * 5 - sa * 1, R['metal'][4]); cv.px(ex + math.cos(an) * 4 - ca, ey + math.sin(an) * 4 - sa, R['metal'][2])
        elif t == 'gembor':
            g = ramp('1f4a5c 2f6e84 4a9ab0 86c8d2')
            k = 1 if d != 'u' else 0
            ox = 3 if d == 's' else 0
            cv.rect(round(hx) - 4 + ox, round(hy_) - 1, 8, 7, g[2]); cv.rect(round(hx) - 4 + ox, round(hy_) - 1, 2, 7, g[3]); cv.rect(round(hx) + 2 + ox, round(hy_) - 1, 2, 7, g[1])
            cv.rect(round(hx) - 4 + ox, round(hy_) - 2, 8, 1, g[0])
            if d == 's':
                for q in range(6):
                    cv.px(hx + 7 + q, hy_ + 3 - q * (.7 if p['tp'] == 0 else .1), g[2]); cv.px(hx + 7 + q, hy_ + 4 - q * (.7 if p['tp'] == 0 else .1), g[1])
                cv.rect(round(hx) + 12, round(hy_) + (0 if p['tp'] == 0 else 2), 2, 4, g[3])
            if p['tp']:
                for q in range(9):
                    cv.px(hx + (13 if d == 's' else -5 + (q * 5) % 11) + (q % 3) * 1.6, hy_ + 7 + q * 1.1 + (p['bob']), rgb('bfe9f0') if q % 2 else rgb('7cc4da'))

    if d == 's':
        fa = arm(x - 1 + ln, (p['ra'][0], p['ra'][1]), True, 0)
        if sp['style'] == 'rok':
            leg(x + 1, p['rf'], True); leg(x - 1, p['lf'], False); skirt()
        else:
            leg(x + 1, p['rf'], True); leg(x - 1, p['lf'], False)
        torso(); head()
        if p['carry']:
            carried(shy - 13)
        hx, hh = x - 1 + ln + p['la'][0], shy + 11 + p['la'][1]
        if p['tool']:
            tool(hx + 1, hh)
        arm(x - 1 + ln, p['la'], False, 0)
    else:
        if d == 'u' and p['tool']:
            tool(x + 5, shy + 6 + p['ra'][1])
        if sp['style'] == 'rok':
            leg(x - 3, (0, p['lf'][1]), False); leg(x + 2, (0, p['rf'][1]), False); skirt()
        else:
            leg(x - 3, (0, p['lf'][1]), False); leg(x + 2, (0, p['rf'][1]), False)
        if d == 'u' or p['la'][1] >= -1:
            arm(x - 7 - fat, (0, -abs(p['la'][0]) + p['la'][1]), False, 0); arm(x + 6 + fat, (0, -abs(p['ra'][0]) + p['ra'][1]), False, 0)
        torso(); head()
        if p['carry']:
            carried(shy - 13)
        if d == 'd' and p['la'][1] < -1 or (d == 'd' and p['tool']):
            if p['carry']:
                arm(x - 7, (0, p['la'][1]), False, 0); arm(x + 6, (0, p['ra'][1]), False, 0)
            else:
                if p['tool']:
                    tool(x + 1, shy + 9 + p['ra'][1] * .5)
                arm(x - 7, (5, p['la'][1] * .5), False, 0); arm(x + 6, (-4, p['ra'][1] * .5), False, 0)
    soft_outline(cv, .22)
    return shadow(cv, CX - .5, FY - .5, 9.5, 3.4, 66)


def frames(name, anims):
    sp = PEOPLE[name]
    out = {}
    for an in anims:
        for d in 'dus':
            for i, p in enumerate(ANIMS[an]):
                out[f'{name}/{an}/{d}/{i}'] = body(sp, d, p)
    out[f'{name}/blink/d/0'] = body(sp, 'd', P(blink=True))
    out[f'{name}/blink/s/0'] = body(sp, 's', P(blink=True))
    return out


def sleeping(name):
    c = body(PEOPLE[name], 'd', P(blink=True))
    im = c.im.crop((22, 48, 50, 94)).rotate(90, expand=True)
    o = Cv(48, 40); o.im.alpha_composite(im, (1, 8)); o.d = ImageDraw.Draw(o.im)
    return o


# ------------------------------------------------------------------ potret dialog 72x72
def portrait(name):
    sp = PEOPLE[name]; sk = SK[sp['skin']]; hr = HAIR[sp['hair']]; top = shade(sp['top'])
    cv = Cv(72, 72); cx = 36; cy = 34
    cl = shade(sp['cloth']) if 'cloth' in sp else None
    h = sp['head']
    fat = 3 if sp.get('gemuk') else 0
    # bahu
    for y in range(54, 72):
        t = (y - 54) / 18
        w = 12 + 16 * min(1, t * 1.7) ** .55 + fat
        cv.rect(round(cx - w), y, round(w * 2), 1, top[2]); cv.rect(round(cx - w), y, 6, 1, top[3]); cv.rect(round(cx + w) - 7, y, 7, 1, top[1])
    if h != 'kerudung':
        cv.rect(cx - 6, 48, 12, 10, sk[1]); cv.poly([(cx - 7, 56), (cx + 6, 56), (cx, 63)], sk[1])
        cv.poly([(cx - 9, 54), (cx - 6, 54), (cx, 63), (cx - 4, 67)], top[4]); cv.poly([(cx + 8, 54), (cx + 5, 54), (cx, 63), (cx + 4, 67)], top[1])
    if sp.get('rompi'):
        r = shade(sp['rompi']); cv.rect(cx - 27, 60, 14, 12, r[2]); cv.rect(cx + 13, 60, 14, 12, r[1]); cv.rect(cx - 27, 66, 14, 2, rgb('f6efc8')); cv.rect(cx + 13, 66, 14, 2, rgb('f6efc8'))
    if sp.get('apron'):
        r = shade(sp['apron']); cv.rect(cx - 12, 63, 24, 9, r[2]); cv.rect(cx - 13, 55, 3, 9, r[1]); cv.rect(cx + 10, 55, 3, 9, r[1])
    if sp.get('dasi'):
        t = shade(sp['dasi']); cv.poly([(cx - 3, 60), (cx + 2, 60), (cx + 4, 71), (cx - 5, 71)], t[2])
    if h in ('rambut', 'kuncir'):
        cv.ell(cx, cy - 2, 20, 20, hr[1])
        if h == 'kuncir':
            cv.ell(cx + 20, cy + 14, 5, 13, hr[1]); cv.ell(cx + 19, cy + 12, 2, 9, hr[2]); cv.rect(cx + 16, cy + 1, 6, 4, rgb('e2556a'))
    # muka
    rx, ry = 16 + fat, 18
    cv.ell(cx, cy, rx, ry, sk[2])
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            if cv.get(x, y)[:3] == sk[2] and cv.get(x, y)[3]:
                u, v = (x - cx) / rx, (y - cy) / ry
                l = -u * .55 - v * .45 + (1 - u * u - v * v) * .5
                if l < -.32:
                    cv.px(x, y, sk[1])
                elif l > .58:
                    cv.px(x, y, sk[3])
    if h != 'kerudung':
        for sx in (-1, 1):
            cv.ell(cx + sx * (rx + 1), cy + 3, 2.6, 4, sk[2 if sx < 0 else 1]); cv.px(cx + sx * (rx + 1), cy + 3, sk[0])
    # mata, alis, hidung, mulut
    for sx in (-1, 1):
        ex = cx + sx * 7
        cv.rect(ex - 3, cy + 1, 6, 6, (252, 250, 244)); cv.rect(ex - 3, cy, 6, 1, INK); cv.px(ex - 3 if sx < 0 else ex + 2, cy + 1, INK)
        cv.rect(ex - 1 - (0 if sx < 0 else 1), cy + 1, 4, 6, rgb('3a2418')); cv.rect(ex - (0 if sx < 0 else 1), cy + 2, 2, 4, INK); cv.rect(ex - 1 - (0 if sx < 0 else 1), cy + 1, 2, 2, (255, 255, 255))
        cv.rect(ex - 3, cy + 7, 6, 1, sk[1])
        for q in range(7):
            cv.px(ex - 3 + q, cy - 4 - (1 if 1 < q < 5 else 0), hr[0] if h != 'uban' else hr[1]); cv.px(ex - 3 + q, cy - 3 - (1 if 1 < q < 5 else 0), hr[0])
        cv.ell(cx + sx * 10, cy + 10, 3, 1.6, mix(sk[2], rgb('dd6a50'), .32))
    cv.rect(cx, cy + 6, 2, 3, sk[1]); cv.px(cx - 1, cy + 8, sk[1])
    cv.rect(cx - 4, cy + 12, 8, 1, sk[0]); cv.px(cx - 5, cy + 11, sk[0]); cv.px(cx + 4, cy + 11, sk[0]); cv.rect(cx - 2, cy + 13, 4, 1, mix(sk[1], rgb('c44a44'), .5))
    if sp.get('kumis'):
        cv.rect(cx - 6, cy + 9, 12, 2, hr[1]); cv.px(cx - 7, cy + 11, hr[1]); cv.px(cx + 6, cy + 11, hr[1])
    if sp.get('kaca'):
        for sx in (-1, 1):
            cv.d.rectangle([cx + sx * 7 - 6, cy - 2, cx + sx * 7 + 5, cy + 8], outline=(*rgb('2a2e36'), 255)); cv.px(cx + sx * 7 - 4, cy, (255, 255, 255))
        cv.rect(cx - 1, cy + 2, 3, 1, rgb('2a2e36'))
    if h in ('rambut', 'kuncir'):
        for x in range(cx - 18, cx + 19):
            dep = int(9 + 3 * math.sin(x * .55) + abs(x - cx) * .35)
            for y in range(cy - 22, cy - 22 + dep + int((x - cx) ** 2 * .02)):
                if ((x - cx) / 19) ** 2 + ((y - cy + 1) / 21) ** 2 <= 1:
                    cv.px(x, y, hr[2] if (x + y) % 9 < 2 and x < cx + 4 else hr[1])
    elif h == 'caping':
        c = ramp('6b4a26 9a7238 c89c50 e4c47a f6e3a8')
        for x in (-1, 1):
            cv.rect(cx + x * 16 - 1, cy - 8, 3, 10, hr[1])
        for y in range(0, 25):
            w = 3 + y * 1.38
            for x in range(int(cx - w), int(cx + w)):
                u = (x - cx) / w
                i = 3 if u < -.1 else 2
                if u > .5: i = 1
                if (y + int(abs(u) * 5)) % 4 == 0: i -= 1
                if (x + y * 2) % 6 == 0: i -= 1
                if -.6 < u < -.35: i += 1
                cv.px(x, cy - 33 + y, c[max(0, min(4, i))])
        cv.rect(cx - 35, cy - 9, 70, 2, c[1]); cv.rect(cx - 30, cy - 7, 60, 1, c[0])
        for x in range(cx - 15, cx + 16):
            for y in range(cy - 6, cy - 2):
                g = cv.get(x, y)
                if g[3] and g[:3] in sk: cv.px(x, y, sk[max(0, sk.index(g[:3]) - 1)])
    elif h == 'peci':
        c = ramp('0f1116 1b1e26 2c313c 454b58')
        for sx in (-1, 1): cv.rect(cx + sx * 16 - 2, cy - 8, 4, 10, hr[1])
        cv.poly([(cx - 18, cy - 8), (cx - 15, cy - 25), (cx + 15, cy - 25), (cx + 18, cy - 8)], c[1]); cv.poly([(cx - 18, cy - 8), (cx - 15, cy - 25), (cx - 8, cy - 25), (cx - 10, cy - 8)], c[2]); cv.rect(cx - 15, cy - 25, 30, 2, c[3])
    elif h in ('topi', 'helm'):
        for sx in (-1, 1): cv.rect(cx + sx * 16 - 2, cy - 8, 4, 9, hr[1])
        for y in range(cy - 25, cy - 7):
            w = 18.5 * math.sqrt(max(0, 1 - ((y - cy + 7) / 18.5) ** 2))
            cv.rect(round(cx - w), y, round(w * 2), 1, cl[2]); cv.rect(round(cx - w), y, 7, 1, cl[3 if h == 'topi' else 4]); cv.rect(round(cx + w) - 6, y, 6, 1, cl[1])
        if h == 'topi':
            cv.rect(cx - 20, cy - 9, 40, 4, cl[1]); cv.rect(cx - 19, cy - 9, 24, 2, cl[2]); cv.ell(cx, cy - 16, 5, 4, rgb('f2e8c8')); cv.ell(cx, cy - 16, 2.4, 2, cl[1])
        else:
            cv.rect(cx - 22, cy - 9, 44, 3, cl[1]); cv.rect(cx - 21, cy - 9, 26, 1, cl[3]); cv.rect(cx - 3, cy - 26, 6, 17, cl[3]); cv.rect(cx + 2, cy - 26, 1, 17, cl[1])
    elif h == 'kerudung':
        for y in range(cy - 23, 72):
            for x in range(cx - 30, cx + 31):
                r2 = ((x - cx) / 21) ** 2 + ((y - cy + 1) / 22) ** 2
                dr = y > cy + 4 and abs(x - cx) < 17 + (y - cy) * .33
                if r2 <= 1 or dr:
                    if ((x - cx) / 14.5) ** 2 + ((y - cy - 1) / 16) ** 2 <= 1:
                        continue
                    f = math.sin((x - cx) * .42 + (y - cy) * .20 * (1 if x > cx else -1))
                    l = 2 + (1 if x < cx - 9 else 0) - (1 if x > cx + 13 else 0) - (1 if f > .62 and y > cy + 6 else 0) + (1 if f < -.75 and y > cy + 6 else 0)
                    cv.px(x, y, cl[max(0, min(4, l))])
    soft_outline(cv, .2)
    return cv


# ------------------------------------------------------------------ kendaraan (arah d,u,s) 96x80, roda di y=70
def wheel(cv, x, y, r, c=None):
    cv.ell(x, y, r, r, rgb('1c1d22')); cv.ell(x, y, r - 1.6, r - 1.6, rgb('3a3c44')); cv.ell(x, y, max(1, r - 3.4), max(1, r - 3.4), rgb('a9b0b4')); cv.px(x - 1, y - 1, (240, 240, 240))


def vehicle(kind, d, f=0):
    cv = Cv(96, 84); cx = 48; g = 74
    j = f % 2
    pet = PEOPLE['petani']

    def rider(x, y, dd):
        b = body(pet, dd, P(la=(5, -3) if dd == 's' else (0, -3), ra=(5, -3) if dd == 's' else (0, -3), bob=0))
        A = b.arr(); A[FY - 9:, :, 3] = 0; b.setarr(A)
        cv.paste(b, x - CX, y - (FY - 9))
    if kind in ('sepeda', 'motor'):
        col = shade('c8453a' if kind == 'motor' else '3f7fa8')
        if d == 's':
            r = 8 if kind == 'sepeda' else 7
            wheel(cv, cx - 14, g - r, r); wheel(cv, cx + 14, g - r, r)
            if kind == 'sepeda':
                for a, b in (((cx - 14, g - 8), (cx - 3, g - 18)), ((cx - 3, g - 18), (cx + 10, g - 19)), ((cx + 10, g - 19), (cx, g - 8)), ((cx - 14, g - 8), (cx, g - 8)), ((cx - 3, g - 18), (cx, g - 8)), ((cx + 14, g - 8), (cx + 9, g - 25))):
                    cv.line(*a, *b, col[2], 2)
                cv.rect(cx - 8, g - 21, 8, 2, rgb('2a2420')); cv.rect(cx + 8, g - 27, 6, 2, rgb('55606a'))
                cv.rect(cx - 24, g - 22, 14, 9, R['plank'][3]); cv.rect(cx - 24, g - 22, 14, 2, R['plank'][4]); cv.rect(cx - 24, g - 17, 14, 1, R['plank'][1])
            else:
                cv.poly([(cx - 16, g - 16), (cx + 6, g - 17), (cx + 11, g - 8), (cx - 10, g - 7)], col[2]); cv.poly([(cx + 7, g - 26), (cx + 12, g - 24), (cx + 17, g - 9), (cx + 10, g - 8)], col[3]); cv.poly([(cx + 10, g - 24), (cx + 12, g - 24), (cx + 17, g - 9), (cx + 14, g - 8)], col[1])
                cv.rect(cx - 15, g - 19, 18, 3, rgb('23242a')); cv.rect(cx + 5, g - 29, 7, 2, rgb('30343c')); cv.rect(cx + 13, g - 23, 3, 3, rgb('fff2b0')); cv.rect(cx - 6, g - 9, 12, 5, rgb('767e84')); cv.rect(cx - 20, g - 6, 14, 2, rgb('b9c2c6'))
                cv.rect(cx - 27, g - 24, 13, 12, R['plank'][3]); cv.rect(cx - 27, g - 24, 13, 2, R['plank'][4]); cv.rect(cx - 27, g - 18, 13, 1, R['plank'][1]); cv.rect(cx - 21, g - 24, 1, 12, R['plank'][1])
            rider(cx - 2, g - 14 - j, 's')
        else:
            back = d == 'u'
            cv.rect(cx - 2, g - 14, 4, 14, rgb('1c1d22')); cv.rect(cx - 1, g - 13, 1, 12, rgb('4a4d55'))
            rider(cx, g - 13 - j, d)
            cv.rect(cx - 11, g - 25 + (3 if back else 0), 22, 2, rgb('55606a'))
            if back:
                for sx in (-1, 1):
                    cv.rect(cx + sx * 11 - 5, g - 20, 10, 11, R['plank'][3 if sx < 0 else 2]); cv.rect(cx + sx * 11 - 5, g - 20, 10, 2, R['plank'][4]); cv.rect(cx + sx * 11 - 5, g - 15, 10, 1, R['plank'][1])
            else:
                cv.rect(cx - 4, g - 23, 8, 11, col[2]); cv.rect(cx - 4, g - 23, 3, 11, col[3]); cv.ell(cx, g - 20, 2.4, 2.4, rgb('fff2b0'))
    else:
        col = shade({'pickup': 'e8e4d6', 'traktor': 'd9542f', 'truk': 'e2b23a'}[kind])
        glass = ramp('24404e 3d6a7a 7fb4bf c4e4e4')
        import palms
        if d == 's':
            if kind == 'traktor':
                cv.rect(cx - 2, g - 30, 26, 14, col[2]); cv.rect(cx - 2, g - 30, 26, 3, col[3]); cv.rect(cx - 2, g - 19, 26, 3, col[1]); cv.rect(cx + 21, g - 28, 3, 10, rgb('3a3f46'))
                cv.rect(cx + 14, g - 44, 3, 14, rgb('4a4f56')); cv.rect(cx - 24, g - 22, 24, 8, col[1])
                rider(cx - 12, g - 18 - j, 's')
                cv.rect(cx - 26, g - 56, 28, 3, col[2]); cv.rect(cx - 26, g - 54, 28, 1, col[1]); cv.rect(cx - 25, g - 53, 2, 32, rgb('3a3f46')); cv.rect(cx, g - 53, 2, 24, rgb('3a3f46'))
                wheel(cv, cx - 14, g - 13, 13); wheel(cv, cx + 17, g - 8, 8)
            else:
                L = 34 if kind == 'pickup' else 42
                hh = 24 if kind == 'pickup' else 32
                cabx = cx + (4 if kind == 'pickup' else 14)
                bed = R['plank'] if kind == 'truk' else col
                for k in range(4 if kind == 'pickup' else 6):
                    palms.bunch(cv, cx - L + 8 + k * 8, g - hh + 4 - (k % 2) * 2, 5, 5, R['fruit'], k)
                cv.rect(cx - L, g - hh + 6, cabx - cx + L, hh - 14, bed[2]); cv.rect(cx - L, g - hh + 6, cabx - cx + L, 2, bed[3]); cv.rect(cx - L, g - 11, cabx - cx + L, 3, bed[1])
                if kind == 'truk':
                    for k in range(cx - L + 6, cabx, 9): cv.rect(k, g - hh + 6, 1, hh - 14, bed[1])
                top_ = g - (36 if kind == 'pickup' else 42)
                cv.poly([(cabx, g - 9), (cabx, top_), (cabx + 14, top_), (cabx + 20, g - 22), (cabx + (28 if kind == 'pickup' else 22), g - 20), (cabx + (28 if kind == 'pickup' else 22), g - 9)], col[2])
                cv.rect(cabx, top_, 14, 2, col[4]); cv.poly([(cabx + 4, top_ + 4), (cabx + 12, top_ + 4), (cabx + 16, g - 22), (cabx + 4, g - 22)], glass[2]); cv.line(cabx + 6, top_ + 5, cabx + 6, g - 24, glass[3])
                cv.rect(cabx, g - 12, 24, 3, col[1]); cv.rect(cabx + (25 if kind == 'pickup' else 20), g - 18, 3, 4, rgb('fff2b0')); cv.rect(cabx + 3, g - 18, 4, 1, col[0])
                cv.rect(cx - L, g - 9, cabx - cx + L + 24, 2, rgb('30343c'))
                r = 7 if kind == 'pickup' else 8
                wheel(cv, cx - L + 12, g - r, r); wheel(cv, cabx + 14, g - r, r)
                if kind == 'truk': wheel(cv, cx - L + 28, g - r, r)
        else:
            back = d == 'u'
            w = {'pickup': 17, 'traktor': 12, 'truk': 20}[kind]
            tp = g - {'pickup': 40, 'traktor': 52, 'truk': 50}[kind]
            for sx in (-1, 1):
                ww = 9 if kind == 'traktor' else 6
                hh = 24 if kind == 'traktor' else 13
                cv.rect(cx + sx * (w - (0 if kind == 'traktor' else 4)) - ww // 2, g - hh, ww, hh, rgb('1c1d22'))
                for k in range(0, hh, 4): cv.rect(cx + sx * (w - (0 if kind == 'traktor' else 4)) - ww // 2, g - hh + k, ww, 1, rgb('3f424a'))
            if kind == 'traktor':
                cv.rect(cx - w + 4, g - 32, (w - 4) * 2, 24, col[2]); cv.rect(cx - w + 4, g - 32, 4, 24, col[3]); cv.rect(cx + w - 8, g - 32, 4, 24, col[1])
                rider(cx, g - 22 - j, d)
                if not back:
                    cv.rect(cx - w + 3, g - 30, (w - 3) * 2, 22, col[2]); cv.rect(cx - w + 6, g - 26, (w - 6) * 2, 14, rgb('3a3f46'))
                    for k in range(3): cv.rect(cx - w + 7, g - 24 + k * 4, (w - 7) * 2, 1, rgb('767e84'))
                    for sx in (-1, 1): cv.ell(cx + sx * 7, g - 28, 2, 2, rgb('fff2b0'))
                cv.rect(cx - w - 1, tp - 6, w * 2 + 2, 4, col[2]); cv.rect(cx - w - 1, tp - 6, w * 2 + 2, 1, col[4]); cv.rect(cx - w, tp - 2, 2, 24, rgb('3a3f46')); cv.rect(cx + w - 2, tp - 2, 2, 24, rgb('3a3f46'))
            else:
                bed = R['plank'] if kind == 'truk' else col
                if back:
                    for k in range(5):
                        palms.bunch(cv, cx - w + 5 + k * (w * 2 - 8) // 4, tp + 12 - (k % 2) * 2, 5, 5, R['fruit'], k)
                    cv.rect(cx - w, tp + 14, w * 2, g - tp - 21, bed[2]); cv.rect(cx - w, tp + 14, w * 2, 2, bed[3]); cv.rect(cx - w, g - 11, w * 2, 3, bed[1])
                    for sx in (-1, 1): cv.rect(cx + sx * (w - 3) - 2, g - 15, 4, 3, rgb('d8443a'))
                    cv.rect(cx - 6, g - 14, 12, 4, rgb('23242a'))
                else:
                    cv.rect(cx - w + 2, tp, w * 2 - 4, 18, col[2]); cv.rect(cx - w + 2, tp, w * 2 - 4, 2, col[4]); cv.rect(cx - w + 4, tp + 4, w * 2 - 8, 11, glass[2]); cv.rect(cx - w + 4, tp + 4, w * 2 - 8, 2, glass[1]); cv.line(cx - w + 8, tp + 14, cx - w + 14, tp + 6, glass[3], 2)
                    cv.rect(cx - w, tp + 17, w * 2, g - tp - 24, col[2]); cv.rect(cx - w, tp + 17, w * 2, 2, col[3]); cv.rect(cx - w, g - 11, w * 2, 4, rgb('55606a'))
                    cv.rect(cx - w + 9, g - 19, w * 2 - 18, 5, rgb('2c3138'))
                    for sx in (-1, 1): cv.ell(cx + sx * (w - 5), g - 16, 3, 3, rgb('fff2b0'))
    soft_outline(cv, .2)
    rx = {'sepeda': 22, 'motor': 22, 'pickup': 34, 'traktor': 28, 'truk': 40}[kind] if d == 's' else {'sepeda': 10, 'motor': 11, 'pickup': 20, 'traktor': 18, 'truk': 24}[kind]
    return shadow(cv, cx, g - 1, rx, 4.4, 66)


if __name__ == '__main__':
    import sys
    o = sys.argv[1]
    f = frames('petani', ANIMS)
    sheet([v for k, v in f.items()], o + '/char_player.png', 2, 16, pad=0)
    al = []
    for n in PEOPLE:
        al += [body(PEOPLE[n], 'd', P()), body(PEOPLE[n], 's', ANIMS['walk'][1])]
    sheet(al, o + '/char_npc.png', 3, 10, pad=0)
    sheet([portrait(n) for n in PEOPLE], o + '/portraits.png', 3, 8)
    sheet([vehicle(k, d) for k in ('sepeda', 'motor', 'pickup', 'traktor', 'truk') for d in 'dus'], o + '/veh.png', 3, 6, pad=2)
