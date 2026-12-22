# Tembak Warna

Game tembak cat 3D orang ketiga di browser. Racik merah, kuning, dan biru, cocokkan simbol musuh, dan kembalikan warna
kota. 12 level, 3 dunia, 3 bos. Dibuat dari PRD "Tembak Warna" (22 Des 2026). Folder ini berdiri sendiri dan tidak
memakai kode Stone Mining.

## Menjalankan

```bash
npm install
npm run dev        # http://localhost:5173
npm run build      # hasil statis di dist/, bisa ditaruh di folder mana pun pada CDN
npm test           # aturan main dan bot yang menamatkan tutorial + 12 level, tanpa browser
npm run e2e        # setelah build: Chromium dengan papan ketik, mouse, dan sentuhan sungguhan (butuh Playwright)
```

GitHub Pages yang menyajikan isi repo apa adanya tidak bisa menjalankan folder ini. Yang diunggah adalah isi `dist/`.

## Kontrol

| | Laptop | HP (mendatar) |
|---|---|---|
| Gerak | WASD atau panah | Joystick kiri |
| Bidik | Mouse | Geser sisi kanan |
| Tembak | Klik kiri atau Spasi | Otomatis saat warnanya cocok, atau tombol tembak |
| Racik | 1, 2, 3 | Tiga tombol cat |
| Ganti senjata | Q, E, roda mouse | Tombol senjata |
| Jeda | Esc atau P | Tombol jeda |

## Struktur

- `src/sim`: aturan main tanpa DOM dan tanpa Three.js. Langkah tetap 60 Hz, jadi bot dan tes memakai kode yang sama dengan pemain.
- `src/data`: peta ASCII, gelombang musuh, dan bos tiap level. Arti huruf peta ada di `src/sim/level.ts`.
- `src/view`: gambar Three.js. `paint-gpu.ts` menulis masker cat, `materials.ts` menampilkannya, `themes/` berisi hiasan tiap dunia.
- `src/view/models.ts`: semua karakter dirakit dari balok (`Kit.block`) dengan wajah dan baju dari gambar piksel (`Kit.pixels`). Tiap musuh harus tetap dikenali dari siluetnya.
- `src/ui`, `src/audio`, `src/platform`: HUD dan menu, musik sintetis, input, simpanan, dan data permainan.

Cat dihitung dua kali dengan rumus yang sama (`splatDist` di `src/sim/paint.ts`): kisi 0,5 m di CPU untuk persentase, dan
masker 1024² per area di GPU untuk gambar. Ubah keduanya bersamaan.

## Keputusan yang tidak tertulis di PRD

- Persentase hanya menghitung lantai yang bisa diinjak. Dinding ikut berwarna tetapi tidak dihitung.
- Setelah kalah, cat di area itu tetap ada, jadi percobaan berikutnya lebih ringan.
- Tembak otomatis di HP hanya aktif jika warnanya cocok. Kalau tidak, sekadar melihat musuh akan membuatnya kebal.
- Musuh yang kebal menolak semua warna selama 3 detik, termasuk warna yang benar.
- Tangki kosong terisi sedikit demi sedikit di lantai abu-abu, supaya pemain tidak buntu.
- Waktu melambat saat meracik (cadangan di tabel risiko PRD) sudah ada sebagai "Racik santai", mati secara bawaan.
- Data permainan disimpan di browser. Untuk mengirimnya, isi `VITE_DATA_URL` saat build.

## Status terhadap PRD

Semua fitur Wajib sudah dibuat. Fitur Sebaiknya (kostum, tantangan harian, iklan dan toko) dan Nanti belum dibuat.

| Target | Status |
|---|---|
| Unduhan awal maksimal 10 MB | Sekitar 0,75 MB sampai bisa dimainkan |
| Warna apa pun maksimal 2 tekanan | Diuji dari semua keadaan tombol |
| Persentase cocok dengan yang terlihat | Diuji: selisih CPU dan GPU di bawah 1,5 poin |
| Setiap level bisa ditamatkan | Bot menamatkan semuanya dengan Pistol Cat dalam 2,5–6 menit |
| Level tetap bisa diselesaikan saat offline | Diuji di Chromium |
| 30 fps di perangkat minimum, 60 fps di laptop menengah | **Belum diukur.** Perlu HP RAM 4 GB dan laptop sungguhan |
| Firefox dan Safari | **Belum diuji** |
| Tutorial 80%, retensi, lama sesi | **Belum diukur.** Perlu penguji manusia |
