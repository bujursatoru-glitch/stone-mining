# Angka dan keseimbangan

Semua angka dibaca dari `src/shared/Config`. Tabel ini ringkasannya.

## Mutasi

Diundi server setiap satu pohon berbuah.

| Mutasi | Kelangkaan | Peluang dasar | Harga | Hadiah Codex (panen ke-1 / 10 / 50) |
|---|---|---|---|---|
| Normal | Umum | 88,4% | x1 | - |
| Golden | Tidak umum | 8% | x1,8 | 20 rb / 90 rb / 400 rb |
| Crystal | Langka | 2,5% | x3 | 80 rb / 400 rb / 2 jt |
| Flame | Epik | 0,8% | x4,5 | 300 rb / 1,5 jt / 7,5 jt |
| Toxic | Legendaris | 0,25% | x7 | 1 jt / 5 jt / 25 jt |

**Keberuntungan** mengalikan peluang semua mutasi, paling tinggi **x2,5**. Sumbernya:

- bibit Unggul +10%, Tenera +25%
- tiap level pohon +5% (maksimal +20%)
- pohon sehat (80 ke atas) +10%
- Pupuk Mutasi +75% untuk satu kali berbuah

**Meter Mutasi**: setelah 30 buah Normal berturut-turut, buah berikutnya pasti bermutasi. Jenisnya tetap acak menurut peluang di atas, dan itu tertulis di Codex.

## Bibit

| Bibit | Harga | Level | Per tandan | Tumbuh | Panen tiap | Tandan dasar |
|---|---|---|---|---|---|---|
| Dura | 8.000 | 1 | 2.500 | 42 dtk | 32 dtk | 2 |
| Unggul | 90.000 | 5 | 6.000 | 80 dtk | 42 dtk | 3 |
| Tenera | 600.000 | 12 | 13.000 | 140 dtk | 55 dtk | 4 |

Pohon sehat memberi +1 tandan. Pohon tidak pernah mati, dan buah matang tidak busuk.

## Kecepatan progres

Hasil `tests/ekonomi.luau`: 8 robot dengan keberuntungan berbeda, bermain 4 jam lewat perintah server yang asli, dengan waktu jalan kaki.

| Tonggak | Tercepat | Terlama |
|---|---|---|
| Panen pertama | 0:35 | 0:35 |
| Upgrade pertama | 0:48 | 1:49 |
| Level 5 (Unggul terbuka) | 6:34 | 7:49 |
| Level 10 | 20:17 | 21:46 |
| Semua upgrade selesai | 2:35:48 | 2:43:59 |
| Toxic pertama | 12:42 | 59:17 |

Robot tidak pernah berhenti atau salah langkah, jadi pemain sungguhan akan lebih lambat. Angka ini belum diuji dengan pemain sungguhan.
