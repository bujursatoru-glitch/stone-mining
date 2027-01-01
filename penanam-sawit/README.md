# Aku Sang Penanam Sawit

Dibuat dan dikembangkan oleh **Samsuri Al Aziz**.

Dunia terbuka 2D pixel art tentang kehidupan di Kalimantan Timur. Mulai dengan lima pohon warisan di Desa Sotek, lalu
berkebun, bekerja, membantu warga, menyelidiki perkara, dan ikut menentukan arah desa. Dibuat dengan Godot 4.8 dan
GDScript, berbahasa Indonesia dan Inggris, dan bisa dimainkan tanpa internet.

Ceritanya fiksi. Nama sekolah, lembaga, dan tokoh publik hanya dipakai sebagai unsur cerita: bangunannya bukan replika
resmi, kunjungan presiden di dalamnya bukan peristiwa nyata dan bukan dukungan politik, dan nilai pajaknya hanya mekanik
permainan. Keterangan tentang dunia nyata selalu muncul di kotak terpisah berjudul "Fakta di dunia nyata".
Reza Auditore, Ladesh Gimank, dan semua tokoh Semesta Meme adalah tokoh parodi rekaan: rupa dan dialognya karangan, dan tidak ada
kreator yang terlibat atau mendukung permainan ini.

Permainan ini mendatar. Di Android layarnya terkunci landscape, dan di peramban ponsel yang tegak muncul ajakan memutar ponsel.

## Memainkan

| | |
|---|---|
| Peramban, HP maupun laptop | `https://bujursatoru-glitch.github.io/stone-mining/penanam-sawit/`, aktif setelah folder ini ada di branch `main`. Setelah kunjungan pertama tetap jalan tanpa internet. |
| Android, Windows, Linux | Ekspor sendiri dengan perintah di bawah. Berkas jadinya tidak disimpan di repo karena besar. |

| | Laptop | HP |
|---|---|---|
| Berjalan | WASD atau panah | Analog kiri |
| Berlari | Ketuk arah dua kali lalu tahan, atau Shift | Tombol lari: ketuk untuk menyalakan, tahan untuk sebentar |
| Bicara, buka pintu, baca papan | E | Tombol interaksi |
| Pakai alat, klakson | Spasi | Tombol aksi. Tahan untuk memilih alat |
| Naik dan turun kendaraan | F | Tombol kendaraan |
| Pilih alat | 1 sampai 8, atau Q | Tahan tombol aksi |
| Tas, HP, peta, misi, SAWITDEX | I, H, M, J, K | Tombol tas, gambar HP, peta kecil, tombol misi, menu |
| Menu dan jeda | Esc | Tombol roda gigi |

Klik tetikus hanya untuk antarmuka dan benda yang bisa dipakai; mengeklik tanah tidak menggerakkan karakter. Permainan
baru dibuka dengan latihan empat belas langkah bersama Pak Tani. Petunjuknya mengikuti perangkat, dan bisa dilewati atau diulang
dari halaman Cara bermain.

Pengaturan dibagi empat: Suara, Gambar, Kontrol, dan Kenyamanan. Di dalamnya ada volume terpisah, mutu hemat sampai tinggi beserta
rincian bayangan, tanah, efek, tanaman, keramaian, ketajaman, dan jarak pandang, batas 30/60 FPS, tombol papan ketik, letak dan
ukuran tombol sentuh yang bisa digeser sendiri, mode kidal, kontras tinggi, dan ukuran teks. Mutu otomatis mengurangi partikel dan
bayangan di perangkat yang berat, lalu mengunci 30 FPS kalau masih kurang.

## Isi permainan

