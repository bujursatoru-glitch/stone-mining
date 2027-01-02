--!strict
-- Waktu dan cuaca desa, dihitung dari jam server. Semua pihak memakai rumus yang sama:
-- server untuk gameplay (hujan menyiram kebun, jalan licin), client untuk tampilan,
-- dan papan prakiraan untuk beberapa menit ke depan.

local Hash = require(script.Parent.Hash)

export type Now = {
	Clock: number, -- jam 0..24
	Period: string, -- "pagi" | "siang" | "sore" | "malam"
	Weather: string,
	Rain: number, -- 0..1
	Wet: number, -- 0..1, tanah basah; mengering pelan setelah hujan
	Wind: number,
	Fog: number,
	Cloud: number, -- tutupan awan 0..1
	Gloom: number, -- 0 cerah, 1 gelap badai
}

type Kind = { Chance: number, Rain: number, Wind: number, Fog: number, Cloud: number, Gloom: number }

local Sky = {}
Sky.DAY = 1200 -- satu hari desa = 20 menit
Sky.SLOT = 150 -- cuaca berganti tiap 2,5 menit
local BLEND = 16

local KINDS: { [string]: Kind } = {
	Cerah = { Chance = 0.36, Rain = 0, Wind = 0.25, Fog = 0, Cloud = 0.42, Gloom = 0 },
	Berawan = { Chance = 0.24, Rain = 0, Wind = 0.4, Fog = 0, Cloud = 0.66, Gloom = 0.25 },
	Mendung = { Chance = 0.15, Rain = 0, Wind = 0.6, Fog = 0.1, Cloud = 0.88, Gloom = 0.6 },
	HujanRingan = { Chance = 0.15, Rain = 0.4, Wind = 0.5, Fog = 0.2, Cloud = 0.92, Gloom = 0.7 },
	HujanDeras = { Chance = 0.10, Rain = 1, Wind = 1, Fog = 0.4, Cloud = 1, Gloom = 1 },
	Kabut = { Chance = 0, Rain = 0, Wind = 0.08, Fog = 1, Cloud = 0.6, Gloom = 0.3 },
}
Sky.Order = { "Cerah", "Berawan", "Mendung", "HujanRingan", "HujanDeras", "Kabut" }
Sky.Icons = { Cerah = "☀", Berawan = "⛅", Mendung = "☁", HujanRingan = "🌦", HujanDeras = "🌧", Kabut = "🌫" } :: { [string]: string }

-- Siang lebih panjang daripada malam: 72% waktu untuk pukul 5.30-19.00.
function Sky.clockAt(time: number): number
	local part = (time % Sky.DAY) / Sky.DAY
	if part < 0.72 then
		return 5.5 + part / 0.72 * 13.5
	end
	return (19 + (part - 0.72) / 0.28 * 10.5) % 24
end

function Sky.periodOf(clock: number): string
	if clock >= 5 and clock < 10 then
		return "pagi"
	elseif clock >= 10 and clock < 15 then
		return "siang"
	elseif clock >= 15 and clock < 18.5 then
		return "sore"
	end
	return "malam"
end

function Sky.weatherOfSlot(slot: number): string
	local clock = Sky.clockAt((slot + 0.5) * Sky.SLOT)
	local u = Hash.unit(slot, 17)
	if clock > 5 and clock < 8 and Hash.unit(slot, 91) < 0.5 then
		return "Kabut"
	end
	local cursor = 0
	for _, id in Sky.Order do
		cursor += KINDS[id].Chance
		if u < cursor then
			return id
		end
	end
	return "Cerah"
end

local function wetAfter(wet: number, rain: number, seconds: number): number
	if rain > 0 then
		return math.max(wet, math.min(0.55 + rain * 0.45, wet + seconds / 22))
	end
	return math.max(0, wet - seconds / 110)
end

-- forced = cuaca paksa (mode developer dan uji), forcedClock = jam paksa.
function Sky.at(time: number, forced: string?, forcedClock: number?): Now
	local slot = math.floor(time / Sky.SLOT)
	local into = time - slot * Sky.SLOT
	local weather = if forced and KINDS[forced] then forced else Sky.weatherOfSlot(slot)
	local now = KINDS[weather]
	local before = if forced and KINDS[forced] then now else KINDS[Sky.weatherOfSlot(slot - 1)]
	local t = math.clamp(into / BLEND, 0, 1)
	t = t * t * (3 - 2 * t)
	local function mix(key: string): number
		local a, b = (before :: any)[key], (now :: any)[key]
		return a + (b - a) * t
	end
	local wet: number
	if forced and KINDS[forced] then
		wet = if now.Rain > 0 then 0.55 + now.Rain * 0.45 else 0
	else
		wet = 0
		for past = slot - 3, slot - 1 do
			wet = wetAfter(wet, KINDS[Sky.weatherOfSlot(past)].Rain, Sky.SLOT)
		end
		wet = wetAfter(wet, now.Rain, into)
	end
	local clock = forcedClock or Sky.clockAt(time)
	return {
		Clock = clock,
		Period = Sky.periodOf(clock),
		Weather = weather,
		Rain = mix("Rain"),
		Wet = wet,
		Wind = mix("Wind"),
		Fog = mix("Fog"),
		Cloud = mix("Cloud"),
		Gloom = mix("Gloom"),
	}
end

-- Keadaan sekarang, termasuk paksaan developer yang disimpan di Attribute Workspace.
function Sky.now(): Now
	return Sky.at(
		workspace:GetServerTimeNow(),
		workspace:GetAttribute("CuacaPaksa") :: string?,
		workspace:GetAttribute("JamPaksa") :: number?
	)
end

-- Cuaca berikutnya dan berapa detik lagi datang.
function Sky.forecast(time: number): (string, number)
	local slot = math.floor(time / Sky.SLOT)
	local current = Sky.weatherOfSlot(slot)
	for ahead = 1, 6 do
		local coming = Sky.weatherOfSlot(slot + ahead)
		if coming ~= current then
			return coming, (slot + ahead) * Sky.SLOT - time
		end
	end
	return current, 6 * Sky.SLOT
end

-- "07:30" untuk ditampilkan.
function Sky.clockText(clock: number): string
	return string.format("%02d:%02d", math.floor(clock), math.floor(clock % 1 * 6) * 10)
end

return Sky
