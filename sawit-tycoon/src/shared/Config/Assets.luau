--!strict
-- Semua ID aset unggahan ada di satu tempat. Kosong = game memakai pengganti bawaan Roblox,
-- jadi tidak ada yang rusak bila belum diisi. Cara mengisi: docs/aset.md
--
-- Isi hanya dengan aset milik Anda sendiri atau yang Anda punya izinnya.
-- Contoh: Hujan = "rbxassetid://1234567890"

local Assets = {
	Sounds = {
		Musik = "",
		Hujan = "", -- suara hujan berulang (media/suara/hujan.ogg)
		Angin = "", -- angin dan daun (media/suara/angin.ogg)
		Serangga = "", -- jangkrik malam (media/suara/serangga.ogg)
		Burung = "", -- burung pagi (media/suara/burung.ogg)
		Mesin = "", -- mesin kendaraan berulang (media/suara/mesin.ogg)
		Klakson = "", -- klakson pendek (media/suara/klakson.ogg)
	} :: { [string]: string },

	-- Animasi bawaan Roblox untuk R15 (dipakai skrip Animate standar). Boleh diganti animasi sendiri.
	Animations = {
		Idle = "rbxassetid://507766388",
		Walk = "rbxassetid://507777826",
		Run = "rbxassetid://507767714",
		Sit = "rbxassetid://2506281703",
		Wave = "rbxassetid://507770239",
		Point = "rbxassetid://507770453",
		Laugh = "rbxassetid://507770818",
		Cheer = "rbxassetid://507770677",
	} :: { [string]: string },

	-- Mesh pohon buatan sendiri (MeshPart). Kosong = mesh dirakit otomatis saat server mulai.
	Meshes = {
		Pelepah = "",
		Tandan = "",
		Batang = "",
	} :: { [string]: string },
}

return Assets
