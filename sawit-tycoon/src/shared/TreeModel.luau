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

local TRUNK = Color3.fromRGB(134, 98, 66)
local TRUNK_DARK = Color3.fromRGB(94, 64, 46)
local TRUNK_LIGHT = Color3.fromRGB(176, 134, 88)
local UNRIPE = Color3.fromRGB(74, 34, 54)
local TIP = Color3.fromRGB(206, 224, 84)
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)

type Shape = { Trunk: number, Radius: number, Fronds: number, Length: number, Width: number, Lift: number }
local SHAPE: { [string]: Shape } = {
	Bibit = { Trunk = 0.3, Radius = 0.3, Fronds = 5, Length = 2.3, Width = 1.0, Lift = 66 },
	Tunas = { Trunk = 1.0, Radius = 0.62, Fronds = 7, Length = 4.4, Width = 1.9, Lift = 60 },
	Remaja = { Trunk = 2.6, Radius = 0.95, Fronds = 9, Length = 6.6, Width = 2.6, Lift = 56 },
	Produktif = { Trunk = 5.4, Radius = 1.1, Fronds = 11, Length = 8.6, Width = 3.3, Lift = 58 },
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

-- Sebilah daun segitiga tipis di satu sisi tulang pelepah. `cursor` menghadap ke ujung (-Z).
-- Sisi lebarnya jatuh ke arah ujung, jadi barisan bilah membentuk tepi bergerigi.
local function blade(parent: Instance, cursor: CFrame, length: number, width: number, side: number, droop: number, color: Color3, last: boolean)
	local wedge = Instance.new("WedgePart")
	wedge.Name = "Daun"
	wedge.Anchored = true
	wedge.CanCollide = false
	wedge.CanTouch = false
	wedge.CanQuery = false
	wedge.Size = Vector3.new(0.12, width, length)
	local facing = if last then 1 else -1
	wedge.CFrame = cursor
		* CFrame.Angles(0, 0, math.rad(-droop * side))
		* CFrame.fromMatrix(
			Vector3.new(side * width / 2, 0, -length / 2),
			Vector3.new(0, -facing * side, 0),
			Vector3.new(side, 0, 0),
			Vector3.new(0, 0, facing)
		)
	wedge.Color = color
	wedge.Material = Enum.Material.SmoothPlastic
	wedge.Parent = parent
end

-- Satu pelepah sawit: naik, melengkung, lalu merunduk; kiri lebih terang daripada kanan
-- supaya lipatannya terbaca walau bayangan dimatikan.
function TreeModel.frond(parent: Instance, origin: CFrame, length: number, width: number, lift: number, fall: number, color: Color3, tip: Color3, segments: number, spine: boolean?)
	local cursor = origin * CFrame.Angles(math.rad(lift), 0, 0)
	local segmentLength = length / segments
	local bend = -(lift + fall) / segments
	for index = 1, segments do
		local t = (index - 0.5) / segments
		local last = index == segments
		local bladeWidth = width / 2 * (0.5 + 0.62 * math.sin(math.pi * math.min(1, t * 0.82 + 0.14)))
		local shade = color:Lerp(tip, t * t * 0.62)
		for side = -1, 1, 2 do
			blade(
				parent,
				cursor,
				segmentLength * (if last then 1.3 else 1.04),
				bladeWidth,
				side,
				20 + t * 16,
				if side < 0 then shade:Lerp(WHITE, 0.1) else shade:Lerp(BLACK, 0.16),
				last
			)
		end
		if spine then
			newPart(parent, "Tulang", Vector3.new(0.16, 0.2, segmentLength * 1.05), cursor * CFrame.new(0, 0.05, -segmentLength / 2), shade:Lerp(TIP, 0.55), Enum.Material.SmoothPlastic)
		end
		cursor = cursor * CFrame.new(0, 0, -segmentLength) * CFrame.Angles(math.rad(bend), 0, 0)
	end
end

-- Tandan buah segar pada satu titik di bawah tajuk.
local function bunch(parent: Instance, origin: CFrame, scale: number, shape: string, color: Color3, color2: Color3, material: Enum.Material, detail: number)
	if shape == "Kristal" then
		for index = 1, 3 + detail do
			local angle = index * 2.4
			local height = scale * (1.9 - index * 0.14)
			local lean = CFrame.Angles(math.sin(angle) * 0.8, angle, math.cos(angle) * 0.8)
			local thick = (0.5 - index * 0.02) * scale
			newPart(
				parent,
				"Buah",
				Vector3.new(thick, height, thick),
				origin * lean * CFrame.new(0, height * 0.32, 0),
				if index % 2 == 0 then color2 else color,
				material
			)
			if detail > 1 then
				-- Ujung runcing: kubus kecil yang diputar 45 derajat
				newPart(
					parent,
					"Buah",
					Vector3.one * thick * 0.72,
					origin * lean * CFrame.new(0, height * 0.82, 0) * CFrame.Angles(math.rad(45), 0, math.rad(35)),
					(if index % 2 == 0 then color2 else color):Lerp(WHITE, 0.45),
					material
				)
			end
		end
		return
	end
	local swell = if shape == "Bengkak" then 1.25 else 1
	local core = color2:Lerp(BLACK, 0.35)
	ball(parent, "Buah", 1.3 * scale * swell, origin, core, if material == Enum.Material.Neon then Enum.Material.SmoothPlastic else material)
	-- Butir buah mengikuti spiral di permukaan bola, jadi tandan tampak padat dari semua sisi
	local grains = 5 + detail * 2
	for index = 1, grains do
		local up = 1 - 2 * (index - 0.5) / grains
		local ring = math.sqrt(1 - up * up)
		local angle = index * 2.39996
		local size = (if shape == "Bengkak" then 0.5 + 0.4 * (index % 3) / 2 else 0.66) * scale * swell
		local shine = index % 3
		ball(
			parent,
			"Buah",
			size,
			origin * CFrame.new(math.cos(angle) * ring * 0.62 * scale * swell, up * 0.72 * scale * swell, math.sin(angle) * ring * 0.62 * scale * swell),
			if shine == 0 then color:Lerp(WHITE, 0.22) elseif shine == 1 then color else color2,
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
	local trunkDark = if look.TrunkColor then look.TrunkColor:Lerp(BLACK, 0.3) else TRUNK_DARK
	local trunkLight = if look.TrunkColor then look.TrunkColor:Lerp(look.FruitColor or WHITE, 0.3) else TRUNK_LIGHT
	local height = shape.Trunk * scale
	local radius = shape.Radius * scale

	-- Batang: pangkal melebar, lalu sisa pangkal pelepah tersusun spiral seperti sisik
	if stage == "Bibit" or stage == "Tunas" or quality == "Rendah" then
		column(model, "Batang", height, radius * 1.8, base, trunkColor, Enum.Material.SmoothPlastic)
	else
		column(model, "Batang", height * 0.4, radius * 2.15, base, trunkDark, Enum.Material.SmoothPlastic)
		column(model, "Batang", height * 0.66, radius * 1.8, base * CFrame.new(0, height * 0.34, 0), trunkColor, Enum.Material.SmoothPlastic)
		local scales = (if stage == "Remaja" then 6 else 11) + (if quality == "Tinggi" then 5 else 0)
		for index = 1, scales do
			local t = (index - 0.3) / scales
			newPart(
				model,
				"Sisik",
				Vector3.new(radius * 0.86, height * 0.2, radius * 0.4),
				base
					* CFrame.Angles(0, index * 2.4, 0)
					* CFrame.new(0, height * (0.1 + 0.84 * t), -radius * (1.02 - 0.1 * t))
					* CFrame.Angles(math.rad(-24), 0, 0),
				if index % 3 == 0 then trunkLight elseif index % 3 == 1 then trunkColor else trunkDark,
				Enum.Material.SmoothPlastic
			)
		end
	end

	-- Tajuk: lapis bawah panjang dan merunduk, lapis atas tegak dan lebih terang
	local crown = base * CFrame.new(0, height, 0)
	local frondColor = look.FrondColor or seed.FrondColor
	local tip = look.FrondTip or TIP
	local count = shape.Fronds + (if options.Prime then 2 else 0)
	if quality == "Rendah" then
		count = math.min(count, 7)
	elseif quality == "Sedang" and stage == "Produktif" then
		count -= 1
	end
	local segments = if stage == "Bibit" then 2 elseif quality == "Rendah" then 2 elseif stage == "Produktif" then 4 else 3
	for index = 1, count do
		local upper = index % 3 == 0
		local wobble = math.sin(index * 3.1 + variation)
		TreeModel.frond(
			model,
			crown * CFrame.Angles(0, index * 2.39996 + variation, 0) * CFrame.new(0, if upper then 0.3 * scale else 0, -radius * 0.4),
			shape.Length * scale * (if upper then 0.86 else 1) * (1 + 0.08 * wobble),
			shape.Width * scale,
			shape.Lift + (if upper then 20 else -8) + wobble * 7,
			if upper then 34 else 66,
			if upper then frondColor:Lerp(tip, 0.16) else frondColor:Lerp(BLACK, 0.1 * (index % 2)),
			tip,
			segments,
			quality == "Tinggi"
		)
	end
	if stage == "Produktif" or stage == "Remaja" then
		ball(model, "Pucuk", radius * 2.1, crown, trunkDark, Enum.Material.SmoothPlastic)
	end

	-- Buah
	if stage == "Produktif" and not options.NoFruit then
		local detail = if quality == "Tinggi" then 5 elseif quality == "Sedang" then 3 else 0
		local bunches = (if options.Prime then 4 else 3)
		for index = 1, bunches do
			local angle = index / bunches * math.pi * 2 + 0.5
			local origin = crown * CFrame.Angles(0, angle, 0) * CFrame.new(0, -0.75 * scale, -(radius + 0.7 * scale))
			if ripe then
				bunch(
					model,
					origin,
					1.3 * scale,
					look.Shape,
					look.FruitColor or seed.FruitColor,
					look.FruitColor2 or seed.FruitColor:Lerp(Color3.fromRGB(70, 20, 24), 0.45),
					look.FruitMaterial,
					detail
				)
			else
				bunch(model, origin, 0.7 * scale, "Bulat", UNRIPE, UNRIPE:Lerp(BLACK, 0.3), Enum.Material.SmoothPlastic, 0)
			end
		end
	end

	-- Hiasan siluet per mutasi
	if ripe and look.Extra then
		local color = look.FruitColor or seed.FruitColor
		if look.Extra == "Halo" then
			halo(model, crown * CFrame.new(0, 7.2 * scale, 0), 2.3 * scale, color)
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
