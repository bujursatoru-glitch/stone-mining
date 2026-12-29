# Audit v3.0 "Sam: Abyss"

Titik cadangan sebelum perubahan: commit `45ad0d8` (v2.0.0). Tidak ada sistem v2 yang dibangun ulang dari nol; tas, rakitan, misi, dialog, simpanan,
kontrol sentuh, dan 17 musuh lama tetap dipakai dan diperluas.

## Keadaan proyek sebelum mulai
| Bagian | Keadaan v2.0.0 | Risiko untuk v3 |
|---|---|---|
| Pemain | Mesin keadaan rapi, satu wujud | Wujud kedua menyentuh serangan, kerusakan, tombol, HUD, dan simpanan sekaligus |
| AI musuh | Patroli, selidik, kejar, serang | Belum bisa mengepung, mundur, atau memanggil bantuan |
| Cerita | Tokoh Sena, akhir penuh harapan | Ditulis ulang; simpanan lama bisa buntu |
| Rumah aman | Selalu ada; banyak misi berakhir di sana | Menghilangkannya bisa memutus misi, meja kerja, dan tempat istirahat |
| Android | APK terbentuk, belum pernah dijalankan di ponsel | Tetap berlaku |

## Yang berubah dan alasannya
| Berkas | Alasan |
|---|---|
| `scripts/player/abyss.gd`, `abyss_actions.gd`, `tendril.gd`, `states/{shift,rend,lash,rift,ward,surge,frenzy}.gd` | Wujud ABYSS, enam kekuatannya, tantangan Override, dan Blackout |
| `scripts/autoload/game.gd` | Tenaga, Instability, dan penyesuaian simpanan v2 (`_from_v2`) |
| `scripts/ui/abyss_view.gd`, `hud.gd`, `touch_controls.gd` | Peringatan tiap tahap, bilah tenaga, tombol ABYSS |
| `scripts/ai/states/{surround,retreat,call,search}.gd`, `robot.gd`, `chase.gd`, `systems/robot_manager.gd`, `systems/encounter_director.gd` | Mengepung, mundur, memanggil bantuan, mencari jejak; penyerang bergiliran dan jumlah musuh tetap dibatasi |
| `scripts/ai/kits/{glassback,pulse,railstalk}.gd` | Tiga musuh baru |
| `scripts/boss/abyss_mirror.gd`, `last_host.gd`, dan pola barunya | Dua bos baru |
| `tools/cerita/*.naskah`, `data/dialogue`, `data/quests`, `localization/` | Cerita lima bab, pilihan, dan tiga akhir |
| `tools/godot/build_levels*.gd`, `scenes/world/levels/` | RS Karantina, dasar reaktor, laundry yang runtuh, kamp pengungsi |
| `scripts/world/siege.gd`, `level.gd`, `companion.gd`, `systems/quest_log.gd` | Malam rumah jatuh, misi yang pindah atau hilang, Pak Jaya sebagai teman |
| `scripts/ui/ending_view.gd`, `chapter_end.gd`, `cutscene.gd`, `title.gd` | Penutup, kartu bab, prolog, layar judul |
| `shaders/grade.gdshader`, `scripts/world/grade.gd`, `tools/art/ui.py` | Warna hitam, abu keunguan, dan merah; rumah yang berpenghuni tetap hangat |
| `tests/` | Uji ABYSS, dua bos, cerita baru, simpanan v2, dan ruang uji yang bisa dimainkan |

## Bug yang ditemukan dan ditutup
| No | Gejala | Sebab | Perbaikan | Uji |
|---|---|---|---|---|
| D-01 | Badan benda (dinding, pintu) bisa salah bentuk saat pemain masuk zona cerita. Ada sejak v2 | `area_trigger.gd` menyalakan penanda di tengah hitungan fisika | Ditunda sampai hitungan selesai | Alat uji kini menggagalkan uji bila galat ini muncul |
| D-02 | Malam pertahanan tidak pernah selesai bila satu musuh tersangkut; di v3 ini membuat cerita buntu. Ada sejak v2 | `siege.gd` menunggu semua musuh roboh tanpa batas waktu | Musuh yang kehilangan arah dipanggil lagi, dan satu gelombang paling lama 50 detik | `regresi.test_d02_malam_tidak_macet` |
| D-03 | Tanda serangan ABYSS Mirror menunjuk arah lama, jadi menghindar dengan benar tetap kena | Arah dihitung ulang tepat saat sabetan dilepas | Arah terkunci saat tandanya muncul; jeda antar sabetan diperpanjang | `bos.test_mirror`, empat kesulitan |
| D-04 | Bagian dalam RS Karantina tidak bisa dicapai | Meja resepsionis menutup lorong | Meja dipindah | `area.test_jangkauan` |
| D-05 | Simpanan v2 yang sudah melewati Bab 3 bisa buntu di cerita baru | Penanda cerita baru belum ada | `_from_v2()` mengisi keadaan yang setara | `regresi.test_simpanan_v2_ke_v3` |
| D-06 | Semua musuh dan bos tampil lebih gelap dari gambarnya; ABYSS Mirror yang seharusnya putih tulang jadi hitam. Ada sejak v1 | Di Godot 4 `COLOR` dalam `fragment()` sudah berisi warna gambar, jadi warnanya terkali dua kali | Empat shader memakai warna dari `vertex()`; Sam sebagai ABYSS dan The Last Host mendapat garis cahaya merah | Diperiksa lewat potret layar, tanpa uji otomatis |

