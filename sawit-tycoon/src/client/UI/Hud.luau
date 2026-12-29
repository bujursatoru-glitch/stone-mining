--!strict
-- HUD tetap: uang, level, tas di kiri atas; menu di kanan atas; petunjuk di tengah atas.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Tutorial = require(Sawit.Config.Tutorial)
local Formula = require(Sawit.Formula)

local Store = require(script.Parent.Parent.Modules.Store)
local Kit = require(script.Parent.Kit)
local Panel = require(script.Parent.Panel)
local Preview = require(script.Parent.Preview)
local Theme = require(script.Parent.Theme)

local make = Kit.make
local Hud = {}

local function pill(order: number, width: number, children: { Instance }): Frame
	local list: { Instance } = { Kit.corner(9) }
	for _, child in children do
		table.insert(list, child)
	end
	return make("Frame", {
		LayoutOrder = order,
		Size = UDim2.fromOffset(width, 40),
		BackgroundColor3 = Theme.Ink,
	}, list)
end

local function pillText(text: string, position: UDim2, size: UDim2): TextLabel
	return Kit.text({ Text = text, Font = Theme.Bold, TextSize = 18, TextColor3 = Theme.Paper, Position = position, Size = size })
end

-- Upgrade termurah yang levelnya sudah terbuka = target berikutnya.
local function nextGoal(state: Store.State): string?
	local best: string?, bestPrice = nil, math.huge
	for _, id in { "Alat", "Tas", "Lahan" } do
		local upcoming = Formula.nextUpgrade(id, state.Upgrades[id])
		if upcoming and upcoming.RequiredLevel <= state.Level and upcoming.Price < bestPrice then
			best = Store.text("goalUpgrade", {
				name = Store.text(`level_{id}_{state.Upgrades[id] + 1}`),
				price = Store.money(upcoming.Price),
			})
			bestPrice = upcoming.Price
		end
	end
	return best
end

