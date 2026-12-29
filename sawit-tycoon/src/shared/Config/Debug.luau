--!strict
-- Mode developer. Aktif otomatis di Studio, dan untuk UserId yang ditulis di sini.
-- Pemain publik tidak pernah melihat panel ini, dan server menolak perintahnya.

local Debug = {
	AllowInStudio = true,
	-- Contoh: { 123456789 } berisi UserId akun Roblox Anda sendiri.
	DeveloperUserIds = {} :: { number },
}

return Debug
