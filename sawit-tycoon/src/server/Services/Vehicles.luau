--!strict
-- Kendaraan milik pemain: dipanggil ke jalan terdekat, dinaiki, diparkir, disimpan.
-- Saat dikemudikan, fisikanya dihitung client pengemudi (pemilik jaringan); saat parkir,
-- sasis dijangkar sehingga tidak memakai fisika sama sekali.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Economy = require(Sawit.Config.Economy)
local Config = require(Sawit.Config.Vehicles)
local World = require(Sawit.Config.World)
local Formula = require(Sawit.Formula)
local Ground = require(Sawit.Ground)
local VehicleMath = require(Sawit.VehicleMath)

local DataService = require(script.Parent.DataService)
local Inventory = require(script.Parent.Inventory)
local Net = require(script.Parent.Net)
local Security = require(script.Parent.Security)
local Signals = require(script.Parent.Signals)
local State = require(script.Parent.State)
local VehicleModel = require(script.Parent.VehicleModel)

type Active = { Id: string, Model: Model, Body: BasePart, Seat: VehicleSeat, Tipped: number }

local Vehicles = {}
local CARGO_RANGE = 75
local active: { [Player]: Active } = {}
local folder: Folder

-- Turunkan kendaraan rata di atas tanah dan hentikan total.
local function park(entry: Active)
	local body = entry.Body
	local position = body.Position
	local look = body.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then
		look = Vector3.zAxis
	end
	body.AssemblyLinearVelocity = Vector3.zero
	body.AssemblyAngularVelocity = Vector3.zero
	body.Anchored = true
	local height = math.max(Ground.height(position.X, position.Z), 0)
	local target = Vector3.new(position.X, height + VehicleMath.rideHeight(entry.Id) + 0.05, position.Z)
	entry.Model:PivotTo(CFrame.lookAt(target, target + look.Unit))
	entry.Tipped = 0
end

-- Titik terdekat di jalan, menghadap searah jalan, di lajur kiri, dan belum dipakai kendaraan lain.
function Vehicles.roadSpot(position: Vector3): CFrame
	local best, bestDistance = Vector3.zero, math.huge
	local along, spanFrom, spanTo = Vector3.xAxis, World.Roads[1].From, World.Roads[1].To
	for _, road in World.Roads do
		local line = road.To - road.From
		local t = math.clamp((position - road.From):Dot(line) / line:Dot(line), 0.03, 0.97)
		local point = road.From + line * t
		local distance = ((point - position) * Vector3.new(1, 0, 1)).Magnitude
		-- Jangan menaruh kendaraan di atas jembatan
		if distance < bestDistance and not (point.X > World.BridgeFrom - 8 and point.X < World.BridgeTo + 8) then
			best, bestDistance = point, distance
			along, spanFrom, spanTo = line.Unit, road.From, road.To
		end
	end
	local length = (spanTo - spanFrom).Magnitude
	local start = (best - spanFrom):Dot(along)
	for step = 0, 12 do
		local shift = math.ceil(step / 2) * 22 * (if step % 2 == 0 then 1 else -1)
		local reach = start + shift
		if reach < 6 or reach > length - 6 then
			continue
		end
		local point = spanFrom + along * reach
		local free = true
		for _, entry in active do
			if ((entry.Body.Position - point) * Vector3.new(1, 0, 1)).Magnitude < 20 then
				free = false
				break
			end
		end
		if free then
			return CFrame.lookAt(point, point + along)
		end
	end
	return CFrame.lookAt(best, best + along)
end

function Vehicles.store(player: Player)
	local entry = active[player]
	if entry then
		active[player] = nil
		entry.Model:Destroy()
		State.setExtra(player, "Driving", false)
		State.setExtra(player, "Cargo", 0)
	end
end

local function onOccupant(player: Player, entry: Active)
	local humanoid = entry.Seat.Occupant
	if humanoid then
		entry.Body.Anchored = false
		-- VehicleSeat biasanya sudah menyerahkan kendali; ditegaskan di sini
		pcall(function()
			entry.Body:SetNetworkOwner(Players:GetPlayerFromCharacter(humanoid.Parent :: Model))
		end)
		entry.Model:SetAttribute("Jalan", true)
	else
		entry.Model:SetAttribute("Jalan", false)
		pcall(function()
			entry.Body:SetNetworkOwner(nil)
		end)
		park(entry)
		-- Turun di sisi kiri, bukan di dalam badan kendaraan
		local character = player.Character
		if character and Security.position(player) then
			local side = Config[entry.Id].Size.X / 2 + 2.6
			task.defer(function()
				if character.Parent and entry.Model.Parent then
					character:PivotTo(entry.Body.CFrame * CFrame.new(-side, 1.6, 0))
				end
			end)
		end
	end
end

