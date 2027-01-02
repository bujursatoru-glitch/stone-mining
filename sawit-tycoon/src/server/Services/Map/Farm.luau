--!strict
-- Kebun pemain: pagar, gerbang, papan nama, gubuk, tong air, dan petak tanam.

local CollectionService = game:GetService("CollectionService")
local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Build = require(Sawit.Build)
local Hash = require(Sawit.Hash)
local Strings = require(Sawit.Strings)
local World = require(Sawit.Config.World)
local Props = require(script.Parent.Props)

local Farm = {}
local M = Enum.Material
local C = Props.Color
local rgb = Color3.fromRGB

local function hut(parent: Instance, base: CFrame)
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			Build.pole(parent, "Tiang", 6.6, 0.45, base * CFrame.new(x * 3.4, 0, z * 2.6), C.WoodDark, Props.WOOD)
		end
	end
	Build.block(parent, "Bale", Vector3.new(7.4, 0.3, 5.8), base * CFrame.new(0, 1.7, 0), C.Bamboo, Props.PLANK)
	Build.block(parent, "Sandaran", Vector3.new(7.2, 2, 0.2), base * CFrame.new(0, 2.9, 2.6), C.Bamboo, Props.PLANK)
	Props.gable(parent, base * CFrame.new(0, 6.6, 0), 7.4, 6, 2.4, 1, rgb(134, 110, 70), M.Fabric)
	Props.lamp(parent, base * CFrame.new(0, 6, -2), Vector3.new(0.5, 0.5, 0.5), 20)
	Props.sackPile(parent, base * CFrame.new(5.6, 0, 0.6) * CFrame.Angles(0, math.pi / 2, 0), 2, 2, rgb(176, 158, 120))
	Build.pole(parent, "TongAir", 3, 2.4, base * CFrame.new(-5.6, 0, 0), rgb(50, 88, 128), { Material = M.Plastic })
	Build.pole(parent, "Air", 0.08, 2.1, base * CFrame.new(-5.6, 2.96, 0), rgb(70, 104, 112), { Material = M.Glass, Collide = false, Shadow = false, Reflectance = 0.2 })
end

function Farm.build(map: Instance, index: number)
	local plot = Build.model(map, "Kebun" .. index)
	-- Petak dan papan nama selalu ada di client walau StreamingEnabled aktif
	plot.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local base = World.plotCFrame(index)
	local halfW, halfD = World.PlotWidth / 2, World.PlotDepth / 2

	local function at(x: number, z: number): Vector3
		return (base * CFrame.new(x, 0, z)).Position
	end
	local GATE = 9
	Props.fence(plot, at(-halfW, -halfD), at(-GATE, -halfD), 8)
	Props.fence(plot, at(GATE, -halfD), at(halfW, -halfD), 8)
	Props.fence(plot, at(-halfW, -halfD), at(-halfW, halfD), 10)
	Props.fence(plot, at(halfW, -halfD), at(halfW, halfD), 10)
	Props.fence(plot, at(-halfW, halfD), at(halfW, halfD), 12)
	-- Gerbang kayu
	for side = -1, 1, 2 do
		Build.block(plot, "TiangGerbang", Vector3.new(1.1, 8.6, 1.1), base * CFrame.new(side * GATE, 4.2, -halfD), C.WoodDark, Props.WOOD)
		Props.lamp(plot, base * CFrame.new(side * GATE, 8.9, -halfD), Vector3.new(0.7, 0.7, 0.7), 18)
	end
	Build.block(plot, "BalokGerbang", Vector3.new(GATE * 2 + 3, 0.7, 0.8), base * CFrame.new(0, 8.2, -halfD), C.Wood, Props.WOOD)
	local board = Build.block(plot, "PapanNama", Vector3.new(12, 2.4, 0.35), base * CFrame.new(0, 6.5, -halfD - 0.1), C.Wood, Props.PLANK)
	for face, normal in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local label = Build.sign(board, Strings.get("id", "signPlotFree"), rgb(250, 238, 206), normal)
		if face == 1 then
			label:SetAttribute("Plot", index)
			CollectionService:AddTag(label, "SawitPlotSign")
		else
			label.Text = `NO. {index}`
		end
	end
	hut(plot, base * CFrame.new(halfW - 8, 0, -halfD + 6.5) * CFrame.Angles(0, math.pi, 0))

	-- Petak tanam: piringan tanah gembur
	for spot = 1, World.MaxSpots do
		local size = 6.3 + Hash.unit(spot, index + 70) * 0.6
		local disc = Build.pole(plot, "Petak", 0.3, size, World.spotCFrame(index, spot) * CFrame.new(0, -0.17, 0) * CFrame.Angles(0, spot, 0), rgb(106, 72, 48):Lerp(rgb(84, 58, 42), Hash.unit(spot, index)), { Material = M.Ground, Collide = false, Shadow = false })
		disc.Transparency = 1
		disc.CanQuery = false
		disc:SetAttribute("Plot", index)
		disc:SetAttribute("Spot", spot)
		disc:SetAttribute("Unlocked", false)
		CollectionService:AddTag(disc, "SawitSpot")
	end
end

return Farm
