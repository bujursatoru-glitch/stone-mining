# STONE MINING: The Lost Vein / Urat yang Hilang

Game RPG menambang & bertani 2D top-down bergaya pixel-art anime. Dibuat dengan HTML5 + ES Modules + Canvas 2D,
tanpa dependensi dan tanpa bundler. Semua art digambar lewat kode lalu di-bake ke atlas saat runtime. Semua audio
disintesis dengan Web Audio. / A 2D top-down anime pixel-art mining & farming RPG. HTML5 + ES modules + Canvas 2D,
with no dependencies and no bundler. All art is painted in code and baked into atlases at runtime; all audio is
synthesized with Web Audio.

**Main sekarang / Play now:** https://bujursatoru-glitch.github.io/stone-mining/
(HP & PC, langsung di browser / phone & PC, right in the browser)

## Kredit / Credits
**STONE MINING: THE LOST VEIN**
Dibuat & dikembangkan oleh / Created & developed by **Muhammad Samsuri Al Aziz**
Pemilik game / Game owner: **SAM** · Status: dalam pengembangan / in development

Huruf / Typeface: Pixelify Sans oleh / by Stefie Justprince (SIL Open Font License 1.1).

## Menjalankan / Running
```bash
node tools/serve.mjs 8080      # lalu buka / then open http://localhost:8080
```
Mode dev / Dev shortcuts: `?dev=greenhaven`, `?dev=mine:emberdeep:3`, `?dev=sampler:mosslight:common`.

## Pengujian / Testing
```bash
node --test tests/unit/*.test.mjs          # logika murni / pure logic (ekonomi, inventori, save, mapgen, quest, farming…)
node tools/e2e.mjs                         # alur penuh di Chromium / full flow in Chromium (+ viewport & touch)
node tools/shot.mjs qa/x.png --new         # screenshot cepat / quick screenshot
node tools/sheets.mjs qa/s.png --group=chars --zoom=3   # contact sheet sprite
```

## Struktur / Layout
- `src/core` loop, event, rng, pool · `src/platform` display, input (keyboard/mouse/touch/gamepad)
- `src/render` atlas, chunk ground, renderer y-sort, camera, lighting, particles, weather, post
- `src/art` painter pixel prosedural / procedural pixel painters (tiles, props, characters, creatures, icons, UI)
- `src/world` zone, collision, maps, mine generator · `src/systems` gameplay · `src/ui` DOM UI
- `src/save` IndexedDB → localStorage → memori, atomik + backup + migrasi, cloud mirror opsional (artifact `db`)
- `DEVELOPMENT_LOG.md` log kerja, daftar masalah & langkah berikutnya / work log, issue list & next steps
- `docs/CONTRACTS.md` kontrak antarmodul / module contracts · `docs/PRD.txt` · `docs/BRIEF.md` · `docs/AUDIT.md`

## Keterbatasan / Limitations
Lihat laporan rilis / See the release report (`docs/REPORT.md`).

## Game lain di repo ini / Other games in this repo
- [`last-green/`](last-green/README.md) **LAST GREEN**: RPG bertahan hidup 2D untuk Android, dibuat dengan Godot 4.7 / 2D survival RPG for Android, made with Godot 4.7.
