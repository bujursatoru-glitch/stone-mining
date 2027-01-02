--!strict
-- Aksi di kebun: Tanam, Siram, Pupuk, Panen, Tebang.
-- Client hanya mengirim nomor petak; semua hasil dihitung dari data server.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Settings = require(Sawit.Config.Economy)
local Seeds = require(Sawit.Config.Seeds)
local Fertilizers = require(Sawit.Config.Fertilizers)
local World = require(Sawit.Config.World)
local Formula = require(Sawit.Formula)

local DataService = require(script.Parent.DataService)
local Economy = require(script.Parent.Economy)
local Inventory = require(script.Parent.Inventory)
local Mutation = require(script.Parent.Mutation)
local Net = require(script.Parent.Net)
local Plot = require(script.Parent.Plot)
local Pose = require(script.Parent.Pose)
local Schema = require(script.Parent.Schema)
local Security = require(script.Parent.Security)
local Signals = require(script.Parent.Signals)

local Harvest = {}

type Candidate = { Index: number, Distance: number }

local nextHarvest: { [Player]: number } = {}
local nextWater: { [Player]: number } = {}
local queued: { [Player]: boolean } = {}

local function toolStats(data: Schema.Data)
	return Formula.upgradeLevel("Alat", data.Upgrades.Alat)
end

-- Petak harus sah, terbuka, di kebun milik pemain sendiri, dan dalam jangkauan.
-- Karena nomor petak selalu dibaca di kebun pengirim, kebun orang lain tidak bisa disentuh.
local function checkSpot(player: Player, spotIndex: any): Schema.Data?
	local data = DataService.get(player)
	if not data or not Plot.indexOf(player) then
		return nil
	end
	if not Security.isIndex(spotIndex, World.MaxSpots) or spotIndex > Plot.spotCount(player) then
		return nil
	end
	if not Security.near(player, Plot.spotPosition(player, spotIndex), toolStats(data).Range or 0) then
		Net.deny(player, "Far")
		return nil
	end
	return data
end

function Harvest.plant(player: Player, spotIndex: any, seedId: any)
	local data = checkSpot(player, spotIndex)
	if not data or not Security.isId(seedId, Seeds) then
		return
	end
	if data.Trees[tostring(spotIndex)] then
		-- Client mengira petak ini kosong: kirim ulang keadaannya supaya tombolnya benar lagi
		Plot.pushTree(player, spotIndex)
		return
	end
	if not Inventory.takeSeed(player, seedId) then
		Net.deny(player, "NoSeed")
		return
	end
	data.Trees[tostring(spotIndex)] = Schema.newTree(seedId, data.NextTreeId)
	data.NextTreeId += 1
	Pose.play(player, "Tanam")
	data.Stats.Planted += 1
	Plot.pushTree(player, spotIndex)
	Net.sendEvent(player, "Planted", { Spot = spotIndex, Seed = seedId })
	Signals.fire("Plant", player)
end

