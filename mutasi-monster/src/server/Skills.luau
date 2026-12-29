--!strict
-- Serangan dasar dan 12 jurus. Tiap jurus: mulai -> ancang-ancang -> cek kena -> efek.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Monsters = require(Shared:WaitForChild("Monsters"))
local HitMath = require(Shared:WaitForChild("HitMath"))
local Combat = require(script.Parent:WaitForChild("Combat"))

type Fighter = Combat.Fighter
type Skill = (f: Fighter, aim: Vector3, dir: Vector3) -> ()

local Skills = {}
local List: { [string]: { [string]: Skill } } = { Kalarak = {}, Gergas = {}, Raksur = {}, Borokh = {} }
local UP = Vector3.yAxis

local function feet(f: Fighter): Vector3
	return f.root.Position - UP * 3
end

local function away(from: Vector3, t: Fighter, power: number, up: number): Vector3
	return HitMath.dir(from, t.root.Position, Vector3.zAxis) * power + UP * up
end

local function reach(f: Fighter, aim: Vector3, dir: Vector3, max: number, min: number): Vector3
	local d = math.clamp(HitMath.flat(aim - f.root.Position).Magnitude, min, max)
	d = Combat.wallStop(f.root.Position, dir, d)
	return f.root.Position + dir * d
end

-- ================= Klik: kombo dasar =================
function Skills.attack(f: Fighter, aim: Vector3): boolean
	if not Combat.free(f) or not f.monster then
		return false
	end
	local def = Monsters.List[f.monster]
	local now = os.clock()
	if now - f.comboAt > Config.ComboReset then
		f.combo = 0
	end
	f.combo = f.combo % #def.combo + 1
	local s = def.combo[f.combo]
	f.comboAt = now + s.dur
	local dir = HitMath.dir(f.root.Position, aim, f.root.CFrame.LookVector)
	Combat.face(f, dir)
	local ctx = Combat.begin(f, s.clip, s.windup, s.dur, 0.35)
	if f.kind == "wild" then
		Combat.push(f, dir * s.lunge, s.windup + 0.06, 0.4)
	end
	task.spawn(function()
		if not ctx:Wait(s.windup) then
			return
		end
		local from = f.root.Position
		if s.finisher then
			Combat.fx("Pamungkas", { model = f.model, id = f.monster, clip = s.clip, pos = feet(f) + dir * (if s.angle >= 180 then 0 else 6), r = s.range })
		end
		for _, t in Combat.arc(f, dir, s.range, s.angle) do
			local push = if s.angle >= 180 then away(from, t, s.knock, s.up) else dir * s.knock + UP * s.up
			Combat.hit(f, t, {
				dmg = s.dmg, stun = s.stun, knock = push, knockTime = if s.finisher then 0.32 else 0.14,
				heavy = s.finisher, finisher = s.finisher,
			})
		end
	end)
	return true
end

-- ================= KALARAK =================
function List.Kalarak.Q(f, _aim, dir)
	local ctx = Combat.begin(f, "Lempar", 0.26, 0.78, 0.15)
	if not ctx:Wait(0.26) then
		return
	end
	local from = f.root.Position
	local len = Combat.wallStop(from, dir, 44)
	local t = Combat.line(f, from, dir, len, 2.2)[1]
	Combat.fx("Jerat", { model = f.model, target = if t then t.model else nil, to = from + dir * len })
	if not t or not ctx:Wait(0.1) then
		return
	end
	local r = Combat.hit(f, t, { dmg = 14, stun = 1.0, kind = "jerat" })
	if r == "hit" then
		local dest = f.root.Position + dir * (Combat.radius(t) + 4)
		local d = HitMath.flat(dest - t.root.Position)
		Combat.push(t, d / 0.26 + UP * 16, 0.26, 1)
	end
end

function List.Kalarak.E(f)
	local ctx = Combat.begin(f, "Pusaran", 0.22, 1.35, 0.85, 1.2)
	if not ctx:Wait(0.22) then
		return
	end
	Combat.fx("Pusaran", { model = f.model, dur = 1.0, r = 13 })
	for i = 1, 5 do
		local last = i == 5
		for _, t in Combat.arc(f, Vector3.zAxis, 13, 180) do
			Combat.hit(f, t, {
				dmg = if last then 14 else 7, stun = if last then 0.8 else 0.35, heavy = last, finisher = last,
				knock = if last then away(f.root.Position, t, 60, 26) else away(f.root.Position, t, -8, 0), knockTime = if last then 0.3 else 0.12,
			})
		end
		if not ctx:Wait(0.2) then
			return
		end
	end
