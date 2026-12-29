--!strict
-- Undian mutasi (hanya di server), Meter Mutasi, dan hadiah Plant Codex.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Settings = require(Sawit.Config.Economy)
local Mutations = require(Sawit.Config.Mutations)
local Formula = require(Sawit.Formula)

local DataService = require(script.Parent.DataService)
local Economy = require(script.Parent.Economy)
local Net = require(script.Parent.Net)
local Schema = require(script.Parent.Schema)
local State = require(script.Parent.State)

local Mutation = {}
local rng = Random.new()
local forced: { [any]: string } = {} -- hanya dipakai mode developer

-- Murni terhadap `u` (0..1) supaya bisa diuji: mengisi hasil buah pada pohon yang matang.
function Mutation.ripen(data: Schema.Data, tree: Schema.Tree, u: number, forcedId: string?): string
	local luck = Formula.luckFor(tree.SeedType, tree.TreeLevel, tree.Health, tree.Luck)
	local odds = Formula.odds(luck, data.Pity >= Settings.PityLimit)
	local id = forcedId or Formula.pick(odds, u)
	tree.MutationId = id
	tree.Yield = Formula.yieldFor(tree.SeedType, tree.TreeLevel, tree.Health)
	tree.GrowthProgress = 1
	tree.Luck = 0
	if id == "Normal" then
		data.Pity = math.min(Settings.PityLimit, data.Pity + 1)
	else
		data.Pity = 0
	end
	return id
end

function Mutation.roll(player: Player?, data: Schema.Data, tree: Schema.Tree): string
	local forcedId = if player then forced[player] else nil
	if player then
		forced[player] = nil
	end
	return Mutation.ripen(data, tree, rng:NextNumber(), forcedId)
end

function Mutation.force(player: Player, id: string)
	forced[player] = id
end

function Mutation.forget(player: Player)
	forced[player] = nil
end

-- Beri tahu pemilik, dan seluruh server untuk mutasi yang patut dirayakan.
function Mutation.announce(player: Player, id: string, spotIndex: number)
	State.mark(player)
	if id == "Normal" then
		return
	end
	Net.sendEvent(player, "Mutation", { Id = id, Spot = spotIndex })
	if Mutations[id].Announce then
		Net.sendEventToOthers(player, "ServerMutation", { Id = id, Player = player.DisplayName })
	end
end

function Mutation.recordHarvest(player: Player, id: string)
	local data = DataService.get(player)
	if not data or id == "Normal" then
		if data then
			local entry = data.Codex.Normal or { Count = 0, Rewards = 0 }
			entry.Count += 1
			data.Codex.Normal = entry
		end
		return
	end
	local entry = data.Codex[id] or { Count = 0, Rewards = 0 }
	data.Codex[id] = entry
	entry.Count += 1
	local milestone = Settings.CodexMilestones[entry.Rewards + 1]
	if milestone and entry.Count >= milestone then
		entry.Rewards += 1
		local reward = Settings.CodexReward[id][entry.Rewards]
		Economy.addMoney(player, reward)
		Net.sendEvent(player, "CodexReward", { Id = id, Reward = reward })
	end
	State.mark(player)
end

return Mutation
