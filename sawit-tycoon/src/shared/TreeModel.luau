--!strict
-- Merakit pohon sawit dari mesh TreeKit dalam tiga tingkat detail:
--   "Penuh"  : tiap pelepah satu mesh (bisa bergoyang), batang bersisik, tandan butir
--   "Sedang" : satu mesh tajuk, batang bersisik
--   "Jauh"   : satu mesh tajuk sederhana dan satu batang
-- Tampilan mutasi dibaca dari Config.Mutations.Look.
--
-- Titik asal model = permukaan tanah di tengah petak.

local Config = script.Parent.Config
local Build = require(script.Parent.Build)
local Hash = require(script.Parent.Hash)
local Seeds = require(Config.Seeds)
local Mutations = require(Config.Mutations)
local TreeKit = require(script.Parent.TreeKit)

export type Options = {
	Stage: string,
	Seed: string,
	Mutation: string?, -- hanya terlihat saat Ripe
	Ripe: boolean?,
	Prime: boolean?, -- Pohon Unggul (level 5)
	Detail: string?, -- "Penuh" | "Sedang" | "Jauh"
	Variation: number?, -- angka tetap per pohon supaya tidak kembar
	Growth: number?, -- 0..1 di dalam fase, mengubah ukuran
	Bunches: number?,
	FrondShare: number?, -- porsi pelepah yang digambar (grafis rendah)
	Shadow: boolean?,
	Sick: boolean?, -- terserang hama: daun menguning dan berlubang
	Dry: boolean?, -- haus: daun layu
	Pruned: boolean?,
	Collide: boolean?,
}

local TreeModel = {}
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local YELLOWED = Color3.fromRGB(150, 138, 58)
local DRIED = Color3.fromRGB(122, 98, 58)

type Shape = { Trunk: number, Radius: number, Fronds: number, Length: number }
local SHAPE: { [string]: Shape } = {
	Bibit = { Trunk = 0, Radius = 0.18, Fronds = 6, Length = 2.1 },
	Kecil = { Trunk = 0.5, Radius = 0.55, Fronds = 9, Length = 4.2 },
	Remaja = { Trunk = 1.8, Radius = 0.9, Fronds = 15, Length = 6.4 },
	Dewasa = { Trunk = 5.2, Radius = 1.0, Fronds = 20, Length = 8 },
	Produktif = { Trunk = 8.6, Radius = 1.05, Fronds = 24, Length = 8.8 },
}

-- Ukuran akhir: variasi antar pohon ±7% dan tumbuh 14% di dalam tiap fase.
local function scaleOf(options: Options): number
	local variation = options.Variation or 0
	return (0.93 + 0.14 * Hash.unit(variation, 3)) * (0.86 + 0.14 * (options.Growth or 1)) * (if options.Prime then 1.14 else 1)
end

local function halo(parent: Instance, center: CFrame, radius: number, color: Color3)
	for index = 1, 12 do
		Build.block(parent, "Halo", Vector3.new(radius * 0.56, 0.16, 0.3), center * CFrame.Angles(0, index / 12 * math.pi * 2, 0) * CFrame.new(0, 0, -radius), color, { Material = Enum.Material.Neon, Collide = false, Shadow = false })
	end
end

local function decorate(model: Instance, base: CFrame, crown: CFrame, height: number, radius: number, scale: number, look: Mutations.Look, color: Color3)
	local plain = { Material = look.FruitMaterial, Collide = false, Shadow = false }
	if look.Extra == "Halo" then
		halo(model, crown * CFrame.new(0, 6.4 * scale, 0), 2 * scale, color)
	elseif look.Extra == "Shards" then
		for index = 1, 7 do
			local size = 1.1 + (index % 3) * 0.7
			Build.block(model, "Kristal", Vector3.new(0.5, size, 0.5), base * CFrame.Angles(0, index / 7 * math.pi * 2, 0) * CFrame.new(0, size * 0.3, -radius * 1.7) * CFrame.Angles(math.rad(-28), 0.6, 0), if index % 2 == 0 then color else look.FruitColor2 or color, plain)
		end
	elseif look.Extra == "Bara" then
		for index = 1, 8 do
			Build.block(model, "Bara", Vector3.new(0.16, 0.8 + (index % 3) * 0.3, 0.1), base * CFrame.Angles(0, index * 2.4, 0) * CFrame.new(0, height * (0.06 + 0.11 * index), -radius * 1.12) * CFrame.Angles(0, 0, math.rad(25 - 50 * (index % 2))), color, { Material = Enum.Material.Neon, Collide = false, Shadow = false })
		end
	elseif look.Extra == "Genangan" then
		for index = 1, 4 do
			local size = 3.4 - index * 0.5
			Build.pole(model, "Genangan", 0.1, size, base * CFrame.Angles(0, index * 1.9, 0) * CFrame.new(0, 0.16 + index * 0.02, -(0.6 + index * 0.35)), if index % 2 == 0 then color else look.FruitColor2 or color, { Material = Enum.Material.Glass, Collide = false, Shadow = false })
		end
	end
