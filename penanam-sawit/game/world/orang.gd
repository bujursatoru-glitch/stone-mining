class_name Orang
extends Node2D
## Sprite orang atau kendaraan beserta animasinya. Dipakai pemain, warga, dan pekerja.

var who := "petani"
var dir := "d"
var flip := false
var anim := "idle"
var body := Sprite2D.new()
var vehicle := ""
var _t := 0.0
var _shown := ""
var _blink := 0.0


func _init(w := "petani") -> void:
	who = w
	add_child(body)
	_blink = randf_range(1.0, 4.0)
	show_frame()


func face(v: Vector2) -> void:
	if v.length_squared() < 0.0001:
		return
	if absf(v.x) >= absf(v.y) * 0.9:
		dir = "s"
		flip = v.x < 0.0
	else:
		dir = "d" if v.y > 0.0 else "u"
		flip = false


func facing() -> Vector2:
	return {"d": Vector2.DOWN, "u": Vector2.UP}.get(dir, Vector2.LEFT if flip else Vector2.RIGHT)


func set_anim(a: String) -> void:
	if a != anim:
		anim = a
		_t = 0.0


## Majukan animasi. fps menurut jenis gerak. Kembali true kalau satu putaran selesai.
func advance(delta: float, fps: float) -> bool:
	_t += delta * fps
	_blink -= delta
	show_frame()
	return _t >= Art.frames("%s/%s/%s" % [who, anim, dir])


func show_frame() -> void:
	var img: String
	if vehicle != "":
		img = "%s/%s" % [vehicle, dir]
	else:
		var pre := "%s/%s/%s" % [who, anim, dir]
		var n := Art.frames(pre)
		if n == 0:
			pre = "%s/idle/%s" % [who, dir]
			n = Art.frames(pre)
		img = "%s/%d" % [pre, int(_t) % maxi(1, n)]
		if anim == "idle" and _blink < 0.0:
			if _blink < -0.13:
				_blink = randf_range(1.8, 5.0)
			elif dir != "u" and Art.has("%s/blink/%s/0" % [who, dir]):
				img = "%s/blink/%s/0" % [who, dir]
	if img != _shown:
		_shown = img
		Art.put(body, img)
	body.scale.x = -1.0 if flip else 1.0
