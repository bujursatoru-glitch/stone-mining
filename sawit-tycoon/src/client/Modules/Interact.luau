--!strict
-- Memilih sasaran terdekat dan menentukan satu aksi utama yang paling masuk akal.
-- Hasilnya dipakai tombol besar di layar, tombol E di PC, dan ketukan pada pohon.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Economy = require(Sawit.Config.Economy)
local World = require(Sawit.Config.World)

local Device = require(script.Parent.Device)
local Store = require(script.Parent.Store)
local Trees = require(script.Parent.Trees)

export type Target = {
	Action: string?, -- "Harvest" | "Plant" | "Water" | "Sell" | "Shop"
	View: Trees.View?,
	Disabled: string?, -- kunci teks alasan bila tombol tidak bisa dipakai
}

local Interact = {}
Interact.target = { Action = nil, View = nil, Disabled = nil } :: Target
Interact.modalOpen = false

local PRIORITY = { Harvest = 0, Water = 5, Plant = 7, None = 40 }
local player = Players.LocalPlayer
local pinned: Trees.View? = nil
local pinnedUntil = 0
local holding = false
local nextAttempt = 0
local openShop: () -> () = function() end

local marker = Instance.new("Part")
marker.Name = "PenandaPetak"
marker.Shape = Enum.PartType.Cylinder
marker.Size = Vector3.new(0.42, 7, 7)
marker.Color = Color3.fromRGB(255, 208, 72)
marker.Material = Enum.Material.SmoothPlastic
marker.Anchored = true
marker.CanCollide = false
marker.CanQuery = false
marker.CanTouch = false
marker.CastShadow = false

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function actionFor(view: Trees.View): string?
	local info = Trees.read(view)
	if not info then
		return "Plant"
	elseif info.Mutation then
		return "Harvest"
	elseif info.Health < Economy.HealthThirsty then
		return "Water"
	end
	return nil
end

local function resolve(): Target
	local position = rootPosition()
	if not position or not Store.state then
		return { Action = nil, View = nil, Disabled = nil }
	end
	if flatDistance(position, World.SellPosition) <= 15 then
		return { Action = "Sell", View = nil, Disabled = if Store.bagCount() == 0 then "err_BagEmpty" else nil }
	end
	if flatDistance(position, World.ShopPosition) <= 12 then
		return { Action = "Shop", View = nil, Disabled = nil }
	end
	local range = Store.tool().Range or 0
	local best: Trees.View?, bestScore = nil, math.huge
	for _, view in Trees.mine() do
		local distance = flatDistance(position, view.Part.Position)
		if distance <= range then
			local action = actionFor(view)
			local score = distance + (if action then (PRIORITY :: any)[action] else PRIORITY.None)
			if view == pinned and os.clock() < pinnedUntil then
				score = -1
			end
			if score < bestScore then
				best, bestScore = view, score
			end
		end
	end
	if not best then
		return { Action = nil, View = nil, Disabled = nil }
	end
	local action = actionFor(best)
	local disabled: string? = nil
	if action == "Harvest" and Store.bagCount() >= Store.capacity() then
		disabled = "err_BagFull"
	elseif action == "Plant" and not Store.currentSeed() then
		disabled = "err_NoSeed"
	end
	return { Action = action, View = best, Disabled = disabled }
end

-- Jalankan aksi utama. silent = percobaan berulang saat tombol ditahan.
function Interact.perform(silent: boolean?)
	local now = os.clock()
	if now < nextAttempt then
		return
	end
	local target = resolve()
	Interact.target = target
	if not target.Action then
		return
	end
	if target.Disabled then
		if not silent then
			Store.emit("Denied", { Reason = string.sub(target.Disabled, 5) })
		end
		nextAttempt = now + 0.4
		return
	end
	if target.Action == "Harvest" and target.View then
		nextAttempt = now + (Store.tool().HarvestSeconds or 1)
		Store.emit("Swing", nil)
		Store.send("Harvest", target.View.Spot)
	elseif target.Action == "Plant" and target.View then
		nextAttempt = now + 0.3
		Store.send("Plant", target.View.Spot, Store.currentSeed())
	elseif target.Action == "Water" then
		nextAttempt = now + Economy.WaterCooldown
		Store.send("Water")
	elseif target.Action == "Sell" and not silent then
		nextAttempt = now + 0.6
		Store.send("Sell")
	elseif target.Action == "Shop" and not silent then
		nextAttempt = now + 0.4
		openShop()
	end
end

function Interact.setHolding(value: boolean)
	if value and not holding then
		Interact.perform(false)
	end
	holding = value
end

function Interact.fertilize(id: string)
	local view = Interact.target.View
	if view then
		Store.send("Fertilize", view.Spot, id)
	end
end

function Interact.onOpenShop(callback: () -> ())
	openShop = callback
end

-- Ketuk pohon atau petak: pilih yang paling dekat dengan jari di layar.
local function tapWorld(screenPosition: Vector2)
	local camera = workspace.CurrentCamera
	local position = rootPosition()
	if not camera or not position or Interact.modalOpen then
		return
	end
	local range = Store.tool().Range or 0
	local best: Trees.View?, bestDistance = nil, 64
	for _, view in Trees.mine() do
		if flatDistance(position, view.Part.Position) <= range + 4 then
			for _, point in { view.Part.Position, Trees.crownPosition(view) } do
				local screen, visible = camera:WorldToViewportPoint(point)
				local distance = (Vector2.new(screen.X, screen.Y) - screenPosition).Magnitude
				if visible and distance < bestDistance then
					best, bestDistance = view, distance
				end
			end
		end
	end
	if best then
		pinned = best
		pinnedUntil = os.clock() + 4
		Interact.perform(false)
	end
end

function Interact.start(onChange: (Target) -> ())
	local elapsed = 0
	RunService.Heartbeat:Connect(function(delta)
		if holding and not Interact.modalOpen then
			Interact.perform(true)
		end
		elapsed += delta
		if elapsed < 0.1 then
			return
		end
		elapsed = 0
		local target = resolve()
		Interact.target = target
		if target.View then
			marker.CFrame = CFrame.new(target.View.Part.Position - Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
			marker.Parent = workspace
		else
			marker.Parent = nil
		end
		onChange(target)
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or Interact.modalOpen then
			return
		end
		if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
			Interact.setHolding(true)
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not Device.isTouch() then
			tapWorld(UserInputService:GetMouseLocation())
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
			Interact.setHolding(false)
		end
	end)
	UserInputService.TouchTapInWorld:Connect(function(position, processed)
		if not processed then
			-- Posisi sentuh tidak menghitung bilah atas, WorldToViewportPoint menghitungnya
			local inset = game:GetService("GuiService"):GetGuiInset()
			tapWorld(position + inset)
		end
	end)
end

return Interact
