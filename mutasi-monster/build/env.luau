--!nocheck
-- Memuat modul Roblox di luar Studio (lewat Lune) supaya bisa dibangun dan dites dari terminal.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local Env = {}
Env.root = "."

Env.globals = {
	Instance = roblox.Instance,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	CFrame = roblox.CFrame,
	Color3 = roblox.Color3,
	Enum = roblox.Enum,
	UDim2 = roblox.UDim2,
	UDim = roblox.UDim,
	NumberRange = roblox.NumberRange,
	NumberSequence = roblox.NumberSequence,
	NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
	ColorSequence = roblox.ColorSequence,
	ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
}

function Env.load(path: string, extra: { [string]: any }?)
	local env = {}
	for k, v in Env.globals do
		env[k] = v
	end
	for k, v in extra or {} do
		env[k] = v
	end
	local code = luau.compile(fs.readFile(path), { debugLevel = 2 })
	return luau.load(code, { debugName = path, environment = env })()
end

return Env
