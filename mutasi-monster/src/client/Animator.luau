--!strict
-- Menjalankan Poses untuk setiap tubuh monster, di setiap klien.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Poses = require(Shared:WaitForChild("Poses"))
local Rig = require(Shared:WaitForChild("Rig"))

type Anim = {
	id: string, char: Model, root: BasePart, hum: Humanoid?, joints: Rig.Joints, rest: { [string]: Vector3 },
	phase: number, speed: number, dir: Vector3, air: number, block: number, stun: number,
	time: number, action: Poses.Action?, freeze: number, trails: { Trail }, owed: number,
}
local Animator = {}
local anims: { [Model]: Anim } = {} -- kunci: karakter

local function setTrails(a: Anim, on: boolean)
	for _, t in a.trails do
		t.Enabled = on
	end
end

local function add(body: Instance)
	local char = body.Parent
	if not body:IsA("Model") or not char or not char:IsA("Model") then
		return
	end
	local id = body:GetAttribute("Jenis")
	local root = char:WaitForChild("HumanoidRootPart", 5)
	if type(id) ~= "string" or not Poses.Stance[id] or not root then
		return
	end
	local joints = Rig.joints(body)
	local trails: { Trail } = {}
	for _, d in body:GetDescendants() do
		if d:IsA("Trail") then
			table.insert(trails, d)
		end
	end
	anims[char] = {
		id = id, char = char, root = root :: BasePart, hum = char:FindFirstChildOfClass("Humanoid"),
		joints = joints, rest = Rig.rest(joints), phase = 0, speed = 0, dir = Vector3.new(0, 0, -1),
		air = 0, block = 0, stun = 0, time = math.random() * 10, action = nil, freeze = 0, trails = trails, owed = 0,
	}
end

function Animator.play(char: Model, clip: string, windup: number, dur: number)
	local a = anims[char]
	if a and Poses.Clips[clip] then
		a.action = { clip = clip, windup = windup, dur = dur, t = 0 }
		setTrails(a, clip ~= "Terpukul" and clip ~= "Raung" and clip ~= "Melesat")
	end
end

function Animator.playing(char: Model): string?
	local a = anims[char]
	return if a and a.action then a.action.clip else nil
end

-- Hit-stop: animasi membeku sekejap saat pukulan kena
function Animator.freeze(char: Model, dur: number)
	local a = anims[char]
	if a then
		a.freeze = math.max(a.freeze, dur)
	end
end

local function approach(v: number, to: number, dt: number, rate: number): number
	return v + (to - v) * (1 - math.exp(-rate * dt))
end

local function step(frame: number)
	local cam = workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else Vector3.zero
	for char, a in anims do
		if not char.Parent or not a.root.Parent or not char:FindFirstChild("TubuhMonster") then
			anims[char] = nil
			continue
		end
		-- yang jauh dianimasikan lebih jarang
		local dist = (a.root.Position - eye).Magnitude
		a.owed += frame
		if dist > 240 or (dist > 80 and a.owed < 1 / 24) then
			a.owed = math.min(a.owed, 0.1)
			continue
		end
		local dt = a.owed
		a.owed = 0
		local v = a.root.AssemblyLinearVelocity
		local flat = Vector3.new(v.X, 0, v.Z)
		local sp = flat.Magnitude
		a.speed = approach(a.speed, if sp < 0.6 then 0 else math.min(sp, 45), dt, 12)
		if sp > 1 then
			local l = a.root.CFrame:VectorToObjectSpace(flat.Unit)
			a.dir = a.dir:Lerp(Vector3.new(l.X, 0, l.Z), 1 - math.exp(-12 * dt))
		end
		local hum = a.hum
		local flying = hum ~= nil and hum.FloorMaterial == Enum.Material.Air and math.abs(v.Y) > 4
		a.air = approach(a.air, if flying then 1 else 0, dt, 14)
		a.block = approach(a.block, if char:GetAttribute("Tangkis") then 1 else 0, dt, 22)
		a.stun = approach(a.stun, if char:GetAttribute("Pingsan") and not a.action then 1 else 0, dt, 12)
		if a.freeze > 0 then
			a.freeze -= dt
			continue
		end
		a.time += dt
		local st = Poses.Stance[a.id]
		-- fase = jarak tempuh / panjang langkah, jadi telapak tidak meluncur
		a.phase = (a.phase + a.speed * dt / (st.stride * math.clamp(a.speed / st.run, 0.3, 1.1))) % 1
		local act = a.action
		if act then
			act.t += dt
			if act.t >= act.dur then
				a.action = nil
				setTrails(a, false)
			elseif act.t > act.windup + 0.16 and act.clip ~= "Pusaran" then
				setTrails(a, false)
			end
		end
		local pose = Poses.compute(a.id, a.rest, {
			time = a.time, phase = a.phase, speed = a.speed, dirX = a.dir.X, dirZ = a.dir.Z,
			air = a.air, block = a.block, stun = a.stun, action = a.action,
		})
		for name, cf in pose do
			local j = a.joints[name]
			if j then
				j.C0 = cf
			end
		end
	end
end

function Animator.start()
	for _, b in CollectionService:GetTagged("TubuhMonster") do
		task.spawn(add, b)
	end
	CollectionService:GetInstanceAddedSignal("TubuhMonster"):Connect(add)
	RunService.PreRender:Connect(step)
end

return Animator
