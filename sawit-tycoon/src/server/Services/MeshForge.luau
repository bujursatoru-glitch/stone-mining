--!strict
-- Menyatukan resep TreeKit menjadi mesh sekali saat server mulai (GeometryService:UnionAsync).
-- Hasilnya satu Part per pelepah atau tajuk, sehingga ratusan pohon tetap ringan: Roblox
-- menggambar salinan mesh yang sama sekaligus dan menurunkan detailnya sendiri di kejauhan.

local GeometryService = game:GetService("GeometryService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TreeKit = require(ReplicatedStorage:WaitForChild("Sawit").TreeKit)

local MeshForge = {}

local function forge(recipe: TreeKit.Recipe): BasePart?
	local parts: { BasePart } = {}
	for index, piece in recipe.Pieces() do
		local part = TreeKit.part(piece)
		part.Material = recipe.Material
		parts[index] = part
	end
	local main = table.remove(parts, 1) :: BasePart
	local ok, result = pcall(function(): any
		return GeometryService:UnionAsync(main, parts, {
			CollisionFidelity = Enum.CollisionFidelity.Box,
			RenderFidelity = Enum.RenderFidelity.Automatic,
			SplitApart = false,
		})
	end)
	main:Destroy()
	for _, part in parts do
		part:Destroy()
	end
	if not ok or type(result) ~= "table" or not result[1] then
		warn(`[Sawit] Mesh {recipe.Name} gagal disatukan, memakai bentuk sederhana: {result}`)
		return nil
	end
	local union = result[1] :: any
	union.Name = recipe.Name
	union.Anchored = true
	union.CanCollide = false
	union.CanQuery = false
	union.CanTouch = false
	union.CastShadow = false
	union.Material = recipe.Material
	union.UsePartColor = recipe.Tint
	union.SmoothingAngle = 30
	-- Mesh berpusat di tengah kotaknya; simpan letak pangkalnya supaya mudah ditaruh
	union:SetAttribute("Tengah", union.CFrame.Position)
	union.CFrame = CFrame.new()
	return union
end

function MeshForge.start()
	local folder = Instance.new("Folder")
	folder.Name = TreeKit.FOLDER
	folder:SetAttribute("Siap", false)
	folder.Parent = ReplicatedStorage
	for _, recipe in TreeKit.Recipes do
		local union = forge(recipe)
		if union then
			union.Parent = folder
		end
	end
	folder:SetAttribute("Siap", true)
end

return MeshForge
