--!strict
-- Resep geometri sawit: daftar bilah, baji, dan silinder yang membentuk pelepah, tajuk,
-- batang bersisik, tandan, dan pohon rimba. Server menyatukannya menjadi mesh (UnionAsync)
-- lewat Services/MeshForge; client tinggal menyalin meshnya. Bila penyatuan tidak tersedia,
-- resep berdetail rendah dirakit langsung dari Part.
--
-- Semua bentuk dibuat di sekitar titik pangkal (0,0,0), tegak ke +Y, pelepah memanjang ke -Z.

local Hash = require(script.Parent.Hash)

export type Piece = { Shape: string, Size: Vector3, CFrame: CFrame, Color: Color3? }

local TreeKit = {}
TreeKit.FOLDER = "SawitModel"

local rgb = Color3.fromRGB
local BARK, BARK_DARK, BARK_LIGHT = rgb(92, 74, 56), rgb(58, 46, 36), rgb(128, 104, 76)

local function piece(list: { Piece }, shape: string, size: Vector3, cframe: CFrame, color: Color3?)
	table.insert(list, {
		Shape = shape,
		Size = Vector3.new(math.max(0.05, size.X), math.max(0.05, size.Y), math.max(0.05, size.Z)),
		CFrame = cframe,
		Color = color,
	})
end

-- Bilah daun segitiga: pangkal lebar di titik asal, meruncing ke arah -Z.
local function blade(list: { Piece }, origin: CFrame, length: number, width: number, color: Color3?)
	piece(list, "Wedge", Vector3.new(0.05, width, length), origin * CFrame.new(0, 0, -length / 2) * CFrame.Angles(0, 0, math.pi / 2), color)
end

-- Pelepah penuh: tulang melengkung dengan anak daun berpasangan di beberapa bidang.
-- bend = total lengkungan (derajat). Panjang 10 stud.
function TreeKit.frond(bend: number, seed: number): { Piece }
	local list: { Piece } = {}
	local cursor = CFrame.new()
	local segments = 8
	local step = 10 / segments
	-- Potongan pertama harus tidak berputar: orientasi mesh mengikuti potongan ini
	piece(list, "Block", Vector3.new(0.5, 0.34, 1.3), CFrame.new(0, 0, -0.45), rgb(126, 122, 62))
	for index = 1, segments do
		local t = (index - 1) / segments
		local thick = 0.3 * (1 - t) + 0.07
		piece(list, "Block", Vector3.new(thick, thick * 0.7, step * 1.04), cursor * CFrame.new(0, 0, -step / 2), rgb(126, 130, 62))
		if index > 1 then
			for pair = 0, 1 do
				local along = t + pair / 2 / segments
				-- Anak daun terpanjang di tengah pelepah
				local length = 2.7 * (0.45 + 0.62 * math.sin(math.pi * math.min(1, along * 0.9 + 0.1)))
				for side = -1, 1, 2 do
					local wobble = Hash.unit(index * 7 + pair, seed * 3 + side) - 0.5
					local sweep = math.rad(64 - along * 34 + wobble * 12)
					local droop = math.rad(18 + along * 26 + (pair * 24 - 12) + wobble * 16)
					blade(
						list,
						cursor
							* CFrame.new(side * thick * 0.4, 0.02, -step * (pair * 0.5 + 0.1))
							* CFrame.Angles(0, -side * sweep, 0)
							* CFrame.Angles(-droop, 0, 0),
						length,
						0.44
					)
				end
			end
		end
		cursor = cursor * CFrame.new(0, 0, -step) * CFrame.Angles(math.rad(-bend / segments) * (0.55 + 0.9 * index / segments), 0, 0)
	end
	-- Ujung
	for side = -1, 1 do
		blade(list, cursor * CFrame.Angles(0, side * 0.42, 0), 1.5, 0.26)
	end
	return list
end

