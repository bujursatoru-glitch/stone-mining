--!strict
-- Mengenali perangkat dan memilih kualitas grafis.

local UserInputService = game:GetService("UserInputService")
local Store = require(script.Parent.Store)

local Device = {}

function Device.isTouch(): boolean
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end

-- "Otomatis" = Sedang di ponsel, Tinggi di PC.
function Device.quality(): string
	local state = Store.state
	local chosen = if state then state.Settings.Graphics else "Otomatis"
	if chosen ~= "Otomatis" then
		return chosen
	end
	return if Device.isTouch() then "Sedang" else "Tinggi"
end

-- Pengali jumlah partikel.
function Device.particleScale(): number
	return ({ Rendah = 0.25, Sedang = 0.6, Tinggi = 1 })[Device.quality()] or 0.6
end

return Device
