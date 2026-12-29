--!strict
-- Isi tas, stok bibit, dan stok pupuk.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Formula = require(Sawit.Formula)
local DataService = require(script.Parent.DataService)
local State = require(script.Parent.State)

local Inventory = {}

local function add(player: Player, field: string, id: string, amount: number)
	local data = DataService.get(player) :: any
	if data then
		local total = (data[field][id] or 0) + amount
		data[field][id] = if total > 0 then total else nil
		State.mark(player)
	end
end

local function take(player: Player, field: string, id: string): boolean
	local data = DataService.get(player) :: any
	if not data or (data[field][id] or 0) < 1 then
		return false
	end
	add(player, field, id, -1)
	return true
end

function Inventory.addSeeds(player: Player, id: string, amount: number)
	add(player, "Seeds", id, amount)
end

function Inventory.takeSeed(player: Player, id: string): boolean
	return take(player, "Seeds", id)
end

function Inventory.addFertilizers(player: Player, id: string, amount: number)
	add(player, "Fertilizers", id, amount)
end

function Inventory.takeFertilizer(player: Player, id: string): boolean
	return take(player, "Fertilizers", id)
end

function Inventory.capacity(player: Player): number
	local data = DataService.get(player)
	return if data then Formula.upgradeLevel("Tas", data.Upgrades.Tas).Capacity or 0 else 0
end

function Inventory.space(player: Player): number
	local data = DataService.get(player)
	return if data then math.max(0, Inventory.capacity(player) - Formula.bagCount(data.Bag)) else 0
end

-- Masukkan tandan sebanyak yang muat; mengembalikan jumlah yang benar-benar masuk.
function Inventory.addBunches(player: Player, seedId: string, mutationId: string, amount: number): number
	local accepted = math.min(amount, Inventory.space(player))
	if accepted > 0 then
		add(player, "Bag", Formula.bagKey(seedId, mutationId), accepted)
	end
	return accepted
end

function Inventory.clearBag(player: Player)
	local data = DataService.get(player)
	if data then
		table.clear(data.Bag)
		State.mark(player)
	end
end

return Inventory
