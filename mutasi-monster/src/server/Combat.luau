--!strict
-- Inti pertarungan. Server memegang semua keputusan: siapa kena, berapa kerusakan, siapa pingsan.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Monsters = require(Shared:WaitForChild("Monsters"))
local HitMath = require(Shared:WaitForChild("HitMath"))
local Motion = require(Shared:WaitForChild("Motion"))
local Fx = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fx") :: RemoteEvent

export type Fighter = {
	model: Model, hum: Humanoid, root: BasePart, player: Player?, kind: string, -- "player" | "wild" | "dummy"
	monster: string?, mutating: boolean, alive: boolean,
	stunUntil: number, busyUntil: number, invulnUntil: number, armorUntil: number, slowUntil: number,
	busySpeed: number, token: number,
	blocking: boolean, blockStart: number, blockEnd: number, guard: number, guardHit: number,
	rage: number, combo: number, comboAt: number, cd: { [string]: number },
	power: number, lastBy: Fighter?, lastAt: number, mutateAt: number, cache: { [string]: any },
	onDeath: ((Fighter, Fighter?) -> ())?,
}
export type Hit = {
	dmg: number, stun: number?, knock: Vector3?, knockTime: number?, heavy: boolean?,
	unblockable: boolean?, noStagger: boolean?, kind: string?, quiet: boolean?, finisher: boolean?,
}

local Combat = {}
local fighters: { [Model]: Fighter } = {}
Combat.fighters = fighters
local clock = os.clock

-- ================= Daftar petarung =================
function Combat.add(model: Model, kind: string, player: Player?): Fighter
	local hum = model:WaitForChild("Humanoid") :: Humanoid
	local root = model:WaitForChild("HumanoidRootPart") :: BasePart
	local f: Fighter = {
		model = model, hum = hum, root = root, player = player, kind = kind,
		monster = nil, mutating = false, alive = true,
		stunUntil = 0, busyUntil = 0, invulnUntil = 0, armorUntil = 0, slowUntil = 0,
		busySpeed = 1, token = 0,
		blocking = false, blockStart = 0, blockEnd = 0, guard = Config.GuardMax, guardHit = 0,
		rage = 0, combo = 0, comboAt = 0, cd = {},
		power = 1, lastBy = nil, lastAt = 0, mutateAt = 0, cache = {}, onDeath = nil,
	}
	fighters[model] = f
	hum.Died:Connect(function()
		if not f.alive then
			return
		end
		f.alive = false
		f.token += 1
		local by = if f.lastBy and clock() - f.lastAt < 9 then f.lastBy else nil
		if f.onDeath then
			f.onDeath(f, by)
		end
	end)
	return f
end

function Combat.remove(model: Model)
	local f = fighters[model]
	if f then
		f.alive = false
		f.token += 1
		fighters[model] = nil
	end
end

function Combat.of(player: Player): Fighter?
	local c = player.Character
	return if c then fighters[c] else nil
end

function Combat.fx(name: string, data: { [string]: any })
	Fx:FireAllClients(name, data)
end

function Combat.tell(f: Fighter, name: string, data: { [string]: any })
	if f.player then
		Fx:FireClient(f.player, name, data)
	end
end

function Combat.setMonster(f: Fighter, id: string?)
	f.monster = id
	f.combo = 0
	f.cd = {}
	f.guard = Config.GuardMax
	f.blocking = false
	f.model:SetAttribute("Monster", id)
end

-- ================= Pertanyaan =================
function Combat.radius(f: Fighter): number
	return if f.monster then Monsters.List[f.monster].radius else 1.5
end

function Combat.canHurt(a: Fighter?, t: Fighter): boolean
	if not t.alive or a == t or t.mutating then
		return false
	end
	if t.kind == "dummy" then
		return true
	end
	if t.monster == nil then -- manusia biasa aman
		return false
	end
	if a and a.kind == "wild" and t.kind == "wild" then
		return false
	end
	if a and a.kind == "player" and t.kind == "player" and not Config.PvP then
		return false
	end
	return true
