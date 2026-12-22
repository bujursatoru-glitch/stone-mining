# Tembak Warna

Game tembak cat 3D orang ketiga di browser. Racik merah, kuning, dan biru, cocokkan simbol musuh, dan kembalikan warna
kota. 12 level, 3 dunia, 3 bos. Dibuat dari PRD "Tembak Warna" (22 Des 2026). Folder ini berdiri sendiri dan tidak
memakai kode Stone Mining.

Main langsung: https://bujursatoru-glitch.github.io/stone-mining/tembak-warna/

## Menjalankan

```bash
npm install
npm run dev        # http://localhost:5173, sumbernya src/index.html
npm run build      # hasil statis di dist/, bisa ditaruh di folder mana pun pada CDN
npm test           # aturan main, animasi pada tulang sungguhan, dan bot yang menamatkan tutorial + 12 level
npm run pasang     # build, lalu salin ke folder ini untuk GitHub Pages
npm run e2e        # setelah pasang: Chromium dengan papan ketik, mouse, dan sentuhan sungguhan (butuh Playwright)
```

### GitHub Pages

Pages menyajikan branch `main` apa adanya, tanpa proses build. Karena itu `index.html`, `assets/`, dan `lisensi.txt` di
folder ini adalah hasil jadi. Jangan disunting langsung: ubah `src/`, jalankan `npm run pasang`, lalu commit. Uji e2e
gagal kalau salinan ini tertinggal dari build. Salinan Pages juga memakai Content-Security-Policy yang hanya mengizinkan
berkas dari folder ini.

## Kontrol

| | Laptop | HP (mendatar) |
|---|---|---|
| Gerak | WASD atau panah | Joystick kiri |
| Lari cepat | Shift sambil maju | Dorong joystick jauh ke depan |
| Lompat | Spasi | Tombol panah atas |
| Berguling, kebal sesaat | C atau klik kanan | Tombol panah melingkar |
| Sapuan kuas jarak dekat | F | Tombol kuas |
| Bidik | Mouse | Geser sisi kanan |
| Tembak | Klik kiri, Enter, atau J | Otomatis saat warnanya cocok, atau tombol tembak |
| Racik | 1, 2, 3 | Tiga tombol cat |
| Ganti senjata | Q, E, roda mouse | Tombol senjata |
| Jeda | Esc atau P | Tombol jeda |

## Struktur

- `src/sim`: aturan main tanpa DOM dan tanpa Three.js. Langkah tetap 60 Hz, jadi bot dan tes memakai kode yang sama dengan pemain.
- `src/data`: peta ASCII, gelombang musuh, bos tiap level, dan pakaian (`looks.ts`). Arti huruf peta ada di `src/sim/level.ts`.
- `src/view`: gambar Three.js. `paint-gpu.ts` menulis masker cat, `materials.ts` menampilkannya, `themes/` berisi hiasan tiap dunia, `life.ts` burung, ngengat, dan uap.
- `src/view/kit.ts`, `models.ts`, `rona-shape.ts`: semua karakter dirakit dari balok dan digambar sebagai satu mesh bertulang. Tiap musuh harus tetap dikenali dari siluetnya.
- `src/view/rona.ts`, `creatures.ts`, `anim/`: animasi, lihat di bawah.
- `src/demo.ts`: adegan layar judul dan Lemari, memakai simulasi yang sama dengan permainan.
- `src/ui`, `src/audio`, `src/platform`: HUD dan menu, musik sintetis, input, simpanan, dan data permainan.

Cat dihitung dua kali dengan rumus yang sama (`splatDist` di `src/sim/paint.ts`): kisi 0,5 m di CPU untuk persentase, dan
masker 1024² per area di GPU untuk gambar. Ubah keduanya bersamaan.

### Animasi

Tidak ada klip animasi. Pose dihitung tiap gambar dari keadaan simulasi, jadi gerak tidak pernah mendahului aturan main.

- Dua state machine berjalan bersama: `body` (diam, jalan, lari, lari cepat, lompat, jatuh, mendarat, berguling, kalah, menang) dan `arms` (siaga, bidik, tembak, isi ulang, ganti senjata, sapuan). Lengan tidak pernah menghentikan kaki.
- `RANK` menentukan prioritas `body`. Kalah dan menang selalu menang.
- `anim/gait.ts` menancapkan telapak di dunia dan melangkah saat badan sudah terlalu jauh. `anim/motion.ts` menekuk lutut dan siku ke titik itu, dan berisi pegas untuk topi, rambut, baju, dan recoil.
- Musuh di luar pandangan dianimasikan lebih jarang. Setelah dibuat, animator tidak mengalokasikan objek baru.

## Keputusan yang tidak tertulis di PRD

- Persentase hanya menghitung lantai yang bisa diinjak. Dinding ikut berwarna tetapi tidak dihitung.
- Setelah kalah, cat di area itu tetap ada, jadi percobaan berikutnya lebih ringan.
- Tembak otomatis di HP hanya aktif jika warnanya cocok. Kalau tidak, sekadar melihat musuh akan membuatnya kebal.
- Musuh yang kebal menolak semua warna selama 3 detik, termasuk warna yang benar.
- Tangki kosong terisi sedikit demi sedikit di lantai abu-abu, supaya pemain tidak buntu.
- Waktu melambat saat meracik (cadangan di tabel risiko PRD) sudah ada sebagai "Racik santai", mati secara bawaan.
- Data permainan disimpan di browser. Untuk mengirimnya, isi `VITE_DATA_URL` saat build.

## Status terhadap PRD

Semua fitur Wajib sudah dibuat, ditambah kostum. Kostum didapat dari tiga tetes di setiap level, bukan dibeli.
Tantangan harian, iklan, toko, dan fitur Nanti belum dibuat.

| Target | Status |
|---|---|
| Unduhan awal maksimal 10 MB | Sekitar 0,85 MB sampai bisa dimainkan |
| Warna apa pun maksimal 2 tekanan | Diuji dari semua keadaan tombol |
| Persentase cocok dengan yang terlihat | Diuji: selisih CPU dan GPU di bawah 1,5 poin |
| Setiap level bisa ditamatkan | Bot menamatkan semuanya dengan Pistol Cat dalam 2,5–6 menit |
| Level tetap bisa diselesaikan saat offline | Diuji di Chromium |
| 30 fps di perangkat minimum, 60 fps di laptop menengah | **Belum diukur.** Perlu HP RAM 4 GB dan laptop sungguhan |
| Firefox dan Safari | **Belum diuji** |
| Telapak kaki tidak meluncur | Diuji: pada kecepatan tetap di bawah 0,02 m/s, dari 30 sampai 144 gambar per detik |
| Tutorial 80%, retensi, lama sesi | **Belum diukur.** Perlu penguji manusia |
