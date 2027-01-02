--!strict
-- Rumus murni: tidak menyentuh Instance atau layanan Roblox, jadi bisa diuji otomatis
-- dan dipakai bersama oleh server (menghitung) dan client (menampilkan).

local Config = script.Parent.Config
local Economy = require(Config.Economy)
local Seeds = require(Config.Seeds)
local Mutations = require(Config.Mutations)
local Upgrades = require(Config.Upgrades)
local Market = require(script.Parent.Market)

export type Odds = { { Id: string, Chance: number } }

local Formula = {}

-- Fase pohon ---------------------------------------------------------------

Formula.Stages = { "Bibit", "Kecil", "Remaja", "Dewasa", "Produktif" }
Formula.NextStage = { Bibit = "Kecil", Kecil = "Remaja", Remaja = "Dewasa", Dewasa = "Produktif" } :: { [string]: string }

function Formula.stageSeconds(seedId: string, stage: string): number
	local seed = Seeds[seedId]
	if stage == "Produktif" then
		return seed.FruitSeconds
	end
	return (seed.GrowSeconds :: any)[stage]
end

function Formula.totalGrowSeconds(seedId: string): number
	local grow = Seeds[seedId].GrowSeconds
	return grow.Bibit + grow.Kecil + grow.Remaja + grow.Dewasa
end

function Formula.treeLevelFromCare(care: number): number
	local level = 1
	for index, needed in Economy.TreeLevelCare do
		if care >= needed then
			level = index
		end
	end
	return level
end

-- Pengali laju tumbuh dari kesehatan, hama, pupuk, dan bonus tutorial atau acara.
function Formula.growthRate(health: number, fertilizerBonus: number, extraBonus: number, pest: boolean?): number
	local rate = 1
	if health < Economy.HealthWeak then
		rate = Economy.GrowthWhenWeak
	elseif health < Economy.HealthThirsty then
		rate = Economy.GrowthWhenThirsty
	end
	if pest then
		rate *= Economy.PestGrowth
	end
	return rate * (1 + fertilizerBonus + extraBonus)
end

-- Mutu tandan saat dipanen: pohon segar memberi A, terlantar atau kena hama memberi C.
function Formula.gradeFor(health: number, pest: boolean): string
	if pest or health < Economy.GradeBHealth then
		return "C"
	end
	return if health >= Economy.GradeAHealth then "A" else "B"
end

function Formula.yieldFor(seedId: string, treeLevel: number, health: number): number
	local amount = Seeds[seedId].BaseYield + math.floor((treeLevel - 1) * Economy.YieldPerTreeLevel)
	if health >= Economy.HealthGood then
		amount += Economy.YieldHealthyBonus
	end
	return amount
end

-- Mutasi -------------------------------------------------------------------

local mutationOrder: { string } = {}
for id in Mutations do
	table.insert(mutationOrder, id)
end
table.sort(mutationOrder, function(a, b)
	return Mutations[a].Order < Mutations[b].Order
end)
Formula.MutationOrder = mutationOrder

local seedOrder: { string } = {}
for id in Seeds do
	table.insert(seedOrder, id)
end
table.sort(seedOrder, function(a, b)
	return Seeds[a].Order < Seeds[b].Order
end)
Formula.SeedOrder = seedOrder

function Formula.luckFor(seedId: string, treeLevel: number, health: number, fertilizerLuck: number): number
	local luck = 1 + Seeds[seedId].Luck + (treeLevel - 1) * Economy.LuckPerTreeLevel + fertilizerLuck
	if health >= Economy.HealthGood then
		luck += Economy.LuckHealthy
	end
	return math.clamp(luck, 1, Economy.LuckCap)
end

-- Daftar peluang yang sama dipakai untuk UI dan untuk undian server,
-- jadi angka yang dilihat pemain tidak bisa berbeda dari yang diundi.
function Formula.odds(luck: number, guaranteed: boolean?): Odds
	local special = 0
	for _, id in mutationOrder do
		special += Mutations[id].BaseChance * luck
	end
	local list: Odds = {}
	for _, id in mutationOrder do
		local chance = Mutations[id].BaseChance * luck
		if guaranteed then
			chance /= special
		elseif id == "Normal" then
			chance = 1 - special
		end
		table.insert(list, { Id = id, Chance = chance })
	end
	return list
end

