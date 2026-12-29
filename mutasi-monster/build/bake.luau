--!nocheck
-- lune run build/bake.luau : membuat assets/ModelMonster.rbxm dan assets/Arena.rbxm
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local Env = require("./env")
local Kit, An = Env.load("build/Kit.luau"), Env.load("build/Anatomy.luau")
local folder = roblox.Instance.new("Folder")
folder.Name = "ModelMonster"
for _, id in { "Raksur", "Kalarak", "Gergas", "Borokh" } do
	local k = Env.load("build/monsters/" .. id .. ".luau")(Kit, An)
	k.model.Parent = folder
	print(id, k.count, "potongan")
end
fs.writeFile("assets/ModelMonster.rbxm", roblox.serializeModel({ folder }))
local arena = Env.load("build/Arena.luau")()
fs.writeFile("assets/Arena.rbxm", roblox.serializeModel({ arena }))
print("Arena", #arena:GetDescendants(), "objek")
