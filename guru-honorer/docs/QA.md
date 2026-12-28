# Hasil pengujian 0.2.3

Uji dijalankan di Linux tanpa GPU, di emulator Android, dan di Wine. **Belum ada uji di HP atau PC Windows fisik**, jadi FPS, panas, baterai, dan rasa
kendali sentuh belum diketahui. HP dengan RAM 2 GB **tidak dijamin lancar**; preset Sangat Rendah dibuat untuk memberi
peluang terbaik di kelas itu.

## Yang diuji
| Uji | Cara | Hasil |
|---|---|---|
| Kompilasi | `tests/cek.gd` memuat 40 skrip | 0 gagal |
| Semua layar | `tests/menu.gd`: 1280×720, 1024×768, 1920×1080, 2340×1080, teks 100% dan 125%, sentuh dan tetikus | 378–419 unsur per ukuran, tidak ada yang keluar layar |
| Semua tombol | `tests/menu.gd` menekan 60 tombol | 0 gagal |
| Setelan grafis | `tests/setelan.gd`: tiap setelan diperiksa pengaruhnya pada keadaan mesin, di OpenGL dan Vulkan | 0 gagal. V-Sync tidak bisa diuji di layar tiruan |
| Setelan tersimpan | Tahap 2 uji yang sama: aplikasi ditutup lalu dibuka lagi | Nilai Kustom terbaca kembali |
| Layar tidak pernah hitam saat setelan dinaikkan | `tests/kedip.gd`: membaca kecerahan setiap bingkai selama dan sesudah Terapkan, di OpenGL dan Vulkan | 0 layar hitam. Di 0.2.0 ada 2 dalam 20 detik |
| Main lewat sentuhan | `tests/pemain.gd`: hanya ketukan jari pada tombol yang tampak. Gaya main baik, lengkap, acak, malas, dan nakal (sentuhan sembarangan, muat simpanan di tengah aksi, tombol kembali) | 24 permainan, 9 mapel, 3 akhir cerita, sampai hari ke-9: tidak ada yang macet, 0 temuan |
| Tulisan terbaca | Bot yang sama membaca gambar layar: kontras, terpotong, bertumpuk, keluar layar, tombol terlalu kecil. 1600×720, 1280×720, 1280×960, teks 100% sampai 130% | Permainan penuh terakhir di 1600×720 (247 layar): 0 temuan. Ambang kontras 3,0 |
| Pemain tidak sabar | `tests/cepat.gd`: menu dibuka secepat mungkin sesudah judul muncul | Grafis tidak lagi turun ke mode aman dengan sendirinya |
| Main penuh | `tests/qa.gd`: bot berjalan, mengajar, dan tidur selama 3 hari sampai akhir cerita | Tiga akhir tercapai, 0 macet, 0 gagal |
| Kaki menapak | `tests/gerak.gd` pada 4 tokoh | Kaki tumpuan bergeser paling jauh 0,8 cm per langkah. Telapak melayang paling jauh 0,9 cm saat duduk dan bangun |
| Kebocoran | `tests/bocor.gd`: 8 kali judul, main, judul | Memori 160–162 MB, jumlah objek stabil |
| Simpanan rusak | `tests/simpan.gd` | Pulih dari cadangan atau ditolak dengan aman (diuji di 0.1.1, kode simpanan tidak berubah) |
| APK | `apksigner`, `zipalign`, `aapt` | Tanda tangan v2 dan v3 sah, Android 7.0 ke atas, ARM 32 dan 64 bit |

## Di Android (emulator Android 9, 1280×576, OpenGL ES 3.1)
Emulator ini menggambar dengan CPU, sekitar 1–3 FPS. Jadi yang dinilai hanya apakah semuanya bekerja, **bukan** kecepatannya.
Emulator memakai paket x86 dari kode dan aset yang sama. APK rilis berisi pustaka ARM dan belum pernah dijalankan di HP.

| Uji | Hasil |
|---|---|
| Dipasang sebagai pembaruan di atas 0.1.1 | Berhasil, simpanan lama tetap bisa dilanjutkan |
| Joystick, kamera, jeda, Pengaturan | Bekerja |
| Mengubah preset, lalu Terapkan | Berlaku. Sangat Rendah ke Rendah dan kembali lagi |
| Aplikasi ditutup paksa lalu dibuka | Preset yang dipilih tetap dipakai |
| Galat shader atau skrip | Tidak ada di log |
| 0.2.2: tombol kembali di judul dan di permainan, Lanjutkan, tombol aksi | Bekerja. Gim tidak tertutup, tidak ada galat di log |
| Waktu muat | 213 detik menjadi 127 detik di emulator (sebagian mungkin karena cache shader). Di PC 5,4 menjadi 4,2 detik |

