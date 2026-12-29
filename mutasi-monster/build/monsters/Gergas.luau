--!nocheck
-- GERGAS: raksasa kuburan. Tengkorak binatang bertanduk, sangkar rusuk berisi bara, lengan gada tulang.
return function(Kit, An)
	local c = Color3.fromRGB
	local S = { otot = "otot", gelap = "gelap", terang = "terang", cakar = "tulang" }
	local k = Kit.new("Gergas", {
		otot = { c(72, 50, 42), "SmoothPlastic" },
		gelap = { c(34, 25, 24), "SmoothPlastic" },
		terang = { c(104, 74, 58), "SmoothPlastic" },
		tulang = { c(198, 176, 138), "Limestone" },
		tulang2 = { c(148, 122, 90), "Limestone" },
		tua = { c(92, 72, 54), "Limestone" },
		bara = { c(255, 74, 26), "Neon" },
		bara2 = { c(255, 170, 60), "Neon" },
	}, An.skeleton({ hipY = 4.1, neck = { 3.3, -0.95 }, jaw = { 0.15, -0.5 }, sh = { 2.45, 2.85 }, arm = { 2.1, 2.0 }, hipX = 0.95, leg = { 1.8, 1.65 } }))
	An.torso(k, S, 1.5, 1.2, 1.4, { openChest = true, noVertebra = true })
	An.hips(k, S, 1.4, 1.1, 1.3)
	An.arm(k, S, "R", 2.1, 2.0, 1.65)
	An.arm(k, S, "L", 2.1, 2.0, 1.45)
	An.leg(k, S, 1.8, 1.65, 1.6)
	An.foot(k, S, 1.5, 0.55)

	-- inti bara dalam sangkar rusuk
	k:add("Spine", "e", { 1.5, 1.7, 1.0 }, { 0, 2.35, -1.05 }, nil, "bara")
	k:add("Spine", "e", { 0.8, 1.0, 0.6 }, { 0, 2.35, -1.35 }, nil, "bara2")
	k:add("Spine", "e", { 0.4, 2.0, 0.35 }, { 0, 2.35, -1.78 }, { -4, 0, 0 }, "tulang")
	for i = 0, 4 do
		local y = 3.15 - i * 0.42
		local w = 1.0 - math.abs(i - 1.5) * 0.05
		k:pair("Spine", "e", { 1.1 * w, 0.24, 0.3 }, { 0.62, y - 0.02, -1.62 }, { 0, -20, 14 }, "tulang")
		k:pair("Spine", "e", { 1.0 * w, 0.23, 0.32 }, { 1.38, y + 0.05, -1.08 }, { 0, -58, 2 }, "tulang2")
		k:pair("Spine", "e", { 0.9 * w, 0.22, 0.32 }, { 1.76, y + 0.02, -0.25 }, { 0, -88, 0 }, "tua")
	end
	k:pair("Spine", "e", { 2.0, 0.34, 0.42 }, { 1.05, 3.5, -0.8 }, { 0, -16, 6 }, "tulang")
	-- tulang belakang besar berduri
	for i = 0, 5 do
		local y = 0.3 + i * 0.6
		local z = 1.05 + math.sin(i / 5 * 2.6) * 0.45
		k:add("Spine", "e", { 0.7, 0.5, 0.6 }, { 0, y, z }, nil, "tulang2")
		k:horn("Spine", { 0, y, z + 0.1 }, { 62 - i * 5, 0 }, { -9, 0 }, 1.0 + i * 0.22, 0.24, 3, "tulang2", "tulang")
	end
	k:pair("Spine", "e", { 1.5, 1.9, 0.5 }, { 1.1, 2.5, 1.2 }, { -8, 14, -10 }, "tua")

	-- bahu: lempeng panggul makhluk lain, sengaja berat sebelah
	k:add("ShR", "e", { 2.3, 0.95, 2.3 }, { 0.35, 0.75, 0 }, { 0, 0, -20 }, "tulang")
	k:add("ShR", "e", { 1.8, 0.7, 1.9 }, { 0.85, 0.3, 0 }, { 0, 0, -42 }, "tulang2")
	k:horn("ShR", { 0.5, 1.0, -0.2 }, { -4, -40 }, { 6, 8 }, 2.2, 0.34, 4, "tulang2", "tulang")
	k:horn("ShR", { 0.9, 0.8, 0.5 }, { 26, -70 }, { 4, 6 }, 1.6, 0.28, 4, "tulang2", "tulang")
	k:add("ShL", "e", { 1.9, 0.8, 1.9 }, { -0.3, 0.68, 0 }, { 0, 0, 22 }, "tulang2")
	k:horn("ShL", { -0.6, 0.8, 0 }, { 0, 60 }, { 6, -8 }, 1.3, 0.26, 3, "tulang2", "tulang")

	-- lengan kanan = gada tulang raksasa
	k:add("ElR", "e", { 1.5, 1.9, 1.5 }, { 0.05, -1.1, 0 }, nil, "tua")
	k:add("WrR", "e", { 2.3, 2.1, 2.3 }, { 0, -0.7, 0 }, nil, "tulang")
	k:add("WrR", "e", { 1.9, 1.5, 1.9 }, { 0, -1.5, 0 }, nil, "tulang2")
	for i = 0, 5 do
		local a = i * 60
		k:horn("WrR", { math.sin(math.rad(a)) * 0.9, -0.8 - (i % 2) * 0.55, math.cos(math.rad(a)) * 0.9 }, { 96, a }, { 0, 0 }, 1.0, 0.27, 2, "tulang2", "tulang")
	end
	k:add("WrR", "e", { 1.6, 0.16, 1.7 }, { 0, -0.2, 0 }, nil, "bara")
	k:horn("WrR", { 0, -2.0, 0 }, { 180, 0 }, { 0, 0 }, 0.9, 0.32, 2, "tulang2", "tulang")
	-- tangan kiri bercakar
	An.hand(k, S, "L", 1.6, 4, 1.7)
	k:add("ElL", "e", { 0.8, 1.7, 1.0 }, { -0.45, -0.9, 0.1 }, nil, "tulang2")
	k:horn("ElL", { -0.2, -0.3, 0.6 }, { 140, 0 }, { -8, 0 }, 1.3, 0.22, 3, "tulang2", "tulang")
	k:both("Hip", "e", { 0.8, 1.4, 1.2 }, { 0.55, -0.7, -0.05 }, { 0, 0, 4 }, "tulang2")
	k:both("Knee", "e", { 0.95, 1.0, 0.6 }, { 0, 0.05, -0.55 }, nil, "tulang")
	k:both("Knee", "e", { 0.6, 1.3, 0.4 }, { 0, -0.9, -0.5 }, nil, "tulang2")

	-- tengkorak binatang panjang, tanduk melebar ke bawah lalu maju
	k:add("Neck", "e", { 1.3, 1.3, 1.5 }, { 0, 0.1, 0.45 }, { 30, 0, 0 }, "gelap")
	k:add("Neck", "e", { 1.35, 1.1, 1.35 }, { 0, 0.75, -0.1 }, nil, "tulang")
	k:add("Neck", "e", { 0.85, 0.72, 1.75 }, { 0, 0.42, -1.0 }, { -22, 0, 0 }, "tulang")
	k:add("Neck", "e", { 0.32, 0.2, 1.5 }, { 0, 0.78, -1.0 }, { -22, 0, 0 }, "tulang2")
	k:pair("Neck", "e", { 0.2, 0.2, 0.5 }, { 0.16, 0.28, -1.72 }, { -30, 0, 0 }, "gelap")
	k:pair("Neck", "e", { 0.42, 0.44, 0.5 }, { 0.47, 0.72, -0.62 }, { 0, -30, 0 }, "gelap")
	k:pair("Neck", "s", { 0.24, 0.24, 0.24 }, { 0.5, 0.72, -0.8 }, nil, "bara")
	k:pair("Neck", "e", { 0.6, 0.25, 0.7 }, { 0.48, 1.0, -0.55 }, { -10, -24, 18 }, "tulang2")
	for i = 0, 4 do
		k:pair("Neck", "e", { 0.12, 0.3, 0.16 }, { 0.32 - i * 0.03, 0.12 - i * 0.07, -0.75 - i * 0.2 }, nil, "tulang2")
	end
	k:horn("Neck=", { 0.6, 1.05, 0 }, { 24, -78 }, { -14, -17 }, 3.6, 0.36, 8, "tua", "tulang")
	k:horn("Neck=", { 0.42, 1.25, 0.2 }, { 38, -20 }, { -6, 0 }, 1.1, 0.2, 3, "tua", "tulang")
	k:add("Jaw", "e", { 0.8, 0.34, 1.7 }, { 0, -0.3, -0.35 }, { -18, 0, 0 }, "tulang2")
	for i = 0, 3 do
		k:pair("Jaw", "e", { 0.12, 0.3, 0.14 }, { 0.28 - i * 0.03, -0.1 - i * 0.07, -0.45 - i * 0.2 }, nil, "tulang")
	end
	k:emitter("Spine", { at = { 0, 2.3, -1.2 }, texture = "rbxasset://textures/particles/fire_main.dds", color = c(255, 110, 40), rate = 14, life = { 0.4, 0.8 }, speed = { 2, 4 }, size = { 0.7, 0.1 }, alpha = 0.3, glow = 1 })
	k:trail("WrR", { 0, 0, 0 }, { 0, -2.4, 0 }, c(255, 120, 50))
	k:trail("WrL", { 0, -0.4, 0 }, { 0, -2.4, -0.4 }, c(255, 120, 50))
	k:light("Spine", c(255, 90, 40), 14, 1.8)
	return k
end
