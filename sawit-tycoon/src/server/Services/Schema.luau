--!strict
-- Bentuk data pemain, perbaikan data rusak, dan migrasi antar versi.
-- Modul murni (tanpa DataStore) supaya bisa diuji.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sawit = ReplicatedStorage:WaitForChild("Sawit")
local Economy = require(Sawit.Config.Economy)
local Seeds = require(Sawit.Config.Seeds)
local Mutations = require(Sawit.Config.Mutations)
local Fertilizers = require(Sawit.Config.Fertilizers)
local Upgrades = require(Sawit.Config.Upgrades)
local Tutorial = require(Sawit.Config.Tutorial)
local Vehicles = require(Sawit.Config.Vehicles)
local Formula = require(Sawit.Formula)

export type Tree = {
	Id: number, -- nomor unik per pemain, tidak pernah dipakai ulang
	SeedType: string,
	Stage: string,
	GrowthProgress: number, -- 0..1 di dalam fase sekarang
	Health: number,
	Care: number, -- jumlah panen saat sehat
	TreeLevel: number,
	MutationId: string?, -- terisi saat buah matang
	Yield: number, -- tandan yang tersisa di pohon
	BoostLeft: number, -- sisa detik efek kompos
	Luck: number, -- keberuntungan pupuk untuk buah berikutnya
	Pest: boolean, -- sedang terserang hama
	Bunches: number, -- jumlah tandan yang pernah dihasilkan
}

export type Order = { Seed: string, Amount: number, Reward: number, Reputation: number }
export type Daily = { Day: number, Progress: { [string]: number }, Claimed: { [string]: boolean } }

export type Settings = { Sfx: number, Music: number, Graphics: string, Language: string }

export type Data = {
	DataVersion: number,
	Money: number,
	Level: number,
	XP: number,
	Seeds: { [string]: number },
	Fertilizers: { [string]: number },
	Bag: { [string]: number },
	Upgrades: { [string]: number },
	Trees: { [string]: Tree },
	Codex: { [string]: { Count: number, Rewards: number } },
	Pity: number,
	TutorialStep: number, -- #Tutorial + 1 = selesai
	Stats: { [string]: number },
	Settings: Settings,
	LastSeen: number,
	-- Versi 2
	NextTreeId: number,
	Reputation: number,
	Vehicles: { [string]: boolean },
	Codes: { [string]: boolean },
	Daily: Daily,
	Orders: { [string]: Order }, -- kunci = Id warga
	Friends: { [string]: number }, -- kunci = Id warga, nilai = keakraban
}

local Schema = {}
Schema.CurrentVersion = 2

-- Migrations[n] mengubah data versi n menjadi n+1. Tambahkan di sini, jangan ubah yang lama.
local Migrations: { [number]: (any) -> any } = {
	-- 1 -> 2: fase "Tunas" menjadi "Kecil", fase "Dewasa" baru, pohon mendapat nomor unik.
	[1] = function(raw)
		local nextId = 1
		if type(raw.Trees) == "table" then
			local keys = {}
			for key in raw.Trees do
				table.insert(keys, key)
			end
			table.sort(keys, function(a: any, b: any): boolean
				return (tonumber(a) or 0) < (tonumber(b) or 0)
			end)
			for _, key in keys do
				local tree = raw.Trees[key]
				if type(tree) == "table" then
					if tree.Stage == "Tunas" then
						tree.Stage = "Kecil"
					end
					tree.Id = nextId
					nextId += 1
				end
			end
		end
		raw.NextTreeId = nextId
		raw.DataVersion = 2
		return raw
	end,
}

local GRAPHICS = { Rendah = true, Sedang = true, Tinggi = true, Otomatis = true }

local function number(value: any, default: number, low: number, high: number): number
	if not Formula.isFinite(value) then
		return default
	end
	return math.clamp(value, low, high)
end

local function integer(value: any, default: number, low: number, high: number): number
	return math.floor(number(value, default, low, high))
end

local function asTable(value: any): any
	return if type(value) == "table" then value else {}
end

