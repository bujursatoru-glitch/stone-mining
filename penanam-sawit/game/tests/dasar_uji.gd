class_name DasarUji
extends Node
## Kerangka uji: setiap fungsi berawalan `uji_` dijalankan sekali dan harus kembali true.
## Bagian saja: `-- 1/3` menjalankan sepertiga pertama, `-- menu,antar` hanya yang namanya memuat salah satu kata itu.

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
	for m in _pilihan(get_method_list().map(func(x): return x.name).filter(func(x): return x.begins_with("uji_"))):
		cur = m
		var t := Time.get_ticks_msec()
		if (await call(m)) != true:
			bad += 1
			print("GAGAL %s: berhenti di tengah" % cur)
		if OS.has_environment("RINCI"):
			print("      %s %.1f detik" % [m, (Time.get_ticks_msec() - t) / 1000.0])
	for i in range(1, 4):
		SaveStore.erase(i)
	print("Hasil: %d lulus, %d gagal" % [ok, bad])
	get_tree().quit(1 if bad > 0 else 0)


func _pilihan(semua: Array) -> Array:
	var a := OS.get_cmdline_user_args()
	if a.is_empty() or a[0] == "":
		return semua
	if a[0].contains("/"):
		var ke := int(a[0].get_slice("/", 0)) - 1
		var dari := int(a[0].get_slice("/", 1))
		return range(semua.size()).filter(func(i): return i % dari == ke).map(func(i): return semua[i])
	return semua.filter(func(m): return Array(a[0].split(",")).any(func(k): return m.contains(k)))


func game(sd := 7) -> Sim:
	return Sim.new_game("Uji", "Kebun Uji", sd)


func ripe(sim: Sim) -> String:
	for k in sim.s.palms:
		if sim.s.palms[k].is_ripe():
			return k
	return ""


## Selesaikan langkah pekerjaan yang sedang berjalan tanpa memainkannya.
static func lewati(sim: Sim, nilai := 80.0) -> void:
	var l := Tugas.kini(sim.s)
	match l.k:
		"gim": Tugas.nilai_gim(sim, nilai)
		"temui": Tugas.jawab(sim, 0 if l.has("pilihan") else -1)
		_: Tugas.tandai(sim, maxi(0, int(Tugas.sasaran(sim.s)[0].i)))
