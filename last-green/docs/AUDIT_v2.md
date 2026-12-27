# Audit v2.0

Cadangan sebelum perubahan besar: commit `3702085` (tag lokal `cadangan-v0.1.0`).
Tiap bug punya uji yang memutar ulang langkahnya. Uji itu dijalankan dulu pada kode v0.1.0 (harus gagal), lalu pada kode baru (harus lolos).

Menjalankan ulang: `godot --headless --fixed-fps 60 --path . -s tests/run.gd -- regresi`

## Bug yang ditemukan dan diperbaiki

| No | Gejala | Langkah reproduksi | Berkas | Sebab | Perbaikan | v0.1.0 | v2 |
|---|---|---|---|---|---|---|---|
| A-01 | Bala bantuan bos dan robot yang dipanggil alarm langsung berhenti mengejar | Panggil robot di balik bangunan, tunggu 2,5 detik | `ai/robot_senses.gd`, `ai/states/chase.gd`, `systems/robot_manager.gd` | Waktu sejak terakhir melihat pemain mulai dari 99 detik, jadi robot langsung menganggap kehilangan jejak | Pemanggil mengisi tempat dan waktu terakhir pemain terlihat | gagal | lolos |
| A-02 | Robot tahu letak pemain tanpa melihatnya | Lumpuhkan robot, pindah ke balik bangunan, tunggu ia pulih | `ai/states/disabled.gd` | Setelah pulih, posisi asli pemain disalin ke ingatan robot | Robot memakai tempat terakhir yang ia lihat | gagal | lolos |
| A-03 | Robot berjalan di tempat mendorong tembok | Halangi jalan robot yang sedang menyelidiki | `ai/robot.gd` | Tidak ada pemeriksaan tersangkut | Cek perpindahan tiap 0,7 detik: cari jalan lain, menyerah setelah 4 kali | gagal | lolos |
| A-04 | Robot muncul tepat di dekat pemain saat cerita maju | Berdiri 60 piksel dari titik muncul lalu majukan misi | `systems/robot_manager.gd` | Titik muncul tidak memeriksa jarak pemain | Setelah masuk area, musuh hanya muncul di luar layar (400 piksel atau lebih) | gagal | lolos |
| A-05 | Misi mengulang dari awal pada simpanan versi lain | Muat simpanan yang langkah misinya sudah dihapus | `systems/quest_log.gd` | Langkah tak dikenal dianggap langkah ke-0 | Nomor langkah ikut disimpan sebagai cadangan | gagal | lolos |
| A-06 | Permainan tetap gerak lambat | Keluar area saat bos sedang roboh | `autoload/router.gd` | `time_scale` tidak dikembalikan | Dikembalikan setiap pindah area | gagal | lolos |
| A-07 | Penunjuk tujuan misi salah arah di luar distrik | Buka misi yang tujuannya dua area jauhnya | `world/game_world.gd` | Pintu tujuan dikunci ke "distrik" | `WorldMap` mencari jalan antar area | dibaca di kode | lolos, `test_a07_penunjuk_antar_area` (semua pasangan area) |
| A-08 | Musik tempur tidak naik di area bermusik lain | Bertarung di laundry | `autoload/sound.gd` | Nama musik ditulis langsung di kode | Tiap area menyebut lapisan tempurnya sendiri | dibaca di kode | lolos, `test_a08_musik_area` (keberadaan berkas; bunyinya belum didengar manusia) |
| A-09 | Resep terkunci bisa dirakit lewat kode, dan pemain tidak diberi tahu sebabnya | Rakit resep yang belum dipelajari | `systems/crafting.gd` | Syarat buka tidak diperiksa saat merakit | `Crafting.reason()` memeriksa dan menyebut sebabnya | dibaca di kode | lolos (`test_aturan`) |

## Bug yang muncul saat mengerjakan v2 dan ditutup sebelum rilis

| No | Gejala | Sebab | Perbaikan |
|---|---|---|---|
| B-01 | Skrip robot gagal dimuat | Nama variabel `hidden` bentrok dengan sinyal bawaan mesin | Diganti `veiled` |
| B-02 | Error saat jerat, sarang, atau relai sudah hancur | Daftar berisi benda yang sudah dihapus | Benda yang sudah hilang dilewati sebelum dipakai |
| B-03 | Wire Weaver tidak berbahaya bagi pemain yang diam | Jerat selalu dipasang jauh dari kaki | Jerat pertama di arah langkah, tepat di kaki bila pemain diam |
