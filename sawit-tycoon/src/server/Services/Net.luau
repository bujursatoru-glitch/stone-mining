--!strict
-- Semua RemoteEvent dibuat di satu tempat, dan setiap permintaan client lewat Security.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Security = require(script.Parent.Security)

local Net = {}

local folder = Instance.new("Folder")
folder.Name = "SawitRemotes"

local function remote(name: string): RemoteEvent
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = folder
	return event
end

local stateRemote = remote("State") -- server -> client: seluruh data yang perlu ditampilkan
local eventRemote = remote("Event") -- server -> client: kejadian (panen, nota, mutasi, pesan)

-- rate = permintaan per detik, burst = lonjakan maksimum
function Net.listen(name: string, rate: number, burst: number, handler: (Player, ...any) -> ())
	remote(name).OnServerEvent:Connect(function(player: Player, ...)
		if Security.allow(player, name, rate, burst) then
			handler(player, ...)
		end
	end)
end

function Net.sendState(player: Player, state: any)
	stateRemote:FireClient(player, state)
end

function Net.sendEvent(player: Player, kind: string, payload: any?)
	eventRemote:FireClient(player, kind, payload)
end

function Net.sendEventToOthers(except: Player, kind: string, payload: any?)
	for _, player in game:GetService("Players"):GetPlayers() do
		if player ~= except then
			eventRemote:FireClient(player, kind, payload)
		end
	end
end

-- Pesan galat singkat untuk pemain (kunci teks "err_...").
function Net.deny(player: Player, reason: string, params: any?)
	Net.sendEvent(player, "Denied", { Reason = reason, Params = params })
end

-- Dipasang terakhir, setelah semua handler siap.
function Net.open()
	folder.Parent = ReplicatedStorage
end

return Net
