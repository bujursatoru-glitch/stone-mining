# STONE MINING: The Lost Vein — Development Log

Session 1 · 2026-12-21 · branch `claude/gracious-newton-rcbvry`

The project arrived as an upload (`STONE_MINING__The_Lost_Vein.zip`). It was imported into the repository unmodified
(commit `a85fd5e`) so that every change after it is a reviewable diff.

## Sesi 3 · 2026-12-21 — Laporan akhir (master prompt "Full Game Bug Fix, Audio Repair, New Player Experience & Performance Optimization")

**Pemilik Proyek:** SAM · **Developer:** Muhammad Samsuri Al Aziz. Identitas, kepemilikan dan riwayat commit tidak diubah.

### 1. Hasil audit dan bug (sebelum → sesudah)
| # | Bug (sebelum) | Penyebab | Sesudah | Bukti |
|---|---|---|---|---|
| S3-1 | Suara hilang permanen setelah HP dikunci, pindah aplikasi, atau ada telepon; baru kembali kalau game dimuat ulang. | Browser menangguhkan AudioContext; kode lama melepas pendengar ketukan setelah ketukan pertama, jadi tidak ada yang membangunkan audio lagi. | Audio bangun lagi pada ketukan/klik berikutnya dan saat tab terlihat lagi (`wake()`, `onstatechange`). | Uji e2e: konteks ditangguhkan → satu klik → `running`, level suara 0,19. Kode lama tetap `suspended` (diuji berdampingan). |
| S3-2 | Tidak ada tombol Suara Hidup/Mati, hanya slider volume. | Tidak ada setelan. | Setelan baru **Suara** di Pengaturan → Audio; tersimpan. | e2e: bisu → level 0, hidup lagi → 0,25. |
| S3-3 | Musik menu judul bisa tidak muncul bila audio belum dibuka oleh ketukan pertama. | Musik judul tidak selalu diantrekan sebelum audio aktif. | Musik judul selalu diantrekan, langsung main setelah ketukan pertama. | e2e "audio: music plays". |
| S3-4 | Layar Kredit **tidak bisa digulir** (sentuh maupun mouse). | `.cred-scroll` memakai `overflow: hidden` yang menimpa kelas gulir. | Bisa digulir sampai baris terakhir. | Usapan sentuh sungguhan (CDP): CSS lama 0 → 0 px, baru 0 → 424 px. e2e: gulir roda sampai akhir. |
| S3-5 | Teks kredit tidak sesuai permintaan. | — | "STONE MINING: THE LOST VEIN / Developed by / MUHAMMAD SAMSURI AL AZIZ / Project Owner: SAM" (ID: "Dikembangkan oleh", "Pemilik Proyek: SAM"). | e2e memeriksa nama dan pemilik. |
| S3-6 | Huruf "fi" tampil sebagai "A" (mis. "file" terbaca "Ale"). | Ligatur font Pixelify Sans. | Ligatur dimatikan untuk seluruh game. | Screenshot sebelum/sesudah. |
| S3-7 | Kalimat "Alat bantu pemrograman: asisten AI Claude…" di Kredit dan README. | — | Dihapus atas permintaan pemilik. | — |
| S3-8 | Di HP lemah, grafis Sedang/Tinggi di tambang membuat frame rate turun setengah; game tidak menyesuaikan sendiri dan pemain baru selalu mulai di Sedang. | Tidak ada deteksi perangkat. | Kualitas grafis otomatis (lihat §4). | Uji di bawah. |
| S3-9 | Tombol **Upgrade alat** di bengkel Edda tidak membuka apa-apa (juga "Beli perlengkapan", "Pilih" di kotak pengiriman, "Buku bijih" di museum). Quest utama "Beliung yang Lebih Baik" tidak bisa diselesaikan. | Router menolak membuka layar < 120 ms setelah layar lain ditutup (pengaman ketukan ganda); dialog baru saja ditutup tepat sebelumnya. | Pilihan di dialog mengosongkan pengaman itu, jadi layar tujuan langsung terbuka. | Ditemukan oleh bot pemain saat menyiapkan rekaman. Uji e2e baru gagal di kode lama (`top: null`) dan lulus di kode baru (`upgrade`, `shop`). |
Bug pada fitur baru yang ketahuan saat pengujian dan sudah diperbaiki sebelum commit: layar sambutan tidak pernah terbuka
(router menolak membuka layar 13 ms setelah dialog ditutup), dan pelacak tutorial di HUD tertinggal dari game sebelumnya.

