# Hasil pengujian 0.2.0

Uji dijalankan di Linux tanpa GPU dan di emulator Android. **Belum ada uji di HP fisik**, jadi FPS, panas, baterai, dan rasa
kendali sentuh belum diketahui. HP dengan RAM 2 GB **tidak dijamin lancar**; preset Sangat Rendah dibuat untuk memberi
peluang terbaik di kelas itu.

## Yang diuji
| Uji | Cara | Hasil |
|---|---|---|
| Kompilasi | `tests/cek.gd` memuat 39 skrip | 0 gagal |
| Semua layar | `tests/menu.gd`: 1280×720, 1024×768, 1920×1080, 2340×1080, teks 100% dan 125%, sentuh dan tetikus | 378–419 unsur per ukuran, tidak ada yang keluar layar |
| Semua tombol | `tests/menu.gd` menekan 60 tombol | 0 gagal |
| Setelan grafis | `tests/setelan.gd`: tiap setelan diperiksa pengaruhnya pada keadaan mesin, di OpenGL dan Vulkan | 0 gagal. V-Sync tidak bisa diuji di layar tiruan |
| Setelan tersimpan | Tahap 2 uji yang sama: aplikasi ditutup lalu dibuka lagi | Nilai Kustom terbaca kembali |
| Main penuh | `tests/qa.gd`: bot berjalan, mengajar, dan tidur selama 3 hari sampai akhir cerita | Tiga akhir tercapai, 0 macet, 0 gagal |
| Kaki menapak | `tests/gerak.gd` pada 4 tokoh | Kaki tumpuan bergeser paling jauh 0,8 cm per langkah. Telapak melayang paling jauh 0,9 cm saat duduk dan bangun |
| Kebocoran | `tests/bocor.gd`: 8 kali judul, main, judul | Memori 160–162 MB, jumlah objek stabil |
| Simpanan rusak | `tests/simpan.gd` | Pulih dari cadangan atau ditolak dengan aman (diuji di 0.1.1, kode simpanan tidak berubah) |
| APK | `apksigner`, `zipalign`, `aapt` | Tanda tangan v2 dan v3 sah, Android 7.0 ke atas, ARM 32 dan 64 bit |

@@EMU@@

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
- Tepi objek lebih bergerigi di HP Mali dan PowerVR karena MSAA dimatikan.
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
