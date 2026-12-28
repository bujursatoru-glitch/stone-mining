# Audit 0.1.1, peningkatan 0.2.0, dan perbaikan sampai 0.2.3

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

## Perbaikan 0.2.2: penyisiran bug lewat sentuhan
Pemain melaporkan banyak bug, dengan contoh tulisan jurnal yang tidak terbaca. Bot uji lama (`tests/qa.gd`) memanggil fungsi
gim secara langsung, jadi tidak pernah melihat tombol yang tertutup, tulisan yang hilang, atau layar yang menelan sentuhan.
Bot baru `tests/pemain.gd` hanya memakai ketukan jari pada tombol yang tampak dan memeriksa setiap layar yang muncul.

| Bug | Akibat bagi pemain | Perbaikan |
|---|---|---|
| Telepon dan ringkasan berjalan di balik tirai hitam sesudah pukul 23.18 | Layar hitam dan gim macet | Tirai dibuka lebih dulu, dan sentuhan berlaku begitu layar mulai terang |
| Pak Syahrani hanya menyambut bila bahan ajar sudah disiapkan | Cerita hari pertama terkunci bila langsung berangkat | Sambutan dan tujuan tetap terbuka |
| Memuat simpanan saat naik motor menghapus motornya | Motor hilang dan galat terus-menerus | Pemain turun dulu sebelum simpanan dimuat |
| Jari kedua tidak bisa menekan tombol selagi ibu jari di joystick | Ponsel, jeda, dan peta terasa macet | Ketukan jari kedua diteruskan ke antarmuka, juga bila ibu jari bergeser |
| Tombol kembali Android menutup gim | Permainan hilang tanpa peringatan | Kembali mundur satu layar; dari judul ada pertanyaan dulu |
| Teks terang di atas kertas krem | Jurnal dan koreksi latihan tidak terbaca | Tema khusus kertas |
| Lembar dibangun ulang dengan efek memudar | Jurnal, warung, dan meja berkedip tiap disentuh | Hanya memudar saat pertama muncul; gulungan warung tetap di tempat |
| Tulisan HUD di depan langit cerah, tombol Lewati, nama penutur | Sulit dibaca (kontras 1,0 sampai 2,9) | Gradasi, bayangan, dan garis tepi lebih kuat |
| Warga tetap berjalan saat diajak bicara | Lawan bicara keluar dari gambar | Langkah ditunda sampai percakapan selesai |
| Pemain dan lawan bicara berdiri di titik yang sama | Badan saling menembus | Pemain mundur ke jarak bicara |
| Kamera di belakang penutur yang duduk, dan di punggung saat menelepon | Wajah tidak terlihat | Kamera dipindah ke sisi depan. Orang di antara kamera dan penutur disembunyikan sebentar |
| Kotak jawaban menutup wajah | Wajah lawan bicara tertutup | Bingkai diturunkan selama memilih |
| Ketuk ganda untuk mempercepat teks ikut memilih jawaban | Pilihan salah tanpa sengaja | Jawaban baru aktif seperempat detik sesudah muncul |
| Telepon keputusan hari ketiga bisa berulang terus | Pilihan "belum tahu" memicu telepon tanpa akhir | Naskah telepon tersendiri dengan dua jawaban |
| Sapaan yang salah di tengah kalimat ("Honor Bu lima ratus ribu") | Kalimat janggal | "Ibu" dan "Bapak" dipisah dari sapaan "Bu" dan "Pak" |
| Setelah pulang siang, tidur langsung tersedia pukul 10 | Hari terasa terpotong | Sisa siang dilewati dengan jelas sampai petang |
| Tokoh pembuka adegan yang melambai tidak punya sikap dasar | Tokoh membeku di pose lama | Sikap berdiri dipasang dulu |
| Dua gerak kamera berjalan bersamaan di kelas | Gambar melompat-lompat | Hanya satu gerak kamera pada satu waktu |
| Mode kidal memakai 58% layar untuk joystick | Kamera sulit diputar | Daerahnya kini sama dengan mode biasa |
| Pemeriksaan gambar 3D menilai layar yang sedang tertutup tirai | Menekan Lanjutkan terlalu cepat menurunkan grafis ke Sangat Rendah | Hanya layar judul yang dinilai |
| Tidak ada jeda saat mengajar | Tidak bisa berhenti atau membuka Pengaturan | Tombol jeda di bar atas, waktu kelas ikut berhenti |
| Kabar menutupi judul lembar dan adegan film | Teks bertumpuk | Lebar kabar mengikuti ruang kosong, dan ditunda selama adegan |

Kepala tokoh yang duduk juga dihitung 30 cm terlalu tinggi, sehingga gelembung murid dan arah pandang meleset. Sekarang
letaknya dibaca dari tulang kepala.

## Versi Windows 0.2.3
| Masalah di PC | Perbaikan |
|---|---|
| Tidak ada layar penuh | Dibuka dalam layar penuh. F11, Alt+Enter, atau Pengaturan menukarnya |
| Esc tidak berfungsi di judul, meja, warung, dan saat mengajar | Esc mundur satu layar, sama dengan tombol kembali Android |
| Tidak ada petunjuk cara turun dari motor | Petunjuk "Turun dari motor" tampil saat motor pelan |
| Spasi untuk melewati kalimat bisa langsung memilih jawaban pertama | Jawaban baru bisa dipilih sesudah 0,24 detik |
| Gim tetap berjalan saat pindah jendela, dan menutup jendela membuang kemajuan | Dijeda otomatis dan disimpan otomatis |
| Petunjuk menyebut "ketuk" | Di PC tertulis "klik" |
| Volume suara ditulis ulang setiap bingkai. Sekali dari 78 permainan bot, benang suara Godot membaca data yang sudah dibuang dan gim tertutup | Volume hanya ditulis bila berubah. Celahnya ada di mesin, jadi peluangnya mengecil, bukan hilang |
