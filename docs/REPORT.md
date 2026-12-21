# STONE MINING: The Lost Vein — Laporan Status / Status Report

> **Pembaruan / Update 2026-12-21** — Lihat / see `DEVELOPMENT_LOG.md`. Diperbaiki / fixed: race condition penulisan save
> (simpan/keluar gagal saat autosave), impor save yang merusak state, pemulihan tulisan yang terputus, skip replay
> sinematik, validasi jumlah item, dan 7 toko hub yang tidak bisa dibuka (kini ada kios pedagang). / save write races
> (save/quit failing during an autosave), imports corrupting state, interrupted-write recovery, cinematic replay skip,
> item quantity validation, and 7 unreachable hub shops (merchant stalls added). Unit **120/120**, E2E **23/23**.
> Item §3.5 "toko di hub / shops in hubs" dan / and §3.9 (harness e2e) sudah selesai / are done.
Tanggal / Date: 2026-12-20 · Versi / Build: 1 (pekerjaan dihentikan sebelum batas pemakaian / work stopped before the usage limit)
Link artifact privat / Private artifact link: https://claude.ai/artifact/V18DpGSvsGbNtA3p7HzPWu

## 1. Ringkasan / Summary
**ID —** Game dibangun dari nol (folder awal kosong): HTML5 + ES Modules + Canvas 2D, tanpa dependensi, semua art dan audio
dibuat lewat kode. Ke-8 zona, tambang, ekonomi, upgrade, farming, NPC, quest, sinematik, combat, audio, UI lengkap, serta
save lokal + cloud sudah ada dan bisa dimainkan. Pekerjaan dihentikan lebih awal atas permintaan pengguna. Fase review
adversarial dan Art Upgrade (penilaian art director) **belum dijalankan**.
**EN —** Built from scratch (the folder was empty): HTML5 + ES modules + Canvas 2D, no dependencies, all art and audio
generated in code. All 8 zones, mining, economy, upgrades, farming, NPCs, quests, cinematics, combat, audio, the full UI,
and local + cloud saves exist and are playable. Work stopped early at the user's request; the adversarial review and the
Art Upgrade (art-director scoring) phases were **not run**.

## 2. Status fitur / Feature status
| Fitur / Feature | Status | Bukti / Evidence |
|---|---|---|
| Engine: loop 60 Hz, atlas, chunk ground, y-sort, kamera / camera | VERIFIED | Boot dan semua zona dimuat tanpa error console / boot + all zones load with zero console errors (audit script, 11 maps) |
| Terrain organik, tebing tinggi, massa batu gua / organic terrain, tall cliffs, cave rock masses | PARTIAL | Selesai, tapi verifikasi independen terputus / implemented; independent verification interrupted (qa/eng_a4_t_mine1.png) |
| Kamera halus sub-pixel / smooth sub-pixel camera | PARTIAL | Dikerjakan, verifikasi terputus / implemented, verification interrupted |
| 8 zona + rumah + 2 sub-peta + generator tambang / 8 zones + home + 2 sub-maps + mine generator | VERIFIED | Semua dimuat, tanpa sprite hilang / all load with no missing sprites; mapgen unit test (traversability) passes |
| Mining + rarity feedback (Common → Mythic, showcase) | VERIFIED (unit) / PARTIAL (in-game) | 45 unit test lulus / 45 unit tests pass; serangan e2e otomatis tidak memecah node / the e2e swing did not break a node (see §4) |
| Ekonomi (jual tepat sekali, permintaan mingguan) / economy (sell exactly once, weekly demand) | VERIFIED | e2e: koin +60 sekali, panggilan kedua ditolak / coins +60 once, second call refused |
| Upgrade alat/fasilitas / tool & facility upgrades | VERIFIED | e2e: tas 12 → 18 slot / bag 12 → 18 slots |
| Save/load (IndexedDB, atomik, backup, migrasi / atomic, backup, migration) | VERIFIED | e2e: progres tetap ada setelah reload / progress persists after reload; schema unit tests |
| Save cloud (artifact db) | NOT TESTED | Capability sudah dideklarasikan; belum diuji di dalam claude.ai / capability declared; not exercised inside claude.ai |
| Bahasa ID/EN / languages | VERIFIED | e2e ganti bahasa / language-switch check |
| Farming, waktu, cuaca, hewan, pet, NPC / farming, time, weather, animals, pets, NPCs | PARTIAL | Kode + unit test ada; agent terputus sebelum laporan akhir / code + unit tests exist; agent interrupted before its final report |
| Quest (43), cerita bab 1–8, 25 sinematik / quests, story ch. 1–8, 25 cinematics | PARTIAL | Sinematik pembuka + dialog pilihan jalan / opening cinematic + choice dialogue work (qa/cine_after_skip.png); alur bab penuh belum dimainkan ujung ke ujung / full chapter flow not played through |
| Combat, 14 monster, 2 boss | PARTIAL | Sprite + entitas ada; belum diuji main / sprites + entities exist; not playtested |
| UI: menu, HUD, 17 layar, kontrol sentuh / menu, HUD, 17 screens, touch controls | VERIFIED (terbuka / opens) | Semua 17 layar terbuka tanpa error / all 17 screens open with no errors; UX belum direview / UX not reviewed |
| Audio (musik + SFX sintesis) / audio (synthesized music + SFX) | NOT TESTED | Kode ada (3.185 baris); tidak bisa didengar di headless / code exists (3,185 lines); cannot be heard headless |
| Lighting, partikel, cuaca, Low/Med/High / lighting, particles, weather | VERIFIED (visual) | Screenshot tambang & zona / mine and zone screenshots |
| Performa / performance | PARTIAL | 60 FPS di Chromium headless desktop; belum diukur di Android asli / 60 FPS in headless desktop Chromium; not measured on a real Android device |

