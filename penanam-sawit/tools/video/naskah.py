"""Naskah, urutan gambar, dan waktu video perkenalan. Semua waktu dihitung dari sini.

Narasi berasal dari satu rekaman utuh. AMBIL mencatat letak setiap kalimat di dalam rekaman itu; subtitle dan
pergantian gambar memakai detik rekaman yang sama, jadi semuanya tetap serempak walau jeda antar kalimat digeser."""

FPS = 30
KETUK = 60 / 84                     # tempo musik: 84 ketuk per menit

# (detik masuk, detik keluar, jeda sebelumnya, bagian musik baru? ("ketuk" = hanya dirapatkan ke ketukan), [(detik subtitle, teks)])
KALIMAT = [
    (0.00, 0.90, 2.0, False, [(0.00, "Halo semuanya!")]),
    (1.29, 4.95, 0.40, False, [(1.29, "Perkenalkan, aku Samsuri,\nbiasa dikenal dengan nama Sam.")]),
    (5.43, 9.78, 0.50, False, [(5.43, "Aku adalah developer dari sebuah game\nyang sedang aku kembangkan, yaitu...")]),
    (9.87, 11.26, 0.50, True, [(9.87, "Aku Sang Penanam Sawit.")]),
    (11.84, 17.90, 0.9, True, [(11.84, "Game ini terinspirasi dari kehidupan\nmasyarakat Indonesia,"), (15.17, "khususnya kehidupan pedesaan\ndi Kalimantan Timur.")]),
    (18.47, 23.95, 0.6, True, [(18.47, "Melalui game ini,"), (19.76, "aku ingin membawa kalian merasakan\nbagaimana kehidupan seorang penanam sawit,")]),
    (24.36, 31.08, 0.40, False, [(24.36, "mulai dari seseorang\nyang memulai semuanya dari nol,"), (27.40, "hingga membangun perkebunan\ndan menjadi pengusaha sawit yang sukses.")]),
    (31.66, 35.34, 0.55, True, [(31.66, "Namun, game ini bukan hanya\ntentang menanam dan memanen sawit.")]),
    (35.83, 44.10, 0.45, False, [(35.83, "Kalian juga akan menemukan\nkehidupan masyarakat desa,"), (38.84, "berbagai profesi, kendaraan,\nsekolah, pasar, interaksi antarwarga,")]),
    (44.31, 49.37, 0.25, True, [(44.31, "serta beragam peristiwa dan tantangan"), (46.42, "yang terinspirasi dari kehidupan nyata\ndi Indonesia.")]),
    (50.04, 52.02, 0.6, True, [(50.04, "Game ini masih dalam proses pengembangan.")]),
    (52.40, 58.38, 0.40, False, [(52.40, "Aku akan terus berusaha mengembangkan\ndunia, gameplay, cerita,"), (56.75, "dan berbagai fitur menarik lainnya.")]),
    (58.89, 63.83, 0.5, False, [(58.89, "Aku berharap suatu hari nanti"), (60.60, "game ini bisa menjadi salah satu karya\nyang membanggakan.")]),
    (64.36, 67.08, 0.5, True, [(64.36, "Terima kasih sudah meluangkan waktu\nuntuk mengenal game ini.")]),
    (67.54, 68.22, 0.5, False, [(67.54, "Aku Sam.")]),
    (68.36, 69.18, 0.35, False, [(68.36, "Dan inilah...")]),
    (69.60, 71.39, 0.4, "ketuk", [(69.60, "Aku Sang Penanam Sawit.")]),
]
JUDUL = (3, 16)                     # dua kalimat ini tampil sebagai logo, bukan subtitle
AKHIR = 4.8                         # kartu penutup sesudah kalimat terakhir

# adegan: (nama, detik rekaman saat gambar masuk, geser detik, cara masuk, detik mulai di dalam rekaman gambar)
ADEGAN = [
    ("fajar", None, 0, "gelap", 0),
    ("sam", 1.29, -0.25, "larut", 0),
    ("hamparan", 9.87, -0.35, "larut", 0),
    ("jembatan", 11.84, -0.45, "larut", 0),
    ("desa", 15.17, -0.1, "larut", 0),
    ("sawah", 16.75, 0, "potong", 0),
    ("berangkat", 18.47, -0.3, "larut", 0),
    ("sabit", 22.25, 0, "potong", 0),
    ("tanam", 24.36, -0.1, "potong", 0),
    ("siram", 25.90, 0, "potong", 0),
    ("panen", 27.40, -0.1, "potong", 2.0),
    ("angkut", 28.75, 0, "potong", 0.6),
    ("usaha", 29.85, 0, "potong", 0),
    ("pikul", 31.66, -0.25, "larut", 0),
    ("panen_riski", 33.75, 0, "potong", 0),
    ("lapangan", 35.83, -0.2, "potong", 0),
    ("mancing", 38.84, -0.1, "potong", 0),
    ("kota", 40.20, -0.05, "potong", 0),
    ("sekolah", 41.10, 0, "potong", 0),
    ("pasar", 42.02, -0.05, "potong", 0),
    ("kebakaran", 44.31, -0.05, "potong", 0),
    ("badai", 46.42, -0.05, "potong", 0),
    ("kemarau", 48.10, 0, "potong", 0),
    ("senja", 50.04, -0.35, "larut", 0),
    ("sungai", 52.40, -0.25, "larut", 0),
    ("harga", 55.10, 0, "potong", 0.4),
    ("vina", 55.95, 0, "potong", 0),
    ("festival", 56.75, 0, "potong", 0),
    ("hutan", 58.89, -0.35, "larut", 0),
    ("penutup", 64.36, -0.4, "larut", 0),
]


def susun():
    """Kembali {kalimat: [(mulai, selesai, teks)], subtitle: [(mulai, selesai, teks)], potong: [(masuk, keluar, mulai)], bagian, adegan, total}."""
    t, kal, sub, pot, bag = 0.0, [], [], [], [0.0]
    for i, (a, b, jeda, baru, teks) in enumerate(KALIMAT):
        t += jeda
        if baru:                    # bagian baru jatuh tepat pada ketukan, supaya gambar, musik, dan suara bertemu
            t = -(-t // KETUK) * KETUK
            if baru is True: bag.append(t)
        kal.append((t, t + b - a, " ".join(x for _, x in teks).replace("\n", " ")))
        pot.append((a, b, t))
        for (m, x), s in zip(teks, [m for m, _ in teks[1:]] + [b + 0.12]):
            sub.append((t + m - a, t + s - a, x, i))
        t += b - a
    total = round(t + AKHIR, 2)

    def letak(d):
        a, _, m = [p for p in pot if p[0] <= d + 1e-6][-1]
        return m + d - a
    mulai = [0.0 if a[1] is None else letak(a[1]) + a[2] for a in ADEGAN]
    ad = [(a[0], round(m * FPS) / FPS, round(e * FPS) / FPS, a[3], a[4]) for a, m, e in zip(ADEGAN, mulai, mulai[1:] + [total])]
    return {"kalimat": kal, "subtitle": sub, "potong": pot, "bagian": bag, "adegan": ad, "total": total}


if __name__ == "__main__":
    r = susun()
    for i, (a, b, t) in enumerate(r["kalimat"], 1): print("%2d %6.2f %6.2f %s" % (i, a, b, t))
    for n, a, b, m, d in r["adegan"]: print("%-12s %6.2f %6.2f  %.2f %s" % (n, a, b, b - a, m))
    print("bagian", [round(x, 2) for x in r["bagian"]], "total", r["total"])
