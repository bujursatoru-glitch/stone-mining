class_name RobotData
extends Resource
## Angka penyeimbang untuk satu jenis musuh (robot, mutan, atau hibrida). File .tres-nya ada di data/characters/.

@export var id: StringName
@export var frames: SpriteFrames
## helix = mesin, mutan = makhluk hidup, hibrida = gabungan keduanya.
@export_enum("helix", "mutan", "hibrida") var family := "helix"
@export var health := 40.0
@export var damage := 10.0
@export var patrol_speed := 34.0
@export var chase_speed := 78.0
@export var body_radius := 9.0
## Tinggi gambar di atas kaki; dipakai untuk bar nyawa dan emote.
@export var tall := 34.0
@export_enum("s", "m", "l") var shadow := "m"
@export var flying := false
## Bertubuh simetris atau berakar: gambarnya hanya satu arah.
@export var one_side := false
## Musuh besar: namanya tampil dan tidak ikut muncul lagi setelah istirahat.
@export var elite := false
@export_group("Indra")
@export var sight_range := 150.0
@export_range(10, 360) var sight_angle := 90.0
@export var hearing := 1.0
## Detik yang dibutuhkan untuk yakin melihat pemain pada jarak menengah.
@export var notice_time := 0.6
@export var lose_time := 3.5
@export_group("Serangan")
@export var attack_range := 30.0
@export var windup := 0.45
@export var active := 0.18
@export var recover := 0.7
@export var knockback_resist := 0.0
@export var stun_resist := 0.0
@export_group("Hasil")
@export var loot: Dictionary[StringName, int] = {}
@export var extra_loot: Dictionary[StringName, float] = {}


func display_name() -> String:
	return tr("musuh.%s" % id)