-- Satu tajuk utuh berdetail sedang atau rendah: lebih sedikit bilah, tetapi siluet sama.
-- Panjang pelepah 10 stud.
function TreeKit.crown(fronds: number, segments: number, seed: number): { Piece }
	local list: { Piece } = {}
	piece(list, "Block", Vector3.new(1.3, 1.1, 1.3), CFrame.new(0, 0.1, 0), BARK_DARK)
	for index = 1, fronds do
		local lower = index / fronds
		local wobble = Hash.unit(index, seed) - 0.5
		local cursor = CFrame.Angles(0, index * 2.39996 + seed, 0)
			* CFrame.new(0, 0.5 - lower * 0.7, -0.4)
			* CFrame.Angles(math.rad(74 - lower * 62 + wobble * 14), 0, 0)
		local bend = 46 + lower * 62
		local step = 10 / segments
		for part = 1, segments do
			local t = (part - 0.5) / segments
			local width = 2.1 * (0.5 + 0.6 * math.sin(math.pi * math.min(1, t * 0.82 + 0.14)))
			for side = -1, 1, 2 do
				-- Baji lebar jatuh ke ujung, sehingga tepi tajuk bergerigi seperti anak daun
				local flip = part < segments
				local facing = if flip then -1 else 1
				piece(
					list,
					"Wedge",
					Vector3.new(0.07, width, step * (if flip then 1.05 else 1.3)),
					cursor * CFrame.Angles(0, 0, math.rad(-(24 + t * 18) * side)) * CFrame.fromMatrix(
						Vector3.new(side * width / 2, 0, -step / 2),
						Vector3.new(0, -facing * side, 0),
						Vector3.new(side, 0, 0),
						Vector3.new(0, 0, facing)
					)
				)
			end
			cursor = cursor * CFrame.new(0, 0, -step) * CFrame.Angles(math.rad(-bend / segments), 0, 0)
		end
	end
	return list
end

-- Ruas batang setinggi 3 stud, jari-jari 1: inti bulat ditutup bekas pangkal pelepah yang
-- tersusun spiral seperti sisik.
function TreeKit.trunk(rows: number, around: number): { Piece }
	local list: { Piece } = {}
	piece(list, "Block", Vector3.new(1.2, 3, 1.2), CFrame.new(0, 1.5, 0), BARK_DARK)
	piece(list, "Cylinder", Vector3.new(3, 1.7, 1.7), CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.pi / 2), BARK_DARK)
	for row = 0, rows - 1 do
		for index = 0, around - 1 do
			local angle = (index + row * 0.5) / around * math.pi * 2
			local shade = Hash.unit(row * 31 + index, 5)
			piece(
				list,
				"Block",
				Vector3.new(0.62, 3 / rows * 1.15, 0.46),
				CFrame.Angles(0, angle, 0) * CFrame.new(0, (row + 0.5) * 3 / rows, -0.86) * CFrame.Angles(math.rad(-6 * rows), 0, math.rad((shade - 0.5) * 14)),
				if shade < 0.34 then BARK_LIGHT elseif shade < 0.72 then BARK else BARK_DARK
			)
		end
	end
	return list
end

-- Tandan buah segar: butiran runcing rapat mengelilingi inti lonjong, pangkal gelap, ujung matang.
function TreeKit.bunch(grains: number, ripe: Color3, dark: Color3): { Piece }
	local list: { Piece } = {}
	piece(list, "Block", Vector3.new(0.5, 0.5, 0.5), CFrame.new(), dark)
	piece(list, "Ball", Vector3.one * 1.16, CFrame.new(), dark)
	for index = 1, grains do
		local up = 1 - 2 * (index - 0.5) / grains
		local ring = math.sqrt(1 - up * up)
		local angle = index * 2.39996
		local out = Vector3.new(math.cos(angle) * ring, up * 1.18, math.sin(angle) * ring)
		local tone = Hash.unit(index, 77)
		piece(
			list,
			"Block",
			Vector3.new(0.3, 0.3, 0.46),
			CFrame.lookAt(out * 0.6, out * 2) * CFrame.Angles(0, 0, math.pi / 4),
			if tone < 0.3 then dark elseif tone < 0.75 then ripe else ripe:Lerp(rgb(236, 148, 48), 0.5)
		)
	end
	return list
