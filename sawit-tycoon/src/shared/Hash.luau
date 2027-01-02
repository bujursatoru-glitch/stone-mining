--!strict
-- Angka acak tetap: masukan sama selalu memberi hasil sama (0..1), di server maupun client.
-- Dipakai untuk cuaca, harga pasar, jadwal acara, dan variasi pohon, jadi tidak perlu dikirim lewat jaringan.

local Hash = {}

function Hash.unit(a: number, b: number?): number
	local value = math.floor(a) * 374761393 + math.floor(b or 0) * 668265263 + 1274126177
	value = bit32.bxor(value % 4294967296, bit32.rshift(value % 4294967296, 13))
	value = (value * 60493) % 4294967296
	value = bit32.bxor(value, bit32.rshift(value, 16))
	value = (value * 48271) % 4294967296
	return bit32.bxor(value, bit32.rshift(value, 15)) / 4294967296
end

-- Derau halus dua dimensi (0..1) untuk bentuk tanah.
function Hash.noise(x: number, z: number): number
	local ix, iz = math.floor(x), math.floor(z)
	local fx, fz = x - ix, z - iz
	fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
	local a, b = Hash.unit(ix, iz), Hash.unit(ix + 1, iz)
	local c, d = Hash.unit(ix, iz + 1), Hash.unit(ix + 1, iz + 1)
	return (a + (b - a) * fx) * (1 - fz) + (c + (d - c) * fx) * fz
end

return Hash
