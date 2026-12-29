--!strict
-- Efek visual: aura mutasi, buah terbang saat panen, cipratan air, dan angka melayang.
-- Jumlah partikel mengikuti pilihan Grafis.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Mutations = require(Sawit.Config.Mutations)
local Seeds = require(Sawit.Config.Seeds)

local Device = require(script.Parent.Device)

local Effects = {}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

local folder = Instance.new("Folder")
folder.Name = "EfekLokal"
folder.Parent = workspace

local function fade(startAt: number, peak: number): NumberSequence
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, startAt),
		NumberSequenceKeypoint.new(0.25, peak),
		NumberSequenceKeypoint.new(1, 1),
	})
end

-- Resep partikel per nama aura di Config.Mutations.Look.Aura
local recipes: { [string]: (Color3, Color3) -> { ParticleEmitter } } = {
	Kilau = function(color, color2)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = SPARKLE
		emitter.Color = ColorSequence.new(color2, color)
		emitter.Size = NumberSequence.new(0.7, 0.1)
		emitter.Transparency = fade(0.4, 0)
		emitter.Lifetime = NumberRange.new(1, 1.8)
		emitter.Rate = 7
		emitter.Speed = NumberRange.new(0.6, 1.4)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.LightEmission = 0.8
		return { emitter }
	end,
	Kerlip = function(color, color2)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = SPARKLE
		emitter.Color = ColorSequence.new(color, color2)
		emitter.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 1),
			NumberSequenceKeypoint.new(1, 0),
		})
		emitter.Lifetime = NumberRange.new(0.6, 1.1)
		emitter.Rate = 9
		emitter.Speed = NumberRange.new(0.1, 0.4)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.LightEmission = 1
		return { emitter }
	end,
	Api = function(color, color2)
		local flame = Instance.new("ParticleEmitter")
		flame.Texture = FIRE
		flame.Color = ColorSequence.new(color2, color)
		flame.Size = NumberSequence.new(1.6, 0.2)
		flame.Transparency = fade(0.5, 0.25)
		flame.Lifetime = NumberRange.new(0.6, 1.1)
		flame.Rate = 14
		flame.Speed = NumberRange.new(2, 4)
		flame.SpreadAngle = Vector2.new(24, 24)
		flame.LightEmission = 0.9
		local ember = Instance.new("ParticleEmitter")
		ember.Texture = SPARKLE
		ember.Color = ColorSequence.new(color2, color)
		ember.Size = NumberSequence.new(0.35, 0)
		ember.Lifetime = NumberRange.new(1.4, 2.4)
		ember.Rate = 6
		ember.Speed = NumberRange.new(3, 5)
		ember.SpreadAngle = Vector2.new(35, 35)
		ember.LightEmission = 1
		return { flame, ember }
	end,
	Gelembung = function(color, color2)
		local bubble = Instance.new("ParticleEmitter")
		bubble.Texture = SMOKE
		bubble.Color = ColorSequence.new(color, color2)
		bubble.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.85, 0.9),
			NumberSequenceKeypoint.new(1, 1.3),
		})
		bubble.Transparency = fade(0.5, 0.2)
		bubble.Lifetime = NumberRange.new(1.4, 2.2)
		bubble.Rate = 9
		bubble.Speed = NumberRange.new(1.2, 2.4)
		bubble.SpreadAngle = Vector2.new(50, 50)
		bubble.LightEmission = 0.5
		return { bubble }
	end,
}

function Effects.aura(model: Model, mutationId: string, height: number)
	local look = Mutations[mutationId].Look
	local recipe = if look.Aura then recipes[look.Aura] else nil
	local root = model.PrimaryPart
	if not recipe or not root then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "Aura"
	attachment.Position = Vector3.new(0, height, 0)
	attachment.Parent = root
	local color = look.FruitColor or Color3.new(1, 1, 1)
	for _, emitter in recipe(color, look.FruitColor2 or color) do
		emitter.Rate *= Device.particleScale()
		emitter.Parent = attachment
	end
	if look.LightColor and Device.quality() == "Tinggi" then
		local light = Instance.new("PointLight")
		light.Color = look.LightColor
		light.Range = 14
		light.Brightness = 1.2
		light.Parent = attachment
	end
end

local function burst(position: Vector3, configure: (ParticleEmitter) -> (), count: number)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	part.Position = position
	part.Parent = folder
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	configure(emitter)
	emitter.Parent = part
	emitter:Emit(math.max(2, math.floor(count * Device.particleScale())))
	Debris:AddItem(part, 2.5)
