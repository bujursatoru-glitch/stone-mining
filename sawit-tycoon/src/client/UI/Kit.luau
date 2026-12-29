--!strict
-- Bahan dasar UI: pembuat Instance, tombol, bilah progres, dan skala layar.

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent.Theme)
local Sound = require(script.Parent.Parent.Modules.Sound)

local Kit = {}

function Kit.make(className: string, props: { [string]: any }?, children: { Instance }?): any
	local instance = Instance.new(className :: any) :: any
	if instance:IsA("GuiObject") then
		instance.BorderSizePixel = 0
	end
	if props then
		for key, value in props do
			if key ~= "Parent" then
				instance[key] = value
			end
		end
	end
	for _, child in children or {} do
		child.Parent = instance
	end
	if props and props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

local make = Kit.make

function Kit.corner(radius: number): UICorner
	return make("UICorner", { CornerRadius = UDim.new(0, radius) })
end

function Kit.stroke(color: Color3, thickness: number): UIStroke
	return make("UIStroke", { Color = color, Thickness = thickness, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

-- Terang di atas, sedikit gelap di bawah: memberi volume pada bidang datar.
function Kit.shade(amount: number?): UIGradient
	local low = 1 - (amount or 0.18)
	return make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(low, low, low)),
	})
end

-- Garis tepi huruf supaya teks terang terbaca di atas warna apa pun.
function Kit.outline(color: Color3, thickness: number?): UIStroke
	return make("UIStroke", { Color = color, Thickness = thickness or 1.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual })
end

-- Kartu isi panel.
function Kit.card(props: { [string]: any }, children: { Instance }): Frame
	local defaults: { [string]: any } = { BackgroundColor3 = Theme.PaperDim }
	for key, value in props do
		defaults[key] = value
	end
	local list: { Instance } = { Kit.corner(12), Kit.stroke(Theme.Line, 2) }
	for _, child in children do
		table.insert(list, child)
	end
	return make("Frame", defaults, list)
end

function Kit.padding(x: number, y: number): UIPadding
	return make("UIPadding", {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y),
		PaddingBottom = UDim.new(0, y),
	})
end

function Kit.list(direction: Enum.FillDirection, gap: number, extra: { [string]: any }?): UIListLayout
	local props: { [string]: any } = {
		FillDirection = direction,
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}
	for key, value in extra or {} do
		props[key] = value
	end
	return make("UIListLayout", props)
end

-- Teks satu baris yang mengecil bila tidak muat, tidak pernah di bawah 11.
function Kit.text(props: { [string]: any }): TextLabel
	local size = props.TextSize or 16
	local defaults: { [string]: any } = {
		BackgroundTransparency = 1,
		Font = Theme.Body,
		TextColor3 = Theme.Ink,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextScaled = not props.TextWrapped,
		Text = "",
	}
	for key, value in props do
		defaults[key] = value
	end
	local children = {}
	if defaults.TextScaled then
		children = { make("UITextSizeConstraint", { MaxTextSize = size, MinTextSize = math.min(11, size) }) }
	end
	return make("TextLabel", defaults, children)
end

-- Skala layar -------------------------------------------------------------------
-- Rancangan dasar 800 x 330 (ponsel mendatar, di bawah bilah atas Roblox).

local scales: { UIScale } = {}
local resizeListeners: { (Vector2, number) -> () } = {}
Kit.scale = 1
Kit.viewport = Vector2.new(800, 330)

function Kit.scaled(root: GuiObject): GuiObject
	local scale = make("UIScale", { Scale = Kit.scale })
	scale.Parent = root
	table.insert(scales, scale)
	return root
end

function Kit.onResize(callback: (Vector2, number) -> ())
	table.insert(resizeListeners, callback)
	callback(Kit.viewport, Kit.scale)
end

local function resize(size: Vector2)
	if size.X < 50 or size.Y < 50 then
		return
	end
	Kit.viewport = size
	Kit.scale = math.clamp(math.min(size.X / 800, size.Y / 330), 0.72, 1.7)
	for _, scale in scales do
		scale.Scale = Kit.scale
	end
	for _, callback in resizeListeners do
		callback(size, Kit.scale)
	end
end

function Kit.watch(gui: ScreenGui)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		resize(gui.AbsoluteSize)
	end)
	resize(gui.AbsoluteSize)
end

