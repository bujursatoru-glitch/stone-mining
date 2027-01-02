--!strict
-- Fisika kendaraan: suspensi pegas per roda, gesekan ban, mesin, rem, dan penyeimbang.
-- Modul murni (tanpa Instance), jadi kestabilannya bisa diuji dengan simulator benda tegar.

local Vehicles = require(script.Parent.Config.Vehicles)

export type Body = { CFrame: CFrame, Velocity: Vector3, Angular: Vector3, Mass: number, Center: Vector3 }
export type Control = { Throttle: number, Steer: number, Brake: number }
export type Contact = { Distance: number, Normal: Vector3, Grip: number, Roll: number }
export type Push = { Force: Vector3, Point: Vector3 }
export type Wheel = { Grounded: boolean, Length: number, Angle: number }

local VehicleMath = {}
local GRAVITY = 196.2

-- Cengkeraman dan hambatan tiap permukaan. Air membuat semuanya lebih licin.
local SURFACES: { [string]: { number } } = {
	Asphalt = { 1, 1, 0.74 },
	Concrete = { 1, 1, 0.78 },
	WoodPlanks = { 0.9, 1, 0.62 },
	Ground = { 0.84, 0.9, 0.62 },
	Grass = { 0.76, 0.8, 0.6 },
	LeafyGrass = { 0.74, 0.8, 0.58 },
	Sand = { 0.66, 0.66, 0.8 },
	Mud = { 0.62, 0.72, 0.56 },
}

-- Mengembalikan cengkeraman (0..1) dan pengali laju untuk bahan tertentu.
function VehicleMath.surface(material: string, wet: number): (number, number)
	local entry = SURFACES[material] or { 0.9, 0.95, 0.7 }
	return entry[1] * (1 + (entry[3] - 1) * wet), entry[2] * (1 - 0.12 * wet)
end

-- Panjang sinar dari pangkal suspensi ke tanah.
function VehicleMath.reach(id: string): number
	local def = Vehicles[id]
	return def.Travel + def.WheelRadius
end

-- Tinggi titik tengah sasis di atas tanah saat diam.
function VehicleMath.rideHeight(id: string): number
	local def = Vehicles[id]
	return def.Travel * 0.5 + def.WheelRadius - def.Wheels[1].Offset.Y
end

function VehicleMath.anchor(id: string, index: number, body: Body): Vector3
	return (body.CFrame:PointToWorldSpace(Vehicles[id].Wheels[index].Offset))
end

-- Sudut setir mengecil saat kencang supaya tidak terbalik.
function VehicleMath.steerAngle(id: string, steer: number, speed: number): number
	local def = Vehicles[id]
	return math.rad(def.Steer) * steer * (1 - 0.72 * math.clamp(math.abs(speed) / def.TopSpeed, 0, 1))
end

