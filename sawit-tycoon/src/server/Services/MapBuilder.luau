--!strict
-- Peta Kampung Sawit, dibangun dari Part biasa.
-- Dipanggil otomatis saat server mulai bila Workspace belum punya folder peta, atau sekali
-- dari Command Bar supaya petanya tersimpan di place dan bisa diedit dengan tangan:
--   require(game.ServerScriptService.SawitServer.Services.MapBuilder).build()
-- Part petak ditandai Tag "SawitSpot" dengan Attribute Plot dan Spot. Jangan dihapus.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Mutations = require(Sawit.Config.Mutations)
local World = require(Sawit.Config.World)
local Formula = require(Sawit.Formula)
local Format = require(Sawit.Format)
local Strings = require(Sawit.Strings)
local TreeModel = require(Sawit.TreeModel)

local MapBuilder = {}
MapBuilder.NAME = "PetaKampungSawit"

local COLOR = {
	Grass = Color3.fromRGB(116, 168, 74),
	GrassDark = Color3.fromRGB(88, 142, 62),
	Field = Color3.fromRGB(150, 178, 92),
	Road = Color3.fromRGB(196, 154, 108),
	RoadEdge = Color3.fromRGB(170, 128, 88),
	Plaza = Color3.fromRGB(222, 196, 154),
	Water = Color3.fromRGB(74, 160, 188),
	Wood = Color3.fromRGB(138, 94, 58),
	WoodDark = Color3.fromRGB(98, 64, 42),
	WoodLight = Color3.fromRGB(196, 150, 98),
	Cream = Color3.fromRGB(255, 240, 208),
	Red = Color3.fromRGB(206, 62, 40),
	Leaf = Color3.fromRGB(36, 92, 54),
	Yellow = Color3.fromRGB(246, 190, 44),
	Steel = Color3.fromRGB(142, 152, 164),
	SteelDark = Color3.fromRGB(78, 86, 98),
	Ink = Color3.fromRGB(40, 30, 26),
	Soil = Color3.fromRGB(104, 68, 44),
	Teal = Color3.fromRGB(60, 140, 136),
}

local M = Enum.Material

