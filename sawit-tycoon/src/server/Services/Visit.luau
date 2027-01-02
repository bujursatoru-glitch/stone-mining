--!strict
-- Acara Kunjungan: tamu kehormatan FIKTIF, Ibu Ratna Kencana (Pembina Koperasi Tani),
-- datang dengan mobil, disambut warga, berpidato, meninjau kebun, berfoto, lalu pulang.
-- Pemain yang ikut berfoto mendapat hadiah, sekali tiap kunjungan.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local World = require(Sawit.Config.World)
local Roster = require(Sawit.Config.Villagers)
local Formula = require(Sawit.Formula)
local Sky = require(Sawit.Sky)
local VehicleMath = require(Sawit.VehicleMath)
local VillageClock = require(Sawit.Village)

local DataService = require(script.Parent.DataService)
local Economy = require(script.Parent.Economy)
local Net = require(script.Parent.Net)
local Plot = require(script.Parent.Plot)
local Pose = require(script.Parent.Pose)
local Security = require(script.Parent.Security)
local State = require(script.Parent.State)
local VehicleModel = require(script.Parent.VehicleModel)
local Villagers = require(script.Parent.Villagers)

local Visit = {}
Visit.Phase = nil :: string?
Visit.Slot = 0 -- jadwal kunjungan terakhir yang sudah berjalan
Visit.Number = 0 -- nomor kunjungan yang sedang berjalan
local PHOTO_RANGE = 20
local STAGE = Vector3.new(0, 1.6, 48)
local ARRIVE = Vector3.new(0, 0, 4)
local rgb = Color3.fromRGB

local GUEST: Roster.Villager = {
	Id = "Ratna", Name = "Ibu Ratna Kencana", Job = "Pembina Koperasi Tani", Trait = "Ramah", Speed = 10, Likes = "Tenera",
	Home = Vector3.new(6, 0, 12), In = Vector3.new(6, 0, 12), Work = {},
	Outfit = { Skin = rgb(186, 134, 100), Shirt = rgb(226, 220, 206), Pants = rgb(94, 52, 46), Height = 1, Width = 1, Hat = "Kerudung", HatColor = rgb(206, 178, 120), Glasses = true, Sash = rgb(170, 36, 38) },
}

local SPEECH = {
	"Selamat {waktu}, warga Desa Suka Sawit!",
	"Saya datang membawa salam dari koperasi tani kita.",
	"Petani yang merawat pohonnya, merawat masa depan desanya.",
	"Jangan membuka hutan. Rawat lahan yang ada sampai hasilnya terbaik.",
	"Jual lewat timbangan yang jujur, dan simpan sebagian untuk anak cucu.",
	"Terima kasih. Sekarang, mari kita lihat kebunnya!",
}

local function announce(phase: string?)
	Visit.Phase = phase
	Workspace:SetAttribute("AcaraTahap", phase)
end

-- Warga membentuk setengah lingkaran penonton di depan panggung.
local function audience(actor: Villagers.Actor): Villagers.Activity?
	if Visit.Phase == "Datang" then
		local side = if actor.Index % 2 == 0 then 1 else -1
		return { At = Vector3.new(-10 + actor.Index * 2.2, 0, 11 + side), Look = Vector3.new(0, 0, -1), Do = "Berdiri", Key = "sambut" }
	elseif Visit.Phase == "Sambutan" or Visit.Phase == "Foto" then
		local row = math.floor((actor.Index - 1) / 5)
		return { At = Vector3.new(-7 + ((actor.Index - 1) % 5) * 3.5, 0, 37 - row * 4), Look = Vector3.new(0, 0, 1), Do = "Berdiri", Key = "pidato" }
	end
	return nil
end

-- Mobil rombongan bergerak di rel maya: hanya CFrame satu sasis yang dikirim jaringan.
local function drive(model: Model, from: Vector3, to: Vector3, seconds: number)
	local lift = Vector3.new(0, VehicleMath.rideHeight("Pikap"), 0)
	local look = (to - from).Unit
	local started = os.clock()
	while true do
		local t = math.min(1, (os.clock() - started) / seconds)
		local eased = 1 - (1 - t) ^ 2
		local position = from:Lerp(to, eased) + lift
		model:PivotTo(CFrame.lookAt(position, position + look))
		if t >= 1 then
			return
		end
		task.wait(1 / 20)
	end
end

local function goTo(guest: Villagers.Actor, target: Vector3, limit: number)
	Villagers.walk(guest, target)
	guest.Humanoid.WalkSpeed = guest.Def.Speed
	local deadline = os.clock() + limit
	while os.clock() < deadline do
		if Villagers.advance(guest, task.wait(0.2)) then
			break
		end
	end
	guest.Goal, guest.Path = nil, nil
	guest.Root.Anchored = true
	guest.Model:SetAttribute("Jalan", false)
end

local function gardenToVisit(): (Vector3, Player?)
	for _, player in Plot.owners() do
		local index = Plot.indexOf(player)
		if index then
			return World.gateCFrame(index).Position, player
		end
	end
	return World.gateCFrame(2).Position, nil
end

