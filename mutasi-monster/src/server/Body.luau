--!strict
-- Memasang / melepas tubuh monster di atas karakter. Karakter asli hanya disembunyikan,
-- jadi kontrol, kamera, dan fisika bawaan Roblox tetap bekerja (R6 maupun R15).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Body = {}
local NAME = "TubuhMonster"
local HIDE = "TransparansiAsli"
local watchers: { [Model]: RBXScriptConnection } = {}

local function hide(d: Instance)
	if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") then
		local x = d :: any
		if x:GetAttribute(HIDE) == nil then
			x:SetAttribute(HIDE, x.Transparency)
		end
		x.Transparency = 1
	end
end

function Body.rootHeight(char: Model): number
	local hum = char:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart
	if hum.RigType == Enum.HumanoidRigType.R15 then
		return hum.HipHeight + root.Size.Y / 2
	end
	return hum.HipHeight + 2 + root.Size.Y / 2
end

function Body.attach(char: Model, id: string): Model
	Body.detach(char)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart
	for _, d in char:GetDescendants() do
		hide(d)
	end
	local template = (ReplicatedStorage:WaitForChild("ModelMonster") :: Instance):FindFirstChild(id) :: Model
	local model = template:Clone()
	model.Name = NAME
	model:SetAttribute("Jenis", id)
	local base = model.PrimaryPart :: BasePart
	local off = CFrame.new(0, -Body.rootHeight(char), 0)
	model:PivotTo(root.CFrame * off * base.CFrame:ToObjectSpace(model:GetPivot()))
	local weld = Instance.new("Weld")
	weld.Name = "Induk"
	weld.Part0 = root
	weld.Part1 = base
	weld.C0 = off
	weld.Parent = base
	model.Parent = char
	-- pakaian/aksesori yang baru termuat setelah bermutasi ikut disembunyikan
	watchers[char] = char.DescendantAdded:Connect(function(d)
		if not d:IsDescendantOf(model) then
			hide(d)
		end
	end)
	CollectionService:AddTag(model, "TubuhMonster")
	return model
end

function Body.detach(char: Model)
	local w = watchers[char]
	if w then
		w:Disconnect()
		watchers[char] = nil
	end
	local old = char:FindFirstChild(NAME)
	if old then
		old:Destroy()
	end
	for _, d in char:GetDescendants() do
		local t = d:GetAttribute(HIDE)
		if t ~= nil then
			(d :: any).Transparency = t
			d:SetAttribute(HIDE, nil)
		end
	end
end

function Body.forget(char: Model)
	local w = watchers[char]
	if w then
		w:Disconnect()
		watchers[char] = nil
	end
end

return Body
