--!strict
-- Semua efek visual dan suara. Server hanya mengirim "apa yang terjadi"; gambarnya dibuat di sini.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Monsters = require(Shared:WaitForChild("Monsters"))
local Animator = require(script.Parent:WaitForChild("Animator"))
local CameraFx = require(script.Parent:WaitForChild("CameraFx"))

type Data = { [string]: any }
local Fx = {}
local On: { [string]: (Data) -> () } = {}
local me = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "Efek"
folder.Parent = workspace

local rgb, V3, rad = Color3.fromRGB, Vector3.new, math.rad
local UP = Vector3.yAxis
local RED, EMBER, SHADOW, TOXIC = rgb(255, 70, 50), rgb(255, 110, 36), rgb(255, 120, 60), rgb(196, 255, 60)
local ROCK = rgb(60, 56, 60)

-- ================= Bahan dasar =================
local function part(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, life: number, round: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat
	if round then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	p.Parent = folder
	Debris:AddItem(p, life)
	return p
end

local function tween(o: Instance, t: number, goal: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?, wait: number?)
	TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, wait or 0), goal):Play()
end

local function orb(pos: Vector3, from: number, to: number, color: Color3, dur: number, tr: number?)
	local p = part(V3(from, from, from), CFrame.new(pos), color, Enum.Material.Neon, dur + 0.1, true)
	p.Transparency = tr or 0.2
	tween(p, dur, { Size = V3(to, to, to), Transparency = 1 })
end

-- cincin gelombang kejut menyebar di tanah
local function ring(pos: Vector3, r: number, color: Color3, dur: number, thick: number?)
	local n = 16
	local w = r * 2 * math.pi / n * 1.12
	for i = 1, n do
		local rot = CFrame.new(pos + UP * 0.3) * CFrame.Angles(0, i / n * math.pi * 2, 0)
		local p = part(V3(w * 0.15, 0.3, 0.8), rot * CFrame.new(0, 0, -r * 0.12), color, Enum.Material.Neon, dur + 0.1)
		tween(p, dur, { CFrame = rot * CFrame.new(0, 0, -r), Size = V3(w, 0.12, thick or 1.4), Transparency = 1 })
	end
end

