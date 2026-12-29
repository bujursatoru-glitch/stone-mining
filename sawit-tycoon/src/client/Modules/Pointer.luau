--!strict
-- Panah pemandu tutorial: garis dari pemain ke sasaran dan panah yang mengambang di atasnya.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Tutorial = require(Sawit.Config.Tutorial)
local World = require(Sawit.Config.World)

local Store = require(script.Parent.Store)
local Trees = require(script.Parent.Trees)

local Pointer = {}
local GOLD = Color3.fromRGB(255, 208, 72)

local arrow = Instance.new("Model")
arrow.Name = "PanahPemandu"
for index, size in { Vector3.new(0.9, 2.2, 0.9), Vector3.new(2.6, 0.9, 1), Vector3.new(1.7, 0.8, 1), Vector3.new(0.8, 0.7, 1) } do
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = GOLD
	part.Size = size
	part.CFrame = CFrame.new(0, ({ 2.9, 1.4, 0.7, 0.1 })[index], 0)
	part.Parent = arrow
end

local goalPart = Instance.new("Part")
goalPart.Name = "TujuanPemandu"
goalPart.Anchored = true
goalPart.CanCollide = false
goalPart.CanQuery = false
goalPart.CanTouch = false
goalPart.Transparency = 1
goalPart.Size = Vector3.one * 0.2
local goalAttachment = Instance.new("Attachment")
goalAttachment.Parent = goalPart
local playerAttachment = Instance.new("Attachment")
playerAttachment.Name = "PemanduAsal"
playerAttachment.Position = Vector3.new(0, -2.4, 0)

local beam = Instance.new("Beam")
beam.Color = ColorSequence.new(GOLD)
beam.Width0 = 0.7
beam.Width1 = 0.7
beam.FaceCamera = true
beam.LightInfluence = 0
beam.Segments = 1
beam.Transparency = NumberSequence.new(0.25)
beam.Attachment0 = playerAttachment
beam.Attachment1 = goalAttachment
beam.Parent = goalPart

local function nearest(position: Vector3, accept: (Trees.View) -> boolean): Vector3?
	local best: Vector3?, bestDistance = nil, math.huge
	for _, view in Trees.mine() do
		if accept(view) then
			local distance = (view.Part.Position - position).Magnitude
			if distance < bestDistance then
				best, bestDistance = view.Part.Position, distance
			end
		end
	end
	return best
end

local function goalFor(target: string?, position: Vector3): (Vector3?, number)
	if target == "Spot" then
		return nearest(position, function(view)
			return Trees.read(view) == nil
		end), 4
	elseif target == "Tree" then
		return nearest(position, function(view)
			local info = Trees.read(view)
			return info ~= nil and info.Mutation ~= nil
		end) or nearest(position, function(view)
			return Trees.read(view) ~= nil
		end), 13
	elseif target == "Sell" then
		return World.SellPosition, 6
	elseif target == "Shop" then
		return World.ShopPosition, 6
	end
	return nil, 0
end

function Pointer.start()
	local goal: Vector3?, height = nil, 0
	local elapsed = 1
	RunService.RenderStepped:Connect(function(delta)
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		elapsed += delta
		if elapsed > 0.25 then
			elapsed = 0
			local state = Store.state
			local step = if state then Tutorial[state.TutorialStep] else nil
			goal, height = nil, 0
			if step and root then
				goal, height = goalFor(step.Target, root.Position)
			end
			playerAttachment.Parent = root
			arrow.Parent = if goal then workspace else nil
			goalPart.Parent = if goal then workspace else nil
			if goal then
				goalPart.Position = goal + Vector3.new(0, 0.6, 0)
			end
		end
		if goal then
			local t = os.clock()
			arrow:PivotTo(CFrame.new(goal + Vector3.new(0, height + math.sin(t * 4) * 0.6, 0)) * CFrame.Angles(0, t * 1.5, 0))
		end
	end)
end

return Pointer
