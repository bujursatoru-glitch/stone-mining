--!strict
-- Bentuk tanah desa sebagai rumus murni. Dipakai untuk membentuk Terrain, menaruh benda,
-- dan menguji kendaraan, jadi semuanya sepakat di mana permukaan tanah berada.

local Hash = require(script.Parent.Hash)
local World = require(script.Parent.Config.World)

local Ground = {}

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

function Ground.riverX(z: number): number
	return World.River.X + World.River.Swing * math.sin(z / 46)
end

-- Jarak ke jalan terdekat, dikurangi setengah lebarnya (negatif = di atas jalan).
function Ground.roadDistance(x: number, z: number): (number, string?)
	local best, kind = math.huge, nil :: string?
	for _, road in World.Roads do
		local low = Vector3.new(math.min(road.From.X, road.To.X), 0, math.min(road.From.Z, road.To.Z))
		local high = Vector3.new(math.max(road.From.X, road.To.X), 0, math.max(road.From.Z, road.To.Z))
		local dx = math.max(low.X - x, x - high.X, 0)
		local dz = math.max(low.Z - z, z - high.Z, 0)
		local distance = math.sqrt(dx * dx + dz * dz) - road.Width / 2
		if distance < best then
			best, kind = distance, road.Kind
		end
	end
	return best, kind
end

-- Seberapa jauh titik dari bidang yang harus rata (desa, kebun, halaman pabrik).
local function flatDistance(x: number, z: number): number
	local village = math.max(math.abs(x) - 170, math.abs(z) - 178, 0)
	local mill = math.max(math.abs(x - 262) - 34, math.abs(z + 24) - 30, 0)
	local road = math.max(math.abs(z) - 12, 0)
	return math.min(village, mill, road)
end

function Ground.height(x: number, z: number): number
	local height = 0
	local away = flatDistance(x, z)
	if away > 0 then
		height += (Hash.noise(x / 26, z / 26) - 0.35) * 2.4 * smooth(away / 18)
	end
	-- Bukit mengelilingi desa
	local outside = math.max(World.MinX - x, x - World.MaxX, math.abs(z) - World.HalfZ, 0)
	if outside > 0 then
		-- Jalan masuk desa di barat dan timur tetap rendah
		local pass = smooth((math.abs(z) - 12) / 26)
		height += smooth(outside / 46) * (13 + 15 * Hash.noise(x / 40 + 9, z / 40)) * pass
	end
	-- Sungai
	local river = math.abs(x - Ground.riverX(z))
	local bank = World.River.Half + 7
	if river < bank then
		local depth = 1 - smooth((river - World.River.Half * 0.45) / (bank - World.River.Half * 0.45))
		height += (World.River.Bed - height) * depth
	end
	return height
end

-- Bahan permukaan: nama Enum.Material.
function Ground.material(x: number, z: number): string
	local river = math.abs(x - Ground.riverX(z))
	if river < World.River.Half + 2 then
		return "Mud"
	elseif river < World.River.Half + 6 then
		return "Sand"
	end
	local road, kind = Ground.roadDistance(x, z)
	local wobble = Hash.noise(x / 7, z / 7)
	if kind == "Tanah" and road < (wobble - 0.5) * 3 then
		return if Hash.noise(x / 11 + 40, z / 11) > 0.62 then "Mud" else "Ground"
	end
	if math.abs(x - 262) < 28 and math.abs(z + 24) < 24 then
		return "Ground"
	end
	-- Halaman desa: rumput dengan petak tanah yang sering dilewati orang
	if math.abs(x) < 168 and math.abs(z) < 60 then
		return if wobble > 0.66 then "Ground" else "Grass"
	end
	-- Kebun: serasah daun di antara barisan
	if math.abs(x) < 164 and math.abs(z) > 74 and math.abs(z) < 178 then
		if wobble > 0.7 then
			return "Ground"
		end
		return if Hash.noise(x / 15 + 7, z / 15) > 0.56 then "LeafyGrass" else "Grass"
	end
	return if wobble > 0.72 then "LeafyGrass" else "Grass"
end

return Ground
