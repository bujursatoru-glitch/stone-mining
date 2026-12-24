"""Naskah, urutan gambar, dan waktu video perkenalan. Semua waktu dihitung dari sini.

Kalau folder suara berisi 01.mp3 ... 16.mp3 (atau .wav), panjang setiap kalimat diambil dari rekamannya.
Kalau belum ada, panjangnya diperkirakan dari jumlah huruf."""
import os, subprocess

FPS = 30
KETUK = 60 / 84                     # tempo musik: 84 ketuk per menit
BAR = 4 * KETUK

# (kalimat, jeda minimal sebelumnya, awal bagian baru?). Tanda | = baris baru pada subtitle, || = subtitle berikutnya.
KALIMAT = [
    ("Halo semuanya!", 2.0, False),
    ("Perkenalkan, aku Samsuri,|biasa dikenal dengan nama Sam.", 0.4, False),
    ("Aku adalah developer di balik sebuah game|yang sedang aku kembangkan, yaitu...", 0.4, False),
    ("Aku Sang Penanam Sawit.", 0.6, True),
    ("Game ini terinspirasi dari kehidupan|masyarakat di Kalimantan,||khususnya kehidupan desa, perkebunan sawit,|dan berbagai aktivitas sehari-hari.", 1.3, True),
    ("Di sini, kalian akan memulai perjalanan|dari seorang penanam sawit biasa.", 0.5, True),
    ("Mengelola kebun, menanam pohon sawit,|merawat tanaman, menjual hasil panen,||membangun usaha,|dan mengembangkan kehidupan kalian.", 0.4, False),
    ("Namun, perjalanan ini tidak selalu mudah.", 0.6, True),
    ("Ada berbagai tantangan, mulai dari cuaca,|kondisi perkebunan, ekonomi,||hingga berbagai peristiwa yang terjadi|di lingkungan masyarakat.", 0.4, False),
    ("Lebih dari sekadar permainan farming,||aku ingin menghadirkan|sebuah dunia yang terasa hidup.", 0.6, True),
    ("Ada warga, sekolah, pasar, kendaraan,|pekerjaan, interaksi, cerita,||dan berbagai aktivitas masyarakat|yang bisa kalian temukan.", 0.4, False),
    ("Ini adalah salah satu karya|yang sedang aku bangun dengan penuh semangat.", 0.5, True),
    ("Aku berharap kalian bisa ikut menjadi|bagian dari perjalanan ini.", 0.4, False),
    ("Aku Sam.", 0.5, True),
    ("Dan inilah...", 0.5, False),
    ("AKU SANG PENANAM SAWIT.", 0.6, False),
]
AKHIR = 4.4                         # kartu penutup sesudah kalimat terakhir

# adegan: (nama, kalimat, bagian kalimat 0..1, geser detik, masuk, detik mulai di dalam rekaman)
ADEGAN = [
    ("fajar", None, 0, 0, "gelap", 0),
    ("sam", 2, 0, -0.25, "larut", 0),
    ("hamparan", 4, 0, -0.35, "larut", 0),
    ("jembatan", 5, 0, -0.5, "larut", 0),
    ("desa", 5, .47, 0, "larut", 0),
    ("panen_riski", 5, .63, 0, "potong", 0),
    ("sawah", 5, .78, 0, "potong", 0),
    ("berangkat", 6, 0, -0.35, "larut", 0),
    ("sabit", 6, .78, 0, "potong", 0),
    ("tanam", 7, .13, 0, "potong", 0),
    ("siram", 7, .28, 0, "potong", 0),
    ("panen", 7, .40, 0, "potong", 2.0),
    ("angkut", 7, .52, 0, "potong", 0.6),
    ("usaha", 7, .64, 0, "potong", 0.2),
    ("badai", 8, 0, -0.45, "gelap", 0),
    ("kemarau", 9, .28, 0, "potong", 0),
    ("harga", 9, .45, 0, "potong", 0.4),
    ("kebakaran", 9, .56, 0, "potong", 0),
    ("lapangan", 10, 0, -0.45, "gelap", 0),
    ("senja", 10, .58, 0, "larut", 0),
    ("sekolah", 11, 0, -0.15, "larut", 0),
    ("pasar", 11, .13, 0, "potong", 0),
    ("kota", 11, .23, 0, "potong", 0),
    ("mancing", 11, .32, 0, "potong", 0),
    ("vina", 11, .41, 0, "potong", 0),
    ("festival", 11, .54, 0, "potong", 0),
    ("hutan", 12, 0, -0.35, "larut", 0),
    ("sungai", 13, 0, -0.2, "larut", 0),
    ("penutup", 14, 0, -0.5, "larut", 0),
]


def panjang(p):
    return float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", p]))


def suara(folder, i):
    for e in (".wav", ".mp3", ".ogg", ".m4a"):
        p = os.path.join(folder or "", "%02d%s" % (i, e))
        if folder and os.path.exists(p):
            return p
    return None


def susun(folder=None):
    """Kembali {kalimat: [(mulai, selesai, teks)], bagian: [detik], adegan: [(nama, mulai, selesai, masuk, dalam)], total}."""
    t, kal, bag = 0.0, [], [0.0]
    for i, (teks, jeda, baru) in enumerate(KALIMAT, 1):
        p = suara(folder, i)
        polos = " ".join(teks.replace("|", " ").split())
        d = panjang(p) if p else max(0.9, len(polos) / 16.6 + 0.16 * (polos.count(",") + polos.count(".") - 1))
        t += jeda
        if baru:                    # bagian baru jatuh pada setengah birama, supaya gambar, musik, dan suara bertemu
            t = -(-t // (BAR / 2)) * (BAR / 2)
            bag.append(t)
        kal.append((t, t + d, teks))
        t += d
    total = round(t + AKHIR, 2)
    mulai = []
    for n, k, f, g, masuk, dalam in ADEGAN:
        mulai.append(0.0 if k is None else kal[k - 1][0] + f * (kal[k - 1][1] - kal[k - 1][0]) + g)
    ad = [(a[0], round(m * FPS) / FPS, round(e * FPS) / FPS, a[4], a[5]) for a, m, e in zip(ADEGAN, mulai, mulai[1:] + [total])]
    return {"kalimat": kal, "bagian": bag, "adegan": ad, "total": total}


def subtitle(kal):
    """Potongan subtitle [(mulai, selesai, teks)], dibagi menurut panjang teksnya."""
    out = []
    for a, b, teks in kal:
        kel = [x.split("|") for x in teks.split("||")]
        n = sum(len(" ".join(k)) for k in kel)
        t = a
        for k in kel:
            d = (b - a) * len(" ".join(k)) / n
            out.append((t, t + d, "\n".join(k)))
            t += d
    return out


if __name__ == "__main__":
    import sys
    r = susun(sys.argv[1] if len(sys.argv) > 1 else None)
    for i, (a, b, t) in enumerate(r["kalimat"], 1): print("%2d %6.2f %6.2f %s" % (i, a, b, t.replace("|", " / ")))
    for n, a, b, m, d in r["adegan"]: print("%-12s %6.2f %6.2f  %.2f %s" % (n, a, b, b - a, m))
    print("bagian", [round(x, 2) for x in r["bagian"]], "total", r["total"])