### 2. Fitur baru
- **Bantuan** (ikon lentera) dari menu utama dan menu Jeda, tiga tab:
  - **Pengenalan**: dunia Greenhaven, cerita Urat yang Hilang, 7 tokoh, alasan menambang.
  - **Cara Bermain**: tutorial bertahap 10 langkah yang selesai dari aksi sungguhan: buka tas, bergerak, masuk tambang,
    pecahkan batu, dapat bijih, lihat kelangkaan di Jurnal, jual, kumpulkan 50 koin, beli upgrade, turun ke lantai 2.
    Teks menyesuaikan perangkat (sentuh atau keyboard, dengan tombol sesuai pengaturan) dan ada legenda warna kelangkaan.
  - **Tujuan Game**: 9 tujuan.
- **Sambutan pemain baru**: muncul sekali setelah adegan pembuka game baru, dengan pilihan "Mulai Tutorial" atau "Lewati".
  Pemain lama tidak diganggu.
- **Kelola tutorial**: bisa dilewati, dibuka lagi kapan saja dari Bantuan, diulang dari awal. Progres tersimpan di save
  (`state.tut`) dan tidak diulang. Pelacak di HUD menampilkan "Tutorial n/10" beserta langkah saat ini; ketuk pelacak untuk
  membuka Bantuan.
- **Setelan Suara Hidup/Mati** (S3-2) dan **kualitas grafis otomatis** (S3-8).

### 3. File yang diubah
- Baru:
  - `src/systems/tutorial.js`
  - `src/systems/autoquality.js`
  - `src/ui/screens/help.js`
  - `src/i18n/strings/help.js`
  - `tests/unit/autoquality.test.mjs`
- Diubah:
  - `src/audio/audio.js`
  - `src/data/settings.js`
  - `src/systems/index.js`
  - `src/ui/hud.js`
  - `src/ui/screens/{credits,mainmenu,pause,settings,index}.js`
  - `src/i18n/i18n.js`
  - `src/i18n/strings/menu.js`
  - `css/ui.css`
  - `css/screens2.css`
  - `README.md`
  - `tools/e2e.mjs`
  - `DEVELOPMENT_LOG.md`

### 4. Laporan optimasi performa
Pengukuran: Chromium headless, layar HP 800×360 DPR 2, CPU diperlambat 6× (mendekati HP Android kelas bawah), berjalan
8 detik. Waktu frame dalam ms (p50 / p95 / maks) dan heap JS:

| Grafis | Greenhaven | Tambang Emberdeep lantai 3 |
|---|---|---|
| Rendah | 16,7 / 33,4 / 200 · 29,8 MB | 16,7 / 33,4 / 167 · 29,8 MB |
| Sedang | 16,7 / 33,4 / 233 · 33,5 MB | 33,3 / 50 / 267 · 24,8 MB |
| Tinggi | 16,7 / 33,4 / 233 · 29,8 MB | 33,3 / 50 / 233 · 24,8 MB |

- Hanya ada satu tugas panjang di awal (182 ms, saat atlas dibuat), tanpa patah-patah berulang selama 12 detik di tambang.
- Grafis Rendah tetap 60 fps di tambang pada CPU 6× lebih lambat, sedangkan Sedang/Tinggi turun ke sekitar 30 fps. Karena itu
  penyesuaiannya otomatis dan kualitas tidak dipangkas untuk semua orang:
  1. **Pertama kali main**: perangkat yang melaporkan memori ≤ 2 GB (HP 2–3 GB; Chrome membulatkan ke bawah) atau perangkat
     sentuh dengan ≤ 4 inti mulai di **Rendah**. HP 4/6 GB dengan CPU ≥ 6 inti, tablet dan PC mulai di **Sedang**.
     Setelan yang sudah tersimpan tidak diubah.
  2. **Saat bermain**: jika fps di bawah 70 % target selama 8 detik, grafis turun satu tingkat (Tinggi → Sedang → Rendah)
     dengan pemberitahuan. Tidak aktif saat adegan, jeda atau tab tersembunyi, dan tidak pernah naik sendiri.
  3. Memilih kualitas secara manual di Pengaturan mematikan mode otomatis.
