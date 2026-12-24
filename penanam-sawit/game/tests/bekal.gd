extends Node
## Mencetak satu simpanan siap pakai untuk uji di peramban: malam hari di depan rumah, dengan motor di sampingnya.
## godot --headless --path . res://tests/bekal.tscn     Dipanggil oleh tools/e2e.mjs, yang menaruh hasilnya di penyimpanan peramban.


func _ready() -> void:
	var sim := Sim.new_game("Sari", "Kebun Sari", 11)
	var s := sim.s
	s.level = 6
	s.hour = 20.5
	var di := s.player_pos
	s.vehicles["motor"] = {"bbm": float(Db.get_def("vehicle", "motor").tangki), "kondisi": 100.0, "mogok": false, "lots": [], "x": di.x + 40.0, "y": di.y + 26.0, "arah": 0}
	print("SIMPANAN ", SaveCodec.encode(s))
	get_tree().quit()
