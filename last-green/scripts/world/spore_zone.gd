@tool
class_name SporeZone
extends Node2D
## Area berspora. Paparan naik selama pemain di dalam; masker memperlambatnya. Mati selamanya bila syaratnya terpenuhi.

@export var size := Vector2(120, 90)
@export var rate := 9.0
## Zona hilang setelah penanda ini aktif (misalnya kipas dinyalakan).
@export var off_flag := ""

var _t := 0.0
var _next := 0.0


func _ready() -> void:
	z_index = 4


func live() -> bool:
	return off_flag == "" or not Game.flag(off_flag)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_t += delta
	visible = live()
	if not visible or Router.world == null or Router.world.player == null:
		return
	var p := Router.world.player
	var d := (p.global_position - global_position) / (size / 2.0)
	if d.length() < 1.0:
		Game.exposure = minf(Game.exposure + rate * delta * (0.35 if Game.flag("punya_masker") else 1.0), 100.0)
		if not Game.flag("tahu_spora"):
			Game.set_flag(&"tahu_spora")
			Events.toast.emit(tr("ui.zona_spora"), &"i_hati")
	if absf(p.global_position.x - global_position.x) < 400.0 and absf(p.global_position.y - global_position.y) < 260.0:
		queue_redraw()
		_next -= delta
		if _next <= 0.0:
			_next = 0.5 if Settings.effects() > 0 else 1.1
			Fx.spawn("spora", global_position + Vector2(randf_range(-0.4, 0.4) * size.x, randf_range(-0.4, 0.4) * size.y), 0.0, false, Color(1, 1, 1, 0.8))


func _draw() -> void:
	for i in 22:
		var a := i * 2.399 + _t * 0.05
		var r := sqrt((i + 0.5) / 22.0)
		var p := Vector2(cos(a), sin(a)) * r * size * 0.48 + Vector2(sin(_t * 0.9 + i) * 5.0, -fmod(_t * 7.0 + i * 13.0, 26.0))
		draw_rect(Rect2(p.round(), Vector2(2, 2) if i % 3 == 0 else Vector2.ONE), Color(0.78, 0.95, 0.42, 0.5 + 0.35 * sin(_t * 2.0 + i)))
