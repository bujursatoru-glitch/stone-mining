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
	Grass = Color3.fromRGB(112, 190, 74),
	GrassDark = Color3.fromRGB(62, 150, 66),
	GrassLight = Color3.fromRGB(158, 214, 88),
	Field = Color3.fromRGB(134, 200, 78),
	FieldLight = Color3.fromRGB(154, 212, 90),
	Sand = Color3.fromRGB(250, 226, 164),
	SandWet = Color3.fromRGB(222, 186, 124),
	Foam = Color3.fromRGB(240, 252, 250),
	SeaShallow = Color3.fromRGB(92, 222, 210),
	SeaMid = Color3.fromRGB(38, 182, 200),
	Sea = Color3.fromRGB(18, 128, 178),
	Rock = Color3.fromRGB(140, 128, 132),
	RockDark = Color3.fromRGB(94, 84, 98),
	Road = Color3.fromRGB(232, 190, 128),
	RoadEdge = Color3.fromRGB(200, 152, 96),
	Plaza = Color3.fromRGB(250, 224, 176),
	PlazaDark = Color3.fromRGB(226, 148, 92),
	Water = Color3.fromRGB(74, 160, 188),
	Wood = Color3.fromRGB(158, 100, 58),
	WoodDark = Color3.fromRGB(104, 62, 44),
	WoodLight = Color3.fromRGB(222, 170, 106),
	Cream = Color3.fromRGB(255, 242, 212),
	Red = Color3.fromRGB(226, 58, 44),
	Leaf = Color3.fromRGB(24, 104, 66),
	Yellow = Color3.fromRGB(255, 200, 46),
	Steel = Color3.fromRGB(158, 172, 188),
	SteelDark = Color3.fromRGB(74, 84, 104),
	Ink = Color3.fromRGB(44, 30, 34),
	Soil = Color3.fromRGB(120, 72, 46),
	Teal = Color3.fromRGB(28, 156, 150),
	Lava = Color3.fromRGB(255, 112, 26),
}
-- Tiap kebun punya warna sendiri untuk umbul-umbul, tiang pagar, dan gapura
local PLOT_COLOR = {
	Color3.fromRGB(236, 62, 58),
	Color3.fromRGB(40, 132, 232),
	Color3.fromRGB(255, 176, 32),
	Color3.fromRGB(148, 76, 214),
	Color3.fromRGB(20, 176, 150),
	Color3.fromRGB(244, 92, 158),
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

-- Hiasan yang tidak pernah disentuh: tanpa tabrakan dan tanpa bayangan supaya murah di ponsel.
local function deco<T>(part: T & BasePart): T
	part.CanCollide = false
	part.CanQuery = false
	part.CastShadow = false
	return part
end

local function tag(instance: Instance, name: string)
	CollectionService:AddTag(instance, name)
end

-- Gunung bersegi: baji disusun melingkar, jadi punya punggungan dan lembah.
-- `hollow` > 0 menyisakan kawah di puncaknya.
local function mountain(parent: Instance, base: CFrame, height: number, radius: number, count: number, hollow: number, light: Color3, dark: Color3)
	for index = 1, count do
		local angle = index / count * math.pi * 2
		local tall = height * (0.8 + 0.2 * math.sin(index * 2.7))
		local reach = radius * (0.86 + 0.18 * math.cos(index * 1.9))
		local width = 2 * (radius + hollow) * math.tan(math.pi / count) * 0.92
		-- Sisi yang menghadap matahari lebih terang
		local lit = 0.5 + 0.5 * math.sin(angle + 0.7)
		deco(wedge(
			parent,
			"Gunung",
			Vector3.new(width, tall, reach),
			base * CFrame.Angles(0, angle, 0) * CFrame.new(0, tall / 2, -(hollow + reach / 2)),
			dark:Lerp(light, lit)
		))
	end
end

-- Umbul-umbul: tiang bambu dengan kain melengkung di ujungnya.
local function banner(parent: Instance, base: CFrame, color: Color3, height: number)
	cylinder(parent, "TiangUmbul", height, 0.36, base, COLOR.WoodLight, nil, false)
	local cursor = base * CFrame.new(0, height, 0)
	for index = 1, 4 do
		cursor = cursor * CFrame.Angles(0, 0, math.rad(-19))
		deco(block(parent, "UjungUmbul", Vector3.new(0.26, 1.7, 0.26), cursor * CFrame.new(0, 0.8, 0), COLOR.WoodLight))
		cursor = cursor * CFrame.new(0, 1.55, 0)
	end
	for index = 1, 6 do
		local fall = (index - 1) * height * 0.125
		deco(block(
			parent,
			"Kain",
			Vector3.new(2.7 - index * 0.26, height * 0.127, 0.1),
			base * CFrame.new(1.4 - index * 0.11, height * 0.98 - fall, 0) * CFrame.Angles(0, math.sin(index * 1.3) * 0.16, 0),
			if index % 2 == 0 then color:Lerp(Color3.new(1, 1, 1), 0.55) else color
		))
	end
end

-- Tali bendera segitiga warna-warni dari titik a ke b, melendut di tengah.
local function bunting(parent: Instance, a: Vector3, b: Vector3, count: number, sag: number)
	local function at(t: number): Vector3
		return a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * sag, 0)
	end
	for index = 1, count do
		local from, to = at((index - 1) / count), at(index / count)
		local middle = CFrame.lookAt((from + to) / 2, to)
		local length = (to - from).Magnitude
		deco(block(parent, "Tali", Vector3.new(0.12, 0.12, length + 0.1), middle, COLOR.Ink))
		for side = 0, 1 do
			deco(wedge(
				parent,
				"Bendera",
				Vector3.new(0.1, 1.7, length * 0.42),
				middle * CFrame.new(0, -0.85, length * (if side == 0 then 0.21 else -0.21)) * CFrame.Angles(if side == 0 then math.pi else 0, 0, if side == 0 then 0 else math.pi),
				PLOT_COLOR[index % #PLOT_COLOR + 1]
			))
		end
	end
end

local function tuft(parent: Instance, position: Vector3, size: number, color: Color3)
	for index = 1, 3 do
		deco(wedge(
			parent,
			"Rumpun",
			Vector3.new(0.16, size * (0.8 + 0.2 * index), size * 0.5),
			CFrame.new(position) * CFrame.Angles(0, index * 2.1 + position.X, 0) * CFrame.new(0, size * 0.42, -size * 0.2),
			if index == 2 then color:Lerp(COLOR.GrassLight, 0.5) else color
		))
	end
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

-- Pulau ----------------------------------------------------------------------

local function buildIsland(map: Instance)
	local ground = folder(map, "Tanah")
	local R = World.IslandRadius
	-- Lingkaran tambahan membuat garis pantai berlekuk, bukan bundar sempurna
	local lobes = {
		{ 0, 0, R }, { 98, 74, 74 }, { -104, 66, 70 }, { -88, -82, 76 }, { 96, -76, 72 }, { 22, 100, 70 }, { -24, -104, 66 },
	}
	local function layer(name: string, grow: number, top: number, color: Color3, solid: boolean)
		for index, lobe in lobes do
			local disc = cylinder(ground, name, 0.3, (lobe[3] + grow) * 2, CFrame.new(lobe[1], top - 0.3 - index * 0.012, lobe[2]), color, nil, solid)
			disc.CastShadow = false
			if name == "Buih" then
				tag(disc, "SawitBuih")
			end
		end
	end
	block(ground, "Laut", Vector3.new(2000, 0.3, 2000), CFrame.new(0, -2.05, 0), COLOR.Sea, nil, false).CastShadow = false
	layer("LautTengah", 60, -1.5, COLOR.SeaMid, false)
	layer("LautDangkal", 34, -1.25, COLOR.SeaShallow, false)
	layer("Buih", 21, -1.0, COLOR.Foam, false)
	layer("PasirBasah", 18, -0.7, COLOR.SandWet, true)
	layer("Pasir", 13, -0.3, COLOR.Sand, true)
	layer("Rumput", 0, 0, COLOR.Grass, true)

	-- Dasar laut dangkal yang tak terlihat: pemain bisa berendam semata kaki di pantai
	local floor = block(ground, "Dasar", Vector3.new(460, 6, 460), CFrame.new(0, -4.9, 0), COLOR.Sand)
	floor.Transparency = 1

	-- Bercak rumput terang dan gelap
	for index = 1, 34 do
		local angle, distance = index * 2.39996, R * math.sqrt(index / 36)
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance
		if math.abs(z) > 12 then
			cylinder(ground, "Bercak", 0.12, 9 + (index * 7) % 15, CFrame.new(x, -0.07 + index * 0.002, z), if index % 3 == 0 then COLOR.GrassDark:Lerp(COLOR.Grass, 0.45) else COLOR.GrassLight:Lerp(COLOR.Grass, 0.35), nil, false).CastShadow = false
		end
	end

	block(ground, "JalanUtama", Vector3.new(322, 0.3, 16), CFrame.new(0, 0, 0), COLOR.Road, nil, false)
	for side = -1, 1, 2 do
		block(ground, "TepiJalan", Vector3.new(322, 0.36, 1.4), CFrame.new(0, 0, side * 8.4), COLOR.RoadEdge, nil, false)
		block(ground, "JalanKebun", Vector3.new(11, 0.32, 30), CFrame.new(0, 0, side * 36), COLOR.Road, nil, false)
		-- Batu pijak di jalan utama
		for x = 54, 146, 9 do
			cylinder(ground, "BatuPijak", 0.4, 3.4 + (x % 4) * 0.4, CFrame.new(side * x, 0, math.sin(x) * 4.4), COLOR.Plaza, nil, false)
		end
	end
	-- Alun-alun berpola: lingkaran selang-seling dan jari-jari bata
	block(ground, "Alun", Vector3.new(92, 0.4, 50), CFrame.new(0, 0, 0), COLOR.PlazaDark, nil, false)
	block(ground, "AlunDalam", Vector3.new(88, 0.46, 46), CFrame.new(0, 0, 0), COLOR.Plaza, nil, false)
	for ring, diameter in { 42, 38, 31, 28 } do
		cylinder(ground, "Lingkar", 0.24 + ring * 0.03, diameter, CFrame.new(), if ring % 2 == 1 then COLOR.PlazaDark else COLOR.Cream, nil, false)
	end
	for index = 0, 11 do
		block(ground, "Jari", Vector3.new(1.1, 0.8, 5.4), CFrame.Angles(0, index / 12 * math.pi * 2, 0) * CFrame.new(0, 0, -16.6), COLOR.PlazaDark, nil, false)
	end

	-- Batas jelajah: dinding tak terlihat mengikuti pantai
	local sides = 24
	local wall = R + 30
	for index = 1, sides do
		local part = block(ground, "Batas", Vector3.new(2 * wall * math.tan(math.pi / sides) + 1, 60, 2), CFrame.Angles(0, index / sides * math.pi * 2, 0) * CFrame.new(0, 28, -wall), COLOR.Grass)
		part.Transparency = 1
		part.CanQuery = false
	end
end

-- Pulau-pulau di cakrawala: petunjuk dunia yang lebih besar. Hanya pemandangan.
local function buildHorizon(map: Instance)
	local horizon = folder(map, "Cakrawala")
	local function shore(center: Vector3, radius: number, color: Color3)
		for index = 0, 2 do
			local spot = CFrame.new(center.X + math.cos(index * 2.1) * radius * 0.3, -3.1 + index * 0.05, center.Z + math.sin(index * 2.1) * radius * 0.3)
			deco(cylinder(horizon, "Buih", 0.4, radius * 1.86, spot, COLOR.Foam, nil, false))
			deco(cylinder(horizon, "Pantai", 1.6, radius * 1.7, spot, color, nil, false))
		end
	end

	-- Pulau Vulkanik (utara)
	local fire = Vector3.new(130, 0, -470)
	shore(fire, 150, Color3.fromRGB(88, 66, 78))
	local base = CFrame.new(fire + Vector3.new(0, -4, 0))
	mountain(horizon, base, 178, 122, 13, 17, Color3.fromRGB(150, 92, 96), Color3.fromRGB(66, 44, 66))
	mountain(horizon, base * CFrame.new(-96, 0, 30), 62, 60, 9, 0, Color3.fromRGB(116, 92, 96), Color3.fromRGB(70, 54, 72))
	mountain(horizon, base * CFrame.new(102, 0, 34), 48, 56, 9, 0, Color3.fromRGB(110, 86, 92), Color3.fromRGB(66, 50, 68))
	deco(cylinder(horizon, "Kawah", 120, 40, base, Color3.fromRGB(58, 38, 52), nil, false))
	local crater = deco(cylinder(horizon, "Lava", 8, 37, base * CFrame.new(0, 132, 0), COLOR.Lava, M.Neon, false))
	for index = 1, 7 do
		-- Aliran lava berkelok mengikuti lereng
		local angle = math.pi + (index - 4) * 0.36
		local cursor = base * CFrame.Angles(0, angle, 0) * CFrame.new(0, 146, -26)
		for step = 1, 3 + index % 3 do
			cursor = cursor * CFrame.Angles(0, math.sin(step * 2 + index) * 0.22, 0)
			deco(block(horizon, "AliranLava", Vector3.new(6.4 - step * 0.7, 4, 30), cursor * CFrame.new(0, -11, -9) * CFrame.Angles(math.rad(-54), 0, 0), if step % 2 == 0 then COLOR.Yellow else COLOR.Lava, M.Neon))
			cursor = cursor * CFrame.new(0, -22, -16.4)
		end
	end
	local plume = Instance.new("ParticleEmitter")
	plume.Name = "Asap"
	plume.Texture = "rbxasset://textures/particles/smoke_main.dds"
	plume.Color = ColorSequence.new(Color3.fromRGB(255, 176, 120), Color3.fromRGB(120, 100, 122))
	plume.Size = NumberSequence.new(24, 78)
	plume.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.6, 0.65), NumberSequenceKeypoint.new(1, 1) })
	plume.Lifetime = NumberRange.new(9, 12)
	plume.Rate = 1.4
	plume.Speed = NumberRange.new(11, 15)
	plume.EmissionDirection = Enum.NormalId.Right
	plume.Parent = crater

	-- Pulau Kristal (barat)
	local ice = Vector3.new(-470, 0, -90)
	shore(ice, 96, Color3.fromRGB(196, 214, 240))
	mountain(horizon, CFrame.new(ice + Vector3.new(0, -4, 0)), 44, 84, 10, 0, Color3.fromRGB(168, 196, 236), Color3.fromRGB(96, 116, 188))
	for index = 1, 13 do
		local angle, distance = index * 2.4, 11 * math.sqrt(index)
		local tall = 128 - index * 6.6
		local lean = CFrame.new(ice + Vector3.new(math.cos(angle) * distance, 8, math.sin(angle) * distance)) * CFrame.Angles(math.sin(angle) * 0.3, angle, -math.cos(angle) * 0.3)
		local color = ({ Color3.fromRGB(112, 226, 255), Color3.fromRGB(186, 162, 255), Color3.fromRGB(224, 246, 255) })[index % 3 + 1]
		deco(block(horizon, "Kristal", Vector3.new(15 - index * 0.5, tall, 15 - index * 0.5), lean * CFrame.new(0, tall / 2, 0), color))
		deco(block(horizon, "Kristal", Vector3.one * (10.6 - index * 0.36), lean * CFrame.new(0, tall, 0) * CFrame.Angles(math.rad(45), 0, math.rad(35)), color:Lerp(Color3.new(1, 1, 1), 0.5)))
	end

	-- Rawa Toxic (timur)
	local swamp = Vector3.new(460, 0, 90)
	shore(swamp, 104, Color3.fromRGB(86, 72, 104))
	mountain(horizon, CFrame.new(swamp + Vector3.new(14, -4, 10)), 58, 82, 10, 0, Color3.fromRGB(112, 96, 146), Color3.fromRGB(56, 46, 86))
	for index = 1, 9 do
		local angle, distance = index * 2.4, 19 * math.sqrt(index)
		local foot = CFrame.new(swamp + Vector3.new(math.cos(angle) * distance - 14, 6, math.sin(angle) * distance)) * CFrame.Angles(0, 0, math.sin(index) * 0.12)
		local tall, cap = 82 - index * 5.4, 48 - index * 2.8
		deco(cylinder(horizon, "Tangkai", tall, 7.4 - index * 0.35, foot, Color3.fromRGB(206, 196, 216), nil, false))
		deco(cylinder(horizon, "Tudung", 7, cap, foot * CFrame.new(0, tall - 3, 0), Color3.fromRGB(104, 58, 158), nil, false))
		deco(cylinder(horizon, "Tudung", 7, cap * 0.7, foot * CFrame.new(0, tall + 3.6, 0), Color3.fromRGB(138, 80, 196), nil, false))
		deco(cylinder(horizon, "Tudung", 5, cap * 0.36, foot * CFrame.new(0, tall + 10, 0), Color3.fromRGB(170, 236, 62), M.Neon, false))
		deco(cylinder(horizon, "Lendir", 1.4, cap * 0.86, foot * CFrame.new(0, tall - 4.6, 0), Color3.fromRGB(146, 226, 44), M.Neon, false))
	end

	-- Pulau Langit (selatan), melayang
	local sky = Instance.new("Model")
	sky.Name = "PulauLangit"
	local center = CFrame.new(-70, 104, 430)
	local anchor = deco(cylinder(sky, "Rumput", 6, 116, center, COLOR.Grass, nil, false))
	sky.PrimaryPart = anchor
	deco(cylinder(sky, "Tanah", 7, 108, center * CFrame.new(0, -6.6, 0), COLOR.Soil, nil, false))
	mountain(sky, center * CFrame.new(0, -5, 0) * CFrame.Angles(math.pi, 0, 0), 84, 54, 11, 0, Color3.fromRGB(176, 142, 128), Color3.fromRGB(96, 74, 92))
	mountain(sky, center * CFrame.new(16, 5, 14), 48, 30, 9, 0, COLOR.GrassLight, COLOR.GrassDark)
	mountain(sky, center * CFrame.new(-20, 5, 10), 30, 24, 8, 0, COLOR.GrassLight, COLOR.GrassDark)
	-- Air terjun yang jatuh dari tepi pulau
	for index = 0, 2 do
		deco(block(sky, "AirTerjun", Vector3.new(9 - index * 1.4, 104, 2), center * CFrame.new(-26 + index * 1.4, -49 - index * 2, -57 - index), if index == 1 then COLOR.Foam else COLOR.SeaShallow))
	end
	for index = 1, 5 do
		local palm = TreeModel.build({ Stage = "Produktif", Seed = "Dura", Quality = "Rendah", Variation = index, NoFruit = true })
		palm:ScaleTo(3)
		palm:PivotTo(center * CFrame.new(math.cos(index * 1.3) * 42, 5.8, math.sin(index * 1.3) * -42))
		palm.Parent = sky
	end
	tag(sky, "SawitApung")
	sky:SetAttribute("Tinggi", 5)
	sky.Parent = horizon

	-- Awan gembung
	for index = 1, 13 do
		local cloud = Instance.new("Model")
		cloud.Name = "Awan"
		local angle = index / 13 * math.pi * 2
		local distance = 330 + (index * 73) % 210
		local origin = CFrame.new(math.cos(angle) * distance, 150 + (index * 31) % 84, math.sin(angle) * distance) * CFrame.Angles(0, -angle, 0)
		local size = 34 + (index * 17) % 26
		for puff, offset in { { 0, 0, 1 }, { 0.62, -0.14, 0.76 }, { -0.62, -0.1, 0.8 }, { 1.12, -0.24, 0.5 }, { -1.14, -0.22, 0.54 } } do
			local ball = deco(sphere(cloud, "Gumpal", size * offset[3], origin * CFrame.new((puff % 2) * 5, size * offset[2], size * offset[1]), Color3.fromRGB(255, 252, 246):Lerp(Color3.fromRGB(206, 226, 244), if puff > 3 then 0.5 else 0), nil, false))
			if puff == 1 then
				cloud.PrimaryPart = ball
			end
		end
		tag(cloud, "SawitAwan")
		cloud.Parent = horizon
	end
