--!strict
-- Alam sekitar desa: hutan di bukit, sawit tua di tepi jalan, pisang, semak, ilalang, dan batu.
-- Letaknya acak tetap (Hash), jadi sama di setiap server. Semua hanya hiasan.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Build = require(Sawit.Build)
local Ground = require(Sawit.Ground)
local Hash = require(Sawit.Hash)
local TreeKit = require(Sawit.TreeKit)
local TreeModel = require(Sawit.TreeModel)
local World = require(Sawit.Config.World)

local Nature = {}
local M = Enum.Material
local rgb = Color3.fromRGB
local GREENS = { rgb(58, 84, 40), rgb(70, 94, 44), rgb(48, 74, 40), rgb(82, 102, 48), rgb(64, 78, 38) }

local function on(x: number, z: number): CFrame
	return CFrame.new(x, Ground.height(x, z) - 0.2, z)
end

-- Pohon rimba: batang miring sedikit dengan satu atau dua gumpal tajuk.
function Nature.jungleTree(parent: Instance, base: CFrame, size: number, seed: number)
	local height = (9 + Hash.unit(seed, 1) * 7) * size
	local lean = CFrame.Angles((Hash.unit(seed, 2) - 0.5) * 0.16, Hash.unit(seed, 3) * 6.28, (Hash.unit(seed, 4) - 0.5) * 0.16)
	local trunk = base * lean
	Build.pole(parent, "Batang", height, (0.9 + Hash.unit(seed, 5) * 0.7) * size, trunk, rgb(94, 78, 60):Lerp(rgb(66, 54, 44), Hash.unit(seed, 6)), { Material = M.Wood, Shadow = false })
	local color = GREENS[1 + math.floor(Hash.unit(seed, 7) * #GREENS)]
	local crown = trunk * CFrame.new(0, height, 0)
	local mesh = if seed % 2 == 0 then "Rimbun1" else "Rimbun2"
	for layer = 0, 1 do
		local scale = size * (1.15 - layer * 0.35)
		local spot = crown * CFrame.new(layer * 1.6 * size, layer * 2.8 * size, layer * size) * CFrame.Angles(0, layer * 2, 0)
		local shade = color:Lerp(rgb(104, 120, 54), layer * 0.35)
		if not TreeKit.place(parent, mesh, spot, Vector3.one * scale, { Color = shade }) then
			Build.ball(parent, "Tajuk", 8 * scale, spot, shade, { Material = M.LeafyGrass, Collide = false, Shadow = false })
		end
	end
end

-- Rumpun pisang: batang lunak dan daun lebar melengkung.
function Nature.banana(parent: Instance, base: CFrame, seed: number)
	for stem = 1, 2 + seed % 2 do
		local origin = base * CFrame.Angles(0, stem * 2.1 + seed, 0) * CFrame.new(0.9, 0, 0) * CFrame.Angles(0, 0, -0.1)
		local height = 4 + Hash.unit(seed, stem) * 2
		Build.pole(parent, "Batang", height, 0.75, origin, rgb(124, 128, 70), { Material = M.Fabric, Collide = false, Shadow = false })
		for leaf = 1, 5 do
			local root = origin * CFrame.new(0, height - 0.2, 0) * CFrame.Angles(0, leaf * 1.257 + stem, 0) * CFrame.Angles(math.rad(48), 0, 0)
			local color = rgb(86, 124, 50):Lerp(rgb(128, 142, 60), Hash.unit(seed + leaf, 8) * 0.6)
			Build.block(parent, "Daun", Vector3.new(1.3, 0.08, 2.6), root * CFrame.new(0, 0, -1.3), color, { Material = M.LeafyGrass, Collide = false, Shadow = false })
			Build.block(parent, "Daun", Vector3.new(1.1, 0.08, 2.4), root * CFrame.new(0, 0, -2.5) * CFrame.Angles(math.rad(-52), 0, 0) * CFrame.new(0, 0, -1.1), color, { Material = M.LeafyGrass, Collide = false, Shadow = false })
		end
	end
end

local function tuft(parent: Instance, x: number, z: number, scale: number, seed: number)
	local color = GREENS[1 + seed % #GREENS]:Lerp(rgb(140, 138, 70), 0.35 * Hash.unit(seed, 12))
	TreeKit.place(parent, "Ilalang", on(x, z) * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, seed, 0), Vector3.one * scale, { Color = color })
end

-- Titik yang bebas dari jalan, kebun, bangunan, dan sungai.
local function isWild(x: number, z: number): boolean
	if Ground.roadDistance(x, z) < 7 or math.abs(x - Ground.riverX(z)) < World.River.Half + 6 then
		return false
	end
	if x > 218 and x < 300 and z > -76 and z < 20 then
		return false -- halaman pabrik
	end
	return true
end

function Nature.build(map: Instance)
	local forest = Build.folder(map, "Hutan")
	-- Dipecah per blok supaya streaming memuat dan melepas hutan sedikit demi sedikit
	local blocks: { [string]: Model } = {}
	local function block(x: number, z: number): Model
		local key = math.floor(x / 70) .. "_" .. math.floor(z / 70)
		if not blocks[key] then
			blocks[key] = Build.model(forest, "Blok_" .. key)
		end
		return blocks[key]
	end

	-- Hutan di lereng bukit
	local seed = 0
	for x = World.MinX - 52, World.MaxX + 52, 17 do
		for z = -World.HalfZ - 46, World.HalfZ + 46, 17 do
			seed += 1
			local px, pz = x + (Hash.unit(seed, 21) - 0.5) * 13, z + (Hash.unit(seed, 22) - 0.5) * 13
			local outside = math.max(World.MinX - px, px - World.MaxX, math.abs(pz) - World.HalfZ)
			if outside > 3 and math.abs(pz) > 26 and isWild(px, pz) then
				Nature.jungleTree(block(px, pz), on(px, pz), 1 + Hash.unit(seed, 23) * 0.7, seed)
			end
		end
	end

	-- Kebun sawit tua dan pohon tunggal di barat dan seberang sungai
	local groves = { { -206, -60, 2, 7 }, { -206, 60, 2, 7 }, { 236, 70, 4, 8 }, { 232, -130, 4, 5 } }
	for index, grove in groves do
		for column = 0, grove[3] - 1 do
			for row = 0, grove[4] - 1 do
				local x, z = grove[1] + column * 15, grove[2] + (if grove[2] < 0 then -1 else 1) * row * 14
				if isWild(x, z) and math.abs(z) < World.HalfZ then
					local tree = TreeModel.build({ Stage = "Produktif", Seed = "Dura", Detail = "Jauh", Variation = index * 40 + column * 9 + row })
					tree.Name = "SawitTua"
					tree:PivotTo(on(x, z))
					tree.Parent = block(x, z)
				end
			end
		end
	end

	-- Pisang dan semak di sekitar rumah
	for index, spot in { { -126, -28 }, { -92, -30 }, { -64, -50 }, { 68, -50 }, { 124, -28 }, { 154, -52 }, { -124, 30 }, { -94, 50 }, { 124, 50 }, { 158, 30 }, { -156, 52 }, { -18, 52 }, { 50, 46 } } do
		Nature.banana(block(spot[1], spot[2]), on(spot[1], spot[2]), index)
	end
	for index = 1, 26 do
		local side = if index % 2 == 0 then 1 else -1
		local x = -160 + index * 12 + Hash.unit(index, 31) * 5
		local z = side * (56 + Hash.unit(index, 32) * 2)
		if isWild(x, z) and math.abs(x) > 40 then
			local size = 0.34 + Hash.unit(index, 33) * 0.22
			TreeKit.place(block(x, z), "Rimbun2", on(x, z) * CFrame.new(0, size * 2.6, 0) * CFrame.Angles(0, index, 0), Vector3.new(size, size * 0.9, size), { Color = GREENS[1 + index % #GREENS] })
		end
	end

	-- Ilalang dan batu di tepi jalan, pagar, dan sungai
	for index = 1, 190 do
		local x = World.MinX + Hash.unit(index, 51) * (World.MaxX - World.MinX)
		local z = (Hash.unit(index, 52) * 2 - 1) * World.HalfZ
		local inPlot = math.abs(x) < 162 and math.abs(z) > 72 and math.abs(z) < 178
		if isWild(x, z) and not inPlot then
			if index % 7 == 0 then
				local size = 0.7 + Hash.unit(index, 53) * 1.3
				TreeKit.place(block(x, z), "Batu", on(x, z) * CFrame.Angles(0, index, 0), Vector3.one * size, { Color = rgb(112, 106, 98), Collide = size > 1.2 })
			else
				tuft(block(x, z), x, z, 0.8 + Hash.unit(index, 54) * 0.9, index)
			end
		end
	end
	-- Tepi sungai lebih rimbun
	for index = 1, 44 do
		local z = -180 + index * 8
		local side = if index % 2 == 0 then 1 else -1
		local x = Ground.riverX(z) + side * (World.River.Half + 5 + Hash.unit(index, 56) * 3)
		if math.abs(z) > 14 then
			tuft(block(x, z), x, z, 1.3 + Hash.unit(index, 57), index)
			if index % 4 == 0 then
				TreeKit.place(block(x, z), "Batu", on(x + side, z + 3), Vector3.one * (1.1 + Hash.unit(index, 58)), { Color = rgb(98, 94, 86) })
			end
		end
	end

	-- Batas dunia yang tidak terlihat
	local walls = Build.folder(map, "Batas")
	local middle = (World.MinX + World.MaxX) / 2
	local length = World.MaxX - World.MinX
	for side = -1, 1, 2 do
		Build.block(walls, "Dinding", Vector3.new(length + 40, 90, 4), CFrame.new(middle, 30, side * (World.HalfZ + 6)), rgb(0, 0, 0), { Transparency = 1, Shadow = false }).CanQuery = false
		Build.block(walls, "Dinding", Vector3.new(4, 90, World.HalfZ * 2 + 20), CFrame.new(middle + side * (length / 2 + 2), 30, 0), rgb(0, 0, 0), { Transparency = 1, Shadow = false }).CanQuery = false
	end
end

return Nature
