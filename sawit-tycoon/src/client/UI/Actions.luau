--!strict
-- Gugus tombol aksi di kanan bawah dan kartu informasi pohon di sampingnya.
-- Letaknya menghindari tombol lompat bawaan Roblox di layar sentuh.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Economy = require(Sawit.Config.Economy)
local Mutations = require(Sawit.Config.Mutations)
local Format = require(Sawit.Format)
local Formula = require(Sawit.Formula)

local Device = require(script.Parent.Parent.Modules.Device)
local Interact = require(script.Parent.Parent.Modules.Interact)
local Store = require(script.Parent.Parent.Modules.Store)
local Trees = require(script.Parent.Parent.Modules.Trees)
local Kit = require(script.Parent.Kit)
local Preview = require(script.Parent.Preview)
local Theme = require(script.Parent.Theme)

local make = Kit.make
local Actions = {}

local ACTION_STYLE: { [string]: { Key: string, Color: Color3 } } = {
	Harvest = { Key = "harvest", Color = Theme.Fruit },
	Plant = { Key = "plant", Color = Theme.LeafLight },
	Water = { Key = "water", Color = Theme.Water },
	Sell = { Key = "sell", Color = Theme.Gold },
	Shop = { Key = "openShop", Color = Theme.LeafLight },
}