-- spotIndex = pohon yang dituju pemain. Pohon itu selalu ikut disiram walau alat pemain
-- menjangkau lebih jauh daripada radius siram.
function Harvest.water(player: Player, spotIndex: any)
	local data = DataService.get(player)
	local position = Security.position(player)
	if not data or not position or not Plot.indexOf(player) then
		return
	end
	local now = os.clock()
	if now < (nextWater[player] or 0) then
		return
	end
	nextWater[player] = now + Settings.WaterCooldown * 0.8
	local aimed = if Security.isIndex(spotIndex, World.MaxSpots) then spotIndex else 0
	local reach = math.max(Settings.WaterRange, toolStats(data).Range or 0)
	local watered = {}
	for key, tree in data.Trees do
		local index = tonumber(key) :: number
		local range = if index == aimed then reach else Settings.WaterRange
		if tree.Health < Settings.HealthMax - 5 and Security.near(player, Plot.spotPosition(player, index), range) then
			-- Menyiram pohon yang haus juga memajukan fasenya, jadi merawat selalu terasa berguna
			if tree.Health < Settings.HealthThirsty and not tree.MutationId then
				tree.GrowthProgress = math.min(0.98, tree.GrowthProgress + Settings.WaterProgress)
			end
			tree.Health = Settings.HealthMax
			Plot.pushTree(player, index)
			table.insert(watered, index)
		end
	end
	if #watered == 0 then
		Net.deny(player, "HealthyAlready")
		return
	end
	Pose.play(player, "Siram")
	Net.sendEvent(player, "Watered", { Spots = watered })
	Signals.fire("Water", player, #watered)
end

function Harvest.fertilize(player: Player, spotIndex: any, fertilizerId: any)
	local data = checkSpot(player, spotIndex)
	if not data or not Security.isId(fertilizerId, Fertilizers) then
		return
	end
	local tree = data.Trees[tostring(spotIndex)]
	if not tree or tree.MutationId then
		return
	end
	local fertilizer = Fertilizers[fertilizerId]
	if (fertilizer.Seconds > 0 and tree.BoostLeft > 0) or (fertilizer.Luck > 0 and tree.Luck > 0) then
		Net.deny(player, "FertilizerActive")
		return
	end
	if not Inventory.takeFertilizer(player, fertilizerId) then
		Net.deny(player, "NoFertilizer")
		return
	end
	Pose.play(player, "Tanam")
	tree.BoostLeft += fertilizer.Seconds
	tree.Luck += fertilizer.Luck
	Plot.pushTree(player, spotIndex)
	Net.sendEvent(player, "Fertilized", { Spot = spotIndex, Fertilizer = fertilizerId })
end

-- Obati hama dengan biaya perawatan.
function Harvest.treat(player: Player, spotIndex: any)
	local data = checkSpot(player, spotIndex)
	local tree = data and data.Trees[tostring(spotIndex)]
	if not data or not tree or not tree.Pest then
		return
	end
	local cost = Seeds[tree.SeedType].CareCost
	if not Economy.charge(player, cost, 1) then
		return
	end
	tree.Pest = false
	Pose.play(player, "Siram")
	Economy.addReputation(player, 1)
	Plot.pushTree(player, spotIndex)
	Net.sendEvent(player, "Treated", { Spot = spotIndex, Cost = cost })
	Signals.fire("Treat", player)
end

-- Panen satu pohon. Mengembalikan jumlah tandan yang masuk tas.
local function harvestTree(player: Player, data: Schema.Data, spotIndex: number): number
	local tree = data.Trees[tostring(spotIndex)]
	if not tree or not tree.MutationId then
		return 0
	end
	local mutationId = tree.MutationId :: string
	local grade = Formula.gradeFor(tree.Health, tree.Pest)
	local accepted = Inventory.addBunches(player, tree.SeedType, mutationId, grade, tree.Yield)
	if accepted <= 0 then
		return 0
	end
	tree.Yield -= accepted
	tree.Bunches += accepted
	data.Stats.Harvested += accepted
	if tree.Yield <= 0 then
		-- Pohon habis dipanen: mulai berbuah lagi
		tree.MutationId = nil
		tree.Yield = 0
		tree.GrowthProgress = 0
		if tree.Health >= Settings.HealthThirsty then
			tree.Care += 1
			local level = Formula.treeLevelFromCare(tree.Care)
			if level > tree.TreeLevel then
				tree.TreeLevel = level
				Net.sendEvent(player, "TreeLevelUp", { Spot = spotIndex, Level = level })
			end
		end
		Mutation.recordHarvest(player, mutationId)
	end
	Economy.addXp(player, Seeds[tree.SeedType].Xp * accepted)
	Plot.pushTree(player, spotIndex)
	Net.sendEvent(player, "Harvested", {
		Spot = spotIndex,
		Seed = tree.SeedType,
		Mutation = mutationId,
		Grade = grade,
		Amount = accepted,
	})
	if grade == "A" then
		Signals.fire("GradeA", player, accepted)
	end
	return accepted
end

function Harvest.harvest(player: Player, spotIndex: any)
	local data = checkSpot(player, spotIndex)
	if not data then
		return
	end
	local tree = data.Trees[tostring(spotIndex)]
	if not tree or not tree.MutationId then
		Net.deny(player, "NotReady")
		return
	end
	local stats = toolStats(data)
	local now = os.clock()
	local early = (nextHarvest[player] or 0) - now
	if early > 0 then
		-- Ketukan yang datang sedikit terlalu cepat ditunda, bukan dibuang
		if early < 0.5 and not queued[player] then
			queued[player] = true
			task.delay(early + 0.02, function()
				queued[player] = nil
				Harvest.harvest(player, spotIndex)
			end)
		end
		return
	end
	if Inventory.space(player) <= 0 then
		Net.deny(player, "BagFull")
		return
	end
	-- Sedikit kelonggaran supaya tombol yang ditahan tidak kehilangan ayunan karena latensi
	nextHarvest[player] = now + (stats.HarvestSeconds or 1) * 0.9
	Pose.play(player, "Panen")
	local harvested = harvestTree(player, data, spotIndex)

	-- Alat yang lebih baik ikut memanen pohon matang terdekat
	local extra = (stats.TreesPerSwing or 1) - 1
	if extra > 0 then
		local center = Security.position(player)
		local candidates: { Candidate } = {}
		for key, other in data.Trees do
			local index = tonumber(key) :: number
			if center and other.MutationId and index ~= spotIndex then
				local distance = (Plot.spotPosition(player, index) - center) * Vector3.new(1, 0, 1)
				if distance.Magnitude <= (stats.Range or 0) then
					table.insert(candidates, { Index = index, Distance = distance.Magnitude })
				end
			end
		end
		table.sort(candidates, function(a: Candidate, b: Candidate)
			return a.Distance < b.Distance
		end)
		for index = 1, math.min(extra, #candidates) do
			harvested += harvestTree(player, data, candidates[index].Index)
		end
	end
	if harvested > 0 then
		Signals.fire("Harvest", player, harvested)
	end
end

function Harvest.cut(player: Player, spotIndex: any)
	local data = checkSpot(player, spotIndex)
	if not data or not data.Trees[tostring(spotIndex)] then
		return
	end
	data.Trees[tostring(spotIndex)] = nil
	Pose.play(player, "Tebang")
	Plot.pushTree(player, spotIndex)
	Net.sendEvent(player, "Cut", { Spot = spotIndex })
	Economy.rescue(player)
end

function Harvest.forget(player: Player)
	nextHarvest[player] = nil
	nextWater[player] = nil
	queued[player] = nil
end

function Harvest.start()
	Net.listen("Plant", 6, 8, Harvest.plant)
	Net.listen("Water", 2, 3, Harvest.water)
	Net.listen("Fertilize", 4, 5, Harvest.fertilize)
	Net.listen("Harvest", 6, 8, Harvest.harvest)
	Net.listen("Treat", 4, 5, Harvest.treat)
	Net.listen("Cut", 2, 2, Harvest.cut)
end

return Harvest
