# LAST GREEN

RPG horor bertahan hidup 2D pixel art. Kamu Sam, pulang ke Blok C setelah kota diambil alih mesin dan mutasi. Di dalam tubuhmu ada
ABYSS: ia membuatmu cukup kuat untuk bertahan, dan pelan-pelan mengambil alih. Offline, satu pemain, bahasa Indonesia dan Inggris.

Versi 3.0.0 "Sam: Abyss" berisi **cerita lima bab dengan tiga akhir**, wujud ABYSS, 20 jenis musuh, dan tujuh bos.
Yang berubah, hasil uji, dan yang belum terbukti ada di [docs/AUDIT_v3.md](docs/AUDIT_v3.md); audit sebelumnya di [docs/AUDIT_v2.md](docs/AUDIT_v2.md).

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
| Berubah menjadi ABYSS / cambuk sebagian | ketuk / tahan tombol mata merah | R | LB |
| Slot cepat | tiga tombol bawah | 1 2 3 | D-pad |
| Tas, peta, jeda | tombol kanan atas | Tab, M, Esc | Back, D-pad bawah, Start |

Letak dan ukuran tombol sentuh serta tombol papan ketik bisa diubah di Sistem > Kontrol dan Kenyamanan.

Dalam wujud ABYSS, tombol yang sama berubah arti: serang = Tendril Blade, kuat = Hook Lash, menghindar = Rift Step, alat = Abyss Guard.

## Isi versi ini
- **Wujud ABYSS**: berubah kapan saja selama ada tenaga. Tendril Blade, Hook Lash, Abyss Guard, Rift Step, Predator Sense, dan Overdrive.
- **Instability** naik selama berubah: Resonance, Hunger, Override (tantangan kendali singkat), lalu Blackout. Tiap tahap punya tanda layar, suara, dan peringatan.
  Turun dengan istirahat, obat penenang yang langka, atau pilihan cerita.
- **Cerita lima bab**: Kota yang Tidak Menjawab, Suara dari Dinding, Rumah yang Hilang, Nama di Dalam Mesin, Jangan Biarkan Aku Berubah.
  Rumah aman benar-benar hilang di Bab 3: orang, perabot, dan sebagian misinya ikut hilang, dan kamp di taman menggantikannya. Ada tiga akhir.
- **16 area**: distrik, metro terendam, taman, mal, rumah kaca, RS Karantina, menara HELIX, inti, dasar reaktor, dan tujuh interior.
- **20 jenis musuh** dari tiga keluarga dan **7 bos** bertahap. AI-nya berpatroli, menyelidik, menguntit, mengejar, mengepung, menyerang, mundur,
  memanggil bantuan, dan mencari jejak terakhir; mereka bereaksi pada suara, cahaya, pintu, jejak, dan satu sama lain.
- **4 kesulitan**: Cerita, Sulit, Mimpi Buruk, Abyss (terbuka setelah tamat). Yang berubah bukan hanya angka.
- **Bertahan hidup**: lapar, haus, stamina, spora, kebisingan, cuaca, senjata aus, rakitan, keahlian, dan malam pertahanan.
- Simpan otomatis dan 3 slot manual. Simpanan versi 0.1.0 dan 2.0.0 tetap bisa dilanjutkan.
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
  boss/        arena, 7 bos, pola serangan    systems/ tas, rakit, misi, efek, serangan, pengatur ancaman
  world/       area, kamera, jalur, properti  ui/      semua layar
shaders/       garis tepi, kilat robot, goyangan daun, warna dunia, Mirror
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
`musuh` pola tiap musuh · `bos` tujuh bos · `abyss` wujud ABYSS dan Instability · `regresi` bug yang pernah ada · `layar` alur judul sampai muat simpanan ·
`tamat` cerita penuh · `tahan` memori dan stabilitas · `kinerja` waktu muat, waktu bingkai, panggilan gambar.

Galat skrip di tengah uji dihitung sebagai gagal.

**Ruang uji yang bisa dimainkan**: buka `tests/ruang_uji.tscn` di editor lalu tekan F6. Panelnya memanggil musuh apa pun, memulai tiap bos, mengatur
tenaga dan Instability, serta membuka adegan cerita penting. Simpanan pemain tidak tersentuh, dan ruang ini tidak ikut masuk APK.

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
- Keseimbangan pertarungan baru diuji oleh bot, belum oleh pemain. Bot kalah 0 kali di Cerita dan 7 sampai 9 kali di dua tingkat tersulit sebelum tamat.
- Musik dan efek suara dibuat dengan program dan belum pernah didengarkan manusia.
- Satu crash di utas audio mesin pernah terlihat sekali dan sebabnya belum terbukti (C-01 di dokumen audit).
- PRD v3 menyebut area pabrik dan siklus siang-malam yang berjalan sendiri. Area pabrik belum ada, dan siang-malam di sini mengikuti cerita.
- Belum ada AAB, kunci rilis, dan ikon khusus toko untuk Play Store.

## Lisensi pihak ketiga
Huruf Jersey 15 dan Jersey 10 (SIL OFL 1.1, lihat `lisensi/`). Godot Engine (MIT).
