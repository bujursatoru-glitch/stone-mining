--!strict
-- HUD: nyawa, pertahanan, amarah, tombol jurus (sentuh & keyboard), pemilih mutasi, bar musuh.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Monsters = require(Shared:WaitForChild("Monsters"))
local Poses = require(Shared:WaitForChild("Poses"))
local Rig = require(Shared:WaitForChild("Rig"))

local Hud = {}
local me = Players.LocalPlayer
local rgb = Color3.fromRGB
local INK, PAPER, DIM, EMBER = rgb(16, 14, 16), rgb(236, 226, 208), rgb(158, 146, 134), rgb(255, 106, 36)

type Button = { frame: TextButton, name: TextLabel, cool: Frame, time: TextLabel, key: TextLabel, stroke: UIStroke, untilAt: number, dur: number }
local buttons: { [string]: Button } = {}
Hud.cooldown = {} :: { [string]: number }

local function make(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class) :: any
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function round(o: Instance, r: UDim)
	make("UICorner", { CornerRadius = r }, o)
end
local function label(parent: Instance, text: string, size: number, color: Color3, props: { [string]: any }?): TextLabel
	local l = make("TextLabel", { BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = color, Font = Enum.Font.GothamBold, TextWrapped = true }, parent)
	for k, v in props or {} do
		l[k] = v
	end
	return l
end

local gui: ScreenGui, panel: Frame, mutateBtn: TextButton
local bars: { [string]: Frame } = {}
local hpText: TextLabel, title: TextLabel, hint: TextLabel

local function bar(parent: Instance, y: number, h: number, color: Color3): Frame
	local back = make("Frame", { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = INK, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, parent)
	round(back, UDim.new(0, 3))
	local fill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0 }, back)
	round(fill, UDim.new(0, 3))
	return fill
end

local LAYOUT = { -- pusat tombol dari pojok kanan bawah, tidak menimpa tombol lompat
	Serang = { -176, -72, 88 }, Q = { -266, -50, 62 }, E = { -254, -122, 62 }, R = { -186, -166, 68 }, Dash = { -112, -160, 56 }, Tangkis = { -42, -152, 56 },
}
local KEYS = { Serang = "Klik", Q = "Q", E = "E", R = "R", Dash = "Shift", Tangkis = "F" }
local NAMES = { Serang = "SERANG", Dash = "HINDAR", Tangkis = "TANGKIS" }

