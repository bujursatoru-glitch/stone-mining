--!strict
-- Angka umum ekonomi, perawatan, dan batas anti-spam.

local Economy = {
	StartMoney = 12_000,
	StartSeeds = { Dura = 3 } :: { [string]: number },
	StartFertilizers = { Kompos = 2 } :: { [string]: number },

	-- XP: kebutuhan level L = floor(Base * L^Power)
	XpBase = 22,
	XpPower = 1.55,
	MaxLevel = 100,
	XpPerMoneySold = 1 / 9_000, -- XP tambahan dari nilai penjualan

	-- Kesehatan pohon (0-100)
	HealthStart = 55, -- bibit baru haus: pemain langsung belajar menyiram
	HealthMax = 100,
	HealthFloor = 15, -- pohon tidak pernah mati
	HealthFloorOffline = 35,
	HealthDecayPerSecond = 0.30,
	HealthThirsty = 65, -- di bawah ini tombol Siram muncul
	HealthGood = 80, -- di atas ini hasil dan keberuntungan mendapat bonus
	GrowthWhenThirsty = 0.75,
	GrowthWhenWeak = 0.5, -- kesehatan < HealthWeak
	HealthWeak = 30,

	-- Siram: area di sekitar pemain, memajukan fase bila pohon memang haus
	WaterRange = 14,
	WaterCooldown = 1.2,
	WaterProgress = 0.12,

	-- Level pohon naik dari panen saat pohon sehat (jumlah panen terawat kumulatif)
	RainHealPerSecond = 2.2, -- hujan menyiram seluruh kebun

	-- Hama: hanya menyerang pohon yang sudah tumbuh, dan tidak pernah saat tutorial
	PestChancePerMinute = 0.035,
	PestMaxShare = 0.25, -- paling banyak seperempat kebun terserang bersamaan
	PestGrowth = 0.5,

	-- Mutu tandan ditentukan kesehatan pohon saat dipanen
	GradeAHealth = 85,
	GradeBHealth = 45,
	GradePrice = { A = 1.2, B = 1, C = 0.75 } :: { [string]: number },

	-- Nama baik petani: menambah harga jual di semua tempat
	Reputation = {
		{ Id = "Pemula", Need = 0, Bonus = 0 },
		{ Id = "Rajin", Need = 60, Bonus = 0.02 },
		{ Id = "Andalan", Need = 240, Bonus = 0.04 },
		{ Id = "Juragan", Need = 700, Bonus = 0.07 },
		{ Id = "Tokoh", Need = 1800, Bonus = 0.10 },
	},

	TreeLevelCare = { 0, 4, 10, 20, 35 },
	YieldPerTreeLevel = 0.5,
	YieldHealthyBonus = 1,
	LuckPerTreeLevel = 0.05, -- pohon level 5 (Pohon Unggul) = +20%
	LuckHealthy = 0.10,
	LuckCap = 2.5, -- batas total pengali keberuntungan

	-- Meter Mutasi: setelah sekian buah Normal berturut-turut, buah berikutnya pasti
	-- bermutasi (jenisnya tetap acak, tidak dijamin mutasi tertentu).
	PityLimit = 30,

	-- Hadiah koleksi Codex per jumlah panen mutasi
	CodexMilestones = { 1, 10, 50 },
	CodexReward = {
		Golden = { 20_000, 90_000, 400_000 },
		Crystal = { 80_000, 400_000, 2_000_000 },
		Flame = { 300_000, 1_500_000, 7_500_000 },
		Toxic = { 1_000_000, 5_000_000, 25_000_000 },
	} :: { [string]: { number } },

	OfflineMaxSeconds = 8 * 3600,
	TutorialGrowthBonus = 2.0, -- laju tumbuh ekstra selama tutorial
	TutorialReward = 25_000,

	SellRange = 20,
	TalkRange = 12,
	DriveRange = 11,
	ReachTolerance = 6, -- kelonggaran jarak untuk latensi ponsel
	MaxStack = 999,
}

return Economy