function Actions.start(gui: ScreenGui)
	-- Tombol utama. Bisa ditahan untuk mengulang panen, tanam, dan siram.
	local primary = Kit.button({
		Size = UDim2.fromOffset(150, 70),
		Text = "",
		Font = Theme.Display,
		TextSize = 30,
		Color = Theme.Fruit,
		Order = 3,
	})
	primary.Label.Size = UDim2.new(1, -12, 0, 34)
	primary.Label.Position = UDim2.fromOffset(6, 5)
	local sub = Kit.text({
		Font = Theme.Bold,
		TextSize = 15,
		TextColor3 = Theme.White,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(6, 40),
		Size = UDim2.new(1, -12, 0, 19),
		Parent = primary.Face,
	})
	local subStroke = Kit.outline(Theme.Ink, 1.4)
	subStroke.Transparency = 0.35
	subStroke.Parent = sub
	primary.Root.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Interact.setHolding(true)
		end
	end)
	primary.Root.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Interact.setHolding(false)
		end
	end)

	-- Baris kecil di atasnya: pilihan bibit saat menanam, pupuk saat pohon tumbuh
	local chips = make("Frame", {
		Name = "Pilihan",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(230, 50),
		BackgroundTransparency = 1,
	}, { Kit.list(Enum.FillDirection.Horizontal, 6, { HorizontalAlignment = Enum.HorizontalAlignment.Right }) })
	local cluster = make("Frame", {
		Name = "Aksi",
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(230, 128),
		BackgroundTransparency = 1,
		Parent = gui,
	}, {
		Kit.list(Enum.FillDirection.Vertical, 6, {
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
		}),
		chips,
		primary.Root,
	})
	Kit.scaled(cluster)

	-- Kartu pohon
	local cardTitle = Kit.text({ Font = Theme.Display, TextSize = 18, TextColor3 = Theme.Paper, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -78, 0, 21) })
	local cardStatus = Kit.text({ Font = Theme.Bold, TextSize = 15, TextColor3 = Theme.Gold, Position = UDim2.fromOffset(12, 27), Size = UDim2.new(1, -78, 0, 18) })
	local growth = Kit.bar({ Position = UDim2.fromOffset(12, 49), Size = UDim2.new(1, -78, 0, 6) }, Theme.Gold, Theme.HudTrack)
	local healthBar = Kit.bar({ Position = UDim2.fromOffset(12, 59), Size = UDim2.new(1, -78, 0, 6) }, Theme.Water, Theme.HudTrack)
	local card = make("Frame", {
		Name = "KartuPohon",
		AnchorPoint = Vector2.new(1, 1),
		Size = UDim2.fromOffset(262, 72),
		BackgroundColor3 = Theme.Hud,
		Visible = false,
		Parent = gui,
	}, { Kit.corner(14), Kit.stroke(Theme.HudTrack, 2), Kit.shade(0.3), cardTitle, cardStatus, growth.Root, healthBar.Root })
	Kit.scaled(card)

	-- Tebang butuh dua ketukan supaya tidak terpencet
	local cutArmed = 0
	local cut: Kit.Button
	cut = Kit.button({
		Size = UDim2.fromOffset(56, 44),
		Position = UDim2.new(1, -8, 0.5, 0),
		Anchor = Vector2.new(1, 0.5),
		Text = "",
		TextSize = 14,
		Color = Theme.InkSoft,
		Parent = card,
		OnClick = function()
			local view = Interact.target.View
			if not view then
				return
			end
			if os.clock() < cutArmed then
				cutArmed = 0
				Store.send("Cut", view.Spot)
			else
				cutArmed = os.clock() + 3
				Store.emit("Notice", { Text = Store.text("cutConfirm"), Color = Theme.Fruit })
			end
		end,
	})

	Kit.onResize(function(viewport, scale)
		-- Ukuran tombol lompat Roblox: 70 px di layar kecil, 120 px di layar besar
		local small = math.min(viewport.X, viewport.Y) <= 500
		local right, bottom = 14, 12
		if Device.isTouch() then
			right = if small then 108 else 186
			bottom = if small then 14 else 40
		end
		cluster.Position = UDim2.new(1, -right, 1, -bottom)
		card.Position = UDim2.new(1, -right - 160 * scale, 1, -bottom)
	end)

	local chipKey = ""
	local function setChips(target: Interact.Target)
		local state = Store.state
		if not state then
			return
		end
		local parts: { string } = {}
		if target.Action == "Plant" then
			table.insert(parts, "plant" .. tostring(Store.currentSeed()))
			for _, id in Formula.SeedOrder do
				table.insert(parts, id .. (state.Seeds[id] or 0))
			end
		elseif target.View then
			local info = Trees.read(target.View)
			if info and not info.Mutation then
				table.insert(parts, `fert{info.Boosted}{info.Luck > 0}{state.Fertilizers.Kompos or 0},{state.Fertilizers.Mutasi or 0}`)
			end
		end
		local key = table.concat(parts, ",")
		if key == chipKey then
			return
		end
		chipKey = key
		Kit.clear(chips)
		local function chip(order: number, icon: ViewportFrame, amount: number, color: Color3, click: () -> ())
			local button = Kit.button({
				Size = UDim2.fromOffset(72, 50),
				Order = order,
				Text = tostring(amount),
				TextSize = 18,
				TextColor = Theme.Ink,
				Color = color,
				Parent = chips,
				OnClick = click,
			})
			button.Label.Position = UDim2.fromOffset(38, 4)
			button.Label.Size = UDim2.new(1, -42, 1, -8)
			icon.Parent = button.Face
		end
		local iconProps = { Position = UDim2.fromOffset(2, 3), Size = UDim2.fromOffset(38, 40) }
		if target.Action == "Plant" then
			for order, id in Formula.SeedOrder do
				local amount = state.Seeds[id] or 0
				if amount > 0 then
					chip(order, Preview.tree({ Stage = "Bibit", Seed = id }, iconProps), amount, if id == Store.currentSeed() then Theme.Gold else Theme.Paper, function()
						Store.selectedSeed = id
						chipKey = ""
					end)
				end
			end
		elseif target.View then
			local info = Trees.read(target.View)
			if info and not info.Mutation then
				local kompos, mutasi = state.Fertilizers.Kompos or 0, state.Fertilizers.Mutasi or 0
				if kompos > 0 and not info.Boosted then
					chip(1, Preview.object("Kompos", iconProps), kompos, Theme.Paper, function()
						Interact.fertilize("Kompos")
					end)
				end
				if mutasi > 0 and info.Luck <= 0 then
					chip(2, Preview.object("Mutasi", iconProps), mutasi, Theme.Paper, function()
						Interact.fertilize("Mutasi")
					end)
				end
			end
		end
	end

	Interact.start(function(target)
		cluster.Visible = not Interact.modalOpen
		card.Visible = target.View ~= nil and not Interact.modalOpen
		local style = if target.Action then ACTION_STYLE[target.Action] else nil
		primary.Root.Visible = style ~= nil
		if style then
			primary.setColor(style.Color)
			primary.setText(Store.text(style.Key))
			local dark = target.Action == "Sell" and not target.Disabled
			primary.Label.TextColor3 = if dark then Theme.Ink else Theme.White
			sub.TextColor3 = primary.Label.TextColor3
			primary.setEnabled(target.Disabled == nil)
			local note = ""
			if target.Disabled == "err_BagFull" then
				note = Store.text("bagFull")
			elseif target.Disabled == "err_NoSeed" then
				note = Store.text("noSeed")
			elseif target.Disabled == "err_BagEmpty" then
				note = `{Store.bagCount()}/{Store.capacity()}`
			elseif target.Action == "Sell" and Store.state then
				local _, total = Formula.receipt(Store.state.Bag)
				note = Store.money(total)
			elseif target.Action == "Plant" then
				note = Store.text("seed_" .. (Store.currentSeed() or "Dura"))
			elseif not Device.isTouch() then
				note = "[E]"
			end
			sub.Text = note
			sub.Visible = note ~= ""
			primary.Label.Position = UDim2.fromOffset(6, if note ~= "" then 5 else 16)
		end
		setChips(target)

		local view = target.View
		if not view then
			return
		end
		local info = Trees.read(view)
		cut.Root.Visible = info ~= nil
		cut.setText(Store.text("cut"))
		cut.setColor(if os.clock() < cutArmed then Theme.Fruit else Theme.InkSoft)
		card.Size = UDim2.fromOffset(262, if info then 72 else 52)
		growth.Root.Visible = info ~= nil
		healthBar.Root.Visible = info ~= nil
		if not info then
			cardTitle.Text = Store.text("emptySpot")
			cardStatus.Text = `{Store.text("tabSeeds")}: {if Store.state then Formula.bagCount(Store.state.Seeds) else 0}`
			cardStatus.TextColor3 = Theme.Gold
			return
		end
		local stageName = Store.text("stage_" .. (if info.TreeLevel >= 5 and info.Stage == "Produktif" then "Unggul" else info.Stage))
		cardTitle.Text = `{info.Seed}  ·  {stageName}{if info.Stage == "Produktif" then "  Lv" .. info.TreeLevel else ""}`
		local seconds = Formula.stageSeconds(info.Seed, info.Stage)
		local progress = math.min(1, info.Progress + info.Rate * info.Elapsed / seconds)
		local luck = Formula.luckFor(info.Seed, info.TreeLevel, info.Health, info.Luck)
		if info.Mutation then
			progress = 1
			cardStatus.Text = `{Store.text("mutation_" .. info.Mutation)}  ·  {Store.text("fruitLeft", { amount = info.Yield })}`
			cardStatus.TextColor3 = if info.Mutation == "Normal" then Theme.Gold else Mutations[info.Mutation].RarityColor:Lerp(Theme.White, 0.35)
		else
			local left = (1 - progress) * seconds / math.max(0.01, info.Rate)
			local text = if info.Stage == "Produktif"
				then Store.text("readyIn", { time = Format.time(left) })
				else Store.text("growsIn", { stage = Store.text("stage_" .. Formula.NextStage[info.Stage]), time = Format.time(left) })
			if info.Health < Economy.HealthThirsty then
				text ..= "  ·  " .. Store.text("thirsty")
			elseif luck > 1 then
				text ..= "  ·  " .. Store.text("luck", { value = Format.multiplier(luck, Store.language) })
			end
			cardStatus.Text = text
			cardStatus.TextColor3 = Theme.Gold
		end
		growth.set(progress)
		healthBar.set(info.Health / 100, if info.Health < Economy.HealthThirsty then Theme.Fruit else Theme.Water)
	end)
end

return Actions
