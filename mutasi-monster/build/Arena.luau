--!nocheck
-- Arena "Liang Mutasi": lapangan batu retak, menhir, tulang belulang, empat altar.
return function()
	local c, A, rad = Color3.fromRGB, CFrame.Angles, math.rad
	local seed = 11
	local function rnd(a, b)
		seed = (seed * 16807) % 2147483647
		return a + (b - a) * (seed / 2147483647)
	end
	local arena = Instance.new("Folder")
	arena.Name = "Arena"
	local function folder(n)
		local f = Instance.new("Folder")
		f.Name = n
		f.Parent = arena
		return f
	end
	local floor, block, deco, altar, dummies = folder("Lantai"), folder("Halang"), folder("Hias"), folder("Altar"), folder("Boneka")
	local function part(parent, shape, size, cf, color, mat, solid, tr)
		local p = if shape == "w" then Instance.new("WedgePart") else Instance.new("Part")
		if shape == "c" then
			p.Shape = Enum.PartType.Cylinder
		elseif shape == "s" then
			p.Shape = Enum.PartType.Ball
		elseif shape == "e" then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = solid == true, solid == true, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size = Vector3.new(size[1], size[2], size[3])
		p.CFrame = cf
		p.Color = color
		p.Material = Enum.Material[mat]
		p.Transparency = tr or 0
		p.CastShadow = mat ~= "Neon" and (tr or 0) < 0.3
		p.Parent = parent
		return p
	end
	local flat = A(0, 0, rad(90))
	local function polar(deg, r, y)
		return CFrame.new(math.cos(rad(deg)) * r, y or 0, math.sin(rad(deg)) * r)
	end
	local BONE, ROCK = c(176, 158, 126), c(58, 55, 60)

	part(floor, "c", { 8, 250, 250 }, CFrame.new(0, -4, 0) * flat, c(64, 60, 62), "Slate", true).Name = "Tanah"
	part(floor, "c", { 0.3, 56, 56 }, CFrame.new(0, 0.02, 0) * flat, c(86, 80, 80), "Cobblestone", true)
	for i = 0, 23 do
		part(deco, "b", { 0.4, 0.16, 5 }, polar(i * 15, 27, 0.2) * A(0, rad(-i * 15), 0), c(255, 106, 40), "Neon")
	end
	for i = 1, 22 do -- retakan membara & petak tanah gelap
		local cf = polar(i * 33, rnd(42, 100), 0.03 + i * 0.003) * A(0, rad(rnd(0, 360)), 0)
		part(floor, "c", { 0.2, rnd(12, 28), rnd(10, 22) }, cf * flat, c(44, 40, 44), "Basalt")
		if i % 2 == 0 then
			for j = 0, 2 do
				part(deco, "b", { rnd(0.3, 0.7), 0.2, 5 }, cf * CFrame.new(rnd(-1, 1), 0.1, j * 4.4 - 4) * A(0, rad(rnd(-32, 32)), 0), c(255, 84, 30), "Neon")
			end
		end
	end
	for i = 1, 16 do -- menhir
		local h = rnd(9, 22)
		local cf = polar(i * 22.5 + rnd(-6, 6), rnd(50, 98), 0) * A(rad(rnd(-9, 9)), rad(rnd(0, 360)), rad(rnd(-9, 9)))
		part(block, "b", { rnd(4, 6), h, rnd(2.6, 4) }, cf * CFrame.new(0, h / 2 - 1, 0), ROCK, "Slate", true)
		part(block, "w", { rnd(3.5, 5), h * 0.4, 3 }, cf * CFrame.new(2.6, h * 0.2 - 1, 0) * A(0, rad(90), 0), c(48, 45, 50), "Slate", true)
		part(deco, "b", { 0.25, h * 0.5, 0.3 }, cf * CFrame.new(0, h * 0.5, -1.95) * A(0, 0, rad(rnd(-12, 12))), c(255, 106, 40), "Neon", false, 0.1)
	end
	for g = 0, 3 do -- rusuk raksasa terkubur
		local cf = polar(g * 90 + 10, 74, 0) * A(0, rad(g * 90 + rnd(-30, 30)), 0)
		for j = 0, 4 do
			for _, s in { -1, 1 } do
				local at = cf * CFrame.new(0, 0, j * 5 - 10)
				for q = 0, 4 do
					local a = rad(q * 27)
					part(q < 2 and block or deco, "e", { 1.5 - q * 0.18, 6.2, 1.7 - q * 0.18 }, at * CFrame.new(s * 9 * math.cos(a), 14 * math.sin(a), 0) * A(0, 0, rad(s * (q * 27 - 2) * 0.86)), BONE, "Limestone", q < 2)
				end
			end
		end
	end
	for i = 0, 39 do -- tebing
		local a, h = i * 9, rnd(24, 48)
		part(block, "b", { rnd(19, 24), h, rnd(12, 18) }, polar(a, 120 + rnd(0, 4), h / 2 - 3) * A(rad(rnd(-7, 7)), rad(-a + 90 + rnd(-14, 14)), rad(rnd(-7, 7))), c(46, 43, 48), "Slate", true)
	end
	for i = 0, 23 do
		part(block, "b", { 34, 160, 4 }, polar(i * 15, 113, 70) * A(0, rad(-i * 15 + 90), 0), c(0, 0, 0), "SmoothPlastic", true, 1).Name = "Batas"
	end

	for i, t in { { "Raksur", c(255, 106, 24) }, { "Kalarak", c(255, 186, 50) }, { "Gergas", c(255, 60, 34) }, { "Borokh", c(196, 255, 60) } } do
		local at = i * 90 - 45
		local cf = polar(at, 17, 0) * A(0, rad(90 - at + 180), 0)
		local m = Instance.new("Model")
		m.Name = "Altar " .. t[1]
		m.Parent = altar
		part(m, "c", { 1.2, 7, 7 }, cf * CFrame.new(0, 0.6, 0) * flat, c(48, 45, 50), "Slate", true)
		part(m, "c", { 0.3, 5.6, 5.6 }, cf * CFrame.new(0, 1.2, 0) * flat, t[2], "Neon", false, 0.25)
		local core = part(m, "e", { 2.2, 2.8, 2.2 }, cf * CFrame.new(0, 4.6, 0), t[2], "Neon", false, 0.1)
		for j = 0, 4 do -- cakar tulang menggenggam inti
			local b = cf * A(0, rad(j * 72), 0)
			part(m, "e", { 0.7, 3, 0.7 }, b * CFrame.new(0, 2.2, -2.3) * A(rad(14), 0, 0), BONE, "Limestone")
			part(m, "e", { 0.5, 2.8, 0.5 }, b * CFrame.new(0, 4.5, -2.15) * A(rad(-22), 0, 0), BONE, "Limestone")
			part(m, "e", { 0.3, 1.9, 0.3 }, b * CFrame.new(0, 6.2, -1.2) * A(rad(-48), 0, 0), c(120, 100, 76), "Limestone")
		end
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = t[2], 22, 2
		l.Parent = core
		local pp = Instance.new("ProximityPrompt")
		pp.ObjectText, pp.ActionText = string.upper(t[1]), "Bermutasi"
		pp.HoldDuration, pp.MaxActivationDistance = 0.4, 9
		pp.RequiresLineOfSight = false
		pp.KeyboardKeyCode = Enum.KeyCode.X
		pp:SetAttribute("Jenis", t[1])
		pp.Parent = core
	end

	for i = -1, 1 do
		local m = Instance.new("Model")
		m.Name = "Boneka Latihan"
		local cf = polar(i * 14, 38, 0) * A(0, rad(90 - i * 14), 0)
		local root = part(m, "b", { 2, 2, 1 }, cf * CFrame.new(0, 3, 0), ROCK, "SmoothPlastic", false, 1)
		root.Name = "HumanoidRootPart"
		part(m, "s", { 1.7, 1.7, 1.7 }, cf * CFrame.new(0, 5.2, 0), c(170, 146, 110), "Fabric", true).Name = "Head"
		part(m, "c", { 3.2, 2.4, 2.4 }, cf * CFrame.new(0, 3, 0) * flat, c(150, 124, 88), "Fabric", true)
		for _, y in { 2.2, 3.8 } do
			part(m, "c", { 0.4, 2.5, 2.5 }, cf * CFrame.new(0, y, 0) * flat, c(130, 40, 40), "Fabric")
		end
		part(m, "c", { 5.4, 0.7, 0.7 }, cf * CFrame.new(0, 3.9, 0), c(92, 68, 48), "Wood")
		part(m, "c", { 1.8, 0.8, 0.8 }, cf * CFrame.new(0, 0.9, 0) * flat, c(92, 68, 48), "Wood")
		local h = Instance.new("Humanoid")
		h.MaxHealth, h.Health = 1000, 1000
		h.RequiresNeck, h.BreakJointsOnDeath = false, false
		h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		h.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		h.Parent = m
		m.PrimaryPart = root
		m.Parent = dummies
	end

	local sp = Instance.new("SpawnLocation")
	sp.Name = "Titik Muncul"
	sp.Anchored = true
	sp.Size = Vector3.new(10, 0.4, 10)
	sp.CFrame = CFrame.new(0, 0.3, 0) * A(0, rad(-90), 0)
	sp.Color, sp.Material = c(74, 70, 74), Enum.Material.Slate
	sp.Neutral, sp.Duration = true, 0
	sp.Parent = arena
	return arena
end
