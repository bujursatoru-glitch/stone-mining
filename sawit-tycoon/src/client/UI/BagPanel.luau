--!strict
-- Isi tas beserta nilai jualnya, lalu stok bibit dan pupuk.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Fertilizers = require(Sawit.Config.Fertilizers)
local Mutations = require(Sawit.Config.Mutations)
local Formula = require(Sawit.Formula)

local Store = require(script.Parent.Parent.Modules.Store)
local Kit = require(script.Parent.Kit)
local Panel = require(script.Parent.Panel)
local Preview = require(script.Parent.Preview)
local Theme = require(script.Parent.Theme)

local make = Kit.make
local BagPanel = {}
local panel: Panel.Panel
local shownKey = ""

local function heading(order: number, left: string, right: string?)
	make("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = panel.Body }, {
		Kit.text({ Text = left, Font = Theme.Display, TextSize = 19, Size = UDim2.new(0.5, 0, 1, 0) }),
		Kit.text({
			Text = right or "",
			Font = Theme.Display,
			TextSize = 19,
			TextColor3 = Theme.Fruit,
			TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.new(0.5, 0, 1, 0),
		}),
	})
end

local function item(order: number, icon: ViewportFrame, name: string, detail: string, right: string, color: Color3?)
	make("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 52), BackgroundColor3 = Theme.PaperDim, Parent = panel.Body }, {
		Kit.corner(9),
		icon,
		Kit.text({ Text = name, Font = Theme.Bold, TextSize = 17, TextColor3 = color or Theme.Ink, Position = UDim2.fromOffset(60, 6), Size = UDim2.new(0.6, -60, 0, 21) }),
		Kit.text({ Text = detail, TextSize = 14, TextColor3 = Theme.InkSoft, Position = UDim2.fromOffset(60, 27), Size = UDim2.new(0.6, -60, 0, 18) }),
		Kit.text({
			Text = right,
			Font = Theme.Bold,
			TextSize = 18,
			TextXAlignment = Enum.TextXAlignment.Right,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.new(0.4, -12, 0, 24),
		}),
	})
end

local function iconProps(): { [string]: any }
	return { Position = UDim2.fromOffset(6, 4), Size = UDim2.fromOffset(46, 44) }
end

local function render()
	local state = Store.state
	if not state then
		return
	end
	local parts = { Store.language, tostring(state.Upgrades.Tas) }
	for _, source in { state.Bag, state.Seeds, state.Fertilizers } do
		for id, amount in source do
			table.insert(parts, id .. amount)
		end
	end
	table.sort(parts)
	local key = table.concat(parts, ",")
	if key == shownKey then
		return
	end
	shownKey = key
	Kit.clear(panel.Body)
	local lines, total = Formula.receipt(state.Bag)
	heading(1, `{Store.text("bagTitle")}  {Store.bagCount()}/{Store.capacity()}`, Store.money(total))
	if #lines == 0 then
		Kit.text({
			LayoutOrder = 2,
			Text = Store.text("bagEmpty"),
			TextWrapped = true,
			TextSize = 16,
			TextColor3 = Theme.InkSoft,
			Size = UDim2.new(1, 0, 0, 44),
			Parent = panel.Body,
		})
	end
	for index, entry in lines do
		item(
			2 + index,
			Preview.fruit(entry.Seed, entry.Mutation, iconProps()),
			`{Store.text("mutation_" .. entry.Mutation)} x{entry.Amount}`,
			`{Store.text("seed_" .. entry.Seed)}  ·  {Store.text("perTbs", { price = Store.money(entry.Price) })}`,
			Store.money(entry.Subtotal),
			if entry.Mutation == "Normal" then nil else Mutations[entry.Mutation].RarityColor
		)
	end
	heading(100, Store.text("seedStock"))
	for index, id in Formula.SeedOrder do
		local amount = state.Seeds[id] or 0
		if amount > 0 or index == 1 then
			item(100 + index, Preview.tree({ Stage = "Bibit", Seed = id }, iconProps()), Store.text("seed_" .. id), Store.text("seedInfo_" .. id), "x" .. amount)
		end
	end
	heading(200, Store.text("fertStock"))
	for id, fertilizer in Fertilizers do
		item(200 + fertilizer.Order, Preview.object(id, iconProps()), Store.text("fert_" .. id), Store.text("fertInfo_" .. id), "x" .. (state.Fertilizers[id] or 0))
	end
end

function BagPanel.start()
	panel = Panel.create("Bag", "bag", 560, 300, render)
end

return BagPanel
