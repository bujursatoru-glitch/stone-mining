--!strict
-- Animasi prosedural semua monster. Murni matematika: masukan keadaan, keluaran C0 tiap sendi.
-- Sudut dalam derajat. X+ = anggota tubuh terayun ke depan; badan condong ke depan = X-.
local Poses = {}

export type Vec = { number }
export type Key = { p: number, [string]: any }
export type Clip = { keys: { Key }, spin: number?, chain: { number }?, loop: boolean? }
export type Chain = { prefix: string, n: number, base: { Vec }, amp: Vec, speed: number, lag: number, drag: number }
export type Stance = {
	crouch: number, wide: number, legZ: number, lean: number, stride: number, lift: number,
	run: number, sway: number, bob: number, armSwing: number, rest: { [string]: Vec }, chains: { Chain }?,
}
export type Action = { clip: string, windup: number, dur: number, t: number }
export type State = {
	time: number, phase: number, speed: number, dirX: number, dirZ: number, air: number,
	block: number, stun: number, action: Action?,
}

local rad = math.rad
local sin, cos = math.sin, math.cos
local clamp = math.clamp

-- ================= Sikap dasar tiap monster =================
Poses.Stance = {
	Kalarak = {
		crouch = 0.45, wide = 1.3, legZ = 0, lean = -16, stride = 11, lift = 1.2, run = 22, sway = 12, bob = 0.22, armSwing = 32,
		rest = {
			Neck = { 14, 0, 0 }, Jaw = { 0, 0, 0 },
			ShR = { 10, 0, 22 }, ElR = { 40, 0, 0 }, WrR = { -6, 0, 0 },
			ShL = { 10, 0, -22 }, ElL = { 40, 0, 0 }, WrL = { -6, 0, 0 },
		},
		chains = { -- tungkai tombak: naik, lalu menekuk tajam ke depan/samping
			{ prefix = "TA", n = 3, base = { { 30, 0, -46 }, { -78, 0, 6 }, { -48, 0, 8 } }, amp = { 6, 0, 6 }, speed = 2.1, lag = 0.9, drag = 12 },
			{ prefix = "TB", n = 3, base = { { 30, 0, 46 }, { -78, 0, -6 }, { -48, 0, -8 } }, amp = { 6, 0, 6 }, speed = 1.8, lag = 0.9, drag = 12 },
			{ prefix = "TC", n = 3, base = { { 40, 0, -82 }, { -72, 0, -12 }, { -44, 0, 0 } }, amp = { 6, 0, 7 }, speed = 1.6, lag = 0.8, drag = 10 },
			{ prefix = "TD", n = 3, base = { { 40, 0, 82 }, { -72, 0, 12 }, { -44, 0, 0 } }, amp = { 6, 0, 7 }, speed = 2.3, lag = 0.8, drag = 10 },
		},
	} :: Stance,
	Gergas = {
		crouch = 0.4, wide = 1.25, legZ = 0.1, lean = -17, stride = 9.5, lift = 0.95, run = 17, sway = 14, bob = 0.3, armSwing = 24,
		rest = {
			Neck = { 18, 0, 0 }, Jaw = { 0, 0, 0 },
			ShR = { 14, 0, 18 }, ElR = { 26, 0, 0 }, WrR = { 4, 0, 0 },
			ShL = { 16, 0, -20 }, ElL = { 36, 0, 0 }, WrL = { 4, 0, 0 },
		},
	} :: Stance,
	Raksur = {
		crouch = 0.75, wide = 1.3, legZ = 0.4, lean = -36, stride = 15, lift = 1.6, run = 28, sway = 9, bob = 0.26, armSwing = 26,
		rest = {
			Neck = { 34, 0, 0 }, Jaw = { -4, 0, 0 },
			ShR = { 34, 0, 20 }, ElR = { 34, 0, 0 }, WrR = { -14, 0, 0 },
			ShL = { 34, 0, -20 }, ElL = { 34, 0, 0 }, WrL = { -14, 0, 0 },
		},
		chains = {
			{ prefix = "TE", n = 6, base = { { -18, 0, 0 }, { -6, 0, 0 }, { 6, 0, 0 }, { 12, 0, 0 }, { 14, 0, 0 }, { 14, 0, 0 } }, amp = { 3, 12, 0 }, speed = 2.4, lag = 0.65, drag = 0 },
		},
	} :: Stance,
	Borokh = {
		crouch = 0.35, wide = 1.25, legZ = 0, lean = -20, stride = 8.5, lift = 0.85, run = 19, sway = 13, bob = 0.26, armSwing = 24,
		rest = {
			Neck = { 20, 0, 4 }, Jaw = { -6, 0, 0 },
			ShR = { 18, 0, 20 }, ElR = { 30, 0, 0 }, WrR = { 0, 0, 0 },
			ShL = { 20, 0, -16 }, ElL = { 18, 0, 0 }, WrL = { 0, 0, 0 },
		},
	} :: Stance,
} :: { [string]: Stance }

