--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HitMath = require(Shared:WaitForChild("HitMath"))
local Combat = require(script.Parent:WaitForChild("Combat"))
local Skills = require(script.Parent:WaitForChild("Skills"))
local Mutation = require(script.Parent:WaitForChild("Mutation"))
local Body = require(script.Parent:WaitForChild("Body"))
local Wild = require(script.Parent:WaitForChild("Wild"))
local Action = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Aksi") :: RemoteEvent

Players.RespawnTime = 3.5
Combat.start()

-- ================= Pemain =================
local function onCharacter(player: Player, char: Model)
	local f = Combat.add(char, "player", player)
	f.hum.UseJumpPower = false
	f.hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	f.onDeath = function(_: Combat.Fighter, by: Combat.Fighter?)
		if f.monster then
			Combat.fx("Mati", { model = char, id = f.monster, pos = f.root.Position })
			Body.detach(char)
			Combat.setMonster(f, nil)
		end
		if by and by ~= f and by.player then
			Mutation.reward(by)
		end
	end
	char.AncestryChanged:Connect(function(_, parent)
		if parent == nil then
			Body.forget(char)
			Combat.remove(char)
		end
	end)
end

local function onPlayer(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local kill = Instance.new("IntValue")
	kill.Name = "Tumbang"
	kill.Parent = stats
	stats.Parent = player
	player.CharacterAdded:Connect(function(c)
		onCharacter(player, c)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
end

-- ================= Permintaan klien =================
-- Klien hanya boleh "meminta". Semua dicek ulang di sini.
local budget: { [Player]: { n: number, at: number } } = {}
local function allow(p: Player): boolean
	local b = budget[p]
	local now = os.clock()
	if not b then
		b = { n = 30, at = now }
		budget[p] = b
	end
	b.n = math.min(b.n + (now - b.at) * 25, 30)
	b.at = now
	if b.n < 1 then
		return false
	end
	b.n -= 1
	return true
end

Action.OnServerEvent:Connect(function(player: Player, kind: unknown, arg: unknown)
	if type(kind) ~= "string" or not allow(player) then
		return
	end
	local f = Combat.of(player)
	if not f or not f.alive then
		return
	end
	if kind == "Serang" or kind == "Q" or kind == "E" or kind == "R" then
		if not HitMath.validVector(arg) then
			return
		end
		local aim = arg :: Vector3
		if (aim - f.root.Position).Magnitude > 2000 then
			return
		end
		if kind == "Serang" then
			Skills.attack(f, aim)
		else
			Skills.use(f, kind, aim)
		end
	elseif kind == "Hindar" then
		Combat.dash(f)
	elseif kind == "Tangkis" then
		Combat.block(f, arg == true)
	elseif kind == "Mutasi" then
		if type(arg) == "string" and #arg < 20 then
			Mutation.mutate(f, arg)
		end
	elseif kind == "Kembali" then
		Mutation.revert(f)
	end
end)

Players.PlayerRemoving:Connect(function(p)
	budget[p] = nil
end)

-- ================= Arena =================
local arena = workspace:WaitForChild("Arena")
for _, d in arena:GetDescendants() do
	if d:IsA("ProximityPrompt") and d:GetAttribute("Jenis") then
		d.Triggered:Connect(function(player)
			local f = Combat.of(player)
			if f then
				Mutation.mutate(f, d:GetAttribute("Jenis") :: string)
			end
		end)
	end
end
-- Boneka latihan: pulih sendiri, tidak pernah tumbang
for _, m in (arena:WaitForChild("Boneka") :: Instance):GetChildren() do
	if m:IsA("Model") then
		local f = Combat.add(m, "dummy")
		task.spawn(function()
			while m.Parent do
				task.wait(0.5)
				if os.clock() - f.lastAt > 3 or f.hum.Health < f.hum.MaxHealth * 0.2 then
					f.hum.Health = f.hum.MaxHealth
				end
			end
		end)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayer, p)
end
Wild.start()
