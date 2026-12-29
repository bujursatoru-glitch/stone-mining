--!strict
-- Salinan data pemain di client (hanya untuk ditampilkan) dan pintu ke server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Sawit = ReplicatedStorage:WaitForChild("Sawit")
local Formula = require(Sawit.Formula)
local Format = require(Sawit.Format)
local Strings = require(Sawit.Strings)

export type State = {
	Money: number,
	Level: number,
	XP: number,
	Seeds: { [string]: number },
	Fertilizers: { [string]: number },
	Bag: { [string]: number },
	Upgrades: { [string]: number },
	Codex: { [string]: { Count: number, Rewards: number } },
	Pity: number,
	TutorialStep: number,
	Settings: { Sfx: number, Music: number, Graphics: string, Language: string },
	Plot: number?,
	Unsaved: boolean?,
	Developer: boolean?,
	DebugSpeed: boolean?,
	ReadyOnJoin: number?,
}

local Store = {}
local remotes = ReplicatedStorage:WaitForChild("SawitRemotes")
local listeners: { (State) -> () } = {}
local eventListeners: { [string]: { (any) -> () } } = {}

Store.state = nil :: State?
Store.language = "id"
Store.selectedSeed = nil :: string?

function Store.send(name: string, ...: any)
	(remotes:WaitForChild(name) :: RemoteEvent):FireServer(...)
end

function Store.onState(callback: (State) -> ())
	table.insert(listeners, callback)
	if Store.state then
		callback(Store.state)
	end
end

function Store.onEvent(kind: string, callback: (any) -> ())
	eventListeners[kind] = eventListeners[kind] or {}
	table.insert(eventListeners[kind], callback)
end

-- Kejadian lokal (bukan dari server), misalnya pesan "terlalu jauh".
function Store.emit(kind: string, payload: any)
	for _, callback in eventListeners[kind] or {} do
		task.spawn(callback, payload)
	end
end

function Store.text(key: string, params: { [string]: any }?): string
	return Strings.get(Store.language, key, params)
end

function Store.money(value: number): string
	return Format.money(value, Store.language)
end

function Store.capacity(): number
	local state = Store.state
	return if state then Formula.upgradeLevel("Tas", state.Upgrades.Tas).Capacity or 0 else 0
end

function Store.bagCount(): number
	local state = Store.state
	return if state then Formula.bagCount(state.Bag) else 0
end

function Store.tool()
	local state = Store.state
	return Formula.upgradeLevel("Alat", if state then state.Upgrades.Alat else 1)
end

-- Bibit yang akan ditanam: pilihan pemain bila masih ada, kalau tidak yang terbaik.
function Store.currentSeed(): string?
	local state = Store.state
	if not state then
		return nil
	end
	local selected = Store.selectedSeed
	if selected and (state.Seeds[selected] or 0) > 0 then
		return selected
	end
	for index = #Formula.SeedOrder, 1, -1 do
		local id = Formula.SeedOrder[index]
		if (state.Seeds[id] or 0) > 0 then
			return id
		end
	end
	return nil
end

function Store.refresh()
	local state = Store.state
	if state then
		for _, callback in listeners do
			callback(state)
		end
	end
end

function Store.start()
	(remotes:WaitForChild("State") :: RemoteEvent).OnClientEvent:Connect(function(state: State)
		Store.state = state
		Store.language = state.Settings.Language
		Store.refresh()
	end);
	(remotes:WaitForChild("Event") :: RemoteEvent).OnClientEvent:Connect(Store.emit)
	-- Ulangi sampai data pertama datang (server mungkin masih memuat simpanan)
	task.spawn(function()
		while not Store.state do
			Store.send("Ready")
			task.wait(1.5)
		end
	end)
end

return Store