- Bukti:
  - Uji deteksi untuk 5 profil perangkat sesuai harapan.
  - CPU 20× lebih lambat: Tinggi → Sedang → Rendah dalam ±29 detik, pemberitahuan tampil.
  - Tanpa perlambatan: tetap Tinggi pada 60 fps.
  - 4 unit test dan 1 cek e2e baru.

### 5. Keamanan dan data
- Save lama tetap bisa dimuat. `state.tut` dibuat otomatis kalau belum ada, dan skema mempertahankan kunci yang tidak
  dikenal. Setelan lama digabung dengan nilai bawaan, jadi kunci baru (`muted`, `gfxAuto`) tidak menghapus pilihan lama.
- Tidak ada data pemain yang dihapus. Tidak ada `innerHTML` baru dengan input pemain.

### 6. Hasil pengujian (benar-benar dijalankan)
- Unit test: **124/124 lulus** (`node --test tests/unit/*.test.mjs`).
- E2E: **37/37 lulus** (`node tools/e2e.mjs`). Mencakup:
  - alur utama
  - audio (main, pulih setelah ditangguhkan, bisu)
  - gulir Kredit
  - grafis otomatis/manual
  - 4 ukuran layar
  - toko
  - Bantuan
  - tutorial 10 langkah dari aksi nyata
  - simpan/muat tutorial
  - lewati lalu buka lagi
  - konsol tanpa error
- Sapu tombol: 22 layar (termasuk 3 tab Bantuan), 287 tombol, 0 error JavaScript. Dua catatan berasal dari alat uji, bukan
  bug: tombol lantai di Lift memang memindahkan pemain sehingga layar tertutup, dan satu pin Peta sudah terpilih.

### 7. Belum selesai / batasan
- Belum diuji di HP Android, iPhone atau tablet sungguhan; semua uji memakai Chromium headless dengan emulasi.
- `navigator.deviceMemory` hanya ada di Chrome/Edge. Di Safari/Firefox, game mulai di Sedang lalu mengandalkan penurunan
  otomatis.
- Di iPhone, tombol senyap (silent switch) bisa membisukan suara web; ini perilaku iOS dan tidak bisa diatasi dari game.
- Notifikasi quest bisa menumpuk di atas judul layar Bantuan di HP sempit; tata letak potret masih sempit.

## Sesi 2 · 2026-12-21 — Laporan akhir (master prompt "Full Game Audit, Bug Fix & Professional Overhaul")

**Pemilik / Owner:** SAM · **Developer resmi / Official developer:** Muhammad Samsuri Al Aziz · Status: dalam pengembangan.
Claude hanya dipakai sebagai alat bantu pemrograman, bukan pemilik atau pencipta game.

### 1. Struktur proyek setelah perbaikan
Tidak berubah secara arsitektur (lihat §1 di bawah): `index.html` → `src/main.js`; `src/core` (loop, events),
`src/world` (peta, zona), `src/systems` (inventory, economy, mining, crafting, quests, story, combat, save…),
`src/ui` (layar, HUD, kontrol sentuh), `src/art` + `src/render` (seni piksel dari kode), `src/audio` (Web Audio),
`src/save` (IndexedDB/localStorage, skema, backup), `tests/unit` (unit test), `tools/` (server lokal, e2e, screenshot).

### 2–3. Bug yang ditemukan dan diperbaiki
| # | Bug | Penyebab | Status |
|---|---|---|---|
| S2-1 | Identitas developer salah: game ditulis "dibuat oleh Studio Lentera Kecil / Little Lantern Studio" (studio fiktif) dengan daftar tim fiktif; metadata `claude:search`. | Bawaan dari versi awal. | **DIPERBAIKI**: Kredit, menu utama, layar loading, `<meta author>`, `package.json` dan README memakai Muhammad Samsuri Al Aziz / SAM. Kredit font (Stefie Justprince, OFL) tetap. |
| S2-2 | Kredit mengklaim "tanpa aset pihak ketiga", padahal font Pixelify Sans adalah aset pihak ketiga. | Kalimat terlalu luas. | **DIPERBAIKI**: menjadi "tanpa file audio pihak ketiga". |
| S2-3 | Petunjuk tutorial kota ("bicara dengan warga", "jual", "lebur", "upgrade") bisa muncul saat pemain di dalam tambang. | Petunjuk quest tidak punya syarat lokasi; kalau diberi syarat, sistem lama malah membuang petunjuk itu selamanya. | **DIPERBAIKI**: opsi `defer` di `hints.js`; petunjuk kota menunggu sampai pemain keluar tambang. Dibuktikan: kode lama tidak pernah menampilkan petunjuk yang ditunda, kode baru menampilkannya di kota. Tes e2e baru. |
Bug sesi 1 (save, impor, replay, toko hub, jumlah item) tercantum di §2.

