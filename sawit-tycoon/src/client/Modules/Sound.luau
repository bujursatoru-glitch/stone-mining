--!strict
-- Efek suara dan musik, dengan volume terpisah dari Setelan.

local SoundService = game:GetService("SoundService")
local Audio = require(game:GetService("ReplicatedStorage"):WaitForChild("Sawit").Config.Audio)
local Store = require(script.Parent.Store)

local Sound = {}
Sound.HasMusic = Audio.MusicId ~= "" or Audio.AmbienceId ~= ""

local sfxGroup = Instance.new("SoundGroup")
sfxGroup.Name = "SawitEfek"
sfxGroup.Parent = SoundService
local musicGroup = Instance.new("SoundGroup")
musicGroup.Name = "SawitMusik"
musicGroup.Parent = SoundService

local pool: { [string]: { Sound } } = {}
local cursor: { [string]: number } = {}

for name, sfx in Audio.Sfx do
	pool[name] = {}
	cursor[name] = 0
	for _ = 1, 2 do
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = sfx.Id
		sound.Volume = sfx.Volume
		sound.SoundGroup = sfxGroup
		sound.Parent = sfxGroup
		table.insert(pool[name], sound)
	end
end

function Sound.play(name: string, speedScale: number?)
	local sounds = pool[name]
	local sfx = Audio.Sfx[name]
	if not sounds or not sfx then
		return
	end
	cursor[name] = cursor[name] % #sounds + 1
	local sound = sounds[cursor[name]]
	local variation = sfx.SpeedVariation or 0
	sound.PlaybackSpeed = sfx.Speed * (speedScale or 1) * (1 + (math.random() * 2 - 1) * variation)
	sound:Play()
end

local function loop(id: string, name: string, volume: number)
	if id == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Looped = true
	sound.Volume = volume
	sound.SoundGroup = musicGroup
	sound.Parent = musicGroup
	sound:Play()
end

function Sound.start()
	loop(Audio.MusicId, "Musik", 0.5)
	loop(Audio.AmbienceId, "Suasana", 0.6)
	Store.onState(function(state)
		sfxGroup.Volume = state.Settings.Sfx
		musicGroup.Volume = state.Settings.Music
	end)
end

return Sound
