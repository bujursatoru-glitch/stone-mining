--!nocheck
-- BOROKH: pembawa wabah. Bungkuk, satu lengan membengkak, mulut kedua di perut, bisul menyala.
return function(Kit, An)
	local c = Color3.fromRGB
	local S = { otot = "otot", gelap = "gelap", terang = "terang", cakar = "cakar" }
	local k = Kit.new("Borokh", {
		otot = { c(122, 124, 78), "SmoothPlastic" },
		gelap = { c(56, 56, 40), "SmoothPlastic" },
		terang = { c(164, 158, 104), "SmoothPlastic" },
		luka = { c(122, 48, 52), "SmoothPlastic" },
		mulut = { c(66, 16, 26), "SmoothPlastic" },
		bisul = { c(196, 255, 60), "Neon" },
		selaput = { c(204, 196, 96), "Glass", 0.3 },
		gigi = { c(214, 200, 150), "SmoothPlastic" },
		cakar = { c(48, 42, 34), "SmoothPlastic", 0, 0.1 },
		jamur = { c(98, 74, 66), "Slate" },
		jamur2 = { c(154, 118, 96), "Slate" },
	}, An.skeleton({ hipY = 3.75, neck = { 2.85, -0.95 }, jaw = { 0.1, -0.35 }, sh = { 2.05, 2.5 }, arm = { 1.95, 1.95 }, hipX = 0.88, leg = { 1.6, 1.5 } }))
	An.torso(k, S, 1.32, 1.08, 1.35, { openBelly = true })
	An.hips(k, S, 1.35, 1.1, 1.3)
	An.arm(k, S, "R", 1.95, 1.95, 1.25)
	An.arm(k, S, "L", 1.95, 1.95, 1.75)
	An.hand(k, S, "R", 1.25, 4, 1.6)
	An.hand(k, S, "L", 1.9, 3, 1.9)
	An.leg(k, S, 1.6, 1.5, 1.45)
	An.foot(k, S, 1.4, 0.55)

	-- perut buncit dengan mulut kedua yang tegak
	k:add("Spine", "e", { 2.9, 2.3, 2.1 }, { 0, 0.55, -0.4 }, nil, "otot")
	k:add("Spine", "e", { 1.15, 1.95, 0.9 }, { 0, 0.62, -1.12 }, nil, "mulut")
	k:add("Spine", "e", { 0.45, 1.1, 0.5 }, { 0, 0.55, -1.36 }, nil, "bisul")
	k:pair("Spine", "e", { 0.46, 2.0, 0.6 }, { 0.58, 0.62, -1.32 }, { 0, -10, 7 }, "luka")
	for i = 0, 5 do
		local y = 1.35 - i * 0.29
		local bow = math.sin((i + 0.5) / 6 * math.pi)
		k:pair("Spine", "e", { 0.62, 0.17, 0.17 }, { 0.2 + bow * 0.16, y, -1.58 }, { 0, 12, (i % 2 == 0 and -10 or 8) }, "gigi")
	end
	-- bisul
	local function bisul(b, x, y, z, s)
		k:add(b, "e", { s * 1.35, s * 1.35, s * 1.35 }, { x, y, z }, nil, "luka")
		k:add(b, "s", { s * 0.95, s * 0.95, s * 0.95 }, { x * 1.02, y + s * 0.18, z + (z < 0 and -1 or 1) * s * 0.3 }, nil, "bisul")
	end
	bisul("Spine", 1.15, 1.95, -0.98, 0.34)
	bisul("Spine", 0.85, 2.4, -0.98, 0.24)
	bisul("Spine", -1.35, 1.2, -0.75, 0.28)
	bisul("Spine", 1.45, 0.6, -0.65, 0.3)
	bisul("Spine", 0.7, 2.3, 1.25, 0.5)
	bisul("Spine", 0.1, 1.6, 1.3, 0.36)
	bisul("Spine", 1.1, 1.4, 1.1, 0.32)
	bisul("HipR", 0.45, -0.6, -0.4, 0.24)
	bisul("HipL", -0.35, -0.9, -0.45, 0.3)
	bisul("ElR", 0.35, -0.5, -0.32, 0.2)
	-- lengan kiri bengkak: kantung di siku & lengan bawah
	k:add("ElL", "e", { 1.55, 1.7, 1.55 }, { -0.1, -0.75, 0 }, nil, "otot")
	k:add("ElL", "e", { 1.0, 1.05, 0.95 }, { -0.45, -0.7, -0.35 }, nil, "selaput")
	k:add("ElL", "s", { 0.62, 0.62, 0.62 }, { -0.5, -0.7, -0.38 }, nil, "bisul")
	bisul("ShL", -0.62, -0.7, -0.3, 0.32)
	bisul("ElL", 0.45, -1.2, -0.55, 0.26)
	bisul("WrL", -0.3, -0.25, -0.35, 0.24)
	-- jamur rak menumpuk di bahu kiri dan punggung
	for i = 0, 3 do
		k:add("ShL", "e", { 1.8 - i * 0.3, 0.3, 1.6 - i * 0.22 }, { -0.35 + i * 0.12, 0.55 + i * 0.36, 0.15 }, { 8, i * 30, 14 - i * 4 }, i % 2 == 0 and "jamur" or "jamur2")
		k:add("ShL", "e", { 1.5 - i * 0.28, 0.12, 1.35 - i * 0.2 }, { -0.33 + i * 0.12, 0.43 + i * 0.36, 0.13 }, { 8, i * 30, 14 - i * 4 }, "bisul")
	end
	for i = 0, 2 do
		k:add("Spine", "e", { 1.5 - i * 0.25, 0.28, 1.1 }, { -0.75 + i * 0.1, 1.3 + i * 0.6, 1.35 }, { -12, 10, 6 }, i % 2 == 0 and "jamur2" or "jamur")
	end
	k:horn("ShR", { 0.45, 0.5, 0.1 }, { 10, -50 }, { 8, 6 }, 1.0, 0.2, 3, "terang", "cakar")
	k:horn("Spine", { 0.6, 2.95, 0.9 }, { 46, -16 }, { -8, 0 }, 1.1, 0.18, 3, "terang", "cakar")

	-- kepala kecil, cekung, miring ke depan
	k:add("Neck", "e", { 1.2, 1.2, 1.4 }, { 0, 0.05, 0.4 }, { 36, 0, 0 }, "otot")
	k:add("Neck", "e", { 1.2, 1.25, 1.3 }, { 0, 0.6, -0.1 }, nil, "otot")
	k:add("Neck", "e", { 0.8, 0.5, 0.9 }, { 0.14, 1.1, 0.02 }, { 0, 0, -10 }, "luka") -- tempurung terbuka
	k:add("Neck", "s", { 0.4, 0.4, 0.4 }, { 0.22, 1.24, -0.05 }, nil, "bisul")
	k:add("Neck", "e", { 1.05, 0.28, 0.5 }, { 0, 0.86, -0.58 }, { 0, 0, 0 }, "terang")
	k:pair("Neck", "e", { 0.4, 0.34, 0.34 }, { 0.3, 0.64, -0.62 }, nil, "gelap")
	k:add("Neck", "s", { 0.25, 0.25, 0.25 }, { 0.3, 0.64, -0.74 }, nil, "bisul")
	k:add("Neck", "s", { 0.15, 0.15, 0.15 }, { -0.3, 0.62, -0.76 }, nil, "bisul")
	k:pair("Neck", "e", { 0.14, 0.22, 0.2 }, { 0.09, 0.42, -0.74 }, { 0, 0, 10 }, "gelap")
	k:add("Neck", "e", { 0.9, 0.35, 0.5 }, { 0, 0.18, -0.52 }, nil, "mulut")
	for i = -2, 2 do
		k:add("Neck", "e", { 0.13, i % 2 == 0 and 0.32 or 0.22, 0.13 }, { i * 0.17, 0.22, -0.72 + math.abs(i) * 0.05 }, { 0, 0, i * 5 }, "gigi")
	end
	k:add("Jaw", "e", { 1.0, 0.42, 0.85 }, { 0.04, -0.2, -0.08 }, { 0, 0, -4 }, "otot")
	k:pair("Jaw", "e", { 0.18, 0.5, 0.18 }, { 0.34, 0.05, -0.38 }, { 0, 0, -8 }, "gigi")
	for i = -1, 1 do
		k:add("Jaw", "e", { 0.12, 0.24, 0.12 }, { i * 0.16, 0.0, -0.44 }, nil, "gigi")
	end
	k:emitter("Spine", { at = { 0, 1.2, 0 }, texture = "rbxasset://textures/particles/smoke_main.dds", color = c(150, 190, 70), rate = 6, life = { 1, 1.8 }, speed = { 0.6, 1.8 }, size = { 1.2, 3 }, alpha = 0.78 })
	k:trail("WrR", { 0, -0.3, 0 }, { 0, -2, -0.5 }, c(200, 255, 80))
	k:trail("WrL", { 0, -0.4, 0 }, { 0, -2.6, -0.5 }, c(200, 255, 80))
	k:light("Spine", c(190, 255, 80), 11, 1.1)
	return k
end
