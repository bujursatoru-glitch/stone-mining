extends BossPattern
## Garis listrik melintang di seluruh arena. Fase awal hanya mendatar; fase lanjut disusul garis tegak.

const WARN := 1.05

var _wave := 0
var _rows: Array = []


func enter() -> void:
	_wave = 0
	_rows.clear()
	b.velocity = Vector2.ZERO
	b.play("windup", 0.8, true)
	Sound.play("setrum", -4.0)
	_lay(false)


func _lay(vertical: bool) -> void:
	_rows.clear()
	var box := b.arena
	var p := b.prey().global_position
	var span := box.size.x if vertical else box.size.y
	var n := 4 if vertical else 3
	var shift := randf_range(0.0, 1.0)
	for i in n:
		var c := fposmod((i + shift) / n, 1.0) * (span - 60.0) + 30.0
		if i == 0:  # satu garis selalu mengarah ke pemain
			c = (p.x - box.position.x) if vertical else (p.y - box.position.y)
		var at := Vector2(box.position.x + c, box.position.y + 6.0) if vertical else Vector2(box.position.x + 6.0, box.position.y + c)
		b.mark().line(at, (box.size.y if vertical else box.size.x) - 12.0, 24.0, PI / 2.0 if vertical else 0.0, WARN)
		_rows.append([vertical, at])


func tick(t: float, _delta: float) -> bool:
	if t > WARN * (_wave + 1) + 0.25 * _wave and not _rows.is_empty():
		_fire()
		_wave += 1
		if _wave < (1 if b.phase == 1 else 2):
			_lay(_wave % 2 == 1)
	return _rows.is_empty() and t > (WARN + 0.25) * _wave + 0.35


func _fire() -> void:
	Sound.play("setrum", 2.0)
	Events.shake.emit(0.35)
	b.play("attack", 1.0, true)
	var p := b.prey().global_position
	for r: Array in _rows:
		var vertical: bool = r[0]
		var at: Vector2 = r[1]
		var far := absf(p.x - at.x) if vertical else absf(p.y - at.y)
		if far < 15.0 and b.arena.has_point(p):
			b.prey().take_hit({"damage": 15.0, "knockback": 60.0, "from": p + (Vector2(at.x - p.x, 0.1) if vertical else Vector2(0.1, at.y - p.y)), "heavy": false, "source": b})
		var length := b.arena.size.y if vertical else b.arena.size.x
		for i in int(length / 62.0):
			Fx.spawn("zap", at + (Vector2(0, 34 + 62 * i) if vertical else Vector2(34 + 62 * i, 0)) + Vector2(0, -6), 0.0, false, Color.WHITE, 1.2)
	_rows.clear()
