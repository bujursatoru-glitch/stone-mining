# Aku Seorang Guru Honorer

Drama naratif dan simulasi kehidupan 3D tentang guru honorer SMP di Desa Sotek, Penajam Paser Utara.
Pengembang proyek: **Muhammad Samsuri Al Aziz**.

> Mereka mendidik generasi masa depan. Tetapi siapa yang memperjuangkan masa depan mereka?

Status: **vertical slice 0.2.3** (tiga hari sekolah, tiga akhir cerita). Karya fiksi. SMP7, tokoh,
dan percakapannya rekaan. Besaran honor hanya skenario cerita, bukan standar nasional.

| | |
|---|---|
| Mesin | Godot 4.6.3 (OpenGL ES 3 di Android dan iOS, Vulkan di PC) |
| Aset | Dibuat lewat skrip Blender (`bpy`) di `blender/`, audio disintesis di `tools/buat_audio.py` |
| Platform | Android (APK) dan Windows 64-bit (exe). iOS: perlu Mac dan Xcode |

## Menjalankan
```bash
godot --path guru-honorer                 # main di PC
godot --headless --path guru-honorer --export-release Android build/guru-honorer.apk
godot --headless --path guru-honorer --export-release Windows build/windows/AkuSeorangGuruHonorer.exe
```
Ekspor rilis membaca kunci dari `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER`, dan `_PASSWORD`.
Kunci tidak disimpan di repositori.

## Kendali
| | PC | Ponsel |
|---|---|---|
| Berjalan | WASD | Joystick kiri |
| Melihat | Tetikus | Geser sisi kanan |
| Interaksi, naik motor | E | Tombol tangan |
| Lari / lompat | Shift / Spasi | Tombol di kanan |
| Ponsel dalam game | Tab | Ikon ponsel |
| Peta / tas | M / I | Sentuh peta kecil / ikon tas |
| Jeda, kembali | Esc | Ikon jeda atau tombol kembali |
| Layar penuh | F11 atau Alt+Enter | |

Tombol PC bisa diubah di Pengaturan. Ukuran tombol ponsel dan tata letak kidal juga bisa diatur.

## Dokumen
- [Audit dan perubahan 0.2.0 sampai 0.2.3](docs/AUDIT.md)
- [Laporan audit awal dan cakupan PRD](docs/LAPORAN.md)
- [Arsitektur dan pipeline aset](docs/ARSITEKTUR.md)
- [Roadmap dan risiko](docs/ROADMAP_RISIKO.md)
- [Panduan seni](docs/ART_BIBLE.md)
- [Hasil pengujian dan masalah yang diketahui](docs/QA.md)
- [Sumber riset dan lisensi](docs/SUMBER_DAN_LISENSI.md)
