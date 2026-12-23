class_name DasarUji
extends Node
## Kerangka uji: setiap fungsi berawalan `uji_` dijalankan sekali dan harus kembali true.

var ok := 0
var bad := 0
var cur := ""


func eq(a: Variant, b: Variant, what: String) -> void:
	if a == b or ((a is float or b is float) and is_equal_approx(float(a), float(b))):
		ok += 1
	else:
		bad += 1
		print("GAGAL %s: %s. Dapat %s, seharusnya %s" % [cur, what, a, b])


func near_eq(a: float, b: float, what: String) -> void:
	yes(absf(a - b) < 0.25, "%s (%s dan %s)" % [what, a, b])


func yes(c: bool, what: String) -> void:
	eq(c, true, what)


func _ready() -> void:
	get_tree().root.set_meta("tes", true)
	SaveStore.dir = "user://uji_simpanan"
	for m in get_method_list():
		if (m.name as String).begins_with("uji_"):
			cur = m.name
			if (await call(m.name)) != true:
				bad += 1
				print("GAGAL %s: berhenti di tengah" % cur)
	for i in range(1, 4):
		SaveStore.erase(i)
	print("Hasil: %d lulus, %d gagal" % [ok, bad])
	get_tree().quit(1 if bad > 0 else 0)


func game(sd := 7) -> Sim:
	return Sim.new_game("Uji", "Kebun Uji", sd)


func ripe(sim: Sim) -> String:
	for k in sim.s.palms:
		if sim.s.palms[k].is_ripe():
			return k
	return ""