end

function List.Kalarak.R(f)
	local ctx = Combat.begin(f, "Cengkeram", 0.55, 2.6, 0, 2.6)
	Combat.fx("Isyarat", { model = f.model, r = 30, dur = 0.55, id = "Kalarak" })
	if not ctx:Wait(0.55) then
		return
	end
	local center = feet(f)
	for wave = 1, 5 do
		local points = {}
		for _, t in Combat.near(f, center, 30) do
			table.insert(points, HitMath.flat(t.root.Position) + UP * center.Y)
		end
		for i = 1, 5 do
			local a = (i / 5 + wave * 0.13) * math.pi * 2
			local d = 8 + (wave * 7 + i * 5) % 20
			table.insert(points, center + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d))
		end
		Combat.fx("Palung", { points = points, delay = 0.2, last = wave == 5 })
		if not ctx:Wait(0.2) then
			return
		end
		local done: { [Fighter]: boolean } = {}
		for _, p in points do
			for _, t in Combat.near(f, p, 4.5) do
				if not done[t] then
					done[t] = true
					local last = wave == 5
					Combat.hit(f, t, {
						dmg = if last then 26 else 11, stun = if last then 1.1 else 0.5, heavy = true, finisher = last, unblockable = last,
						knock = if last then away(center, t, 50, 46) else UP * 22, knockTime = 0.2, kind = "jerat",
					})
				end
			end
		end
		if not ctx:Wait(0.17) then
			return
		end
	end
end

-- ================= GERGAS =================
local function slam(f: Fighter, pos: Vector3, r: number, dmg: number, power: number, up: number)
	for _, t in Combat.near(f, pos, r) do
		Combat.hit(f, t, { dmg = dmg, stun = 0.95, heavy = true, finisher = true, knock = away(pos, t, power, up), knockTime = 0.28, kind = "hantam" })
	end
end

function List.Gergas.Q(f, aim, dir)
	local T = 0.72
	local to = reach(f, aim, dir, 40, 10)
	local ctx = Combat.begin(f, "Lompat", T, T + 0.45, 0, T + 0.2)
	Combat.fx("Bidik", { pos = to - UP * 3, r = 13, dur = T, id = "Gergas" })
	if not ctx:Wait(0.12) then
		return
	end
	Combat.leap(f, to, T - 0.12, 16)
	if not ctx:Wait(T - 0.12) then
		return
	end
	-- pakai titik mendarat yang diumumkan; posisi klien hanya boleh meleset sedikit
	local here = f.root.Position
	local at = if HitMath.flat(here - to).Magnitude < 10 then HitMath.flat(here) + UP * to.Y else to
	Combat.fx("Hantam", { pos = at - UP * 3, r = 13, id = "Gergas" })
	slam(f, at, 12, 26, 44, 44)
end

function List.Gergas.E(f, _aim, dir)
	local ctx = Combat.begin(f, "Hantam", 0.4, 0.95, 0)
	if not ctx:Wait(0.4) then
		return
	end
	local from = f.root.Position
	local len = Combat.wallStop(from, dir, 48)
	local steps = math.max(math.floor(len / 6), 1)
	Combat.fx("Magma", { from = feet(f), dir = dir, n = steps, step = 6, gap = 0.06 })
	local done: { [Fighter]: boolean } = {}
	for i = 1, steps do
		task.wait(0.06) -- gelombang tetap merambat walau pelakunya sudah bergerak
		if not f.alive then
			return
		end
		local p = from + dir * (i * 6)
		for _, t in Combat.near(f, p, 4.5) do
			if not done[t] then
				done[t] = true
				local r = Combat.hit(f, t, { dmg = 20, stun = 0.75, heavy = true, knock = dir * 14 + UP * 42, knockTime = 0.18, kind = "api" })
				if r == "hit" then
					Combat.dot(f, t, 4, 4, 0.5, "api")
				end
			end
		end
	end
