-- Uji kestabilan kendaraan: VehicleMath dijalankan pada simulator benda tegar sederhana
-- (kotak dengan inersia penuh) di atas bentuk tanah desa yang asli.
-- Pakai: lune run tests/kendaraan.luau   (dipanggil juga oleh tests/run.luau)
local roblox = require("@lune/roblox")
local Engine = require("./engine")
local Vector3, CFrame = roblox.Vector3, roblox.CFrame

local Sim = {}

function Sim.load(root)
	local engine = Engine.new({})
	engine:mount(root)
	local side = engine:side()
	local Sawit = engine.services.ReplicatedStorage.Sawit
	return {
		VehicleMath = side.require(Sawit.VehicleMath),
		Ground = side.require(Sawit.Ground),
		Vehicles = side.require(Sawit.Config.Vehicles),
	}
end

-- control(t) -> Throttle, Steer, Brake ; height(x, z) -> tinggi tanah
function Sim.run(kit, id, options)
	local def = kit.Vehicles[id]
	local dt = 1 / (options.fps or 60)
	local sub = 4
	local size, mass = def.Size, def.Mass + 16 -- pengemudi ikut menambah massa
	local inertia = Vector3.new(size.Y ^ 2 + size.Z ^ 2, size.X ^ 2 + size.Z ^ 2, size.X ^ 2 + size.Y ^ 2) * (mass / 12)
	local height = options.height or function()
		return 0
	end
	local start = options.start or Vector3.new(0, 0, 0)
	local frame = CFrame.new(start.X, height(start.X, start.Z) + kit.VehicleMath.rideHeight(id) + (options.drop or 0), start.Z)
		* CFrame.Angles(0, options.yaw or 0, options.roll or 0)
	local velocity, angular = Vector3.zero, Vector3.zero
	local stats = { MaxTilt = 0, MaxSpeed = 0, MinClear = math.huge, MaxJitter = 0 }
	local time = 0
	while time < options.seconds do
		time += dt
		local body = { CFrame = frame, Velocity = velocity, Angular = angular, Mass = mass, Center = frame.Position }
		local contacts = {}
		for index in def.Wheels do
			local anchor = kit.VehicleMath.anchor(id, index, body)
			local ground = height(anchor.X, anchor.Z)
			local distance = (anchor.Y - ground) / math.max(0.2, frame.UpVector.Y)
			if distance <= kit.VehicleMath.reach(id) then
				local e = 0.6
				local normal = Vector3.new(height(anchor.X - e, anchor.Z) - height(anchor.X + e, anchor.Z), 2 * e, height(anchor.X, anchor.Z - e) - height(anchor.X, anchor.Z + e)).Unit
				local grip, roll = kit.VehicleMath.surface(options.material or "Asphalt", options.wet or 0)
				contacts[index] = { Distance = distance, Normal = normal, Grip = grip, Roll = roll }
			end
		end
		local throttle, steer, brake = options.control(time)
		local pushes, balance = kit.VehicleMath.step(id, body, { Throttle = throttle, Steer = steer, Brake = brake }, contacts, dt)
		for _, push in pushes do
			velocity += push.Force * (dt / mass)
			local torque = (push.Point - frame.Position):Cross(push.Force) * dt
			local localTorque = frame:VectorToObjectSpace(torque)
			angular += frame:VectorToWorldSpace(Vector3.new(localTorque.X / inertia.X, localTorque.Y / inertia.Y, localTorque.Z / inertia.Z))
		end
		angular += balance * dt
		for _ = 1, sub do
			local h = dt / sub
			velocity += Vector3.new(0, -196.2 * h, 0)
			frame += velocity * h
			if angular.Magnitude > 1e-6 then
				frame = CFrame.new(frame.Position) * CFrame.fromAxisAngle(angular.Unit, angular.Magnitude * h) * frame.Rotation
			end
			-- Perut sasis menabrak tanah
			local floor = height(frame.X, frame.Z) + size.Y / 2
			if frame.Y < floor then
				frame += Vector3.new(0, floor - frame.Y, 0)
				velocity = Vector3.new(velocity.X, math.max(0, velocity.Y), velocity.Z)
				stats.Scraped = (stats.Scraped or 0) + 1
			end
		end
		frame = frame:Orthonormalize()
		assert(frame.X == frame.X and velocity.Magnitude < 400, `{id}: fisika meledak pada {time} dtk`)
		if time > (options.settle or 1) then
			stats.MaxTilt = math.max(stats.MaxTilt, math.deg(math.acos(math.clamp(frame.UpVector.Y, -1, 1))))
			stats.MaxSpeed = math.max(stats.MaxSpeed, velocity:Dot(frame.LookVector))
			stats.MinClear = math.min(stats.MinClear, frame.Y - height(frame.X, frame.Z))
			stats.MaxJitter = math.max(stats.MaxJitter, math.abs(velocity.Y))
		end
	end
	stats.Frame, stats.Velocity, stats.Angular = frame, velocity, angular
	stats.Speed = velocity:Dot(frame.LookVector)
	stats.Travelled = (frame.Position - start).Magnitude
	return stats
end

return Sim
