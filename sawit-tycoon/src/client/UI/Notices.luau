--!strict
-- Pemberitahuan: pesan singkat, spanduk mutasi, dan nota timbang setelah menjual.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Mutations = require(Sawit.Config.Mutations)
local Format = require(Sawit.Format)

local Effects = require(script.Parent.Parent.Modules.Effects)
local Sound = require(script.Parent.Parent.Modules.Sound)
local Store = require(script.Parent.Parent.Modules.Store)
local Trees = require(script.Parent.Parent.Modules.Trees)
local Kit = require(script.Parent.Kit)
local Preview = require(script.Parent.Preview)
local Theme = require(script.Parent.Theme)

local make = Kit.make
local Notices = {}

local toastHolder: Frame
local bannerHolder: Frame
local receiptHolder: Frame
local lastToast, lastToastAt = "", 0

local function toast(text: string, color: Color3?)
	-- Pesan yang sama tidak ditumpuk
	if text == lastToast and os.clock() - lastToastAt < 1.2 then
		return
	end
	lastToast, lastToastAt = text, os.clock()
	local toasts = {}
	for _, child in toastHolder:GetChildren() do
		if child:IsA("Frame") then
			table.insert(toasts, child)
		end
	end
	table.sort(toasts, function(a: any, b: any): boolean
		return a.LayoutOrder < b.LayoutOrder
	end)
	while #toasts >= 3 do
		(table.remove(toasts, 1) :: Frame):Destroy()
	end
	local frame = make("Frame", {
		LayoutOrder = math.floor(os.clock() * 100),
		Size = UDim2.fromOffset(0, 30),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.Hud,
		Parent = toastHolder,
	}, {
		Kit.corner(12),
		Kit.stroke(Theme.HudTrack, 2),
		Kit.padding(12, 0),
		make("Frame", { Name = "Tanda", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = color or Theme.Gold }, { Kit.corner(4) }),
		make("TextLabel", {
			Position = UDim2.fromOffset(15, 0),
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			Font = Theme.Bold,
			TextSize = 16,
			TextColor3 = Theme.Paper,
			Text = text,
		}),
	})
	task.delay(2.6, function()
		frame:Destroy()
	end)
end

local bannerRun = 0
local function banner(mutationId: string, subtitle: string)
	bannerRun += 1
	local run = bannerRun
	Kit.clear(bannerHolder)
	local mutation = Mutations[mutationId]
	local frame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(330, 76),
		BackgroundColor3 = mutation.RarityColor,
		Parent = bannerHolder,
	}, {
		Kit.corner(12),
		Kit.stroke(Theme.Paper, 3),
		Preview.fruit("Dura", mutationId, { Position = UDim2.fromOffset(8, 4), Size = UDim2.fromOffset(72, 68) }),
		Kit.text({
			Text = Store.text("mutation_" .. mutationId) .. "  " .. Format.multiplier(mutation.Multiplier, Store.language),
			Font = Theme.Display,
			TextSize = 28,
			TextColor3 = Theme.White,
			Position = UDim2.fromOffset(88, 10),
			Size = UDim2.new(1, -100, 0, 32),
		}),
		Kit.text({
			Text = subtitle,
			Font = Theme.Bold,
			TextSize = 16,
			TextColor3 = Theme.White,
			Position = UDim2.fromOffset(88, 43),
			Size = UDim2.new(1, -100, 0, 22),
		}),
	})
	local scale = make("UIScale", { Scale = 0.7, Parent = frame })
	Kit.tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(3, function()
		if run == bannerRun then
			Kit.clear(bannerHolder)
		end
	end)
end

