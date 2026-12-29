--!strict
-- Memuat dan menyimpan data pemain.
--  * Kunci sesi (lock): satu data hanya dimiliki satu server, jadi progres tidak tertimpa
--    atau tergandakan saat pemain pindah server.
--  * Gagal memuat = pemain dikeluarkan dengan pesan, bukan diberi data kosong.
--  * Simpan otomatis tiap AUTOSAVE detik, saat pemain keluar, dan saat server tutup.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Schema = require(script.Parent.Schema)

local STORE_NAME = "SawitTycoon_v1"
local AUTOSAVE = 60
local LEASE = 180 -- lock kedaluwarsa bila server mati mendadak
local LOAD_ATTEMPTS = 6
local SESSION_ID = HttpService:GenerateGUID(false)

type Record = { data: any, lock: { owner: string, at: number }? }

local DataService = {}
DataService.Unsaved = false -- true = mode uji Studio tanpa DataStore

local store: any = nil
local sessions: { [Player]: Schema.Data } = {}
local saving: { [Player]: boolean } = {}
local released: { [Player]: boolean } = {}
local closing: { [number]: boolean } = {} -- UserId yang simpanan terakhirnya belum selesai
local beforeSave: { (Player, Schema.Data) -> () } = {}

local function keyFor(player: Player): string
	return "Player_" .. player.UserId
end

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inner in value do
		copy[key] = deepCopy(inner)
	end
	return copy
end

-- Penyimpanan sementara di memori, hanya untuk Studio saat DataStore tidak tersedia.
local function memoryStore(): any
	local records: { [string]: any } = {}
	local memory = {}
	function memory:UpdateAsync(key: string, transform: (any) -> any)
		local result = transform(deepCopy(records[key]))
		if result ~= nil then
			records[key] = deepCopy(result)
		end
		return result
	end
	return memory
end

local function connectStore()
	local ok, result = pcall(function()
		local real = DataStoreService:GetDataStore(STORE_NAME)
		if RunService:IsStudio() then
			-- Di Studio, akses API bisa dimatikan. Tes sekali supaya gagalnya jelas sejak awal.
			real:GetAsync("StudioProbe")
		end
		return real
	end)
	if ok then
		store = result
	elseif RunService:IsStudio() then
		warn("[Sawit] DataStore tidak tersedia di Studio, progres hanya disimpan di memori: " .. tostring(result))
		store = memoryStore()
		DataService.Unsaved = true
	else
		warn("[Sawit] DataStore gagal dibuka: " .. tostring(result))
	end
end

-- "ok" | "locked" | "error"
local function claim(key: string): (string, any)
	local status, loaded = "error", nil
	local ok, err = pcall(function()
		store:UpdateAsync(key, function(record: Record?): Record?
			local current: Record = record or { data = nil }
			local lock = current.lock
			local now = os.time()
			if lock and lock.owner ~= SESSION_ID and now - lock.at < LEASE then
				status = "locked"
				return nil -- server lain masih memegang data ini
			end
			current.lock = { owner = SESSION_ID, at = now }
			status, loaded = "ok", current.data
			return current
		end)
	end)
	if not ok then
		warn(`[Sawit] Gagal memuat {key}: {err}`)
		return "error", nil
	end
	return status, loaded
end

-- true = tersimpan (atau kepemilikan sudah berpindah, jadi tidak boleh menulis lagi)
local function write(key: string, snapshot: any, release: boolean): boolean
	local ok, err = pcall(function()
		store:UpdateAsync(key, function(record: Record?): Record?
			if not record or not record.lock or record.lock.owner ~= SESSION_ID then
				warn(`[Sawit] {key} sudah dimiliki server lain, simpanan lama dibatalkan`)
				return nil
			end
			record.data = snapshot
			record.lock = if release then nil else { owner = SESSION_ID, at = os.time() }
			return record
		end)
	end)
	if not ok then
		warn(`[Sawit] Gagal menyimpan {key}: {err}`)
	end
	return ok
end

function DataService.get(player: Player): Schema.Data?
	return sessions[player]
end

-- Dipanggil tepat sebelum data disalin untuk disimpan.
function DataService.onBeforeSave(callback: (Player, Schema.Data) -> ())
	table.insert(beforeSave, callback)
end

-- Mengembalikan data, atau nil plus kunci teks alasan.
function DataService.load(player: Player): (Schema.Data?, string?)
	if not store then
		return nil, "loadFailed"
	end
	-- Masuk ulang ke server yang sama: tunggu simpanan lama selesai supaya tidak memuat data basi.
	local waited = 0
	while closing[player.UserId] and waited < 30 do
		waited += task.wait(0.1)
	end
	local reason = "loadFailed"
	for attempt = 1, LOAD_ATTEMPTS do
		local status, raw = claim(keyFor(player))
		if player.Parent ~= Players then
			if status == "ok" then
				write(keyFor(player), raw, true)
			end
			return nil, nil
		end
		if status == "ok" then
			local data = Schema.repair(raw, os.time())
			sessions[player] = data
			return data, nil
		end
		reason = if status == "locked" then "loadLocked" else "loadFailed"
		if attempt < LOAD_ATTEMPTS then
			task.wait(math.min(2 ^ attempt, 10))
		end
	end
	return nil, reason
end

function DataService.save(player: Player, release: boolean): boolean
	local data = sessions[player]
	if not data or not store or released[player] then
		return false
	end
	-- Satu penyimpanan per pemain dalam satu waktu; penyimpanan terakhir menunggu gilirannya.
	while saving[player] do
		if not release then
			return false
		end
		task.wait(0.1)
	end
	if released[player] then
		return false
	end
	saving[player] = true
	if release then
		released[player] = true
	end
	for _, callback in beforeSave do
		callback(player, data)
	end
	data.LastSeen = os.time()
	local snapshot = deepCopy(data)
	local saved = false
	for attempt = 1, if release then 4 else 2 do
		saved = write(keyFor(player), snapshot, release)
		if saved then
			break
		end
		task.wait(attempt)
	end
	saving[player] = nil
	return saved
end

function DataService.close(player: Player)
	if sessions[player] then
		closing[player.UserId] = true
		DataService.save(player, true)
		closing[player.UserId] = nil
	end
	sessions[player] = nil
	released[player] = nil
end

function DataService.start()
	connectStore()

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for player in table.clone(sessions) do
				task.spawn(DataService.save, player, false)
				task.wait(0.25) -- sebar permintaan
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for player in table.clone(sessions) do
			pending += 1
			task.spawn(function()
				DataService.save(player, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
