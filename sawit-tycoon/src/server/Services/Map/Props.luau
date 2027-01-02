--!strict
-- Benda berulang: atap pelana, pagar, lampu, tiang listrik, karung, tumpukan TBS, dan umbul-umbul.

local CollectionService = game:GetService("CollectionService")
local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Build = require(Sawit.Build)
local Hash = require(Sawit.Hash)
local TreeKit = require(Sawit.TreeKit)

local Props = {}
local M = Enum.Material
local rgb = Color3.fromRGB

Props.Color = {
	Wood = rgb(122, 86, 54),
	WoodDark = rgb(78, 54, 36),
	WoodLight = rgb(160, 122, 80),
	Bamboo = rgb(168, 146, 88),
	Zinc = rgb(132, 136, 138),
	Rust = rgb(128, 74, 48),
	RoofRed = rgb(142, 52, 38),
	RoofTile = rgb(150, 76, 48),
	Plaster = rgb(214, 204, 182),
	Concrete = rgb(150, 148, 142),
	Steel = rgb(96, 102, 108),
	Dark = rgb(34, 32, 30),
	White = rgb(232, 230, 222),
	FlagRed = rgb(186, 24, 30),
	Warm = rgb(255, 214, 150),
	Green = rgb(44, 96, 58),
}
local C = Props.Color
Props.WOOD = { Material = M.Wood }
Props.PLANK = { Material = M.WoodPlanks }
Props.STONE = { Material = M.Concrete }
Props.METAL = { Material = M.Metal }
Props.DECO = { Material = M.Wood, Collide = false }
Props.CLOTH = { Material = M.Fabric, Collide = false }

-- Atap pelana; bubungan sejajar sumbu X. base = tengah alas atap.
function Props.gable(parent: Instance, base: CFrame, width: number, depth: number, height: number, overhang: number, color: Color3, material: Enum.Material, wall: Color3?, wallMaterial: Enum.Material?)
	local run = depth / 2 + overhang
	local slope = math.atan2(height, depth / 2)
	local length = run / math.cos(slope)
	for side = -1, 1, 2 do
		local center = base * CFrame.new(0, height - math.tan(slope) * run / 2, side * run / 2) * CFrame.Angles(side * slope, 0, 0)
		Build.block(parent, "Atap", Vector3.new(width + overhang * 2, 0.28, length), center, color, { Material = material })
		-- Talang dan papan tepi membuat ujung atap tidak setipis kertas
		Build.block(parent, "Lisplang", Vector3.new(width + overhang * 2 + 0.1, 0.34, 0.16), center * CFrame.new(0, -0.12, side * length / 2), C.WoodDark, Props.DECO)
		if wall then
			for edge = -1, 1, 2 do
				Build.wedge(
					parent,
					"Ampig",
					Vector3.new(0.3, height, depth / 2),
					base * CFrame.new(edge * (width / 2 - 0.15), height / 2, side * depth / 4) * CFrame.Angles(0, if side > 0 then math.pi else 0, 0),
					wall,
					{ Material = wallMaterial or M.WoodPlanks }
				)
			end
		end
	end
	Build.block(parent, "Bubungan", Vector3.new(width + overhang * 2 + 0.2, 0.3, 0.9), base * CFrame.new(0, height + 0.1, 0), color:Lerp(C.Dark, 0.25), { Material = material })
end

-- Jendela berbingkai yang menyala malam hari (client membaca tag SawitJendela).
function Props.window(parent: Instance, cframe: CFrame, width: number, height: number)
	local pane = Build.block(parent, "Jendela", Vector3.new(width, height, 0.12), cframe, rgb(70, 84, 92), { Material = M.Glass, Reflectance = 0.12 })
	CollectionService:AddTag(pane, "SawitJendela")
	for _, frame in {
		{ Vector3.new(width + 0.5, 0.25, 0.3), CFrame.new(0, height / 2 + 0.1, 0) },
		{ Vector3.new(width + 0.7, 0.25, 0.5), CFrame.new(0, -height / 2 - 0.1, 0) },
		{ Vector3.new(0.25, height, 0.3), CFrame.new(width / 2 + 0.1, 0, 0) },
		{ Vector3.new(0.25, height, 0.3), CFrame.new(-width / 2 - 0.1, 0, 0) },
		{ Vector3.new(0.14, height, 0.2), CFrame.new() },
	} :: { { any } } do
		Build.block(parent, "Kusen", frame[1], cframe * frame[2], C.WoodDark, Props.DECO)
	end
