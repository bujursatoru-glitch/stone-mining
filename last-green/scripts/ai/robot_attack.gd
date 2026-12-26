class_name RobotAttack
extends RefCounted
## Cara tiap jenis robot menyerang. Alurnya sama untuk semua: ancang-ancang (windup) -> aktif -> pemulihan.

var r: Robot
var committed := false  ## setelah ini serangan tidak bisa dibatalkan lagi


static func make(id: StringName) -> RobotAttack:
	match id:
		&"crawler": return CrawlerAttack.new()
		&"sentinel": return SentinelAttack.new()
		&"drone": return DroneAttack.new()
	return RobotAttack.new()


## Jarak yang ingin dijaga saat mengejar.
func keep_distance() -> float:
	return r.data.attack_range * 0.7


func ready_to_attack(dist: float) -> bool:
	return dist < r.data.attack_range and r.senses.sees


func begin() -> void:
	pass


## t = detik sejak serangan dimulai. Kembalikan true ketika selesai.
func tick(_t: float, _delta: float) -> bool:
	return true


func cancel() -> void:
	r.hitbox.deactivate()
	r.telegraph.stop()


class CrawlerAttack extends RobotAttack:
	## Merunduk lalu menerkam lurus ke tempat pemain berdiri.
	var _dir := Vector2.DOWN
	var _jumped := false

	func begin() -> void:
		committed = false
		_jumped = false
		_dir = (r.prey().global_position - r.global_position).normalized()
		r.face(_dir)
		r.play("windup", 1.0, true)
		r.telegraph.line(r.global_position, 66.0, 18.0, _dir.angle(), r.data.windup)
		Sound.play_at("crawler", r.global_position)

	func tick(t: float, delta: float) -> bool:
		if t < r.data.windup:
			r.stop_moving(delta)
			r.telegraph.global_position = r.global_position
			return false
		if not _jumped:
			_jumped = true
			committed = true
			r.play("attack", 1.0, true)
			r.hitbox.set_circle(13.0, _dir * 8.0 + Vector2(0, -9))
			r.hitbox.activate({"damage": r.data.damage, "knockback": 150.0, "from": r.global_position, "heavy": false, "source": r})
			Fx.spawn("dust_s", r.global_position)
			Sound.play_at("ayun1", r.global_position, -2.0)
		r.velocity = _dir * 268.0 * (1.0 - (t - r.data.windup) / (r.data.active + 0.1) * 0.6)
		return t > r.data.windup + r.data.active


class SentinelAttack extends RobotAttack:
	## Membidik dengan garis merah, lalu menembakkan peluru energi. Jeda setelah tembakan adalah celahnya.
	var _shots := 0
	var _aim := 0.0

	func keep_distance() -> float:
		return 105.0

	func begin() -> void:
		committed = false
		_shots = 0
		_aim = _to_prey().angle()
		r.play("windup", 1.0, true)
		Sound.play_at("isi_tembak", r.global_position)
		r.telegraph.line(_muzzle_floor(), 190.0, 7.0, _aim, r.data.windup)

	func _to_prey() -> Vector2:
		return r.prey().global_position - r.global_position

	func _muzzle_floor() -> Vector2:
		return r.global_position + Vector2.from_angle(_aim) * 14.0

	func tick(t: float, delta: float) -> bool:
		r.stop_moving(delta)
		if t < r.data.windup:
			# Bidikan mengikuti pemain, lalu terkunci di 35% terakhir supaya bisa dihindari.
			if t < r.data.windup * 0.65 and r.prey():
				_aim = rotate_toward(_aim, _to_prey().angle(), delta * 3.2)
				r.face(Vector2.from_angle(_aim))
				r.play("windup")
				r.telegraph._angle = _aim
				r.telegraph.global_position = _muzzle_floor()
			return false
		var i := int((t - r.data.windup) / 0.17)
		if i >= _shots and _shots < 2:
			_shots += 1
			committed = true
			r.play("attack", 1.0, true)
			var dir := Vector2.from_angle(_aim + (0.10 if _shots == 2 else 0.0) * (1.0 if randf() < 0.5 else -1.0))
			Router.world.shoot(r.global_position + dir * 16.0, dir, 235.0, r.data.damage, r)
			Sound.play_at("tembak", r.global_position)
		return t > r.data.windup + r.data.active + 0.34


class DroneAttack extends RobotAttack:
	## Memindai lalu memanggil robot lain; sengatannya sendiri lemah.
	var _done := false

	func keep_distance() -> float:
		return 84.0

	func begin() -> void:
		committed = false
		_done = false
		r.play("attack", 1.0, true)
		Sound.play_at("pindai", r.global_position)
		r.telegraph.circle(r.prey().global_position, 24.0, r.data.windup)

	func tick(t: float, delta: float) -> bool:
		r.stop_moving(delta)
		if t < r.data.windup:
			return false
		if not _done:
			_done = true
			var at := r.telegraph.global_position
			Fx.spawn("ping", r.global_position, 0.0, true)
			Fx.spawn("zap", at + Vector2(0, -8))
			Sound.play_at("setrum", at, -6.0)
			Events.noise.emit(at, 330.0, &"alarm")
			r.hitbox.set_circle(20.0, at - r.global_position)
			r.hitbox.activate({"damage": r.data.damage, "knockback": 60.0, "from": at, "heavy": false, "source": r})
		return t > r.data.windup + r.data.active
