--!nocheck
-- Anatomi berotot bersama: rangka gelap + lapisan otot terang supaya lekuknya terbaca.
-- S = { otot, gelap, terang, cakar } nama gaya di palet.
local An = {}

-- o: hipY, spineY, neck{y,z}, sh{x,y}, arm{l1,l2}, hipX, leg{l1,l2}
function An.skeleton(o)
	local a1, a2 = o.arm[1], o.arm[2]
	local l1, l2 = o.leg[1], o.leg[2]
	local b = {
		{ "Hips", "Base", 0, o.hipY, 0 },
		{ "Spine", "Hips", 0, 0.35, 0 },
		{ "Neck", "Spine", 0, o.neck[1], o.neck[2] },
		{ "Jaw", "Neck", 0, o.jaw[1], o.jaw[2] },
	}
	for _, s in { { "R", 1 }, { "L", -1 } } do
		table.insert(b, { "Sh" .. s[1], "Spine", o.sh[1] * s[2], o.sh[2], 0 })
		table.insert(b, { "El" .. s[1], "Sh" .. s[1], 0, -a1, 0 })
		table.insert(b, { "Wr" .. s[1], "El" .. s[1], 0, -a2, 0 })
		table.insert(b, { "Hip" .. s[1], "Hips", o.hipX * s[2], -0.1, 0 })
		table.insert(b, { "Knee" .. s[1], "Hip" .. s[1], 0, -l1, 0 })
		table.insert(b, { "Ank" .. s[1], "Knee" .. s[1], 0, -l2, 0 })
	end
	return b
end

-- Badan standar: pinggang di y=0, bahu di y~2.4. x, y, z = skala
function An.torso(k, S, x, y, z, opt)
	opt = opt or {}
	local function e(style, sz, p, r)
		k:add("Spine", "e", { sz[1] * x, sz[2] * y, sz[3] * z }, { p[1] * x, p[2] * y, p[3] * z }, r, style)
	end
	local function ee(style, sz, p, r)
		k:pair("Spine", "e", { sz[1] * x, sz[2] * y, sz[3] * z }, { p[1] * x, p[2] * y, p[3] * z }, r, style)
	end
	e(S.gelap, { 1.65, 2.0, 1.1 }, { 0, 0.45, 0 })
	e(S.gelap, { 2.65, 2.35, 1.65 }, { 0, 1.7, 0.08 })
	ee(S.otot, { 0.72, 2.1, 1.15 }, { 1.08, 1.55, 0.2 }, { 0, 0, -13 }) -- lat
	ee(S.otot, { 1.3, 0.8, 0.85 }, { 0.6, 2.75, 0.22 }, { 0, 0, -26 }) -- trapezius
	ee(S.otot, { 1.2, 1.35, 0.6 }, { 0.66, 2.0, 0.72 }, { 0, 10, -8 }) -- belikat
	ee(S.otot, { 0.55, 1.5, 0.5 }, { 0.3, 0.75, 0.52 }, { 0, 0, 3 }) -- punggung bawah
	if not opt.openChest then
		ee(S.otot, { 1.42, 0.62, 0.62 }, { 0.66, 2.24, -0.6 }, { 6, -18, -10 }) -- dada atas
		ee(S.otot, { 1.3, 0.62, 0.6 }, { 0.62, 1.86, -0.66 }, { 14, -16, 10 }) -- dada bawah
		ee(S.terang, { 1.25, 0.15, 0.2 }, { 0.68, 2.6, -0.52 }, { 0, -14, 8 }) -- selangka
	end
	if not opt.openBelly then
		for i = 0, 3 do -- perut enam kotak
			ee(S.otot, { 0.5 - i * 0.03, 0.4, 0.36 }, { 0.25, 1.34 - i * 0.39, -0.66 + i * 0.055 }, { 0, -10, 0 })
		end
	end
	for i = 0, 3 do -- serratus: garis rusuk samping
		ee(i % 2 == 0 and S.terang or S.otot, { 0.72, 0.17, 0.45 }, { 0.98 - i * 0.07, 1.52 - i * 0.25, -0.38 + i * 0.03 }, { 12, -46, 22 })
	end
	ee(S.otot, { 0.42, 1.1, 0.7 }, { 0.68, 0.4, -0.16 }, { 0, 0, 9 }) -- obliques
	if not opt.noVertebra then
		for i = 0, 6 do
			e(S.terang, { 0.24, 0.27, 0.36 }, { 0, 0.15 + i * 0.4, 0.62 + math.sin(i / 6 * math.pi) * 0.34 }, { -20, 0, 0 })
		end
	end
