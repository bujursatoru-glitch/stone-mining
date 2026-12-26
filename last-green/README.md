# LAST GREEN

RPG bertahan hidup 2D pixel art. Kamu Sena, pulang ke Blok C setelah kota diambil alih mesin penjaga. Cari ibumu, temukan
penyintas lain, dan jaga tunas terakhir. Offline, satu pemain, bahasa Indonesia dan Inggris.

Versi 0.1.0 adalah **vertical slice** dari PRD (bagian 18.1 dan 21): Bab 1 "Kota Sunyi", dimainkan dari awal sampai tamat.

- Mesin: **Godot 4.7.2-stable**, GDScript, renderer Compatibility (OpenGL ES 3.0)
- Target: Android 7.0 (API 24) ke atas, arm64-v8a dan armeabi-v7a, lanskap
- Izin aplikasi: hanya getar

## Menjalankan
1. Pasang [Godot 4.7.2](https://godotengine.org/download), versi biasa (bukan .NET).
2. Buka `project.godot` di folder ini dan tunggu impor pertama selesai.
3. Tekan F5.

Lewat terminal: `godot --headless --path . --import` lalu `godot --path .`

| Aksi | Sentuh | Papan ketik | Gamepad |
|---|---|---|---|
| Gerak | joystick kiri | WASD / panah | stik kiri |
| Jalan pelan | geser joystick sedikit | Shift | stik sedikit |
| Serang / serangan kuat | tombol merah / kuning | J / K | X / Y |
| Menghindar | tombol biru | Spasi | B |
| Interaksi | tombol tangan | E | A |
| Alat (EMP, umpan) | tombol kiri atas gugus kanan | Q | RB |
| Slot cepat | tiga tombol bawah | 1 2 3 | D-pad |
| Tas, peta, jeda | tombol kanan atas | Tab, M, Esc | Back, D-pad bawah, Start |

Letak dan ukuran tombol sentuh serta tombol papan ketik bisa diubah di Sistem > Kontrol dan Kenyamanan.

## Isi versi ini
- Satu distrik (perumahan Blok C) dengan 6 interior: rusun, minimarket, apotek, bengkel, rumah, dan safehouse laundry.
- Misi utama 15 langkah, 3 misi sampingan, dialog bergaya visual novel dengan potret, ekspresi, pilihan, dan akibat.
- 27 barang, 9 resep, meja rakit, slot cepat; lapar, haus, energi, dan istirahat.
- 3 jenis robot (crawler, drone, sentinel) dengan patroli, curiga, kejar, serang, kehilangan jejak, dan kembali.
- Bos B-07 dengan dua fase dan tanda serangan yang terbaca.
- Simpan otomatis dan 3 slot manual, 3 tingkat kesulitan, preset grafis Rendah/Seimbang/Tinggi.

## Struktur folder
```
assets/        gambar, potret, UI, audio (hasil tools/art dan tools/audio)
data/          barang, resep, robot (.tres); misi, dialog, dan daftar properti (.json)
localization/  ui.csv dan teks cerita, kolom id dan en
scenes/        boot, menu, dialog, pemain, musuh, bos, dunia (world/levels = tiap area)
scripts/
  autoload/    Events, Settings, DB, Game, SaveGame, Sound, Router
  player/      pemain dan tiap keadaannya     ai/      robot, indra, keadaan
  boss/        arena, B-07, pola serangan     systems/ tas, rakit, misi, efek, serangan
  world/       area, kamera, jalur, properti  ui/      semua layar
shaders/       garis tepi, kilat robot, goyangan daun
tests/         uji otomatis dan bot pemain lewat sentuhan
tools/         pembuat aset, data, area, dan naskah
export/        skrip ekspor dan kunci uji
```

### Menambah isi
- **Barang/resep/robot**: tambahkan `.tres` di `data/`, nama dan deskripsinya di `localization/`.
- **Cerita dan misi**: sunting `tools/cerita/bab1.naskah`, lalu `python3 tools/cerita/build_cerita.py`.
- **Area**: sunting `scenes/world/levels/*.tscn` di editor, atau ubah `tools/godot/build_levels.gd` dan bangun ulang. Membangun ulang
  menimpa suntingan di editor, jadi pilih salah satu cara untuk tiap area.
- **Gambar dan suara** (Python 3, numpy, Pillow, gcc, ffmpeg): `python3 tools/art/build_all.py`, `python3 tools/audio/build_audio.py`,
  lalu `godot --headless --path . -s tools/godot/run.gd -- build_assets` (juga `build_data`, `build_levels`).

## Uji
```bash
godot --headless --fixed-fps 60 --path . -s tests/run.gd               # semua
godot --headless --fixed-fps 60 --path . -s tests/run.gd -- aturan     # satu berkas
UJI=bab1 godot --headless --fixed-fps 60 --path . -s tests/run.gd -- tamat   # bot menamatkan Bab 1 lewat sentuhan
MENIT=30 godot --headless --fixed-fps 60 --path . -s tests/run.gd -- tahan   # uji ketahanan 30 menit waktu permainan
```
`data` data dan terjemahan · `aturan` tas, rakit, misi, simpanan · `area` jangkauan dan pintu · `robot` perilaku robot ·
`layar` alur judul sampai muat simpanan · `tamat` misi utama dan sampingan · `tahan` memori dan stabilitas.

## Ekspor APK
Sekali saja:
1. Godot: *Editor > Manage Export Templates > Download and Install* (4.7.2).
2. Pasang Java 17 atau lebih baru dan Android SDK (`platform-tools`, `build-tools;35.0.1`, `platforms;android-35`).
3. Godot: *Editor Settings > Export > Android*, isi `Java SDK Path` dan `Android SDK Path`.

Lalu:
```bash
export/ekspor.sh                                   # hasil: export/out/LAST-GREEN.apk
adb install -r export/out/LAST-GREEN.apk
```
Tanpa pengaturan tambahan, APK ditandatangani `export/uji.keystore` (alias `uji`, sandi `android`). **Kunci itu untuk uji saja dan terbuka di
repo ini.** Untuk rilis, buat kunci sendiri, simpan di luar repo, dan isi `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER`, dan `_PASSWORD`
sebelum menjalankan skrip. Nama paket `com.lastgreen.game` di `export_presets.cfg` masih sementara: tentukan sebelum rilis, karena
nama paket tidak bisa diganti setelah terbit di Play Store. Play Store juga meminta AAB, bukan APK.

## Batasan yang diketahui
- Belum diuji di ponsel fisik maupun emulator Android. Paket hasil ekspor lulus uji di Linux, tetapi laju gambar, panas, dan baterai di ponsel belum terukur.
- Keseimbangan pertarungan dan panjang bermain baru diuji oleh bot, belum oleh pemain.
- Belum ada (tahap berikutnya di PRD): pohon keahlian, cuaca, peti penyimpanan, teman seperjalanan, distrik lain, bab lanjutan.

## Lisensi pihak ketiga
Huruf Jersey 15 dan Jersey 10 (SIL OFL 1.1, lihat `lisensi/`). Godot Engine (MIT).
