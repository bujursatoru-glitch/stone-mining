# Mutasi Monster (Roblox)

Pemain bermutasi jadi monster lalu bertarung. Empat monster orisinal, combat divalidasi server, animasi prosedural.
Buka `MutasiMonster.rbxl` di Roblox Studio lalu tekan Play.

| Monster | Peran | Q | E | R (amarah penuh) |
|---|---|---|---|---|
| RAKSUR | Pembunuh | Terkam Bayang | Cakar Rantai | Malam Bertaring |
| KALARAK | Pengendali | Jerat Urat | Pusaran Tombak | Liang Tombak |
| GERGAS | Penghancur | Gada Jatuh | Retakan Bara | Rusuk Meledak |
| BOROKH | Penyintas | Muntahan Wabah | Usus Penghisap | Wabah Besar |

Kontrol PC: klik serang, Q/E/R jurus, F tangkis, Shift hindar, G mutasi/kembali. HP: tombol di layar.

- `src/shared/Config.luau` angka umum (PvP, jumlah monster liar, dll.) · `src/shared/Monsters.luau` status tiap monster
- `build/` perakit model & arena: `lune run build/bake.luau`, lalu `rojo build -o MutasiMonster.rbxl`
