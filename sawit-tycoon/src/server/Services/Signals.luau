--!strict
-- Penghubung antar layanan server, supaya mereka tidak saling require melingkar.

local Signals = {}
local listeners: { [string]: { (...any) -> () } } = {}

function Signals.on(name: string, callback: (...any) -> ())
	listeners[name] = listeners[name] or {}
	table.insert(listeners[name], callback)
end

function Signals.fire(name: string, ...: any)
	for _, callback in listeners[name] or {} do
		task.spawn(callback, ...)
	end
end

return Signals
