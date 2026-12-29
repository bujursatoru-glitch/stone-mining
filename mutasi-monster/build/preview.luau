--!nocheck
-- lune run build/preview.luau <keluar.json> : ekspor pose untuk dirender di luar Studio
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Env = require("./env")
local Kit = Env.load("build/Kit.luau")
local An = Env.load("build/Anatomy.luau")
local Poses = Env.load("src/shared/Poses.luau")
local Rig = Env.load("src/shared/Rig.luau")

local V3 = Env.globals.Vector3
local jobs = serde.decode("json", fs.readFile(process.args[1]))
local out = {}
local cache = {}
for _, job in jobs do
	local k = cache[job.id]
	if not k then
		k = Env.load("build/monsters/" .. job.id .. ".luau")(Kit, An)
		cache[job.id] = k
		print(job.id, "potongan:", k.count)
	end
	local joints = Rig.joints(k.model)
	local s = { time = job.time or 1, phase = job.phase or 0, speed = job.speed or 0, dirX = 0, dirZ = -1, air = job.air or 0, block = job.block or 0, stun = job.stun or 0, action = job.action }
	Rig.place(k.model, Poses.compute(job.id, Rig.rest(joints), s), Env.globals.CFrame.new(0, 0, 0))
	local parts = {}
	for _, d in k.model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local shape = "b"
			if d.ClassName == "WedgePart" then shape = "w"
			elseif d.ClassName == "CornerWedgePart" then shape = "k"
			elseif d:FindFirstChildOfClass("SpecialMesh") then shape = "e"
			elseif d.Shape.Name == "Cylinder" then shape = "c"
			elseif d.Shape.Name == "Ball" then shape = "e" end
			table.insert(parts, { s = shape, z = { d.Size.X, d.Size.Y, d.Size.Z }, m = { d.CFrame:GetComponents() }, c = { d.Color.R, d.Color.G, d.Color.B }, t = d.Transparency, k = d.Material.Name })
		end
	end
	table.insert(out, { label = job.label or "", parts = parts })
end
fs.writeFile(process.args[2], serde.encode("json", out))
