# LAST GREEN

RPG bertahan hidup 2D pixel art. Kamu Sena, pulang ke Blok C setelah kota diambil alih mesin penjaga. Cari ibumu, temukan
penyintas lain, dan jaga tunas terakhir. Offline, satu pemain, bahasa Indonesia dan Inggris.

Versi 2.0.0 "Hardcore Mutation" berisi **cerita lengkap** dari Bab 1 sampai epilog, tiga keluarga monster, dan lima bos.
Daftar bug yang ditemukan, sebabnya, dan uji pengulangannya ada di [docs/AUDIT_v2.md](docs/AUDIT_v2.md).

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
- **14 area**: distrik perumahan, metro terendam, taman, mal, rumah kaca, HELIX, dan inti, ditambah tujuh interior yang bisa dimasuki.
- **Cerita**: 6 misi utama berurutan (46 langkah), 9 misi sampingan, adegan pixel art, pilihan akhir, dan epilog.
- **17 musuh biasa dan elite** dari tiga keluarga (robot HELIX, mutan organik, hibrida) serta **5 bos** bertahap. Tiap musuh punya gambar, pola,
  tanda serangan, suara, dan kelemahan sendiri.
- **4 kesulitan**: Story, Survivor, Nightmare, dan Extinction. Yang berubah bukan hanya angka: kerja sama musuh, kelangkaan bahan, ukuran tas, pola bos.
- **Bertahan hidup**: lapar, haus, stamina, spora, kebisingan, cuaca (cerah, kabut, hujan, badai), senjata aus, 16 resep, 37 barang,
  pohon keahlian, perabot rumah aman, dan malam pertahanan.
- Simpan otomatis dan 3 slot manual. Simpanan versi 0.1.0 tetap bisa dilanjutkan.
- Grafis Rendah/Seimbang/Tinggi, dan grafis turun sendiri bila ponsel tersendat (bisa dimatikan).

## Struktur folder
```
assets/        gambar, potret, UI, audio (hasil tools/art dan tools/audio)
data/          barang, resep, robot (.tres); misi, dialog, dan daftar properti (.json)
localization/  ui.csv dan teks cerita, kolom id dan en
scenes/        boot, menu, dialog, pemain, musuh, bos, dunia (world/levels = tiap area)
scripts/
  autoload/    Events, Settings, DB, Game, SaveGame, Sound, Router
  player/      pemain dan tiap keadaannya     ai/      robot, indra, keadaan
  boss/        arena, 5 bos, pola serangan    systems/ tas, rakit, misi, efek, serangan, pengatur ancaman
  world/       area, kamera, jalur, properti  ui/      semua layar
shaders/       garis tepi, kilat robot, goyangan daun
tests/         uji otomatis dan bot pemain lewat sentuhan
tools/         pembuat aset, data, area, dan naskah
export/        skrip ekspor dan kunci uji
```

### Menambah isi
- **Barang/resep/robot**: tambahkan `.tres` di `data/`, nama dan deskripsinya di `localization/`.
- **Cerita dan misi**: sunting `tools/cerita/*.naskah`, lalu `python3 tools/cerita/build_cerita.py`.
- **Area**: sunting `scenes/world/levels/*.tscn` di editor, atau ubah `tools/godot/build_levels.gd` / `build_levels_v2.gd` dan bangun ulang. Membangun ulang
  menimpa suntingan di editor, jadi pilih salah satu cara untuk tiap area.
- **Gambar dan suara** (Python 3, numpy, Pillow, gcc, ffmpeg): `python3 tools/art/build_all.py`, `python3 tools/audio/build_audio.py`,
  lalu `godot --headless --path . -s tools/godot/run.gd -- build_assets` (juga `build_data`, `build_enemies`, `build_levels`).

## Uji
```bash
godot --headless --fixed-fps 60 --path . -s tests/run.gd               # semua
godot --headless --fixed-fps 60 --path . -s tests/run.gd -- aturan     # satu berkas
UJI=test_penuh SULIT=2 BENIH=6 godot --headless --fixed-fps 60 --path . -s tests/run.gd -- tamat   # bot menamatkan seluruh cerita
MENIT=30 godot --headless --fixed-fps 60 --path . -s tests/run.gd -- tahan   # ketahanan 30 menit waktu permainan
GRAFIK=0 godot --headless --fixed-fps 60 --path . -s tests/run.gd -- kinerja # biaya tiap area
```
`data` data dan terjemahan · `aturan` tas, rakit, misi, simpanan · `area` jangkauan, pintu, dan penghalang · `robot` perilaku robot ·
`musuh` pola tiap musuh · `bos` lima bos · `regresi` bug yang pernah ada · `layar` alur judul sampai muat simpanan ·
`tamat` cerita penuh · `tahan` memori dan stabilitas · `kinerja` waktu muat, waktu bingkai, panggilan gambar.

Galat skrip di tengah uji dihitung sebagai gagal.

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
- **Belum pernah dijalankan di Android.** Tidak ada ponsel untuk menguji, dan emulator tidak bisa menyala di mesin pengembangan ini (tanpa KVM).
  Pemasangan, laju gambar, panas, dan baterai di ponsel belum terukur.
- Keseimbangan pertarungan baru diuji oleh bot, belum oleh pemain. Bot sering kalah berkali-kali dari bos di Extinction.
- Musik dan efek suara dibuat dengan program dan belum pernah didengarkan manusia.
- Satu crash di utas audio mesin pernah terlihat sekali dan sebabnya belum terbukti (C-01 di dokumen audit).
- Belum ada AAB, kunci rilis, dan ikon khusus toko untuk Play Store.

## Lisensi pihak ketiga
Huruf Jersey 15 dan Jersey 10 (SIL OFL 1.1, lihat `lisensi/`). Godot Engine (MIT).