local function spawnVehicle(player: Player, id: any)
	local data = DataService.get(player)
	local position = Security.position(player)
	if not data or not position or not Security.isId(id, Config) then
		return
	end
	if not data.Vehicles[id] then
		Net.deny(player, "NoVehicle")
		return
	end
	Vehicles.store(player)
	local spot = Vehicles.roadSpot(position)
	local model = VehicleModel.build(id, spot * CFrame.new(0, VehicleMath.rideHeight(id) + 0.05, 0))
	model:SetAttribute("Pemilik", player.UserId)
	model:SetAttribute("Jenis", id)
	model:SetAttribute("Jalan", false)
	local body = model.PrimaryPart :: BasePart
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = "Kendaraan"
		end
	end
	body.Anchored = true
	local entry: Active = { Id = id, Model = model, Body = body, Seat = model:FindFirstChild("KursiSupir") :: VehicleSeat, Tipped = 0 }
	active[player] = entry
	model.Parent = folder
	game:GetService("CollectionService"):AddTag(model, "SawitKendaraan")
	entry.Seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		if active[player] == entry then
			onOccupant(player, entry)
		end
	end)
	Vehicles.refreshCargo(player)
	Net.sendEvent(player, "VehicleHere", { Id = id, Position = { spot.X, spot.Y, spot.Z } })
end

-- Naik: pemilik ke kursi supir, teman ke kursi penumpang yang kosong.
local function enter(player: Player, ownerId: any)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Sit or type(ownerId) ~= "number" then
		return
	end
	for owner, entry in active do
		if owner.UserId ~= ownerId then
			continue
		end
		if not Security.near(player, entry.Body.Position, Economy.DriveRange + Config[entry.Id].Size.Z / 2) then
			Net.deny(player, "Far")
			return
		end
		if owner == player and not entry.Seat.Occupant then
			entry.Seat:Sit(humanoid)
			return
		end
		for _, seat in entry.Model:GetChildren() do
			if seat:IsA("Seat") and not seat.Occupant then
				seat:Sit(humanoid)
				return
			end
		end
		Net.deny(player, "SeatTaken")
		return
	end
end

function Vehicles.cargo(player: Player): number
	local entry = active[player]
	if entry and Security.near(player, entry.Body.Position, CARGO_RANGE) then
		return Config[entry.Id].Cargo
	end
	return 0
end

-- Tandan yang terlihat di bak mengikuti isi tas.
function Vehicles.refreshCargo(player: Player)
	local entry = active[player]
	local data = DataService.get(player)
	if not entry or not data then
		return
	end
	local tas = Formula.upgradeLevel("Tas", data.Upgrades.Tas).Capacity or 0
	local fill = (Formula.bagCount(data.Bag) - tas * 0.5) / (Config[entry.Id].Cargo + tas * 0.5)
	local count = 0
	while entry.Model:FindFirstChild("Muatan" .. (count + 1)) do
		count += 1
	end
	for index = 1, count do
		local part = entry.Model:FindFirstChild("Muatan" .. index) :: BasePart
		part.Transparency = if fill > (index - 1) / count then 0 else 1
	end
end

function Vehicles.list(): { [Player]: Active }
	return active
end

function Vehicles.start()
	for _, name in { "Kendaraan", "Warga" } do
		pcall(function()
			PhysicsService:RegisterCollisionGroup(name)
		end)
	end
	PhysicsService:CollisionGroupSetCollidable("Kendaraan", "Warga", false)
	PhysicsService:CollisionGroupSetCollidable("Warga", "Warga", false)
	folder = Instance.new("Folder")
	folder.Name = "Kendaraan"
	folder.Parent = Workspace

	Inventory.cargo = Vehicles.cargo
	Net.listen("Vehicle", 2, 4, function(player: Player, action: any, argument: any)
		if action == "Spawn" then
			spawnVehicle(player, argument)
		elseif action == "Store" then
			Vehicles.store(player)
		elseif action == "Enter" then
			enter(player, argument)
		end
	end)
	Signals.on("BuyVehicle", spawnVehicle)
	Signals.on("Harvest", Vehicles.refreshCargo)
	Signals.on("Sell", Vehicles.refreshCargo)

	task.spawn(function()
		while true do
			task.wait(0.5)
			for player, entry in active do
				State.setExtra(player, "Cargo", Vehicles.cargo(player))
				State.setExtra(player, "Driving", if entry.Seat.Occupant then entry.Id else false)
				-- Jatuh ke sungai, keluar dunia, atau terguling: kembalikan ke jalan
				local position = entry.Body.Position
				local lost = position.Y < -14 or math.abs(position.X) > 420 or math.abs(position.Z) > 320
				entry.Tipped = if entry.Body.CFrame.UpVector.Y < 0.35 then entry.Tipped + 0.5 else 0
				if lost or entry.Tipped >= 2.5 then
					local humanoid = entry.Seat.Occupant
					if humanoid then
						humanoid.Sit = false
						task.wait(0.1)
					end
					entry.Model:PivotTo(Vehicles.roadSpot(position) * CFrame.new(0, 4, 0))
					park(entry)
				end
			end
		end
	end)
end

return Vehicles
