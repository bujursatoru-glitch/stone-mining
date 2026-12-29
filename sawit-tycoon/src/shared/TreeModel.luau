--!strict
-- Membangun model pohon sawit dari Part biasa (tanpa aset unggahan).
-- Tampilan mutasi dibaca dari Config.Mutations.Look, jadi varian baru tidak butuh kode baru
-- selama memakai Shape / Extra yang sudah ada.
--
-- Semua bagian sengaja buram: bagian transparan mahal di ponsel.
--
-- Titik asal model = permukaan tanah di tengah petak.

local Config = script.Parent.Config
local Seeds = require(Config.Seeds)
local Mutations = require(Config.Mutations)

export type Options = {
	Stage: string, -- "Bibit" | "Tunas" | "Remaja" | "Produktif"
	Seed: string,
	Mutation: string?, -- hanya terlihat saat Ripe
	Ripe: boolean?,
	Prime: boolean?, -- Pohon Unggul (level 5)
	Quality: string?, -- "Rendah" | "Sedang" | "Tinggi"
	Variation: number?, -- angka acak tetap per petak supaya pohon tidak kembar
	NoFruit: boolean?, -- pohon hiasan peta
}

local TreeModel = {}

local TRUNK = Color3.fromRGB(112, 84, 58)
local TRUNK_DARK = Color3.fromRGB(84, 62, 44)
local UNRIPE = Color3.fromRGB(58, 28, 40)

local SHAPE: { [string]: { Trunk: number, Radius: number, Fronds: number, Length: number, Width: number, Lift: number } } = {
	Bibit = { Trunk = 0.3, Radius = 0.35, Fronds = 4, Length = 2.0, Width = 0.7, Lift = 62 },
	Tunas = { Trunk = 1.0, Radius = 0.7, Fronds = 6, Length = 3.6, Width = 1.0, Lift = 54 },
	Remaja = { Trunk = 2.6, Radius = 1.0, Fronds = 8, Length = 5.2, Width = 1.4, Lift = 46 },
	Produktif = { Trunk = 5.6, Radius = 1.1, Fronds = 10, Length = 6.6, Width = 1.7, Lift = 46 },
}

local function newPart(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Parent = parent
	return part
end

local function ball(parent: Instance, name: string, diameter: number, cframe: CFrame, color: Color3, material: Enum.Material): Part
	local part = newPart(parent, name, Vector3.one * diameter, cframe, color, material)
	part.Shape = Enum.PartType.Ball
	return part
end

-- Silinder tegak (sumbu X silinder Roblox diputar ke atas).
local function column(parent: Instance, name: string, height: number, diameter: number, base: CFrame, color: Color3, material: Enum.Material): Part
	local part = newPart(
		parent,
		name,
		Vector3.new(height, diameter, diameter),
		base * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		color,
		material
	)
	part.Shape = Enum.PartType.Cylinder
	return part
end

-- Satu pelepah: melengkung naik lalu merunduk. Tiap ruas = dua bilah membentuk huruf V.
local function frond(parent: Instance, origin: CFrame, length: number, width: number, lift: number, color: Color3, segments: number, folded: boolean)
	local cursor = origin * CFrame.Angles(math.rad(lift), 0, 0)
	local segmentLength = length / segments
	local bend = -(lift + 38) / segments
	for index = 1, segments do
		local fraction = (index - 0.5) / segments
		-- Lebar di tengah, runcing di ujung
		local segmentWidth = width * (0.55 + 0.75 * math.sin(math.pi * math.min(1, fraction * 0.95 + 0.12)))
		local shade = color:Lerp(Color3.fromRGB(196, 214, 96), (index - 1) / segments * 0.32)
		local middle = cursor * CFrame.new(0, 0, -segmentLength / 2)
		if folded then
			for side = -1, 1, 2 do
				newPart(
					parent,
					"Daun",
					Vector3.new(segmentWidth / 2, 0.12, segmentLength * 1.12),
					middle * CFrame.Angles(0, 0, math.rad(-24 * side)) * CFrame.new(side * segmentWidth / 4, 0, 0),
					shade,
					Enum.Material.SmoothPlastic
				)
			end
		else
			newPart(parent, "Daun", Vector3.new(segmentWidth, 0.14, segmentLength * 1.12), middle, shade, Enum.Material.SmoothPlastic)
		end
		cursor = cursor * CFrame.new(0, 0, -segmentLength) * CFrame.Angles(math.rad(bend), 0, 0)
	end
end

-- Tandan buah segar pada satu titik di bawah tajuk.
local function bunch(parent: Instance, origin: CFrame, scale: number, shape: string, color: Color3, color2: Color3, material: Enum.Material, detail: number)
	if shape == "Kristal" then
		for index = 1, 3 + detail do
			local angle = index * 2.4
			local height = scale * (1.5 - index * 0.13)
			newPart(
				parent,
				"Buah",
				Vector3.new(0.34 * scale, height, 0.34 * scale),
				origin * CFrame.Angles(math.sin(angle) * 0.75, angle, math.cos(angle) * 0.75) * CFrame.new(0, height * 0.3, 0),
				if index % 2 == 0 then color2 else color,
				material
			)
		end
		return
	end
	local swell = if shape == "Bengkak" then 1.3 else 1
	ball(parent, "Buah", 1.15 * scale * swell, origin, color, material)
	for index = 1, 3 + detail do
		local angle = index * 2.4
		local up = -0.45 + 0.95 * (index / (3 + detail))
		local radius = 0.5 * scale * swell
		local size = (if shape == "Bengkak" then 0.45 + 0.35 * (index % 3) / 2 else 0.58) * scale * swell
		ball(
			parent,
			"Buah",
			size,
			origin * CFrame.new(math.cos(angle) * radius, up * scale * swell, math.sin(angle) * radius),
			if index % 2 == 0 then color2 else color,
			material
		)
	end
end

local function halo(parent: Instance, center: CFrame, radius: number, color: Color3)
	for index = 1, 10 do
		local angle = index / 10 * math.pi * 2
		newPart(
			parent,
			"Halo",
			Vector3.new(radius * 0.68, 0.34, 0.5),
			center * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -radius),
			color,
			Enum.Material.Neon
		)
	end
