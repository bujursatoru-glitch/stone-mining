--!strict
-- Kecerdasan warga desa: mesin keadaan sederhana, dihitung di server.
--   Jalan -> Kerja -> (Ngobrol | Bicara | Berteduh | Menghindar | Acara | Tidur) -> ...
-- Jalur memakai PathfindingService dan dihitung satu per satu. Warga yang diam dijangkar,
-- jadi tidak memakan fisika. Animasi dan balon ucapan digambar client lewat Attribute:
--   Jalan (boolean), Kegiatan (string), Aksi ("Sapa:12"), Ucap ("3|teks"), Rasa (string)

local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Settings = require(Sawit.Config.Economy)
local Roster = require(Sawit.Config.Villagers)
local Seeds = require(Sawit.Config.Seeds)
local Ground = require(Sawit.Ground)
local Hash = require(Sawit.Hash)
local Formula = require(Sawit.Formula)
local Sky = require(Sawit.Sky)
local Village = require(Sawit.Village)

local DataService = require(script.Parent.DataService)
local Dialog = require(script.Parent.Dialog)
local Economy = require(script.Parent.Economy)
local Inventory = require(script.Parent.Inventory)
local Net = require(script.Parent.Net)
local NpcModel = require(script.Parent.NpcModel)
local Pose = require(script.Parent.Pose)
local Security = require(script.Parent.Security)
local Signals = require(script.Parent.Signals)
local State = require(script.Parent.State)
local Vehicles = require(script.Parent.Vehicles)

export type Activity = { At: Vector3, Look: Vector3, Do: string, Key: string }
export type Actor = {
	Def: Roster.Villager,
	Index: number,
	Model: Model,
	Humanoid: Humanoid,
	Root: BasePart,
	State: string,
	Activity: Activity?,
	Path: { Vector3 }?,
	Step: number,
	Goal: Vector3?,
	Computing: boolean,
	LastPosition: Vector3,
	StuckFor: number,
	Repaths: number,
	Until: number, -- batas waktu keadaan sementara
	Mood: number,
	Talker: Player?,
	Partner: Actor?,
	NextChat: number,
	NextWave: number,
	NextDodge: number,
	Lift: number, -- tinggi HumanoidRootPart di atas tanah
}

local FLAT = Vector3.new(1, 0, 1)
local BENCHES = { Vector3.new(28.6, 1.9, -29), Vector3.new(37.4, 1.9, -29), Vector3.new(28.6, 1.9, -33), Vector3.new(37.4, 1.9, -33) }
-- Tempat beratap untuk berteduh
local SHELTERS = { Vector3.new(33, 0, -30), Vector3.new(4, 0, -30), Vector3.new(27, 0, 31), Vector3.new(-28, 0, -27), Vector3.new(-30, 0, 34), Vector3.new(92, 0, 34) }
local SQUARE = Vector3.new(0, 0, 33)
local TALK_SECONDS = 40
local ORDER_COOLDOWN = 240
local MAX_ORDERS = 3

local Villagers = {}
local actors: { Actor } = {}
local folder: Folder
local rng = Random.new()
local talking: { [Player]: Actor } = {}
local chatted: { [Player]: { [string]: number } } = {}
local ordered: { [Player]: { [string]: number } } = {}
local computing = 0
local speech = 0
-- Diisi Visit: menentukan kegiatan khusus selama kunjungan tamu. nil = jadwal biasa.
Villagers.override = nil :: ((Actor) -> Activity?)?

local function flat(a: Vector3, b: Vector3): number
	return ((a - b) * FLAT).Magnitude
end

-- Ucapan dan perasaan ------------------------------------------------------------

function Villagers.say(actor: Actor, text: string)
	speech += 1
	actor.Model:SetAttribute("Ucap", speech .. "|" .. text)
end

function Villagers.gesture(actor: Actor, name: string)
	speech += 1
	actor.Model:SetAttribute("Aksi", name .. ":" .. speech)
end

local function feel(actor: Actor, change: number)
	actor.Mood = math.clamp(actor.Mood + change, -1, 1)
	local now = if actor.Mood > 0.45 then "Senang" elseif actor.Mood < -0.35 then "Kesal" else "Biasa"
	if actor.Model:GetAttribute("Rasa") ~= now then
		actor.Model:SetAttribute("Rasa", now)
	end
