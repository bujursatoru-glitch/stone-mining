--!strict
-- Harga sawit harian dan permintaan pembeli. Berubah tiap 5 menit, sama di semua server.

local Hash = require(script.Parent.Hash)
local Sky = require(script.Parent.Sky)

local Market = {}
Market.SLOT = 300
Market.WANT_BONUS = 0.15

export type Want = { Kind: string, Id: string } -- Kind: "Seed" | "Grade" | "Mutation"

local WANTS: { Want } = {
	{ Kind = "Grade", Id = "A" },
	{ Kind = "Seed", Id = "Dura" },
	{ Kind = "Seed", Id = "Unggul" },
	{ Kind = "Seed", Id = "Tenera" },
	{ Kind = "Mutation", Id = "Golden" },
	{ Kind = "Mutation", Id = "Crystal" },
}

local function factorOfSlot(slot: number): number
	-- Rata-rata dua undian supaya harga ekstrem jarang
	local swing = (Hash.unit(slot, 5) + Hash.unit(slot, 23)) / 2
	return math.floor((0.84 + swing * 0.36) * 100 + 0.5) / 100
end

function Market.slotAt(time: number): number
	return math.floor(time / Market.SLOT)
end

-- Harga pasar (1 = harga dasar) dan perubahannya dari periode sebelumnya.
function Market.price(time: number): (number, number)
	local slot = Market.slotAt(time)
	local factor = factorOfSlot(slot)
	return factor, factor - factorOfSlot(slot - 1)
end

function Market.want(time: number): Want
	return WANTS[1 + math.floor(Hash.unit(Market.slotAt(time), 41) * #WANTS)]
end

function Market.secondsLeft(time: number): number
	return Market.SLOT - time % Market.SLOT
end

function Market.wanted(want: Want, seedId: string, mutationId: string, grade: string): boolean
	return (want.Kind == "Seed" and want.Id == seedId)
		or (want.Kind == "Grade" and want.Id == grade)
		or (want.Kind == "Mutation" and want.Id == mutationId)
end

export type Deal = { Factor: number, Want: Want, Extra: number }

-- Semua pengali harga saat ini. extra = bonus tempat, nama baik, dan acara (0.12 = +12%).
function Market.deal(time: number, extra: number): Deal
	local factor = Market.price(time)
	-- Saat hujan deras pasokan seret, jadi harga naik sedikit
	local rain = Sky.at(time).Rain
	return { Factor = factor * (1 + 0.05 * rain), Want = Market.want(time), Extra = extra }
end

return Market