end

function TreeModel.build(options: Options): Model
	local stage = options.Stage
	local shape = SHAPE[stage]
	local seed = Seeds[options.Seed]
	local quality = options.Quality or "Sedang"
	local variation = options.Variation or 0
	local ripe = stage == "Produktif" and options.Ripe == true
	local mutation = Mutations[if ripe then options.Mutation or "Normal" else "Normal"]
	local look = mutation.Look
	local scale = if options.Prime then 1.18 else 1

	local model = Instance.new("Model")
	model.Name = "Sawit"

	local root = newPart(model, "Akar", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), TRUNK, Enum.Material.SmoothPlastic)
	root.Transparency = 1
	model.PrimaryPart = root

	local base = CFrame.Angles(0, variation * 1.7, 0)
	local trunkColor = look.TrunkColor or TRUNK
	local trunkDark = if look.TrunkColor then look.TrunkColor:Lerp(Color3.new(0, 0, 0), 0.25) else TRUNK_DARK
	local height = shape.Trunk * scale
	local radius = shape.Radius * scale

	-- Batang: silinder dengan gelang bekas pelepah, ciri khas sawit
	column(model, "Batang", height, radius * 1.7, base, trunkColor, Enum.Material.Wood)
	if stage == "Produktif" or stage == "Remaja" then
		local rings = if quality == "Rendah" then 2 elseif stage == "Remaja" then 2 else 4
		for index = 1, rings do
			local y = height * (index - 0.4) / rings
			column(model, "Gelang", 0.42 * scale, radius * (2.25 - 0.1 * (index % 2)), base * CFrame.new(0, y, 0), trunkDark, Enum.Material.Wood)
		end
	end

	-- Tajuk
	local crown = base * CFrame.new(0, height, 0)
	local frondColor = look.FrondColor or seed.FrondColor
	local count = shape.Fronds + (if options.Prime then 2 else 0)
	if quality == "Rendah" and count > 6 then
		count = 7
	end
	local segments = if quality == "Rendah" or stage == "Bibit" then 2 else 3
	local folded = quality == "Tinggi"
	for index = 1, count do
		local layer = index % 2
		local lift = shape.Lift + (if layer == 0 then 16 else -12) + math.sin(index * 3.1 + variation) * 5
		frond(
			model,
			crown * CFrame.Angles(0, index / count * math.pi * 2 + layer * 0.12, 0) * CFrame.new(0, 0.15 * layer, -radius * 0.35),
			shape.Length * scale * (0.92 + 0.12 * math.sin(index * 1.9 + variation)),
			shape.Width * scale,
			lift,
			if layer == 0 then frondColor else frondColor:Lerp(Color3.new(0, 0, 0), 0.12),
			segments,
			folded
		)
	end
	if stage == "Produktif" or stage == "Remaja" then
		ball(model, "Pucuk", radius * 2.0, crown, trunkDark, Enum.Material.SmoothPlastic)
	end

	-- Buah
	if stage == "Produktif" and not options.NoFruit then
		local detail = if quality == "Tinggi" then 5 elseif quality == "Sedang" then 3 else 1
		local bunches = (if options.Prime then 4 else 3)
		for index = 1, bunches do
			local angle = index / bunches * math.pi * 2 + 0.5
			local origin = crown * CFrame.Angles(0, angle, 0) * CFrame.new(0, -0.55 * scale, -(radius + 0.75 * scale))
			if ripe then
				bunch(
					model,
					origin,
					1.35 * scale,
					look.Shape,
					look.FruitColor or seed.FruitColor,
					look.FruitColor2 or seed.FruitColor:Lerp(Color3.fromRGB(70, 20, 24), 0.45),
					look.FruitMaterial,
					detail
				)
			else
				bunch(model, origin, 0.7 * scale, "Bulat", UNRIPE, UNRIPE:Lerp(Color3.new(0, 0, 0), 0.3), Enum.Material.SmoothPlastic, 1)
			end
		end
	end

	-- Hiasan siluet per mutasi
	if ripe and look.Extra then
		local color = look.FruitColor or seed.FruitColor
		if look.Extra == "Halo" then
			halo(model, crown * CFrame.new(0, 3.9 * scale, 0), 1.9 * scale, color)
		elseif look.Extra == "Shards" then
			for index = 1, 6 do
				local angle = index / 6 * math.pi * 2
				local size = 1.4 + (index % 3) * 0.7
				newPart(
					model,
					"Kristal",
					Vector3.new(0.6, size, 0.6),
					base * CFrame.Angles(0, angle, 0) * CFrame.new(0, size * 0.3, -radius * 1.5) * CFrame.Angles(math.rad(-28), 0.6, 0),
					if index % 2 == 0 then color else look.FruitColor2 or color,
					look.FruitMaterial
				)
			end
		elseif look.Extra == "Bara" then
			for index = 1, 7 do
				local angle = index * 2.4
				newPart(
					model,
					"Bara",
					Vector3.new(0.2, 0.9 + (index % 3) * 0.3, 0.14),
					base * CFrame.Angles(0, angle, 0) * CFrame.new(0, height * (0.1 + 0.12 * index), -radius * 1.13) * CFrame.Angles(0, 0, math.rad(25 - 50 * (index % 2))),
					color,
					Enum.Material.Neon
				)
			end
		elseif look.Extra == "Genangan" then
			for index = 1, 4 do
				local angle = index * 1.9
				local size = 3.6 - index * 0.5
				column(
					model,
					"Genangan",
					0.12,
					size,
					base * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0.42 + index * 0.02, -(0.6 + index * 0.35)),
					if index % 2 == 0 then color else look.FruitColor2 or color,
					Enum.Material.SmoothPlastic
				)
			end
		end
	end

	-- Pita emas penanda Pohon Unggul
	if options.Prime then
		column(model, "Pita", 0.5, radius * 2.45, base * CFrame.new(0, height * 0.42, 0), Color3.fromRGB(245, 190, 60), Enum.Material.SmoothPlastic)
	end

	return model
end

-- Titik tengah tajuk relatif terhadap tanah, untuk partikel dan label.
function TreeModel.crownHeight(stage: string, prime: boolean?): number
	return SHAPE[stage].Trunk * (if prime then 1.18 else 1)
end

-- Satu tandan lepas, dipakai untuk ikon tas/Codex dan efek panen.
function TreeModel.buildFruit(seedId: string, mutationId: string, scale: number, detail: number?): Model
	local seed = Seeds[seedId]
	local look = Mutations[mutationId].Look
	local model = Instance.new("Model")
	model.Name = "Tandan"
	local root = newPart(model, "Akar", Vector3.new(0.2, 0.2, 0.2), CFrame.new(), TRUNK, Enum.Material.SmoothPlastic)
	root.Transparency = 1
	model.PrimaryPart = root
	bunch(
		model,
		CFrame.new(),
		scale,
		look.Shape,
		look.FruitColor or seed.FruitColor,
		look.FruitColor2 or seed.FruitColor:Lerp(Color3.fromRGB(70, 20, 24), 0.45),
		look.FruitMaterial,
		detail or 5
	)
	return model
end

return TreeModel
