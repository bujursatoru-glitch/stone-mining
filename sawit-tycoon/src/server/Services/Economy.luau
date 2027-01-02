--!strict
-- Uang, XP, toko, dan penjualan. Harga selalu dihitung server dari Config.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sawit = ReplicatedStorage:WaitForChild("Sawit")
local Config = Sawit.Config
local Settings = require(Config.Economy)
local Seeds = require(Config.Seeds)
local Fertilizers = require(Config.Fertilizers)
local Upgrades = require(Config.Upgrades)
local Vehicles = require(Config.Vehicles)
local World = require(Config.World)
local Formula = require(Sawit.Formula)
local Market = require(Sawit.Market)
local Village = require(Sawit.Village)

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

-- Nama baik: naik dari merawat, mutu A, misi, pesanan, dan acara desa.
function Economy.addReputation(player: Player, amount: number)
	local data = DataService.get(player)
	if not data or amount <= 0 then
		return
	end
	local before = Formula.reputation(data.Reputation)
	data.Reputation += math.floor(amount)
	local after = Formula.reputation(data.Reputation)
	State.mark(player)
	if after.Id ~= before.Id then
		Net.sendEvent(player, "ReputationUp", { Tier = after.Id, Bonus = after.Bonus })
	end
end

-- Pemain tanpa pohon, bibit, tandan, dan uang tidak bisa melanjutkan permainan.
-- Koperasi desa memberinya satu bibit supaya tidak pernah buntu.
function Economy.rescue(player: Player)
	local data = DataService.get(player)
	if not data or next(data.Trees) ~= nil or next(data.Seeds) ~= nil or next(data.Bag) ~= nil then
		return
	end
	if data.Money >= Seeds.Dura.Price then
		return
	end
	Inventory.addSeeds(player, "Dura", 1)
	Net.sendEvent(player, "Rescue", nil)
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
function Economy.charge(player: Player, price: number, requiredLevel: number): boolean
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
	if Economy.charge(player, seed.Price * amount, seed.UnlockLevel) then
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
	if Economy.charge(player, fertilizer.Price * amount, fertilizer.UnlockLevel) then
		Inventory.addFertilizers(player, fertilizerId, amount)
		Net.sendEvent(player, "Bought", { Name = "fert_" .. fertilizerId, Amount = amount })
		Economy.rescue(player)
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
	if nextLevel and Economy.charge(player, nextLevel.Price, nextLevel.RequiredLevel) then
		data.Upgrades[upgradeId] = level + 1
		Net.sendEvent(player, "Upgraded", { Upgrade = upgradeId, Level = level + 1 })
		Signals.fire("BuyUpgrade", player, upgradeId)
	end
end

local function buyVehicle(player: Player, vehicleId: any)
	if not Security.isId(vehicleId, Vehicles) then
		return
	end
	local data = DataService.get(player)
	if not data or data.Vehicles[vehicleId] then
		return
	end
	local vehicle = Vehicles[vehicleId]
	if Economy.charge(player, vehicle.Price, vehicle.UnlockLevel) then
		data.Vehicles[vehicleId] = true
		Net.sendEvent(player, "Bought", { Name = "vehicle_" .. vehicleId, Amount = 1 })
		Signals.fire("BuyVehicle", player, vehicleId)
	end
end

-- Bonus harga di luar pasar: nama baik, tempat jual, dan acara Pasar Raya.
function Economy.sellExtra(data: any, mill: boolean): number
	local event = Village.current(workspace:GetServerTimeNow(), workspace:GetAttribute("AcaraPaksa") :: string?)
	return Formula.reputation(data.Reputation).Bonus
		+ (if mill then World.MillBonus else 0)
		+ (if event and event.Id == "PasarRaya" then Village.PRICE_BONUS else 0)
end

local function sell(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local mill = Security.near(player, World.MillPosition, Settings.SellRange)
	if not mill and not Security.near(player, World.SellPosition, Settings.SellRange) then
		Net.deny(player, "Far")
		return
	end
	local lines, total = Formula.receipt(data.Bag, Market.deal(workspace:GetServerTimeNow(), Economy.sellExtra(data, mill)))
	if total <= 0 then
		Net.deny(player, "BagEmpty")
		return
	end
	-- Kosongkan tas lebih dulu, baru bayar: permintaan kedua tidak menemukan apa-apa.
	Inventory.clearBag(player)
	Economy.addMoney(player, total)
	Economy.addXp(player, math.max(1, math.floor(total * Settings.XpPerMoneySold)))
	local best = 0
	for _, entry in lines do
		if entry.Grade == "A" then
			best += entry.Amount
		end
	end
	Economy.addReputation(player, math.floor(best / 8))
	Net.sendEvent(player, "Sold", { Lines = lines, Total = total, Mill = mill })
	Signals.fire("Sell", player, total)
end

function Economy.start()
	Net.listen("BuySeed", 6, 6, buySeed)
	Net.listen("BuyFertilizer", 6, 6, buyFertilizer)
	Net.listen("BuyUpgrade", 3, 3, buyUpgrade)
	Net.listen("BuyVehicle", 3, 3, buyVehicle)
	Net.listen("Sell", 2, 2, sell)
end

return Economy
