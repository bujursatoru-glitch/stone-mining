--!nocheck
-- Perakit rig monster: tulang (Motor6D) + potongan tubuh (Weld).
-- Semua tulang sejajar sumbu karakter: -Z = depan, +X = kanan, +Y = atas.
local Kit = {}
Kit.__index = Kit

local rad = math.rad

-- skeleton: { {nama, induk, x, y, z}, ... } posisi relatif terhadap tulang induk
function Kit.new(name: string, palette, skeleton)
	local self = setmetatable({}, Kit)
	local model = Instance.new("Model")
	model.Name = name
	self.model = model
	self.palette = palette
	self.bones = {}
	self.world = {}
	self.count = 0

	local base = Instance.new("Part")
	base.Name = "Base"
	self:_prep(base)
	base.Size = Vector3.new(0.4, 0.4, 0.4)
	base.Transparency = 1
	base.CFrame = CFrame.new()
	base.Parent = model
	model.PrimaryPart = base
	self.bones.Base = base
	self.world.Base = CFrame.new()

	for _, b in skeleton do
		self:bone(b[1], b[2], b[3], b[4], b[5])
	end
	return self
end

function Kit:_prep(p)
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
end

function Kit:bone(name, parent, x, y, z)
	local pb = self.bones[parent]
	assert(pb, "induk tulang tidak ada: " .. parent)
	local p = Instance.new("Part")
	p.Name = name
	self:_prep(p)
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Transparency = 1
	local rest = Vector3.new(x, y, z)
	local cf = self.world[parent] * CFrame.new(rest)
	p.CFrame = cf
	p.Parent = self.model
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = pb
	m.Part1 = p
	m.C0 = CFrame.new(rest)
	m:SetAttribute("Rest", rest)
	m.Parent = p
	self.bones[name] = p
	self.world[name] = cf
	return p
end

-- shape: "e" elipsoid, "b" balok, "w" wedge, "c" silinder (sumbu X), "s" bola, "k" corner wedge
function Kit:add(bone, shape, size, pos, rot, style)
	local pal = self.palette[style]
	assert(pal, "gaya tidak ada: " .. tostring(style))
	local bp = self.bones[bone]
	assert(bp, "tulang tidak ada: " .. tostring(bone))
	local p
	if shape == "w" then
		p = Instance.new("WedgePart")
	elseif shape == "k" then
		p = Instance.new("CornerWedgePart")
	else
		p = Instance.new("Part")
		if shape == "c" then
			p.Shape = Enum.PartType.Cylinder
		elseif shape == "s" then
			p.Shape = Enum.PartType.Ball
		end
	end
	self:_prep(p)
	p.Name = style
	p.Size = Vector3.new(size[1], size[2], size[3])
	p.Color = pal[1]
	p.Material = Enum.Material[pal[2]]
	p.Transparency = pal[3] or 0
	p.Reflectance = pal[4] or 0
	-- potongan kecil tanpa bayangan: jauh lebih ringan di HP
	if pal[2] == "Neon" or (pal[3] or 0) > 0.2 or math.max(size[1], size[2], size[3]) < 1.1 then
		p.CastShadow = false
	end
	if shape == "e" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end
	rot = rot or { 0, 0, 0 }
	local off = CFrame.new(pos[1], pos[2], pos[3])
		* CFrame.Angles(0, rad(rot[2]), 0)
		* CFrame.Angles(rad(rot[1]), 0, 0)
		* CFrame.Angles(0, 0, rad(rot[3]))
	p.CFrame = self.world[bone] * off
	p.Parent = self.model
	local w = Instance.new("Weld")
	w.Name = "Tempel"
	w.Part0 = bp
	w.Part1 = p
	w.C0 = off
	w.Parent = p
	self.count += 1
	return p
end

