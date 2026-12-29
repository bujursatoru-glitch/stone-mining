--!strict
-- Titik masuk client.

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui

local Modules = script.Parent:WaitForChild("Modules")
local UI = script.Parent:WaitForChild("UI")
local Store = require(Modules:WaitForChild("Store")) :: any
local Kit = require(UI:WaitForChild("Kit")) :: any
local Theme = require(UI:WaitForChild("Theme")) :: any

-- Kebun dimainkan mendatar di ponsel: joystick kiri, aksi kanan
playerGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor

local gui = Instance.new("ScreenGui")
gui.Name = "SawitHud"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.Parent = playerGui
Kit.watch(gui)

local loading = Kit.make("Frame", {
	Name = "Memuat",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Theme.Leaf,
	ZIndex = 100,
	Parent = gui,
}, {
	Kit.shade(0.45),
	Kit.make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.44),
		Size = UDim2.new(0.9, 0, 0, 60),
		BackgroundTransparency = 1,
		Font = Theme.Display,
		TextSize = 56,
		TextColor3 = Theme.Gold,
		Text = "Sawit Tycoon",
	}, { Kit.outline(Theme.HudTrack, 4) }),
	Kit.make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.44, 42),
		Size = UDim2.new(0.9, 0, 0, 30),
		BackgroundTransparency = 1,
		Font = Theme.Display,
		TextSize = 26,
		TextColor3 = Theme.White,
		Text = "Mutation Island",
	}, { Kit.outline(Theme.HudTrack, 2.5) }),
	Kit.make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.44, 88),
		Size = UDim2.new(0.9, 0, 0, 30),
		BackgroundTransparency = 1,
		Font = Theme.Bold,
		TextSize = 20,
		TextColor3 = Theme.Paper,
		Text = Store.text("loading"),
	}),
})

require(Modules.Sound).start()
require(Modules.Effects).start()
require(Modules.Trees).start()
require(Modules.Ambience).start()
require(UI.Panel).mount(gui)
require(UI.ShopPanel).start()
require(UI.BagPanel).start()
require(UI.CodexPanel).start()
require(UI.SettingsPanel).start()
require(UI.Hud).start(gui)
require(UI.Actions).start(gui)
require(UI.Notices).start(gui)
require(Modules.Pointer).start()
require(Modules.Interact).onOpenShop(function()
	require(UI.Panel).open("Shop")
end)

-- Panel yang terbuka ikut diperbarui saat data berubah
Store.onState(function()
	require(UI.Panel).refresh()
end)

-- Ayunan alat: animasi bawaan Roblox untuk Tool
Store.onEvent("Swing", function()
	local character = player.Character
	local tool = character and character:FindFirstChildOfClass("Tool")
	if tool then
		local animation = Instance.new("StringValue")
		animation.Name = "toolanim"
		animation.Value = "Slash"
		animation.Parent = tool
	end
	require(Modules.Sound).play("Swing")
end)

local welcomed = false
Store.onState(function(state: any)
	if welcomed then
		return
	end
	welcomed = true
	loading:Destroy()
	if state.Unsaved then
		Store.emit("Notice", { Text = Store.text("noSaveMode"), Color = Theme.Fruit })
	end
	if state.ReadyOnJoin and state.TutorialStep > 1 then
		Store.emit("Notice", { Text = Store.text("welcomeBack", { amount = state.ReadyOnJoin }), Color = Theme.LeafLight })
	end
end)

Store.start()

-- Alat selalu di tangan, jadi bilah tas bawaan Roblox disembunyikan
for _ = 1, 10 do
	local ok = pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	end)
	if ok then
		break
	end
	task.wait(0.5)
end