end

function List.Gergas.R(f)
	local ctx = Combat.begin(f, "Raung", 1.05, 1.9, 0, 1.9)
	Combat.fx("Isyarat", { model = f.model, r = 30, dur = 1.05, id = "Gergas" })
	if not ctx:Wait(1.05) then
		return
	end
	local pos = f.root.Position
	Combat.fx("Meletus", { pos = feet(f), r = 30 })
	for _, t in Combat.near(f, pos, 30) do
		local d = HitMath.gap(pos, t.root.Position, Combat.radius(t))
		local k = 1 - 0.45 * d / 30
		local r = Combat.hit(f, t, { dmg = 62 * k, stun = 1.3, heavy = true, finisher = true, unblockable = true, knock = away(pos, t, 85 * k, 50), knockTime = 0.35, kind = "api" })
		if r == "hit" then
			Combat.dot(f, t, 5, 5, 0.5, "api")
		end
	end
end

-- ================= RAKSUR =================
function List.Raksur.Q(f, _aim, dir)
	local ctx = Combat.begin(f, "Terkam", 0.15, 0.55, 0)
	if not ctx:Wait(0.15) then
		return
	end
	local from = f.root.Position
	local len = Combat.wallStop(from, dir, 42)
	f.invulnUntil = math.max(f.invulnUntil, os.clock() + 0.28)
	Combat.push(f, dir * (len / 0.22), 0.22, 1)
	Combat.fx("Kilat", { from = from, to = from + dir * len, model = f.model })
	if not ctx:Wait(0.08) then
		return
	end
	for _, t in Combat.line(f, from, dir, len, 3.2) do
		Combat.hit(f, t, { dmg = 18, stun = 0.65, knock = UP * 24, knockTime = 0.12, kind = "bayang" })
	end
end

function List.Raksur.E(f, _aim, dir)
	local ctx = Combat.begin(f, "Lempar", 0.2, 0.55, 0.3)
	if not ctx:Wait(0.2) then
		return
	end
	local chain: { Model } = {}
	local used: { [Fighter]: boolean } = {}
	local first: Fighter?
	local best = math.huge
	for _, t in Combat.arc(f, dir, 36, 38) do
		local d = (t.root.Position - f.root.Position).Magnitude
		if d < best then
			first, best = t, d
		end
	end
	local cur = first
	local targets: { Fighter } = {}
	while cur and #targets < 5 do
		used[cur] = true
		table.insert(targets, cur)
		table.insert(chain, cur.model)
		local nextOne: Fighter? = nil
		for _, t in Combat.near(f, cur.root.Position, 24) do
			if not used[t] then
				nextOne = t
				break
			end
		end
		cur = nextOne
	end
	Combat.fx("Rantai", { model = f.model, chain = chain, to = f.root.Position + dir * 30 })
	local dmg = 18
	for _, t in targets do
		Combat.hit(f, t, { dmg = dmg, stun = 0.8, kind = "bayang", heavy = true })
		dmg *= 0.85
		task.wait(0.06)
	end
end

