--!strict
-- Masukan pemain -> permintaan ke server. Pukulan dasar diprediksi supaya terasa langsung.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Monsters = require(Shared:WaitForChild("Monsters"))
local HitMath = require(Shared:WaitForChild("HitMath"))
local Motion = require(Shared:WaitForChild("Motion"))
local Animator = require(script.Parent:WaitForChild("Animator"))
local CameraFx = require(script.Parent:WaitForChild("CameraFx"))
local Fx = require(script.Parent:WaitForChild("Fx"))
local Hud = require(script.Parent:WaitForChild("Hud"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Action = Remotes:WaitForChild("Aksi") :: RemoteEvent
local FxEvent = Remotes:WaitForChild("Fx") :: RemoteEvent

local me = Players.LocalPlayer
local busyUntil, combo, comboAt, dashAt = 0, 0, 0, 0
local holding, queued = false, 0
local faceUntil, faceDir = 0, Vector3.new(0, 0, -1)
local mouseAim = false

local function body(): (Model?, BasePart?, Humanoid?, Monsters.Monster?)
	local c = me.Character
	if not c then
		return nil, nil, nil, nil
	end
	local id = c:GetAttribute("Monster")
	return c, c:FindFirstChild("HumanoidRootPart") :: BasePart?, c:FindFirstChildOfClass("Humanoid"), if type(id) == "string" then Monsters.List[id] else nil
end

-- Bidikan: arah kamera/mouse, lalu menempel lembut ke musuh yang ada di jalurnya
local function aimPoint(root: BasePart, range: number): Vector3
	local cam = workspace.CurrentCamera
	local pos = root.Position
	local look = HitMath.flat(cam.CFrame.LookVector)
	if mouseAim then
		local m = UserInputService:GetMouseLocation()
		local ray = cam:ViewportPointToRay(m.X, m.Y)
		if math.abs(ray.Direction.Y) > 0.01 then
			local t = (pos.Y - ray.Origin.Y) / ray.Direction.Y
			if t > 0 and t < 300 then
				look = HitMath.flat(ray.Origin + ray.Direction * t - pos)
			end
		end
	end
	local dist = if mouseAim then math.max(look.Magnitude, 4) else range
	look = if look.Magnitude > 0.05 then look.Unit else HitMath.flat(root.CFrame.LookVector).Unit
	local best, score = nil :: Vector3?, math.huge
	Hud.eachFoe(function(m)
		local r = m:FindFirstChild("HumanoidRootPart") :: BasePart?
		local h = m:FindFirstChildOfClass("Humanoid")
		if r and h and h.Health > 0 then
			local d = HitMath.flat(r.Position - pos)
			local mag = d.Magnitude
			if mag > 0.1 and mag < range then
				local ang = math.deg(math.acos(math.clamp(d.Unit:Dot(look), -1, 1)))
				local limit = if mouseAim then 28 elseif mag < 14 then 110 else 50
				local s = mag + ang * 0.35
				if ang < limit and s < score then
					best, score = r.Position, s
				end
			end
		end
	end)
	return best or (pos + look * dist)
end

local function face(root: BasePart, aim: Vector3, dur: number)
	faceDir = HitMath.dir(root.Position, aim, root.CFrame.LookVector)
	faceUntil = os.clock() + dur
end

local function canAct(c: Model): boolean
	return not c:GetAttribute("Pingsan") and not c:GetAttribute("Bermutasi")
end

local function attack()
	local c, root, hum, def = body()
	if not c or not root or not hum or not def or hum.Health <= 0 then
		return
	end
	local now = os.clock()
	if not canAct(c) or now < busyUntil then
		queued = now
		return
	end
	if now - comboAt > Config.ComboReset then
		combo = 0
	end
	combo = combo % #def.combo + 1
	local s = def.combo[combo]
	comboAt = now + s.dur
	busyUntil = now + s.dur
	queued = 0
	local aim = aimPoint(root, 22)
	face(root, aim, s.windup + 0.12)
	Action:FireServer("Serang", aim)
	Fx.swing(c, s.clip, s.windup, s.dur)
	Motion.push(root, faceDir * s.lunge, s.windup + 0.06, 0.35)
end

local function skill(slot: string)
	local c, root, hum, def = body()
	if not c or not root or not hum or not def or hum.Health <= 0 then
		return
	end
	local rage = (c:GetAttribute("Amarah") or 0) :: number
	if not canAct(c) or os.clock() < (Hud.cooldown[slot] or 0) or (slot == "R" and rage < Config.RageMax) then
		Hud.deny(slot)
		return
	end
	local aim = aimPoint(root, 48)
	face(root, aim, 0.45)
	Action:FireServer(slot, aim)
end

local function dash()
	local c, root, hum, def = body()
	if not c or not root or not hum or not def or not canAct(c) or os.clock() < dashAt then
		return
	end
	dashAt = os.clock() + Config.DashCooldown
	busyUntil = os.clock() + Config.DashTime
	faceUntil = 0
	local dir = if hum.MoveDirection.Magnitude > 0.1 then hum.MoveDirection else root.CFrame.LookVector
	dir = HitMath.flat(dir).Unit
	Action:FireServer("Hindar")
	Animator.play(c, "Melesat", 0.05, 0.3)
	Motion.push(root, dir * Config.DashSpeed, Config.DashTime, 0.3)
	CameraFx.kick(7)
end

local function press(slot: string)
	if slot == "Serang" then
		holding = true
		attack()
	elseif slot == "Dash" then
		dash()
	elseif slot == "Tangkis" then
		Action:FireServer("Tangkis", true)
	else
		skill(slot)
	end
end
local function release(slot: string)
	if slot == "Serang" then
		holding = false
	elseif slot == "Tangkis" then
		Action:FireServer("Tangkis", false)
	end
end
local function revert()
	Action:FireServer("Kembali")
end

local KEY = {
	[Enum.KeyCode.Q] = "Q", [Enum.KeyCode.E] = "E", [Enum.KeyCode.R] = "R", [Enum.KeyCode.F] = "Tangkis", [Enum.KeyCode.LeftShift] = "Dash",
	[Enum.KeyCode.ButtonR2] = "Serang", [Enum.KeyCode.ButtonL2] = "Tangkis", [Enum.KeyCode.ButtonB] = "Dash",
	[Enum.KeyCode.ButtonX] = "Q", [Enum.KeyCode.ButtonY] = "E", [Enum.KeyCode.ButtonR1] = "R",
} :: { [Enum.KeyCode]: string }

Hud.build({
	press = press, release = release, revert = revert,
	mutate = function(id)
		Action:FireServer("Mutasi", id)
	end,
})
Hud.start()
Animator.start()
CameraFx.start()

UserInputService.InputBegan:Connect(function(i, used)
	if i.UserInputType == Enum.UserInputType.Touch then
		mouseAim = false
	end
	if used then
		return
	end
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		mouseAim = true
		press("Serang")
	elseif i.KeyCode == Enum.KeyCode.G then
		local _, _, _, def = body()
		if def then
			revert()
		else
			Hud.toggle()
		end
	elseif KEY[i.KeyCode] then
		mouseAim = i.UserInputType == Enum.UserInputType.Keyboard and UserInputService.MouseEnabled
		press(KEY[i.KeyCode])
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		release("Serang")
	elseif KEY[i.KeyCode] then
		release(KEY[i.KeyCode])
	end
end)

RunService.PreSimulation:Connect(function()
	local c, root, hum = body()
	if not c or not root or not hum then
		return
	end
	local now = os.clock()
	if (holding or (queued > 0 and now - queued < 0.3)) and now >= busyUntil and canAct(c) then
		attack()
	end
	if now < faceUntil then
		hum.AutoRotate = false
		local goal = CFrame.lookAt(root.Position, root.Position + faceDir)
		root.CFrame = root.CFrame:Lerp(goal, 0.45)
	elseif not hum.AutoRotate then
		hum.AutoRotate = true
	end
end)

FxEvent.OnClientEvent:Connect(function(name: string, d: { [string]: any })
	local c, root = body()
	if name == "Dorong" then
		if root then
			Motion.push(root, d.v, d.dur, d.keep)
		end
	elseif name == "Lompat" then
		if root then
			Motion.leap(root, d.to, d.dur, d.height)
		end
	elseif name == "Pindah" then
		if root then
			Motion.stop(root)
			root.CFrame = d.cf
			root.AssemblyLinearVelocity = Vector3.zero
		end
	elseif name == "Jeda" then
		Hud.cool(d.slot, d.dur)
	else
		if name == "Aksi" and d.model == c then
			busyUntil = math.max(busyUntil, os.clock() + d.dur - 0.1)
		elseif name == "Kena" and d.model == c and d.stagger then
			busyUntil, faceUntil = 0, 0
		elseif name == "LedakanMutasi" and d.model == c then
			-- tubuh baru bisa datang sesaat setelah sinyal ini
			task.wait()
		end
		Fx.handle(name, d)
	end
end)
