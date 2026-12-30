class_name Langit
extends CanvasLayer
## Hujan, kabut, angin, dan petir di ruang layar.

const DROPS := 190

signal guntur

var rain := 0.0
var fog := 0.0
var cam := Vector2.ZERO
var light: Cahaya
var _drops := PackedVector2Array()
var _node := Node2D.new()
var _fog := ColorRect.new()
var _next_bolt := 6.0
var _size := Vector2(640, 360)
var _last := Vector2.INF
var _hangat := 3
var _kawanan: Array = []           ## burung yang pulang saat senja: [letak, laju, geser kepakan]
var _langit_burung := Node2D.new()
var _jeda_burung := 4.0


func _init(l: Cahaya) -> void:
	layer = 2
	light = l
	for i in DROPS:
		_drops.append(Vector2(randf(), randf()))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.016
	var tex := ImageTexture.create_from_image(noise.get_seamless_image(128, 128))
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/kabut.gdshader")
	m.set_shader_parameter("derau", tex)
	_fog.material = m
	_fog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fog)
	_node.draw.connect(_draw_rain)
	add_child(_node)
	_langit_burung.draw.connect(_draw_burung)
	add_child(_langit_burung)


func tick(delta: float, s: GameState, size: Vector2, cam_: Vector2, fx: Fx, view: Rect2) -> void:
	_size = size
	cam = cam_
	var goal: float = {"hujan": 0.45, "deras": 1.0, "petir": 0.85}.get(s.weather, 0.0)
	rain = move_toward(rain, goal, delta * 0.4)
	fog = move_toward(fog, (1.0 if s.hour < 12.0 or s.hour > 18.0 else 0.6) if s.weather == "kabut" else 0.0, delta * 0.2)
	_hangat = maxi(0, _hangat - 1)
	_fog.visible = fog > 0.01 or _hangat > 0        # dua bingkai pertama digambar kosong supaya penyusunan shadernya tidak menyendat nanti
	if _fog.visible:
		_fog.material.set_shader_parameter("kuat", fog)
		_fog.material.set_shader_parameter("geser", cam)
		_fog.material.set_shader_parameter("ukuran", size)
	if s.weather == "petir":
		_next_bolt -= delta
		if _next_bolt <= 0.0:
			_next_bolt = randf_range(6.0, 17.0)
			if Settings.values.kilat:
				light.flash = 1.0
			Sfx.play("petir", 0.9)
			guntur.emit()
	elif s.weather == "mendung" and s.langit.get("jenis", "") in ["petir", "deras"]:      # guruh jauh sebelum badainya sampai
		_next_bolt -= delta
		if _next_bolt <= 0.0:
			_next_bolt = randf_range(14.0, 30.0)
			Sfx.play("petir", 0.22)
	if s.weather == "angin" and randf() < delta * 16.0:
		fx.add("ui/daun_kecil", Vector2(view.position.x - 8, randf_range(view.position.y, view.end.y)), Vector2(randf_range(130, 210), randf_range(-14, 30)), 4.0, Color("cfe08a"))
	elif s.weather == "kemarau" and randf() < delta * 3.0:
		fx.add("ui/debu", Vector2(randf_range(view.position.x, view.end.x), randf_range(view.position.y, view.end.y)), Vector2(26, -3), 2.6, Color(1, 0.9, 0.7, 0.35))
	elif randf() < delta * 0.9 and rain <= 0.0:
		fx.add("ui/daun_kecil", Vector2(randf_range(view.position.x, view.end.x), view.position.y - 4), Vector2(randf_range(8, 26), randf_range(16, 28)), 6.0, Color("9fc25c"))
	_node.visible = rain > 0.01
	if _node.visible:
		var shift := (cam - _last) / size if _last != Vector2.INF else Vector2.ZERO
		for i in DROPS:
			var d := _drops[i]
			d.y += delta * (1.7 + (i % 5) * 0.16) - shift.y
			d.x -= delta * 0.22 + shift.x
			if d.y > 1.05:
				d.x = randf() * 1.15
			_drops[i] = Vector2(fposmod(d.x, 1.15), fposmod(d.y + 0.05, 1.1) - 0.05)
		_node.queue_redraw()
	_burung(delta, s, cam - _last if _last != Vector2.INF else Vector2.ZERO)
	_last = cam


## Kawanan burung melintas pulang ke hutan setiap senja, dan berangkat lagi saat fajar.
func _burung(delta: float, s: GameState, geser: Vector2) -> void:
	_jeda_burung -= delta
	if _jeda_burung <= 0.0 and _kawanan.is_empty():
		_jeda_burung = randf_range(12.0, 26.0)
		if rain <= 0.02 and Settings.rinci("vfx") > 0 and maxf(Cahaya.senja(s.hour), Cahaya.fajar(s.hour)) > 0.25:
			var ke := 1.0 if s.hour > 12.0 else -1.0
			var at := Vector2(-20.0 if ke > 0.0 else _size.x + 20.0, randf_range(0.10, 0.62) * _size.y)
			for i in randi_range(5, 11):
				var baris := (i + 1) / 2 * (1 if i % 2 == 0 else -1)
				_kawanan.append([at + Vector2(-absf(baris) * 15.0 * ke, baris * 9.0) + Vector2(randf_range(-3, 3), randf_range(-3, 3)), Vector2(ke * 64.0, -9.0), randf() * 6.0])
	if _kawanan.is_empty():
		return
	var ada := false
	for b in _kawanan:
		b[0] += b[1] * delta - geser
		ada = ada or b[0].x > -160.0 and b[0].x < _size.x + 160.0
	if not ada: _kawanan.clear()
	_langit_burung.queue_redraw()


func _draw_burung() -> void:
	var t := Time.get_ticks_msec() * 0.009
	for b in _kawanan:
		var p: Vector2 = b[0].round()
		var y := roundf(sin(t + b[2]) * 2.4)
		var c := Color(0.12, 0.09, 0.16, 0.82)
		_langit_burung.draw_rect(Rect2(p, Vector2(2, 1)), c)
		for x: float in [-1.0, 1.0]:
			_langit_burung.draw_rect(Rect2(p + Vector2(0.0 if x < 0.0 else 1.0, 0) + Vector2(x * 2.0, -y * 0.5).round(), Vector2(2, 1)), c)
			_langit_burung.draw_rect(Rect2(p + Vector2(0.0 if x < 0.0 else 1.0, 0) + Vector2(x * 4.0, -y).round(), Vector2(2, 1)), c)


func _draw_rain() -> void:
	var n := int(DROPS * rain * [0.45, 0.75, 1.0][Settings.rinci("vfx")])
	var pts := PackedVector2Array()
	for i in n:
		var a := _drops[i] * _size
		pts.append(a)
		pts.append(a + Vector2(-2.0, 11.0 + i % 4))
	if pts.size() >= 2:
		_node.draw_multiline(pts, Color(0.78, 0.88, 0.97, 0.42), 1.0)
	for i in n / 3:
		var q := _drops[(i * 7 + int(Time.get_ticks_msec() / 90)) % DROPS] * _size
		_node.draw_rect(Rect2(q.round(), Vector2(3, 1)), Color(0.86, 0.94, 1.0, 0.4))
