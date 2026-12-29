# Sawit Tycoon: Mutation Island

Gim Roblox: tanam sawit, siram, panen tandan, jual, dan berburu buah mutasi. Cakupannya MVP dari PRD (bagian 14): satu pulau, 6 kebun, 3 bibit, 5 mutasi, 3 upgrade, simpan data, tutorial, dan UI ponsel.

## Membuka di Rustudio (Android)

1. Unduh `dist/SawitTycoon.rbxl` ke HP. Kode, peta, dan pencahayaan sudah ada di dalamnya.
2. Di Rustudio, buka berkas itu lewat **File > Open**, lalu tekan Play.

Cara lain, dari Baseplate baru yang **kosong**: nyalakan Allow HTTP Requests, jalankan isi `dist/pasang.luau` di Command Bar, lalu matikan lagi Allow HTTP Requests (gim ini tidak membutuhkannya). Matikan juga **Workspace > StreamingEnabled** supaya pulau di cakrawala selalu terlihat, dan simpan place-nya.

## Sebelum diterbitkan

- **Server Size: 6 pemain.** Hanya ada 6 kebun; pemain ketujuh dikeluarkan dengan pesan "server penuh".
- **Enable Studio Access to API Services** bila ingin menguji simpan data dari Studio. Tanpa itu, progres di Studio hanya sementara dan gim memberi tahu.
- Musik belum ada. Isi `MusicId` di `src/shared/Config/Audio.luau` dengan audio milik Anda; pengatur volumenya muncul sendiri.
- Panel developer aktif di Studio. Di gim publik hanya untuk UserId yang ditulis di `Config/Debug.luau` (sekarang kosong).

## Mengubah isi gim

| Yang diubah | Berkas di `src/shared/Config` |
|---|---|
| Harga, waktu tumbuh, hasil bibit | `Seeds.luau` |
| Peluang, pengali harga, tampilan mutasi | `Mutations.luau` |
| Harga dan syarat upgrade | `Upgrades.luau` |
| Pupuk | `Fertilizers.luau` |
| Modal awal, XP, hadiah Codex, Meter Mutasi | `Economy.luau` |
| Letak kebun, ukuran pulau | `World.luau` |

Teks Indonesia dan Inggris ada di `src/shared/Strings.luau`. Peta dibuat oleh `src/server/Services/MapBuilder.luau`; setelah peta tersimpan di place, Anda juga bisa mengeditnya langsung dengan tangan.

## Untuk pengembang

```
node tools/bundle.mjs               # perbarui dist/bundle.json
rojo build -o dist/SawitTycoon.rbxlx && lune run tools/place.luau   # perbarui dist/SawitTycoon.rbxl
lune run tests/run.luau             # uji otomatis
lune run tests/ekonomi.luau 4 8     # simulasi 4 jam bermain, 8 robot
```

Uji memakai mesin Roblox tiruan (`tests/engine.luau`), jadi tidak menggantikan uji di perangkat asli.
Angka lengkap dan hasil simulasi: [docs/keseimbangan.md](docs/keseimbangan.md).