end

-- Gerak ---------------------------------------------------------------------------

local function stand(actor: Actor, position: Vector3, look: Vector3?)
	local facing = if look and (look * FLAT).Magnitude > 0.05 then (look * FLAT).Unit else actor.Root.CFrame.LookVector * FLAT
	if facing.Magnitude < 0.05 then
		facing = -Vector3.zAxis
	end
	local height = math.max(position.Y, Ground.height(position.X, position.Z))
	local spot = Vector3.new(position.X, height + actor.Lift, position.Z)
	actor.Root.Anchored = true
	actor.Model:PivotTo(CFrame.lookAt(spot, spot + facing.Unit))
	actor.Model:SetAttribute("Jalan", false)
end

function Villagers.face(actor: Actor, target: Vector3)
	local look = (target - actor.Root.Position) * FLAT
	if look.Magnitude > 0.5 then
		actor.Model:PivotTo(CFrame.lookAt(actor.Root.Position, actor.Root.Position + look))
	end
end

local function computePath(actor: Actor, goal: Vector3)
	actor.Computing = true
	task.spawn(function()
		-- Paling banyak dua jalur dihitung bersamaan di seluruh desa
		while computing >= 2 do
			task.wait(0.1)
		end
		computing += 1
		local points: { Vector3 } = {}
		local path = PathfindingService:CreatePath({ AgentRadius = 1.8, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 10 })
		local from = actor.Root.Position
		local ok = pcall(function()
			path:ComputeAsync(from, goal)
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			for index, waypoint in path:GetWaypoints() do
				if index > 1 then
					table.insert(points, waypoint.Position)
				end
			end
		end
		computing -= 1
		actor.Computing = false
		if #points == 0 then
			points = { goal } -- tanpa jalur: coba jalan lurus, penjaga macet mengurus sisanya
		end
		if actor.Goal == goal then
			actor.Path, actor.Step = points, 1
		end
	end)
end

function Villagers.walk(actor: Actor, goal: Vector3)
	actor.Goal = goal
	actor.Path = nil
	actor.StuckFor, actor.Repaths = 0, 0
	actor.LastPosition = actor.Root.Position
	actor.Root.Anchored = false
	pcall(function()
		actor.Root:SetNetworkOwner(nil) -- server yang memegang, supaya tidak tersendat antar pemain
	end)
	computePath(actor, goal)
end

-- Satu langkah jalan. true = sampai.
function Villagers.advance(actor: Actor, dt: number): boolean
	local goal = actor.Goal
	if not goal then
		return true
	end
	local position = actor.Root.Position
	local path = actor.Path
	if flat(position, goal) < 2.2 then
		actor.Goal, actor.Path = nil, nil
		actor.Model:SetAttribute("Jalan", false)
		return true
	elseif not path then
		return false
	end
	while path[actor.Step] and actor.Step < #path and flat(position, path[actor.Step]) < 3 do
		actor.Step += 1
	end
	actor.Humanoid:MoveTo(path[actor.Step] or goal)
	if not actor.Model:GetAttribute("Jalan") then
		actor.Model:SetAttribute("Jalan", true)
	end
	-- Macet: hitung ulang dua kali, lalu pindahkan langsung bila tidak ada pemain di dekatnya
	actor.StuckFor += dt
	if actor.StuckFor >= 2 then
		if flat(position, actor.LastPosition) < 2 then
			actor.Repaths += 1
			local watched = false
			for _, player in Players:GetPlayers() do
				local at = Security.position(player)
				if at and flat(at, position) < 70 then
					watched = true
				end
			end
			if actor.Repaths >= 6 or (actor.Repaths >= 3 and not watched) then
				stand(actor, goal)
				actor.Goal, actor.Path = nil, nil
				return true
			elseif not actor.Computing then
				actor.Humanoid.Jump = true
				actor.Path = nil
				computePath(actor, goal)
			end
		else
			actor.Repaths = 0
		end
		actor.StuckFor = 0
		actor.LastPosition = position
	end
	return false
end

-- Jadwal --------------------------------------------------------------------------

local function spotActivity(spot: Roster.Spot, key: string): Activity
	return { At = spot.At, Look = spot.Look, Do = spot.Do, Key = key }
end

-- Lingkaran orang menghadap satu titik.
function Villagers.circle(actor: Actor, center: Vector3, radius: number, key: string, activity: string): Activity
	local angle = (actor.Index - 1) / #Roster * math.pi * 2
	local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
	return { At = center + out * radius, Look = -out, Do = activity, Key = key }
end

function Villagers.schedule(actor: Actor, now: Sky.Now, event: Village.Event?): Activity
	local def = actor.Def
	-- Jam tiap orang bergeser sedikit supaya tidak bergerak serempak
	local clock = (now.Clock + (Hash.unit(actor.Index, 5) - 0.5) * 0.7) % 24
	if clock >= 20.5 or clock < 5.3 then
		return { At = def.Home, Look = Vector3.zAxis, Do = "Tidur", Key = "tidur" }
	end
	if event and event.Id == "GotongRoyong" and now.Rain < 0.3 then
		local side = if actor.Index % 2 == 0 then 1 else -1
		return { At = Vector3.new(-44 + actor.Index * 9, 0, side * 11.5), Look = Vector3.new(0, 0, -side), Do = if actor.Index % 3 == 0 then "Mencangkul" else "Menyapu", Key = "gotong" }
	elseif event and event.Id == "PasarRaya" then
		return { At = Vector3.new(14 + (actor.Index % 5) * 2.6, 0, 20 + math.floor(actor.Index / 5) * 4), Look = Vector3.new(0.4, 0, 1), Do = if actor.Index % 2 == 0 then "Melayani" else "Berdiri", Key = "pasar" }
	end
	if clock < 7 then
		return { At = def.Home, Look = Vector3.new(0, 0, if def.Home.Z < 0 then 1 else -1), Do = "Menyapu", Key = "pagi" }
	elseif clock >= 11.7 and clock < 13 and def.Id ~= "Siti" then
		local bench = BENCHES[actor.Index % #BENCHES + 1]
		if actor.Index <= #BENCHES + 1 then
			return { At = bench, Look = Vector3.new(0, 0, if bench.Z < -31 then 1 else -1), Do = "Duduk", Key = "makan" }
		end
		return { At = Vector3.new(22 + actor.Index * 1.6, 0, -24.5), Look = Vector3.new(0, 0, -1), Do = "Berdiri", Key = "makan" }
	elseif clock >= 16.6 and clock < 18.8 then
		return Villagers.circle(actor, SQUARE, 7, "sore", "Berdiri")
	elseif clock >= 18.8 then
		if actor.Index % 3 == 0 then
			local bench = BENCHES[actor.Index % #BENCHES + 1]
			return { At = bench, Look = Vector3.new(0, 0, if bench.Z < -31 then 1 else -1), Do = "Duduk", Key = "kopi" }
		end
		return { At = def.Home, Look = Vector3.new(0, 0, if def.Home.Z < 0 then 1 else -1), Do = "Berdiri", Key = "malam" }
	end
	-- Jam kerja: berpindah di antara titik kerja tiap seperempat jam desa
	local turn = (math.floor(clock * 2.2) + actor.Index) % #def.Work + 1
	return spotActivity(def.Work[turn], "kerja" .. turn)
end

-- Mulai kegiatan di tempatnya.
local function settle(actor: Actor)
	local activity = actor.Activity
	if not activity then
		return
	end
	actor.State = if activity.Do == "Tidur" then "Tidur" else "Kerja"
	if activity.Do == "Tidur" then
		stand(actor, actor.Def.In) -- masuk rumah
		actor.Model:SetAttribute("Rasa", "Tidur")
	elseif activity.Do == "Duduk" then
		stand(actor, activity.At - Vector3.new(0, 1.2, 0), activity.Look)
		actor.Root.CFrame = CFrame.lookAt(activity.At + Vector3.new(0, 0.9, 0), activity.At + Vector3.new(0, 0.9, 0) + activity.Look)
	else
		stand(actor, activity.At, activity.Look)
	end
	actor.Model:SetAttribute("Kegiatan", activity.Do)
	NpcModel.hold(actor.Model, activity.Do)
end

local function begin(actor: Actor, activity: Activity, state: string?)
	if actor.State == "Tidur" then
		stand(actor, actor.Def.Home) -- keluar rumah dulu
		feel(actor, 0.3)
	elseif actor.Activity and actor.Activity.Do == "Duduk" and actor.State == "Kerja" then
		stand(actor, actor.Root.Position * FLAT + actor.Root.CFrame.LookVector * -2)
	end
	actor.Activity = activity
	actor.State = state or "Jalan"
	actor.Model:SetAttribute("Kegiatan", "Berdiri")
	if activity.Do ~= "Mengangkat" then
		NpcModel.hold(actor.Model, nil)
	end
	actor.Humanoid.WalkSpeed = actor.Def.Speed * (if state == "Berteduh" then 1.7 elseif actor.Mood < -0.35 then 0.85 else 1)
	Villagers.walk(actor, activity.At)
end

-- Reaksi --------------------------------------------------------------------------

local function nearestPlayer(actor: Actor): (Player?, number)
	local best, distance = nil :: Player?, math.huge
	for _, player in Players:GetPlayers() do
		local at = Security.position(player)
		if at then
			local gap = flat(at, actor.Root.Position)
			if gap < distance then
				best, distance = player, gap
			end
		end
	end
	return best, distance
end

-- Kendaraan yang melaju ke arah warga membuatnya melompat ke samping.
local function dodge(actor: Actor, clock: number): boolean
	if clock < actor.NextDodge then
		return false
	end
	for _, entry in Vehicles.list() do
		if not entry.Seat.Occupant then
			continue
		end
		local velocity = entry.Body.AssemblyLinearVelocity * FLAT
		local offset = (actor.Root.Position - entry.Body.Position) * FLAT
		if velocity.Magnitude < 10 or offset.Magnitude > 30 then
			continue
		end
		local along = offset:Dot(velocity.Unit)
		local side = offset - velocity.Unit * along
		if along > 0 and side.Magnitude < 6 then
			local away = if side.Magnitude > 0.3 then side.Unit else velocity.Unit:Cross(Vector3.yAxis)
			actor.NextDodge = clock + 6
			actor.State, actor.Until = "Menghindar", clock + 2.2
			actor.Goal, actor.Path = nil, nil
			actor.Root.Anchored = false
			actor.Humanoid.WalkSpeed = 20
			actor.Humanoid:MoveTo(actor.Root.Position + away * 9)
			actor.Model:SetAttribute("Jalan", true)
			Villagers.say(actor, Dialog.shout("Mobil"))
			feel(actor, -0.45)
			return true
		end
	end
	return false
end

local function startChat(a: Actor, clock: number)
	for _, b in actors do
		if b ~= a and b.State == "Kerja" and clock >= b.NextChat and flat(a.Root.Position, b.Root.Position) < 9 then
			if a.Activity and b.Activity and a.Activity.Do ~= "Tidur" then
				a.State, b.State = "Ngobrol", "Ngobrol"
				a.Partner, b.Partner = b, a
				a.Until, b.Until = clock + 12, clock + 12
				if a.Activity.Do ~= "Duduk" then
					Villagers.face(a, b.Root.Position)
				end
				if b.Activity.Do ~= "Duduk" then
					Villagers.face(b, a.Root.Position)
				end
				task.spawn(function()
					for index, line in Dialog.chat() do
						local speaker = if index % 2 == 1 then a else b
						if speaker.State ~= "Ngobrol" then
							return
						end
						Villagers.say(speaker, line)
						Villagers.gesture(speaker, "Bicara")
						task.wait(3.6)
					end
				end)
				feel(a, 0.15)
				feel(b, 0.15)
				return
			end
		end
	end
end

local function resume(actor: Actor)
	actor.Partner = nil
	actor.Talker = nil
	if actor.Activity then
		begin(actor, actor.Activity)
	end
end

local function sheltered(position: Vector3): boolean
	for _, spot in SHELTERS do
		if flat(position, spot) < 7 then
			return true
		end
	end
	return false
end

local function think(actor: Actor, clock: number, now: Sky.Now, event: Village.Event?)
	local state = actor.State
	if state == "Bicara" then
		local player = actor.Talker
		if not player or clock >= actor.Until or not Security.near(player, actor.Root.Position, Settings.TalkRange + 4) then
			Villagers.endTalk(actor)
		end
		return
	elseif state == "Menghindar" or state == "Ngobrol" then
		if clock >= actor.Until then
			actor.NextChat = clock + rng:NextNumber(25, 60)
			resume(actor)
		end
		return
	elseif state == "Jalan" or state == "Berteduh" then
		return -- bergerak di putaran cepat
	end

	local override = Villagers.override
	local wanted = (override and override(actor)) or Villagers.schedule(actor, now, event)
	-- Hujan: cari atap terdekat, kecuali sedang di rumah
	if now.Rain > 0.3 and wanted.Do ~= "Tidur" and wanted.Do ~= "Duduk" and not sheltered(wanted.At) then
		local best, distance = wanted.At, math.huge
		for _, spot in SHELTERS do
			local gap = flat(actor.Root.Position, spot)
			if gap < distance then
				best, distance = spot, gap
			end
		end
		wanted = { At = best + Vector3.new((actor.Index % 3 - 1) * 2.4, 0, math.floor(actor.Index / 3) * 1.6), Look = -Vector3.zAxis, Do = "Berdiri", Key = "teduh" }
	end
	local current = actor.Activity
	if not current or current.Key ~= wanted.Key then
		if wanted.Key == "teduh" then
			Villagers.say(actor, Dialog.shout("Hujan"))
			feel(actor, -0.1)
			begin(actor, wanted, "Berteduh")
		else
			begin(actor, wanted)
		end
		return
	end
	if state ~= "Kerja" then
		return
	end

	-- Suasana hati kembali tenang perlahan
	feel(actor, -actor.Mood * 0.01)
	local player, distance = nearestPlayer(actor)
	if player and distance < 10 and clock >= actor.NextWave then
		actor.NextWave = clock + rng:NextNumber(40, 80)
		if current.Do ~= "Duduk" then
			Villagers.face(actor, Security.position(player) :: Vector3)
		end
		Villagers.gesture(actor, "Sapa")
		Villagers.say(actor, Dialog.shout("Sapa", player.DisplayName))
	elseif clock >= actor.NextChat then
		actor.NextChat = clock + rng:NextNumber(18, 45)
		startChat(actor, clock)
	end
end

-- Percakapan dengan pemain ------------------------------------------------------------

function Villagers.endTalk(actor: Actor)
	local player = actor.Talker
	if player then
		talking[player] = nil
		Net.sendEvent(player, "DialogEnd", { Npc = actor.Def.Id })
	end
	resume(actor)
end

local function haveBunches(data: any, seedId: string): number
	local total = 0
	for key, amount in data.Bag do
		local seed = Formula.parseBagKey(key)
		if seed == seedId then
			total += amount
		end
	end
	return total
end

local function friendship(player: Player, actor: Actor, amount: number)
	local data = DataService.get(player)
	if not data then
		return
	end
	local id = actor.Def.Id
	local before = data.Friends[id] or 0
	data.Friends[id] = math.min(1000, before + amount)
	State.mark(player)
	-- Hadiah sekali jalan saat menjadi teman dan sahabat
	for _, goal in { 5, 15 } do
		if before < goal and data.Friends[id] >= goal then
			local seedId = if goal == 15 then actor.Def.Likes else "Dura"
			local count = if goal == 15 then 2 else 3
			Inventory.addSeeds(player, seedId, count)
			Inventory.addFertilizers(player, "Kompos", count)
			Economy.addReputation(player, goal)
			Net.sendEvent(player, "Friend", { Npc = id, Rank = goal, Seed = seedId, Amount = count })
		end
	end
end

local function newOrder(data: any, actor: Actor): any
	local seedId = "Dura"
	local options = {}
	for _, id in Formula.SeedOrder do
		if Seeds[id].UnlockLevel <= data.Level then
			table.insert(options, id)
		end
	end
	if #options > 0 then
		-- Warga lebih sering meminta kesukaannya
		seedId = if table.find(options, actor.Def.Likes) and rng:NextNumber() < 0.6 then actor.Def.Likes else options[rng:NextInteger(1, #options)]
	end
	local capacity = Formula.upgradeLevel("Tas", data.Upgrades.Tas).Capacity or 12
	local amount = math.clamp(rng:NextInteger(4, 7) + math.floor(data.Level / 2), 4, math.min(60, capacity))
	return {
		Seed = seedId,
		Amount = amount,
		Reward = math.floor((Seeds[seedId].ValuePerTbs * amount * 1.6 + Formula.reward(data.Level, 0.25)) / 500) * 500,
		Reputation = 4,
	}
end

local function sendDialog(player: Player, actor: Actor, text: string)
	local data = DataService.get(player)
	if not data then
		return
	end
	local id = actor.Def.Id
	local options = {}
	local order = data.Orders[id]
	if order then
		if haveBunches(data, order.Seed) >= order.Amount then
			table.insert(options, "Antar")
		else
			table.insert(options, "Batalkan")
		end
	else
		table.insert(options, "Pesanan")
	end
	table.insert(options, "Kabar")
	table.insert(options, "Saran")
	table.insert(options, "Selesai")
	actor.Until = os.clock() + TALK_SECONDS
	Villagers.say(actor, text)
	Villagers.gesture(actor, "Bicara")
	Net.sendEvent(player, "Dialog", {
		Npc = id,
		Text = text,
		Options = options,
		Mood = actor.Model:GetAttribute("Rasa"),
		Friend = data.Friends[id] or 0,
		Order = order,
	})
end

function Villagers.find(id: any): Actor?
	for _, actor in actors do
		if actor.Def.Id == id then
			return actor
		end
	end
	return nil
end

local function talk(player: Player, npcId: any)
	local data = DataService.get(player)
	local actor = Villagers.find(npcId)
	if not data or not actor or actor.State == "Tidur" then
		return
	end
	if not Security.near(player, actor.Root.Position, Settings.TalkRange) then
		Net.deny(player, "Far")
		return
	end
	if actor.Talker and actor.Talker ~= player then
		Net.deny(player, "NpcBusy", { name = actor.Def.Name })
		return
	end
	local old = talking[player]
	if old and old ~= actor then
		Villagers.endTalk(old)
	end
	actor.Goal, actor.Path = nil, nil
	actor.State, actor.Talker = "Bicara", player
	actor.Root.Anchored = true
	actor.Model:SetAttribute("Jalan", false)
	talking[player] = actor
	local at = Security.position(player)
	if at and not (actor.Activity and actor.Activity.Do == "Duduk") then
		Villagers.face(actor, at)
	end
	Pose.play(player, "Bicara")
	sendDialog(player, actor, Dialog.greet({ Player = player, Data = data, Villager = actor.Def, Mood = actor.Mood }))

	-- Mengobrol menambah keakraban, paling sering sekali tiap 3 menit per warga
	chatted[player] = chatted[player] or {}
	local clock = os.clock()
	if clock >= (chatted[player][npcId] or 0) then
		chatted[player][npcId] = clock + 180
		friendship(player, actor, 1)
		feel(actor, 0.25)
		Signals.fire("Talk", player)
	end
end

local function choose(player: Player, choice: any)
	local actor = talking[player]
	local data = DataService.get(player)
	if not actor or not data or type(choice) ~= "string" then
		return
	end
	local context = { Player = player, Data = data, Villager = actor.Def, Mood = actor.Mood }
	local id = actor.Def.Id
	local order = data.Orders[id]
	if choice == "Kabar" then
		sendDialog(player, actor, Dialog.news(context))
	elseif choice == "Saran" then
		sendDialog(player, actor, Dialog.advice(context))
	elseif choice == "Pesanan" and not order then
		ordered[player] = ordered[player] or {}
		local count = 0
		for _ in data.Orders do
			count += 1
		end
		if count >= MAX_ORDERS then
			sendDialog(player, actor, "Pesanan yang kamu pegang sudah banyak. Selesaikan dulu, baru ambil punyaku.")
		elseif os.clock() < (ordered[player][id] or 0) then
			sendDialog(player, actor, "Yang tadi saja belum habis. Nanti kemari lagi, ya.")
		else
			order = newOrder(data, actor)
			data.Orders[id] = order
			State.mark(player)
			sendDialog(player, actor, Dialog.offer(context, order))
		end
	elseif choice == "Batalkan" and order then
		data.Orders[id] = nil
		ordered[player] = ordered[player] or {}
		ordered[player][id] = os.clock() + 60
		State.mark(player)
		sendDialog(player, actor, "Tidak apa-apa, lain kali saja.")
	elseif choice == "Antar" and order then
		if not Inventory.takeBunches(player, order.Seed, order.Amount) then
			sendDialog(player, actor, Dialog.waiting(order, haveBunches(data, order.Seed)))
			return
		end
		data.Orders[id] = nil
		ordered[player] = ordered[player] or {}
		ordered[player][id] = os.clock() + ORDER_COOLDOWN
		Economy.addMoney(player, order.Reward)
		Economy.addReputation(player, order.Reputation)
		Economy.addXp(player, 3 + data.Level)
		friendship(player, actor, 3)
		feel(actor, 0.5)
		Net.sendEvent(player, "OrderDone", { Npc = id, Reward = order.Reward, Reputation = order.Reputation })
		Signals.fire("Order", player, 1)
		sendDialog(player, actor, Dialog.thanks(context))
	elseif choice == "Selesai" then
		Villagers.say(actor, Dialog.bye(actor.Def.Trait))
		Villagers.endTalk(actor)
	end
end

-- Siklus hidup ---------------------------------------------------------------------

function Villagers.spawn(def: Roster.Villager, index: number): Actor?
	local model = NpcModel.build("Warga_" .. def.Id, def.Outfit)
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not model or not humanoid or not root or not root:IsA("BasePart") then
		return nil
	end
	model:SetAttribute("Npc", def.Id)
	model:SetAttribute("Rasa", "Biasa")
	model:SetAttribute("Kegiatan", "Berdiri")
	model:SetAttribute("Jalan", false)
	local actor: Actor = {
		Def = def, Index = index, Model = model, Humanoid = humanoid, Root = root,
		State = "Kerja", Activity = nil, Path = nil, Step = 1, Goal = nil, Computing = false,
		LastPosition = def.Home, StuckFor = 0, Repaths = 0, Until = 0, Mood = rng:NextNumber(-0.1, 0.5),
		Talker = nil, Partner = nil, NextChat = os.clock() + rng:NextNumber(5, 20), NextWave = 0, NextDodge = 0,
		Lift = root.Size.Y / 2 + humanoid.HipHeight,
	}
	stand(actor, def.Home)
	model.Parent = folder
	game:GetService("CollectionService"):AddTag(model, "SawitWarga")
	return actor
end

function Villagers.start()
	folder = Instance.new("Folder")
	folder.Name = "Warga"
	folder.Parent = Workspace

	Net.listen("Talk", 2, 4, talk)
	Net.listen("Choose", 3, 5, choose)

	task.spawn(function()
		for index, def in Roster do
			local actor = Villagers.spawn(def, index)
			if actor then
				table.insert(actors, actor)
			else
				warn(`[Sawit] Warga {def.Name} gagal dibuat`)
			end
			task.wait(0.1)
		end
		-- Putaran cepat (0,2 dtk) hanya untuk yang berjalan; berpikir dicicil bergiliran,
		-- jadi tiap warga berpikir kira-kira sekali tiap 0,8 detik.
		local turn = 0
		local reported: { [string]: boolean } = {}
		while true do
			local dt = task.wait(0.2)
			local clock = os.clock()
			local now = Sky.now()
			local event = Village.current(workspace:GetServerTimeNow(), workspace:GetAttribute("AcaraPaksa") :: string?)
			turn += 1
			for index, actor in actors do
				local ok, err = pcall(function()
					if actor.State ~= "Tidur" and actor.State ~= "Menghindar" and actor.State ~= "Bicara" then
						dodge(actor, clock)
					end
					if actor.State == "Jalan" or actor.State == "Berteduh" then
						if Villagers.advance(actor, dt) then
							settle(actor)
						end
					end
					if (turn + index) % 4 == 0 then
						think(actor, clock, now, event)
					end
				end)
				if not ok and not reported[tostring(err)] then
					reported[tostring(err)] = true -- galat yang sama cukup dilaporkan sekali
					warn(`[Sawit] Warga {actor.Def.Name}: {err}`)
				end
			end
		end
	end)
end

function Villagers.forget(player: Player)
	local actor = talking[player]
	if actor then
		talking[player] = nil
		resume(actor)
	end
	chatted[player] = nil
	ordered[player] = nil
end

return Villagers
