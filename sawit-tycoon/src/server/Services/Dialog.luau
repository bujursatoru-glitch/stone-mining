--!strict
-- Kalimat warga. Dipilih dari sifat, suasana hati, keakraban, cuaca, jam, dan acara,
-- jadi orang yang sama berbicara berbeda di keadaan berbeda.

local Sawit = game:GetService("ReplicatedStorage"):WaitForChild("Sawit")
local Economy = require(Sawit.Config.Economy)
local Formula = require(Sawit.Formula)
local Format = require(Sawit.Format)
local Market = require(Sawit.Market)
local Sky = require(Sawit.Sky)
local Strings = require(Sawit.Strings)
local Village = require(Sawit.Village)
local Villagers = require(Sawit.Config.Villagers)

local Dialog = {}
local rng = Random.new()

local function pick(list: { string }): string
	return list[rng:NextInteger(1, #list)]
end

local GREET: { [string]: { string } } = {
	Ramah = { "Halo {nama}! Senang lihat kamu.", "Eh, {nama}. Mari, mari, ada yang bisa kubantu?" },
	Ceria = { "{nama}! Wah, pas sekali kamu datang!", "Hai {nama}! Semangat terus ya!" },
	Pendiam = { "Oh... {nama}.", "Hm. Selamat {waktu}, {nama}." },
	Galak = { "Ya, {nama}? Jangan lama-lama, kerjaan masih banyak.", "{nama}. Kebunmu sudah dirawat belum?" },
	Jenaka = { "Waduh, juragan {nama} datang! Karpet merah mana, karpet merah?", "{nama}! Sawit apa yang paling sopan? Sawit-un!" },
	Bijak = { "Selamat {waktu}, {nama}. Pohon yang dirawat tidak pernah ingkar.", "Duduklah sebentar, {nama}. Tergesa-gesa bikin tandan jatuh." },
}
local FRIEND = { "Nah ini dia sahabatku, {nama}!", "{nama}, rumahku selalu terbuka untukmu." }
local STRANGER = { "Kamu petani baru itu ya? {nama}, betul?", "Belum pernah lihat kamu sedekat ini. {nama}, kan?" }

local WEATHER: { [string]: { string } } = {
	Cerah = { "Cerah begini enaknya panen.", "Panasnya lumayan, jangan lupa siram pohon." },
	Berawan = { "Adem ya, langitnya berawan.", "Cuaca begini enak buat kerja." },
	Mendung = { "Mendung. Sebentar lagi hujan kayaknya.", "Angkat jemuran, mendungnya tebal." },
	HujanRingan = { "Gerimis, lumayan kebun tersiram gratis.", "Berteduh dulu, nanti masuk angin." },
	HujanDeras = { "Hujannya deras sekali! Jalan pasti licin.", "Hati-hati bawa kendaraan, licin!" },
	Kabut = { "Kabutnya tebal pagi ini.", "Pelan-pelan saja, jalan tidak kelihatan." },
}
local MOOD_BAD = { "Hari ini rasanya berat, maaf ya.", "Aku lagi kesal. Tadi hampir keserempet kendaraan." }
local MOOD_GOOD = { "Hatiku lagi senang hari ini!", "Rasanya semua berjalan lancar." }

-- Obrolan singkat antar warga: A dan B bergantian.
local CHATS: { { string } } = {
	{ "Tandan di kebunku mulai merah.", "Wah, sebentar lagi panen besar dong!", "Doakan harganya bagus." },
	{ "Semalam dengar suara babi hutan?", "Dengar! Pagarku sampai kupaku lagi.", "Nanti ronda bareng saja." },
	{ "Kopi di warung Bu Siti makin enak.", "Rahasianya air sungai katanya.", "Ah, kamu percaya saja." },
	{ "Pupuk makin mahal ya.", "Makanya pelepah tua jangan dibakar, jadikan kompos.", "Benar juga." },
	{ "Anakku minta motor.", "Suruh bantu panen dulu setahun!", "Ha ha, setuju." },
	{ "Jembatan sudah dicek?", "Sudah, aman untuk truk sekalipun.", "Syukurlah, pabrik jadi dekat." },
	{ "Petani baru itu rajin ya.", "Iya, tiap hari kebunnya disiram.", "Desa kita jadi ramai lagi." },
}
local RAIN_SHOUT = { "Hujan! Berteduh!", "Aduh, kehujanan!", "Lari, lari!" }
local CAR_SHOUT = { "Awas! Pelan-pelan!", "Hei, lihat jalan!", "Astaga, hampir saja!" }
local WAVE = { "Halo {nama}!", "Pagi, {nama}!", "Mau ke kebun, {nama}?" }

local function fill(text: string, name: string, period: string?): string
	return (string.gsub((string.gsub(text, "{nama}", name)), "{waktu}", period or "siang"))
end

export type Context = { Player: Player, Data: any, Villager: Villagers.Villager, Mood: number }

function Dialog.greet(context: Context): string
	local now = Sky.now()
	local points = context.Data.Friends[context.Villager.Id] or 0
	local lines = if points >= 15 and rng:NextNumber() < 0.5 then FRIEND elseif points == 0 then STRANGER else GREET[context.Villager.Trait]
	local text = fill(pick(lines), context.Player.DisplayName, now.Period)
	local event = Village.current(workspace:GetServerTimeNow(), workspace:GetAttribute("AcaraPaksa") :: string?)
	if event then
		return text .. " " .. Strings.get("id", "eventTalk_" .. event.Id)
	elseif context.Mood < -0.35 then
		return text .. " " .. pick(MOOD_BAD)
	elseif context.Mood > 0.5 then
		return text .. " " .. pick(MOOD_GOOD)
	end
	return text .. " " .. pick(WEATHER[now.Weather])
end

-- Kabar harga, cuaca, dan acara berikutnya. Semuanya angka sungguhan dari server.
function Dialog.news(context: Context): string
	local time = workspace:GetServerTimeNow()
	local factor, change = Market.price(time)
	local want = Market.want(time)
	local coming, seconds = Sky.forecast(time)
	local event, eventIn = Village.upcoming(time)
	local options = {
		`Harga TBS sekarang {math.floor(factor * 100 + 0.5)}% dari harga biasa, {if change > 0.005 then "sedang naik" elseif change < -0.005 then "sedang turun" else "stabil"}.`,
		`Pembeli sedang mencari {Strings.get("id", "want_" .. want.Kind .. "_" .. want.Id)}. Dihargai lebih tinggi, lho.`,
		`Katanya {Strings.get("id", "weather_" .. coming):lower()} datang sekitar {Format.time(seconds)} lagi.`,
		`Nanti ada {Strings.get("id", "event_" .. event.Id)}, kira-kira {Format.time(eventIn)} lagi.`,
		"Pabrik di seberang sungai berani bayar lebih mahal. Bawa kendaraan, lewat jembatan timur.",
	}
	return pick(options)
end

-- Saran yang melihat keadaan kebun pemain saat ini.
function Dialog.advice(context: Context): string
	local data = context.Data
	local thirsty, sick, ripe, trees = 0, 0, 0, 0
	for _, tree in data.Trees do
		trees += 1
		thirsty += if tree.Health < Economy.HealthThirsty then 1 else 0
		sick += if tree.Pest then 1 else 0
		ripe += if tree.MutationId then 1 else 0
	end
	local spots = Formula.upgradeLevel("Lahan", data.Upgrades.Lahan).Spots or 0
	if trees == 0 then
		return "Kebunmu masih kosong. Tanam bibit dulu, pohon tidak tumbuh dari lamunan."
	elseif sick > 0 then
		return `Ada {sick} pohonmu kena hama. Dekati lalu ketuk Rawat, jangan ditunda.`
	elseif ripe > 0 then
		return `{ripe} pohonmu sudah siap panen. Ayo sebelum tasmu keburu penuh.`
	elseif thirsty > 0 then
		return `{thirsty} pohonmu kehausan. Pohon segar memberi tandan mutu A yang lebih mahal.`
	elseif trees < spots then
		return `Masih ada {spots - trees} petak kosong di kebunmu. Sayang kalau dibiarkan.`
	end
	local nextLand = Formula.nextUpgrade("Lahan", data.Upgrades.Lahan)
	if nextLand then
		return `Lahanmu sudah penuh. Perluas di Toko, harganya {Format.money(nextLand.Price)}.`
	end
	return "Kebunmu sudah hebat. Sekarang kejar mutasi langka untuk Codex!"
end

function Dialog.offer(context: Context, order: any): string
	return `Aku butuh {order.Amount} tandan dari {Strings.get("id", "seed_" .. order.Seed)}. Kubayar {Format.money(order.Reward)}. Sanggup?`
end

function Dialog.waiting(order: any, have: number): string
	return `Pesananku {order.Amount} tandan dari {Strings.get("id", "seed_" .. order.Seed)}. Yang kamu bawa baru {have}.`
end

function Dialog.thanks(context: Context): string
	return fill(pick({ "Terima kasih, {nama}! Segar sekali tandannya.", "Mantap, {nama}! Ini bayarannya.", "Kamu memang bisa diandalkan, {nama}." }), context.Player.DisplayName)
end

function Dialog.bye(trait: string): string
	return if trait == "Galak" then "Ya sudah, sana kerja lagi." elseif trait == "Jenaka" then "Dadah! Jangan kangen!" else "Hati-hati di jalan, ya."
end

function Dialog.chat(): { string }
	return CHATS[rng:NextInteger(1, #CHATS)]
end

function Dialog.shout(kind: string, name: string?): string
	local list = if kind == "Hujan" then RAIN_SHOUT elseif kind == "Mobil" then CAR_SHOUT else WAVE
	if kind == "Sapa" and Sky.now().Period ~= "pagi" then
		return fill(list[if rng:NextNumber() < 0.5 then 1 else 3], name or "")
	end
	return fill(pick(list), name or "")
end

return Dialog