end

-- Kebun -------------------------------------------------------------------------

local function buildPlot(map: Instance, index: number)
	local plot = folder(map, "Kebun" .. index)
	local origin = World.plotCFrame(index)
	local width, depth = World.PlotWidth, World.PlotDepth
	local accent = PLOT_COLOR[index]
	block(plot, "TepiLahan", Vector3.new(width + 2.4, 0.26, depth + 2.4), origin, COLOR.GrassDark, nil, false)
	-- Rumput bergaris seperti kebun yang terawat
	local stripes = 7
	for stripe = 1, stripes do
		block(
			plot,
			"Lahan",
			Vector3.new(width / stripes, 0.3, depth),
			origin * CFrame.new((stripe - (stripes + 1) / 2) * width / stripes, 0, 0),
			if stripe % 2 == 0 then COLOR.FieldLight else COLOR.Field,
			nil,
			false
		)
	end

	-- Pagar dengan bukaan gerbang selebar 14 di sisi depan
	local gate = 14
	local function rail(length: number, cframe: CFrame)
		for level = 1, 2 do
			block(plot, "Pagar", Vector3.new(length, 0.5, 0.36), cframe * CFrame.new(0, 0.3 + level * 1.05, 0), COLOR.Cream)
		end
		local count = math.floor(length / 7)
		for post = 0, count do
			local spot = cframe * CFrame.new(-length / 2 + post * length / count, 0, 0)
			block(plot, "Tiang", Vector3.new(0.9, 3.3, 0.9), spot * CFrame.new(0, 1.65, 0), COLOR.WoodLight)
			deco(block(plot, "TopiTiang", Vector3.new(1.2, 0.5, 1.2), spot * CFrame.new(0, 3.5, 0), accent))
		end
	end
	rail(width, origin * CFrame.new(0, 0, depth / 2))
	rail(depth, origin * CFrame.new(width / 2, 0, 0) * CFrame.Angles(0, math.rad(90), 0))
	rail(depth, origin * CFrame.new(-width / 2, 0, 0) * CFrame.Angles(0, math.rad(90), 0))
	local side = (width - gate) / 2
	rail(side, origin * CFrame.new(gate / 2 + side / 2, 0, -depth / 2))
	rail(side, origin * CFrame.new(-gate / 2 - side / 2, 0, -depth / 2))

	-- Gapura beratap dengan papan nama pemilik, lentera, dan umbul-umbul
	local front = origin * CFrame.new(0, 0, -depth / 2)
	for post = -1, 1, 2 do
		local foot = front * CFrame.new(post * gate / 2, 0, 0)
		block(plot, "Umpak", Vector3.new(2.6, 1.4, 2.6), foot * CFrame.new(0, 0.7, 0), COLOR.Rock)
		block(plot, "TiangGapura", Vector3.new(1.5, 9.6, 1.5), foot * CFrame.new(0, 5, 0), COLOR.Wood)
		for band = 0, 1 do
			deco(block(plot, "Lis", Vector3.new(1.8, 0.6, 1.8), foot * CFrame.new(0, 2.6 + band * 1.1, 0), if band == 0 then accent else COLOR.Cream))
		end
		deco(block(plot, "TaliLentera", Vector3.new(0.12, 1.2, 0.12), foot * CFrame.new(-post * 1.7, 8.2, -0.9), COLOR.Ink))
		deco(sphere(plot, "Lentera", 1.3, foot * CFrame.new(-post * 1.7, 7.2, -0.9), Color3.fromRGB(255, 208, 116), M.Neon, false))
		banner(plot, front * CFrame.new(post * (gate / 2 + 5), 0, -1.6) * CFrame.Angles(0, if post == 1 then 0 else math.pi, 0), accent, 13)
	end
	block(plot, "PalangGapura", Vector3.new(gate + 4, 0.9, 1.3), front * CFrame.new(0, 9.9, 0), COLOR.WoodDark)
	for slope = -1, 1, 2 do
		local turn = CFrame.Angles(0, if slope == 1 then math.pi else 0, 0)
		wedge(plot, "AtapGapura", Vector3.new(gate + 7, 2.8, 3.4), front * CFrame.new(0, 11.7, slope * 1.7) * turn, accent)
		deco(wedge(plot, "AtapAtas", Vector3.new(gate - 1, 1.8, 2), front * CFrame.new(0, 13.8, slope) * turn, accent:Lerp(COLOR.Ink, 0.22)))
		deco(block(plot, "Lisplang", Vector3.new(gate + 7.4, 0.5, 0.4), front * CFrame.new(0, 10.4, slope * 3.4), COLOR.Cream))
	end
	deco(block(plot, "Bubungan", Vector3.new(gate + 0.4, 0.5, 0.7), front * CFrame.new(0, 14.8, 0), COLOR.Yellow))
	deco(block(plot, "BingkaiNama", Vector3.new(11.4, 2.9, 0.4), front * CFrame.new(0, 7.8, 0), COLOR.WoodLight))
	local board = block(plot, "PapanNama", Vector3.new(10.8, 2.3, 0.6), front * CFrame.new(0, 7.8, 0), COLOR.Leaf)
	local nameLabel = label(board, Strings.get("id", "signPlotFree"), COLOR.Cream)
	nameLabel:SetAttribute("Plot", index)
	CollectionService:AddTag(nameLabel, "SawitPlotSign")

	for spotIndex = 1, World.SpotColumns * World.SpotRows do
		local base = World.spotCFrame(index, spotIndex)
		local spot = cylinder(plot, string.format("Petak%02d", spotIndex), 0.5, 6, base, COLOR.Soil, nil, false)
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
	block(scale, "Pelat", Vector3.new(15, 0.8, 11), base * CFrame.new(0, 0.2, 0), COLOR.Steel)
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
		block(scale, "Tiang", Vector3.new(0.9, 11, 0.9), back * CFrame.new(side * 7, 5.5, 0), COLOR.SteelDark)
	end
	local board = block(scale, "Papan", Vector3.new(16, 3, 0.6), back * CFrame.new(0, 10.6, 0) * CFrame.Angles(0, math.pi, 0), COLOR.Red)
	label(board, Strings.get("id", "signSell"), COLOR.Cream)
	local dial = back * CFrame.new(0, 6.3, 0.1) * CFrame.Angles(math.rad(90), 0, 0)
	cylinder(scale, "Bingkai", 0.7, 5.2, dial, COLOR.SteelDark)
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
	block(truck, "Alas", Vector3.new(6.8, 0.5, 11), base * CFrame.new(0, 2.8, 2.6), COLOR.Wood)
	for side = -1, 1, 2 do
		block(truck, "Bak", Vector3.new(0.4, 2.6, 11), base * CFrame.new(side * 3.3, 4.3, 2.6), COLOR.Teal)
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
		block(truck, "BakUjung", Vector3.new(6.8, 2.6, 0.4), base * CFrame.new(0, 4.3, -2.8 + z * 10.8), COLOR.Teal)
	end
	fruitPile(truck, base * CFrame.new(0, 3.4, 2.6), 11, 2.4)
