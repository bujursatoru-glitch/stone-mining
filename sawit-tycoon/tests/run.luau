-- Uji otomatis. Pakai: lune run tests/run.luau   (dari folder sawit-tycoon)
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Engine = require("./engine")
local Layout = require("./layout")

local root = process.args[1] or "."
local passed, failed = 0, {}
local function test(name, fn)
	local ok, err = pcall(fn)
	if ok then
		passed += 1
		print("  lulus  " .. name)
	else
		table.insert(failed, name)
		print("  GAGAL  " .. name .. "\n         " .. string.gsub(tostring(err), "\n", "\n         "))
	end
end
local function equal(actual, expected, label)
	if actual ~= expected then
		error(`{label or "nilai"}: dapat {tostring(actual)}, seharusnya {tostring(expected)}`, 2)
	end
end
local function near(actual, expected, tolerance, label)
	if math.abs(actual - expected) > tolerance then
		error(`{label or "nilai"}: dapat {actual}, seharusnya sekitar {expected}`, 2)
	end
end

local function boot(options)
	local engine = Engine.new(options)
	engine:mount(root)
	local server = engine:side()
	server.run(engine.serverRoot:FindFirstChild("Main"))
	engine:run(0.5)
	engine:check("server mulai")
	local game = { engine = engine }
	local Services = engine.serverRoot.Services
	local Sawit = engine.services.ReplicatedStorage.Sawit
	function game.service(name)
		return server.require(Services:FindFirstChild(name))
	end
	function game.shared(name)
		return server.require(Sawit:FindFirstChild(name) or Sawit.Config:FindFirstChild(name))
	end
	function game.data(player)
		return game.service("DataService").get(player)
	end
	function game.join(id, name)
		local player = engine:join(id, name)
		engine:run(2)
		engine:check("pemain masuk")
		return player
	end
	function game.standAt(player, spot)
		engine:moveTo(player, game.shared("World").spotCFrame(game.service("Plot").indexOf(player), spot).Position)
	end
	function game.ripen(player, spot, mutation)
		if mutation then
			game.service("Mutation").force(player, mutation)
		end
		for _ = 1, 600 do
			if game.data(player).Trees[tostring(spot)].MutationId then
				return
			end
			engine:run(0.5)
		end
		error("pohon tidak pernah matang")
	end
	return game
end