C-01 dari audit v2 (satu crash di utas audio mesin) **tetap belum terbukti sebabnya**. Tidak muncul lagi selama pengujian v3.

## Hasil uji akhir versi 3.0.0
Semua dijalankan di Linux tanpa GPU. **Tidak ada yang dijalankan di Android.**

| Uji | Di proyek | Pada isi yang dikeluarkan dari APK |
|---|---|---|
| `data` | 18.070 pemeriksaan, 0 gagal | 2.158, 0 gagal (pemeriksaan CSV dan kode sumber tidak berlaku di sini) |
| `aturan` | 109, 0 gagal | 109, 0 gagal |
| `area` | 902, 0 gagal | 902, 0 gagal |
| `regresi` | 358, 0 gagal | 358, 0 gagal |
| `layar` | 73, 0 gagal | 73, 0 gagal |
| `abyss` | 142, 0 gagal | 142, 0 gagal |
| `musuh` | 920, 0 gagal | 920, 0 gagal |
| `robot` | 54, 0 gagal | 54, 0 gagal |
| `bos` (enam bos; B-07 diuji di `robot` dan cerita penuh) | 80, 0 gagal | 79, 0 gagal (jumlahnya bergeser menurut jalannya pertarungan) |
| Misi sampingan dan malam pertahanan | 33, 0 gagal | 33, 0 gagal |
| `tahan`, 25 menit waktu permainan | jumlah node tetap 335 | tidak dijalankan |

**Cerita penuh oleh bot, dari membuka mata sampai layar akhir:** 4 dari 4 tamat pada putaran terakhir. Kedua pilihan Bab 3 dan ketiga akhir pernah ditamatkan.

| Kesulitan | Pilihan | Kalah | Waktu permainan |
|---|---|---|---|
| Cerita | peti obat, akhir "menyatu" | 0 kali | 23 menit |
| Sulit (isi APK) | peti obat, akhir "sumber" | 6 kali | 27 menit |
| Mimpi Buruk | peti obat, akhir "sumber" | 9 kali | 35 menit |
| Abyss | Raka, akhir "terkunci" | 7 kali | 29 menit |

Keempat putaran itu dijalankan sebelum perbaikan warna D-06, yang hanya mengubah shader dan bahan gambar. Sesudahnya, pada isi APK akhir, yang diulang
adalah Bab 5 sampai tamat (7 pemeriksaan, 0 gagal) dan semua uji di tabel atas kecuali `data`, misi sampingan, dan `tahan`.

Bot tahu letak semua tujuan, jadi pemain asli akan butuh waktu jauh lebih lama.

**Kinerja di mesin uji** (preset Rendah, 6 sampai 10 musuh aktif): muat area 29 sampai 184 ms, logika 0,4 sampai 0,6 ms per bingkai,
27 sampai 35 panggilan gambar, tekstur 50 sampai 58 MB. Laju gambar di ponsel **belum terukur**, jadi target 30 FPS dari PRD belum terbukti.

## Dibanding PRD v3
| Kriteria selesai | Status |
|---|---|
| Berubah dan kembali dengan animasi penuh, Instability aktif | Terpenuhi, diuji otomatis |
| Paling sedikit 6 musuh dan 1 bos | Terpenuhi: 20 musuh dan 7 bos; ke-24 nama di katalog PRD ada |
| AI mendengar, mengejar, mengepung, mencari, tanpa tersangkut | Terpenuhi dalam uji; belum dinilai pemain |
| Satu misi kehilangan mengubah rumah aman dan dialog | Terpenuhi |
| Simpan-muat, sentuh, dan pindah area lolos uji | Terpenuhi dengan sentuhan tiruan, bukan jari di ponsel |
| Preset Rendah mencapai target di perangkat nyata | **Belum**: tidak ada perangkat |

Belum ada: area pabrik, dan siklus siang-malam yang berjalan menurut jam (di sini siang dan malam mengikuti cerita).
