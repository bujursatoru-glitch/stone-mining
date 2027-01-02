--!strict
-- Mengirim ringkasan data ke client pemiliknya, paling sering 10 kali per detik.
-- Hanya bagian yang berubah yang dikirim; permintaan "Ready" mengirim ulang semuanya.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataService = require(script.Parent.DataService)
local Net = require(script.Parent.Net)
local Formula = require(game:GetService("ReplicatedStorage"):WaitForChild("Sawit").Formula)

local State = {}
local dirty: { [Player]: boolean } = {}
local extras: { [Player]: { [string]: any } } = {}
local sent: { [Player]: { [string]: any } } = {}

local FIELDS = {
	"Money", "Level", "XP", "Seeds", "Fertilizers", "Bag", "Upgrades", "Codex", "Pity", "TutorialStep",
	"Settings", "Reputation", "Vehicles", "Daily", "Orders", "Friends", "Stats",
}

function State.mark(player: Player)
	dirty[player] = true
end

function State.resend(player: Player)
	sent[player] = nil
	dirty[player] = true
end

function State.setExtra(player: Player, key: string, value: any)
	extras[player] = extras[player] or {}
	if extras[player][key] ~= value then
		extras[player][key] = value
		dirty[player] = true
	end
end

function State.forget(player: Player)
	dirty[player] = nil
	extras[player] = nil
	sent[player] = nil
end

local function leaderstat(player: Player, name: string, value: number)
	local folder = player:FindFirstChild("leaderstats")
	if not folder then
		local created = Instance.new("Folder")
		created.Name = "leaderstats"
		created.Parent = player
		folder = created
	end
	local stat = (folder :: Instance):FindFirstChild(name) :: NumberValue?
	if not stat then
		local created = Instance.new("NumberValue") -- uang bisa melewati batas IntValue
		created.Name = name
		created.Parent = folder
		stat = created
	end
	(stat :: NumberValue).Value = value
end

local function flush(player: Player)
	local data = DataService.get(player) :: any
	if not data then
		return
	end
	local last = sent[player]
	if not last then
		last = {}
		sent[player] = last
	end
	local patch: { [string]: any } = {}
	local changed = false
	local function offer(key: string, value: any)
		local print: any = if type(value) == "table" then HttpService:JSONEncode(value) else value
		if last[key] ~= print then
			last[key] = print
			patch[key] = value
			changed = true
		end
	end
	for _, key in FIELDS do
		offer(key, data[key])
	end
	offer("Unsaved", DataService.Unsaved)
	for key, value in extras[player] or {} do
		offer(key, value)
	end
	if not changed then
		return
	end
	Net.sendState(player, patch)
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
