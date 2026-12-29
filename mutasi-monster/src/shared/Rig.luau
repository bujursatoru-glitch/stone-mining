--!strict
-- Kinematika maju sederhana: menaruh semua potongan tubuh sesuai pose tanpa mesin fisika.
-- Dipakai untuk kartu pratinjau (ViewportFrame) dan alat render di luar Studio.
local Rig = {}

export type Joints = { [string]: Motor6D }

function Rig.joints(model: Instance): Joints
	local out: Joints = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			out[d.Name] = d :: Motor6D
		end
	end
	return out
end

function Rig.rest(joints: Joints): { [string]: Vector3 }
	local out = {}
	for name, j in joints do
		out[name] = j:GetAttribute("Rest") :: Vector3
	end
	return out
end

function Rig.place(model: Instance, pose: { [string]: CFrame }, origin: CFrame)
	local joints = Rig.joints(model)
	local world: { [string]: CFrame } = { Base = origin }
	local function solve(name: string): CFrame
		local found = world[name]
		if found then
			return found
		end
		local j = joints[name]
		local parent = (j.Part0 :: BasePart).Name
		local cf = solve(parent) * (pose[name] or j.C0)
		world[name] = cf
		return cf
	end
	for name, j in joints do
		(j.Part1 :: BasePart).CFrame = solve(name)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("Weld") then
			local w = d :: Weld
			(w.Part1 :: BasePart).CFrame = (w.Part0 :: BasePart).CFrame * w.C0
		end
	end
	local base = model:FindFirstChild("Base")
	if base then
		(base :: BasePart).CFrame = origin
	end
end

return Rig
