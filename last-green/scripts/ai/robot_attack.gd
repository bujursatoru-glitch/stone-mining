class_name RobotAttack
extends RefCounted
## Watak satu jenis musuh: cara mengejar, menyerang, bertahan, dan mati. Tiap jenis satu file di scripts/ai/kits/.
## Alur serangan selalu sama supaya bisa dipelajari: ancang-ancang (windup) -> aktif -> pemulihan.

## Semua lawan yang bisa masuk arsip makhluk.
const KINDS := ["drone", "crawler", "sentinel", "hound", "bulwark", "weaver", "reclaimer", "stalker", "grazer", "sporeling", "rift", "matriarch", "bloom", "maw", "rootbound", "grafted", "choir",
	"brute", "motherspore", "greenmaw", "saint", "avatar", "glassback", "pulse", "railstalk", "mirror", "lasthost"]

var r: Robot
var committed := false  ## setelah ini serangan tidak bisa dibatalkan lagi


static func make(id: StringName) -> RobotAttack:
	return (load("res://scripts/ai/kits/%s.gd" % id) as GDScript).new()


# ---------------------------------------------------------------- kait yang boleh diganti
func first_state() -> String:
	return "patrol"


func on_deploy() -> void:
	pass


## Dipanggil tiap bingkai selama hidup, apa pun keadaannya.
func passive(_delta: float) -> void:
	pass


## Jarak yang ingin dijaga saat mengejar.
func keep_distance() -> float:
	return r.data.attack_range * 0.7


func ready_to_attack(dist: float) -> bool:
	return dist < r.data.attack_range and r.senses.sees


## Gerakan mengejar khusus. Kembalikan true bila sudah ditangani di sini.
func chase(_delta: float, _dist: float) -> bool:
	return false


## Pengali kerusakan yang diterima: < 0.2 berarti tertangkis, > 1 berarti mengenai titik lemah.
func hit_factor(_info: Dictionary) -> float:
	return 1.0


func on_hit(_info: Dictionary) -> void:
	pass


## Kembalikan true bila suara ini sudah ditangani dengan cara khusus.
func on_noise(_at: Vector2, _radius: float, _kind: StringName) -> bool:
	return false


func on_destroyed() -> void:
	pass


func begin() -> void:
	pass


## t = detik sejak serangan dimulai. Kembalikan true ketika selesai.
func tick(_t: float, _delta: float) -> bool:
	return true


func cancel() -> void:
	r.hitbox.deactivate()
	r.telegraph.stop()


# ---------------------------------------------------------------- alat bantu
func to_prey() -> Vector2:
	return r.prey().global_position - r.global_position


func world() -> GameWorld:
	return Router.world


## Menyalakan kotak serang di depan badan.
func strike(radius: float, offset: Vector2, knock := 150.0, k := 1.0, heavy := false) -> void:
	r.hitbox.set_circle(radius, offset + Vector2(0, -9))
	r.hitbox.activate({"damage": r.data.damage * k, "knockback": knock, "from": r.global_position, "heavy": heavy, "source": r})


## Melukai pemain bila berdiri di dalam lingkaran lantai.
func blast(at: Vector2, radius: float, k := 1.0, knock := 150.0, heavy := false) -> bool:
	var p := r.prey()
	if p == null or not Telegraph.inside(p.global_position - at, radius):
		return false
	return p.take_hit({"damage": r.data.damage * k, "knockback": knock, "from": at, "heavy": heavy, "source": r})


func from_front(info: Dictionary, half_angle := 75.0) -> bool:
	var v: Vector2 = info.from - r.global_position
	return absf(angle_difference(v.angle(), r.look_dir().angle())) < deg_to_rad(half_angle)
