--!strict
-- Jadwal acara desa dan hari misi, dihitung dari jam server.

local Hash = require(script.Parent.Hash)

export type Event = { Id: string, Icon: string, Duration: number }

local Village = {}
Village.SLOT = 600 -- satu acara tiap 10 menit
Village.Events = {
	GotongRoyong = { Id = "GotongRoyong", Icon = "🤝", Duration = 150 }, -- kebun tumbuh lebih cepat
	PasarRaya = { Id = "PasarRaya", Icon = "🎪", Duration = 150 }, -- harga jual naik
	Kunjungan = { Id = "Kunjungan", Icon = "🎖", Duration = 210 }, -- tamu kehormatan datang
} :: { [string]: Event }
Village.GROWTH_BONUS = 0.5
Village.PRICE_BONUS = 0.15

local ROTATION = { "Kunjungan", "GotongRoyong", "PasarRaya" }

function Village.eventOfSlot(slot: number): Event
	-- Bergiliran, dengan urutan dua acara terakhir diacak supaya tidak mudah ditebak
	local turn = slot % 3
	if turn > 0 and Hash.unit(math.floor(slot / 3), 7) < 0.5 then
		turn = 3 - turn
	end
	return Village.Events[ROTATION[turn + 1]]
end

-- Acara yang sedang berjalan dan sisa detiknya; nil bila tidak ada.
function Village.current(time: number, forced: string?): (Event?, number)
	if forced and Village.Events[forced] then
		return Village.Events[forced], Village.Events[forced].Duration
	end
	local slot = math.floor(time / Village.SLOT)
	local into = time - slot * Village.SLOT
	local event = Village.eventOfSlot(slot)
	if into < event.Duration then
		return event, event.Duration - into
	end
	return nil, 0
end

-- Acara berikutnya dan berapa detik lagi mulai.
function Village.upcoming(time: number): (Event, number)
	local slot = math.floor(time / Village.SLOT) + 1
	return Village.eventOfSlot(slot), slot * Village.SLOT - time
end

-- Nomor hari menurut WIB.
function Village.day(unix: number): number
	return math.floor((unix + 7 * 3600) / 86400)
end

return Village
