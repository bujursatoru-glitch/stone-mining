--!strict
-- Urutan tutorial. Event dikirim server setelah aksi benar-benar berhasil.
-- Target: ke mana panah pemandu menunjuk ("Spot", "Tree", "Sell", "Shop").

export type Step = { Id: string, Event: string, Target: string? }

local Steps: { Step } = {
	{ Id = "Plant", Event = "Plant", Target = "Spot" },
	{ Id = "Water", Event = "Water", Target = "Tree" },
	{ Id = "Harvest", Event = "Harvest", Target = "Tree" },
	{ Id = "Sell", Event = "Sell", Target = "Sell" },
	{ Id = "Buy", Event = "BuySeed", Target = "Shop" },
	{ Id = "Upgrade", Event = "BuyUpgrade", Target = nil },
}

return Steps
