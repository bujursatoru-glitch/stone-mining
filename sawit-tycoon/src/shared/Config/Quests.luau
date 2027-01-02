--!strict
-- Misi harian. Tiga misi dipilih dari daftar ini, sama untuk semua pemain pada hari itu (WIB).
-- Event : sinyal server yang memajukan misi
-- Goal  : target dasar; Scale menambah target per level pemain
-- Value : besar hadiah relatif

export type Quest = { Id: string, Event: string, Goal: number, Scale: number, Value: number, Icon: string }

local Quests: { Quest } = {
	{ Id = "Panen", Event = "Harvest", Goal = 16, Scale = 3, Value = 1, Icon = "🌴" },
	{ Id = "Jual", Event = "Sell", Goal = 40_000, Scale = 30_000, Value = 1.1, Icon = "💰" },
	{ Id = "Siram", Event = "Water", Goal = 8, Scale = 0.4, Value = 0.7, Icon = "💧" },
	{ Id = "MutuA", Event = "GradeA", Goal = 8, Scale = 2, Value = 1.2, Icon = "⭐" },
	{ Id = "Ngobrol", Event = "Talk", Goal = 3, Scale = 0, Value = 0.6, Icon = "💬" },
	{ Id = "Tanam", Event = "Plant", Goal = 3, Scale = 0.1, Value = 0.8, Icon = "🌱" },
	{ Id = "Pesanan", Event = "Order", Goal = 1, Scale = 0, Value = 1.2, Icon = "📦" },
}

return Quests
