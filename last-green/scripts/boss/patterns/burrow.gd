extends BossPattern
## Menyelam, lalu menggigit dari bawah tanah. Tanda di lantai mengikuti pemain sebentar lalu terkunci: saat itulah menghindar.
## Gigitan yang meleset membuat kepalanya tertahan di atas tanah.

const DIVE := 0.55
const FOLLOW := 0.8
const LOCK := 0.42

var _stage := 0
var _clock := 0.0
var _at := Vector2.ZERO
var _bites := 0
var _dust := 0.0


func enter() -> void:
	_stage = 0
	_clock = 0.0
	_bites = 1 if b.phase < 3 else 2
	b.play("crouch", 1.0, true)
	Sound.play("akar", 2.0)


func exit() -> void:
	super()
	b.veiled = false
	b.exposed = false
	b.sprite.visible = true
	b.shadow.visible = true
	b.global_position = b.home


func tick(_t: float, delta: float) -> bool:
	_clock += delta
	match _stage:
		0:
			if _clock > DIVE:
				b.veiled = true
				b.sprite.visible = false
				b.shadow.visible = false
				Fx.spawn("leaf_burst", b.global_position)
				Fx.spawn("dust", b.global_position)
				_next(1)
				_at = b.in_arena(b.prey().global_position, 40.0)
				b.telegraph.circle(_at, 46.0, FOLLOW + LOCK)
		1:
			_dust -= delta
			if _clock < FOLLOW:
				_at = b.in_arena(_at.move_toward(b.prey().global_position, 170.0 * delta), 40.0)
				b.telegraph.aim(_at, 0.0)
			if _dust <= 0.0:
				_dust = 0.12
				Fx.spawn("dust_s", _at + Vector2(randf_range(-16, 16), randf_range(-8, 8)))
				Events.shake.emit(0.1)
			if _clock > FOLLOW + LOCK:
				b.veiled = false
				b.global_position = _at
				b.sprite.visible = true
				b.shadow.visible = true
				b.play("attack", 1.0, true)
				b.blast(_at, 46.0, 26.0, 300.0, true)
				Fx.spawn("slam", _at, 0.0, true, Color.WHITE, 1.2)
				Fx.crack(_at)
				Sound.play("rahang", 3.0)
				Events.shake.emit(0.8)
				Settings.vibrate(80)
				_bites -= 1
				_next(2)
		2:
			if _clock > 0.4 and not b.exposed and _bites <= 0:
				b.exposed = true
				b.play("stun", 1.0, true)
				Events.toast.emit(tr("ui.kepala_tertahan"), &"i_petir")
			if _bites > 0 and _clock > 0.55:
				b.veiled = true
				b.sprite.visible = false
				b.shadow.visible = false
				Fx.spawn("leaf_burst", b.global_position)
				_next(1)
				_at = b.in_arena(b.prey().global_position, 40.0)
				b.telegraph.circle(_at, 46.0, FOLLOW + LOCK)
			elif _clock > [3.8, 3.0, 2.6, 2.4][Game.difficulty]:
				b.exposed = false
				b.play("crouch", 1.0, true)
				_next(3)
		3:
			if _clock > 0.5:
				Fx.spawn("leaf_burst", b.global_position)
				return true
	return false


func _next(stage: int) -> void:
	_stage = stage
	_clock = 0.0