end

local function buildShop(map: Instance)
	local shop = folder(map, "TokoTani")
	local base = CFrame.new(World.ShopPosition + Vector3.new(0, 0, -10))
	block(shop, "Lantai", Vector3.new(18, 0.9, 12), base * CFrame.new(0, 0.2, 0), COLOR.WoodLight)
	block(shop, "DindingBelakang", Vector3.new(18, 9, 0.6), base * CFrame.new(0, 5, -5.7), COLOR.Teal)
	for side = -1, 1, 2 do
		block(shop, "DindingSamping", Vector3.new(0.6, 9, 7), base * CFrame.new(side * 8.7, 5, -2.5), COLOR.Teal)
		block(shop, "Tiang", Vector3.new(0.8, 9, 0.8), base * CFrame.new(side * 8.6, 5, 5.4), COLOR.Wood)
	end
	-- Lis dan poster sawit di dinding luar toko
	for side = -1, 1, 2 do
		for level = 0, 2 do
			deco(block(shop, "LisDinding", Vector3.new(0.8, 0.5, 7.2), base * CFrame.new(side * 8.75, 2 + level * 3.2, -2.5), COLOR.Cream))
		end
		deco(block(shop, "Poster", Vector3.new(0.9, 3.6, 3.6), base * CFrame.new(side * 8.75, 5.4, -2.5) * CFrame.Angles(math.rad(45), 0, 0), COLOR.Yellow))
		local fruit = TreeModel.buildFruit("Dura", "Normal", 1.7, 3)
		fruit:PivotTo(base * CFrame.new(side * 9.4, 5.4, -2.5))
		fruit.Parent = shop
		deco(sphere(shop, "Lentera", 1.3, base * CFrame.new(side * 7.4, 8, 7.4), Color3.fromRGB(255, 208, 116), M.Neon, false))
	end
	for level = 0, 2 do
		deco(block(shop, "LisDinding", Vector3.new(18.2, 0.5, 0.8), base * CFrame.new(0, 2 + level * 3.2, -5.75), COLOR.Cream))
	end
	block(shop, "Meja", Vector3.new(15, 3, 2.2), base * CFrame.new(0, 2.1, 2.6), COLOR.Wood)
	block(shop, "AlasMeja", Vector3.new(15.8, 0.4, 2.8), base * CFrame.new(0, 3.8, 2.6), COLOR.Cream)
	-- Tenda belang merah krem
	for index = 0, 9 do
		block(
			shop,
			"Tenda",
			Vector3.new(2, 0.35, 7),
			base * CFrame.new(-9 + index * 2, 9.4, 5.4) * CFrame.Angles(math.rad(20), 0, 0),
			if index % 2 == 0 then COLOR.Red else COLOR.Cream
		)
	end
	block(shop, "Atap", Vector3.new(20, 0.6, 9), base * CFrame.new(0, 10.4, -2), COLOR.WoodDark)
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
			if index % 2 == 0 then COLOR.Cream else Color3.fromRGB(196, 170, 226)
		)
		sack.CanCollide = false
	end
	for index = 1, 3 do
		block(shop, "Peti", Vector3.new(3, 2.4, 3), base * CFrame.new(11.4, 1.2 + (if index == 3 then 2.4 else 0), -3 + (index % 2) * 3.4) * CFrame.Angles(0, index * 0.25, 0), COLOR.WoodLight)
	end