### 4–6. Fitur, UI/UX
- Layar Kredit baru: judul "STONE MINING: THE LOST VEIN", "Dibuat & Dikembangkan oleh / MUHAMMAD SAMSURI AL AZIZ",
  "Pemilik Game: SAM", status pengembangan, bagian Pengembang, alat & teknologi, font, terima kasih (ID dan EN).
- Menu utama: footer "oleh Muhammad Samsuri Al Aziz · Milik SAM". Layar loading: nama developer di bawah.
- Petunjuk tutorial lebih kontekstual (S2-3).
- Redesign UI besar, grafis/animasi baru, dan fitur gameplay baru **belum dikerjakan** (lihat §10).

### 7. Optimasi performa
Tidak ada perubahan performa di sesi ini. Pengukuran sesi 1 masih berlaku (60 fps di HP dengan CPU 4× lebih lambat,
memori stabil 22 MB setelah 30 kali pindah zona). Belum diukur di HP Android sungguhan.

### 8. Keamanan
Audit ulang: tidak ada kunci rahasia di frontend; teks pemain ditampilkan dengan `textContent`; satu-satunya
`innerHTML` (petunjuk tutorial) meng-escape input. Save divalidasi dan diperbaiki saat dimuat, dengan salinan
cadangan (`bak`) dan salinan sementara (`tmp`). Game ini single-player di browser, jadi pemain selalu bisa mengedit
save miliknya sendiri; validasi mencegah kerusakan data, bukan kecurangan.

### 9. Hasil pengujian (semua benar-benar dijalankan)
| Tes | Hasil |
|---|---|
| Unit test (`npm test`) | **120/120 lulus** |
| E2E (`node tools/e2e.mjs`): boot, game baru, gerak, menambang, menjual, upgrade, save/load, travel, cinematic, bahasa, FPS, kontrol sentuh, 4 ukuran layar, toko hub, petunjuk | **24/24 lulus**, 0 error console |
| Sapuan tombol: 19 layar (pause, inventory, jurnal, peta, pengaturan, kredit, save, 3 toko, 2 upgrade, 3 crafting, storage, papan, lift), setiap tombol ditekan | HP: 300+ tombol, PC: 288 tombol, **0 error**. Tombol tanpa efek yang terlihat hanyalah item yang sudah terpilih (ditekan lagi = tidak berubah). |
| Lift tambang lewat interaksi asli (lantai 5 → 1) | Berfungsi |
| Boss Ember Golem (Emberdeep lt. 20) & Deep Warden (Vein Below lt. 10) | Bisa dikalahkan, hadiah masuk tas, XP sekali, flag tersimpan, boss tidak muncul lagi |
| Kalah saat melawan boss | Bangun di rumah, HP pulih, rugi 5 % koin, dialog "Kamu Pingsan…", bar boss hilang |
| Kredit, menu, loading (ID & EN, HP & PC) | Diperiksa lewat screenshot |
| Situs GitHub Pages | Deploy dari `main` sukses (GitHub Actions). Situs live tidak bisa dibuka dari lingkungan pengembangan; diuji dari sub-path `/stone-mining/` secara lokal. |

### 10. Masalah yang masih tersisa / belum dikerjakan
- Belum dikerjakan: perluasan sistem tambang (tier Secret), redesign UI menyeluruh, grafis/animasi/pencahayaan baru,
  audio, perubahan keseimbangan ekonomi besar, quest/achievement baru, playthrough penuh bab 1–8.
