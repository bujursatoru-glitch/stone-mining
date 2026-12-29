--!strict
-- Kemajuan tutorial. Langkah hanya maju setelah server mencatat aksinya berhasil.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Settings = require(Sawit.Config.Economy)
local Steps = require(Sawit.Config.Tutorial)

local DataService = require(script.Parent.DataService)
local Economy = require(script.Parent.Economy)
local Net = require(script.Parent.Net)
local Plot = require(script.Parent.Plot)
local Signals = require(script.Parent.Signals)
local State = require(script.Parent.State)

local Guide = {}

function Guide.start()
	local listened: { [string]: boolean } = {}
	for _, step in Steps do
		if listened[step.Event] then
			continue
		end
		listened[step.Event] = true
		Signals.on(step.Event, function(player: Player)
			local data = DataService.get(player)
			local current = data and Steps[data.TutorialStep]
			if not data or not current or current.Event ~= step.Event then
				return
			end
			data.TutorialStep += 1
			State.mark(player)
			if data.TutorialStep > #Steps then
				Economy.addMoney(player, Settings.TutorialReward)
				Net.sendEvent(player, "TutorialDone", { Reward = Settings.TutorialReward })
			end
			-- Bonus tumbuh tutorial bisa berubah, jadi perkiraan waktu di client diperbarui
			for key in data.Trees do
				Plot.pushTree(player, tonumber(key) :: number)
			end
		end)
	end
end

return Guide