end

-- Papan peluang: angka diambil dari rumus yang sama dengan undian server.
local function buildOddsBoard(map: Instance)
	local board = folder(map, "PapanMutasi")
	local base = CFrame.lookAt(Vector3.new(-37, 0, 16), Vector3.new(0, 0, 4))
	for side = -1, 1, 2 do
		block(board, "Tiang", Vector3.new(0.8, 9, 0.8), base * CFrame.new(side * 6.2, 4.5, 0), COLOR.Wood)
	end
	local face = block(board, "Papan", Vector3.new(12, 6.4, 0.5), base * CFrame.new(0, 5.6, 0), COLOR.Cream)
	block(board, "BingkaiPapan", Vector3.new(12.8, 7.2, 0.4), base * CFrame.new(0, 5.6, 0.1), COLOR.Leaf)
	for slope = -1, 1, 2 do
		wedge(board, "AtapPapan", Vector3.new(15, 1.8, 2), base * CFrame.new(0, 10, slope) * CFrame.Angles(0, if slope == 1 then math.pi else 0, 0), COLOR.Red)
	end
	for quarter, id in { "Golden", "Crystal", "Flame", "Toxic" } do
		local sample = TreeModel.buildFruit("Dura", id, 1.2, 3)
		sample:PivotTo(base * CFrame.new(-6 + quarter * 2.4, 11.6, 0))
		sample.Parent = board
	end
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

