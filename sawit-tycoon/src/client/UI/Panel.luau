--!strict
-- Jendela modal: satu terbuka dalam satu waktu, menyesuaikan tinggi layar ponsel.

local Interact = require(script.Parent.Parent.Modules.Interact)
local Sound = require(script.Parent.Parent.Modules.Sound)
local Store = require(script.Parent.Parent.Modules.Store)
local Kit = require(script.Parent.Kit)
local Theme = require(script.Parent.Theme)

local make = Kit.make

export type Panel = {
	Name: string,
	TitleKey: string,
	Header: Frame,
	Body: ScrollingFrame,
	render: () -> (),
	isOpen: () -> boolean,
}

local Panel = {}
local overlay: TextButton
local panels: { [string]: { Panel: Panel, Frame: Frame, Title: TextLabel } } = {}
local current: string? = nil

function Panel.mount(gui: ScreenGui)
	overlay = make("TextButton", {
		Name = "Latar",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.HudTrack,
		BackgroundTransparency = 0.4,
		AutoButtonColor = false,
		Text = "",
		Visible = false,
		ZIndex = 20,
		Parent = gui,
	})
	overlay.Activated:Connect(Panel.close)
end

function Panel.create(name: string, titleKey: string, width: number, headerSpace: number, render: () -> ()): Panel
	local title = Kit.text({
		Name = "Judul",
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(0, headerSpace, 0, 32),
		Font = Theme.Display,
		TextSize = 27,
		TextColor3 = Theme.Gold,
	})
	Kit.outline(Theme.HudTrack, 2).Parent = title
	local header = make("Frame", {
		Name = "Kepala",
		Size = UDim2.new(1, 0, 0, 50),
		BackgroundColor3 = Theme.Leaf,
	}, {
		Kit.corner(14),
		make("Frame", { Name = "Sudut", Position = UDim2.new(0, 0, 1, -14), Size = UDim2.new(1, 0, 0, 14), BackgroundColor3 = Theme.Leaf }),
		make("Frame", { Name = "Lis", Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Theme.Gold }),
		title,
	})
	Kit.button({
		Size = UDim2.fromOffset(46, 42),
		Position = UDim2.new(1, -5, 0, 5),
		Anchor = Vector2.new(1, 0),
		Text = "X",
		TextSize = 22,
		Font = Theme.Display,
		Color = Theme.Fruit,
		Parent = header,
		OnClick = Panel.close,
	})
	local body = make("ScrollingFrame", {
		Name = "Isi",
		Position = UDim2.fromOffset(0, 55),
		Size = UDim2.new(1, 0, 1, -59),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = Theme.InkSoft,
	}, {
		Kit.padding(12, 8),
		Kit.list(Enum.FillDirection.Vertical, 8),
	})
	local frame = make("TextButton", { -- TextButton supaya ketukan di panel tidak menutupnya
		Name = name,
		AutoButtonColor = false,
		Text = "",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		BackgroundColor3 = Theme.Paper,
		Visible = false,
		ZIndex = 21,
		Parent = overlay,
	}, { Kit.corner(14), Kit.stroke(Theme.Ink, 4), header, body })
	Kit.scaled(frame)
	Kit.onResize(function(viewport, scale)
		frame.Size = UDim2.fromOffset(math.min(width, viewport.X / scale - 20), math.min(430, viewport.Y / scale - 12))
	end)
	local panel: Panel = {
		Name = name,
		TitleKey = titleKey,
		Header = header,
		Body = body,
		render = render,
		isOpen = function()
			return current == name
		end,
	}
	panels[name] = { Panel = panel, Frame = frame, Title = title }
	return panel
end

function Panel.open(name: string)
	if current == name then
		Panel.close()
		return
	end
	if current then
		panels[current].Frame.Visible = false
	end
	current = name
	Interact.modalOpen = true
	Interact.setHolding(false)
	local entry = panels[name]
	entry.Title.Text = Store.text(entry.Panel.TitleKey)
	entry.Panel.render()
	entry.Panel.Body.CanvasPosition = Vector2.zero
	entry.Frame.Visible = true
	overlay.Visible = true
	entry.Frame.Position = UDim2.fromScale(0.5, 0.54)
	Kit.tween(entry.Frame, 0.18, { Position = UDim2.fromScale(0.5, 0.5) })
	Sound.play("Open")
end

function Panel.close()
	if current then
		panels[current].Frame.Visible = false
		current = nil
	end
	overlay.Visible = false
	Interact.modalOpen = false
end

function Panel.refresh()
	if current then
		local entry = panels[current]
		entry.Title.Text = Store.text(entry.Panel.TitleKey)
		entry.Panel.render()
	end
end

return Panel
