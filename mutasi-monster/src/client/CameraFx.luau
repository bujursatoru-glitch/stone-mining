--!strict
-- Guncangan kamera, hentakan FOV, dan kamera lebih tinggi untuk tubuh besar.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Monsters = require(Shared:WaitForChild("Monsters"))

local CameraFx = {}
local trauma, kick, zoom, lift = 0, 0, 0, 0

-- kekuatan 0..1; makin jauh makin lemah
function CameraFx.shake(power: number, at: Vector3?)
	local cam = workspace.CurrentCamera
	if at and cam then
		power *= math.clamp(1 - ((cam.CFrame.Position - at).Magnitude - 25) / 90, 0, 1)
	end
	trauma = math.min(math.max(trauma, power) + power * 0.2, 1)
end

function CameraFx.kick(deg: number)
	kick = deg
end

function CameraFx.zoom(deg: number)
	zoom = deg
end

function CameraFx.start()
	local player = Players.LocalPlayer
	RunService:BindToRenderStep("KameraMonster", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		trauma = math.max(trauma - dt * 1.7, 0)
		kick *= math.exp(-9 * dt)
		cam.FieldOfView += (70 + kick + zoom - cam.FieldOfView) * (1 - math.exp(-18 * dt))
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if char and hum then
			local id = char:GetAttribute("Monster")
			local want = if type(id) == "string" then Monsters.List[id].height * 0.28 else 0
			lift += (want - lift) * (1 - math.exp(-6 * dt))
			hum.CameraOffset = Vector3.new(0, lift, 0)
		end
		if trauma > 0.01 and not GuiService.ReducedMotionEnabled then
			local s, t = trauma * trauma, os.clock() * 22
			local function n(k: number): number
				return math.noise(k * 17.3, t) * 2 * s
			end
			cam.CFrame *= CFrame.new(n(1), n(2), 0) * CFrame.Angles(math.rad(n(3) * 2.4), math.rad(n(4) * 2.4), math.rad(n(5) * 3))
		end
	end)
end

return CameraFx
