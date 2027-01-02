-- Tiruan kecil mesin Roblox untuk menjalankan script server dan client di Lune.
-- Properti diperiksa terhadap basis data refleksi Roblox (nama dan tipenya harus benar);
-- waktu bersifat virtual, jadi berjam-jam permainan bisa diuji dalam hitungan detik.
-- Yang TIDAK ditiru: fisika, rendering, dan perilaku UI bawaan. Itu diuji di Rustudio/Studio.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local Engine = {}

export type Engine = any

local EVENTS = {
	"Changed", "ChildAdded", "ChildRemoved", "AncestryChanged", "PlayerAdded", "PlayerRemoving", "CharacterAdded",
	"OnServerEvent", "OnClientEvent", "Heartbeat", "RenderStepped", "Stepped", "InputBegan", "InputEnded", "InputChanged",
	"PreSimulation", "MoveToFinished", "Seated", "FocusLost", "PromptButtonHoldBegan", "DescendantAdded", "TouchStarted", "TouchEnded", "WindowFocusReleased",
	"TouchTapInWorld", "MouseButton1Down", "MouseButton1Up", "MouseEnter", "MouseLeave", "Activated", "Died", "Completed", "Touched",
}
local isEvent = {}
for _, name in EVENTS do
	isEvent[name] = true
end