-- Rumah panggung beratap gonjong: ujung bubungan melengkung naik.
local function buildHouse(map: Instance, base: CFrame, wall: Color3, roof: Color3)
	local house = folder(map, "Rumah")
	for x = -1, 1 do
		for z = -1, 1, 2 do
			block(house, "Umpak", Vector3.new(1.1, 3, 1.1), base * CFrame.new(x * 7, 1.5, z * 5), COLOR.WoodDark)
		end
	end
	block(house, "Lantai", Vector3.new(19, 0.9, 16), base * CFrame.new(0, 3.2, -1), COLOR.WoodLight)
	block(house, "Badan", Vector3.new(16.4, 7, 11), base * CFrame.new(0, 7, 0.6), wall)
	block(house, "LisBawah", Vector3.new(16.8, 0.9, 11.4), base * CFrame.new(0, 4.1, 0.6), roof)
	-- Ukiran: deretan kotak warna-warni di bawah atap
	for index = 0, 10 do
		deco(block(house, "Ukiran", Vector3.new(1.05, 1.05, 0.3), base * CFrame.new(-7 + index * 1.4, 9.7, -5) * CFrame.Angles(0, 0, math.rad(45)), if index % 2 == 0 then COLOR.Yellow else COLOR.Red))
	end
	block(house, "KusenPintu", Vector3.new(3.8, 5.6, 0.3), base * CFrame.new(0, 6.3, -4.95), COLOR.Cream)
	block(house, "Pintu", Vector3.new(2.8, 5, 0.4), base * CFrame.new(0, 6.1, -5), COLOR.WoodDark)
	for side = -1, 1, 2 do
		block(house, "KusenJendela", Vector3.new(3.4, 3.2, 0.3), base * CFrame.new(side * 5, 7, -4.95), COLOR.Cream)
		block(house, "Jendela", Vector3.new(2.6, 2.4, 0.4), base * CFrame.new(side * 5, 7, -5), Color3.fromRGB(255, 214, 128), M.Neon)
		deco(block(house, "PotJendela", Vector3.new(3.4, 0.7, 1), base * CFrame.new(side * 5, 5.1, -5.4), COLOR.Wood))
		for flower = -1, 1 do
			deco(sphere(house, "Bunga", 0.9, base * CFrame.new(side * 5 + flower, 5.8, -5.5), if flower == 0 then COLOR.Yellow else COLOR.Red, nil, false))
		end
		-- Pagar beranda
		block(house, "PagarBeranda", Vector3.new(6.4, 0.35, 0.35), base * CFrame.new(side * 6, 5.4, -8.7), COLOR.Cream)
		for post = 0, 3 do
			block(house, "Jeruji", Vector3.new(0.35, 2, 0.35), base * CFrame.new(side * (3 + post * 2), 4.6, -8.7), COLOR.Cream)
		end
		block(house, "TiangBeranda", Vector3.new(0.7, 7, 0.7), base * CFrame.new(side * 9, 7, -8.6), COLOR.Wood)
		-- Atap
		wedge(house, "Atap", Vector3.new(19, 6, 10), base * CFrame.new(0, 13.4, side * 5 - 1) * CFrame.Angles(0, if side == 1 then math.pi else 0, 0), roof)
		wedge(house, "AtapAtas", Vector3.new(13, 2.4, 4), base * CFrame.new(0, 17, side * 2 - 1) * CFrame.Angles(0, if side == 1 then math.pi else 0, 0), roof:Lerp(COLOR.Ink, 0.18))
		block(house, "Lisplang", Vector3.new(19.4, 0.6, 0.5), base * CFrame.new(0, 10.6, side * 10 - 1), COLOR.Cream)
		-- Gonjong
		for tier = 0, 1 do
			local cursor = base * CFrame.new(side * (if tier == 0 then 8.4 else 5.4), if tier == 0 then 15.6 else 17.6, -1) * CFrame.Angles(0, 0, math.rad(-side * 62))
			for step = 1, 4 do
				local thick = 1.9 - step * 0.4
				deco(block(house, "Gonjong", Vector3.new(thick, 2.5, thick * 1.3), cursor * CFrame.new(0, 1, 0), if step == 4 then COLOR.Yellow else roof:Lerp(COLOR.Ink, 0.1)))
				cursor = cursor * CFrame.new(0, 2, 0) * CFrame.Angles(0, 0, math.rad(side * 15))
			end
		end
	end
	for side = -1, 1, 2 do
		block(house, "KusenSamping", Vector3.new(0.4, 3.4, 3.8), base * CFrame.new(side * 8.2, 7, 0.6), COLOR.Cream)
		block(house, "JendelaSamping", Vector3.new(0.5, 2.6, 3), base * CFrame.new(side * 8.2, 7, 0.6), Color3.fromRGB(255, 214, 128), M.Neon)
		block(house, "KusenBelakang", Vector3.new(3.8, 3.4, 0.4), base * CFrame.new(side * 4.4, 7, 6.1), COLOR.Cream)
		block(house, "JendelaBelakang", Vector3.new(3, 2.6, 0.5), base * CFrame.new(side * 4.4, 7, 6.1), Color3.fromRGB(255, 214, 128), M.Neon)
		for corner = -1, 1, 2 do
			block(house, "TiangSudut", Vector3.new(0.8, 7, 0.8), base * CFrame.new(side * 8.1, 7, 0.6 + corner * 5.4), COLOR.WoodDark)
		end
	end
	for step = 1, 3 do
		block(house, "Tangga", Vector3.new(4, 0.7, 1.4), base * CFrame.new(0, 0.3 + (step - 1) * 1, -12.6 + step * 1.2), COLOR.Wood)
	end