function Kit.tween(instance: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?): Tween
	local duration = if GuiService.ReducedMotionEnabled then 0 else seconds
	local tween = TweenService:Create(instance, TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end

-- Tombol --------------------------------------------------------------------------

export type Button = {
	Root: TextButton,
	Face: Frame,
	Label: TextLabel,
	setColor: (Color3) -> (),
	setText: (string) -> (),
	setEnabled: (boolean) -> (),
}

type ButtonOptions = {
	Size: UDim2,
	Text: string,
	Color: Color3,
	TextColor: Color3?,
	TextSize: number?,
	Font: Enum.Font?,
	Order: number?,
	Position: UDim2?,
	Anchor: Vector2?,
	Parent: Instance?,
	Silent: boolean?,
	OnClick: (() -> ())?,
}

-- Tombol dengan tepi bawah gelap; mukanya turun saat ditekan.
function Kit.button(options: ButtonOptions): Button
	local depth = 4
	local color = options.Color
	local label = Kit.text({
		Name = "Label",
		Position = UDim2.fromOffset(6, 2),
		Size = UDim2.new(1, -12, 1, -4),
		Font = options.Font or Theme.Bold,
		TextSize = options.TextSize or 18,
		TextColor3 = options.TextColor or Theme.White,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = options.Text,
	})
	local textStroke = Kit.outline(color)
	textStroke.Parent = label
	local face = make("Frame", {
		Name = "Muka",
		Size = UDim2.new(1, 0, 1, -depth),
		BackgroundColor3 = color,
	}, {
		Kit.corner(12),
		Kit.shade(0.2),
		make("Frame", {
			Name = "Kilap",
			Position = UDim2.new(0, 5, 0, 3),
			Size = UDim2.new(1, -10, 0.36, 0),
			BackgroundColor3 = Theme.White,
			BackgroundTransparency = 0.8,
		}, { Kit.corner(9) }),
		label,
	})
	local root = make("TextButton", {
		Name = "Tombol",
		AutoButtonColor = false,
		Text = "",
		Size = options.Size,
		Position = options.Position or UDim2.new(),
		AnchorPoint = options.Anchor or Vector2.zero,
		LayoutOrder = options.Order or 0,
		BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.38),
	}, { Kit.corner(12), Kit.stroke(Theme.Ink, 2), face })
	-- Teks gelap tidak perlu garis tepi
	local function outline()
		local shown = face.BackgroundColor3 :: Color3
		textStroke.Color = shown:Lerp(Theme.Ink, 0.62)
		textStroke.Enabled = label.TextColor3 ~= Theme.Ink
	end
	label:GetPropertyChangedSignal("TextColor3"):Connect(outline)
	outline()
	local enabled = true
	local button: Button

	local function press(down: boolean)
		face.Position = UDim2.fromOffset(0, if down then depth - 1 else 0)
	end
	root.MouseButton1Down:Connect(function()
		press(true)
	end)
	root.MouseButton1Up:Connect(function()
		press(false)
	end)
	root.MouseLeave:Connect(function()
		press(false)
	end)
	root.Activated:Connect(function()
		press(false)
		if options.OnClick then
			if not options.Silent then
				Sound.play("Click")
			end
			options.OnClick()
		end
	end)

	button = {
		Root = root,
		Face = face,
		Label = label,
		setColor = function(value: Color3)
			color = value
			if enabled then
				face.BackgroundColor3 = value
				root.BackgroundColor3 = value:Lerp(Color3.new(0, 0, 0), 0.38)
				outline()
			end
		end,
		setText = function(value: string)
			label.Text = value
		end,
		-- Tombol nonaktif tetap bisa ditekan supaya pemain mendapat alasannya
		setEnabled = function(value: boolean)
			enabled = value
			local shown = if value then color else Theme.Disabled
			face.BackgroundColor3 = shown
			root.BackgroundColor3 = shown:Lerp(Color3.new(0, 0, 0), 0.38)
			outline()
		end,
	}
	if options.Parent then
		root.Parent = options.Parent
	end
	return button
end

export type Bar = { Root: Frame, set: (number, Color3?) -> () }

function Kit.bar(props: { [string]: any }, color: Color3, back: Color3?): Bar
	local fill = make("Frame", { Name = "Isi", Size = UDim2.fromScale(0, 1), BackgroundColor3 = color }, { Kit.corner(4), Kit.shade(0.22) })
	local defaults: { [string]: any } = {
		Name = "Bilah",
		BackgroundColor3 = back or Theme.Line,
		ClipsDescendants = true,
	}
	for key, value in props do
		defaults[key] = value
	end
	local root = make("Frame", defaults, { Kit.corner(4), fill })
	return {
		Root = root,
		set = function(fraction: number, newColor: Color3?)
			fill.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
			if newColor then
				fill.BackgroundColor3 = newColor
			end
		end,
	}
end

function Kit.clear(parent: Instance)
	for _, child in parent:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

return Kit
