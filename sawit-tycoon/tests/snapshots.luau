-- Menjalankan permainan lalu menyimpan tata letak UI di beberapa situasi dan ukuran layar.
-- Pakai: lune run tests/snapshots.luau <folder proyek> <berkas json>
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Engine = require("./engine")
local Layout = require("./layout")

local root, output = process.args[1] or ".", process.args[2] or "snapshots.json"
local shots = {}

local function play(screenName, width, height, touch, language)
	local engine = Engine.new({ screen = require("@lune/roblox").Vector2.new(width, height) })
	engine:mount(root)
	engine.raw[engine.services.UserInputService].extra.TouchEnabled = touch
	engine.raw[engine.services.UserInputService].extra.MouseEnabled = not touch
	local server = engine:side()
	server.run(engine.serverRoot:FindFirstChild("Main"))
	engine:run(0.5)
	local player = engine:join(1, "Budi")
	engine.services.Players.LocalPlayer = player
	engine:run(1)
	local client = engine:side()
	client.run(engine.clientRoot:FindFirstChild("Main"))
	engine:run(2)
	engine:check(screenName .. " mulai")
	local gui = player:FindFirstChild("PlayerGui"):FindFirstChild("SawitHud")
	local World = server.require(engine.services.ReplicatedStorage.Sawit.Config.World)
	local DataService = server.require(engine.serverRoot.Services.DataService)
	local Panel = client.require(engine.clientRoot.UI.Panel)
	local ShopPanel = client.require(engine.clientRoot.UI.ShopPanel)
	local data = DataService.get(player)
	data.Settings.Language = language or "id"
	server.require(engine.serverRoot.Services.State).mark(player)
	engine:run(0.3)

	local function shoot(name)
		engine:run(0.6)
		engine:check(`{screenName} {name}`)
		table.insert(shots, { name = `{screenName}-{name}`, width = width, height = height, touch = touch, items = (Layout.compute(gui, { X = width, Y = height })) })
	end
	shoot("masuk")
	engine:moveTo(player, World.spotCFrame(1, 2).Position)
	shoot("tanam")
	engine:fire(player, "Plant", 2, "Dura")
	shoot("bibit")
	engine:fire(player, "Water")
	engine:run(20)
	server.require(engine.serverRoot.Services.Mutation).force(player, "Crystal")
	for _ = 1, 40 do
		engine:run(0.5)
		if data.Trees["2"].MutationId then
			break
		end
	end
	shoot("mutasi")
	engine:run(4)
	engine:fire(player, "Harvest", 2)
	shoot("panen")
	data.Bag["Dura|Normal"] = 6
	data.Bag["Dura|Golden"] = 3
	engine:moveTo(player, World.SellPosition)
	engine:run(0.3)
	engine:fire(player, "Sell")
	shoot("nota")
	engine:run(5)
	data.Money, data.Level = 1_850_000, 9
	data.TutorialStep = 7
	data.Codex.Golden = { Count = 4, Rewards = 1 }
	data.Pity = 17
	data.Bag["Dura|Normal"] = 8
	data.Bag["Unggul|Golden"] = 2
	data.Seeds.Unggul = 4
	server.require(engine.serverRoot.Services.State).mark(player)
	engine:moveTo(player, World.spotCFrame(1, 3).Position)
	engine:run(0.5)
	shoot("biasa")
	Panel.open("Shop")
	shoot("toko")
	ShopPanel.selectTab("Upgrades")
	shoot("upgrade")
	Panel.open("Bag")
	shoot("tas")
	Panel.open("Codex")
	shoot("codex")
	Panel.open("Settings")
	shoot("setelan")
	Panel.close()
	shoot("tutup")
end

play("ponsel", 844, 332, true)
play("kecil", 568, 262, true)
play("tablet", 1024, 710, true)
play("pc", 1600, 842, false)
play("inggris", 667, 317, true, "en")
fs.writeFile(output, serde.encode("json", shots))
print(#shots .. " potret")
