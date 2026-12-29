--!strict
-- Pertumbuhan pohon. Server menghitung tiap detik; client hanya menampilkan perkiraan.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Settings = require(Sawit.Config.Economy)
local Fertilizers = require(Sawit.Config.Fertilizers)
local Tutorial = require(Sawit.Config.Tutorial)
local Formula = require(Sawit.Formula)

local DataService = require(script.Parent.DataService)
local Mutation = require(script.Parent.Mutation)
local Plot = require(script.Parent.Plot)
local Schema = require(script.Parent.Schema)

local TreeGrowth = {}
TreeGrowth.DebugSpeed = {} :: { [Player]: number }

local tutorialHarvestStep = 0
for index, step in Tutorial do
	if step.Event == "Harvest" then
		tutorialHarvestStep = index
	end
end

-- Bonus supaya panen pertama datang cepat saat tutorial.
function TreeGrowth.tutorialBonus(data: Schema.Data): number
	return if data.TutorialStep <= tutorialHarvestStep then Settings.TutorialGrowthBonus else 0
end

function TreeGrowth.rate(tree: Schema.Tree, extraBonus: number): number
	local boost = if tree.BoostLeft > 0 then Fertilizers.Kompos.GrowthBonus else 0
	return Formula.growthRate(tree.Health, boost, extraBonus)
end

-- Majukan satu pohon. Mengembalikan "ripe", "stage", "rate" (laju berubah), atau nil.
function TreeGrowth.step(tree: Schema.Tree, seconds: number, extraBonus: number, healthFloor: number): string?
	local rateBefore = TreeGrowth.rate(tree, extraBonus)
	if tree.Health > healthFloor then
		tree.Health = math.max(healthFloor, tree.Health - Settings.HealthDecayPerSecond * seconds)
	end
	if tree.MutationId then
		return nil -- buah matang menunggu dipanen, tidak pernah busuk
	end
	tree.GrowthProgress += rateBefore * seconds / Formula.stageSeconds(tree.SeedType, tree.Stage)
	tree.BoostLeft = math.max(0, tree.BoostLeft - seconds)
	if tree.GrowthProgress >= 1 then
		local nextStage = Formula.NextStage[tree.Stage]
		if nextStage then
			tree.Stage = nextStage
			tree.GrowthProgress = 0
			return "stage"
		end
		tree.GrowthProgress = 1
		return "ripe"
	end
	return if TreeGrowth.rate(tree, extraBonus) ~= rateBefore then "rate" else nil
end

-- Kejar waktu selama pemain tidak bermain. Mengembalikan jumlah pohon yang siap panen.
function TreeGrowth.catchUp(data: Schema.Data, away: number): number
	local seconds = math.clamp(away, 0, Settings.OfflineMaxSeconds)
	local ready = 0
	for _, tree in data.Trees do
		local left = seconds
		while left > 0 and not tree.MutationId do
			local slice = math.min(1, left)
			left -= slice
			if TreeGrowth.step(tree, slice, 0, Settings.HealthFloorOffline) == "ripe" then
				Mutation.roll(nil, data, tree)
			end
		end
		if left > 0 and tree.Health > Settings.HealthFloorOffline then
			tree.Health = math.max(Settings.HealthFloorOffline, tree.Health - Settings.HealthDecayPerSecond * left)
		end
		if tree.MutationId then
			ready += 1
		end
	end
	return ready
end

function TreeGrowth.tick(player: Player, seconds: number)
	local data = DataService.get(player)
	if not data then
		return
	end
	local bonus = TreeGrowth.tutorialBonus(data)
	local speed = TreeGrowth.DebugSpeed[player] or 1
	for key, tree in data.Trees do
		local change = TreeGrowth.step(tree, seconds * speed, bonus, Settings.HealthFloor)
		if change then
			local index = tonumber(key) :: number
			if change == "ripe" then
				Mutation.announce(player, Mutation.roll(player, data, tree), index)
			end
			Plot.pushTree(player, index)
		end
	end
end

function TreeGrowth.start()
	-- Laju yang ditampilkan client harus sama dengan yang dihitung di sini.
	Plot.setRateProvider(function(player: Player, data: Schema.Data, tree: Schema.Tree): number
		return TreeGrowth.rate(tree, TreeGrowth.tutorialBonus(data)) * (TreeGrowth.DebugSpeed[player] or 1)
	end)
	task.spawn(function()
		while true do
			local elapsed = task.wait(1)
			for _, player in Plot.owners() do
				TreeGrowth.tick(player, elapsed)
				local data = DataService.get(player)
				if data then
					data.Stats.PlaySeconds += elapsed
				end
			end
		end
	end)
end

return TreeGrowth
