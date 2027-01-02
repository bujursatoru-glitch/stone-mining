--!strict
-- Bangunan desa: rumah panggung, toko tani, warung, balai, gudang, timbangan, bengkel,
-- pabrik di seberang sungai, jembatan, jaringan listrik, dan lapangan acara.
-- Semua bangunan menghadap -Z lokal.

local CollectionService = game:GetService("CollectionService")
local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Build = require(Sawit.Build)
local Hash = require(Sawit.Hash)
local Ground = require(Sawit.Ground)
local Strings = require(Sawit.Strings)
local Formula = require(Sawit.Formula)
local Format = require(Sawit.Format)
local Mutations = require(Sawit.Config.Mutations)
local TreeModel = require(Sawit.TreeModel)
local World = require(Sawit.Config.World)
local Props = require(script.Parent.Props)

local Village = {}
local M = Enum.Material
local C = Props.Color
local rgb = Color3.fromRGB

local function atomic(parent: Instance, name: string): Model
	local model = Build.model(parent, name)
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	return model
end

-- Empat dinding dengan bukaan pintu di tengah depan.
local function walls(parent: Instance, base: CFrame, width: number, depth: number, height: number, door: number, color: Color3, material: Enum.Material)
	local look = { Material = material }
	local side = (width - door) / 2
	for edge = -1, 1, 2 do
		Build.block(parent, "Dinding", Vector3.new(side, height, 0.4), base * CFrame.new(edge * (door / 2 + side / 2), height / 2, -depth / 2), color, look)
		Build.block(parent, "Dinding", Vector3.new(0.4, height, depth), base * CFrame.new(edge * width / 2, height / 2, 0), color, look)
	end
	Build.block(parent, "Ambang", Vector3.new(door, height - 7, 0.4), base * CFrame.new(0, 7 + (height - 7) / 2, -depth / 2), color, look)
	Build.block(parent, "Dinding", Vector3.new(width, height, 0.4), base * CFrame.new(0, height / 2, depth / 2), color, look)
	-- Lis bawah gelap karena cipratan tanah
	Build.block(parent, "Lis", Vector3.new(width + 0.5, 0.6, depth + 0.5), base * CFrame.new(0, 0.1, 0), C.WoodDark, { Material = M.Wood })
end

export type HouseStyle = { Wall: Color3, WallMaterial: Enum.Material, Roof: Color3, RoofMaterial: Enum.Material, Door: Color3 }

-- Rumah panggung khas Kalimantan: tiang ulin, teras depan, tangga, atap pelana tinggi.
function Village.house(map: Instance, base: CFrame, style: HouseStyle, seed: number)
	local house = atomic(map, "RumahWarga")
	local width, depth, lift, height = 18, 13, 2.6, 8
	local wood = Props.WOOD
	for x = -1, 1 do
		for z = -1, 1 do
			Build.pole(house, "Tiang", lift + 0.4, 0.9, base * CFrame.new(x * (width / 2 - 1), -0.3, z * (depth / 2 - 1)), C.WoodDark, wood)
		end
	end
	local floor = base * CFrame.new(0, lift, 0)
	Build.block(house, "Lantai", Vector3.new(width + 0.6, 0.5, depth + 0.6), floor * CFrame.new(0, -0.25, 0), C.WoodDark, Props.PLANK)
	walls(house, floor, width, depth, height, 3.6, style.Wall, style.WallMaterial)
	Props.door(house, floor * CFrame.new(0, 0, -depth / 2 - 0.1), 3.2, 6.6, style.Door)
	for side = -1, 1, 2 do
		Props.window(house, floor * CFrame.new(side * 5.4, 4.2, -depth / 2 - 0.2), 2.8, 2.8)
		Props.window(house, floor * CFrame.new(side * (width / 2 + 0.2), 4.2, 1) * CFrame.Angles(0, math.pi / 2, 0), 2.6, 2.6)
		-- Tiang sudut
		Build.block(house, "TiangSudut", Vector3.new(0.6, height, 0.6), floor * CFrame.new(side * width / 2, height / 2, -depth / 2), C.WoodDark, Props.DECO)
	end
	Props.gable(house, floor * CFrame.new(0, height, 0), width, depth, 5.2, 1.6, style.Roof, style.RoofMaterial, style.Wall, style.WallMaterial)
	-- Teras
	local porch = floor * CFrame.new(0, 0, -depth / 2 - 2.6)
	Build.block(house, "Teras", Vector3.new(width * 0.7, 0.4, 5), porch * CFrame.new(0, -0.3, 0), C.Wood, Props.PLANK)
	Build.block(house, "AtapTeras", Vector3.new(width * 0.76, 0.24, 6.2), porch * CFrame.new(0, 7.5, -0.3) * CFrame.Angles(math.rad(-13), 0, 0), style.Roof, { Material = style.RoofMaterial })
	for side = -1, 1, 2 do
		local edge = side * width * 0.33
		Build.block(house, "TiangTeras", Vector3.new(0.45, 7, 0.45), porch * CFrame.new(edge, 3.3, -2.2), C.WoodDark, wood)
		Build.pole(house, "Tiang", lift, 0.7, porch * CFrame.new(edge, -lift - 0.3, -2), C.WoodDark, wood)
		Build.block(house, "Pagar", Vector3.new(0.2, 0.25, 4.4), porch * CFrame.new(edge, 2.1, 0), C.WoodLight, Props.DECO)
		Build.block(house, "Pagar", Vector3.new(width * 0.33 - 2, 0.25, 0.2), porch * CFrame.new(side * (width * 0.165 + 1), 2.1, -2.3), C.WoodLight, Props.DECO)
		for bar = 0, 3 do
			Build.block(house, "Jeruji", Vector3.new(0.14, 2, 0.14), porch * CFrame.new(side * (2.2 + bar * 1.15), 1, -2.3), C.WoodLight, Props.DECO)
		end
		-- Pot bunga
		Build.pole(house, "Pot", 0.9, 1, porch * CFrame.new(side * 3.1, -0.1, -1.7), rgb(146, 82, 54), { Material = M.ClayRoofTiles, Collide = false })
		Build.ball(house, "Bunga", 1.5, porch * CFrame.new(side * 3.1, 1.3, -1.7), if seed % 2 == 0 then rgb(96, 118, 50) else rgb(72, 104, 48), { Material = M.LeafyGrass, Collide = false })
	end
	for step = 0, 3 do
		Build.block(house, "Tangga", Vector3.new(3.4, 0.3, 0.9), porch * CFrame.new(0, -0.55 - step * 0.62, -2.9 - step * 0.8), C.Wood, Props.PLANK)
	end
	Props.lamp(house, porch * CFrame.new(0, 6.5, 0.6), Vector3.new(0.6, 0.5, 0.6), 20)
	-- Jemuran di samping rumah
	local line = base * CFrame.new(width / 2 + 4, 0, 2)
	for side = -1, 1, 2 do
		Build.pole(house, "TiangJemur", 5, 0.25, line * CFrame.new(0, 0, side * 3.4), C.Bamboo, { Material = M.Wood, Collide = false })
	end
	Build.beam(house, "Tali", (line * CFrame.new(0, 4.8, -3.4)).Position, (line * CFrame.new(0, 4.8, 3.4)).Position, 0.07, C.Dark, { Collide = false, Shadow = false })
	for index = 0, 3 do
		local tone = ({ rgb(150, 54, 48), rgb(208, 204, 190), rgb(64, 88, 124), rgb(176, 140, 70) })[(index + seed) % 4 + 1]
		Build.block(house, "Baju", Vector3.new(0.08, 1.9, 1.3), line * CFrame.new(0, 3.8, -2.5 + index * 1.65), tone, Props.CLOTH)
	end