-- ================= Klip aksi =================
-- p: 0 = mulai, 1 = tepat saat serangan kena, 2 = selesai.
-- HipsP = geser pinggul {x, y, z}; Chain = tambahan sudut untuk semua ruas ekor/tentakel.
local function mirror(clip: Clip): Clip
	local keys = {}
	for _, k in clip.keys do
		local n: Key = { p = k.p }
		for name, v in k :: any do
			if name ~= "p" then
				local other = name
				if name == "HipsP" then
					n[name] = { -v[1], v[2], v[3] }
				else
					local last = string.sub(name, -1)
					if string.sub(name, 1, 2) == "Sh" or string.sub(name, 1, 2) == "El" or string.sub(name, 1, 2) == "Wr" then
						other = string.sub(name, 1, -2) .. (if last == "R" then "L" else "R")
					end
					n[other] = { v[1], -v[2], -v[3] }
				end
			end
		end
		table.insert(keys, n)
	end
	return { keys = keys, spin = if clip.spin then -clip.spin else nil, chain = clip.chain }
end

local C: { [string]: Clip } = {}

C.CakarR = { keys = {
	{ p = 0.6, Hips = { 0, -26, 0 }, Spine = { -4, -38, 6 }, Neck = { 6, 46, 0 }, Jaw = { -16, 0, 0 }, ShR = { 70, 0, 96 }, ElR = { 78, 0, 0 }, WrR = { -30, 0, 0 }, ShL = { 34, 0, -18 }, ElL = { 80, 0, 0 }, HipsP = { 0, -0.15, 0.35 }, Chain = { -8, 0, 0 } },
	{ p = 1.0, Hips = { 0, 22, 0 }, Spine = { -26, 30, -4 }, Neck = { 18, -34, 0 }, Jaw = { -34, 0, 0 }, ShR = { 92, 0, 12 }, ElR = { 14, 0, 0 }, WrR = { 12, 0, 0 }, ShL = { -22, 0, -36 }, ElL = { 60, 0, 0 }, HipsP = { 0, -0.35, -0.7 }, Chain = { 10, 0, 0 } },
	{ p = 1.3, Hips = { 0, 34, 0 }, Spine = { -30, 46, -8 }, Neck = { 18, -48, 0 }, Jaw = { -28, 0, 0 }, ShR = { 72, 0, -46 }, ElR = { 26, 0, 0 }, WrR = { 20, 0, 0 }, ShL = { -30, 0, -40 }, ElL = { 60, 0, 0 }, HipsP = { 0, -0.35, -0.7 }, Chain = { 14, 0, 0 } },
} }
C.CakarL = mirror(C.CakarR)

