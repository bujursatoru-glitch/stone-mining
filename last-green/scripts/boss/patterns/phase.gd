extends BossPattern
## Cermin Rift Step: hilang dalam asap lalu muncul di samping pemain. Tanda di lantai menunjukkan tempat munculnya.

const GONE := 0.75

var _at := Vector2.ZERO
var _out := false
var _n := 0
var _since := 0.0


func enter() -> void:
	_n = 0
	_vanish()


func _vanish() -> void:
	_out = false
	b.veiled = true
	b.velocity = Vector2.ZERO
	b.sprite.visible = false
	Fx.spawn("abs_ubah", b.global_position + Vector2(0, -18), 0.0, false, Color(0.7, 0.95, 1.5))
	Sound.play("abs_rift")
	var p := b.prey()
	var back := -p.dir_vector() if _n == 0 else p.dir_vector().rotated(PI / 2.0 * (1.0 if randf() < 0.5 else -1.0))
	_at = b.in_arena(p.global_position + back * 46.0, 34.0)
	b.telegraph.circle(_at, 46.0, GONE)
	_since = 0.0


func exit() -> void:
	super()
	b.veiled = false
	b.sprite.visible = true


func tick(_t: float, delta: float) -> bool:
	_since += delta
	if not _out and _since >= GONE:
		_out = true
		b.global_position = _at
		b.veiled = false
		b.sprite.visible = true
		b.face(b.prey().global_position - _at)
		b.play("attack3", 1.4, true)
		b.blast(_at, 46.0, 17.0, 230.0, true)
		Fx.spawn("abs_ledak", _at, 0.0, true, Color(0.6, 0.9, 1.5), 0.6)
		Fx.spawn("abs_ubah", _at + Vector2(0, -18), 0.0, false, Color(0.7, 0.95, 1.5))
		Sound.play("abs_ledak", -5.0)
		Events.shake.emit(0.4)
	if _out and _since > GONE + (0.45 if _n < b.phase - 1 else 1.0):
		_n += 1
		if _n >= b.phase:
			return true
		_vanish()
	return false
