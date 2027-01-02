--!strict
-- Alat panen di tangan dan keranjang di punggung, dibuat dari Part sesuai level upgrade.

local Formula = require(game:GetService("ReplicatedStorage"):WaitForChild("Sawit").Formula)
local DataService = require(script.Parent.DataService)
local Signals = require(script.Parent.Signals)

local Gear = {}

type ToolLook = { Pole: number, PoleColor: Color3, PoleMaterial: Enum.Material, BladeColor: Color3, Sickle: boolean, Neon: Color3? }

local TOOL_LOOKS: { ToolLook } = {
	{ Pole = 4.2, PoleColor = Color3.fromRGB(146, 104, 62), PoleMaterial = Enum.Material.Wood, BladeColor = Color3.fromRGB(150, 146, 140), Sickle = false },
	{ Pole = 4.6, PoleColor = Color3.fromRGB(146, 104, 62), PoleMaterial = Enum.Material.Wood, BladeColor = Color3.fromRGB(118, 124, 134), Sickle = false },
	{ Pole = 5.0, PoleColor = Color3.fromRGB(94, 64, 44), PoleMaterial = Enum.Material.Wood, BladeColor = Color3.fromRGB(204, 214, 224), Sickle = false },
	{ Pole = 6.4, PoleColor = Color3.fromRGB(202, 178, 92), PoleMaterial = Enum.Material.Wood, BladeColor = Color3.fromRGB(196, 206, 216), Sickle = true },
	{ Pole = 6.8, PoleColor = Color3.fromRGB(190, 198, 208), PoleMaterial = Enum.Material.Metal, BladeColor = Color3.fromRGB(226, 232, 240), Sickle = true },
	{ Pole = 7.2, PoleColor = Color3.fromRGB(34, 38, 48), PoleMaterial = Enum.Material.SmoothPlastic, BladeColor = Color3.fromRGB(240, 128, 36), Sickle = true },
	{ Pole = 7.4, PoleColor = Color3.fromRGB(196, 46, 34), PoleMaterial = Enum.Material.SmoothPlastic, BladeColor = Color3.fromRGB(250, 210, 90), Sickle = true, Neon = Color3.fromRGB(255, 190, 60) },
}

local BASKET_COLORS = {
	Color3.fromRGB(186, 152, 102),
	Color3.fromRGB(176, 118, 62),
	Color3.fromRGB(150, 92, 48),
	Color3.fromRGB(70, 110, 66),
	Color3.fromRGB(196, 150, 72),
	Color3.fromRGB(132, 142, 156),
	Color3.fromRGB(196, 46, 34),
}

local function piece(parent: Instance, name: string, size: Vector3, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function attach(part: BasePart, anchor: BasePart, offset: CFrame)
	part.CFrame = anchor.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = anchor
	weld.Part1 = part
	weld.Parent = part
end

local function buildTool(level: number): Tool
	local look = TOOL_LOOKS[math.clamp(level, 1, #TOOL_LOOKS)]
	local tool = Instance.new("Tool")
	tool.Name = "AlatPanen"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ManualActivationOnly = true
	local handle = piece(tool, "Handle", Vector3.new(0.24, look.Pole, 0.24), look.PoleColor, look.PoleMaterial)
	local top = look.Pole / 2
	if look.Sickle then
		-- Egrek: bilah melengkung tiga ruas di ujung galah
		local cursor = CFrame.new(0, top, 0)
		for index = 1, 3 do
			local blade = piece(tool, "Bilah", Vector3.new(0.1, 0.34 - index * 0.05, 0.85), look.BladeColor, Enum.Material.Metal)
			attach(blade, handle, cursor * CFrame.new(0, 0, -0.38))
			cursor = cursor * CFrame.new(0, 0, -0.76) * CFrame.Angles(math.rad(-34), 0, 0)
		end
	else
		-- Dodos: mata pahat lebar di ujung gagang
		local blade = piece(tool, "Bilah", Vector3.new(0.12, 0.9, 0.7), look.BladeColor, Enum.Material.Metal)
		attach(blade, handle, CFrame.new(0, top + 0.35, 0))
	end
	local collar = piece(tool, "Ring", Vector3.new(0.34, 0.3, 0.34), look.Neon or look.BladeColor, if look.Neon then Enum.Material.Neon else Enum.Material.Metal)
	attach(collar, handle, CFrame.new(0, top - 0.2, 0))
	tool.Grip = CFrame.new(0, -look.Pole * 0.18, 0) * CFrame.Angles(math.rad(18), 0, 0)
	return tool
end

local function buildBasket(character: Model, level: number)
	local old = character:FindFirstChild("Keranjang")
	if old then
		old:Destroy()
	end
	local torso = (character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")) :: BasePart?
	if not torso then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Keranjang"
	local size = 1 + (level - 1) * 0.07
	local color = BASKET_COLORS[math.clamp(level, 1, #BASKET_COLORS)]
	local back = torso.Size.Z / 2
	local body = piece(model, "Badan", Vector3.new(1.5, 1.5, 0.95) * size, color, Enum.Material.Fabric)
	attach(body, torso, CFrame.new(0, 0, back + 0.5 * size))
	local rim = piece(model, "Bibir", Vector3.new(1.64, 0.2, 1.08) * size, color:Lerp(Color3.new(0, 0, 0), 0.25), Enum.Material.Wood)
	attach(rim, torso, CFrame.new(0, 0.75 * size, back + 0.5 * size))
	-- Tiga tandan yang muncul bertahap sesuai isi tas (dibaca client dari Attribute BagFill)
	for index = 1, 3 do
		local fruit = piece(model, "Isi" .. index, Vector3.one * 0.72 * size, Color3.fromRGB(214, 74, 30), Enum.Material.SmoothPlastic)
		fruit.Shape = Enum.PartType.Ball
		fruit.Transparency = 1
		attach(fruit, torso, CFrame.new((index - 2) * 0.46 * size, 0.98 * size, back + 0.5 * size))
	end
	model.Parent = character
end

function Gear.refreshFill(player: Player)
	local character = player.Character
	local basket = character and character:FindFirstChild("Keranjang")
	local data = DataService.get(player)
	if not basket or not data then
		return
	end
	local capacity = Formula.upgradeLevel("Tas", data.Upgrades.Tas).Capacity or 1
	local fill = Formula.bagCount(data.Bag) / capacity
	for index = 1, 3 do
		local fruit = basket:FindFirstChild("Isi" .. index)
		if fruit and fruit:IsA("BasePart") then
			fruit.Transparency = if fill > (index - 1) / 3 then 0 else 1
		end
	end
end

function Gear.equip(player: Player)
	local data = DataService.get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not data or not character or not humanoid then
		return
	end
	for _, container in { character, player:FindFirstChildOfClass("Backpack") } :: { Instance } do
		local old = container:FindFirstChild("AlatPanen")
		if old then
			old:Destroy()
		end
	end
	buildTool(data.Upgrades.Alat).Parent = character
	buildBasket(character, data.Upgrades.Tas)
	Gear.refreshFill(player)
end

function Gear.start()
	Signals.on("BuyUpgrade", function(player: Player)
		Gear.equip(player)
	end)
	Signals.on("Harvest", Gear.refreshFill)
	Signals.on("Sell", Gear.refreshFill)
end

return Gear
