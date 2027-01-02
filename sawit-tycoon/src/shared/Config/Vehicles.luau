--!strict
-- Kendaraan sebagai data. Massa dalam satuan Roblox; gaya dihitung client/VehicleMath.
--   Wheels   : posisi as roda dari titik tengah sasis (x kanan, y bawah, z belakang)
--   Cargo    : tambahan muatan tandan selama kendaraan ada di dekat pemiliknya
--   Spring/Damp : kekerasan suspensi dan peredam, dikalikan massa

export type Wheel = { Offset: Vector3, Steer: boolean, Drive: boolean }
export type Vehicle = {
	Id: string,
	Order: number,
	Icon: string,
	Price: number,
	UnlockLevel: number,
	Cargo: number,
	Size: Vector3, -- kotak sasis
	Mass: number,
	WheelRadius: number,
	Travel: number, -- panjang suspensi
	Ride: number, -- frekuensi pegas (rad/detik)
	Damping: number, -- rasio redaman
	Wheels: { Wheel },
	TopSpeed: number, -- stud/detik
	Reverse: number,
	Acceleration: number,
	Brake: number,
	Steer: number, -- sudut belok maksimum (derajat)
	Grip: number,
	OffRoad: number, -- 1 = tidak melambat di tanah, 0.5 = setengah
	Lean: boolean, -- miring saat menikung (motor)
	Seats: { Vector3 }, -- kursi pertama = pengemudi
	Pitch: number, -- nada mesin
}

local function four(x: number, y: number, front: number, back: number): { Wheel }
	return {
		{ Offset = Vector3.new(-x, y, -front), Steer = true, Drive = false },
		{ Offset = Vector3.new(x, y, -front), Steer = true, Drive = false },
		{ Offset = Vector3.new(-x, y, back), Steer = false, Drive = true },
		{ Offset = Vector3.new(x, y, back), Steer = false, Drive = true },
	}
end

local Vehicles: { [string]: Vehicle } = {
	Motor = {
		Id = "Motor", Order = 1, Icon = "🛵", Price = 60_000, UnlockLevel = 2, Cargo = 6,
		Size = Vector3.new(1.3, 1.5, 5), Mass = 40, WheelRadius = 1.1, Travel = 0.9, Ride = 15, Damping = 0.85,
		Wheels = four(0.55, -0.5, 1.95, 1.95),
		TopSpeed = 52, Reverse = 10, Acceleration = 26, Brake = 50, Steer = 30, Grip = 3.2, OffRoad = 0.85, Lean = true,
		Seats = { Vector3.new(0, 1.15, 0.2), Vector3.new(0, 1.25, 1.7) }, Pitch = 1.5,
	},
	Traktor = {
		Id = "Traktor", Order = 2, Icon = "🚜", Price = 900_000, UnlockLevel = 7, Cargo = 60,
		Size = Vector3.new(4.4, 2.6, 9), Mass = 260, WheelRadius = 2, Travel = 1.1, Ride = 13, Damping = 0.9,
		Wheels = four(2.6, -0.7, 3, 3),
		TopSpeed = 32, Reverse = 14, Acceleration = 20, Brake = 44, Steer = 36, Grip = 3.6, OffRoad = 1, Lean = false,
		Seats = { Vector3.new(0, 2.2, 2) }, Pitch = 0.7,
	},
	Pikap = {
		Id = "Pikap", Order = 3, Icon = "🛻", Price = 3_500_000, UnlockLevel = 11, Cargo = 50,
		Size = Vector3.new(6, 2.6, 14), Mass = 320, WheelRadius = 1.45, Travel = 1, Ride = 14, Damping = 0.85,
		Wheels = four(2.7, -0.8, 4.4, 4.4),
		TopSpeed = 66, Reverse = 18, Acceleration = 30, Brake = 62, Steer = 32, Grip = 3.4, OffRoad = 0.75, Lean = false,
		Seats = { Vector3.new(-1.35, 0.9, -1.1), Vector3.new(1.35, 0.9, -1.1) }, Pitch = 1.05,
	},
	Truk = {
		Id = "Truk", Order = 4, Icon = "🚚", Price = 16_000_000, UnlockLevel = 17, Cargo = 180,
		Size = Vector3.new(7.4, 3, 20), Mass = 700, WheelRadius = 1.8, Travel = 1.1, Ride = 13, Damping = 0.9,
		Wheels = four(3.3, -0.9, 6.2, 6.2),
		TopSpeed = 52, Reverse = 14, Acceleration = 20, Brake = 50, Steer = 30, Grip = 3.4, OffRoad = 0.8, Lean = false,
		Seats = { Vector3.new(-1.7, 1.8, -6.6), Vector3.new(1.7, 1.8, -6.6) }, Pitch = 0.75,
	},
}

return Vehicles