end

function Props.door(parent: Instance, cframe: CFrame, width: number, height: number, color: Color3)
	Build.block(parent, "Pintu", Vector3.new(width, height, 0.2), cframe * CFrame.new(0, height / 2, 0), color, Props.PLANK)
	Build.block(parent, "Kusen", Vector3.new(width + 0.6, 0.3, 0.34), cframe * CFrame.new(0, height + 0.1, 0), C.WoodDark, Props.DECO)
	for side = -1, 1, 2 do
		Build.block(parent, "Kusen", Vector3.new(0.3, height, 0.34), cframe * CFrame.new(side * (width / 2 + 0.12), height / 2, 0), C.WoodDark, Props.DECO)
	end
	Build.ball(parent, "Kenop", 0.24, cframe * CFrame.new(width * 0.36, height * 0.46, -0.16), rgb(170, 140, 70), { Material = M.Metal, Collide = false })
end

-- Lampu yang dinyalakan client saat malam atau badai.
function Props.lamp(parent: Instance, cframe: CFrame, size: Vector3, range: number)
	local bulb = Build.block(parent, "Lampu", size, cframe, rgb(228, 216, 190), { Material = M.Glass, Collide = false, Shadow = false })
	local light = Instance.new("PointLight")
	light.Name = "Cahaya"
	light.Range = range
	light.Brightness = 1.5
	light.Color = C.Warm
	light.Shadows = false
	light.Enabled = false
	light.Parent = bulb
	CollectionService:AddTag(bulb, "SawitLampu")
end

function Props.streetLamp(parent: Instance, base: CFrame)
	Build.pole(parent, "TiangLampu", 12, 0.5, base, C.Steel, Props.METAL)
	Build.block(parent, "Lengan", Vector3.new(0.3, 0.3, 4), base * CFrame.new(0, 11.8, -1.8), C.Steel, { Material = M.Metal, Collide = false })
	Build.block(parent, "Kap", Vector3.new(1, 0.3, 1.8), base * CFrame.new(0, 11.9, -3.8), C.Steel, { Material = M.Metal, Collide = false })
	Props.lamp(parent, base * CFrame.new(0, 11.66, -3.8), Vector3.new(0.8, 0.16, 1.5), 34)
end

-- Tiang listrik; mengembalikan titik-titik kabelnya.
function Props.powerPole(parent: Instance, base: CFrame): { Vector3 }
	Build.pole(parent, "TiangListrik", 22, 0.8, base, rgb(116, 110, 102), Props.STONE)
	Build.block(parent, "Palang", Vector3.new(0.3, 0.3, 5), base * CFrame.new(0, 20.6, 0), C.WoodDark, Props.DECO)
	local points = {}
	for index = -1, 1 do
		local spot = base * CFrame.new(0, 21, index * 2.1)
		Build.pole(parent, "Isolator", 0.5, 0.3, spot * CFrame.new(0, -0.2, 0), C.White, { Material = M.CeramicTiles, Collide = false, Shadow = false })
		table.insert(points, (spot * CFrame.new(0, 0.3, 0)).Position)
	end
	return points
end

-- Kabel melendut di antara dua titik.
function Props.cable(parent: Instance, a: Vector3, b: Vector3, sag: number, pieces: number, thickness: number)
	local previous = a
	for index = 1, pieces do
		local t = index / pieces
		local point = a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * sag, 0)
		Build.beam(parent, "Kabel", previous, point, thickness, C.Dark, { Collide = false, Shadow = false })
		previous = point
	end
end