end

function An.hips(k, S, x, y, z)
	k:add("Hips", "e", { 1.75 * x, 1.2 * y, 1.2 * z }, { 0, 0.05, 0 }, nil, S.gelap)
	k:pair("Hips", "e", { 0.95 * x, 1.05 * y, 0.95 * z }, { 0.48 * x, -0.1 * y, 0.32 * z }, nil, S.otot)
	k:pair("Hips", "e", { 0.3 * x, 0.95 * y, 0.35 * z }, { 0.62 * x, 0.1 * y, -0.42 * z }, { 0, 0, -36 }, S.terang)
	k:add("Hips", "e", { 0.85 * x, 1.0 * y, 0.6 * z }, { 0, -0.2 * y, -0.3 * z }, nil, S.gelap)
end

-- lengan satu sisi; w = ketebalan
function An.arm(k, S, s, l1, l2, w)
	local m = if s == "R" then 1 else -1
	local function a(b, style, sz, p, r)
		r = r or { 0, 0, 0 }
		k:add(b .. s, "e", sz, { p[1] * m, p[2], p[3] }, { r[1], r[2] * m, r[3] * m }, style)
	end
	a("Sh", S.gelap, { 0.6 * w, l1 * 1.15, 0.62 * w }, { 0, -l1 * 0.5, 0 })
	a("Sh", S.otot, { 1.0 * w, 1.15 * w, 0.72 * w }, { 0.14 * w, -0.08 * w, -0.24 * w }, { 0, 0, 14 }) -- delt depan
	a("Sh", S.otot, { 0.95 * w, 1.2 * w, 0.72 * w }, { 0.18 * w, -0.05 * w, 0.24 * w }, { 0, 0, 14 }) -- delt belakang
	a("Sh", S.otot, { 0.62 * w, l1 * 0.72, 0.6 * w }, { -0.05 * w, -l1 * 0.6, -0.2 * w }) -- bisep
	a("Sh", S.otot, { 0.6 * w, l1 * 0.8, 0.55 * w }, { 0.08 * w, -l1 * 0.55, 0.24 * w }) -- trisep
	a("El", S.terang, { 0.45 * w, 0.5 * w, 0.5 * w }, { 0, 0.02, 0.1 * w })
	a("El", S.gelap, { 0.42 * w, l2 * 1.1, 0.42 * w }, { 0, -l2 * 0.5, 0 })
	a("El", S.otot, { 0.52 * w, l2 * 0.68, 0.56 * w }, { 0.17 * w, -l2 * 0.33, -0.1 * w }, { 0, 0, -5 })
	a("El", S.otot, { 0.48 * w, l2 * 0.72, 0.54 * w }, { -0.15 * w, -l2 * 0.37, 0.05 * w }, { 0, 0, 5 })
	a("El", S.terang, { 0.14 * w, l2 * 0.8, 0.14 * w }, { 0.05 * w, -l2 * 0.58, -0.24 * w }, { 2, 0, 3 }) -- urat
end

-- tangan bercakar; n jari, len panjang cakar
function An.hand(k, S, s, w, n, len)
	local m = if s == "R" then 1 else -1
	k:add("Wr" .. s, "e", { 0.72 * w, 0.75 * w, 0.42 * w }, { 0, -0.28 * w, 0 }, nil, S.otot)
	for i = 1, n do
		local t = (i - (n + 1) / 2) / math.max(n - 1, 1)
		k:horn("Wr" .. s, { t * 0.6 * w, -0.5 * w, -0.04 }, { 184, 0 }, { 13, -t * 7 }, len, 0.125 * w, 5, S.otot, S.cakar)
		k:add("Wr" .. s, "e", { 0.2 * w, 0.2 * w, 0.2 * w }, { t * 0.6 * w, -0.52 * w, 0.06 }, nil, S.terang)
	end
	k:horn("Wr" .. s, { -0.32 * w * m, -0.15 * w, -0.1 * w }, { 150, -30 * m }, { 16, 0 }, len * 0.7, 0.12 * w, 4, S.otot, S.cakar)
