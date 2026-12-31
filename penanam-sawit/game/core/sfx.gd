extends Node
## Musik, efek, dan suara suasana. Volume mengikuti Settings.

var _bank := {}
var _pool: Array[AudioStreamPlayer] = []
var _music: Array[AudioStreamPlayer] = []
var _cur := 0
var _track := ""
var _rekaman: AudioStreamPlayer
var redam := 1.0                   ## musik dan suasana dipelankan selama ada rekaman yang harus terdengar jelas
var _amb := {}
var _amb_goal := {}
var _last := {}
var enabled := true


func _ready() -> void:
	enabled = DisplayServer.get_name() != "headless"
	var batas := AudioEffectHardLimiter.new()          # galon, tawa, dan musik yang bertumpuk tidak sampai pecah
	batas.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, batas)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		_music.append(p)


func _load(n: String) -> AudioStream:
	if not _bank.has(n):
		var path := "res://audio/%s.ogg" % n
		_bank[n] = load(path) if ResourceLoader.exists(path) else null
	return _bank[n]


## `nada` menggeser tinggi suara, misalnya untuk membedakan suara orang.
func play(n: String, vol := 1.0, pitch := 0.06, nada := 1.0) -> void:
	if not enabled or Settings.values.efek * Settings.values.utama <= 0.01:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last.get(n, -1000)) < 45:
		return
	_last[n] = now
	var st := _load(n)
	if st == null:
		return
	for p in _pool:
		if not p.playing:
			p.stream = st
			p.volume_db = linear_to_db(maxf(0.001, vol * Settings.values.efek * Settings.values.utama))
			p.pitch_scale = nada * (1.0 + randf_range(-pitch, pitch))
			p.play()
			return


## Rekaman panjang yang diputar utuh, misalnya suara adegan DRAMOK di halaman. `n` kosong menghentikannya. Ikut berhenti sebentar saat permainan dijeda.
func rekaman(n: String, vol := 1.0) -> void:
	if _rekaman == null:
		_rekaman = AudioStreamPlayer.new()
		add_child(_rekaman)
	_rekaman.stop()
	var st := _load(n) if n != "" and enabled else null
	if st == null: return
	_rekaman.stream = st
	keras_rekaman(vol)
	_rekaman.play()


func keras_rekaman(vol: float) -> void:
	if _rekaman != null: _rekaman.volume_db = linear_to_db(maxf(0.0001, vol * Settings.values.efek * Settings.values.utama))


## Detik yang sedang terdengar, atau -1 kalau tidak ada yang diputar.
func detik_rekaman() -> float:
	return _rekaman.get_playback_position() + AudioServer.get_time_since_last_mix() if _rekaman != null and _rekaman.playing and not _rekaman.stream_paused else -1.0


func music(n: String) -> void:
	if n == _track or not enabled:
		return
	_track = n
	_cur = 1 - _cur
	var p := _music[_cur]
	var st := _load("musik_" + n) if n != "" else null
	if st == null:
		p.stop()
		return
	if st is AudioStreamOggVorbis:
		st.loop = true
	p.stream = st
	p.volume_db = -50.0
	p.play()


## Suara latar menerus: hujan, sungai, burung, jangkrik, mesin. level 0..1.
func ambience(n: String, level: float) -> void:
	_amb_goal[n] = level


## Langkah kaki menurut permukaan: tanah, rumput, papan atau aspal, dan becek saat basah.
func step(muka: String, basah: float) -> void:
	var n := "langkah"
	if muka in ["l", "p"] or (basah > 0.45 and muka in ["t", "s", "k", "y"]):
		n = "langkah_becek"
	elif muka in ["r", "h", "k"]:
		n = "langkah_rumput"
	elif muka in ["a", "b"]:
		n = "langkah_keras"
	play(n, 0.32, 0.14)


## Mesin yang terus berbunyi. Nadanya mengikuti laju.
func engine(kind: String, level: float, pitch: float) -> void:
	_amb_goal["mesin_" + kind] = level
	if _amb.has("mesin_" + kind):
		var a: AudioStreamPlayer = _amb["mesin_" + kind]
		a.pitch_scale = lerpf(a.pitch_scale, pitch, 0.12)


func _process(delta: float) -> void:
	if not enabled:
		return
	if _rekaman != null: _rekaman.stream_paused = Game.paused
	for i in 2:
		var goal: float = Settings.values.musik * Settings.values.utama * 0.75 * redam if i == _cur and _track != "" else 0.0
		var p := _music[i]
		if not p.playing:
			continue
		var v := move_toward(db_to_linear(p.volume_db), goal, delta * 0.45)
		p.volume_db = linear_to_db(maxf(0.0001, v))
		if goal == 0.0 and v < 0.002 and i != _cur:
			p.stop()
	for n in _amb_goal:
		var goal: float = _amb_goal[n] * Settings.values.suasana * Settings.values.utama * redam
		if not _amb.has(n):
			if goal <= 0.01:
				continue
			var st := _load("latar_" + n)
			if st == null:
				continue
			if st is AudioStreamOggVorbis:
				st.loop = true
			var p := AudioStreamPlayer.new()
			p.stream = st
			p.volume_db = -60.0
			add_child(p)
			_amb[n] = p
		var a: AudioStreamPlayer = _amb[n]
		var v := move_toward(db_to_linear(a.volume_db), goal, delta * 0.5)
		a.volume_db = linear_to_db(maxf(0.0001, v))
		if v > 0.003 and not a.playing:
			a.play()
		elif v <= 0.003 and a.playing and goal <= 0.01:
			a.stop()
