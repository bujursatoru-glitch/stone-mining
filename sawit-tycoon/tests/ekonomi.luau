-- Simulasi keseimbangan: robot bermain lewat RemoteEvent server yang asli, dengan waktu
-- jalan kaki dan jeda manusia. Pakai: lune run tests/ekonomi.luau [jam] [jumlah robot]
local process = require("@lune/process")
local Engine = require("./engine")

local hours = tonumber(process.args[1]) or 4
local bots = tonumber(process.args[2]) or 3

local function clock(seconds)
	return string.format("%d:%02d:%02d", seconds // 3600, seconds % 3600 // 60, seconds % 60)
end

local results = {}
for bot = 1, bots do
	local engine = Engine.new({ seed = bot * 7919 })
	engine:mount(".")
	local side = engine:side()
	side.run(engine.serverRoot:FindFirstChild("Main"))
	engine:run(0.5)
	local Services, Sawit = engine.serverRoot.Services, engine.services.ReplicatedStorage.Sawit
	local Formula, World = side.require(Sawit.Formula), side.require(Sawit.Config.World)
	local Seeds = side.require(Sawit.Config.Seeds)
	local Economy = side.require(Sawit.Config.Economy)
	local player = engine:join(bot)
	engine:run(2)
	local data = side.require(Services.DataService).get(player)
	local started = engine.clock
	local function now()
		return engine.clock - started
	end
	local marks, order = {}, {}
	local function mark(name)
		if not marks[name] then
			marks[name] = now()
			table.insert(order, { name, now(), data.Level })
		end
	end
	local function act(wait, ...)
		engine:fire(player, ...)
		engine:run(wait, 0.25)
	end
	local function goto_(position, seconds)
		engine:run(seconds, 0.25)
		engine:moveTo(player, position)
	end
	local idle = 0
	engine:run(6) -- membaca petunjuk pertama
	while now() < hours * 3600 do
		local tool = Formula.upgradeLevel("Alat", data.Upgrades.Alat)
		local spots = Formula.upgradeLevel("Lahan", data.Upgrades.Lahan).Spots
		local capacity = Formula.upgradeLevel("Tas", data.Upgrades.Tas).Capacity
		-- Bibit terbaik yang sudah terbuka
		local best = "Dura"
		for _, id in Formula.SeedOrder do
			if data.Level >= Seeds[id].UnlockLevel then
				best = id
			end
		end
		local did = false
		local thirsty = 0
		for spot = 1, spots do
			local tree = data.Trees[tostring(spot)]
			local function stand()
				goto_(World.spotCFrame(1, spot).Position, 0.6)
			end
			if tree and tree.Health < 65 then
				thirsty += 1
				stand()
				act(Economy.WaterCooldown + 0.1, "Water")
			end
			if tree and tree.MutationId and Formula.bagCount(data.Bag) < capacity then
				stand()
				act(tool.HarvestSeconds + 0.15, "Harvest", spot)
				mark("Panen pertama")
				did = true
			elseif tree and not tree.MutationId and Seeds[tree.SeedType].Order < Seeds[best].Order and (data.Seeds[best] or 0) > 0 then
				stand()
				act(0.5, "Cut", spot)
				act(0.5, "Plant", spot, best)
				did = true
			elseif not tree then
				for index = #Formula.SeedOrder, 1, -1 do
					local id = Formula.SeedOrder[index]
					if (data.Seeds[id] or 0) > 0 then
						stand()
						act(0.6, "Plant", spot, id)
						did = true
						break
					end
				end
			end
		end
		local count = Formula.bagCount(data.Bag)
		if count > 0 and (count >= capacity * 0.75 or not did) then
			goto_(World.SellPosition, 7)
			act(1.5, "Sell")
			mark("Jual pertama")
			-- Belanja: isi petak kosong, lalu upgrade termurah, lalu ganti ke bibit lebih baik
			local function trees(filter)
				local n = 0
				for _, tree in data.Trees do
					n += if filter(tree) then 1 else 0
				end
				return n
			end
			local held = 0
			for _, amount in data.Seeds do
				held += amount
			end
			local empty = spots - trees(function()
				return true
			end) - held
			for _ = 1, math.max(0, empty) do
				local id = if data.Money >= Seeds[best].Price then best else "Dura"
				if data.Money >= Seeds[id].Price then
					act(0.4, "BuySeed", id, 1)
				end
			end
			for _ = 1, 3 do
				local cheapest, price
				for _, id in { "Tas", "Alat", "Lahan" } do
					local nextLevel = Formula.nextUpgrade(id, data.Upgrades[id])
					if nextLevel and nextLevel.RequiredLevel <= data.Level and (not price or nextLevel.Price < price) then
						cheapest, price = id, nextLevel.Price
					end
				end
				if cheapest and data.Money >= price then
					act(1, "BuyUpgrade", cheapest)
					mark("Upgrade pertama")
					mark(`{cheapest} Lv{data.Upgrades[cheapest]}`)
				end
			end
			local old = trees(function(tree)
				return Seeds[tree.SeedType].Order < Seeds[best].Order
			end) - (data.Seeds[best] or 0)
			local buy = math.min(old, math.floor(data.Money * 0.6 / Seeds[best].Price), 50)
			if best ~= "Dura" and buy > 0 then
				act(0.5, "BuySeed", best, buy)
				mark("Bibit " .. best)
			end
			goto_(World.spotCFrame(1, 3).Position, 7)
			did = true
		end
		for _, level in { 2, 3, 5, 10, 12, 15, 20, 25 } do
			if data.Level >= level then
				mark("Level " .. level)
			end
		end
		for id in data.Codex do
			mark("Codex " .. id)
		end
		if data.TutorialStep > 6 then
			mark("Tutorial selesai")
		end
		local mins = math.floor(now() / 1800)
		if mins > 0 and not marks[mins] then
			marks[mins] = true
			mark(`-- {mins * 30} menit: total Rp {data.Stats.Earned}, Alat/Tas/Lahan {data.Upgrades.Alat}/{data.Upgrades.Tas}/{data.Upgrades.Lahan}`)
		end
		if not did then
			idle += 1
			engine:run(1, 0.25)
		end
	end
	engine:check("ekonomi")
	table.insert(results, { marks = marks, order = order, idle = idle })
	if bot == 1 then
		for _, entry in order do
			print(string.format("%s  Lv%-3d %s", clock(entry[2]), entry[3], entry[1]))
		end
		print(string.format("Menunggu tanpa kerjaan: %d%% waktu", idle / (hours * 36)))
	end
end

print("\nPerbandingan antar robot (keberuntungan berbeda)")
for _, name in { "Panen pertama", "Jual pertama", "Upgrade pertama", "Tutorial selesai", "Level 5", "Level 10", "Level 20", "Alat Lv7", "Tas Lv7", "Lahan Lv7", "Codex Toxic" } do
	local row = {}
	for _, result in results do
		table.insert(row, if result.marks[name] then clock(result.marks[name]) else "-")
	end
	print(string.format("%-18s %s", name, table.concat(row, "  ")))
end