end

-- Tajuk pohon rimba: banyak gumpal daun kecil di permukaan elips, jari-jari kira-kira 5 stud.
function TreeKit.canopy(seed: number): { Piece }
	local list: { Piece } = {}
	piece(list, "Block", Vector3.new(4.4, 3, 4.4), CFrame.new())
	local clumps = 26
	for index = 1, clumps do
		local up = 1 - 1.72 * (index - 0.5) / clumps -- bagian bawah sengaja lebih kosong
		local ring = math.sqrt(math.max(0, 1 - up * up))
		local angle = index * 2.39996 + seed
		local reach = 0.8 + Hash.unit(index, seed) * 0.4
		local size = 2 + Hash.unit(index, seed + 9) * 1.5
		piece(
			list,
			"Block",
			Vector3.new(size, size * 0.66, size * 0.86),
			CFrame.new(math.cos(angle) * ring * 3.5 * reach, up * 2.3 * reach, math.sin(angle) * ring * 3.5 * reach)
				* CFrame.Angles(Hash.unit(index, seed + 4) * 3, Hash.unit(index, seed + 5) * 6, Hash.unit(index, seed + 6) * 3)
		)
	end
	return list
end

-- Semak dan rumpun ilalang, tinggi kira-kira 2 stud.
function TreeKit.tuft(blades: number, seed: number): { Piece }
	local list: { Piece } = {}
	piece(list, "Block", Vector3.new(0.3, 0.2, 0.3), CFrame.new(0, 0.1, 0))
	for index = 1, blades do
		local lean = 14 + Hash.unit(index, seed) * 40
		blade(
			list,
			CFrame.Angles(0, index * 2.39996, 0) * CFrame.new(0, 0, -0.12) * CFrame.Angles(math.rad(90 - lean), 0, 0),
			1.3 + Hash.unit(index, seed + 2) * 1.2,
			0.22
		)
	end
	return list
end

-- Batu: kubus-kubus bertumpuk miring, ukuran kira-kira 2 stud.
function TreeKit.rock(seed: number): { Piece }
	local list: { Piece } = {}
	piece(list, "Block", Vector3.new(1.7, 1.1, 1.5), CFrame.new())
	for index = 1, 4 do
		piece(
			list,
			"Block",
			Vector3.new(1.5, 1, 1.3) * (0.7 + Hash.unit(index, seed) * 0.4),
			CFrame.new((Hash.unit(index, seed + 1) - 0.5) * 0.9, (Hash.unit(index, seed + 2) - 0.5) * 0.4, (Hash.unit(index, seed + 3) - 0.5) * 0.8)
				* CFrame.Angles(Hash.unit(index, seed + 4) * 3, Hash.unit(index, seed + 5) * 6, Hash.unit(index, seed + 6) * 3)
		)
	end
	return list
end

