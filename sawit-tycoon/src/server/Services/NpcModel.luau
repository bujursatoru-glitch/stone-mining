--!strict
-- Badan warga: R15 bawaan Roblox dengan warna kulit dan pakaian, ditambah topi, kerudung,
-- caping, janggut, dan alat kerja dari Part. Tidak memakai katalog, jadi tidak butuh ID aset.

local Players = game:GetService("Players")
local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Build = require(Sawit.Build)
local Villagers = require(Sawit.Config.Villagers)

local NpcModel = {}
local M = Enum.Material
local rgb = Color3.fromRGB
local FABRIC = { Material = M.Fabric, Collide = false, Shadow = false }

local function describe(outfit: Villagers.Outfit): HumanoidDescription
	local look = Instance.new("HumanoidDescription")
	look.HeadColor = outfit.Skin
	look.LeftArmColor = outfit.Skin
	look.RightArmColor = outfit.Skin
	look.TorsoColor = outfit.Shirt
	look.LeftLegColor = outfit.Pants
	look.RightLegColor = outfit.Pants
	look.HeightScale = outfit.Height
	look.WidthScale = outfit.Width
	look.DepthScale = outfit.Width
	look.HeadScale = 1
	look.BodyTypeScale = 0.35
	look.ProportionScale = 0.2
	return look
end

local function attach(model: Model, limb: BasePart?, build: (Instance, CFrame) -> ())
	if not limb then
		return
	end
	local holder = Instance.new("Model")
	holder.Name = "Pakaian"
	build(holder, limb.CFrame)
	for _, part in holder:GetChildren() do
		if part:IsA("BasePart") then
			part.CanQuery = false
			Build.weld(limb, part)
		end
	end
	holder.Parent = model
end

local hats: { [string]: (Instance, CFrame, Villagers.Outfit) -> () } = {
	Kerudung = function(parent, head, outfit)
		local color = outfit.HatColor or rgb(190, 190, 190)
		Build.ball(parent, "Kerudung", 1.52, head * CFrame.new(0, 0.1, 0.16), color, FABRIC)
		Build.block(parent, "Kerudung", Vector3.new(1.5, 0.9, 1.2), head * CFrame.new(0, -0.72, 0.1), color, FABRIC)
		Build.block(parent, "Kerudung", Vector3.new(1.25, 0.28, 0.3), head * CFrame.new(0, 0.5, -0.5), color, FABRIC)
	end,
	Peci = function(parent, head, outfit)
		Build.pole(parent, "Peci", 0.5, 1.2, head * CFrame.new(0, 0.42, 0.02), outfit.HatColor or rgb(26, 24, 26), FABRIC)
	end,
	Topi = function(parent, head, outfit)
		local color = outfit.HatColor or rgb(80, 80, 80)
		Build.pole(parent, "Topi", 0.42, 1.28, head * CFrame.new(0, 0.4, 0.02), color, FABRIC)
		Build.block(parent, "Pet", Vector3.new(1.05, 0.1, 0.7), head * CFrame.new(0, 0.45, -0.85) * CFrame.Angles(math.rad(-8), 0, 0), color, FABRIC)
	end,
	Caping = function(parent, head, outfit)
		local color = outfit.HatColor or rgb(186, 160, 104)
		for layer = 0, 4 do
			Build.pole(parent, "Caping", 0.2, 2.7 - layer * 0.58, head * CFrame.new(0, 0.42 + layer * 0.17, 0), color:Lerp(rgb(120, 92, 56), (layer % 2) * 0.25), { Material = M.WoodPlanks, Collide = false, Shadow = false })
		end
	end,
	Rambut = function(parent, head, outfit)
		local color = outfit.Hair or rgb(28, 24, 24)
		Build.block(parent, "Rambut", Vector3.new(1.26, 0.42, 1.28), head * CFrame.new(0, 0.54, 0.05), color, FABRIC)
		Build.block(parent, "Rambut", Vector3.new(1.26, 0.8, 0.34), head * CFrame.new(0, 0.2, 0.5), color, FABRIC)
	end,
	Panjang = function(parent, head, outfit)
		local color = outfit.Hair or rgb(30, 24, 22)
		Build.block(parent, "Rambut", Vector3.new(1.3, 0.4, 1.3), head * CFrame.new(0, 0.54, 0.05), color, FABRIC)
		Build.block(parent, "Rambut", Vector3.new(1.3, 1.5, 0.36), head * CFrame.new(0, -0.14, 0.52), color, FABRIC)
		Build.block(parent, "Kuncir", Vector3.new(0.44, 1.2, 0.36), head * CFrame.new(0, -0.9, 0.72), color, FABRIC)
	end,
}

