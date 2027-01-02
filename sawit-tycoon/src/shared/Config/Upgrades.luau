--!strict
-- Tiga jalur upgrade. Levels[1] adalah kondisi awal (gratis).
-- Price = harga untuk NAIK ke level itu. RequiredLevel = level pemain minimum.

export type UpgradeLevel = {
	Price: number,
	RequiredLevel: number,
	-- Alat
	HarvestSeconds: number?,
	Range: number?,
	TreesPerSwing: number?,
	-- Tas
	Capacity: number?,
	-- Lahan
	Spots: number?,
}

export type Upgrade = { Id: string, Order: number, Levels: { UpgradeLevel } }

local Upgrades: { [string]: Upgrade } = {
	Alat = {
		Id = "Alat",
		Order = 1,
		Levels = {
			{ Price = 0, RequiredLevel = 1, HarvestSeconds = 1.10, Range = 11, TreesPerSwing = 1 },
			{ Price = 45_000, RequiredLevel = 1, HarvestSeconds = 0.90, Range = 12, TreesPerSwing = 1 },
			{ Price = 220_000, RequiredLevel = 4, HarvestSeconds = 0.80, Range = 13, TreesPerSwing = 2 },
			{ Price = 1_100_000, RequiredLevel = 8, HarvestSeconds = 0.70, Range = 15, TreesPerSwing = 2 },
			{ Price = 4_800_000, RequiredLevel = 13, HarvestSeconds = 0.60, Range = 17, TreesPerSwing = 3 },
			{ Price = 18_000_000, RequiredLevel = 18, HarvestSeconds = 0.50, Range = 19, TreesPerSwing = 4 },
			{ Price = 60_000_000, RequiredLevel = 24, HarvestSeconds = 0.40, Range = 22, TreesPerSwing = 5 },
		},
	},
	Tas = {
		Id = "Tas",
		Order = 2,
		Levels = {
			{ Price = 0, RequiredLevel = 1, Capacity = 12 },
			{ Price = 30_000, RequiredLevel = 1, Capacity = 20 },
			{ Price = 160_000, RequiredLevel = 3, Capacity = 34 },
			{ Price = 850_000, RequiredLevel = 7, Capacity = 55 },
			{ Price = 3_800_000, RequiredLevel = 12, Capacity = 85 },
			{ Price = 15_000_000, RequiredLevel = 17, Capacity = 130 },
			{ Price = 50_000_000, RequiredLevel = 23, Capacity = 200 },
		},
	},
	-- Jumlah petak = batas jumlah pohon. Petak terbuka otomatis, tanpa memindahkan pohon lama.
	Lahan = {
		Id = "Lahan",
		Order = 3,
		Levels = {
			{ Price = 0, RequiredLevel = 1, Spots = 12 },
			{ Price = 80_000, RequiredLevel = 2, Spots = 16 },
			{ Price = 420_000, RequiredLevel = 5, Spots = 20 },
			{ Price = 1_900_000, RequiredLevel = 9, Spots = 26 },
			{ Price = 7_500_000, RequiredLevel = 14, Spots = 32 },
			{ Price = 28_000_000, RequiredLevel = 19, Spots = 40 },
			{ Price = 90_000_000, RequiredLevel = 25, Spots = 48 },
			{ Price = 220_000_000, RequiredLevel = 31, Spots = 56 },
			{ Price = 500_000_000, RequiredLevel = 38, Spots = 64 },
		},
	},
}

return Upgrades