C.TinjuR = { keys = {
	{ p = 0.6, Hips = { 0, -30, 0 }, Spine = { 2, -40, 0 }, Neck = { 6, 52, 0 }, Jaw = { -10, 0, 0 }, ShR = { -46, 0, 34 }, ElR = { 104, 0, 0 }, WrR = { 0, 0, 0 }, ShL = { 64, 0, -14 }, ElL = { 70, 0, 0 }, HipsP = { 0, -0.2, 0.5 } },
	{ p = 1.0, Hips = { 0, 24, 0 }, Spine = { -24, 38, 0 }, Neck = { 16, -44, 0 }, Jaw = { -26, 0, 0 }, ShR = { 104, 0, -8 }, ElR = { 2, 0, 0 }, WrR = { 0, 0, 0 }, ShL = { -36, 0, -26 }, ElL = { 84, 0, 0 }, HipsP = { 0, -0.4, -0.9 } },
	{ p = 1.35, Hips = { 0, 28, 0 }, Spine = { -26, 42, 0 }, Neck = { 16, -48, 0 }, Jaw = { -20, 0, 0 }, ShR = { 98, 0, -12 }, ElR = { 10, 0, 0 }, WrR = { 0, 0, 0 }, ShL = { -36, 0, -26 }, ElL = { 84, 0, 0 }, HipsP = { 0, -0.4, -0.8 } },
} }
C.TinjuL = mirror(C.TinjuR)

C.Angkat = { keys = { -- pukulan naik
	{ p = 0.6, Hips = { 0, -34, 0 }, Spine = { -40, -30, 0 }, Neck = { 34, 40, 0 }, ShR = { -40, 0, 26 }, ElR = { 40, 0, 0 }, ShL = { 40, 0, -20 }, ElL = { 60, 0, 0 }, HipsP = { 0, -0.8, 0.2 } },
	{ p = 1.0, Hips = { 0, 20, 0 }, Spine = { 8, 26, 0 }, Neck = { 12, -30, 0 }, Jaw = { -30, 0, 0 }, ShR = { 128, 0, 4 }, ElR = { 48, 0, 0 }, ShL = { -40, 0, -30 }, ElL = { 40, 0, 0 }, HipsP = { 0, 0.25, -0.6 } },
	{ p = 1.4, Hips = { 0, 28, 0 }, Spine = { 14, 34, 0 }, Neck = { 12, -36, 0 }, Jaw = { -24, 0, 0 }, ShR = { 165, 0, -6 }, ElR = { 40, 0, 0 }, ShL = { -40, 0, -30 }, ElL = { 40, 0, 0 }, HipsP = { 0, 0.15, -0.6 } },
} }

C.Hantam = { keys = { -- dua tangan menghantam tanah
	{ p = 0.62, Spine = { 20, 0, 0 }, Neck = { -4, 0, 0 }, Jaw = { -36, 0, 0 }, ShR = { 182, 0, 16 }, ElR = { 44, 0, 0 }, ShL = { 182, 0, -16 }, ElL = { 44, 0, 0 }, WrR = { -16, 0, 0 }, WrL = { -16, 0, 0 }, HipsP = { 0, 0.35, 0.3 }, Chain = { -14, 0, 0 } },
	{ p = 1.0, Spine = { -58, 0, 0 }, Neck = { 40, 0, 0 }, Jaw = { -30, 0, 0 }, ShR = { 74, 0, 6 }, ElR = { 4, 0, 0 }, ShL = { 74, 0, -6 }, ElL = { 4, 0, 0 }, WrR = { 0, 0, 0 }, WrL = { 0, 0, 0 }, HipsP = { 0, -1.0, -0.5 }, Chain = { 12, 0, 0 } },
	{ p = 1.45, Spine = { -54, 0, 0 }, Neck = { 38, 0, 0 }, Jaw = { -14, 0, 0 }, ShR = { 70, 0, 8 }, ElR = { 8, 0, 0 }, ShL = { 70, 0, -8 }, ElL = { 8, 0, 0 }, WrR = { 0, 0, 0 }, WrL = { 0, 0, 0 }, HipsP = { 0, -0.95, -0.5 }, Chain = { 8, 0, 0 } },
} }