- **Kebun**: tanam, siram, pupuk, sabit, semprot, panen, dan peremajaan pada 118 titik di lima lahan. Bibit yang dirawat berbuah sekitar hari ketiga, dan pohon yang siap panen diberi tanda di dunia, di layar, dan di halaman Kebun. Sebelas mutasi dari Uncommon sampai Ultimate yang bisa bergabung, mutu tanah, bedengan sayur, memancing, dan enam jenis ternak.
- **Peta**: 416 petak lebarnya, tersambung tanpa layar muat: Desa Sotek, kota Etam, kebun rakyat dan kebun besar, pabrik, tambang, ladang minyak, pantai, hutan lindung, sungai, kampung nelayan, dan pelabuhan. 163 bangunan, 249 tempat bernama. Kopdes digambar menurut foto acuan.
- **Waktu dan musim**: jam sampai tahun, kemarau, peralihan, hujan, dan cuaca ekstrem yang mengubah jalan, sungai, tanaman, dan kegiatan warga. Kurang tidur ada akibatnya, dan tidur tidak bisa dipakai melompati waktu terus-menerus.
- **Warga**: 177 warga dan 24 tokoh dengan jadwal, pekerjaan, watak, kebutuhan, suasana hati, ingatan, dan 382 percakapan di antara mereka sendiri. Mereka memilih kegiatan menurut keadaannya, bertengkar dan berbaikan, serta menyebarkan kabar yang benar, kabar basi, dan salah paham. Mereka juga bisa diajak bicara bebas dengan mengetik: sekitar 30 maksud dikenali, dan jawabannya hanya dari hal yang benar-benar mereka tahu. Semuanya berjalan di perangkat, tanpa layanan AI dari luar.
- **Dramok Reza & Ladesh**: dua sahabat di rumah kembar dengan 41 adegan komedi bercabang (16 keseharian, 17 dramok, 8 rahasia). Keduanya berjalan, bertemu, salah paham, berdebat, tertawa, dan berbaikan sendiri menurut tempat, jam, cuaca, suasana hati, dan penontonnya. Pemain bisa menonton, menjadi wasit, melerai, menghibur, memancing reaksi, dan mengumpulkan adegannya.
- **Drama antarwarga**: 22 adegan salah paham, warung, jalan desa, perkebunan, rumah, dan pasar yang dimainkan warga mana pun yang cocok watak dan hubungannya. Perselisihan membekas berhari-hari, mengubah sapaan dan kabar yang beredar, lalu selesai dengan berbaikan, dengan atau tanpa bantuan pemain.
- **Semesta Meme**: Spadermen Kampung yang jaringnya selalu kurang panjang, Cimol si monyet dengan boneka percanya, Arang si kucing hitam yang bertepuk tangan, dan acara cari jodoh Kebun Jodoh yang pesertanya buah. Semuanya tokoh rancangan sendiri dengan 27 adegan di dunia, jadwal tempat, dan halaman koleksi.
- **Kejadian kecil**: anak yang diejek menangis lalu kembali bersama orang tuanya, orang tersandung, pusing, terserempet, dan mogok. Pemain bisa menolong, mengabaikan, atau ikut kena akibatnya.
- **Tubuh pemain**: lapar, haus, kotor, lelah, dan sakit, dengan gerak makan, minum, mandi, dan mencuci tangan. Kopi Senja untuk makan dan nongkrong, Laundry Lisya milik Tante Lisya untuk baju kotor.
- **Lemari**: 14 setelan, 6 aksesori, dan 8 gaya. Delapan setelan bertema presiden adalah karakter fiksi bergaya parodi yang ditawarkan kalau nama petaninya cocok, selalu dengan pratinjau dan persetujuan.
- **Cahaya dan cuaca**: fajar sampai jam biru, bayangan lembut yang mengikuti matahari, mendung sebelum hujan, dan jalan yang tetap basah sesudahnya.
- **Dunia yang berjalan sendiri**: sepuluh peristiwa harian dan sebelas acara gagasan warga (pernikahan, ulang tahun, temu petani, laga bola, promo pasar, dan lainnya) terjadi walau pemain diam. Semua punya sebab, orang, akibat, dan riwayat. Warga berteduh, minum, memeriksa kebun, dan menutup dagangan menurut cuaca.
- **Handphone**: kontak, pesan, peta, uang, berita, kalender, cuaca, kamera, misi, dan TokTok: media sosial luring berisi video buatan warga, tempat pemain mengunggah, menyukai, mengomentari, dan mencari pengikut.
- **Sebelas tokoh khusus**: Vina, Tio, Afan, Reza, Ariski, Bian, Riski Aditiya, Geral, Haqi, Bayu, dan Iky, masing-masing dengan cerita utama, sampingan, hubungan, acara, dan harian.
- **Lembaga**: SDN 005, SMPN 7, dan SMAN 10 Penajam, dapur dan mobil MBG, Kopdes Merah Putih, puskesmas, rumah sakit, polisi, dan pemadam kebakaran.
- **Pekerjaan**: 33 pekerjaan sampingan dengan sembilan jenis permainan kecil, upah, dan tingkat pengalaman.
- **Kejadian**: kebakaran, banjir, kecelakaan, jalan rusak, listrik padam, pohon tumbang, dan longsor yang punya penyebab, penanganan, akibat, dan pemulihan. Penyelidikan pencurian TBS, laporan dana yang tidak cocok, dan pembalakan.
- **Kehidupan bersama**: 40 acara, dari gotong royong, bazar malam, aksi damai, dan musyawarah sampai kunjungan presiden dalam cerita.
- **Kendaraan**: sembilan milik pemain, serta angkot, bus sekolah, mobil MBG, ambulans, mobil dan motor polisi, pemadam, truk, dan perahu yang benar-benar berjalan. Mobil dan motor warga punya sopir, muatan, pelanggan, dan rute yang berganti tiap hari, dan sopirnya bisa diajak bicara. Angkot, bus, dan ojek bisa ditumpangi.
- **Usaha**: harga yang rinciannya bisa dibaca, kontrak, pekerja, bangunan, izin, buku kas, properti, modal usaha, dan pajak rekaan. Pinjaman menuliskan bunga dan jumlah kembali sejak awal, dibatasi, dan tidak bisa menggulung.
- **Cerita**: 22 misi, 54 cerita bercabang, dan 20 keputusan yang akibatnya bisa datang berhari-hari kemudian. Melanggar hukum tidak pernah lebih menguntungkan.