local function block(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?, collide: boolean?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or M.SmoothPlastic
	part.CanCollide = collide ~= false
	part.CanTouch = false
	part.Parent = parent
	return part
end

local function cylinder(parent: Instance, name: string, height: number, diameter: number, base: CFrame, color: Color3, material: Enum.Material?, collide: boolean?): Part
	local part = block(
		parent,
		name,
		Vector3.new(height, diameter, diameter),
		base * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		color,
		material,
		collide
	)
	part.Shape = Enum.PartType.Cylinder
	return part
end

local function sphere(parent: Instance, name: string, diameter: number, cframe: CFrame, color: Color3, material: Enum.Material?, collide: boolean?): Part
	local part = block(parent, name, Vector3.one * diameter, cframe, color, material, collide)
	part.Shape = Enum.PartType.Ball
	return part
end

local function wedge(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?): WedgePart
	local part = Instance.new("WedgePart")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or M.SmoothPlastic
	part.CanTouch = false
	part.Parent = parent
	return part
end

local function folder(parent: Instance, name: string): Folder
	local instance = Instance.new("Folder")
	instance.Name = name
	instance.Parent = parent
	return instance
end

-- Tulisan di sisi depan (-Z) sebuah Part.
local function label(part: Part, text: string, color: Color3, font: Enum.Font?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Tulisan"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 32
	gui.LightInfluence = 0.6
	gui.Parent = part
	local textLabel = Instance.new("TextLabel")
	textLabel.Name = "Teks"
	textLabel.BackgroundTransparency = 1
	textLabel.Position = UDim2.fromScale(0.05, 0.1)
	textLabel.Size = UDim2.fromScale(0.9, 0.8)
	textLabel.Font = font or Enum.Font.DenkOne
	textLabel.TextScaled = true
	textLabel.TextColor3 = color
	textLabel.Text = text
	textLabel.Parent = gui
	return textLabel
end

-- Dasar -----------------------------------------------------------------------

local function buildGround(map: Instance)
	local ground = folder(map, "Tanah")
	block(ground, "Rumput", Vector3.new(460, 4, 420), CFrame.new(0, -2, 0), COLOR.Grass, M.Grass)
	block(ground, "JalanUtama", Vector3.new(300, 0.3, 18), CFrame.new(0, 0, 0), COLOR.Road, M.Ground)
	for side = -1, 1, 2 do
		block(ground, "TepiJalan", Vector3.new(300, 0.36, 1.2), CFrame.new(0, 0, side * 9.4), COLOR.RoadEdge, M.Ground)
		block(ground, "JalanKebun", Vector3.new(12, 0.32, 26), CFrame.new(0, 0, side * 38), COLOR.Road, M.Ground)
	end
	block(ground, "Alun", Vector3.new(92, 0.4, 52), CFrame.new(0, 0, 0), COLOR.Plaza, M.Pebble)
	cylinder(ground, "Tengah", 0.5, 22, CFrame.new(0, 0, 0), COLOR.Cream, M.Pebble)
	cylinder(ground, "TengahDalam", 0.56, 17, CFrame.new(0, 0, 0), COLOR.Road, M.Pebble)

	-- Parit di belakang kebun, ciri kebun sawit
	for side = -1, 1, 2 do
		block(ground, "Parit", Vector3.new(300, 0.24, 7), CFrame.new(0, 0, side * 113), COLOR.Water, M.SmoothPlastic)
		block(ground, "TepiParit", Vector3.new(300, 0.5, 1), CFrame.new(0, 0, side * 109), COLOR.Soil, M.Ground)
		block(ground, "TepiParit", Vector3.new(300, 0.5, 1), CFrame.new(0, 0, side * 117), COLOR.Soil, M.Ground)
	end

	-- Bukit di cakrawala
	local hills = {
		{ -190, -120, 170 }, { -90, -210, 190 }, { 40, -220, 210 }, { 170, -170, 180 },
		{ 215, -30, 150 }, { 200, 110, 180 }, { 90, 215, 200 }, { -50, 220, 190 }, { -180, 150, 190 }, { -225, 20, 150 },
	}
	for index, hill in hills do
		sphere(
			ground,
			"Bukit",
			hill[3],
			CFrame.new(hill[1], -hill[3] * 0.36, hill[2]),
			if index % 2 == 0 then COLOR.GrassDark else COLOR.Grass:Lerp(COLOR.GrassDark, 0.5),
			M.Grass,
			false
		)
	end

	-- Batas jelajah
	for side = -1, 1, 2 do
		local x = block(ground, "Batas", Vector3.new(2, 60, World.HalfDepth * 2), CFrame.new(side * World.HalfWidth, 30, 0), COLOR.Grass)
		local z = block(ground, "Batas", Vector3.new(World.HalfWidth * 2, 60, 2), CFrame.new(0, 30, side * World.HalfDepth), COLOR.Grass)
		x.Transparency, z.Transparency = 1, 1
		x.CanQuery, z.CanQuery = false, false
	end
end

-- Kebun -------------------------------------------------------------------------

local function buildPlot(map: Instance, index: number)
	local plot = folder(map, "Kebun" .. index)
	local origin = World.plotCFrame(index)
	local width, depth = World.PlotWidth, World.PlotDepth
	block(plot, "Lahan", Vector3.new(width, 0.3, depth), origin, COLOR.Field, M.Grass)

	-- Pagar dengan bukaan gerbang selebar 14 di sisi depan
	local gate = 14
	local function rail(length: number, cframe: CFrame)
		for level = 1, 2 do
			block(plot, "Pagar", Vector3.new(length, 0.35, 0.3), cframe * CFrame.new(0, 0.5 + level * 0.9, 0), COLOR.WoodLight, M.Wood)
		end
		local count = math.floor(length / 7)
		for post = 0, count do
			block(plot, "Tiang", Vector3.new(0.6, 3, 0.6), cframe * CFrame.new(-length / 2 + post * length / count, 1.5, 0), COLOR.Wood, M.Wood)
		end
	end
	rail(width, origin * CFrame.new(0, 0, depth / 2))
	rail(depth, origin * CFrame.new(width / 2, 0, 0) * CFrame.Angles(0, math.rad(90), 0))
	rail(depth, origin * CFrame.new(-width / 2, 0, 0) * CFrame.Angles(0, math.rad(90), 0))
	local side = (width - gate) / 2
	rail(side, origin * CFrame.new(gate / 2 + side / 2, 0, -depth / 2))
	rail(side, origin * CFrame.new(-gate / 2 - side / 2, 0, -depth / 2))

	-- Gapura dengan papan nama pemilik
	for post = -1, 1, 2 do
		block(plot, "TiangGapura", Vector3.new(1.2, 9, 1.2), origin * CFrame.new(post * gate / 2, 4.5, -depth / 2), COLOR.Wood, M.Wood)
		block(plot, "KepalaTiang", Vector3.new(1.7, 0.6, 1.7), origin * CFrame.new(post * gate / 2, 9.2, -depth / 2), COLOR.Yellow)
	end
	block(plot, "PalangGapura", Vector3.new(gate + 3, 0.7, 0.9), origin * CFrame.new(0, 8.5, -depth / 2), COLOR.WoodDark, M.Wood)
	local board = block(plot, "PapanNama", Vector3.new(12, 2.4, 0.4), origin * CFrame.new(0, 6.9, -depth / 2), COLOR.Leaf)
	local nameLabel = label(board, Strings.get("id", "signPlotFree"), COLOR.Cream)
	nameLabel:SetAttribute("Plot", index)
	CollectionService:AddTag(nameLabel, "SawitPlotSign")

	for spotIndex = 1, World.SpotColumns * World.SpotRows do
		local base = World.spotCFrame(index, spotIndex)
		local spot = cylinder(plot, string.format("Petak%02d", spotIndex), 0.5, 6, base, COLOR.Soil, M.Ground, false)
		spot.Transparency = 1
		spot:SetAttribute("Plot", index)
		spot:SetAttribute("Spot", spotIndex)
		spot:SetAttribute("Unlocked", false)
		CollectionService:AddTag(spot, "SawitSpot")
	end
end

-- Pasar --------------------------------------------------------------------------

local function fruitPile(parent: Instance, center: CFrame, count: number, spread: number)
	for index = 1, count do
		local angle = index * 2.4
		local radius = spread * math.sqrt(index / count)
		local fruit = TreeModel.buildFruit("Dura", "Normal", 1.5, 1)
		fruit.Name = "TBS"
		fruit:PivotTo(center * CFrame.new(math.cos(angle) * radius, 0.9 + (1 - radius / spread) * 1.3, math.sin(angle) * radius) * CFrame.Angles(angle, angle, 0))
		fruit.Parent = parent
	end
end

local function buildScale(map: Instance)
	local scale = folder(map, "Timbangan")
	local base = CFrame.new(World.SellPosition)
	block(scale, "Pelat", Vector3.new(15, 0.8, 11), base * CFrame.new(0, 0.2, 0), COLOR.Steel, M.DiamondPlate)
	-- Garis kuning hitam di tepi pelat
	for index = 0, 9 do
		local color = if index % 2 == 0 then COLOR.Yellow else COLOR.Ink
		for side = -1, 1, 2 do
			block(scale, "Garis", Vector3.new(1.5, 0.86, 0.7), base * CFrame.new(-6.75 + index * 1.5, 0.2, side * 5.5), color)
		end
	end
	-- Gawang papan nama dan jarum timbangan di sisi utara
	local back = base * CFrame.new(0, 0, -7.5)
	for side = -1, 1, 2 do
		block(scale, "Tiang", Vector3.new(0.9, 11, 0.9), back * CFrame.new(side * 7, 5.5, 0), COLOR.SteelDark, M.Metal)
	end
	local board = block(scale, "Papan", Vector3.new(16, 3, 0.6), back * CFrame.new(0, 10.6, 0) * CFrame.Angles(0, math.pi, 0), COLOR.Red)
	label(board, Strings.get("id", "signSell"), COLOR.Cream)
	local dial = back * CFrame.new(0, 6.3, 0.1) * CFrame.Angles(math.rad(90), 0, 0)
	cylinder(scale, "Bingkai", 0.7, 5.2, dial, COLOR.SteelDark, M.Metal)
	cylinder(scale, "Piringan", 0.8, 4.5, dial, COLOR.Cream)
	block(scale, "Jarum", Vector3.new(0.28, 2, 0.2), back * CFrame.new(0.45, 6.9, 0.95) * CFrame.Angles(0, 0, math.rad(-34)), COLOR.Red)
	cylinder(scale, "Poros", 0.9, 0.7, dial, COLOR.Ink)
	fruitPile(scale, base * CFrame.new(12.5, 0, -3), 9, 2.6)
end

local function buildTruck(map: Instance)
	-- Truk kuning pengangkut TBS
	local truck = folder(map, "Truk")
	local base = CFrame.new(38, 0, 17) * CFrame.Angles(0, math.rad(74), 0)
	block(truck, "Rangka", Vector3.new(6.4, 0.7, 17), base * CFrame.new(0, 2.1, 0), COLOR.SteelDark)
	block(truck, "Kabin", Vector3.new(6.6, 4, 4.6), base * CFrame.new(0, 4.4, -6), COLOR.Yellow)
	block(truck, "Kaca", Vector3.new(5.8, 1.6, 0.3), base * CFrame.new(0, 5.4, -8.3), Color3.fromRGB(120, 186, 206))
	block(truck, "KacaSamping", Vector3.new(6.8, 1.4, 2.2), base * CFrame.new(0, 5.4, -6.3), Color3.fromRGB(120, 186, 206))
	block(truck, "Bemper", Vector3.new(6.8, 0.8, 0.6), base * CFrame.new(0, 2.4, -8.5), COLOR.Ink)
	block(truck, "Alas", Vector3.new(6.8, 0.5, 11), base * CFrame.new(0, 2.8, 2.6), COLOR.Wood, M.Wood)
	for side = -1, 1, 2 do
		block(truck, "Bak", Vector3.new(0.4, 2.6, 11), base * CFrame.new(side * 3.3, 4.3, 2.6), COLOR.Teal, M.Wood)
		block(truck, "Lis", Vector3.new(0.5, 0.5, 11.2), base * CFrame.new(side * 3.3, 5.6, 2.6), COLOR.Yellow)
		block(truck, "Lampu", Vector3.new(0.9, 0.6, 0.3), base * CFrame.new(side * 2.4, 3.3, -8.4), COLOR.Cream)
		for _, z in { -5.8, 1, 5.6 } do
			local wheel = block(truck, "Roda", Vector3.new(1.1, 2.9, 2.9), base * CFrame.new(side * 3, 1.45, z), COLOR.Ink)
			wheel.Shape = Enum.PartType.Cylinder
			local hub = block(truck, "Velg", Vector3.new(1.2, 1.2, 1.2), base * CFrame.new(side * 3, 1.45, z), COLOR.Steel)
			hub.Shape = Enum.PartType.Cylinder
		end
	end
	for z = 0, 1 do
		block(truck, "BakUjung", Vector3.new(6.8, 2.6, 0.4), base * CFrame.new(0, 4.3, -2.8 + z * 10.8), COLOR.Teal, M.Wood)
	end
	fruitPile(truck, base * CFrame.new(0, 3.4, 2.6), 11, 2.4)
end

local function buildShop(map: Instance)
	local shop = folder(map, "TokoTani")
	local base = CFrame.new(World.ShopPosition + Vector3.new(0, 0, -10))
	block(shop, "Lantai", Vector3.new(18, 0.9, 12), base * CFrame.new(0, 0.2, 0), COLOR.WoodLight, M.WoodPlanks)
	block(shop, "DindingBelakang", Vector3.new(18, 9, 0.6), base * CFrame.new(0, 5, -5.7), COLOR.Teal, M.WoodPlanks)
	for side = -1, 1, 2 do
		block(shop, "DindingSamping", Vector3.new(0.6, 9, 7), base * CFrame.new(side * 8.7, 5, -2.5), COLOR.Teal, M.WoodPlanks)
		block(shop, "Tiang", Vector3.new(0.8, 9, 0.8), base * CFrame.new(side * 8.6, 5, 5.4), COLOR.Wood, M.Wood)
	end
	block(shop, "Meja", Vector3.new(15, 3, 2.2), base * CFrame.new(0, 2.1, 2.6), COLOR.Wood, M.WoodPlanks)
	block(shop, "AlasMeja", Vector3.new(15.8, 0.4, 2.8), base * CFrame.new(0, 3.8, 2.6), COLOR.Cream)
	-- Tenda belang merah krem
	for index = 0, 9 do
		block(
			shop,
			"Tenda",
			Vector3.new(2, 0.35, 7),
			base * CFrame.new(-9 + index * 2, 9.4, 5.4) * CFrame.Angles(math.rad(20), 0, 0),
			if index % 2 == 0 then COLOR.Red else COLOR.Cream,
			M.Fabric
		)
	end
	block(shop, "Atap", Vector3.new(20, 0.6, 9), base * CFrame.new(0, 10.4, -2), COLOR.WoodDark, M.WoodPlanks)
	local board = block(shop, "Papan", Vector3.new(14, 3, 0.6), base * CFrame.new(0, 12.4, 2) * CFrame.Angles(0, math.pi, 0), COLOR.Leaf)
	label(board, Strings.get("id", "signShop"), COLOR.Yellow)
	-- Dagangan: bibit di polybag dan karung pupuk
	for index, seedId in Formula.SeedOrder do
		local x = -5 + (index - 1) * 2.4
		cylinder(shop, "Polybag", 1.1, 1.3, base * CFrame.new(x, 4, 2.6), COLOR.Ink)
		local plant = TreeModel.build({ Stage = "Bibit", Seed = seedId, Quality = "Rendah", Variation = index })
		plant.Name = "ContohBibit"
		plant:PivotTo(base * CFrame.new(x, 5, 2.6))
		plant.Parent = shop
	end
	for index = 0, 4 do
		local sack = block(
			shop,
			"Karung",
			Vector3.new(2.2, 1.2, 1.5),
			base * CFrame.new(3.6 + (index % 3) * 1.6 - math.floor(index / 3) * 0.6, 4.6 + math.floor(index / 3) * 1.1, 2.6) * CFrame.Angles(0, index * 0.5, 0),
			if index % 2 == 0 then COLOR.Cream else Color3.fromRGB(196, 170, 226),
			M.Fabric
		)
		sack.CanCollide = false
	end
	for index = 1, 3 do
		block(shop, "Peti", Vector3.new(3, 2.4, 3), base * CFrame.new(11.4, 1.2 + (if index == 3 then 2.4 else 0), -3 + (index % 2) * 3.4) * CFrame.Angles(0, index * 0.25, 0), COLOR.WoodLight, M.WoodPlanks)
	end
end

-- Papan peluang: angka diambil dari rumus yang sama dengan undian server.
local function buildOddsBoard(map: Instance)
	local board = folder(map, "PapanMutasi")
	local base = CFrame.new(0, 0, 21) * CFrame.Angles(0, 0, 0)
	for side = -1, 1, 2 do
		block(board, "Tiang", Vector3.new(0.8, 9, 0.8), base * CFrame.new(side * 6.2, 4.5, 0), COLOR.Wood, M.Wood)
	end
	local face = block(board, "Papan", Vector3.new(12, 6.4, 0.5), base * CFrame.new(0, 5.6, 0), COLOR.Cream)
	block(board, "AtapPapan", Vector3.new(14, 0.5, 2.4), base * CFrame.new(0, 9.2, 0), COLOR.Red, M.WoodPlanks)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.5
	gui.Parent = face
	local odds = Formula.odds(1)
	local rows = #odds + 1
	for index = 0, rows - 1 do
		local entry = odds[index] -- baris 0 = judul kolom
		local mutation = if entry then Mutations[entry.Id] else nil
		local y = 0.05 + index * 0.9 / rows
		local cells = if entry and mutation
			then { entry.Id, Strings.get("id", "rarity_" .. mutation.Rarity), Format.percent(entry.Chance, "id"), Format.multiplier(mutation.Multiplier, "id") }
			else { "Mutasi", "Kelangkaan", "Peluang", "Harga" }
		for column, text in cells do
			local cell = Instance.new("TextLabel")
			cell.BackgroundTransparency = 1
			cell.Position = UDim2.fromScale(({ 0.05, 0.33, 0.62, 0.82 })[column], y)
			cell.Size = UDim2.fromScale(({ 0.27, 0.28, 0.19, 0.15 })[column], 0.72 / rows)
			cell.Font = if entry then Enum.Font.BuilderSansBold else Enum.Font.DenkOne
			cell.TextScaled = true
			cell.TextXAlignment = Enum.TextXAlignment.Left
			cell.TextColor3 = if column == 1 and mutation then mutation.RarityColor else COLOR.Ink
			cell.Text = text
			cell.Parent = gui
		end
	end
end

-- Kampung ------------------------------------------------------------------------

local function buildHouse(map: Instance, base: CFrame, wall: Color3, roof: Color3)
	-- Rumah panggung
	local house = folder(map, "Rumah")
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			block(house, "Umpak", Vector3.new(1, 3, 1), base * CFrame.new(x * 6, 1.5, z * 5), COLOR.WoodDark, M.Wood)
		end
	end
	block(house, "Lantai", Vector3.new(16, 0.8, 15), base * CFrame.new(0, 3.2, -1), COLOR.WoodLight, M.WoodPlanks)
	block(house, "Badan", Vector3.new(14, 7, 11), base * CFrame.new(0, 7, 0.6), wall, M.WoodPlanks)
	block(house, "Pintu", Vector3.new(2.8, 5, 0.3), base * CFrame.new(-2.5, 6.1, -5), COLOR.WoodDark, M.Wood)
	block(house, "Jendela", Vector3.new(3, 2.4, 0.3), base * CFrame.new(3.4, 7.4, -5), Color3.fromRGB(150, 206, 216))
	block(house, "KusenJendela", Vector3.new(3.6, 0.4, 0.5), base * CFrame.new(3.4, 6.1, -5), COLOR.Cream)
	for side = -1, 1, 2 do
		wedge(house, "Atap", Vector3.new(17, 5, 8.6), base * CFrame.new(0, 13, side * 4.3) * CFrame.Angles(0, if side == 1 then math.pi else 0, 0), roof, M.WoodPlanks)
	end
	for step = 1, 3 do
		block(house, "Tangga", Vector3.new(3.4, 0.6, 1.2), base * CFrame.new(-2.5, 0.3 + (step - 1) * 1, -11.6 + step * 1.1), COLOR.Wood, M.Wood)
	end
end

local function buildMill(map: Instance)
	-- Pabrik mini di ujung timur, latar yang terlihat dari alun-alun
	local mill = folder(map, "PabrikMini")
	local base = CFrame.new(134, 0, 0)
	block(mill, "Gedung", Vector3.new(16, 14, 30), base * CFrame.new(2, 7, 0), Color3.fromRGB(214, 206, 190), M.CorrodedMetal)
	block(mill, "Lis", Vector3.new(16.4, 1.6, 30.4), base * CFrame.new(2, 3, 0), COLOR.Red)
	for index = 0, 2 do
		wedge(mill, "AtapGergaji", Vector3.new(16, 4, 10), base * CFrame.new(2, 16, -10 + index * 10), COLOR.SteelDark, M.Metal)
	end
	block(mill, "Pintu", Vector3.new(0.4, 8, 9), base * CFrame.new(-6.1, 4, 4), COLOR.SteelDark, M.DiamondPlate)
	for index = 0, 1 do
		cylinder(mill, "Tangki", 13, 9, base * CFrame.new(-1, 0, -23 - index * 10.5), COLOR.Steel, M.Metal)
		sphere(mill, "TutupTangki", 9, base * CFrame.new(-1, 13, -23 - index * 10.5), COLOR.Steel, M.Metal)
		cylinder(mill, "SabukTangki", 1, 9.3, base * CFrame.new(-1, 7, -23 - index * 10.5), COLOR.Yellow)
	end
	cylinder(mill, "Cerobong", 26, 3.4, base * CFrame.new(5, 12, 9), Color3.fromRGB(176, 92, 66), M.Brick)
	local mouth = cylinder(mill, "MulutCerobong", 1.6, 4.2, base * CFrame.new(5, 37, 9), COLOR.Cream)
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Asap"
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(236, 236, 232))
	smoke.Size = NumberSequence.new(3, 9)
	smoke.Transparency = NumberSequence.new(0.65, 1)
	smoke.Lifetime = NumberRange.new(5, 7)
	smoke.Rate = 2
	smoke.Speed = NumberRange.new(3, 4)
	smoke.EmissionDirection = Enum.NormalId.Right
	smoke.Parent = mouth
end

local function buildNature(map: Instance)
	local nature = folder(map, "Tanaman")
	-- Barisan sawit di luar kebun, supaya kampung terasa di tengah perkebunan
	local index = 0
	for side = -1, 1, 2 do
		for x = -138, 138, 15.3 do
			index += 1
			local palm = TreeModel.build({
				Stage = if index % 7 == 0 then "Remaja" else "Produktif",
				Seed = Formula.SeedOrder[index % 3 + 1],
				Quality = "Rendah",
				Variation = index,
				NoFruit = true,
			})
			palm:PivotTo(CFrame.new(x + math.sin(index * 5) * 2, 0, side * (124 + math.cos(index * 3) * 2)))
			palm.Parent = nature
		end
	end
	-- Pohon rindang dan semak di sela kebun
	local shades = { { -42, -56 }, { 42, 56 }, { 42, -60 }, { -42, 60 }, { -46, -92 }, { 46, 94 }, { 124, -66 }, { -124, 72 }, { 126, 60 }, { -126, -76 } }
	for number, place in shades do
		local base = CFrame.new(place[1], 0, place[2])
		cylinder(nature, "Batang", 7, 1.8, base, COLOR.WoodDark, M.Wood)
		local green = if number % 2 == 0 then COLOR.GrassDark else Color3.fromRGB(70, 132, 70)
		sphere(nature, "Tajuk", 9, base * CFrame.new(0, 9.5, 0), green, M.Grass, false)
		sphere(nature, "Tajuk", 6.5, base * CFrame.new(3.2, 8, 1.6), green:Lerp(COLOR.Grass, 0.4), M.Grass, false)
		sphere(nature, "Tajuk", 6, base * CFrame.new(-2.8, 8.4, -1.8), green:Lerp(COLOR.Ink, 0.12), M.Grass, false)
	end
	for number = 1, 26 do
		local side = if number % 2 == 0 then 1 else -1
		local x = -146 + number * 11
		if math.abs(x) > 50 then
			local base = CFrame.new(x, 0.6, side * (13 + (number % 3)))
			sphere(nature, "Semak", 3 + number % 3 * 0.5, base, COLOR.GrassDark, M.Grass, false)
			sphere(nature, "Bunga", 0.8, base * CFrame.new(0.6, 1.5, -0.8 * side), if number % 4 < 2 then COLOR.Yellow else COLOR.Red, nil, false)
		end
	end
	-- Pagar tanaman pembatas alun-alun
	for side = -1, 1, 2 do
		for x = -1, 1, 2 do
			block(nature, "PotPanjang", Vector3.new(14, 1.2, 2.4), CFrame.new(x * 34, 0.6, side * 27), COLOR.Wood, M.WoodPlanks)
			for number = -2, 2 do
				sphere(nature, "Perdu", 2.4, CFrame.new(x * 34 + number * 2.7, 1.8, side * 27), if number % 2 == 0 then COLOR.GrassDark else COLOR.Grass, M.Grass, false)
			end
		end
	end
	-- Tugu sawit emas di tengah alun-alun
	local monument = folder(map, "Tugu")
	cylinder(monument, "Dasar", 1.4, 9, CFrame.new(0, 0, 0), COLOR.Cream, M.Pebble)
	cylinder(monument, "Dasar", 1.6, 6.6, CFrame.new(0, 1, 0), COLOR.Leaf)
	local statue = TreeModel.build({ Stage = "Produktif", Seed = "Dura", Quality = "Sedang", Variation = 2, Ripe = true, Mutation = "Normal" })
	for _, part in statue:GetDescendants() do
		if part:IsA("BasePart") then
			part.Color = if part.Name == "Buah" then COLOR.Red else COLOR.Yellow:Lerp(Color3.new(1, 1, 1), if part.Name == "Daun" then 0.2 else 0)
			part.Material = M.Foil
		end
	end
	statue:PivotTo(CFrame.new(0, 2.6, 0))
	statue.Parent = monument
end

local function applyLighting()
	Lighting.ClockTime = 15.4
	Lighting.GeographicLatitude = 6
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(104, 98, 92)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 136, 128)
	Lighting.GlobalShadows = true

	local function effect(className: string): any
		local existing = Lighting:FindFirstChildOfClass(className :: any)
		if existing then
			return existing
		end
		local created = Instance.new(className :: any) :: any
		created.Parent = Lighting
		return created
	end
	local atmosphere = effect("Atmosphere")
	atmosphere.Density = 0.3
	atmosphere.Color = Color3.fromRGB(222, 226, 214)
	atmosphere.Decay = Color3.fromRGB(150, 160, 150)
	atmosphere.Haze = 1.2
	atmosphere.Glare = 0.2
	local bloom = effect("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 18
	bloom.Threshold = 1.6
	local grade = effect("ColorCorrectionEffect")
	grade.Saturation = 0.12
	grade.Contrast = 0.06
	grade.TintColor = Color3.fromRGB(255, 250, 240)
	-- Kabur kedalaman bawaan template membuat kebun buram di layar ponsel
	local depth = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if depth then
		depth.Enabled = false
	end
end

-- Membangun ulang peta dari nol dan mengembalikan foldernya.
function MapBuilder.build(): Folder
	local old = Workspace:FindFirstChild(MapBuilder.NAME)
	if old then
		old:Destroy()
	end
	-- Sisa template Baseplate akan menembus tanah peta
	for _, name in { "Baseplate", "SpawnLocation" } do
		local leftover = Workspace:FindFirstChild(name)
		if leftover and leftover:IsA("BasePart") then
			leftover:Destroy()
		end
	end

	local map = Instance.new("Folder")
	map.Name = MapBuilder.NAME
	map.Parent = Workspace

	buildGround(map)
	for index = 1, World.MaxPlots do
		buildPlot(map, index)
	end
	buildScale(map)
	buildTruck(map)
	buildShop(map)
	buildOddsBoard(map)
	buildHouse(map, CFrame.new(-134, 0, -20) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(240, 214, 160), COLOR.Red)
	buildHouse(map, CFrame.new(-134, 0, 22) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(152, 200, 190), COLOR.WoodDark)
	buildHouse(map, CFrame.new(134, 0, 40) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(236, 186, 150), Color3.fromRGB(70, 110, 130))
	buildMill(map)
	buildNature(map)

	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Name = "TitikMuncul"
	spawnLocation.Anchored = true
	spawnLocation.Size = Vector3.new(10, 0.4, 6)
	spawnLocation.CFrame = CFrame.new(0, 0.2, 14)
	spawnLocation.Transparency = 1
	spawnLocation.CanCollide = false
	spawnLocation.Neutral = true
	spawnLocation.Duration = 0
	spawnLocation.Parent = map

	applyLighting()
	return map
end

return MapBuilder