print("Rumus")
do
	local game = boot({})
	local Formula, Format, Strings = game.shared("Formula"), game.shared("Format"), game.shared("Strings")
	local Economy, Mutations, Upgrades = game.shared("Economy"), game.shared("Mutations"), game.shared("Upgrades")
	local Schema = game.service("Schema")
	-- "Economy" ada dua: konfigurasi (shared) dan layanan (server)

	test("jumlah peluang mutasi selalu 100% pada semua keberuntungan", function()
		for _, luck in { 1, 1.35, 2, Economy.LuckCap } do
			for _, guaranteed in { false, true } do
				local total = 0
				for _, entry in Formula.odds(luck, guaranteed) do
					assert(entry.Chance >= 0, entry.Id .. " negatif")
					total += entry.Chance
				end
				near(total, 1, 1e-9)
			end
		end
	end)
	test("undian mengikuti peluang yang ditampilkan", function()
		local odds = Formula.odds(1)
		local counts, n = {}, 200000
		for index = 1, n do
			local id = Formula.pick(odds, (index - 0.5) / n)
			counts[id] = (counts[id] or 0) + 1
		end
		for _, entry in odds do
			near((counts[entry.Id] or 0) / n, entry.Chance, 0.0002, entry.Id)
		end
	end)
	test("keberuntungan dibatasi dan meter penuh tidak pernah memberi Normal", function()
		equal(Formula.luckFor("Tenera", 5, 100, 99), Economy.LuckCap)
		for index = 0, 100 do
			assert(Formula.pick(Formula.odds(1, true), index / 100) ~= "Normal")
		end
	end)
	test("mutasi lebih langka selalu lebih mahal", function()
		local previousChance, previousMultiplier = math.huge, 0
		for index = 2, #Formula.MutationOrder do
			local mutation = Mutations[Formula.MutationOrder[index]]
			assert(mutation.BaseChance < previousChance and mutation.Multiplier > previousMultiplier, mutation.Id)
			previousChance, previousMultiplier = mutation.BaseChance, mutation.Multiplier
		end
	end)
	test("harga dan manfaat upgrade selalu naik", function()
		for id, upgrade in Upgrades do
			for index = 2, #upgrade.Levels do
				local before, after = upgrade.Levels[index - 1], upgrade.Levels[index]
				assert(after.Price > before.Price and after.RequiredLevel >= before.RequiredLevel, id .. index)
				if id == "Alat" then
					assert(after.HarvestSeconds < before.HarvestSeconds and after.Range > before.Range, id .. index)
				elseif id == "Tas" then
					assert(after.Capacity > before.Capacity, id .. index)
				else
					assert(after.Spots > before.Spots and after.Spots <= 30, id .. index)
				end
			end
		end
	end)
	test("format uang Indonesia dan Inggris, tidak membulatkan ke atas", function()
		equal(Format.money(12500), "Rp 12.500")
		equal(Format.money(1999999), "Rp 1,99 jt")
		equal(Format.money(1250000, "en"), "Rp 1.25M")
		equal(Format.money(24000000), "Rp 24 jt")
		equal(Format.money(3400000000), "Rp 3,4 M")
		equal(Format.percent(0.0025), "0,25%")
		equal(Format.time(75), "1:15")
	end)
	test("kedua bahasa punya kunci dan parameter yang sama", function()
		for key, text in Strings.Tables.id do
			local other = Strings.Tables.en[key]
			assert(other, "en tidak punya " .. key)
			local params = {}
			for name in string.gmatch(text, "{(%w+)}") do
				params[name] = true
			end
			for name in string.gmatch(other, "{(%w+)}") do
				assert(params[name], `{key}: parameter {name}`)
				params[name] = nil
			end
			assert(next(params) == nil, `{key}: parameter hilang di en`)
		end
		for key in Strings.Tables.en do
			assert(Strings.Tables.id[key], "id tidak punya " .. key)
		end
	end)
	test("semua teks yang dipakai kode memang ada", function()
		local used = {}
		local function scan(directory)
			for _, name in fs.readDir(directory) do
				local path = directory .. "/" .. name
				if fs.isDir(path) then
					scan(path)
				else
					local code = fs.readFile(path)
					for key in string.gmatch(code, 'Store%.text%("([%w_]+)"') do
						used[key] = path
					end
					for key in string.gmatch(code, 'Net%.deny%(player, "(%w+)"') do
						used["err_" .. key] = path
					end
					for key in string.gmatch(code, 'Strings%.get%("id", "([%w_]+)"') do
						used[key] = path
					end
				end
			end
		end
		scan(root .. "/src/client")
		scan(root .. "/src/server")
		for key, path in used do
			assert(string.sub(key, -1) == "_" or key == "tab" or Strings.Tables.id[key], `{key} dipakai di {path}`)
		end
		for _, name in { "tabSeeds", "tabFertilizers", "tabUpgrades" } do
			assert(Strings.Tables.id[name], name)
		end
		for id in game.shared("Seeds") do
			assert(Strings.Tables.id["seed_" .. id] and Strings.Tables.id["seedInfo_" .. id], id)
		end
		for id, mutation in Mutations do
			assert(Strings.Tables.id["mutation_" .. id] and Strings.Tables.id["mutationInfo_" .. id] and Strings.Tables.id["rarity_" .. mutation.Rarity], id)
		end
		for id, upgrade in Upgrades do
			for index = 1, #upgrade.Levels do
				assert(Strings.Tables.id[`level_{id}_{index}`], id .. index)
			end
		end
	end)
	test("data rusak diperbaiki, bukan membuat galat", function()
		for _, raw in { false, 5, "x", {}, { Money = 0 / 0, Level = -3, XP = math.huge, Bag = { ["Dura|Normal"] = 1e99, hantu = 5 }, Upgrades = { Alat = 99 }, Trees = { ["1"] = { SeedType = "Palsu" }, ["2"] = { SeedType = "Dura", Stage = "Aneh" }, ["29"] = { SeedType = "Dura" }, abc = 1 }, Settings = { Sfx = 9, Language = "xx" }, LastSeen = 1e18 } } do
			local data = Schema.repair(raw, 1000)
			assert(Formula.isFinite(data.Money) and data.Money >= 0, "uang")
			assert(data.Level >= 1 and data.LastSeen <= 1000, "level/waktu")
			assert(data.Upgrades.Alat <= #Upgrades.Alat.Levels, "alat")
			assert(not data.Trees["1"] and not data.Trees["29"], "pohon tak sah")
			assert(data.Settings.Sfx <= 1 and data.Settings.Language == "id", "setelan")
			assert(not data.Bag.hantu, "tas")
		end
	end)
end

print("Permainan di server")
test("putaran lengkap: tanam, siram, panen, jual, beli, upgrade, tutorial tuntas", function()
	local game = boot({})
	local engine, player = game.engine, game.join(1, "Budi")
	local data = game.data(player)
	local startMoney = data.Money
	game.standAt(player, 1)
	engine:fire(player, "Plant", 1, "Dura")
	engine:run(0.3)
	equal(data.Trees["1"].SeedType, "Dura")
	equal(data.Seeds.Dura, 2, "bibit berkurang")
	equal(data.TutorialStep, 2, "tutorial tanam")
	engine:fire(player, "Water")
	engine:run(0.3)
	near(data.Trees["1"].Health, 100, 1)
	local started = engine.clock
	game.ripen(player, 1)
	assert(engine.clock - started < 40, `panen pertama terlalu lama: {engine.clock - started} dtk`)
	equal(data.Trees["1"].Stage, "Produktif")
	local yield = data.Trees["1"].Yield
	engine:fire(player, "Harvest", 1)
	engine:run(0.3)
	equal(game.shared("Formula").bagCount(data.Bag), yield, "isi tas")
	equal(data.TutorialStep, 4)
	engine:moveTo(player, game.shared("World").SellPosition)
	engine:fire(player, "Sell")
	engine:run(0.3)
	equal(game.shared("Formula").bagCount(data.Bag), 0)
	assert(data.Money > startMoney)
	engine:fire(player, "BuySeed", "Dura", 1)
	engine:run(0.3)
	equal(data.TutorialStep, 6)
	data.Money = 100000
	engine:fire(player, "BuyUpgrade", "Tas")
	engine:run(0.5)
	equal(data.Upgrades.Tas, 2)
	equal(data.TutorialStep, 7, "tutorial tuntas")
	equal(#engine:events(player, "TutorialDone"), 1)
	engine:check("putaran")
end)

test("spam Panen dan Jual tidak menggandakan hadiah", function()
	local game = boot({})
	local engine, player = game.engine, game.join(1)
	local data = game.data(player)
	game.standAt(player, 1)
	engine:fire(player, "Plant", 1, "Dura")
	engine:run(0.2)
	game.ripen(player, 1, "Normal")
	local yield = data.Trees["1"].Yield
	for _ = 1, 200 do
		engine:fire(player, "Harvest", 1)
	end
	engine:run(0.2)
	equal(game.shared("Formula").bagCount(data.Bag), yield, "tandan")
	engine:moveTo(player, game.shared("World").SellPosition)
	local before = data.Money
	for _ = 1, 200 do
		engine:fire(player, "Sell")
	end
	engine:run(0.2)
	equal(data.Money - before, yield * 2500, "uang")
end)

test("argumen palsu, petak jauh, terkunci, dan kebun orang lain ditolak", function()
	local game = boot({})
	local engine = game.engine
	local owner, thief = game.join(1, "Pemilik"), game.join(2, "Maling")
	local ownerData, thiefData = game.data(owner), game.data(thief)
	game.standAt(owner, 1)
	engine:fire(owner, "Plant", 1, "Dura")
	engine:run(0.2)
	game.ripen(owner, 1)
	-- Maling berdiri tepat di pohon korban
	engine:moveTo(thief, game.shared("World").spotCFrame(1, 1).Position)
	engine:fire(thief, "Harvest", 1)
	engine:run(1.5)
	assert(ownerData.Trees["1"].MutationId, "pohon korban dipanen maling")
	equal(next(thiefData.Bag), nil, "tas maling")
	-- Terlalu jauh dari petak sendiri
	engine:fire(thief, "Plant", 1, "Dura")
	-- Petak terkunci, dan berbagai sampah
	game.standAt(thief, 7)
	for _, spot in { 7, 0, -1, 1.5, 0 / 0, math.huge, "1", {}, 31 } do
		engine:fire(thief, "Plant", spot, "Dura")
		engine:run(0.3)
	end
	engine:fire(thief, "Plant", nil, nil)
	engine:run(0.3)
	game.standAt(thief, 1)
	for _, seed in { "Palsu", 5, {}, false } do
		engine:fire(thief, "Plant", 1, seed)
		engine:run(0.3)
	end
	engine:fire(thief, "Plant", 1, "Tenera") -- tidak punya
	engine:run(0.3)
	equal(next(thiefData.Trees), nil, "pohon maling")
	local money = thiefData.Money
	for _, amount in { -5, 0, 1.5, 0 / 0, 1e9, "2" } do
		engine:fire(thief, "BuySeed", "Dura", amount)
		engine:run(0.3)
	end
	engine:fire(thief, "BuySeed", "Tenera", 1) -- level belum cukup
	engine:fire(thief, "BuyUpgrade", "Alat") -- uang belum cukup
	engine:fire(thief, "BuyUpgrade", "Palsu")
	engine:fire(thief, "Sell") -- jauh dari timbangan
	engine:fire(thief, "Developer", "Money") -- bukan developer
	engine:fire(thief, "Settings", "rusak")
	engine:run(0.5)
	equal(thiefData.Money, money, "uang maling")
	engine:check("eksploit")
end)

test("tas penuh: sisa tandan tetap di pohon, tidak hilang", function()
	local game = boot({})
	local engine, player = game.engine, game.join(1)
	local data = game.data(player)
	game.standAt(player, 1)
	engine:fire(player, "Plant", 1, "Dura")
	engine:run(0.2)
	engine:fire(player, "Water")
	game.ripen(player, 1, "Golden")
	data.Bag["Dura|Normal"] = 11
	engine:fire(player, "Harvest", 1)
	engine:run(1.5)
	equal(data.Bag["Dura|Golden"], 1)
	equal(data.Trees["1"].MutationId, "Golden", "mutasi tetap ada")
	engine:fire(player, "Harvest", 1)
	engine:run(0.2)
	equal(#engine:events(player, "Denied"), 1, "pesan tas penuh")
	equal(data.Codex.Golden, nil, "Codex baru dihitung setelah habis dipanen")
	table.clear(data.Bag)
	engine:run(1.5)
	engine:fire(player, "Harvest", 1)
	engine:run(0.2)
	equal(data.Codex.Golden.Count, 1)
	equal(data.Trees["1"].MutationId, nil)
end)

test("Meter Mutasi memaksa mutasi setelah penuh lalu kembali nol", function()
	local game = boot({})
	local player = game.join(1)
	local data = game.data(player)
	local Mutation, Schema = game.service("Mutation"), game.service("Schema")
	local limit = game.shared("Economy").PityLimit
	for index = 1, limit do
		equal(Mutation.ripen(data, Schema.newTree("Dura"), 0), "Normal")
	end
	equal(data.Pity, limit)
	assert(Mutation.ripen(data, Schema.newTree("Dura"), 0) ~= "Normal")
	equal(data.Pity, 0)
end)

print("Penyimpanan")
test("keluar lalu masuk lagi: semua progres kembali, pohon tumbuh saat ditinggal", function()
	local game = boot({})
	local engine, player = game.engine, game.join(1)
	local data = game.data(player)
	game.standAt(player, 1)
	engine:fire(player, "Plant", 1, "Dura")
	engine:run(0.2)
	game.ripen(player, 1, "Crystal")
	engine:fire(player, "Plant", 2, "Dura")
	engine:run(0.3)
	data.Money, data.Level, data.Pity = 777, 4, 9
	data.Codex.Golden = { Count = 3, Rewards = 1 }
	data.Upgrades.Lahan = 2
	engine:leave(player)
	engine:run(2)
	equal(engine.records.Player_1.lock, nil, "kunci dilepas")
	engine:run(600, 1)
	local again = game.join(1)
	local loaded = game.data(again)
	equal(loaded.Money, 777)
	equal(loaded.Level, 4)
	equal(loaded.Codex.Golden.Count, 3)
	equal(loaded.Upgrades.Lahan, 2)
	equal(loaded.Trees["1"].MutationId, "Crystal", "mutasi tidak hilang")
	assert(loaded.Trees["2"].MutationId, "pohon kedua matang selama pemain pergi")
	engine:check("simpan")
end)

test("masuk ulang secepat kilat ke server yang sama tidak memuat data basi", function()
	local game = boot({})
	local engine, player = game.engine, game.join(1)
	game.data(player).Money = 5555
	engine:leave(player)
	local again = engine:join(1)
	engine:run(4)
	equal(game.data(again).Money, 5555)
end)

test("dua server: data tidak terbuka ganda, dan kunci mati kedaluwarsa", function()
	local records = {}
	local first = boot({ records = records, serverName = "A" })
	local player = first.join(1)
	first.data(player).Money = 4242
	local second = boot({ records = records, serverName = "B" })
	local twin = second.engine:join(1)
	second.engine:run(60)
	equal(second.data(twin), nil, "server kedua tidak boleh memuat")
	assert(second.engine.raw[twin].extra.Kicked, "pemain diberi tahu")
	-- Server A mati mendadak tanpa menyimpan: setelah masa sewa habis, B boleh memuat
	second.engine:run(200, 1)
	local later = second.engine:join(1)
	second.engine:run(5)
	assert(second.data(later), "kunci kedaluwarsa")
	-- Server A yang basi tidak boleh menimpa
	second.data(later).Money = 9999
	second.engine:leave(later)
	second.engine:run(2)
	first.engine:leave(player)
	first.engine:run(5)
	equal(records.Player_1.data.Money, 9999, "simpanan basi menimpa data baru")
end)

test("DataStore gagal: pemain dikeluarkan dengan pesan, simpanan lama utuh", function()
	local records = { Player_1 = { data = { DataVersion = 1, Money = 123456, Level = 7 } } }
	local game = boot({ records = records })
	game.engine.storeFails = true
	local player = game.engine:join(1)
	game.engine:run(60)
	assert(game.engine.raw[player].extra.Kicked, "tidak dikeluarkan")
	equal(records.Player_1.data.Money, 123456)
end)

test("DataStore gagal sesaat ketika keluar: dicoba lagi sampai tersimpan", function()
	local game = boot({})
	local engine, player = game.engine, game.join(1)
	game.data(player).Money = 31337
	engine.storeFails = true
	engine:leave(player)
	engine:run(2)
	engine.storeFails = false
	engine:run(10)
	equal(engine.records.Player_1.data.Money, 31337)
end)

test("server ditutup: semua pemain tersimpan", function()
	local game = boot({})
	for id = 1, 6 do
		game.data(game.join(id)).Money = 1000 + id
	end
	game.engine:shutdown()
	for id = 1, 6 do
		equal(game.engine.records["Player_" .. id].data.Money, 1000 + id)
	end
	local extra = game.engine:join(7)
	game.engine:run(1)
	assert(game.engine.raw[extra].extra.Kicked, "pemain ketujuh diberi tahu server penuh")
end)

test("Studio tanpa akses API: tetap bisa dimainkan, ditandai tidak tersimpan", function()
	local game = boot({ isStudio = true, noStudioApi = true })
	local player = game.join(1)
	assert(game.data(player), "harus bisa main")
	equal(game.service("DataService").Unsaved, true)
end)

print("Tampilan")
local function overlaps(a, b)
	return a.x < b.x + b.w - 1 and b.x < a.x + a.w - 1 and a.y < b.y + b.h - 1 and b.y < a.y + a.h - 1
end
for _, screen in { { "ponsel kecil", 568, 262, true }, { "iPhone SE", 667, 317, true }, { "ponsel umum", 844, 332, true }, { "ponsel lebar", 915, 354, true }, { "tablet", 1024, 710, true }, { "PC", 1920, 1022, false } } do
	local name, width, height, touch = screen[1], screen[2], screen[3], screen[4]
	test(`{name} {width}x{height}: tombol tidak saling menutupi dan tidak keluar layar`, function()
		local game = boot({ screen = roblox.Vector2.new(width, height) })
		local engine = game.engine
		engine.raw[engine.services.UserInputService].extra.TouchEnabled = touch
		engine.raw[engine.services.UserInputService].extra.MouseEnabled = not touch
		local player = game.join(1, "NamaPemainPanjang")
		engine.services.Players.LocalPlayer = player
		local client = engine:side()
		client.run(engine.clientRoot:FindFirstChild("Main"))
		engine:run(3)
		local data = game.data(player)
		data.Seeds.Unggul, data.Seeds.Tenera = 9, 9
		data.Money = 999_999
		game.service("State").mark(player)
		game.standAt(player, 1)
		engine:run(0.6)
		engine:check("client")
		local gui = player.PlayerGui.SawitHud
		local function verify(label)
			local items, roots = Layout.compute(gui, { X = width, Y = height })
			local blocks = { roots.Status, roots.Menu, roots.Petunjuk, roots.KartuPohon }
			-- "Aksi" hanya wadah tak terlihat; yang dibandingkan adalah tombol di dalamnya
			local current
			for _, item in items do
				if item.depth == 0 then
					current = item.name
				elseif current == "Aksi" and item.class == "TextButton" then
					table.insert(blocks, item)
				end
			end
			if touch then
				local small = math.min(width, height) <= 500
				local size = if small then 70 else 120
				table.insert(blocks, { name = "Lompat", x = width - (size * 1.5 - 10), y = if small then height - size - 20 else height - size * 1.75, w = size, h = size })
				-- Pangkal joystick
				local stick = 140 * math.min(1, height / 330)
				table.insert(blocks, { name = "Joystick", x = 0, y = height - stick, w = stick, h = stick })
			end
			assert(#blocks >= (if touch then 7 else 5), `{label}: hanya {#blocks} blok terbaca`)
			for i = 1, #blocks do
				local a = blocks[i]
				assert(a.x >= -1 and a.y >= -1 and a.x + a.w <= width + 1 and a.y + a.h <= height + 1, `{label}: {a.name} keluar layar`)
				for j = i + 1, #blocks do
					assert(not overlaps(a, blocks[j]), `{label}: {a.name} menimpa {blocks[j].name}`)
				end
			end
			for _, item in items do
				if item.class == "TextButton" and item.name == "Tombol" then
					assert(item.w >= 38 and item.h >= 30, `{label}: tombol terlalu kecil {item.w}x{item.h}`)
				end
			end
		end
		verify("tanam")
		engine:fire(player, "Plant", 1, "Dura")
		engine:run(0.6)
		data.Fertilizers.Mutasi = 2
		game.service("State").mark(player)
		engine:run(0.4)
		verify("rawat")
		local Panel = client.require(engine.clientRoot.UI.Panel)
		for _, panel in { "Shop", "Bag", "Codex", "Settings" } do
			Panel.open(panel)
			engine:run(0.5)
			local _, roots = Layout.compute(gui, { X = width, Y = height })
			assert(roots.Latar, panel .. " tidak tampil")
			for _, frame in gui.Latar:GetChildren() do
				if frame:IsA("GuiObject") and frame.Visible then
					equal(frame.Name, panel, "hanya satu panel terbuka")
				end
			end
		end
		Panel.close()
		engine:run(0.3)
		engine:check("panel")
	end)
end

test("client menggambar pohon sesuai data server dan membersihkannya saat pemilik pergi", function()
	local game = boot({})
	local engine, player = game.engine, game.join(1)
	engine.services.Players.LocalPlayer = player
	local client = engine:side()
	client.run(engine.clientRoot:FindFirstChild("Main"))
	engine:run(2)
	local neighbour = game.join(2, "Tetangga")
	local folder = engine.services.Workspace.PohonLokal
	game.standAt(player, 1)
	game.standAt(neighbour, 1)
	engine:fire(player, "Plant", 1, "Dura")
	engine:fire(neighbour, "Plant", 1, "Dura")
	engine:run(1)
	equal(#folder:GetChildren(), 2)
	game.ripen(player, 1, "Toxic")
	engine:run(1)
	engine:fire(player, "Harvest", 1)
	engine:run(3)
	engine:leave(neighbour)
	engine:run(2)
	equal(#folder:GetChildren(), 1)
	engine:check("pohon")
end)

print(`\n{passed} lulus, {#failed} gagal`)
if #failed > 0 then
	process.exit(1)
end
