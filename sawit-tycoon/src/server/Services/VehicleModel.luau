--!strict
-- Merakit kendaraan dari Part dengan bahan cat, karet, logam, dan kaca.
-- Sumbu: depan = -Z. Semua badan dilas ke "Sasis"; roda memakai Weld yang C0-nya diputar
-- di tiap client, jadi tidak ada lalu lintas jaringan untuk putaran roda.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Build = require(Sawit.Build)
local Vehicles = require(Sawit.Config.Vehicles)

local VehicleModel = {}
local M = Enum.Material
local rgb = Color3.fromRGB
local BLACK, CHROME, GLASS = rgb(24, 24, 26), rgb(176, 180, 186), rgb(66, 84, 92)
local RUBBER = { Material = M.Rubber, Collide = false }
local STEEL = { Material = M.Metal, Collide = false }
local PAINT = { Material = M.Metal, Collide = false, Reflectance = 0.06 }
local PANE = { Material = M.Glass, Collide = false, Transparency = 0.45, Reflectance = 0.12 }
local LAMP = { Material = M.Glass, Collide = false }

type Add = (string, Vector3, CFrame, Color3, any?) -> BasePart

local function lamps(add: Add, body: Model, x: number, y: number, front: number, back: number)
	for side = -1, 1, 2 do
		local head = add("Lampu", Vector3.new(0.7, 0.55, 0.15), CFrame.new(side * x, y, front), rgb(255, 246, 220), LAMP)
		local light = Instance.new("SpotLight")
		light.Name = "Sorot"
		light.Face = Enum.NormalId.Front
		light.Angle = 62
		light.Range = 46
		light.Brightness = 2.4
		light.Color = rgb(255, 238, 200)
		light.Enabled = false
		light.Shadows = false
		light.Parent = head
		add("LampuRem", Vector3.new(0.6, 0.5, 0.12), CFrame.new(side * x, y, back), rgb(140, 20, 18), LAMP)
	end
end

local function load(body: Model, sasis: BasePart, slots: { Vector3 }, size: number)
	for index, position in slots do
		local fruit = Build.ball(body, "Muatan" .. index, size, sasis.CFrame * CFrame.new(position), if index % 3 == 0 then rgb(196, 84, 24) else rgb(128, 34, 20), { Material = M.Pebble, Collide = false, Transparency = 1 })
		Build.weld(sasis, fruit)
	end
end