end

local function buildMill(map: Instance)
	-- Pabrik mini di ujung timur, latar yang terlihat dari alun-alun
	local mill = folder(map, "PabrikMini")
	local base = CFrame.new(134, 0, 0)
	block(mill, "Gedung", Vector3.new(16, 14, 30), base * CFrame.new(2, 7, 0), Color3.fromRGB(214, 206, 190))
	block(mill, "Lis", Vector3.new(16.4, 1.6, 30.4), base * CFrame.new(2, 3, 0), COLOR.Red)
	for index = 0, 2 do
		wedge(mill, "AtapGergaji", Vector3.new(16, 4, 10), base * CFrame.new(2, 16, -10 + index * 10), COLOR.SteelDark)
	end
	block(mill, "Pintu", Vector3.new(0.4, 8, 9), base * CFrame.new(-6.1, 4, 4), COLOR.SteelDark)
	for index = 0, 1 do
		cylinder(mill, "Tangki", 13, 9, base * CFrame.new(-1, 0, -23 - index * 10.5), COLOR.Steel)
		sphere(mill, "TutupTangki", 9, base * CFrame.new(-1, 13, -23 - index * 10.5), COLOR.Steel)
		cylinder(mill, "SabukTangki", 1, 9.3, base * CFrame.new(-1, 7, -23 - index * 10.5), COLOR.Yellow)
	end
	cylinder(mill, "Cerobong", 26, 3.4, base * CFrame.new(5, 12, 9), Color3.fromRGB(176, 92, 66))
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

-- Tempat yang dipakai bangunan, supaya tanaman hias tidak tumbuh di dalamnya.
local function isFree(x: number, z: number, margin: number): boolean
	if math.abs(z) < 13 + margin or (math.abs(x) < 50 + margin and math.abs(z) < 30 + margin) then
		return false
	end
	if math.abs(x) > 116 - margin and math.abs(z) < 48 + margin then
		return false
	end
	for _, plot in World.Plots do
		if math.abs(x - plot.Center.X) < World.PlotWidth / 2 + 3 + margin and math.abs(z - plot.Center.Z) < World.PlotDepth / 2 + 3 + margin then
			return false
		end
	end
	return true
end

