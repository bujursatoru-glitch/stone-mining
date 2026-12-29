--!strict
-- Semua angka keseimbangan umum. Ubah di sini tanpa menyentuh kode lain.
local Config = {
	PvP = true, -- pemain yang sudah bermutasi bisa saling serang

	-- Mutasi
	MutateTime = 1.25, -- lama proses berubah (detik)
	MutateCooldown = 5, -- jeda sebelum bisa bermutasi lagi setelah kembali jadi manusia

	-- Hindaran
	DashCooldown = 1.5,
	DashInvuln = 0.32,
	DashSpeed = 78,
	DashTime = 0.24,

	-- Tangkisan
	ParryWindow = 0.22, -- tekan tangkis tepat sebelum kena = serangan dipatahkan
	ParryStun = 1.15,
	BlockCooldown = 0.55,
	BlockChip = 0.15, -- sisa kerusakan yang tembus tangkisan
	GuardMax = 100,
	GuardRegen = 22, -- per detik
	GuardRegenDelay = 1.6,
	GuardBreakStun = 1.7,

	-- Amarah (untuk jurus pamungkas R)
	RageMax = 100,
	RageDeal = 0.42,
	RageTake = 0.28,

	-- Kombo klik
	ComboReset = 1.1,

	-- Monster liar
	WildCount = 3,
	WildRespawn = 7,
	WildDamage = 0.5,
	WildHealth = 0.65,
	WildAggro = 85,

	-- Arena
	ArenaRadius = 110,
	SafeRadius = 24, -- alun-alun di tengah: monster liar tidak masuk
}

return Config