local receiptRun = 0
local function receipt(lines: { any }, total: number)
	receiptRun += 1
	local run = receiptRun
	Kit.clear(receiptHolder)
	local shown = math.min(#lines, 4)
	local height = 74 + shown * 19 + (if #lines > shown then 16 else 0)
	local function mono(text: string, y: number, right: boolean?, size: number?, bold: boolean?): TextLabel
		return make("TextLabel", {
			BackgroundTransparency = 1,
			Font = Theme.Mono,
			TextSize = size or 13,
			TextColor3 = if bold then Theme.Fruit else Theme.Ink,
			TextXAlignment = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(12, y),
			Size = UDim2.new(1, -24, 0, 18),
			Text = text,
		})
	end
	local children: { Instance } = {
		Kit.text({
			Text = Store.text("receiptTitle"),
			Font = Theme.Display,
			TextSize = 18,
			TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.new(1, -16, 0, 22),
		}),
		make("Frame", { Position = UDim2.fromOffset(12, 33), Size = UDim2.new(1, -24, 0, 2), BackgroundColor3 = Theme.Ink }),
	}
	for index = 1, shown do
		local entry = lines[index]
		local y = 38 + (index - 1) * 19
		table.insert(children, mono(`{Store.text("mutation_" .. entry.Mutation)} x{entry.Amount}`, y))
		table.insert(children, mono(Store.money(entry.Subtotal), y, true))
	end
	if #lines > shown then
		table.insert(children, mono("...", 34 + shown * 19))
	end
	table.insert(children, make("Frame", { Position = UDim2.new(0, 12, 1, -33), Size = UDim2.new(1, -24, 0, 2), BackgroundColor3 = Theme.Ink }))
	local totalLeft = mono(Store.text("receiptTotal"), height - 27, false, 16, true)
	local totalRight = mono(Store.money(total), height - 27, true, 16, true)
	table.insert(children, totalLeft)
	table.insert(children, totalRight)
	-- Tepi bawah bergerigi seperti kertas sobekan
	for index = 0, 14 do
		table.insert(children, make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new((index + 0.5) / 15, 0, 1, 0),
			Size = UDim2.fromOffset(10, 10),
			Rotation = 45,
			BackgroundColor3 = Color3.fromRGB(255, 253, 244),
			ZIndex = 0,
		}))
	end
	local frame = make("Frame", {
		Size = UDim2.fromOffset(214, height),
		Position = UDim2.fromOffset(-240, 0),
		BackgroundColor3 = Color3.fromRGB(255, 253, 244),
		Parent = receiptHolder,
	}, children)
	Kit.tween(frame, 0.28, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
	task.delay(4.5, function()
		if run == receiptRun then
			local tween = Kit.tween(frame, 0.2, { Position = UDim2.fromOffset(-240, 0) })
			tween.Completed:Wait()
			if run == receiptRun then
				Kit.clear(receiptHolder)
			end
		end
	end)
end

function Notices.start(gui: ScreenGui)
	toastHolder = make("Frame", {
		Name = "Pesan",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 106),
		Size = UDim2.fromOffset(500, 110),
		BackgroundTransparency = 1,
		ZIndex = 30,
		Parent = gui,
	}, { Kit.list(Enum.FillDirection.Vertical, 5, { HorizontalAlignment = Enum.HorizontalAlignment.Center }) })
	bannerHolder = make("Frame", {
		Name = "Spanduk",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 106),
		Size = UDim2.fromOffset(340, 80),
		BackgroundTransparency = 1,
		ZIndex = 31,
		Parent = gui,
	})
	receiptHolder = make("Frame", {
		Name = "Nota",
		Position = UDim2.fromOffset(12, 106),
		Size = UDim2.fromOffset(214, 180),
		BackgroundTransparency = 1,
		ZIndex = 5,
		Parent = gui,
	})
	for _, holder in { toastHolder, bannerHolder, receiptHolder } do
		Kit.scaled(holder)
	end
	Kit.onResize(function(_, scale)
		toastHolder.Position = UDim2.new(0.5, 0, 0, 106 * scale)
		bannerHolder.Position = UDim2.new(0.5, 0, 0, 106 * scale)
		receiptHolder.Position = UDim2.fromOffset(12, 106 * scale)
	end)

	local function crown(spot: number): Vector3?
		local view = Trees.find(spot)
		return if view then Trees.crownPosition(view) else nil
	end

	Store.onEvent("Notice", function(payload)
		toast(payload.Text, payload.Color)
	end)
	Store.onEvent("Denied", function(payload)
		local params = payload.Params or {}
		if params.missing then
			params = { price = Store.money(params.missing) }
		end
		toast(Store.text("err_" .. payload.Reason, params), Theme.Fruit)
		Sound.play("Denied")
	end)
	Store.onEvent("Planted", function(payload)
		local view = Trees.find(payload.Spot)
		if view then
			Effects.dust(view.Part.Position, Color3.fromRGB(150, 104, 70))
		end
		Sound.play("Plant")
	end)
	Store.onEvent("Watered", function(payload)
		for _, spot in payload.Spots do
			local view = Trees.find(spot)
			if view then
				Effects.water(view.Part.Position)
			end
		end
		Sound.play("Water")
	end)
	Store.onEvent("Fertilized", function(payload)
		local view = Trees.find(payload.Spot)
		if view then
			Effects.dust(view.Part.Position, if payload.Fertilizer == "Mutasi" then Theme.Purple else Color3.fromRGB(120, 78, 44))
		end
		toast(Store.text("fertilized", { fert = Store.text("fert_" .. payload.Fertilizer) }))
		Sound.play("Fertilize")
	end)
	Store.onEvent("Cut", function(payload)
		local view = Trees.find(payload.Spot)
		if view then
			Effects.dust(view.Part.Position, Color3.fromRGB(170, 130, 90))
		end
		toast(Store.text("cutDone"))
		Sound.play("Harvest", 0.7)
	end)
	Store.onEvent("Harvested", function(payload)
		local position = crown(payload.Spot)
		if position then
			local mutation = Mutations[payload.Mutation]
			Effects.harvest(position, payload.Seed, payload.Mutation, payload.Amount)
			Effects.floatText(
				position + Vector3.new(0, 2, 0),
				`+{payload.Amount}{if payload.Mutation == "Normal" then "" else " " .. Store.text("mutation_" .. payload.Mutation)}`,
				if payload.Mutation == "Normal" then Theme.Paper else mutation.RarityColor:Lerp(Theme.White, 0.4)
			)
		end
		Sound.play("Harvest")
	end)
	Store.onEvent("TreeLevelUp", function(payload)
		local position = crown(payload.Spot)
		if position then
			Effects.celebrate(position, Theme.Gold)
		end
		toast(Store.text("treeLevelUp", { level = payload.Level }), Theme.LeafLight)
	end)
	Store.onEvent("Sold", function(payload)
		receipt(payload.Lines, payload.Total)
		for index = 0, 2 do
			task.delay(index * 0.09, Sound.play, "Sell", 1 + index * 0.18)
		end
	end)
	Store.onEvent("Bought", function(payload)
		toast(Store.text("bought", { name = `{Store.text(payload.Name)} x{payload.Amount}` }), Theme.LeafLight)
		Sound.play("Buy")
	end)
	Store.onEvent("Upgraded", function(payload)
		toast(Store.text("upgraded", { name = Store.text(`level_{payload.Upgrade}_{payload.Level}`) }), Theme.Gold)
		Sound.play("LevelUp", 1.2)
	end)
	Store.onEvent("LevelUp", function(payload)
		toast(Store.text("levelUp", { level = payload.Level }), Theme.Gold)
		for _, name in payload.Unlocked do
			toast(Store.text("unlocked", { name = Store.text(name) }), Theme.LeafLight)
		end
		Sound.play("LevelUp")
	end)
	Store.onEvent("Mutation", function(payload)
		local mutation = Mutations[payload.Id]
		banner(payload.Id, Store.text("mutationMine", { mutation = Store.text("rarity_" .. mutation.Rarity) }))
		if mutation.Sound then
			Sound.play(mutation.Sound)
		end
		local position = crown(payload.Spot)
		if position then
			Effects.celebrate(position, mutation.RarityColor)
		end
	end)
	Store.onEvent("ServerMutation", function(payload)
		toast(Store.text("mutationServer", { player = payload.Player, mutation = Store.text("mutation_" .. payload.Id) }), Mutations[payload.Id].RarityColor)
	end)
	Store.onEvent("CodexReward", function(payload)
		toast(Store.text("codexReward", { mutation = Store.text("mutation_" .. payload.Id), price = Store.money(payload.Reward) }), Theme.Purple)
	end)
	Store.onEvent("TutorialDone", function(payload)
		toast(Store.text("tutorialDone", { price = Store.money(payload.Reward) }), Theme.Gold)
		Sound.play("LevelUp")
	end)
end

return Notices