- Belum diuji: HP Android sungguhan, audio didengar langsung, save cloud di claude.ai.
- Masalah kecil dari sesi 1 (§5) masih berlaku.

### 11. Cara menjalankan
Butuh web server (membuka `index.html` langsung dari file tidak bisa karena ES modules).
Lokal: `node tools/serve.mjs 8080` lalu buka `http://localhost:8080`. Tes: `npm test` dan `node tools/e2e.mjs`.

### 12. Deploy ke GitHub Pages
Repo → Settings → Pages → Source "Deploy from a branch" → branch `main`, folder `/ (root)` → Save.
File `.nojekyll` harus ikut. Link: https://bujursatoru-glitch.github.io/stone-mining/ (aktif sekarang dari `main`).

---

## 1. Architecture map (verified against the code, not only the docs)

| Area | Where | Notes |
|---|---|---|
| Boot | `index.html` → `src/main.js` | settings → display/input → store (IndexedDB → localStorage → memory) → strings → boot atlases → camera/renderer/FX/audio → UI → systems `init()` → HUD → loop → main menu. `?dev=<zone>` starts a throwaway game. |
| Global context | `src/G.js` | Read at call time only. `window.__SM` exposes it to tests. |
| Loop | `src/core/loop.js` | Fixed 60 Hz update with interpolated render, 8-step catch-up cap, optional 30 FPS display cap, hitstop. |
| Events | `src/core/events.js` | Synchronous bus; handler errors are logged, never thrown into the emitter. |
| World | `src/world/world.js`, `zone.js`, `maps/*`, `mapgen/*` | `travel()` loads the map def, the zone atlas, runs spawners, frees the previous zone's atlas, autosaves on arrival. Mine floors are generated deterministically per seed. |
| Systems | `src/systems/*` (`index.js` = order) | inventory, economy, mining (+ mine-interact, mine-drops, mine-events), upgrades, crafting, collection, time, farming, animals, pets, npcs, quests, story, combat, achievements, metrics, save, unlock. |
| Rendering | `src/render/*`, `src/art/*` | All art is painted in code with `PixelCanvas` and baked into atlas pages per group. |
| UI | `src/ui/*` | DOM over the canvas; screen router with `registerScreen`, toasts, dialogs, touch controls. |
| Audio | `src/audio/*` | Synthesized with Web Audio (music, SFX, ambience). |
| Save | `src/save/*` | Schema v1 with validate/repair, migrations chain, slot/tmp/bak keys, export/import with checksum, optional cloud mirror. |

Code quality is generally high: the economy uses idempotency tokens and transaction locks, quests mark completion before
granting rewards, inventory changes go through one API, and there are no unsafe HTML insertions of player data. The
problems found were therefore subtle ones, at the edges between systems.

---

## 2. Prioritized issue report

Severity: CRITICAL / HIGH / MEDIUM / LOW / INFO. Status: FIXED (verified by a test), HARNESS (test-tool problem, not a
game bug), OPEN.