end

function An.leg(k, S, l1, l2, w)
	local function a(b, style, sz, p, r)
		k:both(b, "e", sz, p, r, style)
	end
	a("Hip", S.gelap, { 0.75 * w, l1 * 1.2, 0.8 * w }, { 0, -l1 * 0.48, 0 })
	a("Hip", S.otot, { 0.62 * w, l1 * 0.95, 0.62 * w }, { 0.2 * w, -l1 * 0.42, -0.14 * w }, { 0, 0, 4 })
	a("Hip", S.otot, { 0.55 * w, l1 * 0.9, 0.62 * w }, { -0.14 * w, -l1 * 0.5, -0.24 * w }, { 0, 0, -5 })
	a("Hip", S.otot, { 0.75 * w, l1 * 0.95, 0.6 * w }, { 0.02, -l1 * 0.45, 0.24 * w })
	a("Knee", S.terang, { 0.46 * w, 0.55 * w, 0.4 * w }, { 0, 0, -0.24 * w })
	a("Knee", S.gelap, { 0.46 * w, l2 * 1.12, 0.5 * w }, { 0, -l2 * 0.5, 0 })
	a("Knee", S.otot, { 0.42 * w, l2 * 0.62, 0.55 * w }, { 0.13 * w, -l2 * 0.3, 0.2 * w }, { 4, 0, -4 })
	a("Knee", S.otot, { 0.42 * w, l2 * 0.68, 0.55 * w }, { -0.13 * w, -l2 * 0.34, 0.18 * w }, { 4, 0, 4 })
	a("Knee", S.terang, { 0.17 * w, l2 * 0.85, 0.18 * w }, { 0, -l2 * 0.5, -0.24 * w })
end

-- telapak datar bercakar (h = tinggi pergelangan kaki)
function An.foot(k, S, w, h)
	k:both("Ank", "e", { 0.72 * w, h * 1.5, 1.35 * w }, { 0, -h * 0.35, -0.2 * w }, nil, S.otot)
	for i = -1, 1 do
		k:both("Ank", "e", { 0.27 * w, h * 0.8, 0.75 * w }, { i * 0.25 * w, -h * 0.55, -0.85 * w }, { 4, -i * 13, 0 }, S.gelap)
		k:both("Ank", "e", { 0.15 * w, h * 0.45, 0.5 * w }, { i * 0.33 * w, -h * 0.68, -1.28 * w }, { 0, -i * 13, 0 }, S.cakar)
	end
	k:both("Ank", "e", { 0.4 * w, h * 0.9, 0.5 * w }, { 0, -h * 0.45, 0.42 * w }, nil, S.gelap)
end

-- kaki jinjit: tulang telapak panjang, tumit terangkat
function An.pawfoot(k, S, w, h)
	k:both("Ank", "e", { 0.42 * w, 0.5 * w, 0.5 * w }, { 0, 0, 0.05 }, nil, S.terang)
	k:both("Ank", "e", { 0.42 * w, h * 1.25, 0.45 * w }, { 0, -h * 0.42, -0.25 }, { 26, 0, 0 }, S.otot)
	k:both("Ank", "e", { 0.7 * w, 0.4, 0.9 * w }, { 0, -h + 0.24, -0.7 }, nil, S.otot)
	for i = -1, 1 do
		k:both("Ank", "e", { 0.24 * w, 0.3, 0.8 * w }, { i * 0.25 * w, -h + 0.2, -0.7 - 0.5 * w }, { 3, -i * 15, 0 }, S.gelap)
		k:both("Ank", "e", { 0.15 * w, 0.2, 0.6 * w }, { i * 0.36 * w, -h + 0.15, -0.7 - 0.95 * w }, { 0, -i * 15, 0 }, S.cakar)
	end
end

return An
