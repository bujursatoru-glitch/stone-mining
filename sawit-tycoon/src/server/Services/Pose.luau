--!strict
-- Menyiarkan gerakan pemain ("Tanam", "Siram", "Panen", "Tebang", "Sapa", "Bicara").
-- Server hanya menulis satu Attribute; setiap client memainkan posenya sendiri (Modules/Motion).

local Pose = {}
local counter = 0

function Pose.play(player: Player, name: string)
	local character = player.Character
	if character then
		counter += 1
		character:SetAttribute("Aksi", name .. ":" .. counter)
	end
end

return Pose