| # | Sev. | Issue | Root cause | Status |
|---|---|---|---|---|
| 1 | HIGH | **Save / Quit reported "save failed" while an autosave was writing.** Quit showed a scary "quit anyway?" dialog. | `saveGame()` refused (`return false`) whenever another write was in flight and scheduled a retry instead. | FIXED: one write queue; a request during a write is queued, never refused. |
| 2 | HIGH | **Importing / restoring a cloud copy could corrupt the imported save and the running game.** | `writeImported()` temporarily replaced `G.state` and called `saveGame()`, which wrote the *live* player position and zone into the imported save, while the game loop ran against the wrong state. A busy autosave made the import fail and the retry then saved the previous state. | FIXED: imports snapshot the given state and write through the same queue; `G.state` is never touched. |
| 3 | MEDIUM | **Progress from an interrupted write was silently discarded.** | `loadSlot()` preferred the slot copy over the newer write-ahead (`tmp`) copy left by a crash between the two writes. | FIXED: the newer valid copy (by `savedAt`) of slot/tmp wins, then backup. |
| 4 | MEDIUM | Delete racing an in-flight save could resurrect a deleted slot / its menu entry. | `deleteSlot()` was outside any ordering with saves (read-modify-write of `meta`). | FIXED: deletes go through the write queue. |
| 5 | MEDIUM | A save requested inside a transaction failed instead of waiting. | Same refusal path as #1. | FIXED: waits for `G.txLock` (bounded) then snapshots. |
| 6 | MEDIUM | **7 of 8 hub shops were unreachable.** Mosslight, Emberdeep, Sunscar, Frostglass, Verdant, Starfall and Vein Below shops existed in data with stock and prices, but no prop opened them. | Only Greenhaven's `general_store`/`forge` had `interact: 'shop'`; the stall prop was never made (open item in the previous report). | FIXED: new `trade_stall` prop in 5 hubs; Emberdeep tent and Sunscar dig camp now open their shops. |
| 7 | MEDIUM | **Skipping a journal replay could not exit** a scene that contains a choice. | The director never auto-answers choices, even on replays that write nothing to the save. | FIXED: skipped replays resolve choices with the player's recorded decision. |
| 8 | LOW | Shop prompt label read "Wira's Shop" for every merchant using the shared key. | `prompt.shop` is a fixed string. | FIXED: `prompt.merchant` shows the name of the shop the prop opens. |
| 9 | LOW | Items lying on the ground were lost on an artifact hot-reload. | Ground drops are flushed on `save:start`, which the hot-reload snapshot does not emit. | FIXED: new `save:prepare` event fired by both snapshot paths. |
| 10 | LOW (hardening) | `takeFromSlot`, `add`, `remove`, storage `transfer` and crafting accepted NaN / negative / fractional / Infinity quantities, which can duplicate items or write NaN into the save. No current UI path sends such values (pickers clamp). | No quantity validation at the API boundary. | FIXED: shared `qty()` guard; crafting rejects non-finite quantities with a translated error. |
| 11 | — | E2E: opening cinematic "not skippable", mining failed, touch controls "missing", replay failed. | Harness: it never answered the opening's choice, returned before delayed arrival scenes started, let a nearby slime take the smart-tool action, pressed keyboard keys on touch devices (the game correctly hides touch controls on key input), and called `play()` without `replay: true`. | HARNESS: fixed in `tools/e2e.mjs`. |
| 12 | INFO | Economy: no buy→sell or buy→craft→sell arbitrage. | Checked from data: shop markup 2.5× vs. ±15 % weekly demand; no buyable recipe sells above cost. | No change needed. |
| 13 | INFO | Quests, board requests, furnace collect/cancel, sell-all: reward-once and rollback guards are correct. | Code review. | No change needed. |
| 14 | INFO | No XSS: player-controlled text is rendered with `textContent`; the one `innerHTML` (tutorial hints) escapes its input first. | Code review. | No change needed. |
| 15 | INFO | Client-side single-player game: a player who controls their browser can always edit their own save. Validation repairs malformed saves but is not anti-cheat. | Inherent. | Documented. |

---

## 3. Files modified