end

function Combat.free(f: Fighter): boolean
	local now = clock()
	local grace = if f.player then 0.07 else 0 -- toleransi goyangan jaringan
	return f.alive and f.monster ~= nil and not f.mutating and now >= f.stunUntil and now >= f.busyUntil - grace
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
local function walls(): { Instance }
	local arena = workspace:FindFirstChild("Arena")
	local w = arena and arena:FindFirstChild("Halang")
	return if w then { w } else {}
end

-- Dinding menahan serangan
function Combat.clear(from: Vector3, to: Vector3): boolean
	rayParams.FilterDescendantsInstances = walls()
	return workspace:Raycast(from, to - from, rayParams) == nil
end

function Combat.wallStop(from: Vector3, dir: Vector3, len: number): number
	rayParams.FilterDescendantsInstances = walls()
	local r = workspace:Raycast(from, dir * len, rayParams)
	return if r then math.max((r.Position - from).Magnitude - 3, 0) else len
end

function Combat.arc(a: Fighter, dir: Vector3, range: number, half: number): { Fighter }
	local out = {}
	local p = a.root.Position
	for _, t in fighters do
		if Combat.canHurt(a, t) and HitMath.inArc(p, dir, t.root.Position, Combat.radius(t), range, half) and Combat.clear(p, t.root.Position) then
			table.insert(out, t)
		end
	end
	return out
end

function Combat.near(a: Fighter?, pos: Vector3, range: number): { Fighter }
	local out: { Fighter } = {}
	for _, t in fighters do
		if Combat.canHurt(a, t) and HitMath.inArc(pos, Vector3.zAxis, t.root.Position, Combat.radius(t), range, 180, 12) then
			table.insert(out, t)
		end
	end
	table.sort(out, function(x: Fighter, y: Fighter)
		return (x.root.Position - pos).Magnitude < (y.root.Position - pos).Magnitude
	end)
	return out
end

function Combat.line(a: Fighter, from: Vector3, dir: Vector3, len: number, half: number): { Fighter }
	local found: { { t: Fighter, d: number } } = {}
	for _, t in fighters do
		if Combat.canHurt(a, t) then
			local d = HitMath.alongLine(from, dir, len, half, t.root.Position, Combat.radius(t))
			if d then
				table.insert(found, { t = t, d = d })
			end
		end
	end
	table.sort(found, function(x: { t: Fighter, d: number }, y: { t: Fighter, d: number })
		return x.d < y.d
	end)
	local out = {}
	for _, x in found do
		table.insert(out, x.t)
	end
	return out
end

-- ================= Gerak paksa =================
function Combat.push(t: Fighter, v: Vector3, dur: number, keep: number?)
	if t.kind == "dummy" or not t.alive then
		return
	end
	if t.player then
		Combat.tell(t, "Dorong", { v = v, dur = dur, keep = keep })
	else
		Motion.push(t.root, v, dur, keep)
	end
end

function Combat.leap(t: Fighter, to: Vector3, dur: number, height: number)
	if t.player then
		Combat.tell(t, "Lompat", { to = to, dur = dur, height = height })
	else
		Motion.leap(t.root, to, dur, height)
	end
end

function Combat.blink(t: Fighter, cf: CFrame)
	if t.player then
		Combat.tell(t, "Pindah", { cf = cf })
	else
		t.root.CFrame = cf
	end
end

function Combat.face(f: Fighter, dir: Vector3)
	if not f.player and f.kind == "wild" then
		f.root.CFrame = CFrame.lookAt(f.root.Position, f.root.Position + dir)
	end
end

-- ================= Aksi =================
export type Ctx = { f: Fighter, token: number, Wait: (Ctx, number) -> boolean }

local Ctx = {}
Ctx.__index = Ctx
-- true bila aksi masih berjalan (tidak dipatahkan, mati, atau kembali jadi manusia)
function Ctx.Wait(self: any, t: number): boolean
	if t > 0 then
		task.wait(t)
	end
	return self.f.token == self.token and self.f.alive
