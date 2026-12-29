--!strict
-- Setelan: grafis, volume efek dan musik, bahasa. Panel developer hanya bila server mengizinkan.

local Store = require(script.Parent.Parent.Modules.Store)
local Device = require(script.Parent.Parent.Modules.Device)
local Sound = require(script.Parent.Parent.Modules.Sound)
local Kit = require(script.Parent.Kit)
local Panel = require(script.Parent.Panel)
local Theme = require(script.Parent.Theme)

local make = Kit.make
local SettingsPanel = {}
local panel: Panel.Panel
local builtFor = ""
local updaters: { () -> () } = {}

type Choice = { Label: string, Value: any }

local function change(key: string, value: any)
	local state = Store.state
	if not state then
		return
	end
	local settings = table.clone(state.Settings) :: any
	settings[key] = value
	state.Settings = settings
	Store.language = settings.Language
	Store.send("Settings", settings)
	Store.refresh()
	Panel.refresh()
end

local function row(order: number, name: string): Frame
	local holder = make("Frame", {
		Name = "Pilihan",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.new(0.68, 0, 0, 42),
		BackgroundTransparency = 1,
	}, { Kit.list(Enum.FillDirection.Horizontal, 6, { HorizontalAlignment = Enum.HorizontalAlignment.Right }) })
	make("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 54), BackgroundColor3 = Theme.PaperDim, Parent = panel.Body }, {
		Kit.corner(10),
		Kit.text({ Text = name, Font = Theme.Bold, TextSize = 18, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(0.32, -16, 1, 0) }),
		holder,
	})
	return holder
end

local function choices(order: number, name: string, key: string, list: { Choice }, currentValue: () -> any)
	local holder = row(order, name)
	for index, choice in list do
		local button = Kit.button({
			Size = UDim2.new(1 / #list, -6, 1, 0),
			Order = index,
			Text = choice.Label,
			TextSize = 16,
			Color = Theme.LeafLight,
			Parent = holder,
			OnClick = function()
				change(key, choice.Value)
			end,
		})
		table.insert(updaters, function()
			local selected = currentValue() == choice.Value
			button.setColor(if selected then Theme.Gold else Theme.Disabled)
			button.Label.TextColor3 = if selected then Theme.Ink else Theme.White
		end)
	end
end

local function build()
	Kit.clear(panel.Body)
	table.clear(updaters)
	local graphics: { Choice } = {}
	for _, quality in { "Rendah", "Sedang", "Tinggi" } do
		table.insert(graphics, { Label = Store.text("graphics_" .. quality), Value = quality })
	end
	choices(1, Store.text("graphics"), "Graphics", graphics, Device.quality)
	local volumes: { Choice } = {}
	for _, volume in { 0, 0.25, 0.5, 0.8, 1 } do
		table.insert(volumes, { Label = tostring(math.floor(volume * 100)), Value = volume })
	end
	choices(2, Store.text("sfxVolume"), "Sfx", volumes, function()
		return Store.state and Store.state.Settings.Sfx
	end)
	if Sound.HasMusic then
		choices(3, Store.text("musicVolume"), "Music", volumes, function()
			return Store.state and Store.state.Settings.Music
		end)
	end
	choices(4, Store.text("language"), "Language", { { Label = "Indonesia", Value = "id" }, { Label = "English", Value = "en" } }, function()
		return Store.language
	end)
	if Store.state and Store.state.Developer then
		local holder = row(10, Store.text("debugTitle"))
		local commands = { { "+5 jt", "Money" }, { "+5 Lv", "Level" }, { "15x", "Speed" }, { "Reset", "ResetData" } }
		for index, command in commands do
			Kit.button({
				Size = UDim2.new(1 / #commands, -6, 1, 0),
				Order = index,
				Text = command[1],
				TextSize = 16,
				Color = Theme.Purple,
				Parent = holder,
				OnClick = function()
					Store.send("Developer", command[2])
				end,
			})
		end
		local mutationHolder = row(11, "Mutasi")
		for index, id in { "Golden", "Crystal", "Flame", "Toxic" } do
			Kit.button({
				Size = UDim2.new(0.25, -6, 1, 0),
				Order = index,
				Text = id,
				TextSize = 16,
				Color = Theme.Purple,
				Parent = mutationHolder,
				OnClick = function()
					Store.send("Developer", "Mutation", id)
				end,
			})
		end
	end
end

local function render()
	local key = Store.language .. tostring(Store.state ~= nil and Store.state.Developer)
	if key ~= builtFor then
		builtFor = key
		build()
	end
	for _, update in updaters do
		update()
	end
end

function SettingsPanel.start()
	panel = Panel.create("Settings", "settingsTitle", 580, 300, render)
end

return SettingsPanel
