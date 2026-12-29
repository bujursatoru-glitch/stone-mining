--!strict
-- Uang, XP, toko, dan penjualan. Harga selalu dihitung server dari Config.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sawit = ReplicatedStorage:WaitForChild("Sawit")
local Config = Sawit.Config
local Settings = require(Config.Economy)
local Seeds = require(Config.Seeds)
local Fertilizers = require(Config.Fertilizers)
local Upgrades = require(Config.Upgrades)
local World = require(Config.World)
local Formula = require(Sawit.Formula)

local DataService = require(script.Parent.DataService)
local Inventory = require(script.Parent.Inventory)
local Net = require(script.Parent.Net)
local Security = require(script.Parent.Security)
local Signals = require(script.Parent.Signals)
local State = require(script.Parent.State)

local Economy = {}

function Economy.addMoney(player: Player, amount: number)
	local data = DataService.get(player)
	if data then
		data.Money += math.floor(amount)
		data.Stats.Earned += math.floor(amount)
		State.mark(player)
	end
end

function Economy.addXp(player: Player, amount: number)
	local data = DataService.get(player)
	if not data then
		return
	end
	local before = data.Level
	data.Level, data.XP = Formula.addXp(data.Level, data.XP, amount)
	State.mark(player)
	if data.Level > before then
		local unlocked = {}
		for id, seed in Seeds do
			if seed.UnlockLevel > before and seed.UnlockLevel <= data.Level then
				table.insert(unlocked, "seed_" .. id)
			end
		end
		for id, fertilizer in Fertilizers do
			if fertilizer.UnlockLevel > before and fertilizer.UnlockLevel <= data.Level then
				table.insert(unlocked, "fert_" .. id)
			end
		end
		Net.sendEvent(player, "LevelUp", { Level = data.Level, Unlocked = unlocked })
	end
end

-- Potong uang bila cukup. Tidak ada yield di antara cek dan potong, jadi tidak bisa dobel.
local function charge(player: Player, price: number, requiredLevel: number): boolean
	local data = DataService.get(player)
	if not data then
		return false
	end
	if data.Level < requiredLevel then
		Net.deny(player, "Level", { level = requiredLevel })
		return false
	end
	if data.Money < price then
		Net.deny(player, "Money", { missing = price - data.Money })
		return false
	end
	data.Money -= price
	State.mark(player)
	return true
end

local function buySeed(player: Player, seedId: any, amount: any)
	if not Security.isId(seedId, Seeds) or not Security.isIndex(amount, 50) then
		return
	end
	local data = DataService.get(player)
	if not data then
		return
	end
	if (data.Seeds[seedId] or 0) + amount > Settings.MaxStack then
		Net.deny(player, "Stock")
		return
	end
	local seed = Seeds[seedId]
	if charge(player, seed.Price * amount, seed.UnlockLevel) then
		Inventory.addSeeds(player, seedId, amount)
		Net.sendEvent(player, "Bought", { Name = "seed_" .. seedId, Amount = amount })
		Signals.fire("BuySeed", player)
	end
end

local function buyFertilizer(player: Player, fertilizerId: any, amount: any)
	if not Security.isId(fertilizerId, Fertilizers) or not Security.isIndex(amount, 50) then
		return
	end
	local data = DataService.get(player)
	if not data then
		return
	end
	if (data.Fertilizers[fertilizerId] or 0) + amount > Settings.MaxStack then
		Net.deny(player, "Stock")
		return
	end
	local fertilizer = Fertilizers[fertilizerId]
	if charge(player, fertilizer.Price * amount, fertilizer.UnlockLevel) then
		Inventory.addFertilizers(player, fertilizerId, amount)
		Net.sendEvent(player, "Bought", { Name = "fert_" .. fertilizerId, Amount = amount })
	end
end

local function buyUpgrade(player: Player, upgradeId: any)
	if not Security.isId(upgradeId, Upgrades) then
		return
	end
	local data = DataService.get(player)
	if not data then
		return
	end
	local level = data.Upgrades[upgradeId]
	local nextLevel = Formula.nextUpgrade(upgradeId, level)
	if nextLevel and charge(player, nextLevel.Price, nextLevel.RequiredLevel) then
		data.Upgrades[upgradeId] = level + 1
		Net.sendEvent(player, "Upgraded", { Upgrade = upgradeId, Level = level + 1 })
		Signals.fire("BuyUpgrade", player, upgradeId)
	end
end

local function sell(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	if not Security.near(player, World.SellPosition, Settings.SellRange) then
		Net.deny(player, "Far")
		return
	end
	local lines, total = Formula.receipt(data.Bag)
	if total <= 0 then
		Net.deny(player, "BagEmpty")
		return
	end
	-- Kosongkan tas lebih dulu, baru bayar: permintaan kedua tidak menemukan apa-apa.
	Inventory.clearBag(player)
	Economy.addMoney(player, total)
	Economy.addXp(player, math.max(1, math.floor(total * Settings.XpPerMoneySold)))
	Net.sendEvent(player, "Sold", { Lines = lines, Total = total })
	Signals.fire("Sell", player, total)
end

function Economy.start()
	Net.listen("BuySeed", 6, 6, buySeed)
	Net.listen("BuyFertilizer", 6, 6, buyFertilizer)
	Net.listen("BuyUpgrade", 3, 3, buyUpgrade)
	Net.listen("Sell", 2, 2, sell)
end

return Economy