end

local function shelf(parent: Instance, cframe: CFrame, colors: { Color3 })
	for level = 0, 2 do
		Build.block(parent, "Rak", Vector3.new(7, 0.2, 1.4), cframe * CFrame.new(0, 1.4 + level * 1.9, 0), C.Wood, Props.DECO)
		for index = 0, 4 do
			Build.block(parent, "Barang", Vector3.new(0.9, 1.1, 0.9), cframe * CFrame.new(-2.7 + index * 1.35, 2.05 + level * 1.9, 0), colors[(index + level) % #colors + 1], { Material = M.Cardboard, Collide = false })
		end
	end
	for side = -1, 1, 2 do
		Build.block(parent, "TiangRak", Vector3.new(0.25, 6.2, 1.4), cframe * CFrame.new(side * 3.5, 3.1, 0), C.WoodDark, Props.DECO)
	end
end

function Village.shop(map: Instance)
	local base = CFrame.new(World.ShopPosition.X, 0, -38) * CFrame.Angles(0, math.pi, 0)
	local shop = atomic(map, "TokoTani")
	local width, depth, height = 24, 15, 10
	Build.block(shop, "Lantai", Vector3.new(width + 3, 0.5, depth + 7), base * CFrame.new(0, 0.1, -2.4), C.Concrete, Props.STONE)
	for side = -1, 1, 2 do
		Build.block(shop, "Dinding", Vector3.new(0.5, height, depth), base * CFrame.new(side * width / 2, height / 2, 0), rgb(92, 122, 84), { Material = M.Plaster })
		Build.block(shop, "TiangDepan", Vector3.new(0.9, height, 0.9), base * CFrame.new(side * (width / 2 - 0.2), height / 2, -depth / 2), C.Plaster, { Material = M.Plaster })
		Build.pole(shop, "TiangTeras", 8, 0.5, base * CFrame.new(side * (width / 2 - 1), 0.3, -depth / 2 - 4.6), C.WoodDark, Props.WOOD)
	end
	Build.block(shop, "Dinding", Vector3.new(width, height, 0.5), base * CFrame.new(0, height / 2, depth / 2), rgb(92, 122, 84), { Material = M.Plaster })
	Build.block(shop, "Ambang", Vector3.new(width, 2.4, 0.5), base * CFrame.new(0, height - 1.2, -depth / 2), C.Plaster, { Material = M.Plaster })
	Props.gable(shop, base * CFrame.new(0, height, 0), width, depth, 5, 1.6, C.RoofRed, M.CorrodedMetal, rgb(92, 122, 84), M.Plaster)
	Build.block(shop, "Kanopi", Vector3.new(width + 1, 0.2, 6), base * CFrame.new(0, 8.2, -depth / 2 - 2.7) * CFrame.Angles(math.rad(-10), 0, 0), C.Zinc, { Material = M.CorrodedMetal })
	local plank = Build.block(shop, "PapanNama", Vector3.new(15, 2.5, 0.4), base * CFrame.new(0, 11.2, -depth / 2 - 1.1), C.Green, Props.PLANK)
	Build.sign(plank, Strings.get("id", "signShop"), rgb(250, 240, 210))
	-- Meja kasir dan rak
	Build.block(shop, "Meja", Vector3.new(11, 3, 1.8), base * CFrame.new(-3, 1.8, -4.6), C.Wood, Props.PLANK)
	Build.block(shop, "MejaAtas", Vector3.new(11.5, 0.25, 2.3), base * CFrame.new(-3, 3.4, -4.6), C.WoodLight, Props.PLANK)
	shelf(shop, base * CFrame.new(-6, 0.3, depth / 2 - 1.2), { rgb(168, 60, 44), rgb(206, 168, 70), rgb(70, 108, 140) })
	shelf(shop, base * CFrame.new(3, 0.3, depth / 2 - 1.2), { rgb(86, 124, 66), rgb(210, 196, 160), rgb(150, 84, 48) })
	Props.sackPile(shop, base * CFrame.new(8.5, 0.3, -3.4), 3, 3, rgb(186, 170, 134))
	Props.sackPile(shop, base * CFrame.new(-9, 0.3, -depth / 2 - 2.4), 2, 2, rgb(96, 128, 84))
	-- Bibit dalam polybag di teras
	for index = 0, 7 do
		local spot = base * CFrame.new(3 + (index % 4) * 1.9, 0.3, -depth / 2 - 1.6 - math.floor(index / 4) * 1.8)
		Build.pole(shop, "Polybag", 1, 1, spot, rgb(36, 36, 38), { Material = M.Plastic, Collide = false })
		local seedling = TreeModel.build({ Stage = "Bibit", Seed = "Dura", Detail = "Sedang", Variation = index })
		seedling:PivotTo(spot * CFrame.new(0, 0.9, 0))
		seedling.Parent = shop
	end
	for side = -1, 1, 2 do
		Props.lamp(shop, base * CFrame.new(side * 6, 7.6, -depth / 2 - 2), Vector3.new(0.7, 0.4, 0.7), 22)
	end
end

-- Warung kopi terbuka dengan bangku panjang.
function Village.stall(map: Instance)
	local base = CFrame.new(33, 0, -36) * CFrame.Angles(0, math.pi, 0)
	local stall = atomic(map, "Warung")
	Build.block(stall, "Lantai", Vector3.new(18, 0.4, 16), base * CFrame.new(0, 0.05, -1), C.Concrete, Props.STONE)
	walls(stall, base * CFrame.new(0, 0.2, 3), 15, 7, 8.4, 3, rgb(150, 118, 76), M.WoodPlanks)
	Props.door(stall, base * CFrame.new(0, 0.2, -0.6), 2.7, 6.4, rgb(70, 100, 120))
	Props.window(stall, base * CFrame.new(-5, 4.2, -0.8), 3, 2.4)
	Props.window(stall, base * CFrame.new(5, 4.2, -0.8), 3, 2.4)
	Props.gable(stall, base * CFrame.new(0, 8.5, 3), 15, 7, 3.4, 1.2, C.Rust, M.CorrodedMetal, rgb(150, 118, 76), M.WoodPlanks)
	Build.block(stall, "Kanopi", Vector3.new(17, 0.2, 8.4), base * CFrame.new(0, 7.9, -4.8) * CFrame.Angles(math.rad(-7), 0, 0), C.Zinc, { Material = M.CorrodedMetal })
	for side = -1, 1, 2 do
		Build.pole(stall, "Tiang", 7.2, 0.4, base * CFrame.new(side * 7.8, 0.2, -8.4), C.Bamboo, Props.WOOD)
		local table_ = base * CFrame.new(side * 4.4, 0.2, -5)
		Build.block(stall, "Meja", Vector3.new(5, 0.25, 2.2), table_ * CFrame.new(0, 2.6, 0), C.WoodLight, Props.PLANK)
		for leg = -1, 1, 2 do
			Build.block(stall, "KakiMeja", Vector3.new(0.25, 2.5, 1.8), table_ * CFrame.new(leg * 2.1, 1.25, 0), C.WoodDark, Props.DECO)
			Build.block(stall, "Bangku", Vector3.new(5, 0.25, 1), table_ * CFrame.new(0, 1.5, leg * 2), C.Wood, Props.PLANK)
			Build.block(stall, "KakiBangku", Vector3.new(4.4, 1.4, 0.2), table_ * CFrame.new(0, 0.7, leg * 2), C.WoodDark, Props.DECO)
		end
		for cup = 0, 1 do
			Build.pole(stall, "Gelas", 0.5, 0.34, table_ * CFrame.new(cup * 1.4 - 0.7, 2.72, 0.2), rgb(90, 54, 30), { Material = M.Glass, Collide = false, Shadow = false })
		end
	end
	local plank = Build.block(stall, "PapanNama", Vector3.new(9, 1.9, 0.3), base * CFrame.new(0, 9.6, -2.2), rgb(150, 44, 34), Props.PLANK)
	Build.sign(plank, "WARUNG BU SITI", rgb(252, 238, 196))
	Props.lamp(stall, base * CFrame.new(0, 7, -5), Vector3.new(0.6, 0.5, 0.6), 24)
end

function Village.hall(map: Instance)
	local base = CFrame.new(2, 0, -42) * CFrame.Angles(0, math.pi, 0)
	local hall = atomic(map, "BalaiDesa")
	local width, depth, height = 26, 16, 10.5
	Build.block(hall, "Pondasi", Vector3.new(width + 4, 1, depth + 9), base * CFrame.new(0, 0.3, -2.4), C.Concrete, Props.STONE)
	Build.block(hall, "Undakan", Vector3.new(10, 0.5, 1.6), base * CFrame.new(0, 0.1, -depth / 2 - 7.4), C.Concrete, Props.STONE)
	local floor = base * CFrame.new(0, 0.8, 0)
	walls(hall, floor, width, depth, height, 5, C.Plaster, M.Plaster)
	Props.door(hall, floor * CFrame.new(0, 0, -depth / 2 - 0.1), 4.6, 6.8, rgb(84, 56, 36))
	for side = -1, 1, 2 do
		for index = 0, 1 do
			Props.window(hall, floor * CFrame.new(side * (5.4 + index * 4.6), 4.8, -depth / 2 - 0.2), 2.8, 3.4)
		end
		for index = 0, 1 do
			Build.pole(hall, "Pilar", 9.2, 1.1, floor * CFrame.new(side * (5 + index * 7.4), 0, -depth / 2 - 4.8), C.White, { Material = M.Plaster })
		end
	end
	Props.gable(hall, floor * CFrame.new(0, height, 0), width, depth, 6, 1.8, C.RoofTile, M.ClayRoofTiles, C.Plaster, M.Plaster)
	Build.block(hall, "AtapPendopo", Vector3.new(width + 1, 0.3, 7.4), floor * CFrame.new(0, 10, -depth / 2 - 3.1) * CFrame.Angles(math.rad(-13), 0, 0), C.RoofTile, { Material = M.ClayRoofTiles })
	local plank = Build.block(hall, "PapanNama", Vector3.new(15, 2, 0.3), floor * CFrame.new(0, 8.2, -depth / 2 - 5.6), C.WoodDark, Props.PLANK)
	Build.sign(plank, "BALAI DESA SUKA SAWIT", rgb(250, 232, 190))
	Props.lamp(hall, floor * CFrame.new(0, 7.6, -depth / 2 - 3), Vector3.new(1, 0.4, 1), 26)
	-- Tiang bendera
	local pole = CFrame.new(15, 0, -17)
	Build.block(hall, "AlasBendera", Vector3.new(3, 0.8, 3), pole * CFrame.new(0, 0.3, 0), C.Concrete, Props.STONE)
	Build.pole(hall, "TiangBendera", 22, 0.34, pole * CFrame.new(0, 0.6, 0), C.White, Props.METAL)
	local flag = Build.model(hall, "MerahPutih")
	for stripe = 0, 1 do
		for piece = 0, 3 do
			local cloth = Build.block(flag, "Kain", Vector3.new(1.35, 1.6, 0.08), pole * CFrame.new(0.9 + piece * 1.3, 21.4 - stripe * 1.6, 0), if stripe == 0 then C.FlagRed else C.White, Props.CLOTH)
			cloth:SetAttribute("Ruas", piece)
		end
	end
	CollectionService:AddTag(flag, "SawitBendera")
end

function Village.warehouse(map: Instance)
	local base = CFrame.new(-30, 0, 40)
	local barn = atomic(map, "Gudang")
	local width, depth, height = 24, 18, 11
	Build.block(barn, "Lantai", Vector3.new(width + 2, 0.5, depth + 6), base * CFrame.new(0, 0.1, -2), C.Concrete, Props.STONE)
	for side = -1, 1, 2 do
		Build.block(barn, "Dinding", Vector3.new(0.5, height, depth), base * CFrame.new(side * width / 2, height / 2, 0), rgb(148, 92, 70), { Material = M.Brick })
		Build.block(barn, "Dinding", Vector3.new(6.5, height, 0.5), base * CFrame.new(side * (width / 2 - 3.25), height / 2, -depth / 2), rgb(148, 92, 70), { Material = M.Brick })
		Build.block(barn, "PintuGeser", Vector3.new(4.6, 8.6, 0.3), base * CFrame.new(side * 6.6, 4.5, -depth / 2 - 0.45), C.Rust, { Material = M.CorrodedMetal })
	end
	Build.block(barn, "Ambang", Vector3.new(11, 2.2, 0.5), base * CFrame.new(0, height - 1.1, -depth / 2), rgb(148, 92, 70), { Material = M.Brick })
	Build.block(barn, "Dinding", Vector3.new(width, height, 0.5), base * CFrame.new(0, height / 2, depth / 2), rgb(148, 92, 70), { Material = M.Brick })
	Props.gable(barn, base * CFrame.new(0, height, 0), width, depth, 4.6, 1.4, C.Zinc, M.CorrodedMetal, rgb(148, 92, 70), M.Brick)
	Props.sackPile(barn, base * CFrame.new(-5, 0.35, 4), 4, 4, rgb(190, 176, 142))
	Props.sackPile(barn, base * CFrame.new(5.5, 0.35, 5), 3, 3, rgb(150, 132, 96))
	local plank = Build.block(barn, "PapanNama", Vector3.new(9, 1.7, 0.3), base * CFrame.new(0, height - 1, -depth / 2 - 0.5), C.WoodDark, Props.PLANK)
	Build.sign(plank, "GUDANG DESA", rgb(250, 236, 200))
	for index = 0, 2 do
		Build.pole(barn, "Drum", 2.8, 2, base * CFrame.new(9 + (index % 2) * 2.1, 0.3, -11 - math.floor(index / 2) * 2.1), ({ rgb(44, 78, 116), rgb(140, 58, 40), rgb(60, 96, 62) })[index + 1], { Material = M.CorrodedMetal })
	end
	Props.lamp(barn, base * CFrame.new(0, 8.4, -depth / 2 - 1), Vector3.new(0.7, 0.5, 0.7), 24)
end

-- Tempat pengumpulan hasil: pelataran beton, timbangan lantai, kanopi, tumpukan TBS.
function Village.scale(map: Instance)
	local center = World.SellPosition
	local base = CFrame.new(center)
	local yard = atomic(map, "Timbangan")
	Build.block(yard, "Pelataran", Vector3.new(30, 0.4, 24), base * CFrame.new(0, 0.05, 4), C.Concrete, Props.STONE)
	Build.block(yard, "PelatTimbang", Vector3.new(11, 0.35, 9), base * CFrame.new(0, 0.34, 0), C.Steel, { Material = M.DiamondPlate })
	for side = -1, 1, 2 do
		Build.block(yard, "TepiTimbang", Vector3.new(0.4, 0.45, 9), base * CFrame.new(side * 5.7, 0.36, 0), rgb(206, 164, 40), Props.METAL)
		for z = 0, 1 do
			Build.block(yard, "TiangKanopi", Vector3.new(0.6, 12, 0.6), base * CFrame.new(side * 10, 6, -5 + z * 17), C.Steel, Props.METAL)
		end
	end
	Props.gable(yard, base * CFrame.new(0, 12, 3.5), 21, 18, 3.4, 1.2, C.Zinc, M.CorrodedMetal)
	-- Tiang penunjuk timbangan
	Build.block(yard, "TiangLayar", Vector3.new(0.6, 5.4, 0.6), base * CFrame.new(7.6, 2.8, 2), C.Steel, Props.METAL)
	local screen = Build.block(yard, "Layar", Vector3.new(3.2, 1.9, 0.5), base * CFrame.new(7.6, 6, 2), C.Dark, Props.METAL)
	Build.sign(screen, "0 KG", rgb(120, 255, 130), nil, Enum.Font.RobotoMono)
	screen:SetAttribute("Layar", true)
	Props.fruitPile(yard, base * CFrame.new(-8, 0.2, 9), 26, 4.4)
	Props.fruitPile(yard, base * CFrame.new(6, 0.2, 11.5), 16, 3.2)
	local plank = Build.block(yard, "PapanNama", Vector3.new(15, 2.3, 0.35), base * CFrame.new(0, 12.4, -7), C.Green, Props.PLANK)
	Build.sign(plank, Strings.get("id", "signSell"), rgb(250, 240, 210))
	-- Papan harga pasar: isinya diperbarui client
	local price = Props.board(yard, base * CFrame.new(-11.6, 0, -6.4) * CFrame.Angles(0, math.rad(18), 0), 6, 4, 2.2, "HARGA TBS")
	CollectionService:AddTag(price, "SawitPapanHarga")
	Props.lamp(yard, base * CFrame.new(0, 11, 0), Vector3.new(1.2, 0.4, 1.2), 30)
end

function Village.garage(map: Instance)
	local base = CFrame.new(World.GaragePosition.X, 0, 38)
	local shop = atomic(map, "Bengkel")
	local width, depth, height = 24, 15, 10
	Build.block(shop, "Lantai", Vector3.new(width + 2, 0.4, depth + 14), base * CFrame.new(0, 0.05, -6), C.Concrete, Props.STONE)
	for index = -1, 1 do
		Build.block(shop, "Dinding", Vector3.new(0.5, height, depth), base * CFrame.new(index * width / 2, height / 2, 0), rgb(128, 134, 138), { Material = M.Concrete })
	end
	Build.block(shop, "Dinding", Vector3.new(width, height, 0.5), base * CFrame.new(0, height / 2, depth / 2), rgb(128, 134, 138), { Material = M.Concrete })
	Build.block(shop, "Ambang", Vector3.new(width, 1.8, 0.6), base * CFrame.new(0, height - 0.9, -depth / 2), rgb(44, 74, 108), Props.METAL)
	Props.gable(shop, base * CFrame.new(0, height, 0), width, depth, 3.2, 1, C.Zinc, M.CorrodedMetal, rgb(128, 134, 138), M.Concrete)
	local plank = Build.block(shop, "PapanNama", Vector3.new(16, 2.2, 0.3), base * CFrame.new(0, height + 0.6, -depth / 2 - 1.2), rgb(36, 62, 92), Props.PLANK)
	Build.sign(plank, "BENGKEL & KENDARAAN", rgb(250, 240, 210))
	for index = 0, 5 do
		Build.wheel(shop, "BanBekas", 0.9, 2.8, base * CFrame.new(-10 + math.floor(index / 3) * 3, 0.7 + (index % 3) * 0.92, 5) * CFrame.Angles(0, 0, math.pi / 2), rgb(32, 31, 30), { Material = M.Rubber })
	end
	Build.block(shop, "MejaKerja", Vector3.new(8, 2.8, 2), base * CFrame.new(6.5, 1.5, 5.6), C.Wood, Props.PLANK)
	for index = 0, 3 do
		Build.block(shop, "Perkakas", Vector3.new(0.3, 1.4, 0.12), base * CFrame.new(4 + index * 1.5, 5.4, 7.1) * CFrame.Angles(0, 0, 0.3 * (index - 1.5)), C.Steel, { Material = M.Metal, Collide = false })
	end
	Build.block(shop, "KotakAlat", Vector3.new(2.2, 1.4, 1.2), base * CFrame.new(-3.5, 0.9, 2), rgb(160, 34, 28), Props.METAL)
	Props.lamp(shop, base * CFrame.new(-6, 9, 0), Vector3.new(2.6, 0.24, 0.5), 22)
	Props.lamp(shop, base * CFrame.new(6, 9, 0), Vector3.new(2.6, 0.24, 0.5), 22)
end

-- Pabrik di seberang sungai: tujuan muatan besar, harga lebih tinggi.
function Village.mill(map: Instance)
	local center = World.MillPosition
	local base = CFrame.new(center)
	local mill = atomic(map, "Pabrik")
	Build.block(mill, "Halaman", Vector3.new(46, 0.4, 30), base * CFrame.new(0, 0.05, -2), C.Concrete, Props.STONE)
	Build.block(mill, "JembatanTimbang", Vector3.new(13, 0.3, 20), base * CFrame.new(0, 0.3, 0), C.Steel, { Material = M.DiamondPlate })
	local shed = base * CFrame.new(-2, 0, -32)
	for side = -1, 1, 2 do
		Build.block(mill, "Dinding", Vector3.new(0.6, 20, 26), shed * CFrame.new(side * 20, 10, 0), rgb(150, 158, 160), { Material = M.CorrodedMetal })
		Build.block(mill, "Depan", Vector3.new(13, 20, 0.6), shed * CFrame.new(side * 13.5, 10, 13), rgb(150, 158, 160), { Material = M.CorrodedMetal })
	end
	Build.block(mill, "Ambang", Vector3.new(14, 7, 0.6), shed * CFrame.new(0, 16.5, 13), rgb(150, 158, 160), { Material = M.CorrodedMetal })
	Build.block(mill, "Belakang", Vector3.new(40, 20, 0.6), shed * CFrame.new(0, 10, -13), rgb(150, 158, 160), { Material = M.CorrodedMetal })
	Props.gable(mill, shed * CFrame.new(0, 20, 0), 40, 26, 6, 1.4, rgb(96, 110, 116), M.CorrodedMetal, rgb(150, 158, 160), M.CorrodedMetal)
	local plank = Build.block(mill, "PapanNama", Vector3.new(24, 3.2, 0.5), shed * CFrame.new(0, 17, 13.7) * CFrame.Angles(0, math.pi, 0), C.Green, Props.METAL)
	Build.sign(plank, Strings.get("id", "signMill"), rgb(250, 244, 220))
	for index = 0, 1 do
		local tank = base * CFrame.new(24 + index * 1, 0, -20 - index * 15)
		Build.pole(mill, "Tangki", 15, 11, tank, rgb(176, 178, 174), { Material = M.Metal })
		Build.pole(mill, "TutupTangki", 0.8, 11.6, tank * CFrame.new(0, 15, 0), C.Steel, { Material = M.Metal })
		for ring = 1, 2 do
			Build.pole(mill, "Sabuk", 0.4, 11.4, tank * CFrame.new(0, ring * 5, 0), C.Steel, { Material = M.Metal, Collide = false })
		end
	end
	local chimney = Build.pole(mill, "Cerobong", 38, 3.2, shed * CFrame.new(-14, 0, -20), rgb(140, 92, 74), { Material = M.Brick })
	local vent = Instance.new("Attachment")
	vent.Name = "AsapPabrik"
	vent.Position = Vector3.new(19, 0, 0) -- silinder rebah: sumbu X lokal mengarah ke atas
	vent.Parent = chimney
	CollectionService:AddTag(vent, "SawitAsap")
	Props.fruitPile(mill, shed * CFrame.new(0, 0, 8), 34, 6)
	Props.lamp(mill, shed * CFrame.new(0, 12.6, 13.6), Vector3.new(3, 0.4, 0.6), 36)
	Props.streetLamp(mill, base * CFrame.new(-16, 0, 10) * CFrame.Angles(0, math.rad(200), 0))
end

function Village.waterTower(map: Instance)
	local base = CFrame.new(24, 0, -53)
	local tower = atomic(map, "MenaraAir")
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			Build.beam(tower, "Kaki", (base * CFrame.new(x * 3.4, 0, z * 3.4)).Position, (base * CFrame.new(x * 2.2, 17, z * 2.2)).Position, 0.45, C.Steel, Props.METAL)
		end
		for level = 0, 1 do
			local reach = 3 - level * 0.7
			Build.beam(tower, "Silang", (base * CFrame.new(x * reach, 1.5 + level * 8, -reach)).Position, (base * CFrame.new(x * (reach - 0.5), 8.5 + level * 7.5, reach - 0.5)).Position, 0.2, C.Steel, { Material = M.Metal, Collide = false })
			Build.beam(tower, "Silang", (base * CFrame.new(-reach, 1.5 + level * 8, x * reach)).Position, (base * CFrame.new(reach - 0.5, 8.5 + level * 7.5, x * (reach - 0.5))).Position, 0.2, C.Steel, { Material = M.Metal, Collide = false })
		end
	end
	Build.block(tower, "Panggung", Vector3.new(7, 0.3, 7), base * CFrame.new(0, 17, 0), C.Steel, { Material = M.DiamondPlate })
	Build.pole(tower, "Toren", 6, 6, base * CFrame.new(0, 17.2, 0), rgb(214, 122, 40), { Material = M.Plastic })
	Build.pole(tower, "TutupToren", 0.7, 4, base * CFrame.new(0, 23.2, 0), rgb(190, 104, 34), { Material = M.Plastic })
	Build.pole(tower, "Pipa", 17, 0.35, base * CFrame.new(2.6, 0, 0), rgb(188, 190, 192), { Material = M.Plastic, Collide = false })
end

function Village.bridge(map: Instance)
	local bridge = atomic(map, "Jembatan")
	local from, to = World.BridgeFrom, World.BridgeTo
	local length, middle = to - from, (from + to) / 2
	Build.block(bridge, "Lantai", Vector3.new(length, 1, 16), CFrame.new(middle, -0.34, 0), C.Concrete, Props.STONE)
	Build.block(bridge, "Aspal", Vector3.new(length, 0.1, 13), CFrame.new(middle, 0.2, 0), rgb(62, 62, 64), { Material = M.Asphalt })
	for side = -1, 1, 2 do
		for index = 0, 6 do
			Build.block(bridge, "TiangPagar", Vector3.new(0.5, 3.4, 0.5), CFrame.new(from + 1 + index * (length - 2) / 6, 1.8, side * 7.5), C.Steel, Props.METAL)
		end
		for level = 0, 1 do
			Build.block(bridge, "Sandaran", Vector3.new(length, 0.3, 0.3), CFrame.new(middle, 1.9 + level * 1.4, side * 7.5), rgb(196, 156, 52), Props.METAL)
		end
		Build.block(bridge, "Balok", Vector3.new(length, 1.4, 1), CFrame.new(middle, -1.5, side * 5.5), C.Steel, Props.METAL)
	end
	for index = 0, 1 do
		Build.block(bridge, "Pilar", Vector3.new(2, 11, 12), CFrame.new(middle - 9 + index * 18, -7, 0), C.Concrete, Props.STONE)
	end
end

function Village.roads(map: Instance)
	local roads = Build.folder(map, "Jalan")
	local main = World.Roads[1]
	local look = { Material = M.Asphalt, Shadow = false }
	-- Aspal dipotong per ruas supaya streaming bisa melepasnya, dan dilewatkan di jembatan
	local x = main.From.X
	while x < main.To.X do
		local stop = math.min(x + 45, main.To.X)
		if x < World.BridgeFrom and stop > World.BridgeFrom then
			stop = World.BridgeFrom
		end
		if x >= World.BridgeFrom and x < World.BridgeTo then
			x = World.BridgeTo
			continue
		end
		local length = stop - x
		Build.block(roads, "Aspal", Vector3.new(length, 0.5, main.Width), CFrame.new(x + length / 2, -0.06, 0), rgb(66, 65, 66), look)
		for side = -1, 1, 2 do
			Build.block(roads, "Bahu", Vector3.new(length, 0.44, 1.6), CFrame.new(x + length / 2, -0.06, side * (main.Width / 2 + 0.7)), rgb(128, 112, 92), { Material = M.Pebble, Shadow = false })
		end
		for dash = 2, length - 4, 9 do
			Build.block(roads, "Marka", Vector3.new(4, 0.04, 0.3), CFrame.new(x + dash + 2, 0.2, 0), rgb(206, 204, 194), { Collide = false, Shadow = false })
		end
		x = stop
	end
	-- Genangan: tembus pandang saat kering, muncul waktu basah (diatur client)
	for index = 1, 26 do
		local road = World.Roads[index % #World.Roads + 1]
		local t = 0.06 + Hash.unit(index, 61) * 0.88
		local point = road.From:Lerp(road.To, t)
		local across = (road.To - road.From).Unit:Cross(Vector3.yAxis) * (Hash.unit(index, 62) - 0.5) * road.Width * 0.6
		local spot = point + across
		if spot.X > World.BridgeFrom - 6 and spot.X < World.BridgeTo + 6 then
			continue
		end
		local lift = if road.Kind == "Aspal" then 0.2 else 0.06
		local size = 3 + Hash.unit(index, 63) * 5
		local puddle = Build.pole(roads, "Genangan", 0.05, size, CFrame.new(spot.X, Ground.height(spot.X, spot.Z) + lift, spot.Z), rgb(92, 88, 78), { Material = M.Glass, Collide = false, Shadow = false, Transparency = 1, Reflectance = 0.25 })
		CollectionService:AddTag(puddle, "SawitGenangan")
	end
	-- Listrik dan lampu jalan
	local wires = Build.folder(map, "Listrik")
	local last: { Vector3 }? = nil
	for index = 0, 12 do
		local px = -222 + index * 42
		if px > World.BridgeFrom - 4 and px < World.BridgeTo + 4 then
			px = World.BridgeTo + 8
		end
		local points = Props.powerPole(wires, CFrame.new(px, 0, -11.5))
		if last then
			for wire, point in points do
				Props.cable(wires, last[wire], point, 1.8, 4, 0.09)
			end
		end
		last = points
	end
	for index = 0, 8 do
		local px = -200 + index * 46
		if math.abs(px - (World.BridgeFrom + World.BridgeTo) / 2) > 26 and math.abs(px - 30) > 8 then
			Props.streetLamp(wires, CFrame.new(px, 0, 11))
		end
	end
end

-- Lapangan acara: panggung, kursi, bendera, dan gapura masuk desa.
function Village.square(map: Instance)
	local square = atomic(map, "Lapangan")
	local stage = CFrame.new(0, 0, 50)
	Build.block(square, "Panggung", Vector3.new(18, 1.6, 9), stage * CFrame.new(0, 0.8, 0), C.Wood, Props.PLANK)
	for step = 0, 1 do
		Build.block(square, "Undakan", Vector3.new(4, 0.55, 1), stage * CFrame.new(-6, 0.28 + step * 0.5, -5.6 + step * 0.9), C.WoodDark, Props.PLANK)
	end
	local back = Build.block(square, "Layar", Vector3.new(16, 7, 0.3), stage * CFrame.new(0, 5.2, 3.8), rgb(126, 30, 30), Props.CLOTH)
	Build.sign(back, "DESA SUKA SAWIT\nRukun · Rajin · Panen", rgb(252, 234, 190))
	for side = -1, 1, 2 do
		Build.pole(square, "TiangPanggung", 10, 0.5, stage * CFrame.new(side * 8.6, 0, 3.8), C.Bamboo, Props.WOOD)
		Build.pole(square, "TiangPanggung", 9, 0.5, stage * CFrame.new(side * 8.6, 0, -4), C.Bamboo, Props.WOOD)
		Build.pole(square, "TiangUmbul", 9, 0.4, CFrame.new(side * 15, 0, 18), C.Bamboo, { Material = M.Wood, Collide = false })
		Props.bunting(square, Vector3.new(side * 15, 8.8, 18), Vector3.new(side * 8.6, 9, 46), 9, 1.6)
	end
	Build.block(square, "AtapPanggung", Vector3.new(19, 0.25, 10), stage * CFrame.new(0, 9.6, 0) * CFrame.Angles(math.rad(-5), 0, 0), C.Zinc, { Material = M.CorrodedMetal })
	for row = 0, 1 do
		for seat = -2, 2 do
			if seat ~= 0 then
				Build.block(square, "Bangku", Vector3.new(2.6, 0.3, 1.1), CFrame.new(seat * 3.4, 1.5, 36 - row * 4), C.WoodLight, Props.PLANK)
				Build.block(square, "KakiBangku", Vector3.new(2.2, 1.4, 0.3), CFrame.new(seat * 3.4, 0.7, 36 - row * 4), C.WoodDark, Props.DECO)
			end
		end
	end
	Props.lamp(square, stage * CFrame.new(0, 9, 0), Vector3.new(1.4, 0.3, 1.4), 28)

	-- Papan nama permainan di tepi jalan, seperti di gerbang desa
	Props.board(square, CFrame.new(-13, 0, -14.5) * CFrame.Angles(0, math.rad(194), 0), 11, 4.6, 2.4, "AKU SANG\nPENANAM SAWIT")

	local gate = atomic(map, "Gapura")
	for side = -1, 1, 2 do
		Build.block(gate, "Pilar", Vector3.new(2.6, 15, 2.6), CFrame.new(-206, 7.5, side * 11), C.Plaster, { Material = M.Brick })
		Build.block(gate, "Topi", Vector3.new(3.4, 0.8, 3.4), CFrame.new(-206, 15.3, side * 11), C.RoofTile, { Material = M.ClayRoofTiles })
	end
	local beam = Build.block(gate, "Balok", Vector3.new(1.2, 3.6, 21), CFrame.new(-206, 13, 0), C.WoodDark, Props.PLANK)
	Build.sign(beam, "SELAMAT DATANG DI DESA SUKA SAWIT", rgb(252, 234, 190), Enum.NormalId.Left)
	Build.sign(beam, "SAMPAI JUMPA LAGI", rgb(252, 234, 190), Enum.NormalId.Right)
	local roof = CFrame.new(-206, 14.9, 0) * CFrame.Angles(0, math.pi / 2, 0)
	Props.gable(gate, roof, 22, 4, 2, 0.8, C.RoofTile, M.ClayRoofTiles)
end

-- Pohon Induk: sawit tertua desa, asal cerita semua mutasi. Di sampingnya papan peluang
-- yang angkanya diambil dari rumus yang sama dengan undian server.
function Village.motherTree(map: Instance)
	local spot = CFrame.new(-4, 0, 62)
	local corner = atomic(map, "PohonInduk")
	local tree = TreeModel.build({ Stage = "Produktif", Seed = "Tenera", Mutation = "Golden", Ripe = true, Prime = true, Detail = "Penuh", Variation = 77, Bunches = 5, Shadow = true })
	tree:ScaleTo(1.35)
	local place = CFrame.new(-44, 0, -30)
	tree:PivotTo(place)
	tree.Parent = corner
	assert(spot)
	for index = 0, 13 do
		local angle = index / 14 * math.pi * 2
		Build.block(corner, "BatuTaman", Vector3.new(1.9, 0.9, 1), place * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0.3, -4.2), rgb(132, 126, 116), { Material = M.Cobblestone })
	end
	local board = Props.board(corner, place * CFrame.new(0, 0, 8.4) * CFrame.Angles(0, math.pi, 0), 9, 5.6, 1.6, "")
	board.Size = UDim2.fromScale(0.9, 0.2)
	board.Position = UDim2.fromScale(0.05, 0.03)
	board.Text = "PELUANG MUTASI POHON INDUK"
	for index, entry in Formula.odds(1) do
		local row = Instance.new("TextLabel")
		row.Name = "Peluang" .. index
		row.BackgroundTransparency = 1
		row.Position = UDim2.fromScale(0.06, 0.1 + index * 0.155)
		row.Size = UDim2.fromScale(0.88, 0.14)
		row.Font = Enum.Font.BuilderSansBold
		row.TextScaled = true
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextColor3 = Mutations[entry.Id].RarityColor:Lerp(Color3.new(1, 1, 1), 0.45)
		row.Text = `{Strings.get("id", "mutation_" .. entry.Id)}   {Format.percent(entry.Chance)}   {Format.multiplier(Mutations[entry.Id].Multiplier)}`
		row.Parent = board.Parent
	end
end

function Village.build(map: Instance)
	Village.roads(map)
	Village.bridge(map)
	Village.shop(map)
	Village.stall(map)
	Village.hall(map)
	Village.warehouse(map)
	Village.scale(map)
	Village.garage(map)
	Village.mill(map)
	Village.waterTower(map)
	Village.square(map)
	Village.motherTree(map)
	local styles: { HouseStyle } = {
		{ Wall = rgb(150, 118, 82), WallMaterial = M.WoodPlanks, Roof = C.RoofRed, RoofMaterial = M.CorrodedMetal, Door = rgb(70, 48, 34) },
		{ Wall = rgb(120, 146, 138), WallMaterial = M.WoodPlanks, Roof = C.Zinc, RoofMaterial = M.CorrodedMetal, Door = rgb(206, 196, 170) },
		{ Wall = rgb(196, 176, 130), WallMaterial = M.WoodPlanks, Roof = C.RoofTile, RoofMaterial = M.ClayRoofTiles, Door = rgb(52, 84, 100) },
		{ Wall = rgb(112, 84, 62), WallMaterial = M.WoodPlanks, Roof = C.Rust, RoofMaterial = M.CorrodedMetal, Door = rgb(96, 118, 78) },
	}
	for index, x in { -142, -104, -78, 82, 110, 142 } do
		Village.house(map, CFrame.new(x, 0, -36) * CFrame.Angles(0, math.pi, 0), styles[index % #styles + 1], index)
	end
	for index, x in { -142, -108, -78, 142 } do
		Village.house(map, CFrame.new(x, 0, 36), styles[(index + 1) % #styles + 1], index + 6)
	end
end

return Village
