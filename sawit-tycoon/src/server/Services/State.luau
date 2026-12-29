--!strict
-- Mengirim ringkasan data ke client pemiliknya, paling sering 10 kali per detik.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataService = require(script.Parent.DataService)
local Net = require(script.Parent.Net)
local Formula = require(game:GetService("ReplicatedStorage"):WaitForChild("Sawit").Formula)

local State = {}
local dirty: { [Player]: boolean } = {}
local extras: { [Player]: { [string]: any } } = {}

function State.mark(player: Player)
	dirty[player] = true
end

function State.setExtra(player: Player, key: string, value: any)
	extras[player] = extras[player] or {}
	extras[player][key] = value
	dirty[player] = true
end

function State.forget(player: Player)
	dirty[player] = nil
	extras[player] = nil
end

local function leaderstat(player: Player, name: string, value: number)
	local folder = player:FindFirstChild("leaderstats")
	if not folder then
		local created = Instance.new("Folder")
		created.Name = "leaderstats"
		created.Parent = player
		folder = created
	end
	local stat = (folder :: Instance):FindFirstChild(name) :: IntValue?
	if not stat then
		local created = Instance.new("IntValue")
		created.Name = name
		created.Parent = folder
		stat = created
	end
	(stat :: IntValue).Value = value
end

local function flush(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local snapshot: { [string]: any } = {
		Money = data.Money,
		Level = data.Level,
		XP = data.XP,
		Seeds = data.Seeds,
		Fertilizers = data.Fertilizers,
		Bag = data.Bag,
		Upgrades = data.Upgrades,
		Codex = data.Codex,
		Pity = data.Pity,
		TutorialStep = data.TutorialStep,
		Settings = data.Settings,
		Unsaved = DataService.Unsaved,
	}
	for key, value in extras[player] or {} do
		snapshot[key] = value
	end
	Net.sendState(player, snapshot)
	leaderstat(player, "Level", data.Level)
	leaderstat(player, "Rupiah", data.Money)
	player:SetAttribute("BagFill", Formula.bagCount(data.Bag))
end

function State.start()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(delta)
		elapsed += delta
		if elapsed < 0.1 then
			return
		end
		elapsed = 0
		for player in dirty do
			dirty[player] = nil
			if player.Parent == Players then
				flush(player)
			end
		end
	end)
end

return State