end

local function crystalBunch(parent: Instance, origin: CFrame, size: number, a: Color3, b: Color3)
	for index = 1, 6 do
		local height = size * (1.8 - index * 0.14)
		Build.block(parent, "Tandan", Vector3.new(0.42 * size, height, 0.42 * size), origin * CFrame.Angles(math.sin(index * 2.4) * 0.8, index * 2.4, math.cos(index * 2.4) * 0.8) * CFrame.new(0, height * 0.3, 0), if index % 2 == 0 then b else a, { Material = Enum.Material.Glass, Collide = false, Shadow = false })
	end
end

local function addBunch(parent: Instance, origin: CFrame, size: number, ripe: boolean, seed: Seeds.Seed, mutationId: string): BasePart?
	if not ripe then
		local part = TreeKit.place(parent, "TandanMuda", origin, Vector3.one * size * 0.62, {})
		if not part then
			part = Build.ball(parent, "Tandan", size * 0.9, origin, Color3.fromRGB(44, 28, 32), { Material = Enum.Material.Pebble, Collide = false, Shadow = false })
		end
		if part then
			part.Name = "Tandan"
		end
		return part
	end
	local look = Mutations[mutationId].Look
	if look.Shape == "Kristal" then
		crystalBunch(parent, origin, size, look.FruitColor or WHITE, look.FruitColor2 or WHITE)
		return nil
	end
	local part: BasePart?
	if look.FruitColor then
		part = TreeKit.place(parent, "TandanWarna", origin, Vector3.one * size * (if look.Shape == "Bengkak" then 1.3 else 1), { Color = look.FruitColor, Material = look.FruitMaterial })
	else
		part = TreeKit.place(parent, "TandanMatang", origin, Vector3.one * size, {})
	end
	if not part then
		part = Build.ball(parent, "Tandan", size * 1.7, origin, look.FruitColor or seed.FruitColor, { Material = if look.FruitColor then look.FruitMaterial else Enum.Material.Pebble, Collide = false, Shadow = false })
	end
	if part then
		part.Name = "Tandan"
	end
	return part
end