function Hud.build(cb: { press: (string) -> (), release: (string) -> (), mutate: (string) -> (), revert: () -> () })
	gui = make("ScreenGui", { Name = "HudMonster", ResetOnSpawn = false, IgnoreGuiInset = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, me:WaitForChild("PlayerGui"))

	-- status di bawah tengah
	local st = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.42, 0, 1, -12), Size = UDim2.new(0.26, 40, 0, 50), BackgroundTransparency = 1 }, gui)
	title = label(st, "", 13, PAPER, { Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.6 })
	hpText = label(st, "", 12, PAPER, { Size = UDim2.new(1, 0, 0, 16), TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.6 })
	bars.hp = bar(st, 18, 14, rgb(196, 44, 40))
	bars.guard = bar(st, 35, 5, rgb(190, 184, 172))
	bars.rage = bar(st, 43, 7, EMBER)

	-- tombol jurus
	local pad = make("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(300, 210), BackgroundTransparency = 1 }, gui)
	local scale = make("UIScale", {}, pad)
	local function fit()
		local cam = workspace.CurrentCamera
		local s = if cam then math.min(cam.ViewportSize.X, cam.ViewportSize.Y) else 400
		scale.Scale = if s > 500 then 1.55 else 1
		if s > 500 and not UserInputService.TouchEnabled then
			scale.Scale = 1.2
		end
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	for slot, l in LAYOUT do
		local b = make("TextButton", {
			Name = slot, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, l[1], 1, l[2]), Size = UDim2.fromOffset(l[3], l[3]),
			BackgroundColor3 = INK, BackgroundTransparency = 0.3, Text = "", AutoButtonColor = false, ClipsDescendants = true, Visible = false,
		}, pad)
		round(b, UDim.new(0.5, 0))
		local stroke = make("UIStroke", { Color = DIM, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		local name = label(b, NAMES[slot] or slot, if slot == "Serang" then 14 else 10, PAPER, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.6) })
		local cool = make("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = INK, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 2 }, b)
		local time = label(b, "", 18, PAPER, { Size = UDim2.fromScale(1, 1), ZIndex = 3 })
		local key = label(b, KEYS[slot], 9, EMBER, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.new(1, 0, 0, 10), ZIndex = 3 })
		buttons[slot] = { frame = b, name = name, cool = cool, time = time, key = key, stroke = stroke, untilAt = 0, dur = 1 }
		b.InputBegan:Connect(function(i: InputObject)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				b.BackgroundColor3 = rgb(90, 40, 24)
				cb.press(slot)
			end
		end)
		b.InputEnded:Connect(function(i: InputObject)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				b.BackgroundColor3 = INK
				cb.release(slot)
			end
		end)
	end

	mutateBtn = make("TextButton", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.36, 0), Size = UDim2.fromOffset(112, 46), BackgroundColor3 = rgb(150, 44, 22),
		Text = "MUTASI", Font = Enum.Font.GothamBlack, TextSize = 17, TextColor3 = PAPER,
	}, gui)
	round(mutateBtn, UDim.new(0, 6))
	mutateBtn.Activated:Connect(function()
		if me.Character and me.Character:GetAttribute("Monster") then
			cb.revert()
		else
			Hud.toggle()
		end
	end)
	hint = label(gui, "", 14, PAPER, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.new(0.6, 0, 0, 36), TextStrokeTransparency = 0.4 })

	-- pemilih monster
	panel = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.86), BackgroundColor3 = INK, BackgroundTransparency = 0.06, Visible = false, ZIndex = 10 }, gui)
	make("UISizeConstraint", { MaxSize = Vector2.new(1080, 560) }, panel)
	round(panel, UDim.new(0, 8))
	label(panel, "PILIH WUJUDMU", 20, PAPER, { Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -80, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, ZIndex = 11 })
	local close = make("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(44, 34), BackgroundColor3 = rgb(52, 44, 44), Text = "X", Font = Enum.Font.GothamBlack, TextSize = 16, TextColor3 = PAPER, ZIndex = 11 }, panel)
	round(close, UDim.new(0, 6))
	close.Activated:Connect(Hud.toggle)
	for i, id in Monsters.Order do
		local def = Monsters.List[id]
		local card = make("TextButton", { Position = UDim2.new((i - 1) / 4, 6, 0, 46), Size = UDim2.new(0.25, -12, 1, -54), BackgroundColor3 = def.dark, Text = "", ZIndex = 11 }, panel)
		round(card, UDim.new(0, 6))
		make("Frame", { Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = def.accent, BorderSizePixel = 0, ZIndex = 13 }, card)
		local view = make("ViewportFrame", { Name = "Rupa", Size = UDim2.fromScale(1, 0.56), BackgroundTransparency = 1, Ambient = rgb(150, 140, 146), LightColor = rgb(255, 236, 214), LightDirection = Vector3.new(0.6, -1, 0.9), ZIndex = 12 }, card)
		view:SetAttribute("Jenis", id)
		local txt = make("Frame", { Position = UDim2.fromScale(0.05, 0.57), Size = UDim2.fromScale(0.9, 0.42), BackgroundTransparency = 1, ZIndex = 12 }, card)
		label(txt, def.name, 17, PAPER, { Size = UDim2.new(1, 0, 0, 18), Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 })
		label(txt, def.title .. " · " .. def.role, 11, def.accent, { Position = UDim2.fromOffset(0, 19), Size = UDim2.new(1, 0, 0, 13), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 12 })
		label(txt, def.desc, 11, rgb(206, 196, 184), { Position = UDim2.fromOffset(0, 35), Size = UDim2.new(1, 0, 1, -35), Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 12 })
		card.Activated:Connect(function()
			Hud.toggle()
			cb.mutate(id)
		end)
	end
end

-- model kartu dibuat saat pertama kali dibuka
function Hud.toggle()
	panel.Visible = not panel.Visible
	if not panel.Visible then
		return
	end
	local store = ReplicatedStorage:WaitForChild("ModelMonster")
	for _, v in panel:GetDescendants() do
		if v:IsA("ViewportFrame") and not v:FindFirstChildOfClass("Model") then
			local id = v:GetAttribute("Jenis") :: string
			local m = store:WaitForChild(id):Clone() :: Model
			local rest = Rig.rest(Rig.joints(m))
			Rig.place(m, Poses.compute(id, rest, { time = 1, phase = 0, speed = 0, dirX = 0, dirZ = -1, air = 0, block = 0, stun = 0 }), CFrame.new())
			m.Parent = v
			local cam = Instance.new("Camera")
			cam.FieldOfView = 36
			local h = Monsters.List[id].height
			cam.CFrame = CFrame.lookAt(Vector3.new(-6, h * 0.8, -13.5) * (h / 8.2), Vector3.new(0, h * 0.54, 0))
			cam.Parent = v
			v.CurrentCamera = cam
		end
	end
end

function Hud.cool(slot: string, dur: number)
	Hud.cooldown[slot] = os.clock() + dur
	local b = buttons[slot]
	if b then
		b.untilAt, b.dur = os.clock() + dur, dur
	end
end

function Hud.deny(slot: string)
	local b = buttons[slot]
	if b then
		b.stroke.Color = rgb(255, 60, 50)
		TweenService:Create(b.stroke, TweenInfo.new(0.35), { Color = DIM }):Play()
	end
end

-- bar di atas musuh
local tags: { [Model]: { gui: BillboardGui, fill: Frame, name: TextLabel } } = {}
local function tagFor(m: Model, root: BasePart)
	local g = make("BillboardGui", { Name = "Bar", Size = UDim2.fromOffset(110, 26), StudsOffset = Vector3.new(0, 7.4, 0), MaxDistance = 130, Adornee = root, AlwaysOnTop = false }, gui)
	local name = label(g, "", 12, PAPER, { Size = UDim2.new(1, 0, 0, 15), TextStrokeTransparency = 0.4 })
	local fill = bar(g, 17, 7, rgb(210, 50, 44))
	tags[m] = { gui = g, fill = fill, name = name }
end

local function eachFoe(fn: (Model, string) -> ())
	local wild = workspace:FindFirstChild("MonsterLiar")
	for _, m in if wild then wild:GetChildren() else {} do
		fn(m :: Model, m.Name)
	end
	for _, p in Players:GetPlayers() do
		local c = p.Character
		if p ~= me and c and c:GetAttribute("Monster") then
			fn(c, p.DisplayName)
		end
	end
	local arena = workspace:FindFirstChild("Arena")
	local dolls = arena and arena:FindFirstChild("Boneka")
	for _, m in if dolls then dolls:GetChildren() else {} do
		fn(m :: Model, "Boneka Latihan")
	end
end
Hud.eachFoe = eachFoe

function Hud.start()
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		for _, b in buttons do
			local left = b.untilAt - now
			b.cool.Size = UDim2.fromScale(1, math.clamp(left / b.dur, 0, 1))
			b.time.Text = if left > 0.05 and b.dur > 2 then string.format("%.0f", math.ceil(left)) else ""
		end
		acc += dt
		if acc < 0.08 then
			return
		end
		acc = 0
		local char = me.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum then
			return
		end
		local id = char:GetAttribute("Monster")
		local def = if type(id) == "string" then Monsters.List[id] else nil
		bars.hp.Size = UDim2.fromScale(math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1), 1)
		hpText.Text = string.format("%d / %d", math.ceil(hum.Health), hum.MaxHealth)
		title.Text = if def then def.name else "MANUSIA"
		local rage = (char:GetAttribute("Amarah") or 0) :: number
		bars.guard.Size = UDim2.fromScale(math.clamp(((char:GetAttribute("Guard") or 100) :: number) / Config.GuardMax, 0, 1), 1);
		(bars.guard.Parent :: Frame).Visible = def ~= nil;
		(bars.rage.Parent :: Frame).Visible = def ~= nil
		bars.rage.Size = UDim2.fromScale(math.clamp(rage / Config.RageMax, 0, 1), 1)
		local keyboard = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
		for slot, b in buttons do
			b.frame.Visible = def ~= nil
			b.key.Visible = keyboard
			if def and def.skills[slot] then
				b.name.Text = def.skills[slot].name
			end
		end
		local full = rage >= Config.RageMax
		buttons.R.frame.BackgroundTransparency = if full then 0.05 else 0.5
		buttons.R.stroke.Color = if full then EMBER else rgb(80, 72, 70)
		buttons.R.name.TextTransparency = if full then 0 else 0.5
		local wait = (Hud.cooldown.Mutasi or 0) - now
		mutateBtn.Text = if def then "KEMBALI" elseif wait > 0 then string.format("%.0f", math.ceil(wait)) else "MUTASI"
		mutateBtn.BackgroundColor3 = if def then rgb(52, 46, 48) else rgb(150, 44, 22)
		hint.Text = if def then (if full then "Amarah penuh! Lepaskan jurus R" else "") elseif panel.Visible or char:GetAttribute("Bermutasi") then "" else "Tekan MUTASI atau datangi altar untuk berubah jadi monster"

		local seen: { [Model]: boolean } = {}
		eachFoe(function(m, name)
			local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			local h = m:FindFirstChildOfClass("Humanoid")
			if root and h then
				seen[m] = true
				if not tags[m] then
					tagFor(m, root)
				end
				local t = tags[m]
				t.name.Text = name
				t.fill.Size = UDim2.fromScale(math.clamp(h.Health / math.max(h.MaxHealth, 1), 0, 1), 1)
				t.gui.Enabled = h.Health > 0
			end
		end)
		for m, t in tags do
			if not seen[m] then
				t.gui:Destroy()
				tags[m] = nil
			end
		end
	end)
end

return Hud
