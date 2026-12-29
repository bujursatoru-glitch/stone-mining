--!nocheck
-- RAKSUR: penguntit malam. Kurus berotot, moncong tanpa hidung, surai duri, ekor cambuk.
return function(Kit, An)
	local c = Color3.fromRGB
	local S = { otot = "otot", gelap = "gelap", terang = "terang", cakar = "cakar" }
	local k = Kit.new("Raksur", {
		otot = { c(84, 92, 104), "SmoothPlastic" },
		gelap = { c(38, 42, 52), "SmoothPlastic" },
		terang = { c(124, 130, 136), "SmoothPlastic" },
		cakar = { c(24, 22, 26), "SmoothPlastic", 0, 0.12 },
		duri = { c(30, 27, 32), "SmoothPlastic", 0, 0.08 },
		bara = { c(255, 106, 24), "Neon" },
		gigi = { c(226, 214, 190), "SmoothPlastic" },
		mulut = { c(92, 22, 26), "SmoothPlastic" },
	}, An.skeleton({ hipY = 4.55, neck = { 2.75, -0.35 }, jaw = { 0.62, -0.35 }, sh = { 1.5, 2.3 }, arm = { 2.0, 2.15 }, hipX = 0.62, leg = { 1.85, 1.55 } }))
	An.torso(k, S, 0.95, 1.0, 0.95)
	An.hips(k, S, 0.92, 0.95, 0.95)
	for _, s in { "R", "L" } do
		An.arm(k, S, s, 2.0, 2.15, 0.92)
		An.hand(k, S, s, 0.95, 4, 1.75)
	end
	An.leg(k, S, 1.85, 1.55, 1.05)
	An.pawfoot(k, S, 0.95, 1.05)
	k:horn("El*", { 0.15, -0.2, 0.3 }, { 150, 0 }, { -10, 0 }, 1.25, 0.15, 3, "duri", "duri")

	-- kepala memanjang tanpa hidung
	k:add("Neck", "e", { 0.85, 1.2, 0.95 }, { 0, 0.15, 0.05 }, { 14, 0, 0 }, "gelap")
	k:pair("Neck", "e", { 0.26, 1.2, 0.3 }, { 0.3, 0.1, -0.26 }, { 16, 0, 14 }, "otot")
	k:add("Neck", "e", { 1.15, 1.05, 1.5 }, { 0, 1.0, 0.1 }, nil, "otot")
	k:add("Neck", "e", { 0.95, 0.62, 1.6 }, { 0, 0.92, -0.75 }, { -5, 0, 0 }, "otot")
	k:add("Neck", "e", { 0.3, 0.22, 1.7 }, { 0, 1.24, -0.55 }, { -9, 0, 0 }, "terang")
	k:pair("Neck", "e", { 0.36, 0.26, 0.95 }, { 0.38, 1.24, -0.55 }, { -12, -14, 14 }, "terang") -- alis
	k:pair("Neck", "e", { 0.34, 0.3, 0.6 }, { 0.42, 1.04, -0.62 }, { 0, -16, 0 }, "gelap")
	k:pair("Neck", "e", { 0.16, 0.13, 0.42 }, { 0.5, 1.06, -0.74 }, { 14, -20, 0 }, "bara")
	k:pair("Neck", "e", { 0.4, 0.5, 0.8 }, { 0.46, 0.78, -0.3 }, { 0, -12, 0 }, "otot") -- pipi
	k:add("Neck", "e", { 0.7, 0.3, 1.45 }, { 0, 0.72, -0.72 }, nil, "mulut")
	for i = 0, 5 do
		local l = i % 2 == 0 and 0.42 or 0.27
		k:pair("Neck", "e", { 0.08, l, 0.09 }, { 0.38 - i * 0.045, 0.74 - l * 0.3, -0.55 - i * 0.18 }, { -8, 0, 0 }, "gigi")
	end
	k:add("Jaw", "e", { 0.78, 0.3, 1.5 }, { 0, -0.12, -0.45 }, { 4, 0, 0 }, "otot")
	k:pair("Jaw", "e", { 0.2, 0.34, 1.1 }, { 0.34, -0.04, -0.2 }, { 8, -6, 0 }, "gelap")
	for i = 0, 4 do
		local l = i % 2 == 0 and 0.36 or 0.22
		k:pair("Jaw", "e", { 0.08, l, 0.08 }, { 0.32 - i * 0.045, 0.1, -0.4 - i * 0.18 }, { 8, 0, 0 }, "gigi")
	end
	-- surai duri dari kepala sampai pinggang
	for i = 0, 2 do
		k:horn("Neck=", { 0.16 + i * 0.16, 1.4 - i * 0.14, 0.35 + i * 0.05 }, { 58, 14 + i * 20 }, { -8, 0 }, 1.7 - i * 0.3, 0.13, 4, "duri", "bara")
	end
	for i = 0, 4 do
		k:horn("Spine=", { 0.2 + (i % 2) * 0.22, 2.85 - i * 0.5, 0.75 + math.sin(i / 4 * 3) * 0.2 }, { 62 + i * 6, 16 + (i % 2) * 18 }, { -9, 0 }, 1.75 - i * 0.2, 0.14, 4, "duri", i < 3 and "bara" or "duri")
	end
	k:horn("ShR", { 0.35, 0.35, 0.1 }, { 20, -60 }, { 10, 4 }, 1.1, 0.16, 3, "duri", "duri")
	k:horn("ShL", { -0.35, 0.35, 0.1 }, { 20, 60 }, { 10, -4 }, 0.8, 0.14, 3, "duri", "duri")

	local parent, x, y, z = "Hips", 0, 0.05, 0.55
	for i = 1, 6 do
		k:bone("TE" .. i, parent, x, y, z)
		local r = 0.62 - i * 0.075
		k:add("TE" .. i, "e", { r, r, 1.35 }, { 0, 0, 0.42 }, nil, i % 2 == 0 and "gelap" or "otot")
		k:horn("TE" .. i, { 0, r * 0.35, 0.4 }, { 44, 0 }, { -8, 0 }, 0.5, 0.08, 2, "duri", "duri")
		parent, x, y, z = "TE" .. i, 0, 0, 0.92
	end
	k:horn("TE6", { 0, 0, 0.7 }, { 90, 0 }, { -6, 0 }, 1.3, 0.15, 3, "duri", "bara")
	k:trail("WrR", { 0, -0.3, 0 }, { 0, -2.1, -0.6 }, c(255, 120, 50))
	k:trail("WrL", { 0, -0.3, 0 }, { 0, -2.1, -0.6 }, c(255, 120, 50))
	k:trail("TE6", { 0, 0, 0 }, { 0, 0, 2 }, c(255, 120, 50))
	k:light("Neck", c(255, 120, 50), 8, 1)
	return k
end
