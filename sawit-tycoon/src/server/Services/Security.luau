--!strict
-- Pemeriksaan bersama: batas frekuensi, tipe argumen, dan jarak pemain.

local Economy = require(game:GetService("ReplicatedStorage"):WaitForChild("Sawit").Config.Economy)

type Bucket = { Tokens: number, At: number }

local Security = {}
local buckets: { [Player]: { [string]: Bucket } } = {}

-- Token bucket per pemain per remote.
function Security.allow(player: Player, name: string, rate: number, burst: number): boolean
	local mine = buckets[player]
	if not mine then
		mine = {}
		buckets[player] = mine
	end
	local now = os.clock()
	local bucket = mine[name]
	if not bucket then
		bucket = { Tokens = burst, At = now }
		mine[name] = bucket
	end
	bucket.Tokens = math.min(burst, bucket.Tokens + (now - bucket.At) * rate)
	bucket.At = now
	if bucket.Tokens < 1 then
		return false
	end
	bucket.Tokens -= 1
	return true
end

function Security.forget(player: Player)
	buckets[player] = nil
end

function Security.isIndex(value: any, high: number): boolean
	return type(value) == "number" and value % 1 == 0 and value >= 1 and value <= high
end

function Security.isId(value: any, known: { [string]: any }): boolean
	return type(value) == "string" and #value <= 32 and known[value] ~= nil
end

function Security.position(player: Player): Vector3?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
		return nil
	end
	return root.Position
end

-- Jarak mendatar dari posisi menurut server, dengan kelonggaran latensi.
function Security.near(player: Player, target: Vector3, range: number): boolean
	local position = Security.position(player)
	if not position then
		return false
	end
	local offset = Vector3.new(position.X - target.X, 0, position.Z - target.Z)
	return offset.Magnitude <= range + Economy.ReachTolerance and math.abs(position.Y - target.Y) < 40
end

return Security