Tiga masalah hanya terlihat di Android dan sudah diperbaiki:
- RAM tidak terbaca (Godot mengembalikan -1), sehingga saran preset mengabaikannya. Sekarang dibaca dari `/proc/meminfo`.
- Sesudah Terapkan, layar membeku lebih dari satu menit karena semua shader disusun ulang dalam satu bingkai, tanpa
  penjelasan apa pun. Sekarang dikerjakan bertahap di balik layar "Menerapkan setelan" dengan garis kemajuan.
- Tombol yang membuang dirinya sendiri saat disentuh memicu galat kecil di mesin. Sekarang dijalankan sesudah sentuhan selesai.

**Untuk mengukur di HP:** Pengaturan, Grafis dan Performa, nyalakan "Tampilkan FPS". Angka FPS, bingkai terlama, dan nama
preset muncul di kiri bawah.

## Di Windows (Wine 9.0, tanpa GPU)
Wine menjalankan exe rilis yang sama dengan yang dibagikan, tetapi bukan Windows sungguhan. Suara dan kecepatan tidak dinilai.
Wine di mesin uji ditambal karena salah menangani `VirtualProtect` dengan argumen kosong; di Windows panggilan itu hanya ditolak.

| Uji | Hasil |
|---|---|
| Buka, permainan baru, lewati film, berjalan, melihat, ponsel, jeda, Lanjutkan | Bekerja dengan papan tik dan tetikus |
| Layar penuh saat dibuka, F11 dan Alt+Enter, pilihan diingat | Bekerja di 1366×768 dan 1920×1080 |
| Pindah jendela, lalu Alt+F4 | Gim dijeda; simpanan otomatis ditulis |
| Tanpa Vulkan dan Direct3D 12 | Pindah sendiri ke OpenGL dan tampil |
| Main penuh dengan papan tik dan tetikus (`tests/pemain.gd pc=1`, versi Linux) | 3 akhir cerita, 0 temuan |
| Semua menu, 1920×1080 dan 1366×768 (`tests/menu.gd`) | 415 unsur, 69 tombol, 0 gagal |

## Beban adegan (`tests/ukur.gd`, OpenGL ES 3.0, lima lokasi)
| Preset | Draw call | Segitiga | Tekstur di GPU | Skala gambar |
|---|---|---|---|---|
| Sangat Rendah | 176–305 | 44–81 ribu | 19 MB | 60% |
| Rendah | 199–452 | 67–141 ribu | 19 MB | 75% |
| Sedang | 270–621 | 100–196 ribu | 24 MB | 85% |
| Tinggi | 316–758 | 116–274 ribu | 45 MB | 100% |
| Ultra | 495–1168 | 237–423 ribu | 51 MB | 100% |

Sangat Rendah memakai 43–60% lebih sedikit draw call, 52–70% lebih sedikit segitiga, dan 58% lebih sedikit memori tekstur
daripada Tinggi, lalu menggambar 36% dari jumlah pikselnya. Angka tersebut beban kerja, bukan FPS.

Sebelum optimasi tahap akhir, Sangat Rendah memakai 352–471 draw call dan Tinggi 520–1148 di lokasi yang sama.

Beban CPU tanpa penggambaran sekitar 1,1–1,7 ms per bingkai di komputer uji dan hampir sama di semua preset. Artinya preset
rendah terutama meringankan GPU dan memori, bukan logika permainan.

## Masalah yang diketahui
- Rambut kuncir dan ikal masih terlihat seperti lembaran bila didekati.
- Tepi objek lebih bergerigi di HP Mali karena MSAA dimatikan, dan di HP lain pada preset di bawah Tinggi.
- Tidak ada sulih suara.
- Pesan `resources still in use` dari mesin muncul saat aplikasi ditutup. Tidak memengaruhi permainan.

## Daftar uji di HP
1. Pasang, buka, dan catat waktu muat pertama.
2. Buka Pengaturan, tab grafis, lalu tekan Deteksi Otomatis. Catat preset yang disarankan.
3. Mainkan hari pertama sampai tidur. Catat FPS (bisa ditampilkan dari Pengaturan), panas, dan bagian yang tersendat.
4. Bandingkan Sangat Rendah dan Sedang di jalan desa dan di tepi sungai.
5. Kunci layar di tengah permainan, buka lagi, lalu muat simpanan.
6. Periksa HUD di dekat lubang kamera, joystick kidal, dan tombol ukuran besar.

Catatan galat tersimpan di `user://logs/` pada perangkat.