function Formula.pick(odds: Odds, u: number): string
	local cursor = 0
	local last = "Normal"
	for _, entry in odds do
		if entry.Chance > 0 then
			cursor += entry.Chance
			last = entry.Id
			if u < cursor then
				return entry.Id
			end
		end
	end
	return last
end

-- Harga --------------------------------------------------------------------

function Formula.upgradeLevel(upgradeId: string, level: number)
	local levels = Upgrades[upgradeId].Levels
	return levels[math.clamp(level, 1, #levels)]
end

function Formula.nextUpgrade(upgradeId: string, level: number)
	return Upgrades[upgradeId].Levels[level + 1]
end

-- Tas: kunci tumpukan = "Bibit|Mutasi" untuk mutu B, atau "Bibit|Mutasi|A" / "|C".
-- Bentuk lama tanpa mutu tetap sah, jadi tas pemain lama tidak berubah.

function Formula.bagKey(seedId: string, mutationId: string, grade: string?): string
	local key = seedId .. "|" .. mutationId
	return if grade and grade ~= "B" then key .. "|" .. grade else key
end

function Formula.parseBagKey(key: string): (string?, string?, string?)
	local parts = string.split(key, "|")
	if #parts < 2 or #parts > 3 or not Seeds[parts[1]] or not Mutations[parts[2]] then
		return nil, nil, nil
	end
	local grade = parts[3] or "B"
	if (#parts == 3 and grade == "B") or not Economy.GradePrice[grade] then
		return nil, nil, nil
	end
	return parts[1], parts[2], grade
end

function Formula.bagCount(bag: { [string]: number }): number
	local total = 0
	for _, amount in bag do
		total += amount
	end
	return total
end

export type ReceiptLine = { Seed: string, Mutation: string, Grade: string, Amount: number, Price: number, Subtotal: number, Wanted: boolean }

-- Nota penjualan: diurutkan dari yang termahal supaya baris terbaik terlihat duluan.
-- Tanpa `deal` harga dihitung memakai harga dasar.
function Formula.receipt(bag: { [string]: number }, deal: Market.Deal?): ({ ReceiptLine }, number)
	local lines: { ReceiptLine } = {}
	local total = 0
	for key, amount in bag do
		local seedId, mutationId, grade = Formula.parseBagKey(key)
		if seedId and mutationId and grade and amount > 0 then
			local price = Seeds[seedId].ValuePerTbs * Mutations[mutationId].Multiplier * Economy.GradePrice[grade]
			local wanted = false
			if deal then
				wanted = Market.wanted(deal.Want, seedId, mutationId, grade)
				price *= deal.Factor * (1 + deal.Extra + (if wanted then Market.WANT_BONUS else 0))
			end
			price = math.floor(price + 0.5)
			local subtotal = price * amount
			total += subtotal
			table.insert(lines, {
				Seed = seedId,
				Mutation = mutationId,
				Grade = grade,
				Amount = amount,
				Price = price,
				Subtotal = subtotal,
				Wanted = wanted,
			})
		end
	end
	table.sort(lines, function(a: ReceiptLine, b: ReceiptLine)
		if a.Price ~= b.Price then
			return a.Price > b.Price
		end
		return a.Seed .. a.Mutation .. a.Grade < b.Seed .. b.Mutation .. b.Grade
	end)
	return lines, total
end

-- Nama baik petani -------------------------------------------------------------

function Formula.reputation(points: number): (any, any?)
	local tier, upcoming = Economy.Reputation[1], nil :: any
	for index, entry in Economy.Reputation do
		if points >= entry.Need then
			tier, upcoming = entry, Economy.Reputation[index + 1]
		end
	end
	return tier, upcoming
end

-- Skala hadiah misi, pesanan warga, dan acara menurut level pemain.
function Formula.reward(level: number, value: number): number
	return math.floor(7_000 * level ^ 1.55 * value / 500) * 500
end

-- Level pemain ---------------------------------------------------------------

function Formula.xpToNext(level: number): number
	return math.floor(Economy.XpBase * level ^ Economy.XpPower)
end

function Formula.addXp(level: number, xp: number, gain: number): (number, number)
	xp += gain
	while level < Economy.MaxLevel and xp >= Formula.xpToNext(level) do
		xp -= Formula.xpToNext(level)
		level += 1
	end
	if level >= Economy.MaxLevel then
		xp = math.min(xp, Formula.xpToNext(level))
	end
	return level, xp
end

-- Pemeriksaan angka ------------------------------------------------------------

function Formula.isFinite(value: any): boolean
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

return Formula
