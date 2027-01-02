--!strict
-- Misi harian dan kode hadiah. Kemajuan hanya bergerak lewat sinyal server.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Fertilizers = require(Sawit.Config.Fertilizers)
local Quests = require(Sawit.Config.Quests)
local Seeds = require(Sawit.Config.Seeds)
local Formula = require(Sawit.Formula)
local QuestBook = require(Sawit.QuestBook)
local Village = require(Sawit.Village)

local DataService = require(script.Parent.DataService)
local Economy = require(script.Parent.Economy)
local Inventory = require(script.Parent.Inventory)
local Net = require(script.Parent.Net)
local Signals = require(script.Parent.Signals)
local State = require(script.Parent.State)

-- Kode hadiah. Ditaruh di server supaya tidak bisa dibaca pemain. Until = batas waktu (detik Unix).
type Code = { Money: number?, Seeds: { [string]: number }?, Fertilizers: { [string]: number }?, Until: number? }
local CODES: { [string]: Code } = {
	SAWITMAJU = { Money = 15_000, Seeds = { Dura = 2 } },
	DESAKITA = { Fertilizers = { Kompos = 5 } },
	PANENRAYA = { Money = 25_000, Fertilizers = { Kompos = 2 } },
}

local Daily = {}

-- Ganti hari: misi kemarin dibuang.
function Daily.refresh(player: Player)
	local data = DataService.get(player)
	local today = Village.day(os.time())
	if data and data.Daily.Day ~= today then
		data.Daily = { Day = today, Progress = {}, Claimed = {} }
		State.mark(player)
	end
end

local function advance(player: Player, event: string, amount: number)
	local data = DataService.get(player)
	if not data then
		return
	end
	Daily.refresh(player)
	for _, entry in QuestBook.today(data.Daily.Day, data.Level) do
		if entry.Quest.Event == event then
			local id = entry.Quest.Id
			local before = data.Daily.Progress[id] or 0
			if before < entry.Goal then
				data.Daily.Progress[id] = math.min(entry.Goal, before + amount)
				State.mark(player)
				if data.Daily.Progress[id] >= entry.Goal then
					Net.sendEvent(player, "QuestReady", { Id = id })
				end
			end
		end
	end
end

local function claim(player: Player, questId: any)
	local data = DataService.get(player)
	if not data or type(questId) ~= "string" then
		return
	end
	Daily.refresh(player)
	for _, entry in QuestBook.today(data.Daily.Day, data.Level) do
		if entry.Quest.Id == questId and not data.Daily.Claimed[questId] and (data.Daily.Progress[questId] or 0) >= entry.Goal then
			data.Daily.Claimed[questId] = true
			Economy.addMoney(player, entry.Money)
			Economy.addReputation(player, entry.Reputation)
			Economy.addXp(player, 4 + data.Level * 2)
			Net.sendEvent(player, "QuestClaimed", { Id = questId, Money = entry.Money, Reputation = entry.Reputation })
			return
		end
	end
end

local function redeem(player: Player, text: any)
	local data = DataService.get(player)
	if not data or type(text) ~= "string" or #text > 32 then
		return
	end
	local key = string.upper((string.gsub(text, "%s+", "")))
	local code = CODES[key]
	if not code or (code.Until and os.time() > code.Until) then
		Net.deny(player, "CodeWrong")
		return
	end
	if data.Codes[key] then
		Net.deny(player, "CodeUsed")
		return
	end
	data.Codes[key] = true
	if code.Money then
		Economy.addMoney(player, code.Money)
	end
	for id, amount in code.Seeds or {} do
		assert(Seeds[id], id)
		Inventory.addSeeds(player, id, amount)
	end
	for id, amount in code.Fertilizers or {} do
		assert(Fertilizers[id], id)
		Inventory.addFertilizers(player, id, amount)
	end
	Net.sendEvent(player, "CodeDone", { Code = key, Money = code.Money or 0, Seeds = code.Seeds, Fertilizers = code.Fertilizers })
end

function Daily.start()
	local hooked: { [string]: boolean } = {}
	for _, quest in Quests do
		if not hooked[quest.Event] then
			hooked[quest.Event] = true
			Signals.on(quest.Event, function(player: Player, amount: any)
				advance(player, quest.Event, if Formula.isFinite(amount) then amount else 1)
			end)
		end
	end
	Net.listen("ClaimQuest", 3, 3, claim)
	Net.listen("Code", 0.5, 3, redeem)
end

return Daily