end

function Combat.begin(f: Fighter, clip: string, windup: number, dur: number, speed: number, armor: number?): Ctx
	f.token += 1
	local now = clock()
	f.busyUntil = now + dur
	f.busySpeed = speed
	f.blocking = false
	if armor then
		f.armorUntil = math.max(f.armorUntil, now + armor)
	end
	Combat.fx("Aksi", { model = f.model, clip = clip, windup = windup, dur = dur })
	return (setmetatable({ f = f, token = f.token }, Ctx) :: any) :: Ctx
end

function Combat.stun(f: Fighter, dur: number)
	f.stunUntil = math.max(f.stunUntil, clock() + dur)
	f.token += 1
	f.busyUntil = 0
	f.blocking = false
end

function Combat.addRage(f: Fighter, n: number)
	f.rage = math.clamp(f.rage + n, 0, Config.RageMax)
end

function Combat.heal(f: Fighter, n: number)
	if f.alive then
		f.hum.Health = math.min(f.hum.Health + n, f.hum.MaxHealth)
		Combat.fx("Pulih", { model = f.model, n = math.round(n) })
	end
end

-- Satu pintu untuk semua kerusakan
function Combat.hit(a: Fighter?, t: Fighter, h: Hit): string
	if not Combat.canHurt(a, t) then
		return "none"
	end
	local now = clock()
	local data: { [string]: any } = {
		model = t.model, by = if a then a.model else nil, kind = h.kind or "tebas",
		heavy = h.heavy == true, quiet = h.quiet == true, result = "hit", dmg = 0,
	}
	if now < t.invulnUntil then
		data.result = "dodge"
		if not h.quiet then
			Combat.fx("Kena", data)
		end
		return "dodge"
	end

	local dmg = h.dmg * (if a then a.power else 1)
	if t.blocking and not h.unblockable and a then
		local look = HitMath.flat(t.root.CFrame.LookVector)
		local to = HitMath.dir(t.root.Position, a.root.Position, look)
		if look:Dot(to) > -0.1 then
			if now - t.blockStart <= Config.ParryWindow then
				data.result = "parry"
				Combat.addRage(t, 14)
				t.guard = math.min(t.guard + 25, Config.GuardMax)
				if now >= a.armorUntil then
					Combat.stun(a, Config.ParryStun)
				end
				Combat.fx("Kena", data)
				return "parry"
			end
			t.guard -= dmg * (if h.heavy then 2 else 1.3)
			t.guardHit = now
			t.lastBy = a
			t.lastAt = now
			if t.guard <= 0 then
				t.guard = Config.GuardMax * 0.5
				Combat.stun(t, Config.GuardBreakStun)
				data.result = "break"
				Combat.fx("Kena", data)
				return "break"
			end
			local chip = dmg * Config.BlockChip
			t.hum:TakeDamage(math.min(chip, math.max(t.hum.Health - 1, 0)))
			data.result, data.dmg = "block", math.max(math.round(chip), 1)
			Combat.fx("Kena", data)
			if h.knock then
				Combat.push(t, HitMath.flat(h.knock) * 0.4, 0.14)
			end
			return "block"
		end
	end

	if a then
		t.lastBy = a
		t.lastAt = now
		Combat.addRage(a, dmg * Config.RageDeal)
	end
	Combat.addRage(t, dmg * Config.RageTake)

	local armored = now < t.armorUntil
	data.dmg = math.max(math.round(dmg), 1)
	data.stagger = not armored and not h.noStagger
	if data.stagger then
		Combat.stun(t, h.stun or 0.3)
		if h.knock then
			local w = if t.monster then Monsters.List[t.monster].weight else 1
			Combat.push(t, Vector3.new(h.knock.X * w, h.knock.Y, h.knock.Z * w), h.knockTime or 0.2)
		end
		if h.finisher then
			-- sesaat kebal setelah terpental: tidak bisa dikunci tanpa henti
			local stunFor = h.stun or 0.3
			task.delay(stunFor, function()
				t.invulnUntil = math.max(t.invulnUntil, clock() + 0.45)
			end)
		end
	end
	Combat.fx("Kena", data)
	t.hum:TakeDamage(dmg)
	return "hit"
