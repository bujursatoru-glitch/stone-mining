extends BossPattern
## Spora memenuhi arena kecuali dua lingkaran bersih. Lingkaran amannya ditandai hijau; pindah ke sana sebelum udara tertutup.

const WARN := 1.7

var _safe: Array[Vector2] = []
var _done := false
var _ring: SafeRing


func enter() -> void:
	_done = false
	_safe.clear()
	b.play("windup", 0.6, true)
	Sound.play("desis", 4.0)
	for s: float in [-0.27, 0.27]:
		_safe.append(b.in_arena(b.arena.get_center() + Vector2(b.arena.size.x * s, randf_range(0.0, 0.3) * b.arena.size.y), 50.0))
	_ring = SafeRing.new()
	_ring.spots = _safe
	_ring.life = WARN + 3.6
	Router.world.level.add_child(_ring)


func tick(t: float, _delta: float) -> bool:
	if t > WARN and not _done:
		_done = true
		b.play("attack", 1.0, true)
		Events.shake.emit(0.4)
		var step := 74.0
		var y := b.arena.position.y + 40.0
		while y < b.arena.end.y - 10.0:
			var x := b.arena.position.x + 40.0
			while x < b.arena.end.x - 10.0:
				var at := Vector2(x, y)
				if _safe.all(func(s: Vector2) -> bool: return s.distance_to(at) > 66.0):
					SporeCloud.put(at, 42.0, 3.4, true)
				x += step
			y += step * 0.72
	return t > WARN + 1.2


class SafeRing extends Node2D:
	## Tanda hijau tempat berlindung.
	var spots: Array[Vector2] = []
	var life := 5.0
	var _t := 0.0

	func _ready() -> void:
		z_index = -7

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t > life:
			queue_free()

	func _draw() -> void:
		var a := clampf(life - _t, 0.0, 1.0) * (0.7 + 0.3 * sin(_t * 8.0))
		for s in spots:
			draw_set_transform(s, 0.0, Vector2(1.0, Telegraph.SQUASH))
			draw_circle(Vector2.ZERO, 46.0, Color(0.4, 1.0, 0.7, 0.14 * a))
			draw_arc(Vector2.ZERO, 46.0, 0.0, TAU, 30, Color(0.6, 1.0, 0.8, a), 2.0)
