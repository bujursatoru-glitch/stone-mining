"""Menyusun rekaman adegan, tulisan, subtitle, dan suara menjadi satu MP4.
python3 gabung.py <folder rekaman> <keluaran.mp4> [narasi.mp3] [--cuplik t1,t2,...]"""
import os, subprocess, sys, tempfile, wave
from functools import lru_cache
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import naskah

W, H, FPS = 1920, 1080, naskah.FPS
SINI = os.path.dirname(os.path.abspath(__file__))
F, KELUAR = sys.argv[1], sys.argv[2]
SUARA = sys.argv[3] if len(sys.argv) > 3 and not sys.argv[3].startswith("--") else None
R = naskah.susun()
AD, KAL, TOTAL = R["adegan"], R["kalimat"], R["total"]
SUB = [x[:3] for x in R["subtitle"] if x[3] not in naskah.JUDUL]
KREM, EMAS, GELAP = (255, 243, 214), (255, 215, 106), (27, 20, 18)


def huruf(n, px):
    """Huruf milik game, dibuka dari woff2 ke ttf sementara."""
    p = os.path.join(tempfile.gettempdir(), "film_%s.ttf" % n)
    if not os.path.exists(p):
        from fontTools.ttLib import TTFont
        f = TTFont(os.path.join(SINI, "../../game/fonts/%s.woff2" % n)); f.flavor = None
        f.save(p + str(os.getpid())); os.replace(p + str(os.getpid()), p)
    return ImageFont.truetype(p, px)


def halus(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3 - 2 * x)


def pelan(x):
    x = min(1.0, max(0.0, x))
    return 1 - (1 - x) ** 3


@lru_cache(None)
def berkas(n):
    d = os.path.join(F, n)
    fs = sorted(x for x in os.listdir(d) if x.endswith(".png"))
    return d, fs, int(open(os.path.join(d, "awal")).read())


@lru_cache(4)
def ambil(n, i):
    d, fs, awal = berkas(n)
    return Image.open(os.path.join(d, fs[min(len(fs) - 1, awal + i)])).convert("RGB")


def potong(im, zoom, cx, cy):
    """Potongan dengan perbesaran halus dari rekaman 4K."""
    w, h = im.width / zoom, im.height / zoom
    x = min(max(cx * im.width - w / 2, 0), im.width - w)
    y = min(max(cy * im.height - h / 2, 0), im.height - h)
    return im.resize((W, H), Image.BICUBIC if w < W * 1.2 else Image.BOX if zoom == 1 else Image.LANCZOS, box=(x, y, x + w, y + h))


