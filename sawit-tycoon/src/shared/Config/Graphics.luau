--!strict
-- Tiga tingkat grafis. Semua modul client membaca angka dari sini, jadi beda tingkat
-- benar-benar beda beban, bukan hanya nama.
--   Near/Mid  : jarak pohon berganti detail (stud)
--   Draw      : di luar jarak ini pohon tidak digambar
--   FullTrees : paling banyak pohon berdetail penuh
--   Sway      : paling banyak pohon yang daunnya bergoyang
--   SwayHz    : berapa kali per detik goyangan dihitung

export type Profile = {
	Near: number,
	Mid: number,
	Draw: number,
	FullTrees: number,
	FrondShare: number,
	Sway: number,
	SwayHz: number,
	TreeShadows: boolean,
	Particles: number,
	Rain: number,
	Splash: number,
	Clouds: boolean,
	SunRays: boolean,
	Bloom: boolean,
	Blur: boolean,
	GlobalShadows: boolean,
	Lamps: number,
	NpcAnimate: number,
	VehicleDust: boolean,
	Leaves: boolean,
}

local Graphics: { [string]: Profile } = {
	Rendah = {
		Near = 26, Mid = 70, Draw = 210, FullTrees = 5, FrondShare = 0.6, Sway = 0, SwayHz = 0,
		TreeShadows = false, Particles = 0.3, Rain = 90, Splash = 0, Clouds = false, SunRays = false,
		Bloom = false, Blur = false, GlobalShadows = false, Lamps = 4, NpcAnimate = 45, VehicleDust = false, Leaves = false,
	},
	Sedang = {
		Near = 48, Mid = 120, Draw = 330, FullTrees = 14, FrondShare = 0.8, Sway = 8, SwayHz = 15,
		TreeShadows = true, Particles = 0.6, Rain = 220, Splash = 14, Clouds = true, SunRays = true,
		Bloom = true, Blur = false, GlobalShadows = true, Lamps = 10, NpcAnimate = 80, VehicleDust = true, Leaves = true,
	},
	Tinggi = {
		Near = 85, Mid = 200, Draw = 600, FullTrees = 40, FrondShare = 1, Sway = 24, SwayHz = 30,
		TreeShadows = true, Particles = 1, Rain = 460, Splash = 36, Clouds = true, SunRays = true,
		Bloom = true, Blur = true, GlobalShadows = true, Lamps = 24, NpcAnimate = 130, VehicleDust = true, Leaves = true,
	},
}

return Graphics
