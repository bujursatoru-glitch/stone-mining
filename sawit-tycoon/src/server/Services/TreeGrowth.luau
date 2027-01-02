--!strict
-- Pertumbuhan pohon. Server menghitung tiap detik; client hanya menampilkan perkiraan.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Settings = require(Sawit.Config.Economy)
local Fertilizers = require(Sawit.Config.Fertilizers)
local Tutorial = require(Sawit.Config.Tutorial)
local Formula = require(Sawit.Formula)
local Sky = require(Sawit.Sky)
local Village = require(Sawit.Village)

local DataService = require(script.Parent.DataService)
local Mutation = require(script.Parent.Mutation)
local Net = require(script.Parent.Net)
local Plot = require(script.Parent.Plot)
local Schema = require(script.Parent.Schema)

local TreeGrowth = {}
TreeGrowth.DebugSpeed = {} :: { [Player]: number }

local rng = Random.new()
local raining = false
local festive = false -- acara Gotong Royong sedang berjalan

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
	return Formula.growthRate(tree.Health, boost, extraBonus, tree.Pest)
end

local function bonusFor(data: Schema.Data): number
	return TreeGrowth.tutorialBonus(data) + (if festive then Village.GROWTH_BONUS else 0)
end

-- Majukan satu pohon. Mengembalikan "ripe", "stage", "rate" (laju berubah), atau nil.
function TreeGrowth.step(tree: Schema.Tree, seconds: number, extraBonus: number, healthFloor: number, rain: boolean?): string?
	local rateBefore = TreeGrowth.rate(tree, extraBonus)
	if rain then
		tree.Health = math.min(Settings.HealthMax, tree.Health + Settings.RainHealPerSecond * seconds)
	elseif tree.Health > healthFloor then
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

-- Hama datang acak pada pohon yang sudah tumbuh. Mengembalikan nomor petak yang terserang.
local function spreadPest(data: Schema.Data, seconds: number): number?
	if data.TutorialStep <= #Tutorial then
		return nil
	end
	local trees, sick = 0, 0
	local healthy: { number } = {}
	for key, tree in data.Trees do
		trees += 1
		if tree.Pest then
			sick += 1
		elseif tree.Stage ~= "Bibit" and tree.Stage ~= "Kecil" then
			table.insert(healthy, tonumber(key) :: number)
		end
	end
	if #healthy == 0 or sick + 1 > math.max(1, trees * Settings.PestMaxShare) then
		return nil
	end
	local chance = 1 - (1 - Settings.PestChancePerMinute * (if raining then 0.3 else 1)) ^ (#healthy * seconds / 60)
	if rng:NextNumber() >= chance then
		return nil
	end
	local index = healthy[1 + math.floor(rng:NextNumber() * #healthy) % #healthy]
	data.Trees[tostring(index)].Pest = true
	return index
end

function TreeGrowth.tick(player: Player, seconds: number)
	local data = DataService.get(player)
	if not data then
		return
	end
	local bonus = bonusFor(data)
	local speed = TreeGrowth.DebugSpeed[player] or 1
	for key, tree in data.Trees do
		local change = TreeGrowth.step(tree, seconds * speed, bonus, Settings.HealthFloor, raining)
		if change then
			local index = tonumber(key) :: number
			if change == "ripe" then
				Mutation.announce(player, Mutation.roll(player, data, tree), index)
			end
			Plot.pushTree(player, index)
		end
	end
	local sick = spreadPest(data, seconds)
	if sick then
		Plot.pushTree(player, sick)
		Net.sendEvent(player, "Pest", { Spot = sick })
	end
end

-- Cuaca atau acara berganti: laju dan kesehatan semua pohon berubah, jadi siarkan ulang.
local function watchVillage()
	local rain = Sky.now().Rain > 0.15
	local event = Village.current(workspace:GetServerTimeNow(), workspace:GetAttribute("AcaraPaksa") :: string?)
	local party = event ~= nil and event.Id == "GotongRoyong"
	if rain == raining and party == festive then
		return
	end
	raining, festive = rain, party
	for _, player in Plot.owners() do
		local data = DataService.get(player)
		for key in if data then data.Trees else {} do
			Plot.pushTree(player, tonumber(key) :: number)
		end
	end
end

function TreeGrowth.start()
	-- Laju yang ditampilkan client harus sama dengan yang dihitung di sini.
	Plot.setRateProvider(function(player: Player, data: Schema.Data, tree: Schema.Tree): number
		return TreeGrowth.rate(tree, bonusFor(data)) * (TreeGrowth.DebugSpeed[player] or 1)
	end)
	Plot.setHealthProvider(function(player: Player): number
		return (if raining then Settings.RainHealPerSecond else -Settings.HealthDecayPerSecond) * (TreeGrowth.DebugSpeed[player] or 1)
	end)
	task.spawn(function()
		while true do
			local elapsed = task.wait(1)
			watchVillage()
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