local bodies: { [string]: (Model, BasePart, Add) -> () } = {
	Motor = function(body, sasis, add)
		local red = rgb(168, 26, 24)
		add("Rangka", Vector3.new(0.5, 0.5, 2.6), CFrame.new(0, 0.1, 0), BLACK, STEEL)
		add("Mesin", Vector3.new(0.8, 0.75, 1), CFrame.new(0, -0.35, 0.1), rgb(92, 94, 98), { Material = M.DiamondPlate, Collide = false })
		add("Tangki", Vector3.new(0.72, 0.62, 1.3), CFrame.new(0, 0.66, -0.55) * CFrame.Angles(math.rad(-8), 0, 0), red, PAINT)
		add("Jok", Vector3.new(0.78, 0.26, 2), CFrame.new(0, 0.86, 0.95), rgb(34, 28, 26), { Material = M.Leather, Collide = false })
		add("Buntut", Vector3.new(0.56, 0.34, 0.9), CFrame.new(0, 0.66, 2.05) * CFrame.Angles(math.rad(14), 0, 0), red, PAINT)
		add("Tameng", Vector3.new(0.9, 1.2, 0.14), CFrame.new(0, 0.5, -1.35) * CFrame.Angles(math.rad(-20), 0, 0), red, PAINT)
		add("Setang", Vector3.new(2, 0.12, 0.12), CFrame.new(0, 1.42, -1.2), CHROME, STEEL)
		for side = -1, 1, 2 do
			add("Gagang", Vector3.new(0.4, 0.17, 0.17), CFrame.new(side * 0.98, 1.42, -1.2), BLACK, RUBBER)
			add("Garpu", Vector3.new(0.13, 2, 0.13), CFrame.new(side * 0.3, 0.1, -1.72) * CFrame.Angles(math.rad(-22), 0, 0), CHROME, STEEL)
			add("Peredam", Vector3.new(0.14, 1.2, 0.14), CFrame.new(side * 0.34, 0, 1.75) * CFrame.Angles(math.rad(22), 0, 0), CHROME, STEEL)
			add("Spion", Vector3.new(0.34, 0.24, 0.07), CFrame.new(side * 0.72, 1.82, -1.15), BLACK, STEEL)
			add("Pijakan", Vector3.new(0.5, 0.1, 0.16), CFrame.new(side * 0.6, -0.55, 0.35), BLACK, RUBBER)
		end
		add("SpatborDepan", Vector3.new(0.5, 0.1, 1.5), CFrame.new(0, 0.42, -2), red, PAINT)
		add("Knalpot", Vector3.new(0.26, 0.26, 1.7), CFrame.new(0.5, -0.5, 1.3) * CFrame.Angles(math.rad(6), 0, 0), CHROME, STEEL)
		add("Keranjang", Vector3.new(1.9, 0.8, 0.9), CFrame.new(0, 0.85, 2.35), rgb(150, 108, 60), { Material = M.Fabric, Collide = false })
		add("Plat", Vector3.new(0.7, 0.3, 0.05), CFrame.new(0, 0.35, 2.85), rgb(240, 240, 236), STEEL)
		lamps(add, body, 0.001, 1, -1.62, 2.55)
		load(body, sasis, { Vector3.new(-0.5, 1.35, 2.35), Vector3.new(0.45, 1.35, 2.35) }, 0.8)
	end,
	Traktor = function(body, sasis, add)
		local red = rgb(170, 30, 24)
		add("Kap", Vector3.new(2.1, 1.7, 3.8), CFrame.new(0, 1, -2.5), red, PAINT)
		add("KapAtas", Vector3.new(1.7, 0.3, 3.7), CFrame.new(0, 1.98, -2.5), red:Lerp(Color3.new(), 0.12), PAINT)
		add("Gril", Vector3.new(1.7, 1.3, 0.14), CFrame.new(0, 1, -4.42), rgb(38, 38, 40), { Material = M.DiamondPlate, Collide = false })
		add("Cerobong", Vector3.new(0.26, 2.2, 0.26), CFrame.new(0.55, 3, -3.1), rgb(52, 50, 48), { Material = M.CorrodedMetal, Collide = false })
		add("Lantai", Vector3.new(3, 0.2, 2.6), CFrame.new(0, 0.3, 1.1), rgb(60, 60, 62), { Material = M.DiamondPlate, Collide = false })
		add("Dasbor", Vector3.new(1.7, 0.9, 0.3), CFrame.new(0, 2.3, -0.5) * CFrame.Angles(math.rad(-16), 0, 0), rgb(42, 42, 44), STEEL)
		add("Kemudi", Vector3.new(1.2, 0.12, 1.2), CFrame.new(0, 2.95, 0) * CFrame.Angles(math.rad(-58), 0, 0), BLACK, RUBBER)
		add("Jok", Vector3.new(1.5, 0.32, 1.4), CFrame.new(0, 1.95, 2), rgb(36, 30, 28), { Material = M.Leather, Collide = false })
		add("Sandaran", Vector3.new(1.5, 1.2, 0.26), CFrame.new(0, 2.6, 2.72) * CFrame.Angles(math.rad(8), 0, 0), rgb(36, 30, 28), { Material = M.Leather, Collide = false })
		for side = -1, 1, 2 do
			add("Spatbor", Vector3.new(1.3, 0.16, 3.4), CFrame.new(side * 2.45, 2, 3), red, PAINT)
			add("SpatborDepan", Vector3.new(1.3, 1.1, 0.16), CFrame.new(side * 2.45, 1.5, 1.35) * CFrame.Angles(math.rad(-24), 0, 0), red, PAINT)
			for depth = 0, 1 do
				add("Tiang", Vector3.new(0.18, 4, 0.18), CFrame.new(side * 1.75, 3.9, 0.1 + depth * 3.3), rgb(40, 40, 42), STEEL)
			end
		end
		add("Atap", Vector3.new(4.2, 0.2, 4.2), CFrame.new(0, 5.95, 1.7), rgb(216, 210, 196), PAINT)
		add("Gandengan", Vector3.new(0.5, 0.3, 1.2), CFrame.new(0, -0.1, 4.7), rgb(50, 50, 52), STEEL)
		-- Bak belakang kecil untuk tandan
		add("Bak", Vector3.new(4.2, 0.2, 2.6), CFrame.new(0, 0.8, 6.2), rgb(120, 88, 54), { Material = M.WoodPlanks, Collide = false })
		for side = -1, 1, 2 do
			add("SisiBak", Vector3.new(0.16, 1, 2.6), CFrame.new(side * 2.05, 1.35, 6.2), rgb(120, 88, 54), { Material = M.WoodPlanks, Collide = false })
			add("UjungBak", Vector3.new(4.2, 1, 0.16), CFrame.new(0, 1.35, 6.2 + side * 1.25), rgb(120, 88, 54), { Material = M.WoodPlanks, Collide = false })
		end
		lamps(add, body, 0.62, 1.55, -4.5, 7.55)
		load(body, sasis, { Vector3.new(-1.2, 1.6, 5.8), Vector3.new(0, 1.7, 6.5), Vector3.new(1.2, 1.6, 5.8), Vector3.new(-0.6, 2.4, 6.2), Vector3.new(0.7, 2.4, 6.1) }, 1.4)
	end,
	Pikap = function(body, sasis, add)
		local paint = rgb(206, 208, 206)
		add("Lantai", Vector3.new(5.6, 0.5, 13.6), CFrame.new(0, -0.5, 0), rgb(44, 44, 46), STEEL)
		add("Moncong", Vector3.new(5.7, 1.5, 3.4), CFrame.new(0, 0.5, -5.1), paint, PAINT)
		add("Kap", Vector3.new(5.4, 0.22, 3.2), CFrame.new(0, 1.34, -5) * CFrame.Angles(math.rad(-3), 0, 0), paint, PAINT)
		add("Gril", Vector3.new(3.6, 0.7, 0.12), CFrame.new(0, 0.55, -6.84), rgb(30, 30, 32), { Material = M.DiamondPlate, Collide = false })
		add("Bemper", Vector3.new(5.9, 0.6, 0.5), CFrame.new(0, -0.35, -6.9), rgb(52, 52, 54), STEEL)
		add("BemperBelakang", Vector3.new(5.9, 0.5, 0.4), CFrame.new(0, -0.35, 6.9), rgb(52, 52, 54), STEEL)
		add("KacaDepan", Vector3.new(5.1, 1.9, 0.1), CFrame.new(0, 2.25, -3) * CFrame.Angles(math.rad(-34), 0, 0), GLASS, PANE)
		add("KacaBelakang", Vector3.new(5, 1.4, 0.1), CFrame.new(0, 2.35, 0.55), GLASS, PANE)
		add("Atap", Vector3.new(5.4, 0.2, 3.1), CFrame.new(0, 3.2, -0.95), paint, PAINT)
		for side = -1, 1, 2 do
			add("Pintu", Vector3.new(0.2, 1.5, 3.9), CFrame.new(side * 2.75, 0.5, -1.3), paint, PAINT)
			add("KacaSamping", Vector3.new(0.08, 1.3, 2.9), CFrame.new(side * 2.7, 2.1, -0.95), GLASS, PANE)
			add("Gagang", Vector3.new(0.08, 0.1, 0.5), CFrame.new(side * 2.88, 0.85, 0.2), CHROME, STEEL)
			add("Spion", Vector3.new(0.5, 0.42, 0.14), CFrame.new(side * 3.15, 1.55, -2.5), BLACK, STEEL)
			add("Tiang", Vector3.new(0.2, 1.9, 0.2), CFrame.new(side * 2.6, 2.2, 0.5), paint, PAINT)
			add("SisiBak", Vector3.new(0.2, 1.4, 6), CFrame.new(side * 2.75, 0.45, 3.7), paint, PAINT)
			add("LisRoda", Vector3.new(0.26, 0.24, 3.4), CFrame.new(side * 2.86, 0.72, 4.4), rgb(44, 44, 46), STEEL)
			add("JokDepan", Vector3.new(1.7, 0.4, 1.7), CFrame.new(side * 1.35, 0.45, -1.1), rgb(40, 38, 40), { Material = M.Fabric, Collide = false })
			add("Sandaran", Vector3.new(1.7, 1.6, 0.3), CFrame.new(side * 1.35, 1.35, -0.2) * CFrame.Angles(math.rad(8), 0, 0), rgb(40, 38, 40), { Material = M.Fabric, Collide = false })
		end
		add("DindingKabin", Vector3.new(5.5, 1.5, 0.2), CFrame.new(0, 0.9, 0.62), paint, PAINT)
		add("LantaiBak", Vector3.new(5.3, 0.16, 6), CFrame.new(0, -0.1, 3.7), rgb(60, 60, 62), { Material = M.DiamondPlate, Collide = false })
		add("PintuBak", Vector3.new(5.6, 1.4, 0.2), CFrame.new(0, 0.45, 6.65), paint, PAINT)
		add("Dasbor", Vector3.new(5, 0.6, 0.8), CFrame.new(0, 1.25, -2.9), rgb(36, 36, 38), STEEL)
		add("Kemudi", Vector3.new(1.15, 0.12, 1.15), CFrame.new(-1.35, 1.5, -2.35) * CFrame.Angles(math.rad(-62), 0, 0), BLACK, RUBBER)
		add("Plat", Vector3.new(1.3, 0.4, 0.05), CFrame.new(0, 0, 7.12), rgb(240, 240, 236), STEEL)
		lamps(add, body, 2.25, 0.75, -6.86, 6.78)
		local slots = {}
		for index = 0, 8 do
			table.insert(slots, Vector3.new((index % 3 - 1) * 1.55, 0.6 + math.floor(index / 6) * 1, 1.9 + (math.floor(index / 3) % 3) * 1.7))
		end
		load(body, sasis, slots, 1.5)
	end,
	Truk = function(body, sasis, add)
		local paint = rgb(198, 142, 30)
		local wood = { Material = M.WoodPlanks, Collide = false }
		add("Rangka", Vector3.new(2.6, 0.6, 19.6), CFrame.new(0, -0.7, 0), rgb(40, 40, 42), STEEL)
		add("Kabin", Vector3.new(7, 2.2, 4.6), CFrame.new(0, 0.9, -7.4), paint, PAINT)
		add("KabinAtas", Vector3.new(6.8, 0.24, 4.3), CFrame.new(0, 4.5, -7.2), paint, PAINT)
		add("KacaDepan", Vector3.new(6.3, 2.2, 0.1), CFrame.new(0, 3.2, -9.45) * CFrame.Angles(math.rad(-10), 0, 0), GLASS, PANE)
		add("DindingKabin", Vector3.new(6.8, 2.4, 0.2), CFrame.new(0, 3.2, -5.1), paint, PAINT)
		add("Gril", Vector3.new(4.6, 1, 0.14), CFrame.new(0, 0.8, -9.76), rgb(30, 30, 32), { Material = M.DiamondPlate, Collide = false })
		add("Bemper", Vector3.new(7.3, 0.8, 0.6), CFrame.new(0, -0.45, -9.8), rgb(60, 60, 62), STEEL)
		for side = -1, 1, 2 do
			add("KacaSamping", Vector3.new(0.08, 1.7, 2.9), CFrame.new(side * 3.42, 3.1, -7.3), GLASS, PANE)
			add("Tiang", Vector3.new(0.22, 2.5, 0.22), CFrame.new(side * 3.3, 3.2, -9.2) * CFrame.Angles(math.rad(-10), 0, 0), paint, PAINT)
			add("TiangBelakang", Vector3.new(0.22, 2.5, 0.6), CFrame.new(side * 3.3, 3.2, -5.4), paint, PAINT)
			add("Spion", Vector3.new(0.3, 1, 0.5), CFrame.new(side * 3.95, 3, -9.1), BLACK, STEEL)
			add("Tangga", Vector3.new(0.5, 0.14, 1.5), CFrame.new(side * 3.5, -0.9, -7.2), rgb(60, 60, 62), { Material = M.DiamondPlate, Collide = false })
			add("TangkiSolar", Vector3.new(1.2, 1, 2), CFrame.new(side * 2.4, -0.9, -2.6), rgb(90, 92, 96), STEEL)
			for rail = 0, 2 do
				add("SisiBak", Vector3.new(0.18, 0.75, 14), CFrame.new(side * 3.7, 1.1 + rail * 0.95, 2.4), if rail == 1 then rgb(60, 104, 66) else rgb(140, 100, 58), wood)
			end
			for post = 0, 4 do
				add("TiangBak", Vector3.new(0.24, 3.2, 0.3), CFrame.new(side * 3.84, 1.9, -4.4 + post * 3.4), rgb(92, 64, 38), { Material = M.Wood, Collide = false })
			end
			add("JokDepan", Vector3.new(2, 0.4, 1.8), CFrame.new(side * 1.7, 1.4, -6.6), rgb(40, 38, 40), { Material = M.Fabric, Collide = false })
		end
		add("LantaiBak", Vector3.new(7.4, 0.3, 14.2), CFrame.new(0, 0.5, 2.4), rgb(122, 88, 52), wood)
		for rail = 0, 2 do
			add("PintuBak", Vector3.new(7.4, 0.75, 0.18), CFrame.new(0, 1.1 + rail * 0.95, 9.4), rgb(140, 100, 58), wood)
			add("DepanBak", Vector3.new(7.4, 0.75, 0.18), CFrame.new(0, 1.1 + rail * 0.95, -4.6), rgb(140, 100, 58), wood)
		end
		add("Dasbor", Vector3.new(6.2, 0.6, 0.9), CFrame.new(0, 2.1, -8.9), rgb(36, 36, 38), STEEL)
		add("Kemudi", Vector3.new(1.4, 0.12, 1.4), CFrame.new(-1.7, 2.5, -8.2) * CFrame.Angles(math.rad(-44), 0, 0), BLACK, RUBBER)
		add("Plat", Vector3.new(1.4, 0.45, 0.05), CFrame.new(0, -0.1, 9.9), rgb(240, 240, 236), STEEL)
		lamps(add, body, 2.9, 0.75, -9.78, 9.55)
		local slots = {}
		for index = 0, 17 do
			table.insert(slots, Vector3.new((index % 3 - 1) * 2.1, 1.5 + math.floor(index / 12) * 1.5, -3 + (math.floor(index / 3) % 4) * 3.4))
		end
		load(body, sasis, slots, 2.1)
	end,
}

