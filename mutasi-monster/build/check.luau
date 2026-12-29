--!nocheck
-- lune run build/check.luau : pastikan place hasil bangun utuh
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local g = roblox.deserializePlace(fs.readFile("MutasiMonster.rbxl"))
local bad, n = 0, 0
for _, d in g:GetDescendants() do
	if d:IsA("Weld") or d:IsA("Motor6D") then
		n += 1
		if not d.Part0 or not d.Part1 then bad += 1 end
	elseif d:IsA("Trail") and (not d.Attachment0 or not d.Attachment1) then bad += 1
	end
end
print("sambungan", n, "putus", bad)
for _, m in g:GetService("ReplicatedStorage").ModelMonster:GetChildren() do
	print(m.Name, "PrimaryPart", m.PrimaryPart, "Rest", m.Hips.Hips:GetAttribute("Rest"))
end
