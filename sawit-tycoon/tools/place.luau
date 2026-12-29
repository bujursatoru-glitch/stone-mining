-- Membuat dist/SawitTycoon.rbxl yang siap dibuka: kode + peta + pencahayaan.
-- Pakai: lune run tools/place.luau   (setelah `rojo build -o dist/SawitTycoon.rbxlx`)
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Engine = require("../tests/engine")

local engine = Engine.new({})
engine:mount(".")
local map = engine:side().require(engine.serverRoot.Services.MapBuilder).build()

-- Pindahkan pohon Instance tiruan menjadi Instance sungguhan
local function export(object)
	local data = engine.raw[object]
	for _, child in data.children do
		export(child).Parent = data.real
	end
	for name, target in data.refs do
		data.real[name] = engine.raw[target].real
	end
	for name, value in data.attributes do
		data.real:SetAttribute(name, value)
	end
	if data.className == "TextLabel" then
		data.real.FontFace = roblox.Font.fromEnum(object.Font)
	end
	for tag in data.tags do
		data.real:AddTag(tag)
	end
	return data.real
end

local place = roblox.deserializePlace(fs.readFile("dist/SawitTycoon.rbxlx"))
export(map).Parent = place:GetService("Workspace")
local lighting, source = place:GetService("Lighting"), engine.services.Lighting
for _, name in { "ClockTime", "GeographicLatitude", "Brightness", "Ambient", "OutdoorAmbient", "ColorShift_Top", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "GlobalShadows" } do
	lighting[name] = source[name]
end
for _, effect in source:GetChildren() do
	export(effect).Parent = lighting
end
fs.writeFile("dist/SawitTycoon.rbxl", roblox.serializePlace(place))

-- Baca ulang untuk memastikan berkasnya utuh
local check = roblox.deserializePlace(fs.readFile("dist/SawitTycoon.rbxl"))
local count, spots, scripts = 0, 0, 0
for _, item in check:GetDescendants() do
	count += 1
	if item:HasTag("SawitSpot") and item:GetAttribute("Spot") then
		spots += 1
	end
	if item:IsA("LuaSourceContainer") then
		scripts += 1
	end
end
assert(spots == 180 and scripts == 50, `petak {spots}, script {scripts}`)
print(`dist/SawitTycoon.rbxl: {count} objek, {scripts} script, {spots} petak`)