function VehicleModel.build(id: string, cframe: CFrame): Model
	local def = Vehicles[id]
	local model = Build.model(nil, "Kendaraan_" .. id)
	local sasis = Build.block(model, "Sasis", def.Size, cframe, BLACK, { Transparency = 1, Shadow = false })
	sasis.CustomPhysicalProperties = PhysicalProperties.new(math.clamp(def.Mass / (def.Size.X * def.Size.Y * def.Size.Z), 0.01, 100), 0.3, 0)
	model.PrimaryPart = sasis
	local function add(name: string, size: Vector3, offset: CFrame, color: Color3, look: any?): BasePart
		local part = Build.block(model, name, size, cframe * offset, color, look or PAINT)
		Build.weld(sasis, part)
		return part
	end
	bodies[id](model, sasis, add)

	-- Roda: motor hanya menampilkan dua roda di tengah walau fisikanya memakai empat titik
	for index, wheel in def.Wheels do
		if def.Lean and index % 2 == 0 then
			continue
		end
		local offset = if def.Lean then Vector3.new(0, wheel.Offset.Y, wheel.Offset.Z) else wheel.Offset
		local radius = def.WheelRadius
		local width = if def.Lean then 0.42 elseif id == "Traktor" then 1.1 elseif id == "Truk" then 1.1 else 0.95
		local tire = Build.wheel(model, "Roda" .. index, width, radius * 2, cframe * CFrame.new(offset), rgb(30, 29, 28), RUBBER)
		tire.Anchored = false
		tire.Massless = true
		tire:SetAttribute("Roda", index)
		local weld = Instance.new("Weld")
		weld.Name = "As"
		weld.Part0 = sasis
		weld.Part1 = tire
		weld.C0 = CFrame.new(offset)
		weld.Parent = tire
		for layer = 1, 2 do
			local hub = Build.wheel(model, "Velg", width + 0.06 * layer, radius * (if layer == 1 then 1.2 else 0.5), tire.CFrame, if layer == 1 then (if id == "Traktor" then rgb(214, 176, 60) else rgb(150, 152, 156)) else rgb(70, 70, 74), STEEL)
			Build.weld(tire, hub)
		end
		for spoke = 0, 2 do
			local bar = Build.block(model, "Jari", Vector3.new(width + 0.09, radius * 1.1, 0.16), tire.CFrame * CFrame.Angles(spoke * math.pi / 3, 0, 0), rgb(96, 98, 102), STEEL)
			Build.weld(tire, bar)
		end
	end

	-- Kursi
	for index, position in def.Seats do
		local seat: any = Instance.new(if index == 1 then "VehicleSeat" else "Seat")
		seat.Name = if index == 1 then "KursiSupir" else "KursiPenumpang"
		seat.Size = Vector3.new(1.2, 0.3, 1.2)
		seat.CFrame = cframe * CFrame.new(position)
		seat.Transparency = 1
		seat.CanCollide = false
		seat.CanTouch = false -- hanya lewat tombol Naik
		seat.CanQuery = false
		if index == 1 then
			seat.HeadsUpDisplay = false
			seat.MaxSpeed = 0
			seat.Torque = 0
			seat.TurnSpeed = 0
		end
		seat.Parent = model
		Build.weld(sasis, seat)
	end

	-- Titik debu dan asap yang dipakai client
	for side = -1, 1, 2 do
		local dust = Instance.new("Attachment")
		dust.Name = "Debu"
		dust.Position = def.Wheels[#def.Wheels].Offset * Vector3.new(side, 1, 1) - Vector3.new(0, def.WheelRadius + def.Travel * 0.5, 0)
		dust.Parent = sasis
	end
	return model
end

return VehicleModel