C.Putar = { spin = 360, keys = { -- sapuan ekor / tubuh berputar
	{ p = 0.5, Spine = { -26, -20, 0 }, ShR = { 30, 0, 80 }, ElR = { 30, 0, 0 }, ShL = { 30, 0, -80 }, ElL = { 30, 0, 0 }, HipsP = { 0, -0.6, 0 }, Chain = { 0, 6, 0 } },
	{ p = 1.0, Spine = { -30, 10, 0 }, Jaw = { -26, 0, 0 }, ShR = { 40, 0, 92 }, ElR = { 10, 0, 0 }, ShL = { 40, 0, -92 }, ElL = { 10, 0, 0 }, HipsP = { 0, -0.5, 0 }, Chain = { 0, -14, 0 } },
	{ p = 1.6, Spine = { -26, 6, 0 }, ShR = { 34, 0, 60 }, ElR = { 20, 0, 0 }, ShL = { 34, 0, -60 }, ElL = { 20, 0, 0 }, HipsP = { 0, -0.4, 0 }, Chain = { 0, -5, 0 } },
} }

C.Pusaran = { spin = 1440, keys = {
	{ p = 0.5, Spine = { -30, 0, 0 }, ShR = { 60, 0, 20 }, ElR = { 70, 0, 0 }, ShL = { 60, 0, -20 }, ElL = { 70, 0, 0 }, HipsP = { 0, -0.8, 0 }, Chain = { -10, 0, 0 } },
	{ p = 1.0, Spine = { -8, 0, 0 }, Jaw = { -34, 0, 0 }, ShR = { 20, 0, 88 }, ElR = { 6, 0, 0 }, ShL = { 20, 0, -88 }, ElL = { 6, 0, 0 }, HipsP = { 0, -0.2, 0 }, Chain = { 13, 0, 0 } },
	{ p = 1.85, Spine = { -8, 0, 0 }, Jaw = { -34, 0, 0 }, ShR = { 20, 0, 88 }, ElR = { 6, 0, 0 }, ShL = { 20, 0, -88 }, ElL = { 6, 0, 0 }, HipsP = { 0, -0.2, 0 }, Chain = { 13, 0, 0 } },
} }

C.Lempar = { keys = { -- lemparan / jerat satu tangan ke depan
	{ p = 0.65, Hips = { 0, -24, 0 }, Spine = { 14, -34, 0 }, Neck = { -4, 40, 0 }, Jaw = { -12, 0, 0 }, ShR = { 158, 0, 30 }, ElR = { 82, 0, 0 }, WrR = { -30, 0, 0 }, ShL = { 74, 0, -10 }, ElL = { 14, 0, 0 }, HipsP = { 0, -0.1, 0.5 }, Chain = { -8, 0, 0 } },
	{ p = 1.0, Hips = { 0, 20, 0 }, Spine = { -24, 28, 0 }, Neck = { 18, -30, 0 }, Jaw = { -36, 0, 0 }, ShR = { 100, 0, 0 }, ElR = { 2, 0, 0 }, WrR = { 10, 0, 0 }, ShL = { -30, 0, -30 }, ElL = { 50, 0, 0 }, HipsP = { 0, -0.35, -0.7 }, Chain = { 12, 0, 0 } },
	{ p = 1.5, Hips = { 0, 20, 0 }, Spine = { -22, 26, 0 }, Neck = { 18, -28, 0 }, Jaw = { -26, 0, 0 }, ShR = { 92, 0, 0 }, ElR = { 6, 0, 0 }, WrR = { 10, 0, 0 }, ShL = { -30, 0, -30 }, ElL = { 50, 0, 0 }, HipsP = { 0, -0.35, -0.6 }, Chain = { 10, 0, 0 } },
} }

