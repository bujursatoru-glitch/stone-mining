--!strict
-- Perakit Part. Semua benda di desa dibuat dari fungsi ini, dengan bahan (Material) PBR bawaan
-- Roblox supaya tidak butuh tekstur unggahan.

local Build = {}

-- look: semua kolom opsional. Parameternya bertipe any supaya gaya yang disimpan di tabel
-- (misalnya Props.WOOD) bisa dipakai bersama.
export type Look = { Material: Enum.Material?, Collide: boolean?, Shadow: boolean?, Transparency: number?, Reflectance: number? }

local function finish(part: BasePart, parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, look: any?)
	local options: Look = look or {} :: any
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = options.Material or Enum.Material.SmoothPlastic
	part.CanCollide = options.Collide ~= false
	part.CanQuery = options.Collide ~= false
	part.CanTouch = false
	part.CastShadow = options.Shadow ~= false
	part.Transparency = options.Transparency or 0
	part.Reflectance = options.Reflectance or 0
	part.Parent = parent
end

function Build.block(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, look: any?): Part
	local part = Instance.new("Part")
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	finish(part, parent, name, size, cframe, color, look)
	return part
end

-- Silinder tegak; base = titik tengah alasnya.
function Build.pole(parent: Instance, name: string, height: number, diameter: number, base: CFrame, color: Color3, look: any?): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	finish(part, parent, name, Vector3.new(height, diameter, diameter), base * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), color, look)
	return part
end

-- Silinder rebah sepanjang sumbu X; cframe = titik tengah (roda, pipa, as).
function Build.wheel(parent: Instance, name: string, width: number, diameter: number, cframe: CFrame, color: Color3, look: any?): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Cylinder
	finish(part, parent, name, Vector3.new(width, diameter, diameter), cframe, color, look)
	return part
end

function Build.ball(parent: Instance, name: string, diameter: number, cframe: CFrame, color: Color3, look: any?): Part
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	finish(part, parent, name, Vector3.one * diameter, cframe, color, look)
	return part
end

-- Baji Roblox: sisi tegaknya di +Z (belakang), menurun ke -Z (depan).
function Build.wedge(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, look: any?): WedgePart
	local part = Instance.new("WedgePart")
	finish(part, parent, name, size, cframe, color, look)
	return part
end

-- Batang dari titik a ke b (kabel, tali, rangka miring).
function Build.beam(parent: Instance, name: string, a: Vector3, b: Vector3, thickness: number, color: Color3, look: any?): Part
	return Build.block(parent, name, Vector3.new(thickness, thickness, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color, look)
end

function Build.folder(parent: Instance, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

function Build.model(parent: Instance?, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

-- Ikat part ke sasis tanpa menambah massa.
function Build.weld(anchor: BasePart, part: BasePart)
	part.Anchored = false
	part.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = anchor
	weld.Part1 = part
	weld.Parent = part
end

-- Tulisan di salah satu sisi Part.
function Build.sign(part: BasePart, text: string, color: Color3, face: Enum.NormalId?, font: Enum.Font?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Tulisan"
	gui.Face = face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 32
	gui.LightInfluence = 0.8
	gui.MaxDistance = 160
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Name = "Teks"
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0.05, 0.1)
	label.Size = UDim2.fromScale(0.9, 0.8)
	label.Font = font or Enum.Font.BuilderSansExtraBold
	label.TextScaled = true
	label.TextColor3 = color
	label.Text = text
	label.Parent = gui
	return label
end

return Build