function Schema.default(now: number): Data
	return {
		DataVersion = Schema.CurrentVersion,
		Money = Economy.StartMoney,
		Level = 1,
		XP = 0,
		Seeds = table.clone(Economy.StartSeeds),
		Fertilizers = table.clone(Economy.StartFertilizers),
		Bag = {},
		Upgrades = { Alat = 1, Tas = 1, Lahan = 1 },
		Trees = {},
		Codex = {},
		Pity = 0,
		TutorialStep = 1,
		Stats = { Harvested = 0, Earned = 0, Planted = 0, PlaySeconds = 0, LastVisit = 0 },
		Settings = { Sfx = 0.8, Music = 0.5, Graphics = "Otomatis", Language = "id" },
		LastSeen = now,
		NextTreeId = 1,
		Reputation = 0,
		Vehicles = {},
		Codes = {},
		Daily = { Day = 0, Progress = {}, Claimed = {} },
		Orders = {},
		Friends = {},
	}
end

function Schema.newTree(seedId: string, id: number?): Tree
	return {
		Id = id or 0,
		SeedType = seedId,
		Stage = "Bibit",
		GrowthProgress = 0,
		Health = Economy.HealthStart,
		Care = 0,
		TreeLevel = 1,
		MutationId = nil,
		Yield = 0,
		BoostLeft = 0,
		Luck = 0,
		Pest = false,
		Bunches = 0,
	}
end

local function repairTree(raw: any): Tree?
	if type(raw) ~= "table" or not Seeds[raw.SeedType] then
		return nil
	end
	local tree = Schema.newTree(raw.SeedType, integer(raw.Id, 0, 0, 2 ^ 50))
	tree.Stage = if table.find(Formula.Stages, raw.Stage) then raw.Stage else "Bibit"
	tree.GrowthProgress = number(raw.GrowthProgress, 0, 0, 1)
	tree.Health = number(raw.Health, Economy.HealthStart, 0, Economy.HealthMax)
	tree.Care = integer(raw.Care, 0, 0, 1e9)
	tree.TreeLevel = Formula.treeLevelFromCare(tree.Care)
	tree.BoostLeft = number(raw.BoostLeft, 0, 0, 3600)
	tree.Luck = number(raw.Luck, 0, 0, Economy.LuckCap)
	tree.Pest = raw.Pest == true
	tree.Bunches = integer(raw.Bunches, 0, 0, 1e12)
	-- Buah matang: mutasi yang sudah muncul tidak boleh hilang saat pemain keluar
	if tree.Stage == "Produktif" and Mutations[raw.MutationId] then
		tree.MutationId = raw.MutationId
		tree.GrowthProgress = 1
		tree.Yield = integer(raw.Yield, 1, 1, 100)
	end
	return tree
end

local function repairCounts(raw: any, known: (string) -> boolean, high: number): { [string]: number }
	local result: { [string]: number } = {}
	for key, amount in asTable(raw) do
		if type(key) == "string" and known(key) then
			local fixed = integer(amount, 0, 0, high)
			if fixed > 0 then
				result[key] = fixed
			end
		end
	end
	return result
end

local function repairFlags(raw: any, known: (string) -> boolean): { [string]: boolean }
	local result: { [string]: boolean } = {}
	local count = 0
	for key, value in asTable(raw) do
		if type(key) == "string" and #key <= 32 and value == true and known(key) and count < 200 then
			result[key] = true
			count += 1
		end
	end
	return result
end

local function anyKey(key: string): boolean
	return #key <= 32
end