## Mengembangkan

Butuh Godot 4.8 beserta templat ekspornya. Uji peramban butuh Node dan Playwright.

```bash
godot --path game                  # buka dan mainkan
tools/uji.sh                       # semua uji tanpa layar, berjalan bersamaan, belasan menit
tools/uji.sh uji alur:awal         # hanya sebagian
tools/bangun_web.sh                # ekspor web ke folder ini
node tools/e2e.mjs keluaran/       # setelah ekspor web: Chromium dengan papan ketik, mouse, sentuhan, dan mode luring

godot --headless --path game --export-release Windows PenanamSawit.exe
godot --headless --path game --export-release Linux PenanamSawit.x86_64
GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/letak/kunci-rilis.keystore GODOT_ANDROID_KEYSTORE_RELEASE_USER=penanamsawit \
GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=... tools/bangun_android.sh PenanamSawit.apk
```

APK yang dibagikan harus selalu memakai kunci rilis yang sama (`CN=Samsuri Al Aziz`, SHA-256 `09cfd3cb…e8faf5`). Kuncinya dipegang pemilik permainan dan tidak pernah masuk repositori.
`bangun_android.sh` menolak kunci uji. Izin aplikasinya hanya getar. Naikkan `version/code` di `game/export_presets.cfg` setiap kali merilis.

GitHub Pages menyajikan `main` apa adanya, jadi `index.*`, `sw.js`, dan `manifest.json` di folder ini adalah hasil jadi.
Jangan disunting langsung: ubah `game/` atau `tools/web/`, jalankan `tools/bangun_web.sh`, lalu commit.

| Folder | Isi |
|---|---|
| `game/data` | Semua angka dan teks: bibit, mutasi, harga, misi, tokoh, peta. `en.json` berisi terjemahan dengan teks Indonesia sebagai kuncinya |
| `game/sim` | Aturan permainan, tanpa tampilan |
| `game/world`, `game/ui` | Dunia yang terlihat dan antarmuka |
| `game/core` | Simpanan, pengaturan, suara, pemuat data |
| `game/tests` | Uji satuan, bot yang menamatkan cerita, alur lewat antarmuka, ukuran jendela, bahasa, laju, ketahanan |
| `tools/art`, `tools/audio` | Pembuat gambar dan suara dengan Python. Hasilnya sudah ada di `game/art` dan `game/audio` |

### Dramok dan Semesta Meme

Semua dramok dan meme diperankan tokoh di dunia permainan. Tidak ada video, rekaman suara orang, atau panggung terpisah. Satu mesin
memainkan semuanya:

