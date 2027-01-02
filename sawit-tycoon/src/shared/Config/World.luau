--!strict
-- Tata letak desa. Satu sumber untuk server (bangun peta, validasi jarak, rute NPC) dan
-- client (peta, panduan). Permukaan tanah ada di Y = 0. Utara = -Z, timur = +X.

export type PlotDef = { Center: Vector3, Facing: Vector3 }
export type Road = { From: Vector3, To: Vector3, Width: number, Kind: string }
export type Place = { Id: string, Position: Vector3, Icon: string }

local World = {
	MaxPlots = 6,
	PlotWidth = 96,
	PlotDepth = 100,
	SpotColumns = 8,
	SpotRows = 8,
	SpotSpacing = 11,
	Plots = {
		{ Center = Vector3.new(0, 0, -125), Facing = Vector3.new(0, 0, 1) },
		{ Center = Vector3.new(0, 0, 125), Facing = Vector3.new(0, 0, -1) },
		{ Center = Vector3.new(-112, 0, -125), Facing = Vector3.new(0, 0, 1) },
		{ Center = Vector3.new(112, 0, 125), Facing = Vector3.new(0, 0, -1) },
		{ Center = Vector3.new(112, 0, -125), Facing = Vector3.new(0, 0, 1) },
		{ Center = Vector3.new(-112, 0, 125), Facing = Vector3.new(0, 0, -1) },
	} :: { PlotDef },

	-- Tempat jual. Pabrik di seberang sungai membayar lebih mahal, tapi jauh.
	SellPosition = Vector3.new(30, 0, 25),
	MillPosition = Vector3.new(262, 0, -24),
	MillBonus = 0.12,
	ShopPosition = Vector3.new(-28, 0, -24),
	GaragePosition = Vector3.new(97, 0, 24),
	StagePosition = Vector3.new(0, 0, 36),

	-- Tepi dunia yang bisa dijelajahi
	MinX = -232,
	MaxX = 300,
	HalfZ = 190,

	River = { X = 192, Swing = 7, Half = 13, Level = -3.2, Bed = -10 },
	BridgeFrom = 170,
	BridgeTo = 214,

	Roads = {
		{ From = Vector3.new(-236, 0, 0), To = Vector3.new(304, 0, 0), Width = 16, Kind = "Aspal" },
		{ From = Vector3.new(-172, 0, -66), To = Vector3.new(168, 0, -66), Width = 12, Kind = "Tanah" },
		{ From = Vector3.new(-172, 0, 66), To = Vector3.new(168, 0, 66), Width = 12, Kind = "Tanah" },
		{ From = Vector3.new(-56, 0, -66), To = Vector3.new(-56, 0, 66), Width = 10, Kind = "Tanah" },
		{ From = Vector3.new(56, 0, -66), To = Vector3.new(56, 0, 66), Width = 10, Kind = "Tanah" },
		{ From = Vector3.new(-172, 0, -66), To = Vector3.new(-172, 0, 66), Width = 10, Kind = "Tanah" },
		{ From = Vector3.new(262, 0, 0), To = Vector3.new(262, 0, -18), Width = 14, Kind = "Tanah" },
	} :: { Road },

	-- Penanda peta. Id dipakai sebagai kunci teks "place_<Id>".
	Places = {
		{ Id = "Timbangan", Position = Vector3.new(30, 0, 25), Icon = "⚖" },
		{ Id = "Toko", Position = Vector3.new(-28, 0, -24), Icon = "🛒" },
		{ Id = "Balai", Position = Vector3.new(2, 0, -24), Icon = "🏛" },
		{ Id = "Warung", Position = Vector3.new(33, 0, -23), Icon = "☕" },
		{ Id = "Gudang", Position = Vector3.new(-30, 0, 24), Icon = "📦" },
		{ Id = "Lapangan", Position = Vector3.new(0, 0, 30), Icon = "🎪" },
		{ Id = "Bengkel", Position = Vector3.new(97, 0, 24), Icon = "🔧" },
		{ Id = "Pabrik", Position = Vector3.new(262, 0, -24), Icon = "🏭" },
	} :: { Place },
}

-- CFrame kebun: arah depan (-Z lokal) menghadap jalan.
function World.plotCFrame(index: number): CFrame
	local def = World.Plots[index]
	return CFrame.lookAt(def.Center, def.Center + def.Facing)
end

-- Urutan petak dibuka: menyebar dari tengah gerbang, jadi lahan tumbuh sebagai satu bidang
-- yang rapat dan pemain tidak perlu berjalan jauh di awal.
local order: { Vector2 } = {}
for row = 0, World.SpotRows - 1 do
	for column = 0, World.SpotColumns - 1 do
		table.insert(order, Vector2.new(column, row))
	end
end
local middle = (World.SpotColumns - 1) / 2
table.sort(order, function(a: Vector2, b: Vector2): boolean
	local costA, costB = a.Y + math.abs(a.X - middle) * 0.75, b.Y + math.abs(b.X - middle) * 0.75
	if costA ~= costB then
		return costA < costB
	elseif a.Y ~= b.Y then
		return a.Y < b.Y
	end
	return a.X < b.X
end)
World.MaxSpots = #order

function World.spotCFrame(plotIndex: number, spotIndex: number): CFrame
	local cell = order[spotIndex]
	local x = (cell.X - middle) * World.SpotSpacing
	local z = (cell.Y - (World.SpotRows - 1) / 2) * World.SpotSpacing + 5
	return World.plotCFrame(plotIndex) * CFrame.new(x, 0, z)
end

-- Titik berdiri tepat di dalam gerbang.
function World.gateCFrame(plotIndex: number): CFrame
	return World.plotCFrame(plotIndex) * CFrame.new(0, 0, -World.PlotDepth / 2 + 4)
end

-- Tempat kendaraan dimunculkan: di jalan kebun, di depan gerbang.
function World.parkingCFrame(plotIndex: number): CFrame
	return World.plotCFrame(plotIndex) * CFrame.new(13, 0, -World.PlotDepth / 2 - 7) * CFrame.Angles(0, math.rad(90), 0)
end

return World