-- Semua mesh yang disiapkan server saat mulai.
export type Recipe = { Name: string, Pieces: () -> { Piece }, Material: Enum.Material, Tint: boolean }
local M = Enum.Material
TreeKit.Recipes = {
	{ Name = "PelepahTegak", Pieces = function() return TreeKit.frond(44, 1) end, Material = M.LeafyGrass, Tint = true },
	{ Name = "PelepahLengkung", Pieces = function() return TreeKit.frond(84, 2) end, Material = M.LeafyGrass, Tint = true },
	{ Name = "PelepahRunduk", Pieces = function() return TreeKit.frond(98, 3) end, Material = M.LeafyGrass, Tint = true },
	{ Name = "TajukSedang", Pieces = function() return TreeKit.crown(18, 4, 1) end, Material = M.LeafyGrass, Tint = true },
	{ Name = "TajukJauh", Pieces = function() return TreeKit.crown(14, 3, 2) end, Material = M.LeafyGrass, Tint = true },
	{ Name = "Batang", Pieces = function() return TreeKit.trunk(4, 8) end, Material = M.Wood, Tint = false },
	{ Name = "BatangJauh", Pieces = function() return TreeKit.trunk(2, 5) end, Material = M.Wood, Tint = false },
	{ Name = "TandanMatang", Pieces = function() return TreeKit.bunch(34, rgb(196, 62, 24), rgb(56, 20, 18)) end, Material = M.Pebble, Tint = false },
	{ Name = "TandanMuda", Pieces = function() return TreeKit.bunch(18, rgb(52, 30, 36), rgb(28, 20, 24)) end, Material = M.Pebble, Tint = false },
	{ Name = "TandanWarna", Pieces = function() return TreeKit.bunch(34, rgb(255, 255, 255), rgb(200, 200, 200)) end, Material = M.Pebble, Tint = true },
	{ Name = "Rimbun1", Pieces = function() return TreeKit.canopy(1) end, Material = M.LeafyGrass, Tint = true },
	{ Name = "Rimbun2", Pieces = function() return TreeKit.canopy(2) end, Material = M.LeafyGrass, Tint = true },
	{ Name = "Ilalang", Pieces = function() return TreeKit.tuft(16, 1) end, Material = M.Grass, Tint = true },
	{ Name = "Batu", Pieces = function() return TreeKit.rock(1) end, Material = M.Slate, Tint = true },
} :: { Recipe }

function TreeKit.part(piece: Piece): BasePart
	local part: any
	if piece.Shape == "Wedge" then
		part = Instance.new("WedgePart")
	else
		part = Instance.new("Part")
		part.Shape = if piece.Shape == "Ball" then Enum.PartType.Ball elseif piece.Shape == "Cylinder" then Enum.PartType.Cylinder else Enum.PartType.Block
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Size = piece.Size
	part.CFrame = piece.CFrame
	if piece.Color then
		part.Color = piece.Color
	end
	return part
end

-- Mesh siap pakai bila sudah ada.
function TreeKit.find(name: string): BasePart?
	local folder = game:GetService("ReplicatedStorage"):FindFirstChild(TreeKit.FOLDER)
	return if folder then folder:FindFirstChild(name) :: BasePart? else nil
end

export type Style = { Color: Color3?, Material: Enum.Material?, Shadow: boolean?, Collide: boolean? }

-- Taruh satu mesh dengan pangkalnya di `cframe`, diperbesar `scale` (Vector3 untuk tidak seragam).
-- Mengembalikan nil bila meshnya tidak tersedia.
function TreeKit.place(parent: Instance, name: string, cframe: CFrame, scale: Vector3, style: Style): BasePart?
	local template = TreeKit.find(name)
	if not template then
		return nil
	end
	local part = template:Clone()
	local center = template:GetAttribute("Tengah") :: Vector3
	part.Size = template.Size * scale
	part.CFrame = cframe * CFrame.new(center * scale)
	if style.Color then
		part.Color = style.Color;
		(part :: any).UsePartColor = true
	end
	if style.Material then
		part.Material = style.Material
	end
	part.CastShadow = style.Shadow == true
	part.CanCollide = style.Collide == true
	part.Parent = parent
	return part
end

-- Pengganti tanpa mesh: rakit resep sebagai Part biasa (dipakai dengan resep berdetail rendah).
function TreeKit.assemble(parent: Instance, pieces: { Piece }, cframe: CFrame, scale: number, color: Color3?, material: Enum.Material)
	for _, item in pieces do
		local part = TreeKit.part(item)
		part.Name = "Potongan"
		part.Size = item.Size * scale
		part.CFrame = cframe * CFrame.new(item.CFrame.Position * scale) * item.CFrame.Rotation
		part.Color = color or item.Color or BARK
		part.Material = material
		part.CastShadow = false
		part.Parent = parent
	end
end

return TreeKit
