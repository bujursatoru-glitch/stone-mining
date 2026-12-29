--!strict
-- Tata letak dunia. Dipakai server (bangun peta, validasi jarak) dan client (panduan).

export type PlotDef = { Center: Vector3, Facing: Vector3 }

local World = {
	MaxPlots = 6,
	PlotWidth = 66,
	PlotDepth = 58,
	SpotColumns = 6,
	SpotRows = 5,
	SpotSpacing = 10,
	-- Permukaan tanah ada di Y = 0
	Plots = {
		{ Center = Vector3.new(0, 0, -78), Facing = Vector3.new(0, 0, 1) },
		{ Center = Vector3.new(0, 0, 78), Facing = Vector3.new(0, 0, -1) },
		{ Center = Vector3.new(-84, 0, -62), Facing = Vector3.new(0, 0, 1) },
		{ Center = Vector3.new(84, 0, 62), Facing = Vector3.new(0, 0, -1) },
		{ Center = Vector3.new(84, 0, -62), Facing = Vector3.new(0, 0, 1) },
		{ Center = Vector3.new(-84, 0, 62), Facing = Vector3.new(0, 0, -1) },
	} :: { PlotDef },
	SellPosition = Vector3.new(22, 0, 0),
	ShopPosition = Vector3.new(-24, 0, -2),
	SpawnPosition = Vector3.new(0, 1, 6),
	-- Batas jelajah pemain
	HalfWidth = 150,
	HalfDepth = 132,
}

-- CFrame petak: arah depan (-Z lokal) menghadap jalan.
function World.plotCFrame(index: number): CFrame
	local def = World.Plots[index]
	return CFrame.lookAt(def.Center, def.Center + def.Facing)
end

-- Petak 1..30, baris pertama paling dekat gerbang.
function World.spotCFrame(plotIndex: number, spotIndex: number): CFrame
	local col = (spotIndex - 1) % World.SpotColumns
	local row = math.floor((spotIndex - 1) / World.SpotColumns)
	local x = (col - (World.SpotColumns - 1) / 2) * World.SpotSpacing
	local z = (row - (World.SpotRows - 1) / 2) * World.SpotSpacing + 1
	return World.plotCFrame(plotIndex) * CFrame.new(x, 0, z)
end

-- Titik berdiri tepat di dalam gerbang.
function World.gateCFrame(plotIndex: number): CFrame
	return World.plotCFrame(plotIndex) * CFrame.new(0, 0, -World.PlotDepth / 2 + 3)
end

return World
