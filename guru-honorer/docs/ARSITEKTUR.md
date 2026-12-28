# Arsitektur

## Lapisan
| Folder | Isi |
|---|---|
| `src/core` | `Game` (keadaan, simpanan, ekonomi, relasi, misi), `Setelan`, `Dialog`, material |
| `src/world` | `Dunia` (menyusun peta dari data), `Langit` (matahari, cuaca, pencahayaan) |
| `src/char`, `src/npc` | `Tokoh` (ekspresi, keadaan), `Animasi` (pohon animasi), `Raga` (IK kaki dan tangan, condong badan, arah pandang), `Pemain`, `Npc` (jadwal, rute) |
| `src/edu` | `Sesi` (alur pelajaran), `Aktivitas` (9 permainan mapel) |
| `src/econ` | `Meja` (bahan ajar, belanja, jurnal, berkas, malam, ringkasan) |
| `src/cinematic` | `Sinema` (memutar adegan dari data) |
| `src/ui`, `src/audio` | HUD, menu, ponsel, percakapan, suara |
| `src/utama.gd` | Pengarah: waktu, interaksi, pergantian hari, akhir cerita |

Isi cerita tidak ditulis di kode. Naskah ada di `data/dialog/*.txt`, sedangkan misi, mapel, jadwal NPC, adegan,
dan peta ada di `data/*.json`.

## Format dialog
```
# syahrani.keputusan
syahrani(ragu): Jadi, bagaimana, {sapa} {nama}?
> Saya bertahan, Pak. {flag:bertahan;rel.syahrani:+6} -> .bertahan
@ misi:hari3:4; waktu:10
```
`#` nama bagian, `(mood,animasi)`, `>` pilihan dengan akibat dan tujuan, `@` perintah.

## Pipeline aset
1. `blender/chargen.py` membuat 19 karakter (anatomi dasar MakeHuman CC0; pakaian, rambut, tekstur, dan ekspresi asli).
   Tubuh di bawah pakaian tidak dibuat atau diekspor.
2. `blender/anims.py`, lalu `tools/build_anims.gd`: satu pustaka animasi untuk rig 44 tulang bersama.
   `blender/gerak.py` memindahkan rekaman gerak ke rig ini; sumber dan syaratnya ada di dokumen lisensi.
3. `blender/kit.py`, `buildings.py`, `props.py`, `paint_env.py`: bangunan, properti, tekstur PBR, dan
   cahaya pantul yang dipanggang dengan Cycles.
4. `blender/world.py` menyusun peta, simpul jalan, dan tabrakan. Setelah itu jalankan `tools/buat_npc.py` dan `tools/buat_sinema.py`.
5. `tools/buat_audio.py` menyintesis semua musik dan efek. `tools/buat_ikon.py` membuat ikon aplikasi, dan
   `tools/buat_ikon.gd` membuat lembar ikon antarmuka `assets/ui/ikon.png`.

## Pencahayaan
Cahaya langit dan pantulan dihitung di shader (`assets/shaders/cahaya.gdshaderinc`) dari variabel global yang
diubah `Langit` sepanjang hari. Ruangan memakai peta GI yang dipanggang. Cara ini murah untuk ponsel dan sama
di Vulkan maupun OpenGL. Renderer OpenGL menganggap `ALBEDO` dan `EMISSION` masih sRGB, jadi semua shader mengubah
hasilnya lewat makro `KELUAR`. Shader tidak memakai variabel per objek, karena batasnya mudah terlampaui di OpenGL.

Android memakai OpenGL ES 3 (`rendering_method.mobile`), bukan Vulkan. Renderer Vulkan Godot bergantung pada driver
GPU ponsel dan punya laporan layar hitam atau crash yang masih terbuka di Adreno dan Mali. Di OpenGL ponsel, MSAA,
glow, dan penyesuaian warna dibatasi menurut GPU (`Setelan.msaa_boleh()` dan `rapuh()`).

**Mode aman.** `Setelan.mulai_muat()` menaruh tanda di `user://memuat.txt`, dan tanda itu dihapus setelah menu judul
tergambar. Bila tanda masih ada saat aplikasi dibuka, atau gambar 3D ternyata polos, permainan memakai preset
paling ringan. GPU, RAM, dan renderer yang dipakai tertulis di Pengaturan, tab Grafis dan Performa.

## Optimisasi
- Properti sederhana digabung menjadi satu mesh per material di tiap petak 60 m. Benda yang rumit tetap `MultiMesh` agar
  LOD-nya jalan. Pohon jauh diganti versi ringan yang juga digabung (`visibility_parent`).
- Bayangan bangunan memakai satu mesh khusus tanpa pembagian material.
- Semua ikon antarmuka diambil dari satu lembar gambar, jadi HUD cukup 51 draw call, sebelumnya 185.
- Animasi NPC diperbarui lebih jarang pada jarak di atas 14 m dan 30 m. Ekspresi berhenti pada jarak 26 m.
- Tekstur ETC2 untuk ponsel, dalam beberapa tingkat ukuran.
- `Setelan` punya lima preset, Kustom, dan 15 setelan. Saran awal dihitung dari GPU, RAM, dan jumlah inti. Di Android, RAM
  dibaca lewat Java karena Godot tidak melaporkannya. Deteksi Otomatis mengukur FPS nyata pada adegan yang sedang tampil.
- Setelan yang mengubah shader atau tekstur diterapkan bertahap oleh `Utama._terapkan_grafis()`, di balik `TutupBeku`,
  yaitu gambar layar terakhir yang dibekukan, supaya layar tidak menjadi hitam.

## Simpanan
Ditulis ke berkas sementara, dibaca ulang, lalu menggantikan yang lama. Simpanan sebelumnya menjadi cadangan.
Isi diberi sidik MD5. Bila berkas rusak, cadangan dimuat.

## Pindah ke mesin atau platform lain
- **UE5**: impor `assets/**/*.glb`, buat `Data Table` dari `data/*.json`, lalu tulis ulang lapisan `src/`.
- **iOS**: buka proyek di Mac dengan Xcode dan akun pengembang Apple, tambahkan preset iOS, lalu ekspor.
- **Windows**: preset `Windows` di `export_presets.cfg` menghasilkan satu berkas exe 64-bit berisi semua data. Vulkan dipakai lebih dulu, lalu Direct3D 12, lalu OpenGL.
