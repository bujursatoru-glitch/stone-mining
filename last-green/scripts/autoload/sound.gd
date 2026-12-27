extends Node
## Musik berlapis, suasana, dan efek suara (dengan kolam pemutar supaya tidak membuat node baru saat bermain).

const SFX_DIR := "res://assets/audio/sfx/%s.wav"
const MUSIC_DIR := "res://assets/audio/musik/%s.ogg"
const AMB_DIR := "res://assets/audio/suasana/%s.ogg"
const VOICES := 14

var _cache: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _music_old: AudioStreamPlayer
var _combat: AudioStreamPlayer
var _amb: AudioStreamPlayer
var _track := ""
var _threat := 0.0
var _threat_goal := 0.0
var _duck := 0.0
var _last_time: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		_pool.append(_player("SFX"))
	_music = _player("Music")
	_music_old = _player("Music")
	_combat = _player("Music")
	_amb = _player("SFX")
	_combat.volume_db = -80.0
	Events.threat_changed.connect(func(v: float) -> void: _threat_goal = v)


func _player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _stream(path: String, loop := false) -> AudioStream:
	if not _cache.has(path):
		var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
		if s is AudioStreamOggVorbis:
			s.loop = loop
		_cache[path] = s
	return _cache[path]


func play(id: String, volume := 0.0, pitch_spread := 0.06, bus := "SFX") -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_time.get(id, -1000)) < 35:
		return
	_last_time[id] = now
	var s := _stream(SFX_DIR % id)
	if s == null:
		return
	var p := _pool[_next]
	_next = (_next + 1) % VOICES
	p.stream = s
	p.bus = bus
	p.volume_db = volume
	p.pitch_scale = randf_range(1.0 - pitch_spread, 1.0 + pitch_spread)
	p.play()


## Suara di dunia: makin jauh dari pemain makin pelan.
func play_at(id: String, at: Vector2, volume := 0.0, reach := 420.0) -> void:
	var listener := Router.listener()
	var d := listener.distance_to(at)
	if d < reach:
		play(id, volume - 26.0 * pow(d / reach, 1.4))


func step(surface: String, volume := -6.0) -> void:
	play("langkah_%s%d" % [surface, randi_range(1, 3)], volume, 0.1)


func music(track: String, combat := "") -> void:
	if track == _track:
		return
	_track = track
	var t := _music_old
	_music_old = _music
	_music = t
	if track != "":
		_music.stream = _stream(MUSIC_DIR % track, true)
		_music.volume_db = -40.0
		_music.play()
	else:
		_music.stop()
	if combat != "" and combat != track:
		_combat.stream = _stream(MUSIC_DIR % combat, true)
		_combat.play()
	else:
		_combat.stop()


func ambience(id: String) -> void:
	if id == "":
		_amb.stop()
		return
	var s := _stream(AMB_DIR % id, true)
	if _amb.stream != s or not _amb.playing:
		_amb.stream = s
		_amb.volume_db = -14.0
		_amb.play()


## Mengubah volume hanya bila terdengar bedanya. Tiap perubahan membuat mesin mengganti data yang sedang dibaca utas audio.
func loud(p: AudioStreamPlayer, db: float) -> void:
	if absf(p.volume_db - db) > 0.05:
		p.volume_db = db


## Meredam musik sementara (dialog, momen penting).
func duck(on: bool) -> void:
	_duck = 1.0 if on else 0.0


func _process(delta: float) -> void:
	_threat = move_toward(_threat, _threat_goal, delta * (1.6 if _threat_goal > _threat else 0.35))
	var base := -7.0 - _duck * 5.0
	loud(_music, move_toward(_music.volume_db, base - _threat * 3.0, delta * 30.0))
	loud(_music_old, move_toward(_music_old.volume_db, -60.0, delta * 40.0))
	if _music_old.playing and _music_old.volume_db <= -55.0:
		_music_old.stop()
	if _combat.playing:
		loud(_combat, linear_to_db(maxf(_threat, 0.0001)) + base - 1.0)
