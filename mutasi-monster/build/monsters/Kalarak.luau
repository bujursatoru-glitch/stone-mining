--!nocheck
-- KALARAK: penjerat bawah tanah. Tanpa mata, bertudung cangkang, empat tungkai tombak di punggung.
return function(Kit, An)
	local c = Color3.fromRGB
	local S = { otot = "otot", gelap = "gelap", terang = "terang", cakar = "cakar" }
	local k = Kit.new("Kalarak", {
		otot = { c(122, 62, 58), "SmoothPlastic" },
		gelap = { c(54, 28, 32), "SmoothPlastic" },
		terang = { c(166, 104, 88), "SmoothPlastic" },
		cakar = { c(30, 34, 30), "SmoothPlastic", 0, 0.15 },
		cangkang = { c(38, 46, 42), "SmoothPlastic", 0, 0.14 },
		cangkang2 = { c(66, 78, 66), "SmoothPlastic", 0, 0.1 },
		kuning = { c(255, 186, 50), "Neon" },
		gigi = { c(230, 214, 178), "SmoothPlastic" },
		mulut = { c(120, 24, 40), "SmoothPlastic" },
	}, An.skeleton({ hipY = 4.15, neck = { 2.85, -0.3 }, jaw = { 0.2, -0.35 }, sh = { 1.6, 2.35 }, arm = { 1.9, 1.95 }, hipX = 0.68, leg = { 1.9, 1.7 } }))
	An.torso(k, S, 1.02, 1.02, 1.0)
	An.hips(k, S, 1, 1, 1)
	for _, s in { "R", "L" } do
		An.arm(k, S, s, 1.9, 1.95, 1.02)
		An.hand(k, S, s, 1.05, 3, 1.7)
	end
	An.leg(k, S, 1.9, 1.7, 1.12)
	An.foot(k, S, 1.1, 0.45)
	-- lempeng cangkang di bahu, lengan, dan tulang kering
	k:both("Sh", "e", { 1.35, 0.7, 1.4 }, { 0.22, 0.4, 0 }, { 0, 0, -28 }, "cangkang")
	k:both("Sh", "e", { 1.1, 0.5, 1.15 }, { 0.5, 0.05, 0 }, { 0, 0, -48 }, "cangkang2")
	k:both("El", "e", { 0.5, 1.5, 0.75 }, { 0.32, -0.8, 0.08 }, { 0, 0, -4 }, "cangkang")
	k:horn("El*", { 0.42, -0.5, 0.25 }, { 130, -60 }, { -8, 0 }, 0.8, 0.13, 3, "cangkang2", "cakar")
	k:both("Knee", "e", { 0.55, 1.25, 0.4 }, { 0, -0.5, -0.3 }, nil, "cangkang")
	k:pair("Spine", "e", { 0.35, 0.12, 0.2 }, { 0.42, 1.62, -0.98 }, { 0, -20, 24 }, "kuning")
	k:pair("Spine", "e", { 0.3, 0.1, 0.2 }, { 0.42, 1.12, -0.9 }, { 0, -20, 24 }, "kuning")

	-- kepala: tudung cangkang sabit, mulut tegak di bawahnya
	k:add("Neck", "e", { 1.0, 1.1, 1.0 }, { 0, 0.1, 0.05 }, { 10, 0, 0 }, "gelap")
	k:pair("Neck", "e", { 0.3, 1.2, 0.34 }, { 0.36, 0.05, -0.28 }, { 14, 0, 16 }, "otot")
	k:add("Neck", "e", { 1.35, 1.45, 1.25 }, { 0, 0.72, -0.1 }, nil, "otot")
	k:add("Neck", "e", { 0.62, 1.2, 0.5 }, { 0, 0.42, -0.58 }, { 6, 0, 0 }, "mulut")
	k:pair("Neck", "e", { 0.34, 1.3, 0.55 }, { 0.4, 0.42, -0.52 }, { 6, -14, -4 }, "terang") -- bibir tegak
	for i = 0, 4 do
		k:pair("Neck", "e", { 0.34, 0.09, 0.1 }, { 0.19, 0.86 - i * 0.2, -0.78 + i * 0.02 }, { 0, 20, i % 2 * 10 }, "gigi")
	end
	-- jambul cangkang menyapu ke belakang
	k:add("Neck", "e", { 1.45, 0.85, 1.7 }, { 0, 1.2, 0.0 }, { -18, 0, 0 }, "cangkang")
	k:add("Neck", "e", { 1.15, 0.7, 2.5 }, { 0, 1.62, 0.85 }, { -26, 0, 0 }, "cangkang2")
	k:add("Neck", "e", { 0.7, 0.5, 2.3 }, { 0, 2.15, 1.75 }, { -30, 0, 0 }, "cangkang")
	k:add("Neck", "e", { 0.16, 0.4, 3.0 }, { 0, 1.98, 0.95 }, { -27, 0, 0 }, "cakar")
	k:pair("Neck", "e", { 0.4, 0.95, 1.7 }, { 0.72, 1.0, 0.35 }, { -14, 12, 14 }, "cangkang")
	k:horn("Neck=", { 0.72, 1.25, 0.6 }, { 62, 24 }, { 5, 0 }, 1.9, 0.2, 5, "cangkang2", "cakar")
	k:horn("Neck=", { 0.8, 0.75, 0.4 }, { 82, 40 }, { 6, 0 }, 1.3, 0.16, 4, "cangkang", "cakar")
	for i = -2, 2 do -- celah peraba menyala di tepi tudung
		k:add("Neck", "e", { 0.24, 0.08, 0.16 }, { i * 0.34, 1.02 + math.abs(i) * 0.02, -1.0 + math.abs(i) * 0.11 }, { 0, -i * 16, 0 }, "kuning")
	end
	k:horn("Jaw=", { 0.42, -0.1, -0.2 }, { 212, -34 }, { 24, 14 }, 1.25, 0.17, 4, "cangkang2", "cakar") -- taring rahang
	k:add("Jaw", "e", { 0.7, 0.4, 0.6 }, { 0, -0.3, 0 }, nil, "gelap")

	-- empat tungkai tombak
	local defs = { TA = { 0.7, 2.5, 0.75 }, TB = { -0.7, 2.5, 0.75 }, TC = { 0.65, 1.5, 0.8 }, TD = { -0.65, 1.5, 0.8 } }
	for _, n in { "TA", "TB", "TC", "TD" } do
		local d = defs[n]
		k:bone(n .. 1, "Spine", d[1], d[2], d[3])
		k:add(n .. 1, "e", { 0.62, 0.62, 0.62 }, { 0, 0, 0 }, nil, "terang")
		k:add(n .. 1, "e", { 0.42, 2.2, 0.46 }, { 0, 0.95, 0 }, nil, "otot")
		k:add(n .. 1, "e", { 0.34, 1.7, 0.4 }, { 0, 1.0, 0.12 }, nil, "cangkang")
		k:bone(n .. 2, n .. 1, 0, 1.95, 0)
		k:add(n .. 2, "e", { 0.44, 0.44, 0.44 }, { 0, 0, 0 }, nil, "kuning")
		k:add(n .. 2, "e", { 0.36, 2.6, 0.4 }, { 0, 1.15, 0 }, nil, "cangkang")
		k:horn(n .. 2, { 0, 0.5, 0.15 }, { 60, 0 }, { -6, 0 }, 0.6, 0.09, 2, "cangkang2", "cakar")
		k:horn(n .. 2, { 0, 1.2, 0.15 }, { 60, 0 }, { -6, 0 }, 0.5, 0.08, 2, "cangkang2", "cakar")
		k:bone(n .. 3, n .. 2, 0, 2.3, 0)
		k:add(n .. 3, "e", { 0.36, 0.4, 0.36 }, { 0, 0, 0 }, nil, "cangkang2")
		k:horn(n .. 3, { 0, 0, 0 }, { 0, 0 }, { 5, 0 }, 2.3, 0.19, 5, "cangkang", "cakar")
	end
	k:trail("WrR", { 0, -0.3, 0 }, { 0, -2.1, -0.6 }, c(255, 190, 70))
	k:trail("WrL", { 0, -0.3, 0 }, { 0, -2.1, -0.6 }, c(255, 190, 70))
	k:trail("TA3", { 0, 0.4, 0 }, { 0, 2.3, 0 }, c(255, 190, 70))
	k:trail("TB3", { 0, 0.4, 0 }, { 0, 2.3, 0 }, c(255, 190, 70))
	k:light("Neck", c(255, 190, 70), 8, 0.9)
	return k
end