function Engine.new(options)
	options = options or {}
	local self = { now = 1_700_000_000, clock = 0, errors = {}, warnings = {}, isStudio = options.isStudio == true }

	-- Penjadwal ------------------------------------------------------------------
	local queue = {}
	local function resume(thread, ...)
		local ok, err = coroutine.resume(thread, ...)
		if not ok then
			table.insert(self.errors, tostring(err) .. "\n" .. debug.traceback(thread))
		end
	end
	local taskLib = {}
	function taskLib.spawn(fn, ...)
		local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
		resume(thread, ...)
		return thread
	end
	function taskLib.defer(fn, ...)
		return taskLib.delay(0, fn, ...)
	end
	function taskLib.delay(seconds, fn, ...)
		local args = table.pack(...)
		local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
		table.insert(queue, { at = self.clock + (seconds or 0), from = self.clock, thread = thread, args = args })
		return thread
	end
	function taskLib.wait(seconds)
		table.insert(queue, { at = self.clock + math.max(seconds or 0, 1 / 60), from = self.clock, thread = coroutine.running(), wait = true })
		return coroutine.yield()
	end
	function taskLib.cancel(thread)
		for index = #queue, 1, -1 do
			if queue[index].thread == thread then
				table.remove(queue, index)
			end
		end
	end
	self.task = taskLib

	-- Sinyal ----------------------------------------------------------------------
	local function newSignal()
		local signal = { list = {} }
		function signal:Connect(fn)
			local connection = { Connected = true, fn = fn }
			function connection:Disconnect()
				connection.Connected = false
				local index = table.find(signal.list, connection)
				if index then
					table.remove(signal.list, index)
				end
			end
			table.insert(signal.list, connection)
			return connection
		end
		function signal:Once(fn)
			local connection
			connection = signal:Connect(function(...)
				connection:Disconnect()
				fn(...)
			end)
			return connection
		end
		function signal:Wait()
			local thread = coroutine.running()
			signal:Once(function(...)
				resume(thread, ...)
			end)
			return coroutine.yield()
		end
		function signal:Fire(...)
			for _, connection in table.clone(signal.list) do
				taskLib.spawn(connection.fn, ...)
			end
		end
		return signal
	end
	self.newSignal = newSignal
	local function emptyParams()
		return { FilterDescendantsInstances = {}, FilterType = 0, IgnoreWater = false, RespectCanCollide = false }
	end

	-- Instance ----------------------------------------------------------------------
	local tags = {}
	local tagSignals = {}
	local methods = {}
	local meta = {}
	local raw = setmetatable({}, { __mode = "k" })

	local function isInstance(value)
		return type(value) == "table" and raw[value] ~= nil
	end
	self.isInstance = isInstance

	local function newInstance(className, realOverride)
		local real = realOverride or roblox.Instance.new(className)
		local object = {}
		raw[object] = { real = real, className = className, children = {}, refs = {}, signals = {}, attributes = {}, tags = {}, extra = {} }
		if className == "ScreenGui" then
			raw[object].extra.AbsoluteSize = options.screen or roblox.Vector2.new(844, 332)
		end
		return setmetatable(object, meta)
	end
	self.newInstance = newInstance

	local function signalOf(object, name)
		local data = raw[object]
		if not data.signals[name] then
			data.signals[name] = newSignal()
		end
		return data.signals[name]
	end
	self.signal = signalOf

	local function descendants(object, list)
		for _, child in raw[object].children do
			table.insert(list, child)
			descendants(child, list)
		end
		return list
	end

	local function inGame(object)
		while object do
			if object == self.game then
				return true
			end
			object = raw[object].parent
		end
		return false
	end

	local function setParent(object, parent)
		local data = raw[object]
		if data.destroyed and parent then
			error("The Parent property of " .. data.real.Name .. " is locked", 3)
		end
		local wasInGame = inGame(object)
		if data.parent == parent then
			return
		end
		if data.parent then
			local siblings = raw[data.parent].children
			table.remove(siblings, table.find(siblings, object))
		end
		data.parent = parent
		if parent then
			table.insert(raw[parent].children, object)
			signalOf(parent, "ChildAdded"):Fire(object)
		end
		local nowInGame = inGame(object)
		if nowInGame ~= wasInGame then
			local all = descendants(object, { object })
			for _, item in all do
				for tag in raw[item].tags do
					local signals = tagSignals[tag]
					if signals then
						signals[if nowInGame then "added" else "removed"]:Fire(item)
					end
				end
			end
		end
	end

	function meta.__index(object, key)
		local data = raw[object]
		if methods[key] then
			return methods[key]
		end
		if key == "Parent" then
			return data.parent
		elseif key == "ClassName" then
			return data.className
		elseif data.extra[key] ~= nil then
			return data.extra[key]
		elseif data.refs[key] ~= nil then
			return data.refs[key]
		elseif isEvent[key] then
			return signalOf(object, key)
		end
		if key == "Position" and object:IsA("BasePart") then
			return data.real.CFrame.Position
		end
		local ok, value = pcall(function()
			return data.real[key]
		end)
		if ok and value ~= nil then
			return value
		end
		for _, child in data.children do
			if raw[child].real.Name == key then
				return child
			end
		end
		if ok or key == "Character" or key == "PrimaryPart" then
			return nil
		end
		error(`{key} is not a valid member of {data.className} "{data.real.Name}"`, 2)
	end

	local REFS = { PrimaryPart = true, Adornee = true, CurrentCamera = true, Part0 = true, Part1 = true, Attachment0 = true, Attachment1 = true, SoundGroup = true, Character = true, SelectedObject = true }
	function meta.__newindex(object, key, value)
		local data = raw[object]
		if key == "Parent" then
			setParent(object, value)
			return
		end
		if key == "Position" and object:IsA("BasePart") then
			local frame = data.real.CFrame
			data.real.CFrame = frame - frame.Position + value
		elseif REFS[key] then
			data.refs[key] = value
		elseif data.extra[key] ~= nil then
			data.extra[key] = value
		else
			local ok, err = pcall(function()
				data.real[key] = value
			end)
			if not ok then
				error(`{data.className}.{key}: {tostring(err)}`, 2)
			end
		end
		if data.signals["prop:" .. key] then
			data.signals["prop:" .. key]:Fire()
		end
	end
	meta.__tostring = function(object)
		return raw[object].real.Name
	end

	function methods.GetChildren(object)
		return table.clone(raw[object].children)
	end
	function methods.GetDescendants(object)
		return descendants(object, {})
	end
	function methods.FindFirstChild(object, name, recursive)
		for _, child in raw[object].children do
			if raw[child].real.Name == name then
				return child
			end
		end
		if recursive then
			for _, child in descendants(object, {}) do
				if raw[child].real.Name == name then
					return child
				end
			end
		end
		return nil
	end
	function methods.ClearAllChildren(object)
		for _, child in table.clone(raw[object].children) do
			child:Destroy()
		end
	end
	function methods.FindFirstChildWhichIsA(object, className)
		for _, child in raw[object].children do
			if child:IsA(className) then
				return child
			end
		end
		return nil
	end
	function methods.FindFirstAncestorOfClass(object, className)
		local current = raw[object].parent
		while current do
			if raw[current].className == className then
				return current
			end
			current = raw[current].parent
		end
		return nil
	end
	function methods.HasTag(object, tag)
		return raw[object].tags[tag] == true
	end
	function methods.WaitForChild(object, name, timeout)
		local waited = 0
		while true do
			local child = methods.FindFirstChild(object, name)
			if child then
				return child
			end
			waited += taskLib.wait(1 / 30)
			if waited > (timeout or 60) then
				if not timeout then
					error(`Infinite yield: {raw[object].real.Name}:WaitForChild("{name}")`, 2)
				end
				return nil
			end
		end
	end
	local reflection = roblox.getReflectionDatabase()
	function methods.IsA(object, className)
		local current = raw[object].className
		while current do
			if current == className then
				return true
			end
			local class = reflection:GetClass(current)
			current = if class then class.Superclass else nil
		end
		return false
	end
	function methods.FindFirstChildOfClass(object, className)
		for _, child in raw[object].children do
			if raw[child].className == className then
				return child
			end
		end
		return nil
	end
	function methods.IsDescendantOf(object, ancestor)
		local current = raw[object].parent
		while current do
			if current == ancestor then
				return true
			end
			current = raw[current].parent
		end
		return false
	end
	function methods.Destroy(object)
		for _, child in table.clone(raw[object].children) do
			child:Destroy()
		end
		setParent(object, nil)
		raw[object].destroyed = true
		for _, signal in raw[object].signals do
			table.clear(signal.list)
		end
	end
	function methods.Clone(object)
		local data = raw[object]
		local map = {}
		local function copy(source)
			local from = raw[source]
			local real = from.real:Clone()
			for _, child in real:GetChildren() do
				child:Destroy()
			end
			local result = newInstance(from.className, real)
			local to = raw[result]
			to.attributes = table.clone(from.attributes)
			to.extra = table.clone(from.extra)
			for tag in from.tags do
				methods.AddTag(nil, result, tag)
			end
			map[source] = result
			for _, child in from.children do
				copy(child).Parent = result
			end
			return result
		end
		local result = copy(object)
		for source, target in map do
			for key, value in raw[source].refs do
				raw[target].refs[key] = map[value] or value
			end
		end
		assert(data)
		return result
	end
	function methods.SetAttribute(object, name, value)
		local data = raw[object]
		if data.attributes[name] == value then
			return
		end
		data.attributes[name] = value
		if data.signals["attr:" .. name] then
			data.signals["attr:" .. name]:Fire()
		end
	end
	function methods.GetAttribute(object, name)
		return raw[object].attributes[name]
	end
	function methods.GetAttributeChangedSignal(object, name)
		return signalOf(object, "attr:" .. name)
	end
	function methods.GetPropertyChangedSignal(object, name)
		return signalOf(object, "prop:" .. name)
	end
	function methods.GetFullName(object)
		return raw[object].real.Name
	end
	-- Model
	local function baseParts(object)
		local list = {}
		for _, item in descendants(object, {}) do
			if item:IsA("BasePart") then
				table.insert(list, item)
			end
		end
		return list
	end
	function methods.GetPivot(object)
		if object:IsA("BasePart") then
			return object.CFrame
		end
		local primary = raw[object].refs.PrimaryPart
		if primary then
			return primary.CFrame
		end
		local first = baseParts(object)[1]
		return if first then first.CFrame else roblox.CFrame.new()
	end
	function methods.PivotTo(object, target)
		local pivot = object:GetPivot()
		for _, part in baseParts(object) do
			part.CFrame = target * pivot:ToObjectSpace(part.CFrame)
		end
	end
	function methods.GetExtentsSize(object)
		local _, size = methods.GetBoundingBox(object)
		return size
	end
	function methods.ScaleTo(object, scale)
		assert(scale > 0, "scale harus positif")
		raw[object].extra.Scale = scale
	end
	function methods.GetBoundingBox(object)
		local low, high = roblox.Vector3.new(math.huge, math.huge, math.huge), roblox.Vector3.new(-math.huge, -math.huge, -math.huge)
		for _, part in baseParts(object) do
			local p, s = part.Position, part.Size
			local r = math.max(s.X, s.Y, s.Z) / 2
			low = roblox.Vector3.new(math.min(low.X, p.X - r), math.min(low.Y, p.Y - r), math.min(low.Z, p.Z - r))
			high = roblox.Vector3.new(math.max(high.X, p.X + r), math.max(high.Y, p.Y + r), math.max(high.Z, p.Z + r))
		end
		return roblox.CFrame.new((low + high) * 0.5), high - low
	end
	-- Mesh hasil penyatuan: potongannya disimpan supaya bisa digambar oleh alat pratinjau
	function methods.UnionAsync(_, main, parts, unionOptions)
		assert(unionOptions.SplitApart == false)
		if options.noUnion then
			error("UnionAsync dimatikan untuk uji")
		end
		taskLib.wait(0.02)
		local all = { main, table.unpack(parts) }
		local low, high = roblox.Vector3.new(math.huge, math.huge, math.huge), roblox.Vector3.new(-math.huge, -math.huge, -math.huge)
		for _, part in all do
			for corner = 0, 7 do
				local point = part.CFrame * (part.Size * roblox.Vector3.new(corner % 2 - 0.5, corner // 2 % 2 - 0.5, corner // 4 - 0.5))
				low, high = low:Min(point), high:Max(point)
			end
		end
		local center = (low + high) * 0.5
		local union = newInstance("UnionOperation")
		union.Size = high - low
		union.CFrame = roblox.CFrame.new(center)
		local pieces = {}
		for _, part in all do
			table.insert(pieces, {
				Shape = if part.ClassName == "WedgePart" then "Wedge" else part.Shape.Name,
				Size = part.Size,
				CFrame = part.CFrame - center,
				Color = part.Color,
			})
		end
		raw[union].extra.Pieces = pieces
		raw[union].extra.BaseSize = union.Size
		raw[union].extra.UsePartColor = false
		raw[union].extra.SmoothingAngle = 0
		return { union }
	end
	-- Lain-lain
	function methods.Play(object)
		raw[object].extra.Played = (raw[object].extra.Played or 0) + 1
		if raw[object].className == "Tween" then
			raw[object].onPlay()
		end
	end
	function methods.Emit() end
	function methods.Stop() end

	-- Layanan -------------------------------------------------------------------------
	local game = newInstance("Folder")
	self.game = game
	raw[game].className = "DataModel"
	local services = {}
	self.services = services
	local function service(name, className)
		local object = newInstance(className or "Folder")
		object.Name = name
		raw[object].className = name
		services[name] = object
		setParent(object, game)
		return object
	end
	for _, name in { "ReplicatedStorage", "ServerScriptService", "StarterPlayer", "StarterGui", "SoundService", "Lighting", "Workspace" } do
		service(name, if name == "StarterGui" or name == "SoundService" or name == "Lighting" then name else nil)
	end
	for _, name in { "Players", "RunService", "HttpService", "DataStoreService", "CollectionService", "TweenService", "UserInputService", "GuiService", "Debris", "GeometryService", "PhysicsService", "PathfindingService", "TextChatService", "ContextActionService", "ContentProvider" } do
		service(name)
	end
	function methods.GetService(_, name)
		return services[name] or error(`Layanan {name} belum ditiru`, 2)
	end
	local boundToClose = {}
	function methods.BindToClose(_, fn)
		table.insert(boundToClose, fn)
	end
	raw[services.Workspace].extra.CurrentCamera = newInstance("Camera")
	raw[services.Workspace].extra.StreamingEnabled = false
	-- Terrain: mencatat bentuk yang ditulis, tanpa menggambarnya
	local terrain = newInstance("Folder")
	terrain.Name = "Terrain"
	raw[terrain].className = "Terrain"
	raw[terrain].extra = { Voxels = 0, Materials = {}, Decoration = false, GrassLength = 0.5, WaterColor = roblox.Color3.new(), WaterTransparency = 0.3, WaterReflectance = 1, WaterWaveSize = 0.15, WaterWaveSpeed = 10 }
	raw[terrain].parent = services.Workspace
	table.insert(raw[services.Workspace].children, terrain)
	raw[services.Workspace].extra.Terrain = terrain
	self.terrain = terrain
	function methods.WriteVoxels(object, region, resolution, materials, occupancy)
		assert(resolution == 4, "resolusi voxel harus 4")
		local size = region.Size / 4
		assert(#materials == size.X and #materials[1] == size.Y and #materials[1][1] == size.Z, `ukuran voxel {#materials}x{#materials[1]}x{#materials[1][1]} tidak cocok dengan {size}`)
		assert(#occupancy == size.X)
		raw[object].extra.Voxels += size.X * size.Y * size.Z
	end
	function methods.Clear() end
	function methods.SetMaterialColor(object, material, color)
		raw[object].extra.Materials[material.Name] = color
	end
	function methods.GetMaterialColor(object, material)
		return raw[object].extra.Materials[material.Name] or roblox.Color3.new(0.4, 0.4, 0.3)
	end
	function methods.FillBlock() end
	function methods.BulkMoveTo(_, parts, frames)
		assert(#parts == #frames)
		for index, part in parts do
			part.CFrame = frames[index]
		end
	end
	-- Sinar ke bawah mengenai permukaan tanah desa; arah lain dianggap tidak kena
	self.groundHeight = function()
		return 0
	end
	function methods.Raycast(_, origin, direction)
		if direction.Y >= 0 then
			return nil
		end
		local ground = self.groundHeight(origin.X, origin.Z)
		local distance = (origin.Y - ground) / -direction.Unit.Y
		if distance < 0 or distance > direction.Magnitude then
			return nil
		end
		return { Instance = terrain, Position = origin + direction.Unit * distance, Distance = distance, Normal = roblox.Vector3.yAxis, Material = roblox.Enum.Material.Grass }
	end
	-- Tabrakan dan jalur
	function methods.RegisterCollisionGroup() end
	function methods.CollisionGroupSetCollidable() end
	function methods.SetNetworkOwner(object, player)
		raw[object].extra.Owner = player or false
	end
	function methods.CreatePath()
		local path = { Status = roblox.Enum.PathStatus.NoPath }
		function path:ComputeAsync(from, to)
			taskLib.wait(0.05)
			path.Status = if options.noPath then roblox.Enum.PathStatus.NoPath else roblox.Enum.PathStatus.Success
			path.From, path.To = from, to
		end
		function path:GetWaypoints()
			local list = {}
			local steps = math.max(1, math.ceil((path.To - path.From).Magnitude / 12))
			for index = 0, steps do
				table.insert(list, { Position = path.From:Lerp(path.To, index / steps), Action = roblox.Enum.PathWaypointAction.Walk })
			end
			return list
		end
		return path
	end
	function methods.GetServerTimeNow()
		return self.now + self.clock
	end
	function methods.WorldToViewportPoint(_, position)
		return roblox.Vector3.new(position.X, position.Z, 10), true
	end
	raw[services.Players].extra.CharacterAutoLoads = true
	raw[services.Players].extra.RespawnTime = 3
	raw[services.Players].extra.LocalPlayer = false
	raw[services.Players].extra.MaxPlayers = 6
	function methods.GetNameFromUserIdAsync(_, userId)
		taskLib.wait(0.05)
		return "Akun" .. userId
	end
	function methods.JSONEncode(_, value)
		return serde.encode("json", value)
	end
	function methods.GetPlayerFromCharacter(_, character)
		for _, child in raw[services.Players].children do
			if raw[child].refs.Character == character and character then
				return child
			end
		end
		return nil
	end
	raw[services.UserInputService].extra.TouchEnabled = true
	raw[services.UserInputService].extra.MouseEnabled = false
	raw[services.GuiService].extra.ReducedMotionEnabled = false
	function methods.GetGuiInset()
		return roblox.Vector2.new(0, 58), roblox.Vector2.new(0, 0)
	end
	function methods.GetMouseLocation()
		return roblox.Vector2.new(0, 0)
	end
	function methods.IsStudio()
		return self.isStudio
	end
	local guid = 0
	function methods.GenerateGUID()
		guid += 1
		return (options.serverName or "server") .. "-" .. guid
	end
	function methods.AddTag(_, object, tag)
		tags[tag] = tags[tag] or {}
		raw[object].tags[tag] = true
		table.insert(tags[tag], object)
	end
	function methods.GetTagged(_, tag)
		local list = {}
		for _, object in tags[tag] or {} do
			if inGame(object) then
				table.insert(list, object)
			end
		end
		return list
	end
	local function tagSignal(tag, kind)
		tagSignals[tag] = tagSignals[tag] or { added = newSignal(), removed = newSignal() }
		return tagSignals[tag][kind]
	end
	function methods.GetInstanceAddedSignal(_, tag)
		return tagSignal(tag, "added")
	end
	function methods.GetInstanceRemovedSignal(_, tag)
		return tagSignal(tag, "removed")
	end
	function methods.AddItem(_, object, lifetime)
		taskLib.delay(lifetime, function()
			object:Destroy()
		end)
	end
	function methods.SetCoreGuiEnabled() end
	function methods.Create(_, target, info, goal)
		local tween = newInstance("Folder")
		raw[tween].className = "Tween"
		-- Periksa setiap sasaran tween terhadap properti aslinya, lalu lompat ke nilai akhir
		raw[tween].onPlay = function()
			taskLib.delay(info.Time + info.DelayTime, function()
				for key, value in goal do
					if not raw[target].destroyed then
						target[key] = value
					end
				end
				signalOf(tween, "Completed"):Fire()
			end)
		end
		return tween
	end

	-- DataStore: catatan bisa dibagi antar "server" untuk menguji kunci sesi
	self.records = options.records or {}
	self.storeFails = false
	self.storeLatency = 0.2
	local function deepCopy(value)
		if type(value) ~= "table" then
			assert(type(value) ~= "function" and type(value) ~= "userdata", "tidak bisa disimpan")
			return value
		end
		local copy = {}
		local hasNumber, hasString = false, false
		for key, inner in value do
			if type(key) == "number" then
				hasNumber = true
			else
				hasString = true
			end
			copy[key] = deepCopy(inner)
		end
		assert(not (hasNumber and hasString), "tabel campuran tidak bisa disimpan di DataStore")
		return copy
	end
	self.deepCopy = deepCopy
	function methods.GetDataStore()
		local store = {}
		function store:GetAsync(key)
			taskLib.wait(self.storeLatency)
			return deepCopy(self.records and self.records[key])
		end
		function store:UpdateAsync(key, transform)
			taskLib.wait(self.storeLatency)
			if store.owner.storeFails then
				error("502: API Services rejected request with error")
			end
			local result = transform(deepCopy(store.owner.records[key]))
			if result ~= nil then
				store.owner.records[key] = deepCopy(result)
			end
			return result
		end
		store.owner = self
		store.storeLatency = self.storeLatency
		if options.noStudioApi then
			function store:GetAsync()
				error("403: Cannot write to DataStore from studio if API access is not enabled.")
			end
		end
		return store
	end

	self.ordered = options.ordered or {}
	function methods.GetOrderedDataStore()
		local store = {}
		function store:SetAsync(key, value)
			taskLib.wait(0.1)
			assert(type(value) == "number" and value % 1 == 0, "OrderedDataStore hanya menerima bilangan bulat")
			self.owner.ordered[key] = value
		end
		function store:GetSortedAsync(ascending, size)
			taskLib.wait(0.1)
			local rows = {}
			for key, value in self.owner.ordered do
				table.insert(rows, { key = key, value = value })
			end
			table.sort(rows, function(a, b)
				return if ascending then a.value < b.value else a.value > b.value
			end)
			return {
				GetCurrentPage = function()
					return { table.unpack(rows, 1, math.min(size, #rows)) }
				end,
			}
		end
		store.owner = self
		return store
	end

	-- Remote ----------------------------------------------------------------------------
	self.sent = {}
	function methods.FireServer(object, ...)
		local sender = services.Players.LocalPlayer
		assert(sender, "FireServer butuh LocalPlayer")
		local args = table.pack(...)
		signalOf(object, "OnServerEvent"):Fire(sender, table.unpack(args, 1, args.n))
	end
	function methods.FireClient(object, player, ...)
		local args = table.pack(...)
		for index = 1, args.n do
			args[index] = deepCopy(args[index])
		end
		table.insert(self.sent, { remote = object.Name, player = player, args = args })
		if services.Players.LocalPlayer == player then
			signalOf(object, "OnClientEvent"):Fire(table.unpack(args, 1, args.n))
		end
	end

	-- Pemain ------------------------------------------------------------------------------
	function methods.GetPlayers()
		local list = {}
		for _, child in raw[services.Players].children do
			if raw[child].className == "Player" then
				table.insert(list, child)
			end
		end
		return list
	end
	function methods.Kick(player, message)
		raw[player].extra.Kicked = message
		self:leave(player)
	end
	-- Badan R15: bagian dan sendi dengan nama resmi. Humanoid:MoveTo berjalan lurus.
	local LIMBS = {
		{ "LowerTorso", "Root", "HumanoidRootPart" }, { "UpperTorso", "Waist", "LowerTorso" }, { "Head", "Neck", "UpperTorso" },
		{ "LeftUpperArm", "LeftShoulder", "UpperTorso" }, { "LeftLowerArm", "LeftElbow", "LeftUpperArm" }, { "LeftHand", "LeftWrist", "LeftLowerArm" },
		{ "RightUpperArm", "RightShoulder", "UpperTorso" }, { "RightLowerArm", "RightElbow", "RightUpperArm" }, { "RightHand", "RightWrist", "RightLowerArm" },
		{ "LeftUpperLeg", "LeftHip", "LowerTorso" }, { "LeftLowerLeg", "LeftKnee", "LeftUpperLeg" }, { "LeftFoot", "LeftAnkle", "LeftLowerLeg" },
		{ "RightUpperLeg", "RightHip", "LowerTorso" }, { "RightLowerLeg", "RightKnee", "RightUpperLeg" }, { "RightFoot", "RightAnkle", "RightLowerLeg" },
	}
	local OFFSET = { LowerTorso = { 0, -0.6, 0 }, UpperTorso = { 0, 0.4, 0 }, Head = { 0, 1.8, 0 }, LeftUpperArm = { -1.4, 0.8, 0 }, LeftLowerArm = { -1.4, 0, 0 }, LeftHand = { -1.4, -0.7, 0 }, RightUpperArm = { 1.4, 0.8, 0 }, RightLowerArm = { 1.4, 0, 0 }, RightHand = { 1.4, -0.7, 0 }, LeftUpperLeg = { -0.5, -1.2, 0 }, LeftLowerLeg = { -0.5, -2.1, 0 }, LeftFoot = { -0.5, -2.8, 0 }, RightUpperLeg = { 0.5, -1.2, 0 }, RightLowerLeg = { 0.5, -2.1, 0 }, RightFoot = { 0.5, -2.8, 0 } }
	local SIZE = { LowerTorso = { 2, 0.4, 1 }, UpperTorso = { 2, 1.6, 1 }, Head = { 1.2, 1.2, 1.2 } }
	local walkers = {}
	self.walkers = walkers
	local function buildBody(name)
		local character = newInstance("Model")
		character.Name = name
		local root = newInstance("Part")
		root.Name = "HumanoidRootPart"
		root.Size = roblox.Vector3.new(2, 2, 1)
		root.Transparency = 1
		root.Parent = character
		for _, limb in LIMBS do
			local part = newInstance("Part")
			part.Name = limb[1]
			local size = SIZE[limb[1]] or { 1, 1, 1 }
			part.Size = roblox.Vector3.new(table.unpack(size))
			part.CFrame = roblox.CFrame.new(table.unpack(OFFSET[limb[1]]))
			part.Parent = character
			local joint = newInstance("Motor6D")
			joint.Name = limb[2]
			raw[joint].extra.Transform = roblox.CFrame.new()
			joint.Parent = part
		end
		character.PrimaryPart = root
		local humanoid = newInstance("Humanoid")
		raw[humanoid].extra.Health = 100
		raw[humanoid].extra.Sit = false
		raw[humanoid].extra.SeatPart = false
		raw[humanoid].extra.MoveDirection = roblox.Vector3.zero
		raw[humanoid].extra.WalkSpeed = 16
		raw[humanoid].extra.HipHeight = 2
		raw[humanoid].extra.FloorMaterial = roblox.Enum.Material.Grass
		humanoid.Parent = character
		local animator = newInstance("Animator")
		animator.Parent = humanoid
		return character, humanoid
	end
	function methods.CreateHumanoidModelFromDescriptionAsync(_, description)
		assert(description and description.ClassName == "HumanoidDescription")
		taskLib.wait(0.05)
		if options.noAvatar then
			error("HTTP 429")
		end
		return (buildBody("Model"))
	end
	methods.CreateHumanoidModelFromDescription = methods.CreateHumanoidModelFromDescriptionAsync
	function methods.SetStateEnabled() end
	function methods.ChangeState(humanoid, state)
		if state.Name == "Jumping" and raw[humanoid].extra.Sit then
			humanoid.Sit = false
		end
	end
	function methods.MoveTo(object, target)
		walkers[object] = target
	end
	function methods.LoadAnimation(_, animation)
		assert(animation.ClassName == "Animation")
		local track = { Speed = 1, WeightCurrent = 0, IsPlaying = false, Looped = true, Length = 1 }
		function track:Play()
			track.IsPlaying = true
		end
		function track:Stop()
			track.IsPlaying = false
		end
		function track:AdjustSpeed(value)
			track.Speed = value
		end
		function track:AdjustWeight() end
		function track:Destroy() end
		return track
	end
	function methods.Sit(seat, humanoid)
		raw[seat].extra.Occupant = humanoid
		raw[humanoid].extra.Sit = true
		raw[humanoid].extra.SeatPart = seat
		signalOf(seat, "prop:Occupant"):Fire()
		local connection
		connection = signalOf(humanoid, "prop:Sit"):Connect(function()
			if not raw[humanoid].extra.Sit then
				connection:Disconnect()
				raw[humanoid].extra.SeatPart = false
				raw[seat].extra.Occupant = false
				signalOf(seat, "prop:Occupant"):Fire()
			end
		end)
	end
	local function stepWalkers(step)
		for humanoid, target in walkers do
			local character = raw[humanoid].parent
			local root = character and raw[character].refs.PrimaryPart
			if not root or raw[humanoid].destroyed then
				walkers[humanoid] = nil
				continue
			end
			local offset = (target - root.Position) * roblox.Vector3.new(1, 0, 1)
			local reach = humanoid.WalkSpeed * step
			if offset.Magnitude <= math.max(1, reach) then
				walkers[humanoid] = nil
				raw[humanoid].extra.MoveDirection = roblox.Vector3.zero
				signalOf(humanoid, "MoveToFinished"):Fire(true)
			elseif reach > 0 then
				raw[humanoid].extra.MoveDirection = offset.Unit
				local place = root.Position + offset.Unit * reach
				character:PivotTo(roblox.CFrame.lookAt(place, place + offset.Unit))
			end
		end
	end
	self.stepWalkers = stepWalkers
	function methods.LoadCharacterAsync(player)
		local old = raw[player].refs.Character
		if old then
			old:Destroy()
		end
		local character = buildBody(player.Name)
		character:PivotTo(roblox.CFrame.new(0, 3, 14))
		character.Parent = services.Workspace
		raw[player].refs.Character = character
		signalOf(player, "CharacterAdded"):Fire(character)
	end

	function self:join(userId, name)
		local player = newInstance("Folder")
		player.Name = name or ("Pemain" .. userId)
		raw[player].className = "Player"
		raw[player].extra.UserId = userId
		raw[player].extra.DisplayName = player.Name
		for _, container in { "PlayerGui", "Backpack" } do
			local object = newInstance(if container == "PlayerGui" then "PlayerGui" else "Folder")
			object.Name = container
			raw[object].className = container
			if container == "PlayerGui" then
				raw[object].extra.ScreenOrientation = roblox.Enum.ScreenOrientation.Sensor
			end
			object.Parent = player
		end
		player.Parent = services.Players
		signalOf(services.Players, "PlayerAdded"):Fire(player)
		return player
	end
	function self:leave(player)
		if player.Parent == services.Players then
			setParent(player, nil)
			signalOf(services.Players, "PlayerRemoving"):Fire(player)
		end
	end
	function self:shutdown()
		for _, fn in boundToClose do
			taskLib.spawn(fn)
		end
		self:run(30)
	end
	function self:moveTo(player, position)
		player.Character:PivotTo(roblox.CFrame.new(position + roblox.Vector3.new(0, 3, 0)))
	end

	-- Jalankan waktu ------------------------------------------------------------------------
	function self:run(seconds, step)
		step = step or 1 / 30
		local finish = self.clock + seconds
		while self.clock < finish - 1e-9 do
			self.clock += step
			local due = {}
			for index = #queue, 1, -1 do
				if queue[index].at <= self.clock then
					table.insert(due, table.remove(queue, index))
				end
			end
			table.sort(due, function(a, b)
				return a.at < b.at
			end)
			for _, item in due do
				if item.wait then
					resume(item.thread, self.clock - item.from)
				else
					resume(item.thread, table.unpack(item.args, 1, item.args.n))
				end
			end
			stepWalkers(step)
			signalOf(services.RunService, "PreSimulation"):Fire(step)
			signalOf(services.RunService, "Stepped"):Fire(self.clock, step)
			signalOf(services.RunService, "RenderStepped"):Fire(step)
			signalOf(services.RunService, "Heartbeat"):Fire(step)
		end
	end

	-- Memuat script -----------------------------------------------------------------------------
	local TweenInfo = {}
	function TweenInfo.new(time, style, direction, repeatCount, reverses, delayTime)
		return { Time = time or 1, EasingStyle = style, EasingDirection = direction, RepeatCount = repeatCount or 0, Reverses = reverses, DelayTime = delayTime or 0 }
	end
	local Random = {}
	local seed = options.seed or 7
	function Random.new()
		local generator = {}
		function generator:NextNumber(low, high)
			seed = (seed * 48271) % 2147483647
			local unit = seed / 2147483647
			return if low then low + (high - low) * unit else unit
		end
		function generator:NextInteger(low, high)
			return math.min(high, low + math.floor(generator:NextNumber() * (high - low + 1)))
		end
		return generator
	end

	local sources = {}
	local function mount(directory, parent)
		for _, name in fs.readDir(directory) do
			local path = directory .. "/" .. name
			if fs.isDir(path) then
				local folder = newInstance("Folder")
				folder.Name = name
				folder.Parent = parent
				mount(path, folder)
			else
				local moduleName = string.match(name, "^([%w_]+)")
				if string.find(name, "%.luau$") then
					local instance = newInstance("ModuleScript")
					instance.Name = moduleName
					instance.Parent = parent
					-- Dibaca di muka: fs.readFile milik Lune menyela coroutine
					sources[instance] = { path = path, code = fs.readFile(path) }
				end
			end
		end
	end
	function self:mount(root)
		local function top(name, parent, directory)
			local folder = newInstance("Folder")
			folder.Name = name
			folder.Parent = parent
			mount(root .. directory, folder)
			return folder
		end
		top("Sawit", services.ReplicatedStorage, "/src/shared")
		self.serverRoot = top("SawitServer", services.ServerScriptService, "/src/server")
		self.clientRoot = top("SawitClient", services.StarterPlayer, "/src/client")
	end

	-- Tiap sisi (server/client) punya cache require sendiri, seperti di Roblox.
	function self:side()
		local cache = {}
		local side = {}
		local function load(instance)
			local source = sources[instance]
			assert(source, "bukan modul: " .. tostring(instance))
			local environment = {
				game = game,
				workspace = services.Workspace,
				script = instance,
				Instance = { new = newInstance },
				TweenInfo = TweenInfo,
				RaycastParams = { new = emptyParams },
				OverlapParams = { new = emptyParams },
				Random = Random,
				task = taskLib,
				typeof = function(value)
					return if isInstance(value) then "Instance" else typeof(value)
				end,
				require = side.require,
				os = {
					time = function()
						return math.floor(self.now + self.clock)
					end,
					clock = function()
						return self.clock
					end,
				},
				warn = function(...)
					table.insert(self.warnings, table.concat({ ... } :: any, " "))
				end,
			}
			for _, name in { "Region3", "PhysicalProperties", "Font", "Vector3", "Vector2", "CFrame", "Color3", "UDim", "UDim2", "Enum", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "ColorSequence", "ColorSequenceKeypoint" } do
				environment[name] = roblox[name]
			end
			return luau.load(source.code, { debugName = source.path, environment = environment, codegenEnabled = false })
		end
		function side.require(instance)
			if cache[instance] == nil then
				cache[instance] = load(instance)()
			end
			return cache[instance]
		end
		function side.run(instance)
			taskLib.spawn(load(instance))
		end
		return side
	end

	function self:remote(name)
		return services.ReplicatedStorage:FindFirstChild("SawitRemotes"):FindFirstChild(name)
	end
	-- Kirim remote atas nama pemain mana pun (juga dipakai meniru exploit)
	function self:fire(player, name, ...)
		signalOf(self:remote(name), "OnServerEvent"):Fire(player, ...)
	end
	function self:events(player, kind)
		local list = {}
		for _, item in self.sent do
			if item.player == player and item.remote == "Event" and (not kind or item.args[1] == kind) then
				table.insert(list, item.args[2] or {})
			end
		end
		return list
	end
	function self:check(label)
		if #self.errors > 0 then
			error(`{label}: {#self.errors} galat script\n{self.errors[1]}`, 2)
		end
	end
	self.roblox = roblox
	self.raw = raw
	return self
end

return Engine