end

-- Racun / terbakar
function Combat.dot(a: Fighter?, t: Fighter, dmg: number, times: number, gap: number, kind: string)
	task.spawn(function()
		for _ = 1, times do
			task.wait(gap)
			if not t.alive or (a and not a.alive and a.player == nil) then
				return
			end
			Combat.hit(a, t, { dmg = dmg, noStagger = true, unblockable = true, quiet = true, kind = kind })
		end
	end)
end

function Combat.slow(t: Fighter, dur: number)
	t.slowUntil = math.max(t.slowUntil, clock() + dur)
end

-- ================= Tangkis & hindar =================
function Combat.block(f: Fighter, on: boolean)
	local now = clock()
	if on then
		if Combat.free(f) and not f.blocking and now - f.blockEnd >= Config.BlockCooldown then
			f.blocking = true
			f.blockStart = now
		end
	elseif f.blocking then
		f.blocking = false
		f.blockEnd = now
	end
end

function Combat.dash(f: Fighter): boolean
	local now = clock()
	if not f.alive or f.monster == nil or f.mutating or now < f.stunUntil or now < (f.cd.Dash or 0) then
		return false
	end
	-- hindaran boleh memotong serangan biasa, tapi bukan jurus berzirah
	if now < f.busyUntil and now < f.armorUntil then
		return false
	end
	f.token += 1
	f.busyUntil = now + Config.DashTime
	f.busySpeed = 1
	f.blocking = false
	f.cd.Dash = now + Config.DashCooldown
	f.invulnUntil = math.max(f.invulnUntil, now + Config.DashInvuln)
	Combat.fx("Hindar", { model = f.model })
	Combat.tell(f, "Jeda", { slot = "Dash", dur = Config.DashCooldown })
	return true
end

-- ================= Pembaruan rutin =================
local function put(m: Model, name: string, v: any)
	if m:GetAttribute(name) ~= v then
		m:SetAttribute(name, v)
	end
end

function Combat.update(dt: number)
	local now = clock()
	for _, f in fighters do
		if f.kind ~= "dummy" and f.alive then
			local stunned = now < f.stunUntil
			if f.blocking and stunned then
				f.blocking = false
				f.blockEnd = now
			end
			if now - f.guardHit > Config.GuardRegenDelay then
				f.guard = math.min(f.guard + Config.GuardRegen * dt, Config.GuardMax)
			end
			put(f.model, "Pingsan", stunned)
			put(f.model, "Tangkis", f.blocking)
			put(f.model, "Lambat", now < f.slowUntil)
			put(f.model, "Guard", math.round(f.guard))
			put(f.model, "Amarah", math.floor(f.rage))
			local speed, jump = 16, 7.2
			if f.monster then
				local m = Monsters.List[f.monster]
				speed, jump = m.speed, m.jump
				if f.kind == "wild" then
					speed *= f.cache.pace or 0.8
				end
			end
			if f.mutating or stunned then
				speed, jump = 0, 0
			elseif now < f.busyUntil then
				speed *= f.busySpeed
				jump = if f.busySpeed < 0.6 then 0 else jump
			elseif f.blocking then
				speed *= 0.35
				jump = 0
			end
			if now < f.slowUntil then
				speed *= 0.6
			end
			if f.hum.WalkSpeed ~= speed then
				f.hum.WalkSpeed = speed
			end
			if f.hum.JumpHeight ~= jump then
				f.hum.JumpHeight = jump
			end
		end
	end
end

function Combat.start()
	RunService.Heartbeat:Connect(Combat.update)
	Players.PlayerRemoving:Connect(function(p)
		if p.Character then
			Combat.remove(p.Character)
		end
	end)
end

return Combat