function Visit.run(slot: number)
	local car = VehicleModel.build("Pikap", CFrame.new(-222, 4, 4))
	car.Name = "MobilRombongan"
	for _, part in car:GetDescendants() do
		if part:IsA("BasePart") then
			part.CollisionGroup = "Kendaraan"
			if part.Name == "Kap" or part.Name == "Moncong" or part.Name == "Pintu" or part.Name == "Atap" or part.Name == "SisiBak" or part.Name == "PintuBak" then
				part.Color = rgb(26, 30, 38)
			end
		end
	end
	local body = car.PrimaryPart :: BasePart
	body.Anchored = true
	body.CanCollide = false
	car:SetAttribute("Jenis", "Pikap")
	car:SetAttribute("Pemilik", 0)
	game:GetService("CollectionService"):AddTag(car, "SawitKendaraan")
	car.Parent = Workspace

	announce("Datang")
	Villagers.override = audience
	drive(car, Vector3.new(-222, 0, 4), ARRIVE, 16)
	local guest = Villagers.spawn(GUEST, 0)
	if guest then
		guest.Model:PivotTo(CFrame.new(ARRIVE + Vector3.new(0, guest.Lift, 5.5)))
		Villagers.gesture(guest, "Sapa")
		Villagers.say(guest, "Terima kasih atas sambutannya!")
		task.wait(5)

		announce("Sambutan")
		goTo(guest, Vector3.new(-6, 0, 43), 14)
		guest.Model:PivotTo(CFrame.lookAt(STAGE + Vector3.new(0, guest.Lift, 0), STAGE + Vector3.new(0, guest.Lift, -1)))
		for _, line in SPEECH do
			local period = Sky.now().Period
			Villagers.say(guest, (string.gsub(line, "{waktu}", period)))
			Villagers.gesture(guest, "Bicara")
			task.wait(6)
		end

		announce("Kebun")
		local gate, owner = gardenToVisit()
		guest.Model:PivotTo(CFrame.new(Vector3.new(-6, guest.Lift, 42)))
		goTo(guest, gate, 26)
		if owner then
			Villagers.say(guest, `Ini kebun {owner.DisplayName}? Rapi sekali!`)
			Economy.addReputation(owner, 5)
		else
			Villagers.say(guest, "Lahan yang subur. Sayang kalau dibiarkan kosong.")
		end
		Villagers.gesture(guest, "Sapa")
		task.wait(5)
		goTo(guest, Vector3.new(0, 0, 41), 26)

		announce("Foto")
		guest.Model:PivotTo(CFrame.lookAt(Vector3.new(0, guest.Lift, 41), Vector3.new(0, guest.Lift, 20)))
		Villagers.say(guest, "Mari foto bersama! Ayo merapat ke panggung.")
		Villagers.gesture(guest, "Sapa")
		task.wait(36)

		announce("Pulang")
		Villagers.say(guest, "Sampai jumpa. Jaga kebun kalian!")
		goTo(guest, ARRIVE + Vector3.new(0, 0, 5.5), 16)
		guest.Model:Destroy()
	end
	drive(car, ARRIVE, Vector3.new(160, 0, 4), 14)
	car:Destroy()
	Villagers.override = nil
	announce(nil)
end

-- Hadiah foto: sekali tiap kunjungan, dicatat di data supaya masuk ulang tidak menggandakan.
local function photo(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	if Visit.Phase ~= "Foto" then
		Net.deny(player, "NoPhoto")
		return
	end
	if not Security.near(player, STAGE, PHOTO_RANGE) then
		Net.deny(player, "Far")
		return
	end
	if data.Stats.LastVisit == Visit.Number then
		Net.deny(player, "PhotoDone")
		return
	end
	data.Stats.LastVisit = Visit.Number
	local reward = Formula.reward(data.Level, 1.4)
	Economy.addMoney(player, reward)
	Economy.addReputation(player, 10)
	State.mark(player)
	Pose.play(player, "Sapa")
	Net.sendEvent(player, "Photo", { Reward = reward, Reputation = 10 })
end

function Visit.start()
	Net.listen("Photo", 1, 2, photo)
	task.spawn(function()
		while true do
			task.wait(1)
			local time = Workspace:GetServerTimeNow()
			local forced = Workspace:GetAttribute("AcaraPaksa") :: string?
			local event, left = VillageClock.current(time, forced)
			local slot = math.floor(time / VillageClock.SLOT)
			-- Mulai hanya bila acara baru saja dibuka, supaya urutannya utuh
			local fresh = forced ~= nil or left > VillageClock.Events.Kunjungan.Duration - 30
			if event and event.Id == "Kunjungan" and fresh and Visit.Slot ~= slot and #Players:GetPlayers() > 0 then
				Visit.Number = slot
				local ok, err = pcall(Visit.run, slot)
				if not ok then
					warn(`[Sawit] Kunjungan terhenti: {err}`)
					Villagers.override = nil
					announce(nil)
					for _, name in { "MobilRombongan" } do
						local rest = Workspace:FindFirstChild(name)
						if rest then
							rest:Destroy()
						end
					end
				end
				Visit.Slot = slot
				if forced then
					Workspace:SetAttribute("AcaraPaksa", nil)
				end
			end
		end
	end)
end

return Visit
