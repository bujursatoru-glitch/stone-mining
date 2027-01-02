--!strict
-- Membentuk Terrain dari rumus Ground: tanah, sungai, dan bukit keliling.
-- Dikerjakan per jalur supaya server tidak macet saat mulai.

local Workspace = game:GetService("Workspace")
local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Ground = require(Sawit.Ground)
local World = require(Sawit.Config.World)

local Terrain = {}
local CELL = 4
local LOW, HIGH = -24, 36
local MARGIN = 72

-- Warna tanah Kalimantan: laterit cokelat kemerahan dan hijau lembap. Dibaca juga oleh
-- client untuk menggelapkan tanah saat basah.
Terrain.Colors = {
	Grass = Color3.fromRGB(92, 112, 54),
	LeafyGrass = Color3.fromRGB(88, 96, 48),
	Ground = Color3.fromRGB(122, 86, 58),
	Mud = Color3.fromRGB(104, 72, 48),
	Sand = Color3.fromRGB(168, 142, 104),
	Rock = Color3.fromRGB(104, 98, 90),
} :: { [string]: Color3 }

function Terrain.build()
	local terrain = Workspace.Terrain
	if terrain:GetAttribute("DesaSiap") then
		return
	end
	terrain:Clear()
	for name, color in Terrain.Colors do
		terrain:SetMaterialColor((Enum.Material :: any)[name], color)
	end
	pcall(function()
		terrain.WaterColor = Color3.fromRGB(98, 92, 66)
		terrain.WaterTransparency = 0.35
		terrain.WaterReflectance = 0.45
		terrain.WaterWaveSize = 0.08
		terrain.WaterWaveSpeed = 8
	end)

	local startX = math.floor((World.MinX - MARGIN) / CELL) * CELL
	local endX = math.ceil((World.MaxX + MARGIN) / CELL) * CELL
	local halfZ = math.ceil((World.HalfZ + MARGIN) / CELL) * CELL
	local rows = (HIGH - LOW) / CELL
	local depth = halfZ * 2 / CELL
	local STRIP = 16 -- kolom voxel per jalur
	local air, water, rock = Enum.Material.Air, Enum.Material.Water, Enum.Material.Rock

	for fromX = startX, endX - 1, STRIP * CELL do
		local columns = math.min(STRIP, (endX - fromX) / CELL)
		local materials: { any } = table.create(columns)
		local occupancy: { any } = table.create(columns)
		for ix = 1, columns do
			local matX: { { any } }, occX: { { number } } = {}, {}
			for iy = 1, rows do
				matX[iy] = table.create(depth, air)
				occX[iy] = table.create(depth, 0)
			end
			local x = fromX + (ix - 0.5) * CELL
			for iz = 1, depth do
				local z = -halfZ + (iz - 0.5) * CELL
				local height = Ground.height(x, z)
				local surface = (Enum.Material :: any)[Ground.material(x, z)]
				if height > 20 then
					surface = Enum.Material.LeafyGrass
				end
				for iy = 1, rows do
					local bottom = LOW + (iy - 1) * CELL
					local fill = math.clamp((height - bottom) / CELL, 0, 1)
					if fill > 0 then
						matX[iy][iz] = if bottom < height - CELL * 2.5 then rock else surface
						occX[iy][iz] = fill
					elseif bottom < World.River.Level and math.abs(x - Ground.riverX(z)) < World.River.Half + 8 then
						matX[iy][iz] = water
						occX[iy][iz] = math.clamp((World.River.Level - bottom) / CELL, 0, 1)
					end
				end
			end
			materials[ix], occupancy[ix] = matX, occX
		end
		terrain:WriteVoxels(
			Region3.new(Vector3.new(fromX, LOW, -halfZ), Vector3.new(fromX + columns * CELL, HIGH, halfZ)),
			CELL,
			materials,
			occupancy
		)
		task.wait()
	end
	terrain:SetAttribute("DesaSiap", true)
end

return Terrain