-- Tambah ke sisi kanan lalu dicerminkan ke kiri (tulang berakhiran R / L)
function Kit:both(bone, shape, size, pos, rot, style)
	rot = rot or { 0, 0, 0 }
	self:add(bone .. "R", shape, size, pos, rot, style)
	self:add(bone .. "L", shape, size, { -pos[1], pos[2], pos[3] }, { rot[1], -rot[2], -rot[3] }, style)
end

-- Cermin pada satu tulang tengah (misalnya mata di kepala)
function Kit:pair(bone, shape, size, pos, rot, style)
	rot = rot or { 0, 0, 0 }
	self:add(bone, shape, size, pos, rot, style)
	self:add(bone, shape, size, { -pos[1], pos[2], pos[3] }, { rot[1], -rot[2], -rot[3] }, style)
end

-- Tanduk / duri melengkung yang mengecil. dir = {pitch, yaw}, bend = derajat per ruas
function Kit:horn(bone, pos, dir, bend, len, radius, segs, style, tip)
	local function run(sign, b)
		local cf = CFrame.new(pos[1] * sign, pos[2], pos[3])
			* CFrame.Angles(0, rad(dir[2] * sign), 0)
			* CFrame.Angles(rad(dir[1]), 0, 0)
		local step = len / segs
		for i = 1, segs do
			local r = radius * (1 - (i - 1) / segs * 0.82)
			local mid = cf * CFrame.new(0, step / 2, 0)
			local isTip = i == segs
			local rx, ry, rz = mid:ToOrientation()
			local p = mid.Position
			self:add(b, "e", { r * 2, step * (isTip and 2.1 or 2.0), r * 2 }, { p.X, p.Y, p.Z },
				{ math.deg(rx), math.deg(ry), math.deg(rz) }, isTip and (tip or style) or style)
			cf = cf * CFrame.new(0, step, 0) * CFrame.Angles(rad(bend[1]), 0, rad(bend[2] * sign))
		end
	end
	if bone:sub(-1) == "*" then
		local b = bone:sub(1, -2)
		run(1, b .. "R")
		run(-1, b .. "L")
	elseif bone:sub(-1) == "=" then
		local b = bone:sub(1, -2)
		run(1, b)
		run(-1, b)
	else
		run(1, bone)
	end
end

-- Titik jejak tebasan di tangan
function Kit:trail(bone, a, b, color)
	local bp = self.bones[bone]
	local at = {}
	for i, v in { a, b } do
		local x = Instance.new("Attachment")
		x.Name = "Jejak" .. i
		x.CFrame = CFrame.new(v[1], v[2], v[3])
		x.Parent = bp
		at[i] = x
	end
	local t = Instance.new("Trail")
	t.Name = "Jejak"
	t.Attachment0 = at[1]
	t.Attachment1 = at[2]
	t.Color = ColorSequence.new(color)
	t.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	t.WidthScale = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.2),
	})
	t.Lifetime = 0.22
	t.LightEmission = 0.8
	t.FaceCamera = false
	t.Enabled = false
	t.Parent = bp
end

function Kit:light(bone, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Parent = self.bones[bone]
end

function Kit:emitter(bone, props)
	local a = Instance.new("Attachment")
	a.Name = "Asap"
	a.CFrame = CFrame.new(props.at[1], props.at[2], props.at[3])
	a.Parent = self.bones[bone]
	local e = Instance.new("ParticleEmitter")
	e.Texture = props.texture
	e.Color = ColorSequence.new(props.color)
	e.Rate = props.rate
	e.Lifetime = NumberRange.new(props.life[1], props.life[2])
	e.Speed = NumberRange.new(props.speed[1], props.speed[2])
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, props.size[1]),
		NumberSequenceKeypoint.new(1, props.size[2]),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, props.alpha or 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.LightEmission = props.glow or 0
	e.SpreadAngle = Vector2.new(20, 20)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Rotation = NumberRange.new(0, 360)
	e.Parent = a
end

return Kit
