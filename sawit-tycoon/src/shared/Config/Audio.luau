--!strict
-- Semua efek memakai suara bawaan Roblox (rbxasset), jadi tidak perlu unggah aset.
-- Musik dan suara alam berulang ada di Config.Assets.

export type Sfx = { Id: string, Volume: number, Speed: number, SpeedVariation: number? }

local Audio = {
	Sfx = {
		Click = { Id = "rbxasset://sounds/clickfast.wav", Volume = 0.35, Speed = 1.1 },
		Open = { Id = "rbxasset://sounds/switch.wav", Volume = 0.35, Speed = 1.15 },
		Plant = { Id = "rbxasset://sounds/grass.mp3", Volume = 0.8, Speed = 1.0, SpeedVariation = 0.1 },
		Water = { Id = "rbxasset://sounds/impact_water.mp3", Volume = 0.35, Speed = 1.35, SpeedVariation = 0.1 },
		Fertilize = { Id = "rbxasset://sounds/grass.mp3", Volume = 0.7, Speed = 1.5 },
		Swing = { Id = "rbxasset://sounds/swordslash.wav", Volume = 0.3, Speed = 1.15, SpeedVariation = 0.12 },
		Harvest = { Id = "rbxasset://sounds/snap.wav", Volume = 0.5, Speed = 0.9, SpeedVariation = 0.15 },
		Chop = { Id = "rbxasset://sounds/snap.wav", Volume = 0.6, Speed = 0.6, SpeedVariation = 0.1 },
		Spray = { Id = "rbxasset://sounds/impact_water.mp3", Volume = 0.25, Speed = 2.1 },
		Talk = { Id = "rbxasset://sounds/switch.wav", Volume = 0.3, Speed = 1.5, SpeedVariation = 0.15 },
		Door = { Id = "rbxasset://sounds/switch.wav", Volume = 0.5, Speed = 0.6 },
		Horn = { Id = "rbxasset://sounds/bass.wav", Volume = 0.5, Speed = 1.8 },
		Camera = { Id = "rbxasset://sounds/flashbulb.wav", Volume = 0.6, Speed = 1 },
		Sell = { Id = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.5, Speed = 1.6 },
		Buy = { Id = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.45, Speed = 1.25 },
		Denied = { Id = "rbxasset://sounds/bass.wav", Volume = 0.4, Speed = 0.9 },
		LevelUp = { Id = "rbxasset://sounds/victory.wav", Volume = 0.5, Speed = 1.0 },
		MutationUncommon = { Id = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.45, Speed = 0.9 },
		MutationRare = { Id = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.55, Speed = 0.7 },
		MutationEpic = { Id = "rbxasset://sounds/impact_explosion_03.mp3", Volume = 0.35, Speed = 1.5 },
		MutationLegendary = { Id = "rbxasset://sounds/splat.wav", Volume = 0.6, Speed = 0.7 },
	} :: { [string]: Sfx },
}

return Audio
