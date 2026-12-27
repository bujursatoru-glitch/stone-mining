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
| A-10 | Cerita buntu setelah aplikasi ditutup di tengah dialog | Tutup aplikasi saat dialog penting tampil, lalu muat simpanan otomatis | `autoload/game.gd`, `ui/dialogue_box.gd`, `world/game_world.gd` | Penanda "sudah bertemu" tersimpan sebelum isi dialognya selesai | Baris dialog yang sedang tampil ikut disimpan dan dilanjutkan saat dimuat | dibaca di kode | lolos, `test_a10` |
| A-11 | Perkenalan bos terulang setiap kali mencoba lagi | Kalah dari bos, tekan Coba lagi | `boss/boss_arena.gd` | Simpanan dibuat sebelum penanda bertemu dinyalakan | Penanda dinyalakan dulu | dibaca di kode | lolos, `test_a11` |
| A-13 | (dugaan) Simpanan v0.1.0 yang sudah tamat Bab 1 tidak lanjut ke Bab 2 | Muat simpanan lama | `systems/quest_log.gd` | Bukan bug | Tidak perlu | - | lolos, `test_a13` |
| A-14 | Pemain keluar dari arena bos lewat celah lalu terkunci di luar | Di metro, dorong badan ke tepi atas dinding akar timur | `tools/godot/build_levels_v2.gd` (`metro.tscn`) | Tapak akar 16 px dipasang berjarak 32 px | Dinding dirapatkan; semua penghalang dan gerbang arena diperiksa dengan mengalirkan badan pemain per 2 px | area belum ada | lolos, `area.test_penghalang_rapat`, `test_arena_rapat` |
| A-15 | Misi wajib buntu bila tas penuh atau bahan habis | Extinction, tas penuh, butuh suar di rumah kaca | `systems/inventory.gd`, `autoload/game.gd`, `interactables/loot_container.gd` | Barang wajib diperlakukan sama dengan rongsokan; kain dan kayu tidak punya sumber terbarukan | Barang wajib selalu muat; saat beristirahat, Mira melengkapi bahan misi wajib yang kurang | area belum ada | lolos, `aturan.test_barang_wajib_tidak_buntu` |
| A-16 | Bos atau dialog zona mulai dari jauh; gerbang tertutup dengan pemain di luar | Pindah area dari koordinat yang di area baru berada di dalam arena | `boss/boss_arena.gd`, `interactables/area_trigger.gd` | Satu langkah fisika setelah pindah, badan pemain masih tercatat di koordinat lama | Pemicu memeriksa letak pemain yang sebenarnya | tidak dicoba | lolos, `test_a16` (gagal sebelum diperbaiki) |
| A-17 | Tanaman yang dibalik tidak terlihat pada grafik Seimbang dan Tinggi | Lihat semak yang dicerminkan | `shaders/sway.gdshader` | Lebar wilayah gambar bernilai negatif pada sprite yang dibalik | Memakai nilai mutlaknya | terlihat di potret layar | diperiksa lewat potret layar, tanpa uji otomatis |
| A-19 | Tombol Rakit tidak melakukan apa-apa saat isi tas melebihi batas; misi senjata Bab 1 buntu | Extinction, isi tas penuh, ambil barang wajib, lalu rakit Tongkat Kejut | `systems/crafting.gd` | **Regresi dari perbaikan A-15**: hasil rakitan dianggap tidak muat walau bahannya mengosongkan slot | Rakitan hanya ditolak bila slotnya bertambah, dan pemain diberi tahu | tidak berlaku | lolos, `aturan.test_rakit_saat_tas_kelebihan` (gagal sebelum diperbaiki) |
| A-20 | Hadiah misi, dialog, catatan, dan pertahanan rumah hilang saat tas penuh | Selesaikan misi berhadiah dengan tas penuh | `systems/quest_log.gd`, `ui/dialogue_box.gd`, `interactables/note.gd`, `interactables/action_point.gd`, `world/siege.gd` | Sisa yang tidak muat dibuang | Pemberian yang hanya terjadi sekali selalu masuk tas | dibaca di kode | lolos, `aturan.test_hadiah_tidak_hilang_saat_tas_penuh` |
| A-18 | Gambar beku lama di ponsel lemah tidak ditangani | FPS di bawah 26 selama 8 detik | `systems/frame_guard.gd` | Preset grafis hanya bisa diubah manual | Preset turun sendiri satu tingkat, bisa dimatikan | tidak ada | lolos, `layar.test_grafik_turun_otomatis` (dengan angka FPS buatan) |

## Bug yang muncul saat mengerjakan v2 dan ditutup sebelum rilis

