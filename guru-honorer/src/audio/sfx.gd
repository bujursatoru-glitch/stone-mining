extends Node
## Autoload "Sfx": musik berlapis, suasana menurut tempat/cuaca, dan efek.

var _m: Array[AudioStreamPlayer] = []
var _mi := 0
var _musik := ""
var _amb := {}
var _pool: Array[AudioStreamPlayer] = []
var _pi := 0
var _mot := AudioStreamPlayer.new()
var _c := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["Musik", "Suasana", "Efek"]: if AudioServer.get_bus_index(n) < 0: var i := AudioServer.bus_count; AudioServer.add_bus(i); AudioServer.set_bus_name(i, n); AudioServer.set_bus_send(i, "Master")
	for i in 2: var p := AudioStreamPlayer.new(); p.bus = "Musik"; p.volume_db = -60; add_child(p); _m.append(p)
	for n in ["siang", "malam", "hujan", "kelas", "sungai"]: var p := AudioStreamPlayer.new(); p.bus = "Suasana"; p.volume_db = -60; p.stream = _s("amb_" + n); add_child(p); _amb[n] = [p, 0.0]
	for i in 10: var p := AudioStreamPlayer.new(); p.bus = "Efek"; add_child(p); _pool.append(p)
	_mot.bus = "Efek"; _mot.stream = _s("motor"); add_child(_mot); Setelan.terapkan()

func _s(n: String) -> AudioStream:
	if not _c.has(n):
		var p := "res://assets/audio/%s.ogg" % n
		_c[n] = load(p) if ResourceLoader.exists(p) else null
		if _c[n] is AudioStreamOggVorbis:
			_c[n].loop = n.begins_with("amb_") or n == "motor" or (n.begins_with("mus_") and n != "mus_hari")
	return _c[n]

func main(n: String, db := 0.0, pitch := 1.0) -> void:
	var s := _s(n); if s == null: return
	var p := _pool[_pi]; _pi = (_pi + 1) % _pool.size(); p.stream = s; p.volume_db = db; p.pitch_scale = pitch; p.play()

func langkah(_p: Vector3, dalam: bool) -> void: main("langkah_ubin" if dalam else "langkah_tanah", randf_range(-15, -11), randf_range(.88, 1.12))
func motor(on: bool) -> void:
	if on: main("starter", -8); _mot.pitch_scale = .8; _mot.volume_db = -14; _mot.play()
	else: _mot.stop()
func motor_laju(k: float, ada: bool) -> void: _mot.pitch_scale = lerpf(_mot.pitch_scale, .8 + k * 1.1 if ada else .5, .08); _vol(_mot, (-15.0 + k * 6) if ada else -60.0, .2)

func musik(n: String) -> void:
	if n == _musik: return
	_musik = n; _mi = 1 - _mi
	if n: _m[_mi].stream = _s("mus_" + n); _m[_mi].volume_db = -40; if _m[_mi].stream: _m[_mi].play()

func suasana(d: Dictionary) -> void: for k: String in _amb: _amb[k][1] = d.get(k, 0.0)

func _vol(p: AudioStreamPlayer, db: float, beda := 0.0) -> void:
	## Volume hanya ditulis bila berubah. Setiap penulisan membuat mesin mengganti data yang sedang dibaca benang suara,
	## dan pada kecepatan bingkai sangat tinggi benang itu pernah membaca data yang sudah dibuang (gim tertutup).
	if absf(p.volume_db - db) > beda: p.volume_db = db

func _process(d: float) -> void:
	for i in 2:
		var t := 0.0 if i == _mi and _musik else -60.0; _vol(_m[i], move_toward(_m[i].volume_db, t, d * (24 if t == 0 else 30)))
		if _m[i].volume_db <= -59 and _m[i].playing: _m[i].stop()
	for k: String in _amb:
		var p: AudioStreamPlayer = _amb[k][0]; var v: float = _amb[k][1]; var t := linear_to_db(maxf(v, .001)); if absf(t - p.volume_db) > .1: p.volume_db = lerpf(p.volume_db, t, 1 - exp(-d * 1.5))
		if v > 0.01 and not p.playing and p.stream: p.play()
		elif v <= .01 and p.playing and p.volume_db < -50: p.stop()
