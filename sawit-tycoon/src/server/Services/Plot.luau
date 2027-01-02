--!strict
-- Kepemilikan kebun dan petak. Keadaan pohon disiarkan lewat Attribute pada Part petak;
-- client membangun model pohonnya sendiri dari situ.

local CollectionService = game:GetService("CollectionService")
local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local World = require(Sawit.Config.World)
local Formula = require(Sawit.Formula)
local Strings = require(Sawit.Strings)

local DataService = require(script.Parent.DataService)
local Net = require(script.Parent.Net)
local Schema = require(script.Parent.Schema)
local Security = require(script.Parent.Security)
local Signals = require(script.Parent.Signals)
local State = require(script.Parent.State)

local Plot = {}

local owners: { [number]: Player } = {}
local plotOf: { [Player]: number } = {}
local spots: { [number]: { [number]: BasePart } } = {}
local signs: { [number]: TextLabel } = {}
local rateProvider: (Player, Schema.Data, Schema.Tree) -> number = function()
	return 1
end

local healthProvider: (Player) -> number = function()
	return 0
end

local TREE_ATTRIBUTES = {
	"TreeId", "SeedType", "Stage", "GrowthProgress", "GrowthRate", "Health", "HealthRate", "TreeLevel", "MutationId",
	"Yield", "Boosted", "Luck", "Pest", "Bunches",
}

function Plot.setRateProvider(provider: (Player, Schema.Data, Schema.Tree) -> number)
	rateProvider = provider
end

-- Perubahan kesehatan per detik, supaya client bisa memperkirakan tanpa kiriman terus-menerus.
function Plot.setHealthProvider(provider: (Player) -> number)
	healthProvider = provider
end

function Plot.bind(map: Instance)
	for _, instance in CollectionService:GetTagged("SawitSpot") do
		if instance:IsA("BasePart") and instance:IsDescendantOf(map) then
			local plotIndex = instance:GetAttribute("Plot") :: number
			spots[plotIndex] = spots[plotIndex] or {}
			spots[plotIndex][instance:GetAttribute("Spot") :: number] = instance
		end
	end
	for _, instance in CollectionService:GetTagged("SawitPlotSign") do
		if instance:IsA("TextLabel") and instance:IsDescendantOf(map) then
			signs[instance:GetAttribute("Plot") :: number] = instance
		end
	end
	for index = 1, World.MaxPlots do
		assert(spots[index], `Peta tidak punya petak untuk kebun {index}`)
		Plot.refreshLand(index)
	end
end

function Plot.indexOf(player: Player): number?
	return plotOf[player]
end

function Plot.owners(): { Player }
	local list = {}
	for _, player in owners do
		table.insert(list, player)
	end
	return list
end

function Plot.spotCount(player: Player): number
	local data = DataService.get(player)
	return if data then Formula.upgradeLevel("Lahan", data.Upgrades.Lahan).Spots or 0 else 0
end

function Plot.spotPosition(player: Player, spotIndex: number): Vector3
	return World.spotCFrame(plotOf[player], spotIndex).Position
end

function Plot.tree(player: Player, spotIndex: number): Schema.Tree?
	local data = DataService.get(player)
	return if data then data.Trees[tostring(spotIndex)] else nil
end

-- Tampilkan petak sesuai level lahan pemiliknya.
function Plot.refreshLand(plotIndex: number)
	local owner = owners[plotIndex]
	local open = if owner then Plot.spotCount(owner) else 0
	for spotIndex, part in spots[plotIndex] do
		local unlocked = spotIndex <= open
		part.Transparency = if unlocked then 0 else 1
		part.CanQuery = unlocked
		part:SetAttribute("Unlocked", unlocked)
	end
	local sign = signs[plotIndex]
	if sign then
		sign.Text = if owner
			then Strings.get("id", "signPlot", { player = owner.DisplayName })
			else Strings.get("id", "signPlotFree")
	end
end

function Plot.pushTree(player: Player, spotIndex: number)
	local plotIndex = plotOf[player]
	local part = plotIndex and spots[plotIndex][spotIndex]
	local data = DataService.get(player)
	if not part or not data then
		return
	end
	local tree = data.Trees[tostring(spotIndex)]
	if tree then
		part:SetAttribute("TreeId", tree.Id)
		part:SetAttribute("SeedType", tree.SeedType)
		part:SetAttribute("Stage", tree.Stage)
		part:SetAttribute("GrowthProgress", tree.GrowthProgress)
		part:SetAttribute("GrowthRate", if tree.MutationId then 0 else rateProvider(player, data, tree))
		part:SetAttribute("Health", tree.Health)
		part:SetAttribute("HealthRate", healthProvider(player))
		part:SetAttribute("TreeLevel", tree.TreeLevel)
		part:SetAttribute("MutationId", tree.MutationId)
		part:SetAttribute("Yield", tree.Yield)
		part:SetAttribute("Boosted", tree.BoostLeft > 0)
		part:SetAttribute("Luck", tree.Luck)
		part:SetAttribute("Pest", tree.Pest)
		part:SetAttribute("Bunches", tree.Bunches)
	else
		for _, name in TREE_ATTRIBUTES do
			part:SetAttribute(name, nil)
		end
	end
	part:SetAttribute("Stamp", workspace:GetServerTimeNow())
	-- Client hanya mendengarkan Rev, yang selalu diubah terakhir.
	part:SetAttribute("Rev", ((part:GetAttribute("Rev") :: number?) or 0) + 1)
end

function Plot.assign(player: Player): number?
	for index = 1, World.MaxPlots do
		if not owners[index] then
			owners[index] = player
			plotOf[player] = index
			return index
		end
	end
	return nil
end

function Plot.open(player: Player)
	local index = plotOf[player]
	Plot.refreshLand(index)
	for spotIndex in spots[index] do
		Plot.pushTree(player, spotIndex)
	end
	State.setExtra(player, "Plot", index)
end

function Plot.release(player: Player)
	local index = plotOf[player]
	if not index then
		return
	end
	owners[index] = nil
	plotOf[player] = nil
	for _, part in spots[index] do
		for _, name in TREE_ATTRIBUTES do
			part:SetAttribute(name, nil)
		end
		part:SetAttribute("Rev", ((part:GetAttribute("Rev") :: number?) or 0) + 1)
	end
	Plot.refreshLand(index)
end

function Plot.teleportHome(player: Player)
	local index = plotOf[player]
	local character = player.Character
	if index and character and Security.position(player) then
		-- Hadapkan pemain ke barisan pohon
		character:PivotTo(World.gateCFrame(index) * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, math.pi, 0))
	end
end

function Plot.start()
	Net.listen("GoHome", 0.5, 2, Plot.teleportHome)
	-- Lahan yang baru dibeli langsung terbuka, tanpa perlu masuk ulang
	Signals.on("BuyUpgrade", function(player: Player, upgradeId: string)
		local index = plotOf[player]
		if upgradeId == "Lahan" and index then
			Plot.refreshLand(index)
		end
	end)
end

return Plot
