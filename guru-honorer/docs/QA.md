# Hasil pengujian 0.1.0

Semua uji dijalankan di mesin Linux tanpa GPU. **Belum ada uji di ponsel fisik**, jadi FPS, panas, baterai,
dan rasa kendali sentuh belum diketahui.

## Yang diuji
| Uji | Cara | Hasil |
|---|---|---|
| Kompilasi | `tests/cek.gd` memuat 23 skrip | 0 gagal |
| Main penuh | `tests/qa.gd`: bot berjalan, berinteraksi, mengajar, dan tidur selama 3 hari sampai akhir cerita | Semua 9 mapel lulus |
| Akhir cerita | Tiga gaya bermain | Ketiga akhir tercapai |
| Paket ekspor | Bot yang sama dijalankan dari isi paket Android | 3 dari 3 lulus |
| NPC macet | Posisi 17 NPC dipantau selama bot bermain | 0 |
| Tabrakan dan jangkauan | `tools/cek_tabrakan.py`, `tools/cek_jangkau.py` | 140 ruas tanpa penghalang, 75 titik terjangkau |
| Simpanan rusak | `tests/simpan.gd`: terpotong, kosong, acak, bukan kamus, satu bit berubah, semua rusak | Pulih dari cadangan atau ditolak dengan aman |
| Kebocoran | `tests/bocor.gd`: 8 kali judul, main, judul | Jumlah objek stabil |
| Tampilan | Tangkapan layar menu, HUD, aktivitas, dan adegan di 16:9 dan 20:9, Vulkan dan OpenGL | Diperiksa manual |
| APK | `apksigner`, `zipalign`, `aapt` | Tanda tangan v2 dan v3 sah, Android 7.0 ke atas |

Bot kadang tersangkut sebentar di sudut lalu mencari jalan lain. Itu keterbatasan bot, bukan jalan buntu di peta.

## Beban adegan (`tests/ukur.gd`)
| Kualitas | Draw call | Segitiga | Memori tekstur |
|---|---|---|---|
| Rendah | 181–347 | 95–174 ribu | 42 MB |
| Sedang | 166–363 | 105–208 ribu | 48 MB |
| Tinggi | 180–393 | 130–226 ribu | 104 MB |
| Ultra | 199–422 | 244–348 ribu | 104 MB |

Angka ini beban kerja, bukan FPS. Memori tekstur diukur dengan format PC; di ponsel formatnya berbeda.

## Masalah yang diketahui
- Tepi kerudung guru sedikit patah di dekat lengan saat lengan turun.
- Rambut kuncir dan ikal masih terlihat seperti lembaran bila didekati.
- Mode OpenGL lebih kontras daripada Vulkan, dan garis lapangan hampir tidak terlihat.
- Tidak ada sulih suara.
- Pesan kebocoran huruf dari mesin muncul saat aplikasi ditutup. Tidak memengaruhi permainan.

## Daftar uji di ponsel
1. Pasang, buka, dan catat waktu muat pertama.
2. Mainkan hari pertama sampai tidur. Catat FPS, panas, dan bagian yang tersendat.
3. Kunci layar di tengah permainan, buka lagi, lalu muat simpanan.
4. Coba kualitas Rendah dan Tinggi, joystick kidal, dan tombol ukuran besar.
5. Periksa HUD di dekat lubang kamera.

Catatan galat tersimpan di `user://logs/` pada perangkat.
