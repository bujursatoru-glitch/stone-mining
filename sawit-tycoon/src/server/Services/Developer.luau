--!strict
-- Perintah developer untuk menguji. Mati total bagi pemain publik: remote hanya dilayani
-- bila pemain lolos Developer.allowed, yang diperiksa ulang di setiap perintah.

local RunService = game:GetService("RunService")
local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Debug = require(Sawit.Config.Debug)
local Mutations = require(Sawit.Config.Mutations)
local Formula = require(Sawit.Formula)
local Sky = require(Sawit.Sky)
local Village = require(Sawit.Village)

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
				Economy.addXp(player, Formula.xpToNext(data.Level))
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
	-- Paksa cuaca, jam, atau acara. Nilai yang tidak dikenal mengembalikannya ke jadwal biasa.
	Weather = function(_, id)
		workspace:SetAttribute("CuacaPaksa", if table.find(Sky.Order, id) then id else nil)
	end,
	Clock = function(_, clock)
		workspace:SetAttribute("JamPaksa", if Formula.isFinite(clock) and clock >= 0 and clock < 24 then clock else nil)
	end,
	Event = function(_, id)
		workspace:SetAttribute("AcaraPaksa", if type(id) == "string" and Village.Events[id] then id else nil)
	end,
	Pest = function(player)
		local data = DataService.get(player)
		for key, tree in if data then data.Trees else {} do
			if tree.Stage ~= "Bibit" then
				tree.Pest = true
				Plot.pushTree(player, tonumber(key) :: number)
				Net.sendEvent(player, "Pest", { Spot = tonumber(key) })
				break
			end
		end
	end,
	ResetData = function(player)
		local data = DataService.get(player) :: any
		if data then
			local fresh = Schema.default(os.time()) :: any
			for key in fresh do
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
