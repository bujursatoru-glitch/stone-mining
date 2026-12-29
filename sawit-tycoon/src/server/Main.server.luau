--!strict
-- Titik masuk server: bangun peta bila belum ada, nyalakan layanan, urus pemain keluar masuk.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Strings = require(game:GetService("ReplicatedStorage"):WaitForChild("Sawit").Strings)
local Services = script.Parent.Services
local DataService = require(Services.DataService)
local Developer = require(Services.Developer)
local Economy = require(Services.Economy)
local Gear = require(Services.Gear)
local Guide = require(Services.Guide)
local Harvest = require(Services.Harvest)
local MapBuilder = require(Services.MapBuilder)
local Mutation = require(Services.Mutation)
local Net = require(Services.Net)
local Plot = require(Services.Plot)
local Schema = require(Services.Schema)
local Security = require(Services.Security)
local State = require(Services.State)
local TreeGrowth = require(Services.TreeGrowth)

-- Karakter baru muncul setelah data siap, supaya pemain langsung berada di kebunnya.
Players.CharacterAutoLoads = false

local map = Workspace:FindFirstChild(MapBuilder.NAME) or MapBuilder.build()
Plot.bind(map)

State.start()
Plot.start()
Economy.start()
Harvest.start()
TreeGrowth.start()
Guide.start()
Gear.start()
Developer.start()

Net.listen("Settings", 2, 4, function(player: Player, settings: any)
	local data = DataService.get(player)
	if data then
		data.Settings = Schema.repairSettings(settings, data.Settings)
	end
end)

-- Client siap menerima data (remote sudah tersambung di sisinya)
Net.listen("Ready", 1, 3, function(player: Player)
	State.mark(player)
end)

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid or not character:WaitForChild("HumanoidRootPart", 10) then
		return
	end
	humanoid.Died:Once(function()
		task.wait(Players.RespawnTime)
		if player.Parent == Players and player.Character == character then
			player:LoadCharacterAsync()
		end
	end)
	task.wait() -- tunggu mesin selesai menaruh karakter di titik muncul
	Plot.teleportHome(player)
	Gear.equip(player)
end

local function onPlayerAdded(player: Player)
	local plotIndex = Plot.assign(player)
	if not plotIndex then
		player:Kick(Strings.get("id", "serverFull"))
		return
	end
	local data, reason = DataService.load(player)
	if not data then
		Plot.release(player)
		if reason then
			player:Kick(Strings.get("id", reason))
		end
		return
	end
	local ready = TreeGrowth.catchUp(data, os.time() - data.LastSeen)
	Plot.open(player)
	State.setExtra(player, "Developer", Developer.allowed(player))
	if ready > 0 then
		State.setExtra(player, "ReadyOnJoin", ready)
	end
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	player:LoadCharacterAsync()
end

local function onPlayerRemoving(player: Player)
	DataService.close(player)
	Plot.release(player)
	State.forget(player)
	Security.forget(player)
	Harvest.forget(player)
	Mutation.forget(player)
	Developer.forget(player)
end

DataService.start()
Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
Net.open()
