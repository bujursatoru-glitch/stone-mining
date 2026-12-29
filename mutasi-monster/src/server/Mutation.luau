--!strict
-- Berubah jadi monster dan kembali jadi manusia.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Monsters = require(Shared:WaitForChild("Monsters"))
local HitMath = require(Shared:WaitForChild("HitMath"))
local Body = require(script.Parent:WaitForChild("Body"))
local Combat = require(script.Parent:WaitForChild("Combat"))

type Fighter = Combat.Fighter
local Mutation = {}

function Mutation.wear(f: Fighter, id: string, healthScale: number)
	local def = Monsters.List[id]
	local ratio = math.clamp(f.hum.Health / math.max(f.hum.MaxHealth, 1), 0.05, 1)
	Body.attach(f.model, id)
	f.hum.MaxHealth = math.round(def.health * healthScale)
	f.hum.Health = f.hum.MaxHealth * (if f.kind == "wild" then 1 else math.max(ratio, 0.6))
	Combat.setMonster(f, id)
end

function Mutation.mutate(f: Fighter, id: string): boolean
	if Monsters.List[id] == nil or not f.alive or f.monster or f.mutating or os.clock() < f.mutateAt then
		return false
	end
	f.mutating = true
	f.token += 1
	local token = f.token
	f.model:SetAttribute("Bermutasi", id)
	Combat.fx("MulaiMutasi", { model = f.model, id = id, dur = Config.MutateTime })
	task.delay(Config.MutateTime, function()
		f.mutating = false
		if not f.alive or f.token ~= token or not f.model.Parent then
			return
		end
		f.model:SetAttribute("Bermutasi", nil)
		Mutation.wear(f, id, 1)
		Combat.fx("LedakanMutasi", { model = f.model, id = id })
		Combat.begin(f, "Raung", 0.3, 0.95, 0.2, 0.95)
		-- gelombang kejut mendorong yang terlalu dekat
		for _, t in Combat.near(f, f.root.Position, 12) do
			Combat.push(t, HitMath.dir(f.root.Position, t.root.Position, Vector3.zAxis) * 50 + Vector3.yAxis * 18, 0.25)
		end
	end)
	return true
end

function Mutation.revert(f: Fighter): boolean
	if not f.alive or not f.monster or f.mutating or os.clock() < f.stunUntil or os.clock() < f.busyUntil then
		return false
	end
	local id = f.monster
	f.token += 1
	f.mutateAt = os.clock() + Config.MutateCooldown
	local ratio = f.hum.Health / f.hum.MaxHealth
	Combat.fx("Kembali", { model = f.model, id = id })
	Combat.setMonster(f, nil)
	f.rage = 0
	Body.detach(f.model)
	f.hum.MaxHealth = 100
	f.hum.Health = math.max(100 * ratio, 1)
	Combat.tell(f, "Jeda", { slot = "Mutasi", dur = Config.MutateCooldown })
	return true
end

-- Hadiah menjatuhkan lawan: skor, nyawa, dan amarah
function Mutation.reward(by: Fighter)
	local p = by.player
	if not p then
		return
	end
	local stats = p:FindFirstChild("leaderstats")
	local kill = stats and stats:FindFirstChild("Tumbang")
	if kill then
		(kill :: IntValue).Value += 1
	end
	Combat.addRage(by, 25)
	if by.alive and by.monster then
		Combat.heal(by, by.hum.MaxHealth * 0.15)
	end
end

return Mutation
