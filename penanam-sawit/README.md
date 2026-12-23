# Aku Sang Penanam Sawit

Simulasi perkebunan 2D pixel art dari atas. Mulai dengan lima pohon warisan di Desa Sotek, berakhir di malam
penghargaan nasional. Dibuat dengan Godot 4.8 dan GDScript mengikuti PRD v1.0, berbahasa Indonesia dan Inggris, dan
sepenuhnya bisa dimainkan tanpa internet.

Desa, orang, perusahaan, harga, pajak, izin, dan syarat sertifikat di dalamnya fiksi. Mutasi sawit hanya mekanik permainan.

## Memainkan

| | |
|---|---|
| Peramban, HP maupun laptop | `https://bujursatoru-glitch.github.io/stone-mining/penanam-sawit/`, aktif setelah folder ini ada di branch `main`. Setelah kunjungan pertama tetap jalan tanpa internet. |
| Android, Windows, Linux | Ekspor sendiri dengan perintah di bawah. Berkas jadinya tidak disimpan di repo karena besar. |

| | Laptop | HP |
|---|---|---|
| Berjalan, berlari | WASD atau panah, Shift. Klik tanah juga bisa | Joystick kiri, dorong jauh untuk berlari |
| Mengerjakan sesuatu | E atau Spasi. Alat terpilih sendiri | Tombol emas |
| Pilih alat | 1 sampai 8 | Tombol alat |
| Tas, peta, misi, SAWITDEX | I, M, J, K | Tombol kanan atas |
| Menu | Esc | Tombol roda gigi |

Semua tombol keyboard, ukuran tombol sentuh, ukuran antarmuka, getar, suara, bahasa, dan batas 30/60 FPS ada di Pengaturan.

## Isi permainan

- **Kebun**: tanam, siram, pupuk, sabit, semprot, panen, dan peremajaan pada 118 titik di lima lahan. Pohon tumbuh lewat delapan tahap.
- **Mutasi**: delapan jenis di luar Normal, 1,5 sampai 250 kali harga, bertumpuk sampai tiga dengan cara dikalikan. Peluangnya terbuka di SAWITDEX.
- **Dunia**: desa, hutan lindung, sungai dan jembatan putus, kota kabupaten, pabrik, pelabuhan. Sepuluh tokoh dengan jadwal, dialog, hadiah, dan misi.
- **Usaha**: harga yang rinciannya bisa dibaca, kontrak, tujuh jabatan pekerja, delapan bangunan, lima kendaraan, pabrik mini, izin, pajak, dan sertifikat.
- **Cerita**: 11 misi utama sampai penghargaan nasional, tujuh misi sampingan, delapan pencapaian. Sesudah tamat permainan tetap berlanjut.

## Mengembangkan

Butuh Godot 4.8 beserta templat ekspornya. Uji peramban butuh Node dan Playwright.

```bash
godot --path game                  # buka dan mainkan
tools/uji.sh                       # semua uji tanpa layar, berjalan bersamaan, sekitar setengah menit
tools/uji.sh uji alur:awal         # hanya sebagian
tools/bangun_web.sh                # ekspor web ke folder ini
node tools/e2e.mjs keluaran/       # setelah ekspor web: Chromium dengan papan ketik, mouse, sentuhan, dan mode luring

godot --headless --path game --export-release Windows PenanamSawit.exe
godot --headless --path game --export-release Linux PenanamSawit.x86_64
GODOT_ANDROID_KEYSTORE_RELEASE_PATH=kunci.keystore GODOT_ANDROID_KEYSTORE_RELEASE_USER=nama \
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=... godot --headless --path game --export-release Android PenanamSawit.apk
```

GitHub Pages menyajikan `main` apa adanya, jadi `index.*`, `sw.js`, dan `manifest.json` di folder ini adalah hasil jadi.
Jangan disunting langsung: ubah `game/` atau `tools/web/`, jalankan `tools/bangun_web.sh`, lalu commit.

| Folder | Isi |
|---|---|
| `game/data` | Semua angka dan teks: bibit, mutasi, harga, misi, tokoh, peta. `en.json` berisi terjemahan dengan teks Indonesia sebagai kuncinya |
| `game/sim` | Aturan permainan, tanpa tampilan |
| `game/world`, `game/ui` | Dunia yang terlihat dan antarmuka |
| `game/core` | Simpanan, pengaturan, suara, pemuat data |
| `game/tests` | Uji satuan, bot yang menamatkan cerita, alur lewat antarmuka, ukuran jendela, bahasa, laju, ketahanan |
| `tools/art`, `tools/audio` | Pembuat gambar dan suara dengan Python. Hasilnya sudah ada di `game/art` dan `game/audio` |

Teks baru di kode ditulis `Db.t("teks Indonesia")` lalu ditambahkan ke `en.json`. Uji akan gagal kalau terjemahannya lupa.

### Simpanan

Tiga slot, tersimpan saat tidur, tiap 90 detik, dan saat permainan ditutup. Berkas ditulis ke berkas sementara, dibaca
ulang, baru menggantikan yang lama. Versi sebelumnya disimpan sebagai cadangan, dan berkas rusak tidak pernah ditimpa
diam-diam. Di peramban ada salinan di `localStorage` karena Godot menulis ke IndexedDB terlambat beberapa detik.

## Keputusan di luar PRD

- Satu hari 16 menit nyata, satu bulan 10 hari, petak 32 piksel.
- Nilai satu pohon dibatasi 5.000 kali, sama dengan contoh tertinggi di PRD. Kolektor membayar makin murah untuk mutasi yang sama supaya uang tidak meledak.
- Penghargaan diberikan panitia fiksi. Presiden atau tokoh nyata lain tidak ditampilkan.
- Tidak ada fitur online (P3) dan tidak ada pembelian.

## Yang sudah dan belum diuji

Sudah: aturan permainan, simpanan rusak dan migrasi, cerita sampai tamat oleh bot dengan tiga benih, alur utama lewat
antarmuka, semua jendela pada empat ukuran layar dan dua skala dalam dua bahasa, kebocoran memori, serta versi web di
Chromium dengan papan ketik, sentuhan, dan tanpa internet. Versi Linux dinyalakan sampai layar judul.

Belum:

- **HP Android sungguhan**, termasuk target RAM 3–4 GB dan 60 FPS. APK baru diperiksa tanda tangan dan susunannya. Kode permainan butuh sekitar 1 ms per gambar di komputer uji, tetapi beban kartu grafisnya belum terukur.
- **Windows**: berkasnya jadi, belum pernah dibuka di Windows.
- **Safari dan Firefox**.
- **Telinga manusia**: nada, panjang, dan kerasnya suara diukur dengan program, belum didengarkan.
- **Pemain sungguhan**: keseimbangan harga baru diuji oleh bot, yang tamat pada hari ke-60 sampai 67.

## Lisensi

Huruf Pixelify Sans dan Atkinson Hyperlegible memakai SIL Open Font License 1.1. Godot Engine berlisensi MIT. Teks lengkapnya di `lisensi.txt`.
