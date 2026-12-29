--!strict
-- Jenis bibit. Menambah bibit baru cukup menambah satu entri di sini.
-- GrowSeconds  : lama tiap fase sebelum pohon produktif (detik, laju normal 1x)
-- FruitSeconds : jeda antar panen setelah produktif
-- ValuePerTbs  : harga satu tandan (TBS) Normal sebelum pengali mutasi
-- Luck         : tambahan keberuntungan mutasi (0.10 = +10%)

export type Seed = {
	Id: string,
	Order: number,
	Price: number,
	UnlockLevel: number,
	ValuePerTbs: number,
	GrowSeconds: { Bibit: number, Tunas: number, Remaja: number },
	FruitSeconds: number,
	BaseYield: number,
	Luck: number,
	Xp: number,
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
		GrowSeconds = { Bibit = 12, Tunas = 14, Remaja = 16 },
		FruitSeconds = 32,
		BaseYield = 2,
		Luck = 0,
		Xp = 2,
		FruitColor = Color3.fromRGB(214, 74, 30),
		FrondColor = Color3.fromRGB(70, 158, 54),
	},
	Unggul = {
		Id = "Unggul",
		Order = 2,
		Price = 90_000,
		UnlockLevel = 5,
		ValuePerTbs = 6_000,
		GrowSeconds = { Bibit = 20, Tunas = 26, Remaja = 34 },
		FruitSeconds = 42,
		BaseYield = 3,
		Luck = 0.10,
		Xp = 4,
		FruitColor = Color3.fromRGB(226, 52, 44),
		FrondColor = Color3.fromRGB(38, 142, 74),
	},
	Tenera = {
		Id = "Tenera",
		Order = 3,
		Price = 600_000,
		UnlockLevel = 12,
		ValuePerTbs = 13_000,
		GrowSeconds = { Bibit = 35, Tunas = 45, Remaja = 60 },
		FruitSeconds = 55,
		BaseYield = 4,
		Luck = 0.25,
		Xp = 8,
		FruitColor = Color3.fromRGB(240, 112, 24),
		FrondColor = Color3.fromRGB(24, 134, 112),
	},
}

return Seeds