function TreeModel.build(options: Options): Model
	local stage = options.Stage
	local shape = SHAPE[stage]
	local seed = Seeds[options.Seed]
	local detail = options.Detail or "Penuh"
	local variation = options.Variation or 0
	local ripe = stage == "Produktif" and options.Ripe == true
	local mutationId = if ripe then options.Mutation or "Normal" else "Normal"
	local look = Mutations[mutationId].Look
	local scale = scaleOf(options)
	local shadow = options.Shadow == true

	local model = Instance.new("Model")
	model.Name = "Sawit"
	local root = Build.block(model, "Akar", Vector3.one * 0.2, CFrame.new(), DRIED, { Transparency = 1, Collide = false, Shadow = false })
	model.PrimaryPart = root

	local base = CFrame.Angles(0, variation * 1.7, 0)
	local height = shape.Trunk * scale
	local radius = shape.Radius * scale

	-- Batang
	local trunkColor = look.TrunkColor
	if height > 0 then
		local far = detail == "Jauh"
		local pieces = if far then 1 else math.max(1, math.floor(height / (2.5 * scale) + 0.5))
		local size = Vector3.new(radius, height / pieces / 3, radius)
		for index = 0, pieces - 1 do
			-- Pangkal batang sedikit lebih gemuk
			local thick = if index == 0 and not far then 1.16 else 1
			local part = TreeKit.place(model, if far then "BatangJauh" else "Batang", base * CFrame.new(0, height / pieces * index, 0) * CFrame.Angles(0, index * 0.7, 0), size * Vector3.new(thick, 1.02, thick), { Color = trunkColor, Shadow = shadow and not far })
			if not part then
				part = Build.pole(model, "Batang", height / pieces * 1.02, radius * 2 * thick, base * CFrame.new(0, height / pieces * index, 0), trunkColor or Color3.fromRGB(88, 70, 54), { Material = Enum.Material.Wood, Collide = false, Shadow = shadow and not far })
			end
			if part then
				part.Name = "Batang"
			end
		end
		if options.Collide and stage ~= "Kecil" then
			-- Tabung tabrakan sederhana; hanya dibuat client untuk pohon yang dekat
			local solid = Build.pole(model, "Padat", height, radius * 1.7, base, DRIED, { Transparency = 1, Shadow = false })
			solid.CanQuery = false
		end
	end

	-- Tajuk
	local crown = base * CFrame.new(0, height, 0)
	local green = look.FrondColor or seed.FrondColor
	green = green:Lerp(if Hash.unit(variation, 8) < 0.5 then BLACK else Color3.fromRGB(128, 140, 52), 0.12 * Hash.unit(variation, 9))
	if options.Sick then
		green = green:Lerp(YELLOWED, 0.55)
	elseif options.Dry then
		green = green:Lerp(DRIED, 0.35)
	end
	local tipTone = look.FrondTip or Color3.fromRGB(120, 142, 58)
	local long = shape.Length * scale / 10
	local done = false
	if detail == "Penuh" then
		local count = math.max(5, math.floor(shape.Fronds * (options.FrondShare or 1) + 0.5))
		for index = 1, count do
			local lower = (index - 0.5) / count -- 0 = pelepah termuda di pucuk, 1 = tertua di bawah
			local wobble = Hash.unit(index, variation + 40) - 0.5
			local name = if lower < 0.3 then "PelepahTegak" elseif lower < 0.72 then "PelepahLengkung" else "PelepahRunduk"
			local lift = 80 - lower * (if stage == "Bibit" then 48 else 66) + wobble * 12
			local shade = if lower < 0.3 then green:Lerp(tipTone, 0.3 - lower) else green:Lerp(BLACK, 0.16 * lower + 0.08 * wobble)
			if lower > 0.9 and not options.Pruned and stage ~= "Bibit" then
				shade = shade:Lerp(DRIED, 0.5) -- pelepah tua mengering
			end
			local origin = crown
				* CFrame.Angles(0, index * 2.39996 + variation, 0)
				* CFrame.new(0, (0.55 - lower * 0.85) * radius, -radius * 0.55 * math.min(1, lower + 0.25))
				* CFrame.Angles(math.rad(lift), 0, wobble * 0.5)
			local size = long * (0.72 + 0.34 * math.sin(math.pi * math.min(1, lower * 0.75 + 0.2)))
			local part = TreeKit.place(model, name, origin, Vector3.one * size, { Color = shade, Shadow = shadow and index % 2 == 0 })
			if not part then
				break
			end
			part.Name = "Pelepah"
			done = true
		end
	else
		local part = TreeKit.place(model, if detail == "Jauh" then "TajukJauh" else "TajukSedang", crown, Vector3.one * long, { Color = green, Shadow = shadow and detail ~= "Jauh" })
		if part then
			part.Name = "Tajuk"
			done = true
		end
	end
	if not done then
		TreeKit.assemble(model, TreeKit.crown(if detail == "Jauh" then 7 else 10, 2, 2), crown, long, green, Enum.Material.LeafyGrass)
	end

	-- Bunga jantan pada pohon dewasa: tanda sebentar lagi berbuah
	if stage == "Dewasa" and detail == "Penuh" then
		for index = 1, 3 do
			Build.block(model, "Bunga", Vector3.new(0.36, 1.1, 0.36) * scale, crown * CFrame.Angles(0, index * 2.1, 0) * CFrame.new(0, 0.1, -(radius + 0.35)) * CFrame.Angles(math.rad(-30), 0, 0), Color3.fromRGB(196, 176, 112), { Material = Enum.Material.Fabric, Collide = false, Shadow = false })
		end
	end

	-- Tandan di ketiak pelepah
	if stage == "Produktif" and detail ~= "Jauh" then
		local count = math.clamp((options.Bunches or 3) + 1, 3, if detail == "Penuh" then 6 else 3)
		for index = 1, count do
			local origin = crown
				* CFrame.Angles(0, index / count * math.pi * 2 + 0.5, 0)
				* CFrame.new(0, (-0.85 - 0.5 * (index % 2)) * scale, -(radius + 0.55 * scale))
				* CFrame.Angles(math.rad(18), 0, 0)
			addBunch(model, origin, 1.3 * scale, ripe, seed, mutationId)
		end
	elseif stage == "Produktif" and ripe and mutationId ~= "Normal" then
		addBunch(model, crown * CFrame.new(0, -0.6, 0), 2.1 * scale, true, seed, mutationId)
	end

	if ripe and look.Extra and detail ~= "Jauh" then
		decorate(model, base, crown, height, radius, scale, look, look.FruitColor or seed.FruitColor)
	end
	-- Pita penanda Pohon Unggul
	if options.Prime and detail ~= "Jauh" then
		Build.pole(model, "Pita", 0.34, radius * 2.3, base * CFrame.new(0, height * 0.34, 0), Color3.fromRGB(206, 158, 48), { Material = Enum.Material.Fabric, Collide = false, Shadow = false })
	end
	return model
end

-- Titik tengah tajuk relatif terhadap tanah, untuk partikel dan label.
function TreeModel.crownHeight(stage: string, prime: boolean?): number
	return SHAPE[stage].Trunk * (if prime then 1.14 else 1)
end

-- Satu tandan lepas untuk efek panen.
function TreeModel.buildFruit(seedId: string, mutationId: string, size: number): Model
	local model = Instance.new("Model")
	model.Name = "Tandan"
	local root = Build.block(model, "Akar", Vector3.one * 0.2, CFrame.new(), DRIED, { Transparency = 1, Collide = false, Shadow = false })
	model.PrimaryPart = root
	addBunch(model, CFrame.new(), size, true, Seeds[seedId], mutationId)
	return model
end

return TreeModel
