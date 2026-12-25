# Laporan audit dan cakupan PRD

## Audit proyek awal
- Repositori berisi dua game web 2D (`/` Stone Mining dan `/tembak-warna`). Tidak ada proyek 3D, model, atau kode Unreal.
- Keputusan: game ini dibuat di folder baru `guru-honorer/`. Tidak ada berkas lama yang diubah atau dihapus.
- PRD tidak berisi berkas aset, jadi semua model, tekstur, animasi, dan audio dibuat dari nol.

## Mengapa Godot, bukan Unreal Engine 5
PRD meminta UE5. Di lingkungan pengerjaan ini UE5 tidak bisa dipasang: akses ke repositori Epic ditolak,
citra kontainer Epic menolak unduhan tanpa akun, dan mesin tidak punya GPU. Tanpa itu, proyek UE5 hanya bisa
ditulis tanpa pernah dijalankan. Karena itu game dibangun di Godot 4.6.3, supaya setiap fitur bisa diuji
dan menghasilkan APK sungguhan.

Yang bisa dibawa bila pindah ke UE5: model glTF dan skrip Blender, animasi (`assets/char/anims.json`), tekstur,
peta cahaya, serta semua data cerita, misi, jadwal, dan adegan di `data/`. Kode GDScript harus ditulis ulang.

## Cakupan PRD: wajib untuk vertical slice (bagian 24.1)
| Persyaratan | Keadaan |
|---|---|
| Protagonis pria atau wanita | Selesai. Warna kulit, 3 rambut per gender, kerudung atau peci, kacamata, 3 pakaian |
| Area sekolah yang bisa dijelajahi | Selesai. Kelas, kantor, perpustakaan, kantin, toilet, parkir, lapangan |
| Satu kelas dan satu sesi mengajar penuh | Selesai. 7 tahap, 9 aktivitas mapel yang berbeda |
| Minimal 3 guru dan 6 murid | Selesai. 3 guru, 1 tata usaha, 1 penjaga, 2 warga, 10 murid |
| Dialog kontekstual | Selesai. Bercabang menurut hari, misi, relasi, dan pilihan |
| Satu hari sekolah dengan kalender | Selesai. 3 hari cerita, lalu hari biasa tanpa batas |
| Honor dan pengeluaran | Selesai. Honor tertunda, tagihan, belanja, pembukuan |
| 1 misi utama dan 1 sampingan | Selesai. 3 bab utama, 2 sampingan |
| 1 cinematic | Selesai. 7 adegan cerita dan kredit |
| Simpan dan muat | Selesai. 3 slot, simpan otomatis, cadangan, deteksi berkas rusak |

## Sebagian dikerjakan
| Bagian | Yang ada | Yang belum |
|---|---|---|
| Akhir cerita (PRD: 5) | Sad, Hope, Resignation | Achievement, Legacy |
| Mata pelajaran | 9 mapel bisa dimainkan, 3 topik dan 1 aktivitas utama per mapel | Kurikulum penuh, praktik lapangan |
| Desa | Jalan desa, warung, musala, rumah warga, kebun, dermaga | Interior rumah warga, wilayah lain |
| Suara | Musik, suasana, efek; mulut bergerak mengikuti teks | Sulih suara |
| Platform | APK Android | Windows diuji, iOS |

## Sengaja ditunda (bagian 24.2)
Dunia terbuka besar, puluhan NPC, simpanan awan, sulih suara penuh, dan semua akhir cerita.

## Versi 0.2.0
Audit, temuan, dan perubahan versi ini ada di [AUDIT.md](AUDIT.md). Hasil ujinya ada di [QA.md](QA.md).
