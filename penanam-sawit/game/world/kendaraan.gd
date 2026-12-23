class_name Kendaraan
extends Node2D
## Satu kendaraan di dunia: yang diparkir pemain, atau lalu lintas warga.

var body := Sprite2D.new()
var varian := ""
var arah16 := 4
var pos := Vector2.ZERO
var solid := Rect2()
var _shown := ""
var _roda := 0.0
var _bob := 0.0


func _init(v: String, at: Vector2, arah := 4) -> void:
	add_child(body)
	varian = v
	pos = at
	arah16 = arah
	position = at.round()
	show_frame()


func show_frame() -> void:
	var a := arah16 if arah16 <= 8 else 16 - arah16
	var pre := "k/%s/%d" % [varian, a]
	var img := "%s/%d" % [pre, int(_roda) % maxi(1, Art.frames(pre))]
	if img != _shown:
		_shown = img
		Art.put(body, img)
	body.scale.x = -1.0 if arah16 > 8 else 1.0


func roll(delta: float, px: float, rough: float) -> void:
	_roda = fposmod(_roda + px / (11.0 if varian.begins_with("sepeda") else 4.5), 64.0)
	_bob += px * 0.11 + delta * 7.0
	body.position.y = -roundf(absf(sin(_bob)) * (rough * 2.0 if px > 0.1 else 0.0))
	show_frame()
