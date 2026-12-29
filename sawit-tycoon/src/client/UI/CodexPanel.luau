--!strict
-- Plant Codex: koleksi mutasi, peluang resmi, dan Meter Mutasi.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Economy = require(Sawit.Config.Economy)
local Mutations = require(Sawit.Config.Mutations)
local Format = require(Sawit.Format)
local Formula = require(Sawit.Formula)

local Store = require(script.Parent.Parent.Modules.Store)
local Kit = require(script.Parent.Kit)
local Panel = require(script.Parent.Panel)
local Preview = require(script.Parent.Preview)
local Theme = require(script.Parent.Theme)

local make = Kit.make
local CodexPanel = {}
local panel: Panel.Panel
local shownKey = ""

local function pityRow(pity: number)
	local bar = Kit.bar({ Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 0, 12) }, Theme.Purple, Theme.Paper)
	bar.set(pity / Economy.PityLimit)
	make("Frame", { LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 74), BackgroundColor3 = Theme.PaperDim, Parent = panel.Body }, {
		Kit.corner(10),
		Kit.text({ Text = Store.text("pityTitle"), Font = Theme.Display, TextSize = 18, Position = UDim2.fromOffset(12, 7), Size = UDim2.new(0.7, 0, 0, 22) }),
		Kit.text({
			Text = `{pity}/{Economy.PityLimit}`,
			Font = Theme.Bold,
			TextSize = 17,
			TextXAlignment = Enum.TextXAlignment.Right,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 7),
			Size = UDim2.new(0.25, 0, 0, 22),
		}),
		bar.Root,
		Kit.text({ Text = Store.text("pityInfo"), TextSize = 14, TextColor3 = Theme.InkSoft, Position = UDim2.fromOffset(12, 50), Size = UDim2.new(1, -24, 0, 18) }),
	})
end

local function mutationRow(order: number, id: string, count: number, rewards: number, chance: number)
	local mutation = Mutations[id]
	local found = count > 0 or id == "Normal"
	local language = Store.language
	local milestone = Economy.CodexMilestones[rewards + 1]
	local progress = ""
	if id ~= "Normal" then
		progress = if milestone
			then Store.text("codexNext", { amount = milestone - count, price = Store.money(Economy.CodexReward[id][rewards + 1]) })
			else Store.text("codexDone")
	end
	make("Frame", { LayoutOrder = order, Size = UDim2.new(1, 0, 0, 88), BackgroundColor3 = Theme.PaperDim, Parent = panel.Body }, {
		Kit.corner(10),
		make("Frame", {
			Position = UDim2.fromOffset(8, 8),
			Size = UDim2.fromOffset(72, 72),
			BackgroundColor3 = if found then mutation.RarityColor:Lerp(Theme.White, 0.55) else Theme.Line,
		}, { Kit.corner(8), Preview.fruit("Dura", id, { Size = UDim2.fromScale(1, 1) }, not found) }),
		Kit.text({
			Text = Store.text("mutation_" .. id),
			Font = Theme.Display,
			TextSize = 21,
			Position = UDim2.fromOffset(92, 7),
			Size = UDim2.new(0.5, -92, 0, 24),
		}),
		Kit.text({
			Text = if found then Store.text("mutationInfo_" .. id) else Store.text("codexUnknown"),
			TextSize = 14,
			TextColor3 = Theme.InkSoft,
			Position = UDim2.fromOffset(92, 32),
			Size = UDim2.new(1, -92 - 140, 0, 18),
		}),
		Kit.text({
			Text = `{Store.text("codexChance", { chance = Format.percent(chance, language) })}  ·  {Store.text("codexValue", { value = Format.multiplier(mutation.Multiplier, language) })}`,
			Font = Theme.Bold,
			TextSize = 14,
			TextColor3 = Theme.Leaf,
			Position = UDim2.fromOffset(92, 50),
			Size = UDim2.new(1, -92 - 140, 0, 17),
		}),
		Kit.text({
			Text = progress,
			TextSize = 14,
			TextColor3 = Theme.Fruit,
			Font = Theme.Bold,
			Position = UDim2.fromOffset(92, 67),
			Size = UDim2.new(1, -104, 0, 17),
		}),
		make("Frame", {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 9),
			Size = UDim2.fromOffset(118, 26),
			BackgroundColor3 = mutation.RarityColor,
		}, {
			Kit.corner(7),
			Kit.text({
				Text = Store.text("rarity_" .. mutation.Rarity),
				Font = Theme.Bold,
				TextSize = 15,
				TextColor3 = Theme.White,
				TextXAlignment = Enum.TextXAlignment.Center,
				Position = UDim2.fromOffset(6, 3),
				Size = UDim2.new(1, -12, 1, -6),
			}),
		}),
		Kit.text({
			Text = Store.text("codexCount", { amount = count }),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Right,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -12, 0, 40),
			Size = UDim2.fromOffset(126, 18),
		}),
	})
end

local function render()
	local state = Store.state
	if not state then
		return
	end
	local parts = { Store.language, tostring(state.Pity) }
	for id, entry in state.Codex do
		table.insert(parts, `{id}{entry.Count}:{entry.Rewards}`)
	end
	table.sort(parts)
	local key = table.concat(parts, ",")
	if key == shownKey then
		return
	end
	shownKey = key
	Kit.clear(panel.Body)
	pityRow(state.Pity)
	for order, entry in Formula.odds(1) do
		local record = state.Codex[entry.Id] or { Count = 0, Rewards = 0 }
		mutationRow(order, entry.Id, record.Count, record.Rewards, entry.Chance)
	end
	Kit.text({
		LayoutOrder = 50,
		Text = Store.text("luckInfo", { cap = Format.decimal(Economy.LuckCap, Store.language) }),
		TextWrapped = true,
		TextSize = 14,
		TextColor3 = Theme.InkSoft,
		Size = UDim2.new(1, 0, 0, 40),
		Parent = panel.Body,
	})
end

function CodexPanel.start()
	panel = Panel.create("Codex", "codexTitle", 600, 300, render)
end

return CodexPanel