C.Lompat = { keys = { -- melompat lalu mendarat dengan tinju
	{ p = 0.22, Spine = { -46, 0, 0 }, Neck = { 40, 0, 0 }, ShR = { -50, 0, 20 }, ElR = { 40, 0, 0 }, ShL = { -50, 0, -20 }, ElL = { 40, 0, 0 }, HipsP = { 0, -1.0, 0 } },
	{ p = 0.6, Spine = { 22, 0, 0 }, Neck = { -4, 0, 0 }, Jaw = { -40, 0, 0 }, ShR = { 190, 0, 14 }, ElR = { 60, 0, 0 }, ShL = { 190, 0, -14 }, ElL = { 60, 0, 0 }, HipsP = { 0, 0.3, 0 } },
	{ p = 1.0, Spine = { -60, 0, 0 }, Neck = { 44, 0, 0 }, Jaw = { -30, 0, 0 }, ShR = { 72, 0, 8 }, ElR = { 2, 0, 0 }, ShL = { 72, 0, -8 }, ElL = { 2, 0, 0 }, HipsP = { 0, -1.2, 0 } },
	{ p = 1.5, Spine = { -56, 0, 0 }, Neck = { 40, 0, 0 }, Jaw = { -10, 0, 0 }, ShR = { 70, 0, 8 }, ElR = { 6, 0, 0 }, ShL = { 70, 0, -8 }, ElL = { 6, 0, 0 }, HipsP = { 0, -1.1, 0 } },
} }

C.Terkam = { keys = {
	{ p = 0.7, Spine = { -14, 0, 0 }, Neck = { 30, 0, 0 }, Jaw = { -10, 0, 0 }, ShR = { -30, 0, 40 }, ElR = { 90, 0, 0 }, ShL = { -30, 0, -40 }, ElL = { 90, 0, 0 }, HipsP = { 0, -1.1, 0.7 }, Chain = { 8, 0, 0 } },
	{ p = 1.0, Spine = { -34, 0, 0 }, Neck = { 30, 0, 0 }, Jaw = { -46, 0, 0 }, ShR = { 132, 0, 14 }, ElR = { 10, 0, 0 }, WrR = { 0, 0, 0 }, ShL = { 132, 0, -14 }, ElL = { 10, 0, 0 }, WrL = { 0, 0, 0 }, HipsP = { 0, -0.5, -1.2 }, Chain = { -5, 0, 0 } },
	{ p = 1.6, Spine = { -30, 0, 0 }, Neck = { 30, 0, 0 }, Jaw = { -30, 0, 0 }, ShR = { 96, 0, -14 }, ElR = { 20, 0, 0 }, WrR = { 0, 0, 0 }, ShL = { 96, 0, 14 }, ElL = { 20, 0, 0 }, WrL = { 0, 0, 0 }, HipsP = { 0, -0.6, -0.8 }, Chain = { -4, 0, 0 } },
} }

C.Raung = { keys = { -- raungan: mutasi & ultimate
	{ p = 0.55, Spine = { -44, 0, 0 }, Neck = { -20, 0, 0 }, Jaw = { 0, 0, 0 }, ShR = { 50, 0, -10 }, ElR = { 100, 0, 0 }, ShL = { 50, 0, 10 }, ElL = { 100, 0, 0 }, HipsP = { 0, -0.9, 0 }, Chain = { -10, 0, 0 } },
	{ p = 1.0, Spine = { 22, 0, 0 }, Neck = { 28, 0, 0 }, Jaw = { -48, 0, 0 }, ShR = { 14, 0, 80 }, ElR = { 56, 0, 0 }, ShL = { 14, 0, -80 }, ElL = { 56, 0, 0 }, HipsP = { 0, 0.15, 0.1 }, Chain = { 10, 0, 0 } },
	{ p = 1.75, Spine = { 18, 0, 0 }, Neck = { 26, 0, 0 }, Jaw = { -44, 0, 0 }, ShR = { 12, 0, 74 }, ElR = { 60, 0, 0 }, ShL = { 12, 0, -74 }, ElL = { 60, 0, 0 }, HipsP = { 0, 0.1, 0.1 }, Chain = { 8, 0, 0 } },
} }

