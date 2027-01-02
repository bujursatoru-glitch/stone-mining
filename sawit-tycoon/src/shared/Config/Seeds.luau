--!strict
-- Jenis bibit. Menambah bibit baru cukup menambah satu entri di sini.
-- GrowSeconds  : lama tiap fase sebelum pohon produktif (detik, laju normal 1x)
-- FruitSeconds : jeda antar panen setelah produktif
-- ValuePerTbs  : harga satu tandan (TBS) Normal mutu B sebelum harga pasar
-- Luck         : tambahan keberuntungan mutasi (0.10 = +10%)
-- CareCost     : biaya obat hama sekali rawat

export type Seed = {
	Id: string,
	Order: number,
	Price: number,
	UnlockLevel: number,
	ValuePerTbs: number,
	GrowSeconds: { Bibit: number, Kecil: number, Remaja: number, Dewasa: number },
	FruitSeconds: number,
	BaseYield: number,
	Luck: number,
	Xp: number,
	CareCost: number,
	FruitColor: Color3,
	FrondColor: Color3,
}

local Seeds: { [string]: Seed } = {
	Dura = {
		Id = "Dura",
		Order = 1,
		Price = 8_000,
		UnlockLevel = 1,
		ValuePerTbs = 2_500,
		GrowSeconds = { Bibit = 12, Kecil = 12, Remaja = 10, Dewasa = 8 },
		FruitSeconds = 32,
		BaseYield = 2,
		Luck = 0,
		Xp = 2,
		CareCost = 1_000,
		FruitColor = Color3.fromRGB(186, 58, 22),
		FrondColor = Color3.fromRGB(74, 104, 42),
	},
	Unggul = {
		Id = "Unggul",
		Order = 2,
		Price = 90_000,
		UnlockLevel = 5,
		ValuePerTbs = 6_000,
		GrowSeconds = { Bibit = 20, Kecil = 22, Remaja = 20, Dewasa = 18 },
		FruitSeconds = 42,
		BaseYield = 3,
		Luck = 0.10,
		Xp = 4,
		CareCost = 4_000,
		FruitColor = Color3.fromRGB(196, 40, 26),
		FrondColor = Color3.fromRGB(56, 98, 46),
	},
	Tenera = {
		Id = "Tenera",
		Order = 3,
		Price = 600_000,
		UnlockLevel = 12,
		ValuePerTbs = 13_000,
		GrowSeconds = { Bibit = 35, Kecil = 40, Remaja = 35, Dewasa = 30 },
		FruitSeconds = 55,
		BaseYield = 4,
		Luck = 0.25,
		Xp = 8,
		CareCost = 12_000,
		FruitColor = Color3.fromRGB(214, 92, 20),
		FrondColor = Color3.fromRGB(44, 92, 56),
	},
}

return Seeds
