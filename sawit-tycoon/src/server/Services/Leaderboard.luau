--!strict
-- Peringkat: pemain di server ini (langsung) dan semua server (OrderedDataStore, diperbarui berkala).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local DataService = require(script.Parent.DataService)
local Net = require(script.Parent.Net)

local STORE_NAME = "SawitPeringkat_v1"
local READ_EVERY = 120
local WRITE_EVERY = 150
local TOP = 20

type Row = { Name: string, Value: number, UserId: number }

local Leaderboard = {}
local store: any = nil
local global: { Row } = {}
local names: { [number]: string } = {}
local written: { [number]: number } = {}

local function nameOf(userId: number): string
	if not names[userId] then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		names[userId] = if ok then name else "Petani " .. userId
	end
	return names[userId]
end

local function read()
	local ok, err = pcall(function()
		local page = store:GetSortedAsync(false, TOP):GetCurrentPage()
		local rows: { Row } = {}
		for _, entry in page do
			local userId = tonumber(entry.key)
			if userId then
				table.insert(rows, { Name = nameOf(userId), Value = entry.value, UserId = userId })
			end
		end
		global = rows
	end)
	if not ok then
		warn(`[Sawit] Peringkat gagal dibaca: {err}`)
	end
end

function Leaderboard.submit(player: Player)
	local data = DataService.get(player)
	local value = if data then math.floor(data.Stats.Earned) else 0
	if not store or value <= 0 or written[player.UserId] == value then
		return
	end
	written[player.UserId] = value
	pcall(function()
		store:SetAsync(tostring(player.UserId), value)
	end)
end

function Leaderboard.forget(player: Player)
	written[player.UserId] = nil
end

local function request(player: Player)
	local rows: { Row } = {}
	for _, other in Players:GetPlayers() do
		local data = DataService.get(other)
		if data then
			table.insert(rows, { Name = other.DisplayName, Value = math.floor(data.Stats.Earned), UserId = other.UserId })
		end
	end
	table.sort(rows, function(a: Row, b: Row): boolean
		return a.Value > b.Value
	end)
	Net.sendEvent(player, "Leaderboard", { Server = rows, Global = global })
end

function Leaderboard.start()
	Net.listen("Leaderboard", 1, 3, request)
	task.spawn(function()
		if DataService.Unsaved then
			return -- Studio tanpa DataStore: hanya peringkat server
		end
		local ok, result = pcall(function()
			return DataStoreService:GetOrderedDataStore(STORE_NAME)
		end)
		if not ok then
			warn(`[Sawit] Peringkat dunia tidak tersedia: {result}`)
			return
		end
		store = result
		local sinceWrite = 0
		while true do
			read()
			sinceWrite += task.wait(READ_EVERY)
			if sinceWrite >= WRITE_EVERY then
				sinceWrite = 0
				for _, player in Players:GetPlayers() do
					Leaderboard.submit(player)
					task.wait(0.5)
				end
			end
		end
	end)
end

return Leaderboard