C.Cengkeram = { keys = { -- tangan menghujam tanah, tentakel/akar keluar
	{ p = 0.6, Spine = { 10, 0, 0 }, Neck = { 10, 0, 0 }, Jaw = { -20, 0, 0 }, ShR = { 140, 0, 40 }, ElR = { 50, 0, 0 }, ShL = { 140, 0, -40 }, ElL = { 50, 0, 0 }, HipsP = { 0, 0.2, 0 }, Chain = { -10, 0, 0 } },
	{ p = 1.0, Spine = { -56, 0, 0 }, Neck = { 46, 0, 0 }, Jaw = { -40, 0, 0 }, ShR = { 62, 0, 26 }, ElR = { 4, 0, 0 }, ShL = { 62, 0, -26 }, ElL = { 4, 0, 0 }, HipsP = { 0, -1.1, 0 }, Chain = { 12, 0, 0 } },
	{ p = 1.85, Spine = { -54, 0, 0 }, Neck = { 46, 0, 0 }, Jaw = { -36, 0, 0 }, ShR = { 60, 0, 26 }, ElR = { 4, 0, 0 }, ShL = { 60, 0, -26 }, ElL = { 4, 0, 0 }, HipsP = { 0, -1.1, 0 }, Chain = { 12, 0, 0 } },
} }

C.Terpukul = { keys = {
	{ p = 1.0, Spine = { 24, 14, 6 }, Neck = { 24, -10, 0 }, Jaw = { -26, 0, 0 }, ShR = { -16, 0, 40 }, ElR = { 50, 0, 0 }, ShL = { -16, 0, -40 }, ElL = { 50, 0, 0 }, HipsP = { 0, -0.2, 0.4 }, Chain = { -8, 0, 0 } },
} }

C.Melesat = { keys = { -- hindaran
	{ p = 1.0, Spine = { -30, 0, 0 }, Neck = { 26, 0, 0 }, ShR = { -46, 0, 24 }, ElR = { 40, 0, 0 }, ShL = { -46, 0, -24 }, ElL = { 40, 0, 0 }, HipsP = { 0, -0.7, 0 }, Chain = { 14, 0, 0 } },
} }

Poses.Clips = C

local BLOCK = {
	Spine = { -16, 0, 0 }, Neck = { 10, 0, 0 }, ShR = { 74, 0, -20 }, ElR = { 104, 0, -14 }, ShL = { 74, 0, 20 }, ElL = { 104, 0, 14 },
	Chain = { -6, 0, 0 },
} :: { [string]: Vec }

local function ease(name: string, a: number): number
	if name == "strike" then
		return a * a * a
	end
	return a * a * (3 - 2 * a)
end

local function mix(a: Vec, b: Vec, t: number): Vec
	return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t }
end

-- Fase aksi 0..2 dari waktu nyata
function Poses.phase(a: Action): number
	if a.t < a.windup then
		return a.t / math.max(a.windup, 1e-3)
	end
	return 1 + clamp((a.t - a.windup) / math.max(a.dur - a.windup, 1e-3), 0, 1)
end

-- Bobot campuran aksi terhadap gerak dasar
local function envelope(a: Action): number
	local inn = clamp(a.t / 0.07, 0, 1)
	local out = clamp((a.dur - a.t) / 0.16, 0, 1)
	return math.min(inn, out)
end

local function sample(clip: Clip, p: number, name: string): Vec?
	local prev: Key?, nxt: Key? = nil, nil
	for _, k in clip.keys do
		if k[name] then
			if k.p <= p then
				prev = k
			else
				nxt = k
				break
			end
		end
	end
	if prev and nxt then
		local a = (p - prev.p) / (nxt.p - prev.p)
		return mix(prev[name], nxt[name], ease(if nxt.p == 1 then "strike" else "smooth", a))
	end
	local only = prev or nxt
	return if only then only[name] else nil
end

local function ang(v: Vec): CFrame
	return CFrame.Angles(0, rad(v[2]), 0) * CFrame.Angles(rad(v[1]), 0, 0) * CFrame.Angles(0, 0, rad(v[3]))
end
-- Bahu: angkat ke samping (Z) dulu, lalu ayun (X)
local function angShoulder(v: Vec): CFrame
	return CFrame.Angles(rad(v[1]), 0, 0) * CFrame.Angles(0, 0, rad(v[3])) * CFrame.Angles(0, rad(v[2]), 0)
end