function List.Raksur.R(f)
	local ctx = Combat.begin(f, "Raung", 0.42, 2.3, 0, 2.3)
	Combat.fx("Isyarat", { model = f.model, r = 38, dur = 0.42, id = "Raksur" })
	if not ctx:Wait(0.42) then
		return
	end
	local home = f.root.CFrame
	local center = home.Position
	f.invulnUntil = math.max(f.invulnUntil, os.clock() + 1.9)
	Combat.fx("Hilang", { model = f.model, dur = 1.3 })
	local last = center
	for i = 1, 8 do
		local list = Combat.near(f, center, 38)
		local final = i == 8
		if #list > 0 then
			local t = list[(i - 1) % #list + 1]
			local a = i * 2.4
			local side = Vector3.new(math.cos(a), 0, math.sin(a))
			local spot = t.root.Position + side * (Combat.radius(t) + 4)
			Combat.fx("Kilat", { from = last, to = spot - side * 14, model = f.model, slash = t.model })
			Combat.blink(f, CFrame.lookAt(spot, t.root.Position))
			last = spot
			Combat.hit(f, t, {
				dmg = if final then 24 else 8, stun = if final then 1 else 0.4, heavy = final, finisher = final, unblockable = true,
				knock = if final then -side * 60 + UP * 34 else nil, kind = "bayang",
			})
		else
			local a = i * 2.4
			local spot = center + Vector3.new(math.cos(a) * 16, 0, math.sin(a) * 16)
			Combat.fx("Kilat", { from = last, to = spot, model = f.model })
			last = spot
		end
		if not ctx:Wait(0.16) then
			break
		end
	end
	if f.alive then
		-- selesai lebih cepat dari jatah: beri kendali lagi
		f.busyUntil = os.clock() + 0.25
		f.armorUntil = 0
	end
end

-- ================= BOROKH =================
function List.Borokh.Q(f, aim, dir)
	local ctx = Combat.begin(f, "Lempar", 0.32, 0.75, 0.2)
	if not ctx:Wait(0.32) then
		return
	end
	local to = reach(f, aim, dir, 50, 8) - UP * 3
	local T = 0.55
	Combat.fx("Bom", { model = f.model, to = to, dur = T })
	task.wait(T)
	Combat.fx("Kabut", { pos = to, r = 10, dur = 4 })
	for _, t in Combat.near(f, to, 9) do
		Combat.hit(f, t, { dmg = 16, stun = 0.6, heavy = true, knock = away(to, t, 22, 26), kind = "racun" })
	end
	for _ = 1, 8 do
		task.wait(0.5)
		for _, t in Combat.near(f, to, 9) do
			Combat.hit(f, t, { dmg = 4, noStagger = true, unblockable = true, quiet = true, kind = "racun" })
			Combat.slow(t, 0.8)
		end
	end
end

function List.Borokh.E(f, _aim, dir)
	local ctx = Combat.begin(f, "Cengkeram", 0.38, 1.0, 0)
	if not ctx:Wait(0.38) then
		return
	end
	local caught: { Model } = {}
	local list = Combat.arc(f, dir, 24, 42)
	for _, t in list do
		table.insert(caught, t.model)
	end
	Combat.fx("Akar", { model = f.model, dir = dir, targets = caught, r = 24 })
	for _, t in list do
		local r = Combat.hit(f, t, { dmg = 15, stun = 1.35, kind = "akar" })
		if r == "hit" then
			Combat.heal(f, 14)
		end
	end
end

function List.Borokh.R(f)
	local ctx = Combat.begin(f, "Raung", 0.75, 2.9, 0, 2.9)
	Combat.fx("Isyarat", { model = f.model, r = 28, dur = 0.75, id = "Borokh" })
	if not ctx:Wait(0.75) then
		return
	end
	local pos = feet(f)
	Combat.fx("Mekar", { pos = pos, r = 28, dur = 2.0 })
	for i = 1, 5 do
		local last = i == 5
		Combat.fx("Denyut", { pos = pos, r = 28, last = last })
		for _, t in Combat.near(f, pos, 28) do
			Combat.hit(f, t, {
				dmg = if last then 24 else 11, stun = if last then 1.1 else 0.35, heavy = last, finisher = last, unblockable = true, noStagger = not last,
				knock = if last then away(pos, t, 58, 34) else nil, knockTime = 0.3, kind = "racun",
			})
			Combat.slow(t, 1.2)
		end
		Combat.heal(f, f.hum.MaxHealth * 0.045)
		if not ctx:Wait(0.38) then
			return
		end
	end
end

-- ================= Pintu masuk =================
function Skills.use(f: Fighter, slot: string, aim: Vector3): boolean
	if not Combat.free(f) or not f.monster then
		return false
	end
	local info = Monsters.List[f.monster].skills[slot]
	local fn = List[f.monster][slot]
	if not info or not fn then
		return false
	end
	local now = os.clock()
	if now < (f.cd[slot] or 0) then
		return false
	end
	if slot == "R" then
		if f.rage < Config.RageMax then
			return false
		end
		f.rage = 0
	end
	f.cd[slot] = now + info.cd
	f.combo = 0
	Combat.tell(f, "Jeda", { slot = slot, dur = info.cd })
	local dir = HitMath.dir(f.root.Position, aim, f.root.CFrame.LookVector)
	Combat.face(f, dir)
	task.spawn(fn, f, aim, dir)
	return true
end

return Skills