| No | Gejala | Sebab | Perbaikan |
|---|---|---|---|
| B-01 | Skrip robot gagal dimuat | Nama variabel `hidden` bentrok dengan sinyal bawaan mesin | Diganti `veiled` |
| B-02 | Error saat jerat, sarang, atau relai sudah hancur | Daftar berisi benda yang sudah dihapus | Benda yang sudah hilang dilewati sebelum dipakai |
| B-03 | Wire Weaver tidak berbahaya bagi pemain yang diam | Jerat selalu dipasang jauh dari kaki | Jerat pertama di arah langkah, tepat di kaki bila pemain diam |
| B-04 | Mother Spore kebal selamanya | Fase berganti saat tudungnya terbuka, jadi pompa tidak pernah diatur ulang | Pompa diatur ulang setiap kali celahnya tertutup, apa pun sebabnya (A-12, `test_a12`) |
| B-05 | Pintu HELIX terkunci selamanya | Penanda `malam_bersama` tidak pernah dinyalakan naskah | Naskah diperbaiki; uji data kini memastikan setiap penanda yang ditunggu bisa menyala |
| B-06 | Awan spora tertinggal setelah Mother Spore kalah | Pengikutnya pecah setelah pembersihan pertama | Dibersihkan lagi saat arena selesai (`bos.test_mother_spore`) |
| B-07 | Bos terakhir bertele-tele di Nightmare dan Extinction | Pola tambahan membuat celahnya makin jarang | Pola tambahan disertai celah tambahan, dan tebakan bayangan yang benar memberi waktu lebih lama |
| B-08 | Layar tamat terpotong di layar pendek | Semua isi ditumpuk satu kolom | Dua kolom, diperiksa di 1280x720 |
| B-09 | Uji yang berhenti di tengah dilaporkan lulus | Galat skrip menghentikan fungsi uji tanpa menggagalkannya | `tests/run.gd` mencatat galat skrip dan menghitungnya gagal; seluruh berkas uji lalu dijalankan ulang |
| B-10 | Uji pola B-07 kadang gagal (3 dari 6) | Pemain uji menjaga jarak 150 piksel, sedangkan B-07 hanya mengayun di bawah 130 | Pemain uji didekatkan; lulus 12 dari 12 |
| B-11 | Alat uji menaruh pemain di koordinat area sebelumnya | `tests/run.gd` dan `tests/shot.gd` berganti dunia tanpa melepas dunia lama, jadi simpanan otomatisnya menimpa posisi. Jalur asli (`Router`) tidak terkena | Kedua alat meniru `Router`; jalur asli dijaga `regresi.test_muat_simpanan_posisi_tidak_tertimpa` |

## Belum terpecahkan
**C-01, crash di utas audio mesin.** Satu kali, dalam satu dari puluhan permainan otomatis yang dipercepat sekitar 10 kali lipat atau lebih, proses berhenti dengan sinyal 11.
Jejak tumpukannya menunjuk ke `AudioServer` milik Godot (pencampur suara membaca nama bus yang rusak), bukan ke skrip game.
- Sudah dicoba: 40 lebih proses uji tekan audio (termasuk `Sound` asli dengan 85 efek suara) dan empat permainan dengan memori bekas sengaja dirusak (`MALLOC_PERTURB_`). Tidak terulang.
- Sebabnya **belum terbukti**. Dugaan: data volume pemutar diganti utas utama saat sedang dibaca utas audio.
- Yang dilakukan: `Sound.loud()` hanya mengubah volume bila nilainya benar-benar berubah, jadi pergantian datanya jauh berkurang dibanding setiap bingkai.
- Simpanan otomatis dan cadangannya membatasi kerugian pemain bila ini terjadi.

## Hasil uji akhir versi 2.0.0
Semua dijalankan di Linux tanpa GPU. **Tidak ada yang dijalankan di Android.**

| Uji | Di proyek | Pada isi yang dikeluarkan dari APK |
|---|---|---|
| `data` | 14.716 pemeriksaan, 0 gagal | 1.859, 0 gagal (pemeriksaan CSV dan kode sumber tidak berlaku di sini) |
| `aturan` | 109, 0 gagal | 109, 0 gagal |
| `area` | 790, 0 gagal | 790, 0 gagal |
| `regresi` | 262, 0 gagal | 262, 0 gagal |
| `layar` | 54, 0 gagal | 54, 0 gagal |
| `musuh` | 759, 0 gagal (3 kali) | 759, 0 gagal |
| `bos` | 52 sampai 55, 0 gagal (3 kali) | 54, 0 gagal |
| `robot` | 54, 0 gagal (3 kali, setelah B-10) | 54, 0 gagal (setelah B-10) |
| Misi sampingan dan malam pertahanan | 39, 0 gagal | tidak dijalankan |
| `tahan` | 3 kali 25 menit waktu permainan: node tetap 299, memori mendatar di 84 MB | tidak dijalankan |

**Cerita penuh oleh bot, dari Bab 1 sampai tamat.** Putaran terakhir, setelah semua perbaikan: 5 dari 5 tamat.

| Kesulitan | Benih | Kalah | Waktu permainan |
|---|---|---|---|
| Extinction | 5 | 6 kali | 26 menit |
| Extinction | 8 | 6 kali | 25 menit |
| Extinction | 12 | 12 kali | 28 menit |
| Nightmare | 14 | 3 kali | 28 menit |
| Survivor (isi APK) | 21 | 4 kali | 23 menit |

Story terakhir kali tamat satu putaran sebelumnya (benih 10, 0 kali kalah, 21 menit). Bot tahu letak semua tujuan, jadi waktu pemain asli akan jauh lebih lama.

**Kinerja di mesin uji** (preset Rendah, 6 sampai 11 musuh aktif): muat area 30 sampai 210 ms, logika 0,4 sampai 0,7 ms per bingkai,
26 sampai 42 panggilan gambar, tekstur 33 sampai 48 MB, memori 69 sampai 92 MB. Di preset Tinggi panggilan gambar paling banyak 85.
Laju gambar di ponsel **belum terukur**.