| File | Change |
|---|---|
| `src/save/manager.js` | Write queue, txLock wait, `writeSnapshot`, isolated `writeImported`, queued `deleteSlot`, tmp-vs-slot recovery, `save:prepare`. |
| `src/ui/shell-saves.js` | `writeSlot` no longer needs to hide `G.player`. |
| `src/main.js` | Hot-reload snapshot emits `save:prepare`. |
| `src/systems/mining.js` | Ground drops flushed on `save:prepare`. |
| `src/cinematic/director.js`, `src/data/cinematics.js` | Skipped replays resolve choices (`replayValue` = recorded decision). |
| `src/systems/inventory.js`, `src/systems/crafting.js`, `src/i18n/strings/systems.js` | `qty()` guard; `craft.err.qty` (ID/EN). |
| `src/art/objects/common.js`, `src/data/props/common.js` | New `trade_stall` prop (5 awning variants). |
| `src/world/maps/{mosslight,frostglass,verdant,starfall,veinbelow}.js` | Stall placed and reserved by the cart station. |
| `src/data/props/{emberdeep,sunscar}.js` | Tent / dig camp open their shops. |
| `src/data/shops.js`, `src/systems/mine-interact.js`, `src/i18n/strings/core.js` | `shopIdForProp()`, merchant prompt label, `prompt.merchant` (ID/EN). |
| `docs/CONTRACTS.md` | `save:prepare` event documented. |
| `tests/unit/save-manager.test.mjs` (new), `tests/unit/hardening.test.mjs` (new) | Regression tests for #1–#5, #10. |
| `tools/e2e.mjs` | Harness fixes (#11), save-during-autosave check, hub-shop check, isolated economy check. |

---

## 4. Tests executed (all actually run in this session)

| Suite | Before | After |
|---|---|---|
| Unit (`node --test tests/unit/*.test.mjs`) | 108 / 108 | **120 / 120** (+7 save-manager, +5 hardening) |
| E2E (`node tools/e2e.mjs`, Playwright Chromium, headless) | 15 / 20 | **23 / 23**, zero console errors |

New unit tests were run against the *original* code first. 4 save tests and 3 hardening tests failed there, which
confirmed the bugs. They pass after the fixes. The replay-skip fix was confirmed the same way: the original director
stayed in the cinematic for 10 s+ after a skip; the fixed one returns to play 250 ms later.

Additional measurements (headless Chromium, software rendering, so **not** a substitute for a real Android device):

| Check | Result |
|---|---|
| Frame time, 4× CPU throttle, phone viewport 1600×720, walking. Greenhaven and `mine:emberdeep:3`, graphics low/medium/high | p50 16.7 ms (60 fps) in all six runs; p95 16.8–33.4 ms; worst ≤ 50 ms; JS heap 25–28 MB. Differences between quality levels were within run-to-run noise, so no rendering change was made. |
| Leak soak: 30 zone travels across all 9 hubs + 2 mine floors | Heap after GC flat at 22 MB; atlas groups stay at 10 (zone art freed); no event-listener or DOM growth; no errors. |
| Session soak: 6× quit to menu → new game → enter mine | Heap flat at 22 MB; no listener growth; no errors. |
| Hub merchants | All 7 reachable on foot from the cart arrival (tile BFS), correct label, correct shop opened with the real interact key. |

Not tested: real Android hardware, audio by ear, cloud save inside claude.ai, a full chapter 1–8 playthrough. (Boss fights were tested in session 2.)

---

## 5. Known issues / remaining risks

- **Forage patches in Mosslight moved.** Reserving space for the stall changed the seeded scatter, so the 4 glowcap
  patches sit on different tiles. Effect on existing saves: on the update day only, patches already picked that day can
  be picked once more (max 4 glowcaps). There is no save corruption.
- The previous report's open art items remain: shore foam drawn under edge overlays, Bayer cross-hatch in chunk tint,
  2-tile decals clipped at chunk edges, berry bush without a "picked" look.
- A tutorial hint can appear out of context (e.g. "talk to villagers" shown in a mine) when the player reaches the mine
  very quickly after the quest starts. This is cosmetic.
- `PROP_SHOP.cabin_snow` still maps to `frost_lodge`, but the cabin keeps its lore interaction (the Frostglass stall
  sells instead). The mapping is harmless.

## 6. Not started this session (from the overhaul brief)

These items are honestly **not done**: the mining system expansion (Secret ore tier, rare discoveries, more events),
the visual overhaul (sprites, animation, lighting), the UI/UX redesign, the audio pass, adaptive-quality auto-switching,
farming/NPC/combat/story depth passes, and a full playthrough. The brief is larger than one session. The stability layer
(saves, economy, inventory, test harness) is now solid enough to build on.

## 7. Exact next starting point

1. `npm test` and `node tools/serve.mjs 8080 & node tools/e2e.mjs`: confirm 120/120 and 23/23.
2. **Playthrough harness**: extend `tools/e2e.mjs` to drive chapter 1–3 quests end to end (talk, mine, sell, smelt,
   upgrade pickaxe, lift repair) using real inputs. This is the largest remaining verification gap. Find bugs before
   adding features.
3. ~~Boss fight test~~ done in session 2 (both bosses, rewards once, no respawn, defeat path).
4. **Mining pillar (Phase B)**: audit `src/data/ores.js` + `src/data/mine-tuning.js` against the requested tiers
   (Common…Mythic exist; a *Secret* tier does not). Design it in data first, with depth/spawn rules, and add unit tests
   in `tests/unit/drops.test.mjs` before touching rendering.
5. Then the art backlog in §5, and real-device performance numbers (the in-game FPS overlay is in Settings).
