--!strict
-- Perintah developer untuk menguji. Mati total bagi pemain publik: remote hanya dilayani
-- bila pemain lolos Developer.allowed, yang diperiksa ulang di setiap perintah.

local RunService = game:GetService("RunService")
local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Debug = require(Sawit.Config.Debug)
local Mutations = require(Sawit.Config.Mutations)

local DataService = require(script.Parent.DataService)
local Economy = require(script.Parent.Economy)
local Mutation = require(script.Parent.Mutation)
local Net = require(script.Parent.Net)
local Plot = require(script.Parent.Plot)
local Schema = require(script.Parent.Schema)
local Security = require(script.Parent.Security)
local State = require(script.Parent.State)
local TreeGrowth = require(script.Parent.TreeGrowth)

local Developer = {}

function Developer.allowed(player: Player): boolean
	return (Debug.AllowInStudio and RunService:IsStudio()) or table.find(Debug.DeveloperUserIds, player.UserId) ~= nil
end

local commands: { [string]: (Player, any) -> () } = {
	Money = function(player)
		Economy.addMoney(player, 5_000_000)
	end,
	Level = function(player)
		local data = DataService.get(player)
		if data then
			for _ = 1, 5 do
				Economy.addXp(player, require(Sawit.Formula).xpToNext(data.Level))
			end
		end
	end,
	Speed = function(player)
		TreeGrowth.DebugSpeed[player] = if TreeGrowth.DebugSpeed[player] then nil else 15
		State.setExtra(player, "DebugSpeed", TreeGrowth.DebugSpeed[player] ~= nil)
		local data = DataService.get(player)
		for key in if data then data.Trees else {} do
			Plot.pushTree(player, tonumber(key) :: number)
		end
	end,
	Mutation = function(player, id)
		if Security.isId(id, Mutations) then
			Mutation.force(player, id)
		end
	end,
	ResetData = function(player)
		local data = DataService.get(player) :: any
		if data then
			local fresh = Schema.default(os.time()) :: any
			for key in table.clone(data) do
				data[key] = fresh[key]
			end
			Plot.open(player)
			State.mark(player)
		end
	end,
}

function Developer.start()
	Net.listen("Developer", 5, 5, function(player: Player, command: any, argument: any)
		if Developer.allowed(player) and type(command) == "string" and commands[command] then
			commands[command](player, argument)
		end
	end)
end

function Developer.forget(player: Player)
	TreeGrowth.DebugSpeed[player] = nil
end

return Developer
