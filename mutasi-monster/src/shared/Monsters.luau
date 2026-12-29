--!strict
-- Data tiap monster. Tambah monster baru = tambah entri di sini + model + sikap di Poses.
export type Swing = {
	clip: string, windup: number, dur: number, dmg: number, range: number, angle: number,
	lunge: number, knock: number, up: number, stun: number, finisher: boolean?,
}
export type SkillInfo = { name: string, desc: string, cd: number }
export type Monster = {
	id: string, name: string, title: string, desc: string, role: string,
	health: number, speed: number, jump: number, radius: number, height: number, weight: number,
	color: Color3, accent: Color3, dark: Color3,
	combo: { Swing }, skills: { [string]: SkillInfo },
}

local rgb = Color3.fromRGB

local Monsters: { [string]: Monster } = {
	Kalarak = {
		id = "Kalarak", name = "KALARAK", title = "Penjerat Liang", role = "Pengendali",
		desc = "Buta, tapi merasakan setiap langkah. Empat tungkai tombaknya menarik mangsa mendekat.",
		health = 270, speed = 22, jump = 11, radius = 2.4, height = 8, weight = 1,
		color = rgb(150, 74, 66), accent = rgb(255, 186, 50), dark = rgb(38, 22, 24),
		combo = {
			{ clip = "CakarR", windup = 0.17, dur = 0.40, dmg = 9, range = 10, angle = 65, lunge = 24, knock = 10, up = 0, stun = 0.42 },
			{ clip = "CakarL", windup = 0.17, dur = 0.40, dmg = 9, range = 10, angle = 65, lunge = 24, knock = 10, up = 0, stun = 0.42 },
			{ clip = "Angkat", windup = 0.20, dur = 0.46, dmg = 11, range = 10, angle = 60, lunge = 26, knock = 8, up = 14, stun = 0.55 },
			{ clip = "Putar", windup = 0.26, dur = 0.72, dmg = 17, range = 13, angle = 180, lunge = 12, knock = 62, up = 24, stun = 0.7, finisher = true },
		},
		skills = {
			Q = { name = "Jerat Urat", desc = "Urat melesat dan menyeret musuh ke hadapanmu.", cd = 7 },
			E = { name = "Pusaran Tombak", desc = "Berputar dengan semua tungkai. Kena berkali-kali.", cd = 10 },
			R = { name = "Liang Tombak", desc = "Tungkai raksasa menghujam keluar dari tanah di sekelilingmu.", cd = 4 },
		},
	},
	Gergas = {
		id = "Gergas", name = "GERGAS", title = "Raksasa Kuburan", role = "Penghancur",
		desc = "Tulang belulang yang disatukan bara. Lambat, tebal, dan gadanya meremukkan.",
		health = 400, speed = 17, jump = 9, radius = 3.2, height = 9, weight = 0.55,
		color = rgb(198, 176, 138), accent = rgb(255, 90, 34), dark = rgb(34, 25, 24),
		combo = {
			{ clip = "TinjuR", windup = 0.24, dur = 0.54, dmg = 14, range = 11, angle = 55, lunge = 22, knock = 18, up = 0, stun = 0.5 },
			{ clip = "TinjuL", windup = 0.24, dur = 0.54, dmg = 14, range = 11, angle = 55, lunge = 22, knock = 18, up = 0, stun = 0.5 },
			{ clip = "Hantam", windup = 0.36, dur = 0.90, dmg = 27, range = 13, angle = 85, lunge = 20, knock = 58, up = 36, stun = 0.9, finisher = true },
		},
		skills = {
			Q = { name = "Gada Jatuh", desc = "Melompat ke sasaran dan menghantam tanah.", cd = 9 },
			E = { name = "Retakan Bara", desc = "Retakan bara merambat lurus ke depan dan membakar.", cd = 8 },
			R = { name = "Rusuk Meledak", desc = "Buka sangkar rusuk dan ledakkan bara ke seluruh area.", cd = 4 },
		},
	},
	Raksur = {
		id = "Raksur", name = "RAKSUR", title = "Penguntit Malam", role = "Pembunuh",
		desc = "Cepat dan senyap. Serang, hilang, lalu muncul lagi di belakang musuh.",
		health = 215, speed = 29, jump = 15, radius = 2.4, height = 7, weight = 1.15,
		color = rgb(110, 118, 130), accent = rgb(255, 106, 24), dark = rgb(26, 28, 36),
		combo = {
			{ clip = "CakarR", windup = 0.12, dur = 0.29, dmg = 7, range = 10, angle = 60, lunge = 34, knock = 6, up = 0, stun = 0.36 },
			{ clip = "CakarL", windup = 0.12, dur = 0.29, dmg = 7, range = 10, angle = 60, lunge = 34, knock = 6, up = 0, stun = 0.36 },
			{ clip = "CakarR", windup = 0.12, dur = 0.29, dmg = 7, range = 10, angle = 60, lunge = 34, knock = 6, up = 0, stun = 0.36 },
			{ clip = "Terkam", windup = 0.15, dur = 0.36, dmg = 9, range = 11, angle = 55, lunge = 46, knock = 8, up = 10, stun = 0.5 },
			{ clip = "Putar", windup = 0.22, dur = 0.62, dmg = 15, range = 13, angle = 180, lunge = 10, knock = 55, up = 26, stun = 0.7, finisher = true },
		},
		skills = {
			Q = { name = "Terkam Bayang", desc = "Melesat menembus musuh. Kebal selama melesat.", cd = 5 },
			E = { name = "Cakar Rantai", desc = "Cakar bayangan menyambar lalu melompat ke musuh lain.", cd = 8 },
			R = { name = "Malam Bertaring", desc = "Menghilang dan menebas bertubi-tubi dari segala arah.", cd = 4 },
		},
	},
	Borokh = {
		id = "Borokh", name = "BOROKH", title = "Pembawa Wabah", role = "Penyintas",
		desc = "Tubuhnya sarang penyakit. Meracuni, mengikat, dan mengisap nyawa lawan.",
		health = 320, speed = 19, jump = 9, radius = 2.9, height = 8, weight = 0.75,
		color = rgb(140, 142, 88), accent = rgb(196, 255, 60), dark = rgb(36, 36, 26),
		combo = {
			{ clip = "CakarR", windup = 0.21, dur = 0.47, dmg = 11, range = 11, angle = 65, lunge = 20, knock = 12, up = 0, stun = 0.46 },
			{ clip = "CakarL", windup = 0.21, dur = 0.47, dmg = 11, range = 11, angle = 65, lunge = 20, knock = 12, up = 0, stun = 0.46 },
			{ clip = "TinjuR", windup = 0.22, dur = 0.50, dmg = 13, range = 11, angle = 55, lunge = 22, knock = 16, up = 6, stun = 0.55 },
			{ clip = "Hantam", windup = 0.32, dur = 0.80, dmg = 21, range = 12, angle = 80, lunge = 16, knock = 56, up = 28, stun = 0.8, finisher = true },
		},
		skills = {
			Q = { name = "Muntahan Wabah", desc = "Lempar kantung nanah yang meninggalkan kabut racun.", cd = 7 },
			E = { name = "Usus Penghisap", desc = "Sulur daging mengikat musuh di depan dan memulihkan nyawamu.", cd = 10 },
			R = { name = "Wabah Besar", desc = "Mulut perut terbuka: racun berdenyut, nyawamu pulih.", cd = 4 },
		},
	},
}

local Order = { "Raksur", "Kalarak", "Gergas", "Borokh" }

return { List = Monsters, Order = Order }