-- contacts[i] = hasil sinar roda ke-i (nil = roda menggantung).
-- Mengembalikan dorongan per roda, torsi penyeimbang (percepatan sudut), dan keadaan roda.
function VehicleMath.step(id: string, body: Body, control: Control, contacts: { [number]: Contact }, dt: number): ({ Push }, Vector3, { Wheel })
	local def = Vehicles[id]
	local pushes: { Push } = {}
	local wheels: { Wheel } = {}
	local up = body.CFrame.UpVector
	local forward = body.CFrame.LookVector
	local speed = body.Velocity:Dot(forward)
	local share = body.Mass / #def.Wheels
	local drives = 0
	for _, wheel in def.Wheels do
		drives += if wheel.Drive then 1 else 0
	end
	local steer = VehicleMath.steerAngle(id, control.Steer, speed)
	local grounded = 0
	local ride = math.min(def.Ride, 0.9 / dt) -- pegas melunak saat FPS anjlok, bukan meledak

	for index, wheel in def.Wheels do
		local contact = contacts[index]
		if not contact then
			wheels[index] = { Grounded = false, Length = def.Travel, Angle = if wheel.Steer then steer else 0 }
			continue
		end
		grounded += 1
		local anchor = body.CFrame:PointToWorldSpace(wheel.Offset)
		local length = contact.Distance - def.WheelRadius
		local squeeze = def.Travel - length
		local lever = anchor - body.Center
		local velocity = body.Velocity + body.Angular:Cross(lever)

		-- Pegas berpusat di setengah langkah suspensi; redaman dibatasi supaya stabil di FPS rendah
		local damping = math.min(2 * def.Damping * ride, 0.5 / dt)
		local lift = GRAVITY + ride ^ 2 * (squeeze - def.Travel * 0.5) - damping * velocity:Dot(up)
		if squeeze > def.Travel then
			lift += ride ^ 2 * 2 * (squeeze - def.Travel) -- mentok: jauh lebih keras
		end
		local normal = math.clamp(lift, 0, GRAVITY * 5) * share
		local force = up * normal

		-- Ban
		local heading = if wheel.Steer then (body.CFrame.Rotation * CFrame.Angles(0, -steer, 0)).LookVector else forward
		local along = (heading - contact.Normal * heading:Dot(contact.Normal))
		if along.Magnitude > 0.01 then
			along = along.Unit
			local side = along:Cross(contact.Normal)
			local rolling, slipping = velocity:Dot(along), velocity:Dot(side)
			local lateral = -slipping * share * math.min(1, 14 * dt) / dt
			local drive = 0
			local top = (if control.Throttle >= 0 then def.TopSpeed else def.Reverse) * (1 - (1 - contact.Roll) * (2 - def.OffRoad))
			if control.Throttle ~= 0 and control.Brake == 0 then
				local wanted = math.sign(control.Throttle)
				if rolling * wanted < -2 then
					-- Gas berlawanan arah = mengerem dulu
					drive = -math.sign(rolling) * def.Brake * share
				elseif wheel.Drive then
					local room = math.clamp(1 - math.abs(rolling) / top, -0.5, 1)
					drive = control.Throttle * def.Acceleration * room * body.Mass / drives
				end
			end
			if control.Brake > 0 then
				drive = -math.sign(rolling) * math.min(def.Brake * control.Brake, math.abs(rolling) / dt) * share
			elseif control.Throttle == 0 then
				drive = -math.sign(rolling) * math.min(9, math.abs(rolling) / dt) * share
			end
			-- Gaya ban total tidak melebihi cengkeraman
			local limit = math.max(normal, GRAVITY * share * 0.4) * def.Grip * 0.42 * contact.Grip
			local total = math.sqrt(lateral * lateral + drive * drive)
			if total > limit then
				lateral *= limit / total
				drive *= limit / total
			end
			force += along * drive + side * lateral
		end

		-- Gaya ban dikenakan dekat titik berat, bukan di tanah, jadi bodi tidak terguling
		local point = anchor - up * (length + def.WheelRadius)
		point += up * ((body.Center - point):Dot(up) * (if def.Lean then 0.94 else 0.72))
		table.insert(pushes, { Force = force, Point = point })
		wheels[index] = { Grounded = true, Length = length, Angle = if wheel.Steer then steer else 0 }
	end

	-- Penyeimbang: meluruskan bodi ke arah atas dan meredam guling
	local target = Vector3.yAxis
	if def.Lean then
		target = (target + body.CFrame.RightVector * control.Steer * 0.24 * math.clamp(speed / def.TopSpeed, 0, 1)).Unit
	end
	-- Motor bertumpu sempit, jadi penyeimbangnya jauh lebih kuat
	local strength = math.min((if grounded > 0 then 26 else 14) * (if def.Lean then 6 else 1), 0.2 / (dt * dt))
	local spin = body.Angular - up * body.Angular:Dot(up)
	local balance = up:Cross(target) * strength - spin * math.min(if def.Lean then 16 else 5, 0.4 / dt)
	return pushes, balance, wheels
end

return VehicleMath
