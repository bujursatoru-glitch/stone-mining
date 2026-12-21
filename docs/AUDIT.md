# Audit awal / Initial audit (fase 1)

**ID —** Saat pekerjaan dimulai, folder proyek kosong: tidak ada kode STONE MINING yang bisa diperiksa atau dipertahankan.
Masukan yang tersedia hanya PRD bilingual v1.0 (22 bagian + Lampiran A–C, salinan teks: `docs/PRD.txt`), brief
"Ultimate Game Quality Overhaul" (`docs/BRIEF.md`), dan satu screenshot referensi mood (game farming pixel-art bergaya
desa Jepang) yang hanya dipakai sebagai patokan kualitas, tidak disalin. Karena itu "overhaul" dijalankan sebagai
pembangunan dari nol, langsung dengan standar kualitas brief. Format save diberi versi sejak hari pertama
(skema v1 + rantai migrasi) supaya progres pemain aman saat ada update berikutnya.

**EN —** The project folder was empty when work began: there was no STONE MINING code to inspect or preserve. The only
inputs were the bilingual PRD v1.0 (22 sections + Appendices A–C, text copy: `docs/PRD.txt`), the "Ultimate Game
Quality Overhaul" brief (`docs/BRIEF.md`), and a mood reference screenshot (a Japanese-village pixel-art farming game)
used only as a quality bar, never copied. The "overhaul" was therefore carried out as a from-scratch build to the
brief's quality bar. The save format is versioned from day one (schema v1 + migration chain), so player progress is
protected across future updates.

## Risiko yang diidentifikasi / Risks identified
| Risiko / Risk | Mitigasi / Mitigation |
|---|---|
| Sandbox artifact: tanpa gambar/fetch dari luar, tanpa service worker, tanpa alert/confirm | Semua art digambar dengan kode lalu di-bake ke atlas; dialog dibuat sendiri; PWA/offline dicatat sebagai keterbatasan |
| HP RAM 3–4 GB | Atlas per zona yang dilepas saat keluar zona, cache chunk ground (LRU), object pool, culling, kualitas Low/Med/High, batas 30 FPS |
| Save hilang/rusak | Penulisan atomik tmp → bak → slot, validasi + perbaikan, rantai pemulihan, ekspor/impor dengan checksum, mirror cloud opsional |
| Tidak bisa uji di Android asli | Emulasi Chromium (touch, 1600×720) + overlay FPS di dalam game supaya pengguna bisa mengukur sendiri |
| Cakupan besar (8 zona, cerita 8 bab) | Inti (Greenhaven + Emberdeep + bab 1–3) dibuat paling dalam; zona lanjutan bisa dimainkan dengan cerita lebih ringkas |