-- bongkahan batu mencuat melingkar
local function rocks(pos: Vector3, r: number, n: number, size: number)
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.4
		local s = size * (0.7 + math.random() * 0.7)
		local rot = CFrame.new(pos) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -r * (0.85 + math.random() * 0.25)) * CFrame.Angles(rad(24 + math.random() * 22), math.random() * 3, 0)
		local p = part(V3(s, s * 1.3, s), rot * CFrame.new(0, -s, 0), ROCK, Enum.Material.Slate, 2.2)
		tween(p, 0.12, { CFrame = rot * CFrame.new(0, s * 0.2, 0) }, Enum.EasingStyle.Back)
		tween(p, 0.6, { CFrame = rot * CFrame.new(0, -s * 1.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 1.4)
	end
end

local TEX = { api = "rbxasset://textures/particles/fire_main.dds", asap = "rbxasset://textures/particles/smoke_main.dds", kilau = "rbxasset://textures/particles/sparkles_main.dds" }
local function burst(pos: Vector3, tex: string, color: Color3, n: number, speed: number, size: number, life: number, glow: number?)
	local p = part(V3(0.2, 0.2, 0.2), CFrame.new(pos), color, Enum.Material.Neon, life + 0.6)
	p.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX[tex]
	e.Color = ColorSequence.new(color)
	e.Rate = 0
	e.Speed = NumberRange.new(speed * 0.4, speed)
	e.Lifetime = NumberRange.new(life * 0.5, life)
	e.Size = NumberSequence.new(size, if tex == "asap" then size * 2.2 else 0)
	e.Transparency = NumberSequence.new(if tex == "asap" then 0.45 else 0.05, 1)
	e.LightEmission = glow or 1
	e.SpreadAngle = Vector2.new(180, 180)
	e.Drag = 4
	e.Rotation = NumberRange.new(0, 360)
	e.Acceleration = if tex == "asap" then V3(0, 5, 0) else V3(0, -18, 0)
	e.Parent = p
	e:Emit(n)
end

-- garis patah-patah: sambaran bayangan
local function bolt(a: Vector3, b: Vector3, color: Color3, w: number, dur: number)
	local n = math.clamp(math.floor((b - a).Magnitude / 5), 2, 9)
	local last = a
	for i = 1, n do
		local p = a:Lerp(b, i / n)
		if i < n then
			p += V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 3.4
		end
		local len = (p - last).Magnitude
		local s = part(V3(w, w, len + w), CFrame.lookAt((last + p) / 2, p), color, Enum.Material.Neon, dur + 0.1)
		tween(s, dur, { Transparency = 1, Size = V3(0.05, 0.05, len) })
		last = p
	end
end

-- tebasan sabit
local function slash(cf: CFrame, r: number, color: Color3, span: number, dur: number)
	local n = 9
	for i = 0, n - 1 do
		local t = i / (n - 1)
		local a = rad((t - 0.5) * span)
		local w = math.sin((t * 0.86 + 0.07) * math.pi)
		local rot = cf * CFrame.Angles(0, a, 0)
		local p = part(V3(r * rad(span) / n * 1.25, 0.12, 0.3 + w * 1.7), rot * CFrame.new(0, 0, -r), color, Enum.Material.Neon, dur + 0.25)
		p.Transparency = 0.1
		tween(p, dur, { CFrame = rot * CFrame.new(0, 0, -r * 1.14), Transparency = 1 }, nil, nil, t * 0.05)
	end
end

-- duri/tulang mencuat dari tanah
local function spike(pos: Vector3, h: number, w: number, color: Color3, mat: Enum.Material, lean: Vector3, hold: number)
	local rot = CFrame.new(pos) * CFrame.Angles(rad(lean.X), rad(lean.Y), rad(lean.Z))
	local p = part(V3(w, h, w), rot * CFrame.new(0, -h * 0.6, 0), color, mat, hold + 0.7, true)
	tween(p, 0.1, { CFrame = rot * CFrame.new(0, h * 0.32, 0) }, Enum.EasingStyle.Back)
	tween(p, 0.4, { CFrame = rot * CFrame.new(0, -h * 0.8, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, hold)
end

-- urat melesat dari a ke b
local function tendril(a: Vector3, b: Vector3, color: Color3, w: number, hold: number)
	local n = math.clamp(math.floor((b - a).Magnitude / 2.4), 3, 18)
	local side = V3(math.random() - 0.5, 0.4, math.random() - 0.5) * 5
	local last = a
	for i = 1, n do
		local t = i / n
		local p = a:Lerp(b, t) + side * math.sin(t * math.pi)
		local len = (p - last).Magnitude
		local cf = CFrame.lookAt((last + p) / 2, p)
		task.delay(t * 0.09, function()
			local s = part(V3(w * (1.3 - t * 0.6), w * (1.3 - t * 0.6), len * 1.5), cf, color, Enum.Material.SmoothPlastic, hold + 0.35, true)
			tween(s, 0.3, { Size = V3(0.05, 0.05, len) }, nil, nil, hold)
		end)
		last = p
	end
end

local SND = {
	tebas = "rbxasset://sounds/swordslash.wav", kena = "rbxasset://sounds/snap.mp3", berat = "rbxasset://sounds/impact_explosion_03.mp3",
	hentak = "rbxasset://sounds/action_jump_land.mp3", basah = "rbxasset://sounds/impact_water.mp3", nyaring = "rbxasset://sounds/electronicpingshort.wav",
	hindar = "rbxasset://sounds/swordlunge.wav", raung = "rbxasset://sounds/bass.wav",
}
local function sound(name: string, pos: Vector3, pitch: number, vol: number)
	local p = part(V3(0.2, 0.2, 0.2), CFrame.new(pos), ROCK, Enum.Material.Neon, 4)
	p.Transparency = 1
	local s = Instance.new("Sound")
	s.SoundId = SND[name]
	s.PlaybackSpeed = pitch * (0.94 + math.random() * 0.12)
	s.Volume = vol
	s.RollOffMaxDistance = 160
	s.RollOffMinDistance = 14
	s.Parent = p
	s:Play()
end

local function popup(pos: Vector3, text: string, color: Color3, size: number)
	local p = part(V3(0.2, 0.2, 0.2), CFrame.new(pos + V3(math.random() * 3 - 1.5, 3 + math.random() * 1.5, math.random() * 3 - 1.5)), color, Enum.Material.Neon, 0.9)
	p.Transparency = 1
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(170, 50)
	g.AlwaysOnTop = true
	g.Parent = p
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.Text, l.TextColor3, l.TextSize = text, color, size * 1.5
	l.TextStrokeTransparency = 0.25
	l.Parent = g
	tween(l, 0.13, { TextSize = size }, Enum.EasingStyle.Back)
	tween(g, 0.8, { StudsOffset = V3(0, 3, 0) })
	tween(l, 0.3, { TextTransparency = 1, TextStrokeTransparency = 1 }, nil, nil, 0.5)
end

local function flash(model: Model, color: Color3, dur: number)
	local h = Instance.new("Highlight")
	h.FillColor, h.OutlineColor = color, color
	h.FillTransparency, h.OutlineTransparency = 0.25, 1
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = model:FindFirstChild("TubuhMonster") or model
	h.Parent = folder
	tween(h, dur, { FillTransparency = 1 })
	Debris:AddItem(h, dur + 0.05)
end

local function rootOf(m: any): BasePart?
	return if typeof(m) == "Instance" then m:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end
local function skin(id: any): Monsters.Monster
	return Monsters.List[id] or Monsters.List.Raksur
end
local function mine(m: any): boolean
	return m ~= nil and m == me.Character
end

-- ================= Aksi & pukulan =================
function On.Aksi(d)
	-- pukulan sendiri sudah diputar lebih dulu supaya terasa instan
	if mine(d.model) and Animator.playing(d.model) == d.clip then
		return
	end
	Fx.swing(d.model, d.clip, d.windup, d.dur)
end

function Fx.swing(model: Model, clip: string, windup: number, dur: number)
	Animator.play(model, clip, windup, dur)
	local root = rootOf(model)
	if not root then
		return
	end
	local id = model:GetAttribute("Monster")
	local col = skin(id).accent
	task.delay(math.max(windup - 0.05, 0), function()
		if not root.Parent or Animator.playing(model) ~= clip then
			return
		end
		local cf = root.CFrame
		if clip == "CakarR" or clip == "CakarL" then
			local s = if clip == "CakarR" then 1 else -1
			for i = -1, 1 do
				slash(cf * CFrame.new(0, 0.6 + i * 0.9, 0) * CFrame.Angles(0, 0, rad(26 * s)), 6.5, col, 110, 0.18)
			end
			sound("tebas", root.Position, 0.85, 0.5)
		elseif clip == "Angkat" then
			slash(cf * CFrame.Angles(0, 0, rad(80)), 6.5, col, 130, 0.2)
			sound("tebas", root.Position, 0.7, 0.55)
		elseif clip == "Putar" then
			slash(cf * CFrame.new(0, -0.8, 0), 9, col, 350, 0.28)
			sound("tebas", root.Position, 0.55, 0.7)
		elseif clip == "TinjuR" or clip == "TinjuL" then
			orb(cf * V3(0, 0.5, -7), 1.5, 6, col, 0.16, 0.5)
			sound("tebas", root.Position, 0.5, 0.6)
		elseif clip == "Terkam" then
			slash(cf * CFrame.Angles(0, 0, rad(50)), 6, col, 100, 0.2)
			slash(cf * CFrame.Angles(0, 0, rad(-50)), 6, col, 100, 0.2)
			sound("hindar", root.Position, 0.9, 0.5)
		elseif clip == "Raung" then
			sound("raung", root.Position, 0.5, 1)
		end
	end)
end

function On.Pamungkas(d)
	if d.clip == "Hantam" then
		ring(d.pos, d.r, skin(d.id).accent, 0.3)
		rocks(d.pos, d.r * 0.6, 9, 1.8)
		burst(d.pos + UP, "asap", rgb(120, 110, 106), 14, 22, 3, 0.8, 0)
		sound("berat", d.pos, 0.9, 0.7)
		CameraFx.shake(0.45, d.pos)
	end
end

function On.Kena(d)
	local root = rootOf(d.model)
	if not root then
		return
	end
	local pos = root.Position
	local involved = mine(d.by) or mine(d.model)
	if d.result == "dodge" then
		popup(pos, "MELESET", rgb(200, 200, 210), 18)
		return
	elseif d.result == "parry" then
		popup(pos, "TANGKIS SEMPURNA!", rgb(255, 230, 120), 26)
		orb(pos + UP, 2, 12, rgb(255, 236, 160), 0.25)
		burst(pos + UP, "kilau", rgb(255, 230, 140), 24, 40, 1.2, 0.5)
		sound("nyaring", pos, 1.4, 0.8)
		if involved then
			CameraFx.shake(0.45)
			CameraFx.kick(-8)
		end
		if d.by then
			Animator.play(d.by, "Terpukul", 0.08, 0.6)
			Animator.freeze(d.by, 0.14)
		end
		return
	elseif d.result == "block" then
		burst(pos + root.CFrame.LookVector * 2.5, "kilau", rgb(220, 220, 230), 10, 26, 0.8, 0.35)
		sound("kena", pos, 0.6, 0.5)
		if involved then
			CameraFx.shake(0.18)
		end
		return
	elseif d.result == "break" then
		popup(pos, "PERTAHANAN PECAH!", RED, 26)
		orb(pos, 3, 14, RED, 0.3)
		sound("berat", pos, 1.5, 0.8)
		Animator.play(d.model, "Terpukul", 0.08, 0.7)
		if involved then
			CameraFx.shake(0.6)
		end
		return
	end

	local toxic = d.kind == "racun"
	local col = if toxic then TOXIC elseif d.kind == "api" then EMBER elseif d.kind == "bayang" then SHADOW else rgb(150, 22, 26)
	popup(pos, tostring(d.dmg), if mine(d.model) then RED elseif d.heavy then rgb(255, 200, 70) elseif toxic then TOXIC else rgb(245, 240, 235), if d.quiet then 15 elseif d.heavy then 32 else 22)
	if d.quiet then
		return
	end
	flash(d.model, rgb(255, 235, 225), if d.heavy then 0.22 else 0.13)
	burst(pos + UP * 0.6, "kilau", col, if d.heavy then 22 else 11, if d.heavy then 42 else 28, if d.heavy then 1.6 else 1.1, 0.45, if toxic then 1 else 0.3)
	sound(if toxic then "basah" else "kena", pos, if d.heavy then 0.55 else 0.85, 0.7)
	if d.heavy then
		orb(pos, 2, 9, rgb(255, 230, 200), 0.14, 0.3)
		sound("hentak", pos, 0.7, 0.8)
	end
	local stop = if d.heavy then 0.11 else 0.055
	if d.stagger then
		Animator.play(d.model, "Terpukul", 0.07, if d.heavy then 0.6 else 0.32)
	end
	Animator.freeze(d.model, stop)
	if d.by then
		Animator.freeze(d.by, stop)
	end
	if involved then
		CameraFx.shake(if d.heavy then 0.5 else 0.24)
		if mine(d.by) and d.heavy then
			CameraFx.kick(-5)
		end
	end
end

function On.Pulih(d)
	local r = rootOf(d.model)
	if r then
		popup(r.Position, "+" .. d.n, rgb(120, 255, 130), 20)
	end
end

function On.Hindar(d)
	local r = rootOf(d.model)
	if r then
		if not mine(d.model) then
			Animator.play(d.model, "Melesat", 0.05, 0.3)
		end
		Fx.dash(d.model)
	end
end

function Fx.dash(model: Model)
	local r = rootOf(model)
	if r then
		burst(r.Position - UP * 2, "asap", rgb(90, 84, 88), 9, 12, 2.4, 0.5, 0)
		sound("hindar", r.Position, 1.2, 0.35)
	end
end

function On.Isyarat(d) -- ancang-ancang ultimate
	local r = rootOf(d.model)
	if not r then
		return
	end
	local s = skin(d.id)
	local pos = r.Position - UP * 2.9
	local disc = part(V3(0.15, 4, 4), CFrame.new(pos + UP * 0.2) * CFrame.Angles(0, 0, rad(90)), s.accent, Enum.Material.Neon, d.dur + 0.3)
	disc.Shape = Enum.PartType.Cylinder
	disc.Transparency = 0.72
	tween(disc, d.dur, { Size = V3(0.15, d.r * 2, d.r * 2), Transparency = 0.86 })
	tween(disc, 0.2, { Transparency = 1 }, nil, nil, d.dur)
	flash(d.model, s.accent, d.dur)
	for i = 1, 14 do -- serpihan tersedot ke badan
		local a = i / 14 * math.pi * 2
		local p = part(V3(0.5, 0.5, 2.4), CFrame.lookAt(pos + V3(math.cos(a) * 16, math.random() * 9, math.sin(a) * 16), r.Position), s.accent, Enum.Material.Neon, d.dur + 0.1, true)
		tween(p, d.dur * 0.6, { CFrame = CFrame.new(r.Position), Transparency = 0.4 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, math.random() * d.dur * 0.35)
	end
	CameraFx.shake(0.35, pos)
	if mine(d.model) then
		CameraFx.zoom(-10)
		task.delay(d.dur, CameraFx.zoom, 8)
		task.delay(d.dur + 0.5, CameraFx.zoom, 0)
	end
end

-- ================= KALARAK =================
function On.Jerat(d)
	local r = rootOf(d.model)
	if not r then
		return
	end
	local t = rootOf(d.target)
	local to = if t then t.Position else d.to
	for _ = 1, 3 do
		tendril(r.CFrame * V3(1, 0.8, -2), to, rgb(122, 52, 52), 0.6, if t then 0.34 else 0.12)
	end
	sound("basah", r.Position, 1.3, 0.8)
end

function On.Pusaran(d)
	local r = rootOf(d.model)
	if not r then
		return
	end
	for i = 0, 5 do
		task.delay(i * 0.17, function()
			if r.Parent then
				slash(CFrame.new(r.Position + UP * (i % 3 - 1) * 1.4) * CFrame.Angles(0, i * 2, 0), d.r * 0.82, rgb(255, 186, 50), 330, 0.22)
				sound("tebas", r.Position, 0.6 + i * 0.05, 0.5)
			end
		end)
	end
end

function On.Palung(d)
	for _, p in d.points do
		local disc = part(V3(0.12, 7, 7), CFrame.new(p + UP * 0.25) * CFrame.Angles(0, 0, rad(90)), RED, Enum.Material.Neon, d.delay + 0.05)
		disc.Shape = Enum.PartType.Cylinder
		disc.Transparency = 0.6
		task.delay(d.delay, function()
			spike(p, if d.last then 20 else 13, 1.7, rgb(38, 46, 42), Enum.Material.SmoothPlastic, V3(math.random(-12, 12), 0, math.random(-12, 12)), 0.35)
			spike(p, 7, 1.1, rgb(122, 62, 58), Enum.Material.SmoothPlastic, V3(math.random(18, 34), math.random(0, 360), 0), 0.3)
			burst(p + UP, "asap", rgb(80, 66, 66), 5, 16, 2, 0.6, 0)
		end)
	end
	task.delay(d.delay, function()
		if d.points[1] then
			sound("berat", d.points[1], if d.last then 0.8 else 1.4, 0.6)
			CameraFx.shake(if d.last then 0.8 else 0.35, d.points[1])
		end
	end)
end

-- ================= GERGAS =================
function On.Bidik(d)
	local disc = part(V3(0.12, 2, 2), CFrame.new(d.pos + UP * 0.25) * CFrame.Angles(0, 0, rad(90)), EMBER, Enum.Material.Neon, d.dur + 0.05)
	disc.Shape = Enum.PartType.Cylinder
	disc.Transparency = 0.6
	tween(disc, d.dur, { Size = V3(0.12, d.r * 2, d.r * 2) })
end

function On.Hantam(d)
	orb(d.pos + UP, 3, d.r * 1.5, EMBER, 0.25, 0.35)
	ring(d.pos, d.r * 1.2, EMBER, 0.35, 2)
	rocks(d.pos, d.r * 0.8, 14, 2.8)
	rocks(d.pos, d.r * 0.4, 7, 1.7)
	burst(d.pos + UP, "asap", rgb(100, 90, 88), 20, 34, 4, 1, 0)
	sound("berat", d.pos, 0.6, 1)
	CameraFx.shake(0.8, d.pos)
end

function On.Magma(d)
	for i = 1, d.n do
		task.delay(i * d.gap, function()
			local p = d.from + d.dir * (i * d.step)
			for _ = 1, 3 do
				local o = V3(math.random() - 0.5, 0, math.random() - 0.5) * 6
				spike(p + o, 6 + math.random() * 5, 1.6, rgb(176, 156, 122), Enum.Material.Limestone, V3(math.random(-26, 26), 0, math.random(-26, 26)), 0.45)
			end
			orb(p + UP, 1, 7, EMBER, 0.2, 0.4)
			burst(p + UP, "api", EMBER, 8, 18, 2.6, 0.5)
			CameraFx.shake(0.22, p)
			sound("hentak", p, 0.6, 0.7)
		end)
	end
end

function On.Meletus(d)
	orb(d.pos + UP * 3, 4, d.r * 2, rgb(255, 210, 150), 0.3, 0.1)
	orb(d.pos + UP * 3, 2, d.r * 1.7, EMBER, 0.55, 0.3)
	for i = 0, 2 do
		task.delay(i * 0.09, ring, d.pos, d.r * (1 + i * 0.12), EMBER, 0.5, 2.6)
	end
	rocks(d.pos, d.r * 0.75, 20, 3.6)
	rocks(d.pos, d.r * 0.4, 12, 2.4)
	burst(d.pos + UP * 3, "api", EMBER, 50, 70, 5, 0.9)
	burst(d.pos + UP * 3, "asap", rgb(60, 50, 50), 26, 44, 6, 1.6, 0)
	for _ = 1, 16 do -- pecahan tulang beterbangan
		local a, u = math.random() * math.pi * 2, 0.3 + math.random()
		local p = part(V3(0.7, 3, 0.7), CFrame.new(d.pos + UP * 3) * CFrame.Angles(a, a, 0), rgb(198, 176, 138), Enum.Material.Limestone, 0.8, true)
		tween(p, 0.7, { CFrame = CFrame.new(d.pos + V3(math.cos(a) * d.r, 14 * u, math.sin(a) * d.r)) * CFrame.Angles(a * 5, a * 3, 2), Transparency = 1 })
	end
	sound("berat", d.pos, 0.45, 1.4)
	CameraFx.shake(1, d.pos)
	CameraFx.kick(12)
end

-- ================= RAKSUR =================
function On.Kilat(d)
	bolt(d.from, d.to, SHADOW, 0.7, 0.3)
	bolt(d.from, d.to, rgb(30, 26, 34), 1.3, 0.4)
	burst(d.to, "asap", rgb(26, 24, 32), 7, 16, 2.6, 0.5, 0)
	local t = rootOf(d.slash)
	if t then
		slash(CFrame.new(t.Position) * CFrame.Angles(0, math.random() * 6, rad(math.random(-60, 60))), 5.5, SHADOW, 170, 0.22)
		sound("tebas", t.Position, 1.1, 0.7)
	else
		sound("hindar", d.to, 0.8, 0.6)
	end
end

function On.Rantai(d)
	local r = rootOf(d.model)
	if not r then
		return
	end
	local last = r.CFrame * V3(1.4, 0.5, -2.5)
	if #d.chain == 0 then
		bolt(last, d.to, SHADOW, 0.5, 0.3)
	end
	for i, m in d.chain do
		local t = rootOf(m)
		if t then
			local from, to = last, t.Position
			task.delay((i - 1) * 0.06, function()
				bolt(from, to, SHADOW, 0.6, 0.32)
				bolt(from, to, rgb(30, 26, 34), 1.1, 0.4)
			end)
			last = to
		end
	end
	sound("tebas", r.Position, 0.45, 0.9)
end

function On.Hilang(d)
	local body = d.model:FindFirstChild("TubuhMonster")
	if not body then
		return
	end
	local list = {}
	for _, p in body:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			p.LocalTransparencyModifier = 0.86
			table.insert(list, p)
		end
	end
	task.delay(d.dur, function()
		for _, p in list do
			p.LocalTransparencyModifier = 0
		end
	end)
end

-- ================= BOROKH =================
function On.Bom(d)
	local r = rootOf(d.model)
	if not r then
		return
	end
	local from = r.CFrame * V3(1.5, 2, -2)
	local p = part(V3(2.2, 2.2, 2.2), CFrame.new(from), TOXIC, Enum.Material.Neon, d.dur + 0.05, true)
	task.spawn(function()
		local t = 0
		while t < d.dur and p.Parent do
			t += task.wait()
			local a = math.min(t / d.dur, 1)
			p.CFrame = CFrame.new(from:Lerp(d.to, a) + UP * math.sin(a * math.pi) * 9)
		end
	end)
	sound("basah", from, 0.8, 0.7)
end

function On.Kabut(d)
	orb(d.pos + UP, 2, d.r * 1.8, TOXIC, 0.3, 0.3)
	ring(d.pos, d.r, TOXIC, 0.35)
	burst(d.pos + UP, "kilau", TOXIC, 26, 34, 1.8, 0.7)
	sound("basah", d.pos, 0.5, 1)
	CameraFx.shake(0.35, d.pos)
	local p = part(V3(d.r * 1.7, 1, d.r * 1.7), CFrame.new(d.pos + UP), TOXIC, Enum.Material.Neon, d.dur + 2)
	p.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX.asap
	e.Color = ColorSequence.new(rgb(140, 170, 60))
	e.Rate, e.Speed, e.Lifetime = 22, NumberRange.new(1, 3), NumberRange.new(1, 1.8)
	e.Size = NumberSequence.new(3, 6)
	e.Transparency = NumberSequence.new(0.6, 1)
	e.Parent = p
	task.delay(d.dur, function()
		e.Enabled = false
	end)
end

function On.Akar(d)
	local r = rootOf(d.model)
	if not r then
		return
	end
	local base = r.Position - UP * 2.8
	for i = -3, 3 do
		local dir = CFrame.Angles(0, rad(i * 13), 0):VectorToWorldSpace(d.dir)
		tendril(base, base + dir * d.r * (0.8 + math.random() * 0.2), rgb(120, 60, 56), 1, 0.45)
	end
	for _, m in d.targets do
		local t = rootOf(m)
		if t then
			for i = 0, 4 do
				local a = i / 5 * math.pi * 2
				spike(t.Position - UP * 3 + V3(math.cos(a) * 2.8, 0, math.sin(a) * 2.8), 8, 0.9, rgb(130, 66, 60), Enum.Material.SmoothPlastic, V3(math.sin(a) * -26, 0, math.cos(a) * 26), 1.1)
			end
			bolt(t.Position, r.Position, rgb(120, 255, 130), 0.4, 0.5)
		end
	end
	sound("basah", r.Position, 0.6, 1)
	CameraFx.shake(0.4, r.Position)
end

function On.Mekar(d)
	for i = 0, 11 do -- rahang gigi raksasa mengelilingi area
		local a = i / 12 * math.pi * 2
		spike(d.pos + V3(math.cos(a), 0, math.sin(a)) * d.r * 0.9, 13, 2.2, rgb(214, 200, 150), Enum.Material.SmoothPlastic, V3(math.sin(a) * -24, 0, math.cos(a) * 24), d.dur)
	end
end

function On.Denyut(d)
	ring(d.pos, d.r, TOXIC, 0.4, if d.last then 3 else 1.8)
	orb(d.pos + UP * 3, 3, if d.last then d.r * 1.7 else d.r, TOXIC, 0.35, 0.55)
	burst(d.pos + UP * 2, "kilau", TOXIC, 18, 50, 1.8, 0.7)
	sound("basah", d.pos, if d.last then 0.4 else 0.6, 1)
	CameraFx.shake(if d.last then 0.8 else 0.35, d.pos)
end

-- ================= Mutasi =================
function On.MulaiMutasi(d)
	local r = rootOf(d.model)
	if not r then
		return
	end
	local s = skin(d.id)
	sound("raung", r.Position, 0.4, 0.8)
	-- daging baru merambat dari kaki ke kepala
	for i = 1, 34 do
		local t = i / 34
		task.delay(t * d.dur * 0.85, function()
			if not r.Parent then
				return
			end
			local a = math.random() * math.pi * 2
			local w = 1.3 + math.random() * 0.8
			local off = V3(math.cos(a) * w, -2.6 + t * 5.4, math.sin(a) * w * 0.7)
			local size = 0.9 + t * 1.6
			local p = part(V3(0.2, 0.2, 0.2), r.CFrame * CFrame.new(off), if i % 4 == 0 then s.accent else s.color:Lerp(s.dark, math.random() * 0.8), if i % 4 == 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic, d.dur * (1 - t * 0.85) + 0.02, true)
			tween(p, 0.22, { Size = V3(size, size * 1.5, size) }, Enum.EasingStyle.Back)
			if i % 5 == 0 then
				sound("basah", r.Position, 0.7 + t, 0.5)
				CameraFx.shake(0.16 + t * 0.2, r.Position)
			end
		end)
	end
	if mine(d.model) then
		CameraFx.zoom(-20)
	end
end

function On.LedakanMutasi(d)
	local r = rootOf(d.model)
	if not r then
		return
	end
	local s = skin(d.id)
	local pos = r.Position
	orb(pos, 4, 26, s.accent, 0.35, 0.2)
	ring(pos - UP * 2.9, 20, s.accent, 0.45, 2.2)
	rocks(pos - UP * 3, 8, 12, 2)
	burst(pos, "kilau", s.accent, 36, 60, 2, 0.7)
	burst(pos, "asap", s.dark, 18, 34, 4, 1, 0)
	for _ = 1, 14 do -- kulit lama tercabik
		local a = math.random() * math.pi * 2
		local p = part(V3(1, 1.7, 0.4), CFrame.new(pos) * CFrame.Angles(a, a, a), s.color:Lerp(s.dark, math.random()), Enum.Material.SmoothPlastic, 0.7, true)
		tween(p, 0.6, { CFrame = CFrame.new(pos + V3(math.cos(a) * 15, math.random() * 8 - 2, math.sin(a) * 15)) * CFrame.Angles(a * 4, a * 7, 0), Size = V3(0.1, 0.1, 0.1) })
	end
	sound("berat", pos, 0.55, 1)
	CameraFx.shake(0.8, pos)
	if mine(d.model) then
		CameraFx.zoom(0)
		CameraFx.kick(18)
	end
end

function On.Kembali(d)
	local r = rootOf(d.model)
	if r then
		local s = skin(d.id)
		orb(r.Position, 9, 2, s.accent, 0.3, 0.3)
		burst(r.Position, "asap", s.dark, 22, 20, 4, 0.9, 0)
		sound("basah", r.Position, 0.7, 0.8)
	end
end

function On.Mati(d)
	local s = skin(d.id)
	orb(d.pos, 3, 16, s.accent, 0.4, 0.3)
	burst(d.pos, "kilau", s.accent, 34, 46, 1.8, 0.9)
	burst(d.pos, "asap", s.dark, 20, 22, 5, 1.4, 0)
	sound("berat", d.pos, 0.7, 0.9)
	CameraFx.shake(0.5, d.pos)
	local body = typeof(d.model) == "Instance" and d.model:FindFirstChild("TubuhMonster")
	if body then -- monster liar hancur perlahan
		for _, p in body:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				tween(p, 0.35 + math.random() * 0.4, { Transparency = 1, Color = s.dark })
			end
		end
	end
end

function Fx.handle(name: string, data: Data): boolean
	local fn = On[name]
	if fn then
		fn(data)
	end
	return fn ~= nil
end

return Fx
