--!strict
-- Toko: bibit, pupuk, dan upgrade. Baris dibuat sekali, lalu hanya angkanya yang diperbarui.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Fertilizers = require(Sawit.Config.Fertilizers)
local Seeds = require(Sawit.Config.Seeds)
local Upgrades = require(Sawit.Config.Upgrades)
local Format = require(Sawit.Format)
local Formula = require(Sawit.Formula)

local Store = require(script.Parent.Parent.Modules.Store)
local Kit = require(script.Parent.Kit)
local Panel = require(script.Parent.Panel)
local Preview = require(script.Parent.Preview)
local Theme = require(script.Parent.Theme)

local make = Kit.make
local ShopPanel = {}

local TABS = { "Seeds", "Fertilizers", "Upgrades" }
local panel: Panel.Panel
local tab = "Seeds"
local builtFor = ""
local tabButtons: { [string]: Kit.Button } = {}
local money: TextLabel
local updaters: { (Store.State) -> () } = {}

local function sorted(source: { [string]: any }): { any }
	local list = {}
	for _, entry in source do
		table.insert(list, entry)
	end
	table.sort(list, function(a: any, b: any): boolean
		return a.Order < b.Order
	end)
	return list
end

local function row(order: number, icon: ViewportFrame): (Frame, Frame)
	local texts = make("Frame", {
		Name = "Teks",
		Position = UDim2.fromOffset(86, 8),
		Size = UDim2.new(1, -86 - 200, 1, -16),
		BackgroundTransparency = 1,
	}, { Kit.list(Enum.FillDirection.Vertical, 1, { VerticalAlignment = Enum.VerticalAlignment.Center }) })
	local frame = make("Frame", {
		Name = "Baris",
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 84),
		BackgroundColor3 = Theme.PaperDim,
		Parent = panel.Body,
	}, {
		Kit.corner(10),
		make("Frame", {
			Name = "Bingkai",
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.fromOffset(68, 68),
			BackgroundColor3 = Theme.Paper,
		}, { Kit.corner(8), icon }),
		texts,
	})
	return frame, texts
end

local function line(parent: Instance, order: number, props: { [string]: any }): TextLabel
	props.LayoutOrder = order
	props.Parent = parent
	props.Size = props.Size or UDim2.new(1, 0, 0, 18)
	return Kit.text(props)
end

local function stockRow(order: number, kind: string, id: string, price: number, unlockLevel: number, icon: ViewportFrame, name: string, info: string, detail: string)
	local frame, texts = row(order, icon)
	line(texts, 1, { Text = name, Font = Theme.Display, TextSize = 20, Size = UDim2.new(1, 0, 0, 22) })
	line(texts, 2, { Text = info, TextSize = 14, TextColor3 = Theme.InkSoft, Size = UDim2.new(1, 0, 0, 17) })
	local detailLine = line(texts, 3, { Text = detail, TextSize = 14, TextColor3 = Theme.Leaf, Font = Theme.Bold, Size = UDim2.new(1, 0, 0, 17) })
	local remote = if kind == "Seeds" then "BuySeed" else "BuyFertilizer"
	local one = Kit.button({
		Size = UDim2.fromOffset(110, 60),
		Position = UDim2.new(1, -84, 0.5, 0),
		Anchor = Vector2.new(1, 0.5),
		Text = "",
		TextSize = 17,
		Color = Theme.LeafLight,
		Parent = frame,
		OnClick = function()
			Store.send(remote, id, 1)
		end,
	})
	local five = Kit.button({
		Size = UDim2.fromOffset(68, 60),
		Position = UDim2.new(1, -8, 0.5, 0),
		Anchor = Vector2.new(1, 0.5),
		Text = "x5",
		TextSize = 20,
		Color = Theme.LeafLight,
		Parent = frame,
		OnClick = function()
			Store.send(remote, id, 5)
		end,
	})
	table.insert(updaters, function(state)
		local unlocked = state.Level >= unlockLevel
		one.setText(if unlocked then Store.money(price) else Store.text("needLevel", { level = unlockLevel }))
		one.setEnabled(unlocked and state.Money >= price)
		five.setEnabled(unlocked and state.Money >= price * 5)
		five.Root.Visible = unlocked
		one.Root.Position = UDim2.new(1, if unlocked then -84 else -8, 0.5, 0)
		one.Root.Size = UDim2.fromOffset(if unlocked then 110 else 186, 60)
		local owned = (state :: any)[kind][id] or 0
		detailLine.Text = detail .. (if owned > 0 then "  ·  " .. Store.text("owned", { amount = owned }) else "")
	end)
end

local function statText(id: string, level: any): string
	if id == "Alat" then
		return Store.text("statHarvest", {
			seconds = Format.decimal(level.HarvestSeconds, Store.language),
			trees = level.TreesPerSwing,
			range = level.Range,
		})
	elseif id == "Tas" then
		return Store.text("statCapacity", { amount = level.Capacity })
	end
	return Store.text("statSpots", { amount = level.Spots })
end

