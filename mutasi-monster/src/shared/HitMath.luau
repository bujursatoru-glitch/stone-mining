--!strict
-- Geometri serangan. Fungsi murni supaya bisa dites di luar Studio.
local HitMath = {}

function HitMath.flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Arah datar dari a ke b; pakai cadangan bila terlalu dekat
function HitMath.dir(a: Vector3, b: Vector3, fallback: Vector3): Vector3
	local d = HitMath.flat(b - a)
	if d.Magnitude < 0.05 then
		d = HitMath.flat(fallback)
		if d.Magnitude < 0.05 then
			return Vector3.new(0, 0, -1)
		end
	end
	return d.Unit
end

-- Jarak datar sampai ke tepi tubuh sasaran
function HitMath.gap(a: Vector3, b: Vector3, radius: number): number
	return math.max(HitMath.flat(b - a).Magnitude - radius, 0)
end

function HitMath.inArc(from: Vector3, dir: Vector3, at: Vector3, radius: number, range: number, halfAngle: number, tall: number?): boolean
	if math.abs(at.Y - from.Y) > (tall or 9) then
		return false
	end
	local d = HitMath.flat(at - from)
	local m = d.Magnitude
	if m - radius > range then
		return false
	end
	if halfAngle >= 180 or m <= radius + 1 then
		return true
	end
	-- tubuh lebar memperlonggar sudut
	local slack = math.asin(math.clamp(radius / m, 0, 1))
	local angle = math.acos(math.clamp(d.Unit:Dot(dir), -1, 1))
	return angle <= math.rad(halfAngle) + slack
end

-- Kembalikan jarak sepanjang garis bila kena, nil bila tidak
function HitMath.alongLine(from: Vector3, dir: Vector3, len: number, half: number, at: Vector3, radius: number, tall: number?): number?
	if math.abs(at.Y - from.Y) > (tall or 9) then
		return nil
	end
	local d = HitMath.flat(at - from)
	local t = d:Dot(dir)
	if t < -radius or t - radius > len then
		return nil
	end
	local side = (d - dir * t).Magnitude
	if side > half + radius then
		return nil
	end
	return t
end

-- Vector3 dari klien harus berhingga
function HitMath.validVector(v: any): boolean
	if typeof(v) ~= "Vector3" then
		return false
	end
	local m = v.X + v.Y + v.Z
	return m == m and math.abs(v.X) < 1e5 and math.abs(v.Y) < 1e5 and math.abs(v.Z) < 1e5
end

return HitMath