end

function Effects.water(position: Vector3)
	burst(position + Vector3.new(0, 4, 0), function(emitter)
		emitter.Texture = SPARKLE
		emitter.Color = ColorSequence.new(Color3.fromRGB(130, 206, 255))
		emitter.Size = NumberSequence.new(0.6, 0.25)
		emitter.Transparency = NumberSequence.new(0.1, 0.8)
		emitter.Lifetime = NumberRange.new(0.5, 0.8)
		emitter.Speed = NumberRange.new(5, 9)
		emitter.Acceleration = Vector3.new(0, -34, 0)
		emitter.SpreadAngle = Vector2.new(70, 70)
	end, 22)
end

function Effects.dust(position: Vector3, color: Color3)
	burst(position + Vector3.new(0, 0.6, 0), function(emitter)
		emitter.Texture = SMOKE
		emitter.Color = ColorSequence.new(color)
		emitter.Size = NumberSequence.new(0.8, 2)
		emitter.Transparency = NumberSequence.new(0.35, 1)
		emitter.Lifetime = NumberRange.new(0.5, 0.9)
		emitter.Speed = NumberRange.new(3, 6)
		emitter.SpreadAngle = Vector2.new(80, 80)
	end, 12)
end

function Effects.celebrate(position: Vector3, color: Color3)
	burst(position, function(emitter)
		emitter.Texture = SPARKLE
		emitter.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
		emitter.Size = NumberSequence.new(1.2, 0)
		emitter.Lifetime = NumberRange.new(0.8, 1.5)
		emitter.Speed = NumberRange.new(9, 18)
		emitter.Drag = 3
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.LightEmission = 0.8
	end, 40)
end

-- Tulisan yang naik lalu hilang di atas pohon.
function Effects.floatText(position: Vector3, text: string, color: Color3)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	part.Position = position
	part.Parent = folder
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(180, 34)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Adornee = part
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.DenkOne
	label.TextSize = 24
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(33, 24, 20)
	stroke.Thickness = 2.5
	stroke.Parent = label
	TweenService:Create(part, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = position + Vector3.new(0, 4, 0),
	}):Play()
	local vanish = TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.7)
	TweenService:Create(label, vanish, { TextTransparency = 1 }):Play()
	TweenService:Create(stroke, vanish, { Transparency = 1 }):Play()
	Debris:AddItem(part, 1.3)
end

type Flight = { Part: BasePart, From: Vector3, Side: Vector3, At: number, Duration: number }
local flights: { Flight } = {}

-- Buah melompat dari tajuk ke keranjang pemain.
function Effects.harvest(position: Vector3, seedId: string, mutationId: string, amount: number)
	local look = Mutations[mutationId].Look
	local color = look.FruitColor or Seeds[seedId].FruitColor
	local count = math.clamp(amount, 1, if Device.quality() == "Rendah" then 2 else 5)
	for index = 1, count do
		local fruit = Instance.new("Part")
		fruit.Shape = Enum.PartType.Ball
		fruit.Size = Vector3.one * 1.3
		fruit.Color = color
		fruit.Material = look.FruitMaterial
		fruit.Anchored = true
		fruit.CanCollide = false
		fruit.CanQuery = false
		fruit.CanTouch = false
		fruit.CastShadow = false
		fruit.Position = position
		fruit.Parent = folder
		local angle = index / count * math.pi * 2
		table.insert(flights, {
			Part = fruit,
			From = position,
			Side = Vector3.new(math.cos(angle) * 4, 5, math.sin(angle) * 4),
			At = os.clock() + (index - 1) * 0.06,
			Duration = 0.55,
		})
	end
	if mutationId ~= "Normal" then
		Effects.celebrate(position, color)
	end
end

function Effects.start()
	RunService.RenderStepped:Connect(function()
		if #flights == 0 then
			return
		end
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local now = os.clock()
		for index = #flights, 1, -1 do
			local flight = flights[index]
			local t = math.clamp((now - flight.At) / flight.Duration, 0, 1)
			local goal = if root then root.Position + Vector3.new(0, 1, 0) else flight.From
			local middle = flight.From + flight.Side
			flight.Part.Position = flight.From:Lerp(middle, t):Lerp(middle:Lerp(goal, t), t)
			if t >= 1 then
				flight.Part:Destroy()
				table.remove(flights, index)
			end
		end
	end)
end

return Effects
