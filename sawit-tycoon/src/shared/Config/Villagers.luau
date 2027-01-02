--!strict
-- Warga desa: siapa mereka, rupa, sifat, dan tempat kerjanya.
--   Home  : titik di depan tangga rumah; In = titik di dalam rumah (tempat tidur)
--   Work  : tempat kerja yang dikunjungi bergantian, lengkap dengan kegiatannya
--   Traits: Ramah | Ceria | Pendiam | Galak | Jenaka | Bijak -> memilih gaya bicara
-- Semua tokoh fiktif.

export type Spot = { At: Vector3, Look: Vector3, Do: string }
export type Outfit = {
	Skin: Color3, Shirt: Color3, Pants: Color3, Height: number, Width: number,
	Hat: string?, HatColor: Color3?, Hair: Color3?, Glasses: boolean?, Beard: Color3?, Sash: Color3?,
}
export type Villager = {
	Id: string, Name: string, Job: string, Trait: string, Speed: number,
	Home: Vector3, In: Vector3, Work: { Spot }, Likes: string, Outfit: Outfit,
}

local rgb, v3 = Color3.fromRGB, Vector3.new

local Villagers: { Villager } = {
	{
		Id = "Siti", Name = "Bu Siti", Job = "Pemilik warung", Trait = "Ceria", Speed = 8.5, Likes = "Dura",
		Home = v3(82, 0, -19), In = v3(82, 2.6, -38),
		Work = { { At = v3(33, 0, -33), Look = v3(0, 0, 1), Do = "Melayani" }, { At = v3(28.6, 0, -27.5), Look = v3(0, 0, -1), Do = "Menyapu" } },
		Outfit = { Skin = rgb(178, 126, 92), Shirt = rgb(152, 62, 84), Pants = rgb(78, 52, 66), Height = 0.94, Width = 1.06, Hat = "Kerudung", HatColor = rgb(196, 120, 132) },
	},
	{
		Id = "Harun", Name = "Pak Harun", Job = "Juru timbang", Trait = "Galak", Speed = 8, Likes = "Unggul",
		Home = v3(110, 0, -19), In = v3(110, 2.6, -38),
		Work = { { At = v3(36.5, 0, 27.6), Look = v3(-1, 0, -0.4), Do = "Mencatat" }, { At = v3(24, 0, 31), Look = v3(0, 0, 1), Do = "Mengangkat" } },
		Outfit = { Skin = rgb(150, 102, 72), Shirt = rgb(70, 92, 116), Pants = rgb(50, 48, 50), Height = 1.02, Width = 1.08, Hat = "Topi", HatColor = rgb(44, 74, 52), Beard = rgb(40, 34, 32) },
	},
	{
		Id = "Jali", Name = "Bang Jali", Job = "Montir", Trait = "Jenaka", Speed = 10, Likes = "Dura",
		Home = v3(142, 0, 19), In = v3(142, 2.6, 38),
		Work = { { At = v3(101, 0, 27), Look = v3(0, 0, 1), Do = "Memperbaiki" }, { At = v3(92, 0, 25), Look = v3(0, 0, -1), Do = "Berdiri" } },
		Outfit = { Skin = rgb(140, 94, 64), Shirt = rgb(42, 58, 92), Pants = rgb(42, 58, 92), Height = 1, Width = 0.96, Hat = "Rambut", Hair = rgb(28, 24, 24) },
	},
	{
		Id = "Wiryo", Name = "Pak Wiryo", Job = "Kepala desa", Trait = "Bijak", Speed = 7.5, Likes = "Tenera",
		Home = v3(-78, 0, -19), In = v3(-78, 2.6, -38),
		Work = { { At = v3(2, 0, -24), Look = v3(0, 0, 1), Do = "Berdiri" }, { At = v3(-8, 0, 15), Look = v3(1, 0, 0), Do = "Mencatat" } },
		Outfit = { Skin = rgb(164, 114, 82), Shirt = rgb(128, 76, 42), Pants = rgb(40, 38, 42), Height = 1, Width = 1.1, Hat = "Peci", HatColor = rgb(26, 24, 26), Glasses = true },
	},
	{
		Id = "Rani", Name = "Mbak Rani", Job = "Penjaga toko tani", Trait = "Ramah", Speed = 9, Likes = "Unggul",
		Home = v3(-104, 0, -19), In = v3(-104, 2.6, -38),
		Work = { { At = v3(-20.5, 0, -28), Look = v3(0, 0, 1), Do = "Melayani" }, { At = v3(-32, 0, -25), Look = v3(0, 0, -1), Do = "Menyiram" } },
		Outfit = { Skin = rgb(192, 140, 104), Shirt = rgb(66, 112, 74), Pants = rgb(58, 60, 78), Height = 0.95, Width = 0.94, Hat = "Panjang", Hair = rgb(34, 26, 24) },
	},
	{
		Id = "Darmo", Name = "Kakek Darmo", Job = "Petani sepuh", Trait = "Bijak", Speed = 6, Likes = "Tenera",
		Home = v3(-142, 0, -19), In = v3(-142, 2.6, -38),
		Work = { { At = v3(-126, 0, -52), Look = v3(0, 0, -1), Do = "Mencangkul" }, { At = v3(-60, 0, -12), Look = v3(1, 0, 0), Do = "Berdiri" } },
		Outfit = { Skin = rgb(146, 104, 78), Shirt = rgb(176, 166, 142), Pants = rgb(88, 70, 52), Height = 0.92, Width = 0.94, Hat = "Caping", HatColor = rgb(186, 160, 104), Beard = rgb(206, 204, 198) },
	},
	{
		Id = "Dewi", Name = "Dewi", Job = "Petani muda", Trait = "Ceria", Speed = 10, Likes = "Unggul",
		Home = v3(-142, 0, 19), In = v3(-142, 2.6, 38),
		Work = { { At = v3(-30, 0, 24), Look = v3(0, 0, 1), Do = "Mengangkat" }, { At = v3(-46, 0, 52), Look = v3(-1, 0, 0), Do = "Mencangkul" } },
		Outfit = { Skin = rgb(184, 130, 94), Shirt = rgb(198, 146, 54), Pants = rgb(60, 72, 96), Height = 0.95, Width = 0.93, Hat = "Caping", HatColor = rgb(198, 174, 118), Hair = rgb(30, 24, 22) },
	},
	{
		Id = "Udin", Name = "Udin", Job = "Kuli angkut", Trait = "Jenaka", Speed = 11, Likes = "Dura",
		Home = v3(-108, 0, 19), In = v3(-108, 2.6, 38),
		Work = { { At = v3(22, 0, 22), Look = v3(1, 0, 0), Do = "Mengangkat" }, { At = v3(-24, 0, 22), Look = v3(0, 0, 1), Do = "Mengangkat" } },
		Outfit = { Skin = rgb(132, 88, 60), Shirt = rgb(168, 50, 40), Pants = rgb(66, 62, 54), Height = 1.04, Width = 1.04, Hat = "Topi", HatColor = rgb(160, 40, 34) },
	},
	{
		Id = "Lastri", Name = "Ibu Lastri", Job = "Kader kebersihan", Trait = "Galak", Speed = 8.5, Likes = "Dura",
		Home = v3(-78, 0, 19), In = v3(-78, 2.6, 38),
		Work = { { At = v3(-66, 0, 15), Look = v3(1, 0, 0), Do = "Menyapu" }, { At = v3(-10, 0, 26), Look = v3(1, 0, 0), Do = "Menyapu" } },
		Outfit = { Skin = rgb(170, 120, 88), Shirt = rgb(92, 76, 128), Pants = rgb(60, 48, 78), Height = 0.94, Width = 1.1, Hat = "Kerudung", HatColor = rgb(150, 136, 186) },
	},
}

return Villagers