-- Alat di tangan kanan sesuai kegiatan.
local tools: { [string]: (Instance, CFrame) -> () } = {
	Menyapu = function(parent, hand)
		Build.block(parent, "Gagang", Vector3.new(0.16, 4, 0.16), hand * CFrame.new(0, -0.9, -0.2), rgb(150, 116, 70), { Material = M.Wood, Collide = false, Shadow = false })
		Build.block(parent, "Ijuk", Vector3.new(1, 0.9, 0.3), hand * CFrame.new(0, -3.1, -0.2), rgb(86, 62, 40), FABRIC)
	end,
	Mencangkul = function(parent, hand)
		Build.block(parent, "Gagang", Vector3.new(0.2, 3.6, 0.2), hand * CFrame.new(0, 0.3, -0.2), rgb(132, 98, 62), { Material = M.Wood, Collide = false, Shadow = false })
		Build.block(parent, "Mata", Vector3.new(0.8, 0.12, 1), hand * CFrame.new(0, 2, -0.7), rgb(120, 122, 126), { Material = M.Metal, Collide = false, Shadow = false })
	end,
	Mencatat = function(parent, hand)
		Build.block(parent, "Papan", Vector3.new(0.9, 0.08, 1.2), hand * CFrame.new(0.4, 0, -0.5), rgb(120, 84, 50), { Material = M.Wood, Collide = false, Shadow = false })
		Build.block(parent, "Kertas", Vector3.new(0.76, 0.03, 1), hand * CFrame.new(0.4, 0.06, -0.5), rgb(236, 232, 220), FABRIC)
	end,
	Mengangkat = function(parent, hand)
		Build.block(parent, "Karung", Vector3.new(1.9, 0.9, 1.2), hand * CFrame.new(-1.2, 0.1, -0.9), rgb(184, 166, 128), FABRIC)
	end,
	Menyiram = function(parent, hand)
		Build.pole(parent, "Gembor", 0.9, 0.9, hand * CFrame.new(0, -0.9, -0.3), rgb(60, 104, 84), { Material = M.Metal, Collide = false, Shadow = false })
		Build.beam(parent, "Corong", (hand * CFrame.new(0, -0.6, -0.6)).Position, (hand * CFrame.new(0, 0, -1.5)).Position, 0.18, rgb(60, 104, 84), { Material = M.Metal, Collide = false, Shadow = false })
	end,
	Memperbaiki = function(parent, hand)
		Build.block(parent, "Kunci", Vector3.new(0.16, 1.5, 0.3), hand * CFrame.new(0, 0.4, -0.2), rgb(160, 164, 168), { Material = M.Metal, Collide = false, Shadow = false })
	end,
}

function NpcModel.build(name: string, outfit: Villagers.Outfit): Model?
	local look = describe(outfit)
	local model: Model? = nil
	for _, method in { "CreateHumanoidModelFromDescriptionAsync", "CreateHumanoidModelFromDescription" } do
		local ok, result = pcall(function()
			return (Players :: any)[method](Players, look, Enum.HumanoidRigType.R15)
		end)
		if ok and typeof(result) == "Instance" then
			model = result
			break
		end
	end
	if not model then
		return nil
	end
	model.Name = name
	-- Skrip Animate bawaan tidak dipakai: animasi diputar client sesuai jarak (Modules/NpcView)
	for _, child in model:GetChildren() do
		if child:IsA("BaseScript") then
			child:Destroy()
		end
	end
	local head = model:FindFirstChild("Head") :: BasePart?
	local hat = outfit.Hat and hats[outfit.Hat]
	attach(model, head, function(parent, cframe)
		if hat then
			hat(parent, cframe, outfit)
		end
		if outfit.Hair and outfit.Hat == "Caping" then
			Build.block(parent, "Rambut", Vector3.new(1.24, 1.1, 0.3), cframe * CFrame.new(0, 0, 0.52), outfit.Hair, FABRIC)
		end
		if outfit.Beard then
			Build.block(parent, "Kumis", Vector3.new(0.6, 0.12, 0.1), cframe * CFrame.new(0, -0.2, -0.6), outfit.Beard, FABRIC)
			if outfit.Hat == "Caping" then
				Build.block(parent, "Janggut", Vector3.new(0.5, 0.5, 0.2), cframe * CFrame.new(0, -0.62, -0.52), outfit.Beard, FABRIC)
			end
		end
		if outfit.Glasses then
			for side = -1, 1, 2 do
				Build.block(parent, "Kacamata", Vector3.new(0.4, 0.28, 0.06), cframe * CFrame.new(side * 0.26, 0.1, -0.62), rgb(40, 42, 46), { Material = M.Glass, Collide = false, Shadow = false, Transparency = 0.35 })
			end
		end
	end)
	attach(model, model:FindFirstChild("UpperTorso") :: BasePart?, function(parent, cframe)
		-- Kerah dan ikat pinggang memecah warna polos badan
		Build.block(parent, "Kerah", Vector3.new(1.05, 0.2, 1.08), cframe * CFrame.new(0, 0.74, 0), outfit.Shirt:Lerp(Color3.new(1, 1, 1), 0.25), FABRIC)
		if outfit.Sash then
			Build.block(parent, "Selempang", Vector3.new(0.42, 2.2, 1.14), cframe * CFrame.Angles(0, 0, math.rad(38)), outfit.Sash, FABRIC)
		end
	end)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.BreakJointsOnDeath = false
		for _, state in { Enum.HumanoidStateType.Climbing, Enum.HumanoidStateType.Swimming, Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.Dead } do
			humanoid:SetStateEnabled(state, false)
		end
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = "Warga"
			part.CanTouch = false
		end
	end
	return model
end

-- Ganti alat di tangan. activity tanpa alat = tangan kosong.
function NpcModel.hold(model: Model, activity: string?)
	local old = model:FindFirstChild("AlatKerja")
	if old then
		if old:GetAttribute("Untuk") == activity then
			return
		end
		old:Destroy()
	end
	local build = activity and tools[activity]
	local hand = model:FindFirstChild("RightHand")
	if not build or not hand or not hand:IsA("BasePart") then
		return
	end
	local holder = Instance.new("Model")
	holder.Name = "AlatKerja"
	holder:SetAttribute("Untuk", activity)
	build(holder, hand.CFrame)
	for _, part in holder:GetChildren() do
		if part:IsA("BasePart") then
			part.CanQuery = false
			part.CollisionGroup = "Warga"
			Build.weld(hand, part)
		end
	end
	holder.Parent = model
end

return NpcModel
