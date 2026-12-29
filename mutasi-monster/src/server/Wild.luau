--!strict
-- Monster liar: berkeliaran, mengejar pemain yang sudah bermutasi, menyerang dengan jurus yang sama.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Monsters = require(Shared:WaitForChild("Monsters"))
local HitMath = require(Shared:WaitForChild("HitMath"))
local Combat = require(script.Parent:WaitForChild("Combat"))
local Skills = require(script.Parent:WaitForChild("Skills"))
local Mutation = require(script.Parent:WaitForChild("Mutation"))

type Fighter = Combat.Fighter
local Wild = {}
local rng = Random.new()

local function shell(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2.4, 2.6, 2)
	root.Transparency = 1
	root.CanCollide = true
	root.Parent = m
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = 1.7
	hum.RequiresNeck = false
	hum.BreakJointsOnDeath = false
	hum.UseJumpPower = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.Parent = m
	m.PrimaryPart = root
	return m
end

local function ringPoint(): Vector3
	local a = rng:NextNumber(0, math.pi * 2)
	local r = rng:NextNumber(Config.SafeRadius + 30, Config.ArenaRadius - 18)
	return Vector3.new(math.cos(a) * r, 4, math.sin(a) * r)
end

local function pickTarget(f: Fighter): Fighter?
	local best: Fighter? = nil
	local bd = Config.WildAggro
	for _, t in Combat.fighters do
		if t.kind == "player" and t.alive and t.monster and not t.mutating then
			local p = HitMath.flat(t.root.Position)
			local d = (p - HitMath.flat(f.root.Position)).Magnitude
			if d < bd and p.Magnitude > Config.SafeRadius then
				best, bd = t, d
			end
		end
	end
	return best
end

local function think(f: Fighter)
	local def = Monsters.List[f.monster :: string]
	local nextSwing, nextSkill = 0, os.clock() + rng:NextNumber(2, 4)
	local swings, goal, goalAt = 0, ringPoint(), 0
	local stuck, lastPos = 0, f.root.Position
	while f.alive and f.model.Parent do
		task.wait(0.1)
		if not f.alive then
			break
		end
		local now = os.clock()
		local pos = f.root.Position
		if pos.Y < -40 then
			f.hum.Health = 0
			break
		end
		local t = pickTarget(f)
		if t then
			f.cache.pace = 0.85
			local d = HitMath.gap(pos, t.root.Position, Combat.radius(t))
			local melee = def.combo[1].range - 2.5
			if Combat.free(f) then
				if f.blocking and now - f.blockStart > 0.8 then
					Combat.block(f, false)
				end
				if f.rage >= Config.RageMax and d < 20 then
					Skills.use(f, "R", t.root.Position)
				elseif now > nextSkill and d < 36 then
					local slot = if d > 14 then "Q" elseif rng:NextNumber() < 0.65 then "E" else "Q"
					if Skills.use(f, slot, t.root.Position) then
						nextSkill = now + rng:NextNumber(4, 7)
						nextSwing = now + 1.4
					end
				elseif d < melee and now > nextSwing and not f.blocking then
					if t.busyUntil > now and rng:NextNumber() < 0.22 then
						Combat.block(f, true)
						nextSwing = now + 0.9
					elseif Skills.attack(f, t.root.Position) then
						swings += 1
						local s = def.combo[f.combo]
						if swings >= rng:NextInteger(2, #def.combo) then
							swings = 0
							nextSwing = now + s.dur + rng:NextNumber(0.7, 1.4) -- celah untuk dibalas
						else
							nextSwing = now + s.dur + 0.05
						end
					end
				end
			end
			if d > melee * 0.7 then
				f.hum:MoveTo(t.root.Position)
			elseif now < f.busyUntil then
				f.hum:MoveTo(pos)
			else -- mengitari mangsa
				local side = HitMath.dir(pos, t.root.Position, Vector3.zAxis):Cross(Vector3.yAxis)
				f.hum:MoveTo(pos + side * (if math.floor(now) % 4 < 2 then 6 else -6))
			end
		else
			f.cache.pace = 0.4
			Combat.block(f, false)
			if now > goalAt or HitMath.flat(goal - pos).Magnitude < 6 then
				goal, goalAt = ringPoint(), now + rng:NextNumber(5, 9)
			end
			f.hum:MoveTo(goal)
		end
		-- jangan masuk alun-alun aman
		local flat = HitMath.flat(pos)
		if flat.Magnitude < Config.SafeRadius + 3 then
			f.hum:MoveTo(HitMath.dir(Vector3.zero, flat, Vector3.zAxis) * (Config.SafeRadius + 20))
		end
		-- tersangkut: lompat
		if (pos - lastPos).Magnitude < 0.15 and f.hum.MoveDirection.Magnitude > 0.1 and Combat.free(f) then
			stuck += 1
			if stuck > 6 then
				stuck = 0
				f.hum.Jump = true
				goalAt = 0
			end
		else
			stuck = 0
		end
		lastPos = pos
	end
end

function Wild.spawn(id: string)
	local def = Monsters.List[id]
	local m = shell(def.name .. " Liar")
	m:SetAttribute("Liar", true)
	m:PivotTo(CFrame.new(ringPoint()))
	local folder = workspace:FindFirstChild("MonsterLiar") or Instance.new("Folder")
	folder.Name = "MonsterLiar"
	folder.Parent = workspace
	m.Parent = folder
	local f = Combat.add(m, "wild")
	f.root:SetNetworkOwner(nil)
	f.power = Config.WildDamage
	Mutation.wear(f, id, Config.WildHealth)
	Combat.fx("LedakanMutasi", { model = m, id = id })
	f.onDeath = function(_: Fighter, by: Fighter?)
		if by and by.player then
			Mutation.reward(by)
		end
		Combat.fx("Mati", { model = m, id = id, pos = f.root.Position })
		f.root.Anchored = true
		task.delay(0.9, function()
			Combat.remove(m)
			m:Destroy()
		end)
		task.delay(Config.WildRespawn, function()
			Wild.spawn(Monsters.Order[rng:NextInteger(1, #Monsters.Order)])
		end)
	end
	task.spawn(think, f)
end

function Wild.start()
	for i = 1, Config.WildCount do
		Wild.spawn(Monsters.Order[(i - 1) % #Monsters.Order + 1])
	end
end

return Wild
