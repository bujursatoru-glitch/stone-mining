"""Rakit semua gambar: python3 build.py <folder game/art> [folder pratinjau]"""
import json, sys, os
from px import *
import palms, chars, builds, props, tiles


def collect():
    it = {}      # nama -> (Cv, jangkar, pangkas)
    for s in palms.STAGES:
        big = s in ('dewasa', 'produktif', 'tua')
        for m in (palms.MUT if big else ['normal']):
            for f in ((0, 1, 2) if big and m == 'normal' else ((1, 2) if big else (0,))):
                it[f'sawit/{s}/{m}/{f}'] = (palms.palm(s, m, f), (56, 126), True)
    it['sawit/peremajaan/normal/0'] = (palms.stump(), (56, 126), True)
    for n in chars.PEOPLE:
        an = chars.ANIMS if n == 'petani' else ({'idle': 1, 'walk': 1, 'interact': 1} if n not in ('pekerja_a', 'pekerja_b', 'dimas') else {'idle': 1, 'walk': 1, 'plant': 1, 'water': 1, 'harvest': 1, 'carry': 1})
        for k, c in chars.frames(n, an).items():
            it[k] = (c, (chars.CX, chars.FY), True)
        it[f'potret/{n}'] = (chars.portrait(n), (0, 0), False)
    it['petani/sleep/d/0'] = (chars.sleeping('petani'), (24, 36), True)
    for k in ('sepeda', 'motor', 'pickup', 'traktor', 'truk'):
        for d in 'dus':
            it[f'{k}/{d}'] = (chars.vehicle(k, d), (48, 73), True)
    for k, c in builds.all_buildings().items():
        it['bgn/' + k] = (c, (c.w // 2, c.h - 9), True)
    for k, c in props.all_cache().items():
        flat = k in ('papan_jembatan', 'padi', 'papan_rusak')
        it['obj/' + k] = (c, (0, 0) if flat else (c.w // 2, c.h - 5), not flat)
    for k, c in props.icons().items():
        it['ikon/' + k] = (c, (0, 0), False)
    for k, c in props.ui().items():
        it['ui/' + k] = (c, (0, 0), False)
    return it


def pack(it, W=2048):
    rec = []
    for k, (c, an, trim) in it.items():
        bb = c.im.getbbox() if trim else (0, 0, c.w, c.h)
        im = c.im.crop(bb)
        rec.append([k, im, bb[0] - an[0], bb[1] - an[1]])
    rec.sort(key=lambda r: (-r[1].height, -r[1].width))
    x = y = 2; rowh = 0; out = {}; pos = []
    for k, im, ox, oy in rec:
        w, h = im.size
        if x + w + 2 > W:
            x = 2; y += rowh + 2; rowh = 0
        pos.append((im, x, y)); out[k] = [x, y, w, h, ox, oy]; x += w + 2; rowh = max(rowh, h)
    H = y + rowh + 2
    at = Image.new('RGBA', (W, H))
    for im, x, y in pos:
        at.paste(im, (x, y))
    return at, out


if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    at, rec = pack(collect()); at.save(out + '/atlas.png', optimize=True); json.dump(rec, open(out + '/atlas.json', 'w'), separators=(',', ':'))
    tl, half = tiles.build(); tl.save(out + '/tiles.png', optimize=True)
    # ikon aplikasi
    p = palms.palm('produktif', 'golden', 2); ic = Cv(128, 128); ic.d.rounded_rectangle([0, 0, 127, 127], 26, fill=(*R['green'][1], 255)); ic.d.rounded_rectangle([5, 5, 122, 122], 22, fill=(*R['green'][3], 255)); ic.ell(64, 60, 44, 44, rgb('f6d98a')); ic.rect(5, 104, 118, 12, R['laterit'][2]); ic.im.alpha_composite(palms.palm('produktif', 'normal', 2).im.crop((0, 10, 112, 136)), (8, -16)); im = ic.im.resize((512, 512), Image.NEAREST)
    im.save(out + '/ikon.png')
    # ikon adaptif Android: isi aman di lingkaran tengah, latar terpisah
    full = im.convert('RGBA')
    depan = Image.new('RGBA', (432, 432), (0, 0, 0, 0))
    inti = full.crop((52, 52, 460, 460)).resize((272, 272), Image.NEAREST)
    mask = Image.new('L', (272, 272), 0)
    from PIL import ImageDraw
    ImageDraw.Draw(mask).ellipse((0, 0, 271, 271), fill=255)
    depan.paste(inti, (80, 80), mask)
    depan.save(out + '/ikon_depan.png')
    Image.new('RGBA', (432, 432), full.getpixel((60, 60))).save(out + '/ikon_latar.png')
    print('atlas', at.size, len(rec), 'tiles', tl.size, 'baris', half)
