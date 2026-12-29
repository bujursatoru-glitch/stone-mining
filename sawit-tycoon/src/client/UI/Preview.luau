--!strict
-- Ikon 3D: model asli dari game dirender di ViewportFrame, jadi tidak butuh gambar unggahan.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local TreeModel = require(Sawit.TreeModel)
local Kit = require(script.Parent.Kit)

local Preview = {}

local function frameModel(model: Model, props: { [string]: any }, pitch: number, zoom: number): ViewportFrame
	local viewport = Kit.make("ViewportFrame", {
		Name = "Ikon3D",
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(176, 170, 162),
		LightColor = Color3.fromRGB(255, 248, 232),
		LightDirection = Vector3.new(-0.5, -1, -0.7),
	})
	for key, value in props do
		if key ~= "Parent" then
			viewport[key] = value
		end
	end
	model.Parent = viewport
	local bounds, size = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local distance = math.max(size.X, size.Y, size.Z) * 1.95 / zoom
	camera.CFrame = CFrame.new(bounds.Position) * CFrame.Angles(0, math.rad(28), 0) * CFrame.Angles(math.rad(-pitch), 0, 0) * CFrame.new(0, 0, distance)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	if props.Parent then
		viewport.Parent = props.Parent
	end
	return viewport
end

function Preview.tree(options: TreeModel.Options, props: { [string]: any }): ViewportFrame
	return frameModel(TreeModel.build(options), props, 14, 1.05)
end

-- shadow = belum ditemukan: hanya siluet gelap.
function Preview.fruit(seedId: string, mutationId: string, props: { [string]: any }, shadow: boolean?): ViewportFrame
	local model = TreeModel.buildFruit(seedId, mutationId, 1, 6)
	if shadow then
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Color = Color3.fromRGB(92, 76, 62)
				part.Material = Enum.Material.SmoothPlastic
			end
		end
	end
	return frameModel(model, props, 10, 1.05)
end

local function part(parent: Instance, size: Vector3, cframe: CFrame, color: Color3, shape: Enum.PartType?): Part
	local instance = Instance.new("Part")
	instance.Anchored = true
	instance.Size = size
	instance.CFrame = cframe
	instance.Color = color
	instance.Material = Enum.Material.SmoothPlastic
	if shape then
		instance.Shape = shape
	end
	instance.Parent = parent
	return instance
end

-- Ikon benda: "Kompos", "Mutasi", "Alat", "Tas", "Lahan", "Setelan"
function Preview.object(kind: string, props: { [string]: any }): ViewportFrame
	local model = Instance.new("Model")
	local wood = Color3.fromRGB(176, 118, 62)
	if kind == "Kompos" or kind == "Mutasi" then
		local color = if kind == "Kompos" then Color3.fromRGB(196, 158, 104) else Color3.fromRGB(150, 96, 214)
		part(model, Vector3.new(2, 2.6, 1.3), CFrame.new(), color)
		part(model, Vector3.new(1.2, 0.6, 1), CFrame.new(0, 1.5, 0), color:Lerp(Color3.new(0, 0, 0), 0.2))
		part(model, Vector3.new(1.4, 1.2, 0.1), CFrame.new(0, -0.1, 0.66), Color3.fromRGB(255, 246, 224))
		part(model, Vector3.one * 0.7, CFrame.new(0, -0.1, 0.62), if kind == "Kompos" then Color3.fromRGB(64, 142, 70) else Color3.fromRGB(247, 186, 44), Enum.PartType.Ball)
	elseif kind == "Alat" then
		local base = CFrame.Angles(0, 0, math.rad(-32))
		part(model, Vector3.new(0.36, 5.2, 0.36), base, wood)
		local cursor = base * CFrame.new(0, 2.6, 0) * CFrame.Angles(0, math.rad(-90), 0)
		for _ = 1, 3 do
			part(model, Vector3.new(0.24, 0.5, 1.1), cursor * CFrame.new(0, 0, -0.5), Color3.fromRGB(196, 206, 218))
			cursor = cursor * CFrame.new(0, 0, -0.95) * CFrame.Angles(math.rad(-36), 0, 0)
		end
	elseif kind == "Tas" then
		part(model, Vector3.new(2.6, 2, 2), CFrame.new(), wood)
		part(model, Vector3.new(2.9, 0.4, 2.3), CFrame.new(0, 1, 0), wood:Lerp(Color3.new(0, 0, 0), 0.3))
		for index = -1, 1 do
			part(model, Vector3.one * 1.15, CFrame.new(index * 0.8, 1.4, (index % 2) * 0.3), Color3.fromRGB(214, 74, 30), Enum.PartType.Ball)
		end
	elseif kind == "Lahan" then
		part(model, Vector3.new(4.4, 0.6, 4.4), CFrame.new(0, -0.4, 0), Color3.fromRGB(128, 172, 78))
		for x = -1, 1, 2 do
			for z = -1, 1, 2 do
				part(model, Vector3.new(0.3, 1.4, 1.4), CFrame.new(x, 0, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(104, 68, 44), Enum.PartType.Cylinder)
				part(model, Vector3.new(0.3, 1, 0.3), CFrame.new(x, 0.6, z), Color3.fromRGB(64, 142, 70))
			end
		end
	else
		-- Roda gigi
		local face = CFrame.Angles(0, math.rad(-28), 0)
		part(model, Vector3.new(0.8, 2.6, 2.6), face * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(172, 182, 194), Enum.PartType.Cylinder)
		part(model, Vector3.new(0.9, 1.1, 1.1), face * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(74, 82, 94), Enum.PartType.Cylinder)
		for index = 0, 7 do
			part(model, Vector3.new(0.7, 0.8, 0.8), face * CFrame.Angles(0, 0, index * math.pi / 4) * CFrame.new(0, 1.5, 0), Color3.fromRGB(172, 182, 194))
		end
	end
	return frameModel(model, props, 16, 1.05)
end

return Preview