def bingkai(im):
    """Layar antarmuka ditaruh lebih kecil di atas bayangannya sendiri, supaya subtitle tidak menutupi isinya."""
    bg = im.resize((W // 8, H // 8), Image.BOX).filter(ImageFilter.GaussianBlur(4)).resize((W, H), Image.BICUBIC).point(lambda v: int(v * .42))
    w, h = 1520, 855
    x, y = (W - w) // 2, 34
    ImageDraw.Draw(bg).rectangle((x - 5, y - 5, x + w + 4, y + h + 4), fill=(92, 66, 40))
    bg.paste(im.resize((w, h), Image.LANCZOS), (x, y))
    return bg


def gambar(i, t):
    """Gambar adegan ke-i pada detik t (boleh sedikit lewat dari akhirnya, untuk larutan)."""
    n, a, b, _, dalam = AD[i]
    im = ambil(n, int(round((t - a + dalam) * FPS)))
    if n == "sam":
        return potong(im, 1.0 + 0.62 * halus((t - a) / (b - a)), 0.5, 0.56)
    if n == "penutup":
        return potong(im, 2.0 - 1.0 * halus((t - a) / (KAL[-1][0] - a + 0.4)), 0.5, 0.74)
    if n in ("harga", "vina"):
        return bingkai(im)
    return im if im.size == (W, H) else im.resize((W, H), Image.LANCZOS)


@lru_cache(1)
def pinggir():
    y, x = np.mgrid[0:H, 0:W]
    d = np.sqrt(((x - W / 2) / (W * .62)) ** 2 + ((y - H / 2) / (H * .66)) ** 2)
    v = 1 - 0.42 * np.clip(d - 0.55, 0, 1) ** 1.5
    return v[..., None].astype(np.float32)


@lru_cache(None)
def tulisan(teks, n, px, warna, garis=0, jarak=0, rata="center"):
    f = huruf(n, px)
    lebar = lambda s: sum(f.getlength(c) + jarak for c in s) - jarak if jarak else f.getlength(s)
    baris = teks.split("\n")
    tinggi = int(px * 1.24)
    w = int(max(lebar(b) for b in baris)) + garis * 2 + 8
    im = Image.new("RGBA", (w, tinggi * len(baris) + garis * 2 + 8), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for k, b in enumerate(baris):
        x = (w - lebar(b)) / 2 if rata == "center" else garis + 4
        y = garis + 2 + k * tinggi
        for c in (b if jarak else [b]):
            d.text((x, y), c, font=f, fill=warna + (255,), stroke_width=garis, stroke_fill=GELAP + (255,))
            x += f.getlength(c) + jarak
    return im


@lru_cache(None)
def kotak_subtitle(teks):
    t = tulisan(teks, "tebal", 42, (255, 255, 255), 3)
    im = Image.new("RGBA", (t.width + 56, t.height + 20), (0, 0, 0, 0))
    ImageDraw.Draw(im).rounded_rectangle((0, 0, im.width - 1, im.height - 1), 12, fill=(16, 12, 10, 150))
    im.alpha_composite(t, (28, 12))
    return im


@lru_cache(1)
def logo():
    im = Image.open(os.path.join(F, "logo.png")).convert("RGBA")
    return im.crop(im.getbbox())


@lru_cache(1)
def pita():
    g = logo()
    return g.crop((0, g.height - 34, g.width, g.height)).crop((20, 0, 20 + 64 * 8, 34))


def taruh(im, x, y, lapis, kuat=1.0, zoom=1.0):
    if kuat <= 0.004: return
    if zoom != 1.0: lapis = lapis.resize((max(1, int(lapis.width * zoom)), max(1, int(lapis.height * zoom))), Image.LANCZOS)
    if kuat < 1.0:
        lapis = lapis.copy()
        lapis.putalpha(lapis.getchannel("A").point(lambda v: int(v * kuat)))
    im.paste(lapis, (int(x - lapis.width / 2), int(y - lapis.height / 2)), lapis)


def gelapkan(im, k):
    return im if k <= 0 else im.point(lambda v: int(v * (1 - k)))


@lru_cache(1)
def tirai():
    y = np.clip((np.arange(H) - 690) / 130, 0, 1)
    return Image.fromarray(np.repeat((y * 255).astype(np.uint8)[:, None], W, 1))


def lukis(t):
    i = max(j for j, a in enumerate(AD) if a[1] <= t + 1e-6)
    n, a, b, masuk, _ = AD[i]
    im = gambar(i, t)
    if masuk == "larut" and t - a < 0.5:
        im = Image.blend(gambar(i - 1, t), im, halus((t - a) / 0.5))
    hitam = 0.0
    if masuk == "gelap" and i > 0: hitam = max(hitam, 1 - halus((t - a) / 0.45))
    if i + 1 < len(AD) and AD[i + 1][3] == "gelap": hitam = max(hitam, 1 - halus((b - t) / 0.35))
    x = np.asarray(im, dtype=np.float32)
    x = (x - 128) * 1.05 + 130
    x = x * pinggir() * np.array([1.02, 1.0, 0.965], np.float32)
    im = Image.fromarray(np.clip(x, 0, 255).astype(np.uint8))

    if n == "sam":                                              # nama developer
        t0 = KAL[1][0] + (KAL[1][1] - KAL[1][0]) * 0.55
        k = pelan((t - t0) / 0.6) * (1 - halus((t - b + 0.7) / 0.5))
        if k > 0:
            g = Image.new("RGBA", (W, 190), (0, 0, 0, 0))
            nm, jb = tulisan("SAM", "judul", 116, EMAS, 7, 4), tulisan("— GAME DEVELOPER", "judul", 62, KREM, 6, 2)
            g.alpha_composite(nm, (0, 0)); g.alpha_composite(jb, (nm.width + 18, 46)); g.alpha_composite(pita(), (8, 146))
            taruh(im, 130 + W / 2 - 70 * (1 - k), 760, g, k)
    if n == "hamparan":                                         # judul pertama
        t0 = KAL[3][0] - 0.1
        k = pelan((t - t0) / 0.7)
        im = gelapkan(im, 0.34 * k)
        taruh(im, W / 2, H / 2 - 10, logo(), k, 0.94 + 0.06 * k)
    if n == "penutup":
        t0 = KAL[-1][0]
        k = pelan((t - t0) / 0.9)
        g = halus((t - t0 + 0.2) / 1.0)                          # gelap di belakang tulisan, terang di tempat karakternya berdiri
        if g > 0: im = Image.composite(im, gelapkan(im, 0.58 * g), tirai())
        taruh(im, W / 2, 292, logo(), k, (0.94 + 0.06 * k) * 0.95)
        k = halus((t - t0 - 0.9) / 0.6)
        g = tulisan("Created & Developed by", "teks", 34, KREM, 3)
        taruh(im, W / 2, 536, g, k)
        taruh(im, W / 2, 598, tulisan("SAMSURI AL AZIZ", "judul", 76, EMAS, 6, 4), k)
        k = halus((t - t0 - 1.7) / 0.6)
        taruh(im, W / 2, 700, tulisan("“Berawal dari seorang penanam sawit biasa,\nmenuju sebuah perjalanan luar biasa.”", "teks", 36, (255, 255, 255), 3), k)
    im = gelapkan(im, hitam)
    if t < 2.6:                                                 # layar gelap yang perlahan terbuka
        k = halus((t - 0.25) / 2.3)
        im = gelapkan(im, 1 - halus((t - 0.15) / 1.7))
        s = int(H / 2 * (1 - k))
        if s > 0:
            d = ImageDraw.Draw(im); d.rectangle((0, 0, W, s), fill=0); d.rectangle((0, H - s, W, H), fill=0)
    if t > TOTAL - 0.8: im = gelapkan(im, halus((t - TOTAL + 0.8) / 0.75))
    for a, b, teks in SUB:
        if a - 0.05 <= t < b:
            k = min(1.0, (t - a + 0.05) / 0.12, (b - t) / 0.08 + 0.1)
            g = kotak_subtitle(teks)
            taruh(im, W / 2, H - 46 - g.height / 2, g, max(0.0, k))
    return im


def bagian(arg):
    a, b, p = arg
    x = subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % (W, H), "-r", str(FPS), "-i", "-", "-an", "-c:v", "libx264", "-preset", "medium", "-crf", "18",
                          "-threads", "1", "-pix_fmt", "yuv420p", "-vf", "scale=out_color_matrix=bt709:out_range=tv", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-g", "60", "-bf", "2", p], stdin=subprocess.PIPE)
    for f in range(a, b): x.stdin.write(lukis(f / FPS).tobytes())
    x.stdin.close()
    if x.wait(): raise SystemExit("ffmpeg gagal")
    return p


# ---------------------------------------------------------------- suara
SR = 48000


def baca(p):
    b = subprocess.check_output(["ffmpeg", "-v", "error", "-i", p, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"])
    return np.frombuffer(b, np.float32).reshape(-1, 2).copy()


def keras(x):
    """Kerasnya bagian yang berbunyi (RMS dari potongan 0,4 detik yang tidak senyap)."""
    n = int(SR * .4); r = np.array([np.sqrt((x[i:i + n] ** 2).mean()) for i in range(0, max(1, len(x) - n), n // 2)])
    return float(np.sqrt((r[r > r.max() * .1] ** 2).mean())) if r.max() > 0 else 1.0


def audio(keluar):
    import iringan
    n = int(TOTAL * SR)
    mus = os.path.join(F, "musik.wav"); iringan.main(mus)
    m = baca(mus)[:n]; m = np.vstack([m, np.zeros((n - len(m), 2), np.float32)])
    m *= 0.078 / keras(m)
    lat = np.zeros((n, 2), np.float32)
    kuat = {"fajar": 2.4, "sam": 1.5, "hamparan": .8, "jembatan": .7, "badai": 1.1, "kebakaran": .8, "festival": .7, "kota": .7, "mancing": 1.0, "penutup": 1.6, "angkut": .38, "sungai": .36, "sawah": 1.6, "berangkat": 1.4}
    for nm, a, b, masuk, dalam in AD:
        d, fs, awal = berkas(nm)
        x = baca(os.path.join(d, "g.wav"))[int((awal / FPS + dalam) * SR):]
        ekor = 0.45
        x = x[: int((b - a + ekor) * SR)] * kuat.get(nm, 1.0)
        i, o = int(.25 * SR), int(ekor * SR)
        i = min(i, len(x) // 3); o = min(o, len(x) // 3)
        x[:i] *= np.linspace(0, 1, i)[:, None]; x[-o:] *= np.linspace(1, 0, o)[:, None]
        p = int(a * SR); q = min(n, p + len(x)); lat[p:q] += x[: q - p]
    lat *= 0.7
    lat = np.tanh(lat * 1.4) / 1.4
    v = np.zeros((n, 2), np.float32)
    ada = 0
    if SUARA:                                                   # satu penguatan untuk seluruh rekaman, supaya naik turunnya suara tetap alami
        b = subprocess.check_output(["ffmpeg", "-v", "error", "-i", SUARA, "-af", "highpass=f=70,acompressor=threshold=-22dB:ratio=2:attack=6:release=140", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"])
        x = np.frombuffer(b, np.float32).reshape(-1, 2); x = x * (0.16 / keras(x))
        for a, b, t in R["potong"]:
            s = x[int(a * SR):int(b * SR)].copy(); k = int(.015 * SR)
            s[:k] *= np.linspace(0, 1, k)[:, None]; s[-k:] *= np.linspace(1, 0, k)[:, None]
            p = int(t * SR); v[p:p + len(s)] += s; ada += 1
    if ada:                                                     # musik dan suara dunia merunduk selagi narator berbicara
        w = int(.02 * SR); e = np.abs(v).max(1)
        e = np.repeat(np.array([e[i:i + w].max() for i in range(0, n, w)]) > 0.012, w)[:n].astype(np.float32)
        g = np.zeros(n // w + 1, np.float32); y = 0.0
        for i in range(len(g)):
            z = e[min(n - 1, i * w)]; y += (z - y) * (0.16 if z > y else 0.035); g[i] = y
        g = np.interp(np.arange(n), np.arange(len(g)) * w, g)[:, None]
        m *= 1 - 0.63 * g; lat *= 1 - 0.66 * g
    x = m + lat + v
    x[-int(.9 * SR):] *= np.linspace(1, 0, int(.9 * SR))[:, None]
    x *= min(1.0, 0.98 / np.abs(x).max())
    with wave.open(keluar, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
    return ada


def jam(t):
    d = round(t * 1000)
    return "%02d:%02d:%02d,%03d" % (d // 3600000, d // 60000 % 60, d // 1000 % 60, d % 1000)


if __name__ == "__main__":
    if "--cuplik" in sys.argv:                                  # beberapa bingkai saja, untuk diperiksa mata
        ts = [float(x) for x in sys.argv[sys.argv.index("--cuplik") + 1].split(",")]
        with Pool(4) as p: g = p.map(lukis, ts)
        k = 3; im = Image.new("RGB", (k * 640, -(-len(g) // k) * 360))
        for j, x in enumerate(g): im.paste(x.resize((640, 360), Image.LANCZOS), (j % k * 640, j // k * 360))
        im.save(KELUAR); sys.exit()
    huruf("judul", 20), huruf("teks", 20), huruf("tebal", 20)
    N = int(round(TOTAL * FPS)); tmp = tempfile.mkdtemp(dir=F)
    batas = list(range(0, N, 120)) + [N]
    if batas[-1] - batas[-2] < 30 and len(batas) > 2: batas.pop(-2)
    with Pool(os.cpu_count()) as p:
        s = p.apply_async(audio, (tmp + "/a.wav",))
        ps = p.map(bagian, [(a, b, "%s/%04d.mp4" % (tmp, a)) for a, b in zip(batas, batas[1:])], 1)
        ada = s.get()
    open(tmp + "/daftar", "w").write("".join("file '%s'\n" % x for x in ps))
    ukur = subprocess.run(["ffmpeg", "-hide_banner", "-i", tmp + "/a.wav", "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
    ln = "volume=%.2fdB,alimiter=limit=0.82:attack=3:release=60:level=false" % (-15.8 - float(ukur[ukur.rindex("I:") + 2:].split()[0]))
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "concat", "-safe", "0", "-i", tmp + "/daftar", "-i", tmp + "/a.wav", "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-af", ln, "-ar", "48000", "-c:a", "aac", "-b:a", "256k",
                    "-metadata", "title=Aku Sang Penanam Sawit", "-metadata", "artist=Samsuri Al Aziz", "-movflags", "+faststart", KELUAR], check=True)
    with open(os.path.splitext(KELUAR)[0] + ".srt", "w") as f:
        for i, (a, b, teks, _) in enumerate(R["subtitle"], 1): f.write("%d\n%s --> %s\n%s\n\n" % (i, jam(a), jam(b), teks))
    subprocess.run(["rm", "-r", tmp])
    print("%s: %.1f detik, kalimat bersuara %d dari %d" % (KELUAR, TOTAL, ada, len(KAL)))
