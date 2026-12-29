--!strict
-- Mutasi sebagai data. Tidak ada script khusus per varian: peluang, harga, tampilan,
-- partikel, dan suara semuanya dibaca dari tabel ini oleh server dan client.
--
-- BaseChance : peluang tiap kali satu pohon berbuah (0.08 = 8%). Normal = sisanya.
-- Multiplier : pengali harga jual.
-- Look.Shape : bentuk buah yang dikenal TreeModel ("Bulat", "Kristal", "Bengkak")
-- Look.Extra : hiasan siluet yang dikenal TreeModel ("Halo", "Shards", "Bara", "Genangan")
-- Look.Aura  : resep partikel yang dikenal client/Effects

export type Look = {
	FruitColor: Color3?,
	FruitColor2: Color3?,
	FruitMaterial: Enum.Material,
	FrondColor: Color3?,
	FrondTip: Color3?, -- warna ujung pelepah
	TrunkColor: Color3?,
	Shape: string,
	Extra: string?,
	Aura: string?,
	LightColor: Color3?,
}

export type Mutation = {
	Id: string,
	Order: number,
	Rarity: string,
	RarityColor: Color3,
	BaseChance: number,
	Multiplier: number,
	Announce: boolean, -- umumkan ke seluruh server
	Sound: string?,
	Look: Look,
}

local Mutations: { [string]: Mutation } = {
	Normal = {
		Id = "Normal",
		Order = 1,
		Rarity = "Common",
		RarityColor = Color3.fromRGB(150, 138, 118),
		BaseChance = 0, -- dihitung otomatis: 100% dikurangi semua mutasi lain
		Multiplier = 1.0,
		Announce = false,
		Look = { FruitMaterial = Enum.Material.SmoothPlastic, Shape = "Bulat" },
	},
	Golden = {
		Id = "Golden",
		Order = 2,
		Rarity = "Uncommon",
		RarityColor = Color3.fromRGB(226, 160, 16),
		BaseChance = 0.08,
		Multiplier = 1.8,
		Announce = false,
		Sound = "MutationUncommon",
		Look = {
			FruitColor = Color3.fromRGB(255, 196, 38),
			FruitColor2 = Color3.fromRGB(255, 226, 120),
			FruitMaterial = Enum.Material.Foil,
			FrondColor = Color3.fromRGB(150, 160, 40),
			FrondTip = Color3.fromRGB(255, 214, 74),
			TrunkColor = Color3.fromRGB(176, 122, 52),
			Shape = "Bulat",
			Extra = "Halo",
			Aura = "Kilau",
			LightColor = Color3.fromRGB(255, 205, 90),
		},
	},
	Crystal = {
		Id = "Crystal",
		Order = 3,
		Rarity = "Rare",
		RarityColor = Color3.fromRGB(28, 146, 196),
		BaseChance = 0.025,
		Multiplier = 3.0,
		Announce = false,
		Sound = "MutationRare",
		Look = {
			FruitColor = Color3.fromRGB(110, 226, 255),
			FruitColor2 = Color3.fromRGB(196, 170, 255),
			FruitMaterial = Enum.Material.SmoothPlastic,
			FrondColor = Color3.fromRGB(52, 156, 178),
			FrondTip = Color3.fromRGB(196, 236, 255),
			TrunkColor = Color3.fromRGB(88, 108, 150),
			Shape = "Kristal",
			Extra = "Shards",
			Aura = "Kerlip",
			LightColor = Color3.fromRGB(130, 220, 255),
		},
	},
	Flame = {
		Id = "Flame",
		Order = 4,
		Rarity = "Epic",
		RarityColor = Color3.fromRGB(214, 70, 24),
		BaseChance = 0.008,
		Multiplier = 4.5,
		Announce = true,
		Sound = "MutationEpic",
		Look = {
			FruitColor = Color3.fromRGB(244, 92, 14),
			FruitColor2 = Color3.fromRGB(255, 160, 40),
			FruitMaterial = Enum.Material.Neon,
			FrondColor = Color3.fromRGB(168, 44, 26),
			FrondTip = Color3.fromRGB(255, 176, 44),
			TrunkColor = Color3.fromRGB(52, 34, 32),
			Shape = "Bulat",
			Extra = "Bara",
			Aura = "Api",
			LightColor = Color3.fromRGB(255, 130, 40),
		},
	},
	Toxic = {
		Id = "Toxic",
		Order = 5,
		Rarity = "Legendary",
		RarityColor = Color3.fromRGB(86, 148, 20),
		BaseChance = 0.0025,
		Multiplier = 7.0,
		Announce = true,
		Sound = "MutationLegendary",
		Look = {
			FruitColor = Color3.fromRGB(78, 158, 18),
			FruitColor2 = Color3.fromRGB(34, 118, 38),
			FruitMaterial = Enum.Material.Neon,
			FrondColor = Color3.fromRGB(98, 56, 150),
			FrondTip = Color3.fromRGB(168, 236, 60),
			TrunkColor = Color3.fromRGB(70, 58, 88),
			Shape = "Bengkak",
			Extra = "Genangan",
			Aura = "Gelembung",
			LightColor = Color3.fromRGB(150, 255, 70),
		},
	},
}

return Mutations