-- Selalu mengembalikan data yang sah, apa pun isi simpanannya.
function Schema.repair(raw: any, now: number): Data
	if type(raw) ~= "table" then
		return Schema.default(now)
	end
	local version = integer(raw.DataVersion, 1, 1, 1e6)
	while version < Schema.CurrentVersion and Migrations[version] do
		raw = Migrations[version](raw)
		version += 1
	end

	local data = Schema.default(now)
	-- Simpanan dari versi game yang lebih baru tetap ditandai dengan versinya sendiri
	data.DataVersion = math.max(version, Schema.CurrentVersion)
	data.Money = integer(raw.Money, 0, 0, 2 ^ 50)
	data.Level = integer(raw.Level, 1, 1, Economy.MaxLevel)
	data.XP = number(raw.XP, 0, 0, Formula.xpToNext(data.Level))
	data.Seeds = repairCounts(raw.Seeds, function(key)
		return Seeds[key] ~= nil
	end, Economy.MaxStack)
	data.Fertilizers = repairCounts(raw.Fertilizers, function(key)
		return Fertilizers[key] ~= nil
	end, Economy.MaxStack)
	data.Bag = repairCounts(raw.Bag, function(key)
		return Formula.parseBagKey(key) ~= nil
	end, 1e5)
	for id, upgrade in Upgrades do
		data.Upgrades[id] = integer(asTable(raw.Upgrades)[id], 1, 1, #upgrade.Levels)
	end
	local spots = Formula.upgradeLevel("Lahan", data.Upgrades.Lahan).Spots or 0
	for key, tree in asTable(raw.Trees) do
		local index = tonumber(key)
		if index and index % 1 == 0 and index >= 1 and index <= spots then
			data.Trees[tostring(index)] = repairTree(tree) :: any
		end
	end
	for id, entry in asTable(raw.Codex) do
		if Mutations[id] then
			local entryTable = asTable(entry)
			data.Codex[id] = {
				Count = integer(entryTable.Count, 0, 0, 1e12),
				Rewards = integer(entryTable.Rewards, 0, 0, #Economy.CodexMilestones),
			}
		end
	end
	data.Pity = integer(raw.Pity, 0, 0, Economy.PityLimit)
	data.TutorialStep = integer(raw.TutorialStep, 1, 1, #Tutorial + 1)
	for key in data.Stats do
		data.Stats[key] = number(asTable(raw.Stats)[key], 0, 0, 2 ^ 50)
	end
	data.Settings = Schema.repairSettings(raw.Settings, data.Settings)
	data.LastSeen = number(raw.LastSeen, now, 0, now)

	-- Nomor pohon harus unik: yang kembar atau kosong diberi nomor baru
	data.NextTreeId = integer(raw.NextTreeId, 1, 1, 2 ^ 50)
	local seen: { [number]: boolean } = {}
	for _, tree in data.Trees do
		data.NextTreeId = math.max(data.NextTreeId, tree.Id + 1)
	end
	for _, tree in data.Trees do
		if tree.Id == 0 or seen[tree.Id] then
			tree.Id = data.NextTreeId
			data.NextTreeId += 1
		end
		seen[tree.Id] = true
	end
	data.Reputation = integer(raw.Reputation, 0, 0, 1e9)
	data.Vehicles = repairFlags(raw.Vehicles, function(key)
		return Vehicles[key] ~= nil
	end)
	data.Codes = repairFlags(raw.Codes, anyKey)
	local daily = asTable(raw.Daily)
	data.Daily = {
		Day = integer(daily.Day, 0, 0, 1e9),
		Progress = repairCounts(daily.Progress, anyKey, 2 ^ 50),
		Claimed = repairFlags(daily.Claimed, anyKey),
	}
	for key, order in asTable(raw.Orders) do
		if type(key) == "string" and #key <= 32 and type(order) == "table" and Seeds[order.Seed] then
			data.Orders[key] = {
				Seed = order.Seed,
				Amount = integer(order.Amount, 5, 1, 200),
				Reward = integer(order.Reward, 1_000, 0, 1e9),
				Reputation = integer(order.Reputation, 1, 0, 100),
			}
		end
	end
	data.Friends = repairCounts(raw.Friends, anyKey, 1000)
	return data
end

function Schema.repairSettings(raw: any, current: Settings): Settings
	local source = asTable(raw)
	return {
		Sfx = number(source.Sfx, current.Sfx, 0, 1),
		Music = number(source.Music, current.Music, 0, 1),
		Graphics = if GRAPHICS[source.Graphics] then source.Graphics else current.Graphics,
		Language = if source.Language == "id" or source.Language == "en" then source.Language else current.Language,
	}
end

return Schema
