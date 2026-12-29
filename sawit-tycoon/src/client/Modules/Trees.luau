--!strict
-- Menggambar pohon di client dari Attribute petak. Server tidak pernah membuat model pohon,
-- jadi lalu lintas data tetap kecil walau semua kebun penuh.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Economy = require(Sawit.Config.Economy)
local Mutations = require(Sawit.Config.Mutations)
local TreeModel = require(Sawit.TreeModel)

local Device = require(script.Parent.Device)
local Effects = require(script.Parent.Effects)
local Store = require(script.Parent.Store)

export type View = {
	Part: BasePart,
	Plot: number,
	Spot: number,
	Key: string,
	Model: Model?,
	Badge: BillboardGui?,
	BadgeKey: string,
	PopAt: number?,
}

export type Info = {
	Seed: string,
	Stage: string,
	Rate: number,
	Progress: number,
	Elapsed: number,
	Health: number,
	TreeLevel: number,
	Mutation: string?,
	Yield: number,
	Boosted: boolean,
	Luck: number,
}

local Trees = {}
local views: { [BasePart]: View } = {}
local popping: { [View]: number } = {}

local container = Instance.new("Folder")
container.Name = "PohonLokal"
container.Parent = workspace

local function attribute(part: Instance, name: string): any
	return part:GetAttribute(name)
end

function Trees.isMine(view: View): boolean
	local state = Store.state
	return state ~= nil and state.Plot == view.Plot
end

-- Keadaan terkini menurut client: progres dan kesehatan diperkirakan dari cap waktu server.
function Trees.read(view: View): Info?
	local part = view.Part
	local seedId = attribute(part, "SeedType") :: string?
	if not seedId then
		return nil
	end
	local elapsed = math.max(0, workspace:GetServerTimeNow() - (attribute(part, "Stamp") or 0))
	return {
		Seed = seedId,
		Stage = attribute(part, "Stage"),
		Rate = attribute(part, "GrowthRate") or 0,
		Progress = attribute(part, "GrowthProgress") or 0,
		Elapsed = elapsed,
		Health = math.max(
			Economy.HealthFloor,
			(attribute(part, "Health") or 100) - elapsed * Economy.HealthDecayPerSecond
		),
		TreeLevel = attribute(part, "TreeLevel") or 1,
		Mutation = attribute(part, "MutationId"),
		Yield = attribute(part, "Yield") or 0,
		Boosted = attribute(part, "Boosted") == true,
		Luck = attribute(part, "Luck") or 0,
	}
end

function Trees.mine(): { View }
	local list = {}
	for _, view in views do
		if Trees.isMine(view) and attribute(view.Part, "Unlocked") then
			table.insert(list, view)
		end
	end
	return list
end

function Trees.find(spotIndex: number): View?
	for _, view in views do
		if view.Spot == spotIndex and Trees.isMine(view) then
			return view
		end
	end
	return nil
end

function Trees.crownPosition(view: View): Vector3
	local stage = attribute(view.Part, "Stage")
	local height = if stage then TreeModel.crownHeight(stage, attribute(view.Part, "TreeLevel") == 5) else 0
	return view.Part.Position + Vector3.new(0, height + 1, 0)
end

local function badge(view: View, key: string)
	if view.BadgeKey == key then
		return
	end
	view.BadgeKey = key
	if view.Badge then
		view.Badge:Destroy()
		view.Badge = nil
	end
	if key == "" then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Penanda"
	gui.Adornee = view.Part
	gui.AlwaysOnTop = true
	gui.MaxDistance = 75
	gui.LightInfluence = 0
	if key == "drop" then
		gui.Size = UDim2.fromOffset(26, 26)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
		local drop = Instance.new("Frame")
		drop.AnchorPoint = Vector2.new(0.5, 0.5)
		drop.Position = UDim2.fromScale(0.5, 0.56)
		drop.Size = UDim2.fromScale(0.62, 0.62)
		drop.Rotation = 45
		drop.BackgroundColor3 = Color3.fromRGB(56, 156, 224)
		drop.BorderSizePixel = 0
		drop.Parent = gui
		-- Tiga sudut bulat dan satu runcing = bentuk tetes air
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = drop
		local tip = Instance.new("Frame")
		tip.Size = UDim2.fromScale(0.5, 0.5)
		tip.BackgroundColor3 = drop.BackgroundColor3
		tip.BorderSizePixel = 0
		tip.Parent = drop
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.new(1, 1, 1)
		stroke.Thickness = 2
		stroke.Parent = drop
	else
		local mutation = Mutations[key]
		gui.Size = UDim2.fromOffset(96, 24)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 11.5, 0)
		local tag = Instance.new("TextLabel")
		tag.AnchorPoint = Vector2.new(0.5, 0.5)
		tag.Position = UDim2.fromScale(0.5, 0.5)
		tag.Size = UDim2.fromScale(0.94, 0.9)
		tag.BackgroundColor3 = mutation.RarityColor
		tag.Font = Enum.Font.BuilderSansExtraBold
		tag.TextSize = 15
		tag.TextColor3 = Color3.new(1, 1, 1)
		tag.Text = Store.text("mutation_" .. key)
		tag.Parent = gui
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, 7)
		round.Parent = tag
	end
	gui.Parent = view.Part
	view.Badge = gui
