# Audit 0.1.1 dan peningkatan 0.2.0

Cadangan sebelum perubahan besar: tag git lokal `cadangan-0.1.1` pada commit 0.1.1 terakhir (`27f4b11`).
Tidak ada sistem permainan yang dihapus. Simpanan tetap memakai format yang sama.

## Temuan dan tindakan
| Bagian | Temuan di 0.1.1 | Tindakan di 0.2.0 |
|---|---|---|
| Animasi | Klip diputar langsung. Tidak ada mesin keadaan, IK, atau kaki yang menapak | `AnimationTree` dengan mesin keadaan, peredam peralihan, IK dua tulang untuk kaki dan tangan, condong badan, pandangan mata |
| Animasi | Duduk, bangun, dan berputar terjadi seketika | Klip duduk dan bangun, langkah putar di tempat, berhenti dan mulai berjalan bertahap |
| Rig | Jari menekuk ke arah salah, lengan terpuntir, sabuk dan kerudung menembus badan | Tekukan jari, puntiran lengan, dan bahu ditulis ulang untuk 19 tokoh |
| Interaksi | Pintu dan benda tidak tersentuh tangan | Pintu berengsel, benda dibawa di tangan, menulis di papan dengan tangan mengikuti teks |
| Vegetasi | Pohon seperti lipatan kertas, rumput jarang | Jenis pohon dan semak khas Kalimantan, rumput rapat bertingkat, kebun sawit |
| Lingkungan | Dinding dan jalan bersih merata, rumah kosong | Noda hujan dan debu tanah, detail sekolah dan rumah, kabel, ayam, burung, partikel, genangan |
| Cahaya | Senja dan malam terlalu gelap, matahari bocor ke ruangan bila bayangan dimatikan | Kurva cahaya per jam ditulis ulang, kebocoran ditutup dengan peta cahaya |
| Warna di HP | Shader menulis warna linear, sedangkan renderer OpenGL Godot memintanya dalam sRGB. Nada gelap menjadi pekat dan putih terpotong menjadi abu-abu | Setiap shader mengeluarkan warna sesuai renderernya. Selisih kecerahan rata-rata OpenGL dan Vulkan kini di bawah 5% di titik yang diuji |
| Grafis | Hanya 4 tingkat kualitas, sebagian besar isinya tidak bisa diatur | 5 preset dan Kustom, 15 setelan, deteksi otomatis, dan peringatan |
| Antarmuka | Kotak di mana-mana, tanpa peta dan tas, ikon tidak seragam | Sistem desain baru untuk semua layar, peta, tas, dan HUD tanpa kotak |
| Kinerja | Setiap ikon digambar dari puluhan garis: antarmuka saja 185 draw call | Satu lembar ikon: 51 draw call |
| Kinerja | Bangunan digambar ulang per material untuk bayangan | Satu mesh khusus bayangan per bangunan |
| Kinerja | Perabot dan pohon jauh digambar per jenis | Digabung per petak dan per material |
| Performa di HP | RAM tidak terbaca di Android, dan Terapkan membekukan layar tanpa penjelasan di perangkat lambat | RAM dibaca lewat Java, setelan diterapkan bertahap dengan garis kemajuan |
| Animasi | Penjaga sekolah menyapu tanpa sapu, celana menembus baju yang tidak dimasukkan | Sapu digenggam dua tangan dengan IK, bentuk celana di balik baju diperbaiki untuk 4 tokoh |

## Urutan pengerjaan
1. Animasi dan rig tokoh.
2. Inti pengaturan grafis, supaya setiap penambahan visual bisa diturunkan di HP lemah.
3. Lingkungan, material, dan cahaya.
4. Antarmuka.
5. Warna OpenGL, optimasi, dan pengujian.

## Batas teknis
- Model tokoh dibuat dari anatomi dasar CC0 dan skrip Blender. Wajah, rambut, dan kain tidak setara game berbiaya besar.
- OpenGL ES dipilih demi kestabilan di Android. Akibatnya FXAA tidak tersedia di HP. MSAA di GPU Mali
  bisa [membocorkan memori](https://github.com/godotengine/godot/issues/126228) bila dipakai bersama skala render atau penyesuaian
  warna, jadi dimatikan di sana. Di HP lain MSAA hanya menyala sendirian: skala 100%, tanpa resolusi adaptif, SSAO, dan pendar.
  Pendar dan penyesuaian warna juga dimatikan di Mali dan PowerVR sebagai pencegahan.
- SSAO di HP hanya menyala di Ultra.

## Perbaikan 0.2.1: layar mati hidup saat grafis dinaikkan
Dilaporkan pemain. Direproduksi dengan `tests/kedip.gd`, yang mengikuti alur menu dan membaca kecerahan setiap bingkai.

| Penyebab di 0.2.0 | Perbaikan |
|---|---|
| Layar ditutup hitam total selama setelan diterapkan | Gambar terakhir dibekukan sebagai penutup (`TutupBeku`), lalu memudar ke gambar baru |
| Setelan lama kembali sendiri bila "Pertahankan" tidak ditekan dalam 15 detik, sehingga layar hitam sekali lagi | Hitungan mundur dihapus. Setelan menetap, dan FPS hasilnya ditampilkan. Bila gim tertutup saat menerapkan, peluncuran berikutnya memakai mode aman |
| Deteksi Otomatis berganti-ganti preset di depan pemain | Dilakukan di balik penutup yang sama |
| Hampir semua shader dikompilasi dalam satu bingkai, sehingga garis kemajuan tampak macet (3,9 detik di PC uji) | Satu jenis bahan per bingkai, termasuk tokoh pemain. Bingkai terlama 1,4 detik |

Pencegahan tambahan: resolusi adaptif tidak lagi bolak-balik di sekitar batas FPS, dan MSAA di HP tidak dipakai bersama fitur
yang bisa membocorkan memori.