-- IK dua tulang: mengembalikan sudut paha, lutut, dan kemiringan samping
function Poses.solveLeg(l1: number, l2: number, x: number, y: number, z: number): (number, number, number)
	local side = math.atan2(x, -y)
	local down = math.sqrt(x * x + y * y)
	local fwd = -z
	local d = clamp(math.sqrt(down * down + fwd * fwd), math.abs(l1 - l2) + 0.05, (l1 + l2) * 0.999)
	local dir = math.atan2(fwd, down)
	local a = math.acos(clamp((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1))
	local kn = math.acos(clamp((l1 * l1 + l2 * l2 - d * d) / (2 * l1 * l2), -1, 1))
	return dir + a, -(math.pi - kn), side
end

function Poses.compute(id: string, rest: { [string]: Vector3 }, s: State): { [string]: CFrame }
	local st = Poses.Stance[id]
	local out: { [string]: CFrame } = {}
	local move = clamp(s.speed / st.run, 0, 1.25)
	local ground = 1 - s.air
	local tau = s.phase * math.pi * 2
	local act = s.action
	local clip = if act then C[act.clip] else nil
	local p, w = 0, 0
	if act and clip then
		p, w = Poses.phase(act), envelope(act)
	end

	local function layer(name: string, base: Vec): Vec
		local v = base
		if s.block > 0 and BLOCK[name] then
			v = mix(v, BLOCK[name], s.block)
		end
		if clip then
			local c = sample(clip, p, name)
			if c then
				-- monster yang condong (Raksur) tetap condong saat menyerang
				local tilt = (st.lean + 12) * 0.55
				if name == "Spine" then
					c = { c[1] + math.min(tilt, 0), c[2], c[3] }
				elseif string.sub(name, 1, 2) == "Sh" then
					c = { c[1] - math.min(tilt, 0) * 0.7, c[2], c[3] }
				end
				v = mix(v, c, w)
			end
		end
		return v
	end

	local breathe = sin(s.time * 1.9)
	local bobY = -math.abs(sin(tau)) * st.bob * move * ground + breathe * 0.06 * (1 - math.min(move, 1))
	local stunSway = s.stun * sin(s.time * 6)

	-- pinggul
	local hp = layer("HipsP", { 0, 0, 0 })
	local hipsRest = rest.Hips
	local hipsPos = hipsRest + Vector3.new(hp[1], -st.crouch - s.block * 0.4 - s.stun * 0.5 + bobY + hp[2], hp[3])
	local hipsV = layer("Hips", { 0, sin(tau) * st.sway * 0.5 * move, sin(tau) * 3 * move })
	local spin = 0
	if clip and clip.spin and act then
		spin = clip.spin * clamp((act.t / act.dur - 0.12) / 0.76, 0, 1)
	end
	local yaw = CFrame.Angles(0, rad(spin), 0)
	local hips = CFrame.new(hipsPos) * yaw * ang(hipsV)
	out.Hips = hips

	-- badan & kepala
	local r = st.rest
	out.Spine = CFrame.new(rest.Spine) * ang(layer("Spine", {
		st.lean - move * 9 * ground + breathe * 1.6 - s.stun * 16 + s.air * 6,
		-sin(tau) * st.sway * move,
		stunSway * 8,
	}))
	local neckBase = r.Neck or { 0, 0, 0 }
	out.Neck = CFrame.new(rest.Neck) * ang(layer("Neck", {
		neckBase[1] + move * 7 - s.stun * 26 - breathe * 1.2,
		sin(tau) * st.sway * 0.6 * move,
		stunSway * 10,
	}))
	if rest.Head then
		out.Head = CFrame.new(rest.Head) * ang(layer("Head", r.Head or { 0, 0, 0 }))
	end
	local jaw = r.Jaw or { 0, 0, 0 }
	out.Jaw = CFrame.new(rest.Jaw) * ang(layer("Jaw", { jaw[1] - 3 - breathe * 3 - s.stun * 18, 0, 0 }))

	-- lengan
	for _, sd in { "R", "L" } do
		local sg = if sd == "R" then 1 else -1
		local swing = sin(tau) * sg
		local sh, el, wr = r["Sh" .. sd], r["El" .. sd], r["Wr" .. sd]
		out["Sh" .. sd] = CFrame.new(rest["Sh" .. sd]) * angShoulder(layer("Sh" .. sd, {
			sh[1] - swing * st.armSwing * move + breathe * 2 - s.stun * 8,
			sh[2],
			sh[3] + sg * (breathe * 1.5 + s.air * 34),
		}))
		out["El" .. sd] = CFrame.new(rest["El" .. sd]) * ang(layer("El" .. sd, {
			el[1] + math.max(0, -swing) * 22 * move, el[2], el[3],
		}))
		out["Wr" .. sd] = CFrame.new(rest["Wr" .. sd]) * ang(layer("Wr" .. sd, wr))
	end

	-- kaki: telapak menapak tanah lewat IK
	local stride = st.stride * clamp(move, 0.3, 1.1) * math.min(move * 6, 1)
	for _, sd in { "R", "L" } do
		local off = if sd == "R" then 0 else 0.5
		local hipRest, kneeRest, ankRest = rest["Hip" .. sd], rest["Knee" .. sd], rest["Ank" .. sd]
		local l1, l2 = -kneeRest.Y, -ankRest.Y
		local ankleH = hipsRest.Y + hipRest.Y - l1 - l2
		local f = (s.phase + off) % 1
		local travel, lift
		if f < 0.5 then
			travel, lift = 0.25 - f, 0 -- menapak: bergerak mundur lurus
		else
			local q = (f - 0.5) * 2
			travel, lift = -0.25 + 0.5 * ease("smooth", q), sin(q * math.pi) * st.lift * math.min(move * 3, 1)
		end
		local reach = travel * stride
		local target = yaw * Vector3.new(
			hipRest.X * st.wide + s.dirX * reach,
			ankleH + lift,
			st.legZ + s.dirZ * reach + (if sd == "R" then 0.25 else -0.25) * (1 - math.min(move * 3, 1))
		)
		if s.air > 0 then
			local tuck = yaw * Vector3.new(hipRest.X * 1.2, ankleH + (if sd == "R" then 1.5 else 0.8), st.legZ + (if sd == "R" then -0.6 else 0.7))
			target = target:Lerp(tuck, s.air)
		end
		local loc = hips:PointToObjectSpace(target) - hipRest
		local thigh, knee, side = Poses.solveLeg(l1, l2, loc.X, loc.Y, loc.Z)
		out["Hip" .. sd] = CFrame.new(hipRest) * CFrame.Angles(0, 0, side) * CFrame.Angles(thigh, 0, 0)
		out["Knee" .. sd] = CFrame.new(kneeRest) * CFrame.Angles(knee, 0, 0)
		local toe = if f >= 0.5 then -sin((f - 0.5) * 2 * math.pi) * 0.6 * math.min(move * 2, 1) else 0
		out["Ank" .. sd] = CFrame.new(ankRest) * CFrame.Angles(-(thigh + knee) - rad(hipsV[1]) + toe * ground - s.air * 0.5, 0, 0)
			* CFrame.Angles(0, 0, -side - rad(hipsV[3]))
	end

	-- ekor & tentakel
	if st.chains then
		local extra = layer("Chain", { 0, 0, 0 })
		for ci, ch in st.chains do
			for i = 1, ch.n do
				local b = ch.base[i]
				local t = s.time * ch.speed * (1 + move * 0.8) - i * ch.lag + ci * 1.3
				local wag = sin(t)
				local name = ch.prefix .. i
				out[name] = CFrame.new(rest[name]) * ang({
					b[1] + wag * ch.amp[1] + extra[1] + (if i > 1 then move * ch.drag * 0.4 else move * ch.drag),
					b[2] + wag * ch.amp[2] + extra[2] - sin(tau - i * 0.5) * 4 * move * (if ch.amp[2] > 0 then 1 else 0),
					b[3] + cos(t * 0.8) * ch.amp[3] + extra[3],
				})
			end
		end
	end
	return out
end

return Poses