end

local function updateBadge(view: View)
	local info = Trees.read(view)
	if not info or not Trees.isMine(view) then
		-- Mutasi langka di kebun tetangga tetap terlihat, supaya ada yang bisa dipamerkan
		badge(view, if info and info.Mutation and Mutations[info.Mutation].Announce then info.Mutation else "")
	elseif info.Mutation and info.Mutation ~= "Normal" then
		badge(view, info.Mutation)
	elseif info.Health < Economy.HealthThirsty and not info.Mutation then
		badge(view, "drop")
	else
		badge(view, "")
	end
end

local function render(view: View, animate: boolean)
	local info = Trees.read(view)
	local quality = Device.quality()
	if not Trees.isMine(view) then
		quality = "Rendah"
	end
	local key = ""
	if info then
		key = table.concat({ info.Seed, info.Stage, info.Mutation or "-", tostring(info.TreeLevel >= 5), quality }, "|")
	end
	if key ~= view.Key then
		view.Key = key
		popping[view] = nil
		if view.Model then
			view.Model:Destroy()
			view.Model = nil
		end
		if info then
			local model = TreeModel.build({
				Stage = info.Stage,
				Seed = info.Seed,
				Mutation = info.Mutation,
				Ripe = info.Mutation ~= nil,
				Prime = info.TreeLevel >= 5,
				Quality = quality,
				Variation = view.Spot + view.Plot * 31,
			})
			model:PivotTo(CFrame.new(view.Part.Position + Vector3.new(0, 0.2, 0)))
			model.Parent = container
			view.Model = model
			if info.Mutation then
				Effects.aura(model, info.Mutation, TreeModel.crownHeight(info.Stage, info.TreeLevel >= 5))
			end
			if animate then
				popping[view] = os.clock()
			end
		end
	end
	updateBadge(view)
end

local function track(instance: Instance)
	if not instance:IsA("BasePart") or views[instance] then
		return
	end
	local view: View = {
		Part = instance,
		Plot = attribute(instance, "Plot"),
		Spot = attribute(instance, "Spot"),
		Key = "",
		Model = nil,
		Badge = nil,
		BadgeKey = "",
	}
	views[instance] = view
	instance:GetAttributeChangedSignal("Rev"):Connect(function()
		render(view, true)
	end)
	render(view, false)
end

local function untrack(instance: Instance)
	local view = views[instance :: BasePart]
	if view then
		if view.Model then
			view.Model:Destroy()
		end
		popping[view] = nil
		views[instance :: BasePart] = nil
	end
end

function Trees.refreshAll()
	for _, view in views do
		render(view, false)
	end
end

function Trees.start()
	CollectionService:GetInstanceAddedSignal("SawitSpot"):Connect(track)
	CollectionService:GetInstanceRemovedSignal("SawitSpot"):Connect(untrack)
	for _, instance in CollectionService:GetTagged("SawitSpot") do
		track(instance)
	end

	-- Pohon "melenting" sebentar saat berganti fase
	RunService.RenderStepped:Connect(function()
		local now = os.clock()
		for view, startedAt in popping do
			local model = view.Model
			local t = (now - startedAt) / 0.45
			if not model or t >= 1 then
				popping[view] = nil
				if model then
					model:ScaleTo(1)
				end
			else
				local overshoot = 1 + math.sin(t * math.pi * 2.2) * 0.16 * (1 - t)
				model:ScaleTo(math.max(0.05, (0.6 + 0.4 * math.min(1, t * 2.4)) * overshoot))
			end
		end
	end)

	local lastPlot: number?, lastQuality, lastLanguage = nil, "", ""
	Store.onState(function(state)
		local quality = Device.quality()
		if state.Plot ~= lastPlot or quality ~= lastQuality or state.Settings.Language ~= lastLanguage then
			lastPlot, lastQuality, lastLanguage = state.Plot, quality, state.Settings.Language
			for _, view in views do
				badge(view, "")
			end
			Trees.refreshAll()
		end
	end)

	-- Penanda haus muncul tanpa kiriman server, jadi diperiksa berkala
	task.spawn(function()
		while true do
			task.wait(1)
			for _, view in views do
				if Trees.isMine(view) then
					updateBadge(view)
				end
			end
		end
	end)
	Players.LocalPlayer.CharacterAdded:Connect(function()
		task.wait(0.5)
		Trees.refreshAll()
	end)
end

return Trees
