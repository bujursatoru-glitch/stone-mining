-- Pemasang Sawit Tycoon. Tempel di Command Bar (mode edit) pada place Baseplate yang KOSONG.
-- Perlu "Allow HTTP Requests" menyala selama memasang; matikan lagi setelah selesai.
local URL = "https://raw.githubusercontent.com/bujursatoru-glitch/stone-mining/claude/beautiful-planck-4zy26u/sawit-tycoon/dist/bundle.json"
local bundle = game:GetService("HttpService"):JSONDecode(game:GetService("HttpService"):GetAsync(URL, true))
local function resolve(parts, last)
	local parent = game:GetService(parts[1])
	for index = 2, last do
		local child = parent:FindFirstChild(parts[index])
		if not child then
			child = Instance.new("Folder")
			child.Name = parts[index]
			child.Parent = parent
		end
		parent = child
	end
	return parent
end
for _, root in bundle.roots do
	local parts = string.split(root, "/")
	local old = resolve(parts, #parts - 1):FindFirstChild(parts[#parts])
	if old then
		old:Destroy()
	end
end
for _, item in bundle.items do
	local parts = string.split(item.path, "/")
	local script = Instance.new(item.class)
	script.Name = parts[#parts]
	script.Source = item.source
	script.Parent = resolve(parts, #parts - 1)
end
print("Terpasang:", #bundle.items, "script")
require(game:GetService("ServerScriptService").SawitServer.Services.MapBuilder).build()
print("Peta selesai. Simpan place, lalu tekan Play.")