local function upgradeRow(order: number, id: string)
	local frame, texts = row(order, Preview.object(id, { Size = UDim2.fromScale(1, 1) }))
	local maxLevel = #Upgrades[id].Levels
	local nameLine = line(texts, 1, { Font = Theme.Display, TextSize = 20, Size = UDim2.new(1, 0, 0, 22) })
	local nowLine = line(texts, 2, { TextSize = 14, TextColor3 = Theme.InkSoft, Size = UDim2.new(1, 0, 0, 17) })
	local nextLine = line(texts, 3, { TextSize = 14, TextColor3 = Theme.Leaf, Font = Theme.Bold, Size = UDim2.new(1, 0, 0, 17) })
	local pips = make("Frame", {
		LayoutOrder = 4,
		Size = UDim2.new(1, 0, 0, 7),
		BackgroundTransparency = 1,
		Parent = texts,
	}, { Kit.list(Enum.FillDirection.Horizontal, 3, { VerticalAlignment = Enum.VerticalAlignment.Bottom }) })
	local dots: { Frame } = {}
	for index = 1, maxLevel do
		dots[index] = make("Frame", { LayoutOrder = index, Size = UDim2.fromOffset(16, 5), Parent = pips }, { Kit.corner(2) })
	end
	local buy = Kit.button({
		Size = UDim2.fromOffset(186, 60),
		Position = UDim2.new(1, -8, 0.5, 0),
		Anchor = Vector2.new(1, 0.5),
		Text = "",
		TextSize = 19,
		Color = Theme.Fruit,
		Parent = frame,
		OnClick = function()
			Store.send("BuyUpgrade", id)
		end,
	})
	table.insert(updaters, function(state)
		local level = state.Upgrades[id]
		local upcoming = Formula.nextUpgrade(id, level)
		nameLine.Text = Store.text(`level_{id}_{level}`)
		nowLine.Text = statText(id, Formula.upgradeLevel(id, level))
		for index, dot in dots do
			dot.BackgroundColor3 = if index <= level then Theme.Gold else Theme.Line
		end
		if not upcoming then
			nextLine.Text = Store.text("maxed")
			buy.setText(Store.text("maxed"))
			buy.setEnabled(false)
			return
		end
		nextLine.Text = "→ " .. statText(id, upcoming)
		if state.Level < upcoming.RequiredLevel then
			buy.setText(Store.text("needLevel", { level = upcoming.RequiredLevel }))
			buy.setEnabled(false)
		else
			buy.setText(Store.money(upcoming.Price))
			buy.setEnabled(state.Money >= upcoming.Price)
		end
	end)
end

local function build()
	Kit.clear(panel.Body)
	table.clear(updaters)
	if tab == "Seeds" then
		for order, seed in sorted(Seeds) do
			stockRow(
				order,
				"Seeds",
				seed.Id,
				seed.Price,
				seed.UnlockLevel,
				Preview.tree({ Stage = "Produktif", Seed = seed.Id, Ripe = true, Quality = "Sedang", Variation = order }, { Size = UDim2.fromScale(1, 1) }),
				Store.text("seed_" .. seed.Id),
				Store.text("seedInfo_" .. seed.Id),
				Store.text("perTbs", { price = Store.money(seed.ValuePerTbs) })
					.. "  ·  "
					.. Store.text("perHarvest", { amount = seed.BaseYield, time = Format.time(seed.FruitSeconds) })
			)
		end
	elseif tab == "Fertilizers" then
		for order, fertilizer in sorted(Fertilizers) do
			stockRow(
				order,
				"Fertilizers",
				fertilizer.Id,
				fertilizer.Price,
				fertilizer.UnlockLevel,
				Preview.object(fertilizer.Id, { Size = UDim2.fromScale(1, 1) }),
				Store.text("fert_" .. fertilizer.Id),
				Store.text("fertInfo_" .. fertilizer.Id),
				""
			)
		end
	else
		for order, upgrade in sorted(Upgrades) do
			upgradeRow(order, upgrade.Id)
		end
	end
	for name, button in tabButtons do
		button.setText(Store.text("tab" .. name))
		button.setColor(if name == tab then Theme.Gold else Theme.LeafLight)
		button.Label.TextColor3 = if name == tab then Theme.Ink else Theme.White
	end
end

local function render()
	local key = tab .. Store.language
	if key ~= builtFor then
		builtFor = key
		build()
	end
	local state = Store.state
	if state then
		money.Text = Store.money(state.Money)
		for _, update in updaters do
			update(state)
		end
	end
end

function ShopPanel.selectTab(name: string)
	tab = name
	render()
	panel.Body.CanvasPosition = Vector2.zero
end

function ShopPanel.start()
	panel = Panel.create("Shop", "shop", 640, 74, render)
	local tabs = make("Frame", {
		Name = "Tab",
		Position = UDim2.fromOffset(92, 5),
		Size = UDim2.new(0, 336, 0, 42),
		BackgroundTransparency = 1,
		Parent = panel.Header,
	}, { Kit.list(Enum.FillDirection.Horizontal, 6) })
	for index, name in TABS do
		tabButtons[name] = Kit.button({
			Size = UDim2.fromOffset(106, 42),
			Order = index,
			Text = "",
			TextSize = 18,
			Color = Theme.LeafLight,
			Parent = tabs,
			OnClick = function()
				ShopPanel.selectTab(name)
			end,
		})
	end
	money = Kit.text({
		Name = "Uang",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -60, 0, 11),
		Size = UDim2.new(1, -92 - 336 - 70, 0, 28),
		Font = Theme.Bold,
		TextSize = 19,
		TextColor3 = Theme.Gold,
		TextXAlignment = Enum.TextXAlignment.Right,
		Parent = panel.Header,
	})
end

return ShopPanel
