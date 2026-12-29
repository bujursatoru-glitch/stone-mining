--!strict
-- Gerak halus dunia: buih ombak, awan, pulau langit, dan perahu.
-- Hanya di client dan hanya 15 kali per detik, jadi tidak membebani server maupun jaringan.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Device = require(script.Parent.Device)

local Ambience = {}
local STEP = 1 / 15

type Foam = { Part: BasePart, Size: Vector3, Phase: number }
type Drift = { Model: Model, Pivot: CFrame, Phase: number, Height: number }

local foams: { [Instance]: Foam } = {}
local clouds: { [Instance]: Drift } = {}
local floats: { [Instance]: Drift } = {}

local function watch(tag: string, add: (Instance) -> (), registry: { [Instance]: any })
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
		registry[instance] = nil
	end)
	for _, instance in CollectionService:GetTagged(tag) do
		add(instance)
	end
end

local function drift(registry: { [Instance]: Drift }): (Instance) -> ()
	return function(instance)
		if instance:IsA("Model") then
			local pivot = instance:GetPivot()
			registry[instance] = {
				Model = instance,
				Pivot = pivot,
				Phase = pivot.X * 0.013 + pivot.Z * 0.007,
				Height = tonumber(instance:GetAttribute("Tinggi")) or 0,
			}
		end
	end
end

function Ambience.start()
	watch("SawitBuih", function(instance)
		if instance:IsA("BasePart") then
			foams[instance] = { Part = instance, Size = instance.Size, Phase = instance.Position.X * 0.01 }
		end
	end, foams)
	watch("SawitAwan", drift(clouds), clouds)
	watch("SawitApung", drift(floats), floats)

	local waited, turn = 0, 0
	RunService.Heartbeat:Connect(function(delta)
		waited += delta
		if waited < STEP or Device.quality() == "Rendah" or GuiService.ReducedMotionEnabled then
			return
		end
		waited = 0
		turn += 1
		local now = os.clock()
		for _, foam in foams do
			local swell = math.sin(now * 0.7 + foam.Phase) * 5
			foam.Part.Size = foam.Size + Vector3.new(0, swell, swell)
		end
		for _, item in floats do
			local height = math.sin(now * 0.55 + item.Phase) * item.Height
			item.Model:PivotTo(item.Pivot * CFrame.new(0, height, 0) * CFrame.Angles(math.sin(now * 0.4 + item.Phase) * 0.02, 0, 0))
		end
		-- Awan jauh dan lambat: cukup digeser sesekali
		if turn % 3 == 0 then
			for _, item in clouds do
				item.Model:PivotTo(CFrame.Angles(0, now * 0.0035, 0) * item.Pivot)
			end
		end
	end)
end

return Ambience