local function buildNature(map: Instance)
	local nature = folder(map, "Tanaman")
	-- Kelapa sawit hias di sepanjang garis pantai
	for index = 1, 34 do
		local angle = index / 34 * math.pi * 2 + math.sin(index * 5) * 0.05
		local distance = World.IslandRadius - 9 + math.sin(index * 3.3) * 6
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance
		if isFree(x, z, 3) then
			local palm = TreeModel.build({
				Stage = if index % 6 == 0 then "Remaja" else "Produktif",
				Seed = Formula.SeedOrder[index % 3 + 1],
				Quality = "Rendah",
				Variation = index,
				NoFruit = true,
			})
			palm:ScaleTo(1.15 + (index % 4) * 0.16)
			palm:PivotTo(CFrame.new(x, 0, z) * CFrame.Angles(math.sin(index * 2) * 0.12, 0, math.cos(index * 2) * 0.12))
			palm.Parent = nature
		end
	end
	-- Pohon rindang bergumpal
	local shades = { { -42, -50 }, { 42, 50 }, { 42, -100 }, { -42, 100 }, { -43, -106 }, { 44, 104 }, { 124, -60 }, { -124, 64 }, { 126, 66 }, { -124, -66 } }
	for number, place in shades do
		local base = CFrame.new(place[1], 0, place[2])
		local size = 1 + (number % 3) * 0.16
		cylinder(nature, "Batang", 8 * size, 2, base, COLOR.WoodDark, nil, true)
		local green = if number % 3 == 0 then Color3.fromRGB(244, 112, 132) elseif number % 3 == 1 then COLOR.GrassDark else Color3.fromRGB(36, 158, 118)
		for puff, offset in { { 0, 10, 0, 9 }, { 3.6, 8.4, 1.8, 7 }, { -3.4, 8.8, -1.6, 6.8 }, { 0.6, 8.2, -3.6, 6.2 }, { 0.8, 13, 0.6, 6 } } do
			deco(sphere(nature, "Tajuk", offset[4] * size, base * CFrame.new(offset[1] * size, offset[2] * size, offset[3] * size), green:Lerp(if puff == 5 then COLOR.Cream else COLOR.Ink, if puff == 5 then 0.28 else (puff % 3) * 0.07), nil, false))
		end
	end
	-- Rumpun rumput, bunga, dan jamur kecil
	for index = 1, 150 do
		local angle, distance = index * 2.39996 + 0.4, World.IslandRadius * math.sqrt(index / 156)
		local x, z = math.cos(angle) * distance, math.sin(angle) * distance
		if isFree(x, z, -1) then
			if index % 3 == 0 then
				local color = PLOT_COLOR[index % #PLOT_COLOR + 1]:Lerp(COLOR.Cream, 0.15)
				for petal = 0, 2 do
					local spot = CFrame.new(x + math.cos(petal * 2.1) * 0.9, 0, z + math.sin(petal * 2.1) * 0.9)
					deco(cylinder(nature, "Tangkai", 0.9 + petal * 0.3, 0.16, spot, COLOR.GrassDark, nil, false))
					deco(sphere(nature, "Bunga", 0.75, spot * CFrame.new(0, 1.1 + petal * 0.3, 0), color, nil, false))
				end
			else
				tuft(nature, Vector3.new(x, 0, z), 1.5 + (index % 4) * 0.35, COLOR.GrassDark)
			end
		end
	end
	-- Batu karang di pantai
	for index = 1, 22 do
		local angle = index * 2.39996
		local distance = World.IslandRadius + 8 + (index * 7) % 13
		local base = CFrame.new(math.cos(angle) * distance, -1.2, math.sin(angle) * distance)
		if math.abs(base.Z) > 14 then
			local size = 3 + (index * 5) % 6
			for chunk = 0, 1 do
				deco(block(
					nature,
					"Karang",
					Vector3.new(size * (1 - chunk * 0.4), size * (0.8 - chunk * 0.3), size * (0.8 - chunk * 0.2)),
					base * CFrame.new(chunk * size * 0.6, size * 0.2, chunk * 1.4) * CFrame.Angles(index, index * 2 + chunk, 0.4),
					if chunk == 0 then COLOR.Rock else COLOR.RockDark
				))
			end
		end
	end
	-- Semak bunga di tepi jalan dan pot pembatas alun-alun
	for number = 1, 22 do
		local side = if number % 2 == 0 then 1 else -1
		local x = -138 + number * 12
		if math.abs(x) > 52 and math.abs(x) < 118 then
			local base = CFrame.new(x, 0.7, side * 11.6)
			deco(sphere(nature, "Semak", 3.6, base, COLOR.GrassDark, nil, false))
			deco(sphere(nature, "Semak", 2.7, base * CFrame.new(1.7, -0.1, 0.4), Color3.fromRGB(36, 158, 118), nil, false))
			for bloom = 0, 2 do
				deco(sphere(nature, "Bunga", 0.8, base * CFrame.new(bloom * 0.9 - 0.7, 1.4 - bloom * 0.3, -side * (0.7 + bloom * 0.4)), PLOT_COLOR[number % #PLOT_COLOR + 1], nil, false))
			end
		end
	end
	for side = -1, 1, 2 do
		for x = -1, 1, 2 do
			block(nature, "PotPanjang", Vector3.new(16, 1.4, 2.6), CFrame.new(x * 34, 0.7, side * 26.4), COLOR.Cream)
			deco(block(nature, "LisPot", Vector3.new(16.3, 0.4, 2.9), CFrame.new(x * 34, 1.3, side * 26.4), PLOT_COLOR[x + side + 3]))
			for number = -2, 2 do
				deco(sphere(nature, "Perdu", 2.6, CFrame.new(x * 34 + number * 3, 2.1, side * 26.4), if number % 2 == 0 then COLOR.GrassDark else COLOR.Grass, nil, false))
				deco(sphere(nature, "Bunga", 0.8, CFrame.new(x * 34 + number * 3 + 0.5, 3.3, side * 26), if number % 2 == 0 then COLOR.Yellow else Color3.fromRGB(244, 92, 158), nil, false))
			end
		end
	end
end

-- Pohon Induk Mutasi: ikon pulau. Satu pohon raksasa yang tajuknya terbelah menjadi empat
-- mutasi, dengan urat menyala yang menjalar dari akar ke tajuk.
local function buildMotherTree(map: Instance)
	local tree = folder(map, "PohonInduk")
	local quarters = { "Golden", "Crystal", "Flame", "Toxic" }
	local glow = {
		Golden = Color3.fromRGB(255, 200, 40),
		Crystal = Color3.fromRGB(80, 214, 255),
		Flame = Color3.fromRGB(255, 104, 24),
		Toxic = Color3.fromRGB(140, 232, 40),
	}
	cylinder(tree, "Kolam", 1.3, 23, CFrame.new(), COLOR.Cream)
	cylinder(tree, "Tanah", 1.5, 20.6, CFrame.new(), COLOR.GrassDark)
	cylinder(tree, "Gundukan", 2.3, 14, CFrame.new(), COLOR.Grass)

	-- Batang meliuk yang mengecil ke atas
	local cursor = CFrame.new(0, 1, 0)
	local segments = 9
	for index = 1, segments do
		local wide = 9.4 - index * 0.55
		local tone = if index % 2 == 0 then Color3.fromRGB(128, 84, 62) else Color3.fromRGB(98, 62, 58)
		cylinder(tree, "Batang", 5, wide, cursor, tone)
		for scale = 1, 7 do
			-- Sisik pangkal pelepah
			local angle = scale / 7 * math.pi * 2 + index * 0.45
			deco(block(tree, "Sisik", Vector3.new(wide * 0.4, 3.2, 1.1), cursor * CFrame.Angles(0, angle, 0) * CFrame.new(0, 2.6, -wide * 0.49) * CFrame.Angles(math.rad(-20), 0, 0), tone:Lerp(COLOR.WoodLight, 0.18 + (scale % 3) * 0.12)))
		end
		for quarter, id in quarters do
			-- Urat menyala
			local angle = quarter / 4 * math.pi * 2 + index * 0.45 + 0.42
			deco(block(tree, "Urat", Vector3.new(0.9, 5, 0.8), cursor * CFrame.Angles(0, angle, 0) * CFrame.new(0, 2.4, -wide * 0.5 - 0.35) * CFrame.Angles(0, 0, math.rad(if index % 2 == 0 then 14 else -14)), glow[id], M.Neon))
		end
		cursor = cursor * CFrame.new(0, 4.4, 0) * CFrame.Angles(math.sin(index * 0.9) * 0.075, 0, math.cos(index * 0.9) * 0.075)
	end
	-- Akar menjalar dengan ujung menyala
	for index = 1, 8 do
		local id = quarters[(index - 1) % 4 + 1]
		local root = CFrame.Angles(0, index / 8 * math.pi * 2 + 0.3, 0) * CFrame.new(0, 3.8, -3)
		for step = 1, 3 do
			root = root * CFrame.Angles(math.rad(if step == 1 then -34 else 13), math.sin(index + step) * 0.3, 0)
			deco(block(tree, "Akar", Vector3.new(2.5 - step * 0.45, 2.3 - step * 0.45, 3.9), root * CFrame.new(0, 0, -1.7), Color3.fromRGB(98, 62, 58)))
			root = root * CFrame.new(0, 0, -3.3)
		end
		deco(sphere(tree, "Tunas", 1.3, root, glow[id], M.Neon, false))
	end

	-- Tajuk: 20 pelepah raksasa, seperempat untuk tiap mutasi
	local crown = cursor
	deco(sphere(tree, "Pucuk", 9, crown, Color3.fromRGB(98, 62, 58), nil, false))
	for index = 1, 20 do
		local look = Mutations[quarters[math.floor((index - 1) / 5) + 1]].Look
		local upper = index % 2 == 0
		local before = #tree:GetChildren()
		TreeModel.frond(
			tree,
			crown * CFrame.Angles(0, index / 20 * math.pi * 2, 0) * CFrame.new(0, if upper then 1.5 else 0, -2.4),
			if upper then 26 else 31,
			9.6,
			if upper then 66 else 42,
			if upper then 40 else 62,
			look.FrondColor or COLOR.Grass,
			look.FrondTip or COLOR.GrassLight,
			5,
			false
		)
		for number, part in tree:GetChildren() do
			if number > before and part:IsA("BasePart") then
				-- Bilah raksasa perlu lebih tebal supaya tidak setipis kertas
				part.Size = Vector3.new(0.5, part.Size.Y, part.Size.Z)
				part.CastShadow = false
			end
		end
	end
	for quarter, id in quarters do
		local fruit = TreeModel.buildFruit("Dura", id, 5.4, 4)
		fruit.Name = "BuahInduk"
		fruit:PivotTo(crown * CFrame.Angles(0, (quarter - 0.4) / 4 * math.pi * 2, 0) * CFrame.new(0, -3.4, -6.6))
		fruit.Parent = tree
		local sparkle = Instance.new("ParticleEmitter")
		sparkle.Name = "Kilau"
		sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkle.Color = ColorSequence.new(glow[id])
		sparkle.Size = NumberSequence.new(1.6, 0)
		sparkle.Lifetime = NumberRange.new(3, 5)
		sparkle.Rate = 4
		sparkle.Speed = NumberRange.new(1, 3)
		sparkle.Acceleration = Vector3.new(0, -2.4, 0)
		sparkle.SpreadAngle = Vector2.new(180, 180)
		sparkle.LightEmission = 0.8
		sparkle.Parent = fruit.PrimaryPart
	end
end

-- Dermaga, perahu, dan hiasan pesta di sekitar alun-alun.
local function buildFestival(map: Instance)
	local festival = folder(map, "Hiasan")
	-- Bendera dari tiang ke tiang, melingkari Pohon Induk
	local poles = {}
	for index = 0, 7 do
		local angle = (index + 0.5) / 8 * math.pi * 2
		local spot = Vector3.new(math.cos(angle) * 44, 0, math.sin(angle) * 22)
		cylinder(festival, "Tiang", 13, 0.7, CFrame.new(spot), COLOR.Cream)
		deco(sphere(festival, "Lampu", 1.7, CFrame.new(spot + Vector3.new(0, 13.6, 0)), Color3.fromRGB(255, 214, 128), M.Neon, false))
		deco(cylinder(festival, "LisTiang", 0.8, 1.1, CFrame.new(spot + Vector3.new(0, 3, 0)), PLOT_COLOR[index % 6 + 1], nil, false))
		poles[index + 1] = spot + Vector3.new(0, 12.6, 0)
	end
	for index = 1, #poles do
		bunting(festival, poles[index], poles[index % #poles + 1], 6, 3)
	end
	-- Umbul-umbul di sepanjang jalan utama
	for side = -1, 1, 2 do
		for index = 0, 3 do
			local x = side * (58 + index * 17)
			for edge = -1, 1, 2 do
				banner(festival, CFrame.new(x, 0, edge * 9.8) * CFrame.Angles(0, if side == 1 then 0 else math.pi, 0), PLOT_COLOR[(index + edge + 1) % 6 + 1], 12)
			end
		end
	end
	-- Dermaga di ujung barat
	local dock = CFrame.new(-178, 0.2, 0)
	for plank = 0, 11 do
		block(festival, "Papan", Vector3.new(3.4, 0.5, 11), dock * CFrame.new(18 - plank * 3.7, 0, 0), if plank % 2 == 0 then COLOR.WoodLight else COLOR.Wood)
	end
	for post = 0, 4 do
		for side = -1, 1, 2 do
			cylinder(festival, "Pancang", 6.4, 1.3, dock * CFrame.new(16 - post * 9, -3, side * 5.6), COLOR.WoodDark, nil, false)
			deco(cylinder(festival, "TopiPancang", 0.6, 1.6, dock * CFrame.new(16 - post * 9, 3.3, side * 5.6), COLOR.Cream, nil, false))
		end
	end
	-- Perahu bercadik warna-warni
	local boat = Instance.new("Model")
	boat.Name = "Perahu"
	local hull = CFrame.new(-196, -0.6, 16)
	local body = deco(block(boat, "Lambung", Vector3.new(16, 2.4, 5), hull, COLOR.Red))
	boat.PrimaryPart = body
	deco(block(boat, "Garis", Vector3.new(16.2, 0.7, 5.3), hull * CFrame.new(0, 1, 0), COLOR.Cream))
	deco(block(boat, "Dek", Vector3.new(15, 0.4, 4.2), hull * CFrame.new(0, 1.3, 0), COLOR.WoodLight))
	for side = -1, 1, 2 do
		local bow = hull * CFrame.new(side * 7.6, 0, 0) * CFrame.Angles(0, 0, math.rad(side * 24))
		deco(block(boat, "Haluan", Vector3.new(6, 2.2, 3.6), bow * CFrame.new(side * 2, 0.2, 0), COLOR.Red))
		deco(block(boat, "Haluan", Vector3.new(4.6, 1.6, 2), bow * CFrame.new(side * 6, 1.6, 0) * CFrame.Angles(0, 0, math.rad(side * 26)), COLOR.Yellow))
		deco(block(boat, "Cadik", Vector3.new(17, 0.7, 0.7), hull * CFrame.new(0, -0.2, side * 7.6), COLOR.WoodLight))
		for arm = -1, 1, 2 do
			deco(block(boat, "Lengan", Vector3.new(0.5, 0.5, 7), hull * CFrame.new(arm * 4.4, 1.2, side * 4.6) * CFrame.Angles(math.rad(side * 11), 0, 0), COLOR.Wood))
		end
	end
	deco(cylinder(boat, "TiangLayar", 15, 0.6, hull * CFrame.new(0, 1, 0), COLOR.Wood, nil, false))
	for strip = 0, 4 do
		deco(wedge(boat, "Layar", Vector3.new(0.3, 2.4, 9.6 - strip * 1.9), hull * CFrame.new(-(9.6 - strip * 1.9) / 2 - 0.4, 4.6 + strip * 2.4, 0) * CFrame.Angles(0, math.rad(90), 0), if strip % 2 == 0 then COLOR.Yellow else COLOR.Cream))
	end
	tag(boat, "SawitApung")
	boat:SetAttribute("Tinggi", 0.5)
	boat.Parent = festival
end

-- Sore tropis: matahari hangat dan miring, bayangan kebiruan, warna segar.
local function applyLighting()
	Lighting.ClockTime = 15.8
	Lighting.GeographicLatitude = 12
	Lighting.Brightness = 2.8
	Lighting.Ambient = Color3.fromRGB(120, 116, 132)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 154, 172)
	Lighting.ColorShift_Top = Color3.fromRGB(44, 30, 8)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.3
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
	atmosphere.Density = 0.24
	atmosphere.Offset = 0.1
	atmosphere.Color = Color3.fromRGB(206, 232, 244)
	atmosphere.Decay = Color3.fromRGB(120, 170, 200)
	atmosphere.Haze = 0.6
	atmosphere.Glare = 0.2
	local bloom = effect("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 18
	bloom.Threshold = 1.6
	local grade = effect("ColorCorrectionEffect")
	grade.Saturation = 0.16
	grade.Contrast = 0.08
	grade.TintColor = Color3.fromRGB(255, 252, 244)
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

	buildIsland(map)
	buildHorizon(map)
	for index = 1, World.MaxPlots do
		buildPlot(map, index)
	end
	buildScale(map)
	buildTruck(map)
	buildShop(map)
	buildOddsBoard(map)
	buildHouse(map, CFrame.new(-128, 0, -26) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(255, 226, 160), COLOR.Red)
	buildHouse(map, CFrame.new(-128, 0, 26) * CFrame.Angles(0, math.rad(-90), 0), Color3.fromRGB(150, 222, 214), Color3.fromRGB(232, 116, 40))
	buildHouse(map, CFrame.new(128, 0, 34) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(255, 200, 176), Color3.fromRGB(32, 128, 170))
	buildMill(map)
	buildNature(map)
	buildMotherTree(map)
	buildFestival(map)

	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Name = "TitikMuncul"
	spawnLocation.Anchored = true
	spawnLocation.Size = Vector3.new(10, 0.4, 6)
	spawnLocation.CFrame = CFrame.new(0, 0.3, 15)
	spawnLocation.Transparency = 1
	spawnLocation.CanCollide = false
	spawnLocation.Neutral = true
	spawnLocation.Duration = 0
	spawnLocation.Parent = map

	applyLighting()
	return map
end

return MapBuilder