-- Pagar kayu dua palang dari a ke b.
function Props.fence(parent: Instance, a: Vector3, b: Vector3, gap: number)
	local length = (b - a).Magnitude
	local count = math.max(1, math.floor(length / gap + 0.5))
	for index = 0, count do
		local point = a:Lerp(b, index / count)
		local lean = (Hash.unit(point.X * 3, point.Z * 3) - 0.5) * 0.12
		Build.block(parent, "Patok", Vector3.new(0.5, 3.5, 0.5), CFrame.new(point + Vector3.new(0, 1.65, 0)) * CFrame.Angles(lean, lean * 9, -lean), C.Wood, Props.WOOD)
	end
	for level = 0, 1 do
		local lift = Vector3.new(0, 1.3 + level * 1.3, 0)
		Build.block(parent, "Palang", Vector3.new(0.18, 0.5, length), CFrame.lookAt((a + b) / 2 + lift, b + lift), if level == 0 then C.Wood else C.WoodLight, Props.PLANK)
	end
end

function Props.sack(parent: Instance, cframe: CFrame, color: Color3)
	Build.block(parent, "Karung", Vector3.new(2.2, 0.9, 1.3), cframe, color, Props.CLOTH)
	Build.block(parent, "UjungKarung", Vector3.new(0.3, 0.6, 1), cframe * CFrame.new(1.2, 0, 0), color:Lerp(C.Dark, 0.2), Props.CLOTH)
end

function Props.sackPile(parent: Instance, base: CFrame, columns: number, layers: number, color: Color3)
	for layer = 0, layers - 1 do
		for index = 0, columns - layer - 1 do
			Props.sack(parent, base * CFrame.new((index - (columns - layer - 1) / 2) * 2.4, 0.45 + layer * 0.88, (layer % 2) * 0.1) * CFrame.Angles(0, (index * 1.7 + layer) % 0.2 - 0.1, 0), color:Lerp(C.Dark, 0.12 * ((index + layer) % 2)))
		end
	end
end

-- Tumpukan tandan buah segar.
function Props.fruitPile(parent: Instance, center: CFrame, count: number, radius: number)
	for index = 1, count do
		local ring = math.sqrt(index / count)
		local angle = index * 2.39996
		local lift = (1 - ring) * radius * 0.55
		local origin = center * CFrame.new(math.cos(angle) * ring * radius, 0.7 + lift, math.sin(angle) * ring * radius) * CFrame.Angles(index, index * 2, 0)
		local part = TreeKit.place(parent, "TandanMatang", origin, Vector3.one * 1.15, {})
		if not part then
			Build.ball(parent, "Tandan", 2, origin, rgb(140, 48, 24), { Material = M.Pebble, Collide = false })
		end
	end
end

-- Tali bendera kecil merah putih dan warna desa.
function Props.bunting(parent: Instance, a: Vector3, b: Vector3, count: number, sag: number)
	local function at(t: number): Vector3
		return a:Lerp(b, t) - Vector3.new(0, math.sin(t * math.pi) * sag, 0)
	end
	for index = 1, count do
		local from, to = at((index - 1) / count), at(index / count)
		local middle = CFrame.lookAt((from + to) / 2, to)
		Build.beam(parent, "Tali", from, to, 0.08, C.Dark, { Collide = false, Shadow = false })
		Build.block(parent, "Bendera", Vector3.new(0.05, 0.9, 0.8), middle * CFrame.new(0, -0.5, 0), if index % 2 == 0 then C.FlagRed else C.White, { Material = M.Fabric, Collide = false, Shadow = false })
	end
end

-- Papan kayu bertulisan di atas dua tiang. Mengembalikan labelnya.
function Props.board(parent: Instance, base: CFrame, width: number, height: number, lift: number, text: string): TextLabel
	for side = -1, 1, 2 do
		Build.pole(parent, "TiangPapan", lift + height + 0.5, 0.5, base * CFrame.new(side * (width / 2 - 0.4), 0, 0.3), C.WoodDark, Props.WOOD)
	end
	local panel = Build.block(parent, "Papan", Vector3.new(width, height, 0.3), base * CFrame.new(0, lift + height / 2, 0), C.Wood, Props.PLANK)
	for edge = -1, 1, 2 do
		Build.block(parent, "Lis", Vector3.new(width + 0.3, 0.25, 0.42), base * CFrame.new(0, lift + height / 2 + edge * height / 2, 0), C.WoodDark, Props.DECO)
	end
	return Build.sign(panel, text, rgb(248, 236, 206))
end

return Props
