# SAM — Built from imagination

Website portofolio Muhammad Samsuri Al Aziz (SAM). HTML, CSS, dan JavaScript murni: tidak ada proses build, tidak ada layanan luar. Semua pustaka dan huruf disimpan di folder ini.

## Mengisi yang masih kosong

Buka `config.js`:

| Bagian | Isi | Jika dikosongkan |
| --- | --- | --- |
| `CONTACT` | email, GitHub, WhatsApp, Instagram, TikTok, YouTube | Email, WhatsApp, Instagram tampil "Segera ditambahkan"; TikTok dan YouTube disembunyikan |
| `PROJECTS` | alamat tiap game | tombol "Mainkan game" diganti "Tautan game segera ditambahkan" |
| `SKILL_LEVEL` | angka 0–100, atau `null` | tidak ada grafik; tidak ada persentase yang dikarang |

Nama, deskripsi, dan teknologi proyek ada di `index.html`, bagian *Works*. Teks tambahan yang muncul setelah "View Project" ditekan ada di `<template>` pada proyek yang sama.

Untuk mengganti gambar proyek, timpa berkas di `assets/img/` dengan nama yang sama (rasio 16:10, WebP, lebar sekitar 1280 px). `sawit.webp` dan `guru-honorer.webp` masih ilustrasi sementara; setelah diganti, hapus juga kalimat "ilustrasi sementara" di `index.html`.

## Menjalankan di komputer

Modul JavaScript perlu server, jadi `index.html` tidak bisa dibuka langsung dari folder:

```
python3 -m http.server 8080
```

Lalu buka `http://localhost:8080/portfolio/` (dijalankan dari folder induk).

## Isi folder

```
index.html            seluruh teks dan struktur
style.css             warna, huruf, tata letak
script.js             urutan intro, scroll, dan penghubung ke panggung 3D
config.js             kontak, alamat proyek, data skill
assets/js/stage.js    kamera, adegan, tingkat kualitas
assets/js/swarm.js    kawanan kubus dan semua bentuknya
assets/js/chain.js    rantai logam
assets/js/parts.js    bintang krom, debu cahaya, kartu nama, efek kamera
assets/js/shapes.js   gambar piksel untuk logo, ikon skill, dan ikon proses
assets/js/ui.js       menu, kursor, detail proyek, transisi
assets/js/distort.js  distorsi gambar saat disentuh kursor
assets/vendor/        Three.js, GSAP, ScrollTrigger, SplitText, Lenis
```

Bentuk kubus digambar dengan teks di `shapes.js`. Mengubah titik dan huruf di sana langsung mengubah objek 3D-nya.

## Kualitas grafis

Tingkat dipilih otomatis dari memori dan prosesor, lalu diturunkan sendiri bila gerakannya berat. Pengunjung bisa memilih lewat "Grafis 3D" di menu atau kaki halaman. Untuk mencoba: `?q=high`, `?q=mid`, `?q=low`, atau `?gl=off` untuk tampilan tanpa WebGL.

## Pindah alamat

Jika situs dipindah ke domain lain, ganti alamat `https://bujursatoru-glitch.github.io/stone-mining/portfolio/` di bagian `<head>` pada `index.html`.

## Lisensi pustaka

Three.js dan Lenis: MIT. GSAP: lisensi standar GreenSock (gratis). Huruf Anybody dan Instrument Sans: SIL Open Font License. Salinannya ada di `assets/vendor/` dan `assets/fonts/`.