Unit test: **108 lulus, 0 gagal / 108 pass, 0 fail**. E2E cepat / quick: **11/14 lulus / pass**.

## 3. Yang BELUM ditambahkan / dikerjakan — What is NOT done yet
1. **Review adversarial** (bug, eksploit ekonomi/duplikasi, keamanan save, UX, i18n, sinkron audio) belum dijalankan.
   / **Adversarial review** (bugs, economy/duplication exploits, save safety, UX, i18n, audio sync) not run.
2. **Art Upgrade** (penilaian art director per area sampai ≥8/10) belum dijalankan; kualitas art bervariasi antar-zona.
   / **Art Upgrade** (per-area art-director scoring to ≥8/10) not run; art quality varies between zones.
3. Verifikasi independen upgrade engine (terrain/tebing/kamera halus) terputus. / Independent verification of the engine
   upgrade (terrain/cliffs/smooth camera) was interrupted.
4. 13 area (UI, cerita, farming/NPC, combat, audio, art bangunan/ikon/6 zona/makhluk) terputus di tengah putaran kedua.
   Semua file ada dan berjalan, tapi pemiliknya belum menyelesaikan cek akhir. / 13 areas were interrupted mid-way
   through their second pass: all files exist and run, but their final self-checks were not completed.
5. Permintaan integrasi antar-area yang masih terbuka / open cross-area integration requests:
   - toko di hub Mosslight/Verdant/Starfall/Vein Below (prop `trade_stall` belum ada) / shops in those hubs
     (no `trade_stall` prop yet)
   - `tent`, `dig_camp` dan `cabin_snow` belum diarahkan ke toko / not yet wired to shops
   - foam pantai digambar di bawah overlay tepi / shore foam drawn under the edge overlays
   - pola silang dari dither Bayer di tint chunk / Bayer cross-hatch in the chunk tint
   - decal 2 tile terpotong di tepi chunk / 2-tile decals clipped at chunk edges
   - semak beri tidak berubah tampilan setelah dipetik / berry bush has no "picked" look
6. Tidak ada main-ujung-ke-ujung bab 1–8 dan tidak ada uji pertarungan boss. / No full chapter 1–8 playthrough or boss
   fight test.
7. Tidak ada uji di Android asli; FPS di HP belum terukur. Overlay FPS tersedia di Pengaturan. / No real Android test;
   phone FPS unmeasured (an FPS overlay is in Settings).
8. Audio belum didengarkan oleh manusia; keseimbangan volume dan kualitas musik belum dinilai. / Audio has not been
   listened to by a person; volume balance and music quality are unassessed.
9. Tes e2e masih perlu disesuaikan: belum memilih opsi dialog sinematik dan belum memecah node dengan serangan otomatis.
   / The e2e harness still needs work: it does not pick cinematic dialogue choices or break a node with automated swings.
10. Thumbnail artifact, PWA/offline (tidak bisa di dalam artifact), APK/EXE: tidak ada. / Artifact thumbnail,
    PWA/offline (impossible inside an artifact), APK/EXE: none.

## 4. Hasil tes e2e (cepat) / E2E results (quick)
- PASS: boot · gerak keyboard / keyboard movement · node ada di lantai tambang / floor has nodes · jual tepat sekali /
  sell exactly once · upgrade tas / bag upgrade · save · load setelah reload / load after reload · travel · i18n ·
  FPS 60 · console bersih / clean console
- FAIL (karena tool tes / harness): sinematik pembuka menunggu pilihan dialog, yang memang sengaja tidak bisa di-skip.
  Akibatnya game masih di mode sinematik saat langkah menambang otomatis berjalan, jadi tes menambang ikut gagal.
  / The opening cinematic waits for a dialogue choice, which cannot be skipped by design. The game was therefore still
  in cinematic mode when the automated mining step ran, so the mining check failed as well.

## 5. Keterbatasan / Limitations
Pengujian dilakukan di Chromium headless, bukan perangkat asli. Bayangan dibuat dengan bake/blob, bukan real-time. Cerita
bab 4–8 lebih ringkas. Service worker diblokir di artifact, jadi tidak ada mode offline. / Tested in headless Chromium,
not on real devices. Shadows are baked/blob, not real-time. Chapters 4–8 are shorter. Service workers are blocked in
artifacts, so there is no offline mode.
