--!strict
-- Pupuk. Kompos mempercepat tumbuh; Pupuk Mutasi menambah keberuntungan buah berikutnya.

export type Fertilizer = {
	Id: string,
	Order: number,
	Price: number,
	UnlockLevel: number,
	GrowthBonus: number, -- 1.0 = laju tumbuh +100%
	Seconds: number, -- lama efek tumbuh
	Luck: number, -- tambahan keberuntungan untuk satu kali berbuah
	Color: Color3,
}

local Fertilizers: { [string]: Fertilizer } = {
	Kompos = {
		Id = "Kompos",
		Order = 1,
		Price = 3_000,
		UnlockLevel = 1,
		GrowthBonus = 1.0,
		Seconds = 45,
		Luck = 0,
		Color = Color3.fromRGB(120, 78, 44),
	},
	Mutasi = {
		Id = "Mutasi",
		Order = 2,
		Price = 25_000,
		UnlockLevel = 6,
		GrowthBonus = 0,
		Seconds = 0,
		Luck = 0.75,
		Color = Color3.fromRGB(150, 86, 214),
	},
}

return Fertilizers
