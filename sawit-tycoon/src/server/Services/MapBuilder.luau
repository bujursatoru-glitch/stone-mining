--!strict
-- Membangun Desa Suka Sawit saat server mulai: Terrain, mesh pohon, bangunan, kebun, dan alam.
-- Bagian-bagiannya ada di folder Map.

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local World = require(game:GetService("ReplicatedStorage"):WaitForChild("Sawit").Config.World)
local Parts = script.Parent.Map
local Farm = require(Parts.Farm)
local Nature = require(Parts.Nature)
local Terrain = require(Parts.Terrain)
local Village = require(Parts.Village)
local MeshForge = require(script.Parent.MeshForge)

local MapBuilder = {}
MapBuilder.NAME = "DesaSawit"

-- Pencahayaan dasar. Jam, cuaca, dan warna diatur client (Modules/Atmosphere) sesuai
-- tingkat grafisnya; ini keadaan awal sebelum client siap.
local function applyLighting()
	Lighting.ClockTime = 16.2
	Lighting.GeographicLatitude = 4
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(78, 76, 78)
	Lighting.OutdoorAmbient = Color3.fromRGB(118, 112, 110)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ExposureCompensation = 0
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25
	Lighting.FogEnd = 100000
	pcall(function()
		(Lighting :: any).LightingStyle = Enum.LightingStyle.Realistic
	end)
	for _, child in Lighting:GetChildren() do
		if child:IsA("PostEffect") or child:IsA("Atmosphere") then
			child:Destroy()
		end
	end
end

function MapBuilder.build(): Folder
	for _, name in { MapBuilder.NAME, "PetaKampungSawit", "Baseplate", "SpawnLocation" } do
		local old = Workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	applyLighting()

	-- Mesh dan Terrain disiapkan bersamaan. Bila penyatuan mesh terlalu lama, peta tetap
	-- dibangun dengan bentuk sederhana daripada menahan pemain di layar muat.
	local meshReady = false
	task.spawn(function()
		MeshForge.start()
		meshReady = true
	end)
	Terrain.build()
	local deadline = os.clock() + 25
	while not meshReady and os.clock() < deadline do
		task.wait(0.1)
	end

	local map = Instance.new("Folder")
	map.Name = MapBuilder.NAME
	map.Parent = Workspace
	for index = 1, World.MaxPlots do
		Farm.build(map, index)
	end
	task.wait()
	Village.build(map)
	task.wait()
	Nature.build(map)

	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Name = "TitikMuncul"
	spawnLocation.Anchored = true
	spawnLocation.Size = Vector3.new(10, 0.4, 6)
	spawnLocation.CFrame = CFrame.new(0, 0.3, 15)
	spawnLocation.Transparency = 1
	spawnLocation.CanCollide = false
	spawnLocation.Neutral = true
	spawnLocation.Duration = 0
	spawnLocation.Parent = map
	return map
end

return MapBuilder
