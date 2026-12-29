--!strict
-- Dorongan terkendali untuk badan yang dimiliki sisi ini (klien: karaktermu, server: monster liar).
local RunService = game:GetService("RunService")

local Motion = {}
local active: { [BasePart]: number } = {}
local serial = 0

local function run(root: BasePart, dur: number, step: (number) -> Vector3, done: (() -> ())?)
	serial += 1
	local mine = serial
	active[root] = mine
	local t = 0
	local conn: RBXScriptConnection
	conn = RunService.PreSimulation:Connect(function(dt)
		if active[root] ~= mine or not root.Parent then
			conn:Disconnect()
			if active[root] == mine then
				active[root] = nil
			end
			return
		end
		t += dt
		if t >= dur then
			conn:Disconnect()
			active[root] = nil
			if done then
				done()
			end
			return
		end
		root.AssemblyLinearVelocity = step(t)
	end)
end

-- Dorong mendatar yang melambat; sumbu Y mengikuti gravitasi setelah lontaran awal
function Motion.push(root: BasePart, velocity: Vector3, dur: number, keep: number?)
	local flat = Vector3.new(velocity.X, 0, velocity.Z)
	local k = keep or 0.25
	local first = velocity.Y ~= 0
	run(root, dur, function(t)
		local a = t / dur
		local y = root.AssemblyLinearVelocity.Y
		if first then
			y = velocity.Y
			first = false
		end
		local v = flat * (1 - (1 - k) * a)
		return Vector3.new(v.X, y, v.Z)
	end)
end

-- Lompatan melengkung yang selalu mendarat pada waktunya
function Motion.leap(root: BasePart, to: Vector3, dur: number, height: number)
	local from = root.Position
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z) / dur
	local rise = (to.Y - from.Y) / dur
	run(root, dur, function(t)
		local a = t / dur
		return Vector3.new(flat.X, rise + 4 * height * (1 - 2 * a) / dur, flat.Z)
	end, function()
		root.AssemblyLinearVelocity = Vector3.new(0, -30, 0)
	end)
end

function Motion.stop(root: BasePart)
	active[root] = nil
end

return Motion