function Hud.start(gui: ScreenGui)
	-- Kiri atas
	local money = pillText("Rp 0", UDim2.fromOffset(40, 0), UDim2.new(1, -48, 1, 0))
	local coin = make("Frame", {
		Name = "Koin",
		Position = UDim2.fromOffset(7, 7),
		Size = UDim2.fromOffset(26, 26),
		BackgroundColor3 = Theme.Gold,
	}, {
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		Kit.stroke(Color3.fromRGB(196, 132, 16), 2),
		Kit.text({ Text = "Rp", Font = Theme.Bold, TextSize = 13, TextColor3 = Color3.fromRGB(110, 66, 6), TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1) }),
	})
	local moneyPill = pill(1, 138, { coin, money })
	local moneyScale = make("UIScale", { Parent = coin })

	local level = pillText("Lv 1", UDim2.fromOffset(10, 3), UDim2.new(1, -20, 0, 22))
	local xpBar = Kit.bar({ Position = UDim2.new(0, 10, 1, -13), Size = UDim2.new(1, -20, 0, 7) }, Theme.LeafLight, Color3.fromRGB(84, 66, 56))
	local levelPill = pill(2, 92, { level, xpBar.Root })

	local bag = pillText("0/12", UDim2.fromOffset(10, 3), UDim2.new(1, -20, 0, 22))
	local bagBar = Kit.bar({ Position = UDim2.new(0, 10, 1, -13), Size = UDim2.new(1, -20, 0, 7) }, Theme.Gold, Color3.fromRGB(84, 66, 56))
	local bagPill = pill(3, 104, { bag, bagBar.Root })

	Kit.scaled(make("Frame", {
		Name = "Status",
		Position = UDim2.fromOffset(8, 4),
		Size = UDim2.fromOffset(350, 40),
		BackgroundTransparency = 1,
		Parent = gui,
	}, { Kit.list(Enum.FillDirection.Horizontal, 6), moneyPill, levelPill, bagPill }))

	-- Kanan atas
	local menu = make("Frame", {
		Name = "Menu",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 4),
		Size = UDim2.fromOffset(306, 56),
		BackgroundTransparency = 1,
		Parent = gui,
	}, { Kit.list(Enum.FillDirection.Horizontal, 6, { HorizontalAlignment = Enum.HorizontalAlignment.Right }) })
	Kit.scaled(menu)
	local iconSize = { Position = UDim2.fromOffset(8, 1), Size = UDim2.new(1, -16, 1, -18) }
	local entries: { { Key: string, Icon: ViewportFrame, Click: () -> () } } = {
		{ Key = "home", Icon = Preview.tree({ Stage = "Produktif", Seed = "Dura", Quality = "Rendah", Ripe = true }, iconSize), Click = function()
			Store.send("GoHome")
		end },
		{ Key = "shop", Icon = Preview.tree({ Stage = "Bibit", Seed = "Dura" }, iconSize), Click = function()
			Panel.open("Shop")
		end },
		{ Key = "bag", Icon = Preview.object("Tas", iconSize), Click = function()
			Panel.open("Bag")
		end },
		{ Key = "codex", Icon = Preview.fruit("Dura", "Golden", iconSize), Click = function()
			Panel.open("Codex")
		end },
		{ Key = "settings", Icon = Preview.object("Setelan", iconSize), Click = function()
			Panel.open("Settings")
		end },
	}
	local menuLabels: { [string]: TextLabel } = {}
	for index, entry in entries do
		local button = Kit.button({
			Size = UDim2.fromOffset(56, 56),
			Order = index,
			Text = "",
			TextSize = 13,
			TextColor = Theme.Ink,
			Color = Theme.Paper,
			Parent = menu,
			OnClick = entry.Click,
		})
		button.Label.Position = UDim2.new(0, 2, 1, -18)
		button.Label.Size = UDim2.new(1, -4, 0, 16)
		entry.Icon.Parent = button.Face
		menuLabels[entry.Key] = button.Label
	end

	-- Petunjuk tengah atas
	local hintText = Kit.text({ Font = Theme.Bold, TextSize = 17, TextColor3 = Theme.Paper, Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -62, 1, 0) })
	local stepText = Kit.text({ Font = Theme.Display, TextSize = 17, TextColor3 = Theme.Ink, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1) })
	local stepBox = make("Frame", { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(38, 26), BackgroundColor3 = Theme.Gold }, { Kit.corner(7), stepText })
	local hint = make("Frame", {
		Name = "Petunjuk",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 66),
		Size = UDim2.fromOffset(430, 34),
		BackgroundColor3 = Theme.Leaf,
		Visible = false,
		Parent = gui,
	}, { Kit.corner(9), stepBox, hintText })
	Kit.scaled(hint)
	Kit.onResize(function(_, scale)
		hint.Position = UDim2.new(0.5, 0, 0, 66 * scale)
	end)

	local shownMoney = 0
	local moneyRun = 0
	Store.onState(function(state)
		-- Uang menghitung naik, bukan meloncat
		moneyRun += 1
		local run, from = moneyRun, shownMoney
		if state.Money > from and from > 0 then
			moneyScale.Scale = 1.25
			Kit.tween(moneyScale, 0.3, { Scale = 1 })
			task.spawn(function()
				for step = 1, 12 do
					if run ~= moneyRun then
						return
					end
					shownMoney = math.floor(from + (state.Money - from) * step / 12)
					money.Text = Store.money(shownMoney)
					task.wait(0.03)
				end
			end)
		else
			shownMoney = state.Money
			money.Text = Store.money(state.Money)
		end

		level.Text = Store.text("level", { level = state.Level })
		xpBar.set(state.XP / Formula.xpToNext(state.Level))
		local count, capacity = Store.bagCount(), Store.capacity()
		bag.Text = `{Store.text("bag")} {count}/{capacity}`
		bagBar.set(count / math.max(1, capacity), if count >= capacity then Theme.Fruit else Theme.Gold)
		for key, label in menuLabels do
			label.Text = Store.text(key)
		end

		local step = Tutorial[state.TutorialStep]
		if step then
			hint.Visible = true
			stepBox.Visible = true
			stepText.Text = `{state.TutorialStep}/{#Tutorial}`
			hintText.Text = Store.text("tut_" .. step.Id)
			hintText.Position = UDim2.fromOffset(50, 0)
			hintText.Size = UDim2.new(1, -62, 1, 0)
			hintText.TextXAlignment = Enum.TextXAlignment.Left
			hint.Size = UDim2.fromOffset(430, 34)
			hint.BackgroundColor3 = Theme.Leaf
		else
			local goal = nextGoal(state)
			hint.Visible = goal ~= nil
			stepBox.Visible = false
			hintText.Text = goal or ""
			hintText.Position = UDim2.fromOffset(12, 0)
			hintText.Size = UDim2.new(1, -24, 1, 0)
			hintText.TextXAlignment = Enum.TextXAlignment.Center
			hint.Size = UDim2.fromOffset(300, 28)
			hint.BackgroundColor3 = Theme.Ink
		end
	end)
end

return Hud