| Berkas | Tugas |
|---|---|
| `world/panggung.gd` | Memainkan satu adegan langkah demi langkah: berjalan, gerak badan, hadap, ucapan, emosi, benda, bunyi, dan reaksi penonton. Semua langkahnya dijelaskan di kepala berkas |
| `world/duo.gd`, `sim/dramok.gd`, `data/dramok.json` | Reza dan Ladesh |
| `world/kampung.gd`, `sim/drama_warga.gd`, `data/dramok_warga.json` | Drama antarwarga. Tiap adegan menyebut pemicu, lokasi, peserta, kondisi awal, langkah, reaksi sekitar, penyelesaian, dan jedanya |
| `world/meme.gd`, `world/tokoh.gd`, `sim/meme_logic.gd`, `data/meme.json` | Semesta Meme: tokoh, jadwal tempat, adegan, dan boneka Cimol |
| `sim/sosial.gd`, `sim/batin.gd` | Hubungan antarwarga (baru kenal sampai saling percaya, tidak akur, berselisih) dan emosinya |
| `world/reaksi.gd` | Reaksi orang sekitar: tertawa, menahan tawa, bertepuk tangan, saling pandang, bingung |
| `world/celoteh.gd`, `ui/takarir.gd` | Suara bicara dari alunan alat musik tiruan, dan takarir di bawah layar |

Adegan baru cukup ditambahkan di berkas `data`. `tools/uji.sh kampung:naskah meme:naskah` memeriksa langkah, gerak, ikon, bunyi, benda,
dan terjemahannya, lalu uji adegannya memainkan setiap cabang sampai selesai.

Teks baru di kode ditulis `Db.t("teks Indonesia")` lalu ditambahkan ke `en.json`. `python3 tools/teks.py` menampilkan yang belum
diterjemahkan, dan uji akan gagal kalau ada yang lupa.

### Simpanan

Tiga slot, tersimpan saat tidur, tiap 90 detik, dan saat permainan ditutup. Berkas ditulis ke berkas sementara, dibaca
ulang, baru menggantikan yang lama. Versi sebelumnya disimpan sebagai cadangan, dan berkas rusak tidak pernah ditimpa
diam-diam. Simpanan dari versi mana pun sejak 1.0 dinaikkan ke bentuk baru saat dimuat, dan aslinya disalin dulu dengan akhiran
`.sebelum_migrasi`. Di peramban ada salinan di `localStorage` karena Godot menulis ke IndexedDB terlambat beberapa detik.

## Keputusan di luar PRD

- Satu hari 16 menit nyata, satu bulan 10 hari, petak 32 piksel.
- Nilai satu pohon dibatasi 5.000 kali, sama dengan contoh tertinggi di PRD. Kolektor membayar makin murah untuk mutasi yang sama supaya uang tidak meledak.
- Penghargaan diberikan panitia fiksi. Presiden Prabowo Subianto hanya muncul dalam satu acara kunjungan fiksi yang diberi keterangan demikian.
- Tidak ada fitur online (P3) dan tidak ada pembelian.

## Yang sudah dan belum diuji

Sudah: aturan permainan, simpanan rusak, migrasi dari simpanan versi 1.0 yang asli, cerita sampai tamat oleh bot dengan
tiga benih (bot juga mengambil keputusan dan merawat kendaraan), alur utama lewat antarmuka, delapan kendaraan yang
dikemudikan acak, semua jendela pada empat ukuran layar dan dua skala dalam dua bahasa, kebocoran memori, serta versi web
di Chromium dengan papan ketik, sentuhan beberapa jari, papan ketik ponsel, tidur, berkendara, dan tanpa internet.

Belum:

- **HP Android sungguhan**, termasuk target RAM 3 sampai 4 GB dan 60 FPS. APK baru diperiksa tanda tangan, orientasi, dan susunannya. Kode permainan butuh sekitar 1 ms per gambar di komputer uji, 3,2 ms dengan 200 warga di layar, tetapi beban kartu grafisnya belum terukur.
- **Windows**: berkasnya jadi, belum pernah dibuka di Windows.
- **Safari dan Firefox**.
- **Telinga manusia**: nada, panjang, dan kerasnya suara diukur dengan program, belum didengarkan.
- **Pemain sungguhan**: keseimbangan harga baru diuji oleh bot, yang tamat pada hari ke-52 sampai 58.

## Lisensi

Huruf Jersey 15 dan Atkinson Hyperlegible memakai SIL Open Font License 1.1. Godot Engine berlisensi MIT. Teks lengkapnya di `lisensi.txt`.
