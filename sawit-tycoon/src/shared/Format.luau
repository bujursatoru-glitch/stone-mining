--!strict
-- Penulisan angka gaya Indonesia (Rp 12.500, 1,25 jt) dan Inggris (Rp 12,500, 1.25M).

local Format = {}

local UNITS = {
	id = { { 1e12, " T" }, { 1e9, " M" }, { 1e6, " jt" } },
	en = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" } },
} :: { [string]: { { any } } }

local function group(value: number, separator: string): string
	local text = string.format("%.0f", math.floor(value))
	local result = ""
	while #text > 3 do
		result = separator .. string.sub(text, -3) .. result
		text = string.sub(text, 1, -4)
	end
	return text .. result
end

function Format.number(value: number, language: string?): string
	return group(value, if language == "en" then "," else ".")
end

-- Di atas satu juta disingkat, dibulatkan ke bawah supaya tidak terlihat "cukup" padahal kurang.
function Format.short(value: number, language: string?): string
	for _, unit in UNITS[language or "id"] or UNITS.id do
		local size: number, suffix: string = unit[1], unit[2]
		if value >= size then
			local scaled = value / size
			local decimals = if scaled >= 100 then 0 elseif scaled >= 10 then 1 else 2
			local factor = 10 ^ decimals
			local text = string.format("%." .. decimals .. "f", math.floor(scaled * factor + 1e-6) / factor)
			if decimals > 0 then
				text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
			end
			if language ~= "en" then
				text = string.gsub(text, "%.", ",")
			end
			return text .. suffix
		end
	end
	return Format.number(value, language)
end

function Format.money(value: number, language: string?): string
	return "Rp " .. Format.short(value, language)
end

-- 0.08 -> "8%", 0.0025 -> "0,25%"
function Format.percent(chance: number, language: string?): string
	local percent = chance * 100
	local decimals = if percent >= 10 then 1 else 2
	local text = string.format("%." .. decimals .. "f", percent)
	text = string.gsub(string.gsub(text, "0+$", ""), "%.$", "")
	if language ~= "en" then
		text = string.gsub(text, "%.", ",")
	end
	return text .. "%"
end

-- 2.5 -> "2,5"
function Format.decimal(value: number, language: string?): string
	local text = string.gsub(string.gsub(string.format("%.2f", value), "0+$", ""), "%.$", "")
	if language ~= "en" then
		text = string.gsub(text, "%.", ",")
	end
	return text
end

function Format.multiplier(value: number, language: string?): string
	return "x" .. Format.decimal(value, language)
end

function Format.time(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	if whole < 60 then
		return whole .. "s"
	end
	return string.format("%d:%02d", math.floor(whole / 60), whole % 60)
end

return Format
