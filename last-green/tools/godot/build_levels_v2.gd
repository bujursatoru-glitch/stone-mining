extends RefCounted
## Area Bab 2 sampai Bab 5: metro, taman, rumah kaca, mal, HELIX, inti, dan Apartemen 12.
## Dipanggil oleh build_levels.gd dengan daftar area yang sama.

const Kit := preload("res://tools/godot/level_kit.gd")
const T := 32.0

var k: Kit
var land := PackedStringArray()


func run(only: PackedStringArray) -> void:
	for n: String in ["apt12", "metro", "taman", "rumah_kaca", "mal", "helix", "inti", "reaktor", "rumah_sakit"]:
		if only.is_empty() or n in only:
			k = Kit.new()
			call(n)
			k.save()


func _put(rows: Array) -> void:
	for r: Array in rows:
		k.prop(r[0], r[1] * T, r[2] * T, r.size() > 3 and r[3])


func _marks(rows: Array) -> void:
	for r: Array in rows:
		k.decal(r[0], r[1] * T, r[2] * T, r.size() > 3 and r[3])


# ======================================================================= APARTEMEN 12
func apt12() -> void:
	k.start("apt12", "tempat.apt12", 34, 22, true, 121)
	k.root.tint = Color(0.54, 0.62, 0.72)
	k.root.music = "musik_metro"
	k.root.ambience = "suasana_dalam"
	k.blank()
	k.carve("K", 2, 14, 31, 17)
	k.carve("w", 2, 3, 10, 10)
	k.carve("w", 13, 3, 21, 10)
	k.carve("w", 24, 3, 31, 10)
	for x: int in [6, 17, 27]:
		k.carve("K", x, 11, x + 1, 13)
	k.carve("K", 4, 18, 5, 21)
	k.rooms("wa", "wood")
	# Unit 11: kosong, sudah dimakan lumut
	_put([["ranjang", 3.6, 5.0], ["akar_dinding", 8.2, 3.0], ["rumput1", 7.4, 4.6], ["rumput2", 8.8, 4.4], ["bunga1", 8.2, 5.0], ["jendela", 5.6, 2.8]])
	k.loot("lemari", 5.8 * T, 3.7 * T, "lemari", {"kain": 1})
	k.loot("kardus", 9.4 * T, 9.2 * T, "kardus")
	# Unit 12: radio yang memanggil
	_put([["meja", 17.4, 6.6], ["kursi", 16.2, 7.0], ["kursi", 18.7, 7.0], ["foto_dinding", 16.6, 2.3], ["jam", 18.4, 2.3], ["sofa", 20.2, 9.6], ["jendela", 14.6, 2.8]])
	k.loot("kulkas", 20.6 * T, 3.7 * T, "dapur", {"sarden": 1})
	var tape := k.action("radio", 14.6 * T, 4.6 * T, "ui.putar_kaset", "apt12:radio")
	tape.flag = &"kaset_apt"
	tape.gives = {"kaset": 1}
	tape.dialogue = "apt12_radio"
	tape.sound = "radio"
	k.mark("radio", 14.6 * T, 5.4 * T)
	k.glow("cyan", 14.6 * T, 4.0 * T, 0.8, 0.3, false, "", 0.8)
	k.note("apt12_keluarga", "surat", 17.4 * T, 7.4 * T)
	# Unit 13: kamar karantina
	k.note("apt12_karantina", "surat", 28.6 * T, 7.0 * T, "tahu_karantina", {"data_verdant": 1})
	_put([["ranjang", 25.6, 5.0], ["ranjang", 30.6, 5.0], ["sekat_kayu", 28.0, 8.6], ["jamur1", 26.4, 8.6], ["jamur2", 25.4, 9.4], ["panel", 28.4, 2.8]])
	k.loot("rak_obat", 27.6 * T, 3.8 * T, "medis", {"penawar": 1})
	k.spore(27.5 * T, 6.8 * T, 190, 170, 7.0)
	# Koridor
	_put([["semak2", 11.0, 16.9], ["semak1", 25.0, 14.9], ["pot", 13.0, 14.8], ["tong_sampah", 20.4, 14.7], ["rumput1", 23.8, 16.8], ["bunga2", 30.6, 17.2], ["poster2", 9.4, 13.6], ["galon", 2.6, 14.8]])
	_marks([["lumut1", 10.6, 16.4], ["akar1", 19.6, 16.4], ["lumut2", 29.6, 16.0], ["kertas1", 8.4, 15.6], ["lumut1", 7.8, 5.4], ["getah", 26.2, 8.0]])
	k.loot("kantong", 31.0 * T, 14.9 * T, "sampah")
	k.robot("stalker", 14.6 * T, 16.4 * T, [], "", true)
	k.robot("stalker", 22.6 * T, 15.4 * T, [], "", true)
	k.robot("stalker", 28.6 * T, 16.4 * T, [], "kaset_apt", true)
	k.robot("sporeling", 9.0 * T, 7.8 * T, [[-60, 10]], "", true)
	k.robot("sporeling", 7.4 * T, 8.6 * T, [[-34, -8]], "", true)
	k.glow("green", 11 * T, 16 * T, 0.5, 0.1)
	k.glow("green", 25 * T, 16 * T, 0.5, 0.1)
	k.decal("keset", 5 * T, 17.6 * T)
	k.glow("warm", 5 * T, 18.4 * T, 0.8)
	k.zone(6 * T, 16 * T, 130, 100, {"flag": &"masuk_apt12", "dialogue": "apt12_masuk"})
	k.mark("masuk", 5 * T, 16.8 * T, "n")
	k.door("distrik", "apt12", 5 * T, 20.2 * T)


# ======================================================================= METRO
func metro() -> void:
	k.start("metro", "tempat.metro", 78, 46, true, 212)
	k.root.tint = Color(0.52, 0.60, 0.80)
	k.root.lit_flag = "spora_kalah"
	k.root.lit_tint = Color(0.72, 0.78, 0.92)
	k.root.music = "musik_metro"
	k.root.ambience = "suasana_metro"
	k.root.hunters.assign(["sporeling+sporeling+sporeling", "hound+hound"])
	k.root.hunter_flag = "tahu_warga"
	k.blank()
	k.carve("c", 4, 3, 28, 10)  # aula tiket
	k.carve("c", 23, 11, 25, 16)
	k.carve("c", 4, 17, 46, 22)  # peron
	k.carve("b", 4, 23, 46, 27)  # rel
	k.carve("c", 32, 3, 45, 10)  # ruang mesin
	k.carve("c", 40, 11, 41, 16)
	k.carve("b", 9, 28, 10, 30)
	k.carve("c", 4, 31, 19, 38)  # ruang kru
	k.carve("~", 35, 28, 36, 30)
	k.carve("~", 28, 31, 57, 43)  # peron terendam (arena)
	k.carve("c", 36, 35, 50, 38)
	k.carve("c", 58, 36, 61, 38)
	k.carve("c", 62, 31, 74, 39)  # ruang sinyal
	k.rooms("wd", "concrete")
	var rail := k.layer("Rel")
	k.root.move_child(rail, k.solid.get_index())
	for x in range(4, 47):
		k.tile(rail, x, 22, "edge_h")
		k.tile(rail, x, 24, "tie_h")
		k.tile(rail, x, 25, "rail_h")
	# Aula tiket
	k.prop("eskalator", 7.0 * T, 4.1 * T)
	k.door("distrik", "metro", 7.0 * T, 4.9 * T)
	k.mark("masuk", 7.0 * T, 6.0 * T)
	k.glow("cyan", 7.0 * T, 3.4 * T, 0.8)
	_put([["mesin_tiket", 11.4, 3.7], ["mesin_tiket", 13.6, 3.7], ["peta_metro", 16.2, 2.8], ["neon", 10.4, 2.6], ["neon_mati", 20.4, 2.6], ["pilar", 14.6, 8.0], ["pilar", 25.4, 8.0], ["papan_metro", 23.8, 2.7], ["bangku_metro", 18.4, 3.8], ["jamur2", 27.4, 9.6], ["jamur1", 5.4, 10.4]])
	for y: float in [5.2, 7.0, 10.6]:
		k.prop("gerbang_tiket", 20.6 * T, y * T)
	k.loot("tong_sampah", 9.4 * T, 3.7 * T, "sampah")
	k.loot("kardus", 26.6 * T, 3.7 * T, "kardus")
	k.note("metro_pengumuman", "surat", 16.4 * T, 6.4 * T)
	k.zone(9.0 * T, 7.0 * T, 200, 150, {"flag": &"di_metro", "dialogue": "metro_masuk", "place": "tempat.metro"})
	# Peron
	_put([["pilar", 8.6, 20.2], ["pilar", 15.4, 20.2], ["pilar", 30.6, 20.2], ["pilar", 37.4, 20.2], ["bangku_metro", 12.0, 18.0], ["bangku_metro", 34.0, 18.0], ["papan_metro", 19.4, 16.8], ["neon", 10.0, 16.6], ["neon", 32.4, 16.6], ["neon_mati", 37.0, 16.6],
		["kereta", 16.0, 26.6], ["kereta_pendek", 29.0, 26.4], ["jamur3", 43.6, 19.4], ["jamur1", 45.4, 20.6], ["jamur2", 42.4, 21.0], ["mesin_minuman", 27.6, 17.8], ["pipa_dinding", 44.2, 16.8]])
	k.loot("laci", 5.4 * T, 17.9 * T, "laci", {"baterai": 1})
	k.loot("peti", 39.0 * T, 26.6 * T, "bengkel", {"suar": 1}, false, "metro:peti_rel")
	k.loot("kantong", 22.0 * T, 21.4 * T, "sampah")
	k.loot("kardus", 42.2 * T, 17.9 * T, "medis", {"penawar": 1}, false, "metro:kardus_obat")
	var wall := k.action("foto17", 14.4 * T, 16.9 * T, "ui.periksa", "metro:jejak")
	wall.flag = &"tahu_warga"
	wall.dialogue = "metro_jejak"
	wall.sound = "ambil_penting"
	k.prop("lentera", 13.2 * T, 18.4 * T)
	k.glow("warm", 13.8 * T, 17.6 * T, 0.9, 0.12, false, "", 0.9)
	k.mark("jejak", 14.4 * T, 18.4 * T, "n")
	k.spore(43.6 * T, 20.0 * T, 230, 150, 8.0)
	_marks([["genangan1", 28.0, 20.2], ["kertas1", 18.0, 18.6], ["kertas2", 11.4, 19.4], ["spora1", 43.4, 20.4], ["akar1", 45.0, 18.6], ["lumut1", 33.4, 21.0], ["panah", 24.5, 18.6], ["genangan3", 9.0, 7.8], ["lumut2", 27.0, 7.4]])
	# Ruang mesin: pompa pertama
	var p1 := k.action("pompa", 35.0 * T, 4.4 * T, "ui.nyalakan", "metro:pompa1")
	p1.needs = {"kabel": 1}
	p1.flag = &"pompa_1"
	p1.prop_done = "pompa_on"
	p1.dialogue = "metro_pompa"
	p1.sound = "pompa"
	k.mark("pompa1", 35.0 * T, 5.4 * T)
	_put([["panel", 38.2, 2.8], ["pipa_dinding", 41.0, 2.8], ["pipa_dinding", 43.4, 2.8], ["server_mati", 44.6, 4.0], ["neon_mati", 36.8, 2.4]])
	k.loot("rak", 41.8 * T, 3.6 * T, "bengkel", {"kabel": 2}, false, "metro:rak_mesin")
	k.loot("peti", 33.4 * T, 9.4 * T, "bengkel")
	k.note("metro_teknisi", "surat", 38.4 * T, 6.6 * T)
	_marks([["oli", 36.4, 7.0], ["genangan2", 42.0, 8.4]])
	# Ruang kru: pompa kedua
	var p2 := k.action("pompa", 16.6 * T, 32.4 * T, "ui.nyalakan", "metro:pompa2")
	p2.needs = {"baterai": 1}
	p2.flag = &"pompa_2"
	p2.prop_done = "pompa_on"
	p2.dialogue = "metro_pompa2"
	p2.sound = "pompa"
	k.mark("pompa2", 16.6 * T, 33.4 * T)
	_put([["matras", 5.0, 33.0], ["matras", 6.4, 33.0], ["matras", 7.8, 33.0], ["meja", 13.0, 36.4], ["kursi", 11.8, 36.8], ["foto_dinding", 6.4, 30.4], ["sekat_kayu", 13.4, 31.6]])
	k.note("metro_buku", "buku", 11.8 * T, 32.0 * T, "tahu_jaya")
	k.loot("lemari", 18.4 * T, 31.8 * T, "lemari", {"kain": 1})
	k.loot("kardus", 5.0 * T, 37.6 * T, "toko", {"sarden": 1})
	_marks([["kertas1", 9.4, 35.2], ["akar2", 17.6, 36.8]])
	# Terowongan yang terendam
	k.flag_prop("pintu_geser", 36.0 * T, 31.0 * T - 1, "pompa_1&pompa_2", "pintu_geser_buka")
	k.zone(36.0 * T, 27.4 * T, 120, 60, {"condition": "!pompa_1", "flag": &"lihat_banjir", "dialogue": "metro_banjir"})
	k.mark("terowongan", 36.0 * T, 27.2 * T)
	# Arena Mother Spore
	for p: Array in [[30.4, 36.2], [55.0, 34.0], [43.0, 43.2]]:
		var s := ArenaSwitch.new()
		s.prop_done = "pompa_on"
		s.condition = "!spora_kalah"
		k.thing(s, "pompa", p[0] * T, p[1] * T, "metro:saklar%d" % int(p[0]))
	k.arena("motherspore", 43.0 * T, 37.4 * T, 900, 380, {"condition": "pompa_1&pompa_2&!spora_kalah", "win_flag": &"spora_kalah", "met_flag": &"spora_bertemu", "intro": "bos_spora", "music": "musik_bos_mutan",
		"boss_at": Vector2(0, -20), "gate_at": Vector2(-7.0 * T, -6.4 * T - 1), "gate_prop": "pintu_geser", "retry_mark": "terowongan", "drops": {"spesimen": 4, "daun_obat": 2, "baterai": 2}})
	k.mark("arena", 36.0 * T, 33.0 * T)
	_put([["jamur3", 29.8, 33.0], ["jamur1", 56.4, 42.6], ["jamur3", 56.0, 38.6], ["jamur1", 29.6, 42.4], ["jamur2", 48.4, 33.2], ["jamur2", 33.2, 41.8]])
	_marks([["spora1", 40.0, 37.0], ["spora2", 46.4, 38.8], ["akar1", 43.0, 39.6], ["akar2", 38.6, 40.6], ["spora2", 51.0, 40.2], ["akar1", 50.6, 35.4, true]])
	# Tapak akar hanya setinggi 16 px, jadi barisnya harus serapat itu; celah sekecil apa pun bisa dilewati (A-14).
	for i in 6:
		k.block("dinding_akar", "spora_kalah", [[58.5 * T + (i % 2) * 7.0, 36.0 * T + 16.0 * (i + 1)]])
	k.glow("green", 43.0 * T, 36.0 * T, 0.9, 0.2, false, "!spora_kalah", 2.0)
	# Ruang sinyal
	var radio := k.action("radio", 67.0 * T, 32.0 * T, "ui.putar_rekaman", "metro:radio")
	radio.condition = "spora_kalah"
	radio.flag = &"pesan_ibu"
	radio.dialogue = "pesan_ibu"
	radio.sound = "radio"
	k.mark("radio", 67.0 * T, 32.8 * T)
	_put([["server", 63.6, 31.9], ["server", 65.2, 31.9], ["server_mati", 69.0, 31.9], ["meja", 64.4, 35.6], ["kursi", 65.7, 36.0], ["panel", 70.4, 30.8], ["neon", 67.0, 30.4]])
	k.loot("peti", 63.4 * T, 38.6 * T, "medis", {"obat": 1, "emp": 1}, false, "metro:peti_sinyal")
	k.note("metro_ibu", "surat", 64.4 * T, 37.0 * T, "tahu_verdant", {"data_verdant": 1})
	k.glow("cyan", 65.0 * T, 32.0 * T, 0.8, 0.2)
	k.prop("eskalator", 73.0 * T, 32.1 * T)
	var up := k.door("taman", "metro", 73.0 * T, 32.9 * T)
	up.locked_unless = "pesan_ibu"
	up.locked_text = "ui.terkunci_sinyal"
	k.mark("taman", 72.8 * T, 34.2 * T)
	k.glow("green", 73.0 * T, 31.4 * T, 0.8)
	# Penghuni baru
	k.robot("sporeling", 24.6 * T, 9.0 * T, [[60, 10], [-50, 0]], "di_metro")
	k.robot("sporeling", 27.0 * T, 5.4 * T, [[-60, 0]], "di_metro")
	k.robot("drone", 22.0 * T, 19.4 * T, [[-190, 10], [130, 30]], "di_metro")
	k.robot("hound", 20.6 * T, 23.6 * T, [[-120, 0], [120, 0]], "di_metro")
	k.robot("hound", 31.0 * T, 23.6 * T, [[90, 10], [-60, 0]], "tahu_warga")
	k.robot("rift", 39.6 * T, 19.6 * T, [[-120, 0], [90, 40]], "di_metro")
	k.robot("weaver", 38.4 * T, 8.4 * T, [[-100, 0], [90, 10]], "di_metro")
	k.robot("sporeling", 44.0 * T, 21.4 * T, [[-40, 0]], "di_metro")
	k.robot("rift", 12.4 * T, 34.6 * T, [[-90, 20], [60, 0]], "pompa_1", true)
	k.robot("railstalk", 24.0 * T, 24.4 * T, [[-170, 0], [170, 0]], "di_metro")
	k.robot("sporeling", 9.4 * T, 36.6 * T, [[50, 0]], "di_metro")
	k.robot("stalker", 7.4 * T, 25.6 * T, [], "di_metro", false, false, 1)
	k.robot("reclaimer", 34.0 * T, 25.8 * T, [[60, 0]], "tahu_warga", false, false, 2)


# ======================================================================= TAMAN KOTA
func _fill(ch: String, x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(maxi(y0, 0), mini(y1, k.h - 1) + 1):
		for x in range(maxi(x0, 0), mini(x1, k.w - 1) + 1):
			land[y * k.w + x] = ch


func _at(x: int, y: int) -> String:
	return land[clampi(y, 0, k.h - 1) * k.w + clampi(x, 0, k.w - 1)]


func _ground() -> void:
	var base := k.layer("Aspal")
	var side := k.layer("Trotoar", true)
	var dirt := k.layer("Tanah", true)
	var grass := k.layer("Rumput", true)
	k.layer("Marka")
	var detail := k.layer("Rincian")
	var g := k.rng
	for y in k.h:
		for x in k.w:
			var ch := _at(x, y)
			k.root.surface[y * k.w + x] = 1 if ch in ["g", "d"] else 0
			k.root.map_colors[y * k.w + x] = {"a": 0, "s": 1, "g": 2, "d": 6}[ch]
			k.tile(base, x, y, "asphalt%d" % (g.randi() % 8) if g.randf() < 0.86 or ch != "a" else k.pick(["asphalt_crack0", "asphalt_crack1", "asphalt_crack2", "asphalt_crack3"]))
			if ch != "g" and g.randf() < 0.17:
				k.tile(detail, x, y, k.pick(["leaves0", "leaves1", "leaves2", "leaves3", "tuft0", "tuft1", "tuft2", "crack1"]))
	k.dual(side, ["side"], func(x: int, y: int) -> bool: return _at(x, y) != "a", ["pave0", "pave1", "pave2", "pave3", "pave5", "pave6", "pave4", "pave7"])
	k.dual(dirt, ["dirt"], func(x: int, y: int) -> bool: return _at(x, y) in ["d", "g"], ["dirt_full"])
	k.dual(grass, ["grass0", "grass1"], func(x: int, y: int) -> bool: return _at(x, y) == "g", ["grass_f0", "grass_f1", "grass_f2", "grass_f3", "flower0", "flower1", "flower2", "flower3", "grass_f1", "grass_f2"])
	k.finish_tiles()


func taman() -> void:
	k.start("taman", "tempat.taman_kota", 82, 60, false, 305)
	k.root.music = "musik_taman"
	k.root.ambience = "suasana_taman"
	k.root.hunters.assign(["hound+hound", "stalker", "weaver+crawler", "sporeling+sporeling+sporeling"])
	k.root.hunter_flag = "kenal_kamp"
	land.resize(k.w * k.h)
	land.fill("g")
	for r: Array in [[5, 23, 76, 27], [38, 14, 43, 54], [30, 30, 51, 42], [8, 18, 22, 24], [58, 18, 74, 24], [32, 11, 50, 16]]:
		_fill("s", r[0], r[1], r[2], r[3])
	for r: Array in [[5, 40, 23, 51], [56, 34, 72, 46], [24, 34, 30, 37], [51, 35, 56, 38], [46, 48, 58, 52], [24, 44, 38, 47], [55, 53, 66, 58]]:
		_fill("d", r[0], r[1], r[2], r[3])
	_ground()
	# Bangunan utama
	for b: Array in [["mal", 15.0, 20.0, "mal", "mal", 0.0], ["rumah_kaca", 66.0, 20.0, "rumah_kaca", "rumah_kaca", 0.0], ["helix", 41.0, 12.0, "helix", "helix", 0.0], ["rumah_sakit", 61.0, 54.4, "rumah_sakit", "rumah_sakit", 0.0]]:
		k.prop(b[0], b[1] * T, b[2] * T)
		var d := k.door(b[3], "masuk", b[1] * T + b[5], b[2] * T + 6)
		d.prompt = "ui.masuk"
		k.mark(b[4], b[1] * T + b[5], b[2] * T + 30)
		k.zone(b[1] * T + b[5], b[2] * T + 40, 150, 80, {"place": "tempat." + String(b[3])})
	for d: Doorway in k.root.find_children("*", "Doorway", true, false):
		match d.to_level:
			"mal":
				d.locked_unless = "di_taman"
			"rumah_kaca":
				d.locked_unless = "kunci_kebun"
				d.locked_text = "ui.terkunci_kebun"
			"helix":
				d.locked_unless = "bab4_tamat"
				d.locked_text = "ui.terkunci_helix"
			"rumah_sakit":
				d.locked_unless = "benih_verdant"
				d.locked_text = "ui.terkunci_rs"
	k.prop("metro", 41.0 * T, 57.0 * T)
	k.door("metro", "taman", 41.0 * T, 57.0 * T + 10).prompt = "ui.masuk"
	k.mark("metro", 41.0 * T, 57.0 * T + 34)
	k.zone(41.0 * T, 57.6 * T, 460, 190, {"flag": &"di_taman", "dialogue": "taman_masuk", "place": "tempat.taman_kota"})
	# Alun-alun
	_put([["air_mancur", 41.0, 37.2], ["patung", 35.0, 33.0], ["patung", 47.0, 33.0, true], ["bangku", 34.0, 39.6], ["bangku", 48.0, 39.6], ["gerbang_taman", 41.0, 47.4], ["kereta_makanan", 32.0, 41.6], ["bangku", 37.0, 30.8], ["bangku", 45.0, 30.8]])
	for x: float in [31.4, 50.8]:
		k.prop("lampu_jalan", x * T, 36.0 * T)
		k.glow("warm", x * T + 24, 36.0 * T - 84, 1.0, 0.05, true)
		k.glow("warm", x * T + 24, 36.0 * T + 6, 0.55, 0.05, true, "", 1.7)
	k.loot("tong_sampah", 33.2 * T, 30.8 * T, "sampah")
	k.loot("sedan_wreck", 27.0 * T, 25.8 * T, "mobil", {"besi": 1})
	k.loot("bus_halte", 55.4 * T, 23.8 * T, "sampah")
	k.loot("pickup", 56.8 * T, 26.8 * T, "mobil", {"kabel": 1}, true)
	k.loot("peti", 72.6 * T, 26.6 * T, "medis", {"penawar": 1}, false, "taman:peti_kaca")
	# Kamp penyintas (barat daya)
	_put([["tenda", 9.0, 43.4], ["tenda", 14.6, 42.4, true], ["api_unggun", 13.0, 46.6], ["bangku", 10.6, 46.4], ["bangku", 15.6, 46.8], ["barikade", 23.0, 43.0], ["barikade", 23.4, 49.6], ["jemuran", 18.6, 43.0], ["galon", 7.0, 45.4], ["papan_misi", 18.8, 47.2]])
	k.glow("warm", 13.0 * T, 46.2 * T, 1.0, 0.25, false, "laras_selamat", 1.7)
	k.loot("peti", 6.8 * T, 48.0 * T, "toko", {"air_bersih": 1}, false, "taman:peti_kamp")
	k.mark("kamp", 13.0 * T, 48.2 * T)
	k.npc("laras", 11.4 * T, 47.8 * T, "se", "idle", "laras_selamat", ["!kenal_kamp|kamp_kenal", "step:bab4/jaya|kamp_duka", "kebun_tumbuh|laras_kebun", "maw_kalah&!kebun_tumbuh|laras_benih", "|laras_kamp"])
	k.npc("jaya", 15.4 * T, 48.6 * T, "sw", "idle", "laras_selamat&!jaya_ikut&!jaya_gugur", ["!kenal_kamp|jaya_diam", "!janji_kamp|jaya_kabar", "maw_kalah|jaya_kaca", "|jaya_kamp"])
	k.mark("jaya", 15.4 * T, 49.4 * T)
	k.mark("laras", 11.4 * T, 48.6 * T)
	# Yang mengungsi dari laundry
	k.npc("mira", 9.2 * T, 49.0 * T, "e", "idle", "rumah_jatuh", ["step:bab4/malam|kamp_malam", "item:foto_ayah&!foto_ayah|mira_dompet", "step:s_protokol/serahkan|mira_protokol", "step:s_apt12/serahkan|mira_kaset", "step:s_foto/serahkan|mira_foto_kamp", "bab4_tamat|mira_bab5", "|mira_kamp"])
	k.mark("mira", 9.2 * T, 49.8 * T)
	k.npc("raka", 17.4 * T, 45.4 * T, "sw", "guard", "rumah_jatuh&!raka_ikut&!raka_gugur", ["step:s_obat/serahkan|raka_obat_beri", "|raka_kamp"])
	k.mark("raka", 17.4 * T, 46.2 * T)
	k.flag_prop("tenda", 19.6 * T, 50.4 * T, "rumah_jatuh", "", true)
	var rest := RestPoint.new()
	rest.condition = "kenal_kamp"
	k.thing(rest, "matras", 11.6 * T, 44.6 * T, "taman:matras")
	# Setelah rumah jatuh, kamp menggantikan laundry: alat yang sempat diselamatkan Mira, tanpa peningkatan rumah aman
	for row: Array in [[RecipeData.Station.WORKBENCH, "ui.pakai_meja", "workbench", 6.6, 50.8, "meja"], [RecipeData.Station.KITCHEN, "ui.pakai_dapur", "kompor", 13.0, 51.0, "dapur"], [RecipeData.Station.RESEARCH, "ui.meja_riset", "meja_riset", 16.4, 51.2, "riset"]]:
		var st := Station.new()
		st.station = row[0]
		st.prompt = row[1]
		st.condition = "rumah_jatuh"
		st.hide_when_false = true
		k.thing(st, row[2], row[3] * T, row[4] * T, "taman:" + row[5])
	var hiss := k.action("radio", 9.8 * T, 51.0 * T, "ui.dengarkan", "taman:radio")
	hiss.condition = "rumah_jatuh&!quest:s_apt12&!done:s_apt12"
	hiss.hide_when_false = true
	hiss.flag = &"sinyal_apt"
	hiss.dialogue = "radio_apt"
	hiss.sound = "radio"
	# Kebun kota (timur): bedeng yang bisa dihidupkan lagi
	for i in 3:
		var bed := k.action("bedeng_mati", (59.6 + i * 4.4) * T, 38.6 * T, "ui.tanam_benih", "taman:bedeng%d" % i)
		bed.needs = {"benih_verdant": 1}
		bed.condition = "maw_kalah"
		bed.flag = StringName("bedeng_%d" % (i + 1))
		bed.prop_done = "bedeng"
		bed.sound = "ambil_penting"
	k.mark("bedeng", 64.0 * T, 40.4 * T)
	_put([["bedeng_mati", 60.0, 43.4], ["bedeng_mati", 68.4, 43.4], ["tandon", 71.6, 38.0], ["pohon_muda", 64.2, 43.0], ["kursi", 57.4, 40.4]])
	k.note("taman_kebun", "surat", 57.6 * T, 41.6 * T)
	k.glow("green", 64.0 * T, 38.0 * T, 0.8, 0.1, false, "kebun_tumbuh", 1.8)
	# Titik bekas pertempuran dan spora
	_marks([["gosong", 40.0, 19.6], ["gosong", 44.6, 22.0, true], ["lambang_helix", 41.0, 14.6], ["akar1", 60.0, 22.4], ["akar2", 71.0, 23.4], ["spora1", 63.4, 30.4], ["genangan1", 36.0, 36.6], ["lumut1", 44.4, 40.4], ["genangan2", 20.0, 25.0], ["panah", 41.0, 50.4]])
	k.spore(63.0 * T, 30.6 * T, 260, 150, 8.0, "maw_kalah")
	_put([["jamur3", 60.4, 30.0], ["jamur1", 65.6, 31.4], ["jamur2", 62.4, 32.0], ["bunga_raksasa", 69.6, 30.6], ["sarang", 71.6, 32.4]])
	# Musuh
	k.robot("grazer", 27.0 * T, 30.6 * T, [[70, 20], [-60, 30]], "di_taman")
	k.robot("hound", 46.0 * T, 25.0 * T, [[120, 0], [-120, 20]], "di_taman")
	k.robot("hound", 50.0 * T, 26.0 * T, [[-100, 0], [70, 0]], "di_taman", false, false, 1)
	k.robot("stalker", 52.6 * T, 43.6 * T, [], "di_taman")
	k.robot("stalker", 29.6 * T, 20.6 * T, [], "laras_selamat")
	k.robot("sporeling", 61.0 * T, 32.6 * T, [[40, -10]], "di_taman")
	k.robot("sporeling", 66.4 * T, 29.0 * T, [[-40, 20]], "di_taman")
	k.robot("sporeling", 68.0 * T, 33.0 * T, [[-30, 10]], "di_taman")
	k.robot("bloom", 70.0 * T, 45.0 * T, [], "kenal_kamp", true, true)
	k.robot("bulwark", 38.6 * T, 17.6 * T, [[-120, 20], [180, 10]], "rumah_jatuh")
	k.robot("sentinel", 46.8 * T, 16.0 * T, [[-60, 30]], "di_taman")
	k.robot("weaver", 22.0 * T, 25.0 * T, [[-120, 10], [90, 0]], "laras_selamat")
	k.robot("crawler", 12.0 * T, 25.6 * T, [[90, 0], [-80, 10]], "di_taman")
	k.robot("drone", 41.0 * T, 27.0 * T, [[-160, 0], [190, 30]], "di_taman")
	k.robot("reclaimer", 34.0 * T, 25.4 * T, [[60, 0]], "rumah_jatuh")
	k.robot("matriarch", 73.0 * T, 52.0 * T, [], "di_taman", true, true)
	k.robot("pulse", 46.0 * T, 34.6 * T, [[-140, 0], [40, 20]], "kenal_kamp&malam")
	k.robot("glassback", 57.0 * T, 50.6 * T, [[-120, 0], [60, 10]], "janji_kamp")
	k.robot("railstalk", 24.0 * T, 24.0 * T, [[-120, 0], [140, 0]], "tahu_sam")
	_wild()


func _wild() -> void:
	for p: Array in [["beringin", 27.0, 40.6], ["pohon1", 26.4, 18.0], ["pohon2", 54.0, 17.8], ["pohon3", 25.0, 53.6], ["beringin", 56.0, 55.0], ["pohon1", 33.0, 51.8], ["pohon2", 49.0, 55.4], ["pohon3", 74.6, 35.4], ["pohon1", 55.0, 31.6], ["pohon2", 25.6, 30.0],
		["pisang", 4.8, 38.6], ["pohon1", 18.6, 37.4], ["pohon3", 10.0, 35.0], ["pohon2", 15.0, 32.0], ["pohon1", 6.4, 30.6], ["beringin", 20.0, 55.8], ["pohon2", 9.0, 55.6], ["pohon1", 66.0, 56.0], ["pohon3", 76.4, 57.0], ["pohon2", 28.6, 12.6], ["pohon1", 53.6, 11.4], ["pohon3", 24.6, 8.6], ["pohon2", 57.0, 8.0]]:
		k.prop(p[0], p[1] * T, p[2] * T)
	for p: Array in [[17.6, 39.0], [7.4, 33.6], [29.4, 50.4], [53.4, 46.4], [74.8, 41.0], [47.6, 20.6], [33.6, 20.0], [12.6, 53.4]]:
		var l := k.loot("semak3", p[0] * T, p[1] * T, "alam")
		l.prompt = "ui.petik"
		l.prop_done = "semak2"
	for p: Array in [[22.6, 33.0], [58.8, 50.0], [35.2, 45.2]]:
		var l := k.loot("puing1", p[0] * T, p[1] * T, "kayu")
		l.prompt = "ui.ambil"
	var g := k.rng
	var made := 0
	for i in 2600:
		if made >= 300:
			break
		var p := Vector2(g.randf_range(3, k.w - 3), g.randf_range(6, k.h - 3)) * T
		var ch := _at(int(p.x / T), int(p.y / T))
		if not (ch == "g" or (ch == "d" and g.randf() < 0.18) or (ch == "s" and g.randf() < 0.05)) or not k.free_spot(p, 8.0):
			continue
		k.prop(k.pick(["semak1", "semak2", "rumput1", "rumput2", "rumput1", "rumput2", "bunga1", "bunga2", "semak3"] if ch == "g" else ["rumput1", "rumput2"]), p.x, p.y, g.randf() < 0.5)
		made += 1
	for x in k.w:
		for y in [0, 1, 2, 3, 4, k.h - 1]:
			k.tile(k.solid, x, y, "solid")
	for y in k.h:
		for x in [0, 1, 2, k.w - 3, k.w - 2, k.w - 1]:
			k.tile(k.solid, x, y, "solid")
	var x := 1.0
	while x < k.w:
		if absf(x - 41.0) > 5.0:
			k.prop(k.pick(["pohon1", "pohon2", "pohon3", "pohon2"]), x * T, g.randf_range(4.4, 5.2) * T, g.randf() < 0.5, false)
		k.prop(k.pick(["semak1", "pohon1", "semak3", "pohon3", "semak2"]), x * T, g.randf_range(59.2, 60.0) * T, g.randf() < 0.5, false)
		x += g.randf_range(1.6, 2.4)
	var y := 6.0
	while y < k.h:
		k.prop(k.pick(["pohon1", "pohon2", "pohon3", "semak1"]), g.randf_range(1.0, 2.4) * T, y * T, false, false)
		k.prop(k.pick(["pohon1", "pohon2", "pohon3", "semak1"]), g.randf_range(79.8, 81.0) * T, y * T, true, false)
		y += g.randf_range(1.4, 2.2)


# ======================================================================= RUMAH KACA
func rumah_kaca() -> void:
	k.start("rumah_kaca", "tempat.rumah_kaca", 54, 38, true, 404)
	k.root.tint = Color(0.74, 0.90, 0.80)
	k.root.music = "musik_taman"
	k.root.ambience = "suasana_taman"
	k.blank()
	k.carve("m", 11, 3, 38, 17)  # arena
	k.carve("m", 24, 18, 25, 20)
	k.carve("m", 9, 21, 40, 30)
	k.carve("c", 2, 21, 6, 30)
	k.carve("c", 7, 25, 8, 26)
	k.carve("l", 43, 21, 51, 30)
	k.carve("l", 41, 25, 42, 26)
	k.carve("c", 24, 31, 25, 37)
	k.rooms("wf", "moss")
	for x: float in [12.0, 15.0, 18.0, 31.0, 34.0, 37.0]:
		k.prop("kaca_dinding", x * T, 20.8 * T)
	for x: float in [13.0, 17.0, 21.0, 28.0, 32.0, 36.0]:
		k.prop("kaca_dinding", x * T, 2.8 * T)
	# Aula tanaman
	for p: Array in [["bedeng", 13.0, 24.2], ["bedeng_mati", 17.6, 24.2], ["bedeng", 31.6, 24.2], ["bedeng", 36.4, 24.2], ["bedeng_mati", 13.0, 28.0], ["bedeng", 17.6, 28.0], ["bedeng_mati", 31.6, 28.0], ["bedeng", 36.4, 28.0], ["bunga_raksasa", 10.4, 22.6], ["pohon_muda", 21.0, 22.4], ["pisang", 39.4, 22.8], ["bunga1", 22.0, 27.4], ["bunga2", 28.0, 23.4], ["semak1", 27.4, 29.6], ["semak2", 15.4, 30.4], ["bunga1", 34.0, 30.2], ["rumput1", 20.0, 30.0], ["rumput2", 39.6, 28.6]]:
		k.prop(p[0], p[1] * T, p[2] * T)
	for p: Array in [[24.6, 28.6], [40.0, 25.0]]:
		var l := k.loot("semak3", p[0] * T, p[1] * T, "alam")
		l.prompt = "ui.petik"
		l.prop_done = "semak2"
	k.zone(25.0 * T, 28.6 * T, 200, 130, {"flag": &"masuk_rumah_kaca", "dialogue": "kaca_masuk"})
	k.spore(25.0 * T, 23.6 * T, 230, 130, 8.0, "maw_kalah")
	# Gudang benih
	k.loot("rak", 4.4 * T, 21.6 * T, "bengkel", {"suar": 2}, false, "rumah_kaca:rak")
	k.loot("peti", 3.2 * T, 28.4 * T, "medis", {"penawar": 1}, false, "rumah_kaca:peti")
	k.note("kaca_kebun", "surat", 4.4 * T, 25.0 * T, "tahu_suar")
	_put([["galon", 6.0, 29.6], ["pot", 2.6, 23.0]])
	# Laboratorium kecil VERDANT
	k.note("kaca_verdant", "meja_lab", 47.0 * T, 25.0 * T, "", {"data_verdant": 1})
	_put([["tabung", 44.4, 22.2], ["tabung_pecah", 46.4, 22.2], ["tabung", 48.4, 22.2], ["server_mati", 50.6, 21.9]])
	k.loot("rak_obat", 50.4 * T, 28.0 * T, "medis", {"obat": 1})
	k.glow("green", 46.4 * T, 22.6 * T, 0.8, 0.15)
	# Akar yang harus dibakar
	var burn := k.action("", 25.0 * T, 20.8 * T, "ui.bakar_akar", "rumah_kaca:akar")
	burn.needs = {"suar": 1}
	burn.flag = &"akar_terbakar"
	burn.dialogue = "kaca_akar"
	burn.missing_dialogue = "kaca_butuh_suar"
	burn.sound = "suar"
	burn.reach = 24.0
	k.mark("akar", 25.0 * T, 22.2 * T, "n")
	k.block("dinding_akar", "akar_terbakar", [[24.5 * T, 21.0 * T - 2], [25.6 * T, 21.0 * T - 2]])
	# Arena Green Maw
	k.arena("greenmaw", 25.0 * T, 10.4 * T, 840, 440, {"condition": "akar_terbakar&!maw_kalah", "win_flag": &"maw_kalah", "met_flag": &"maw_bertemu", "intro": "bos_maw", "music": "musik_bos_mutan",
		"boss_at": Vector2(0, -30), "gate_at": Vector2(0, 10.6 * T - 2), "gate_prop": "pintu_geser", "retry_mark": "akar", "drops": {"spesimen": 4, "daun_obat": 3, "kayu": 2}})
	k.mark("arena", 25.0 * T, 15.0 * T)
	_put([["bunga_raksasa", 12.6, 5.0], ["bunga_raksasa", 37.0, 5.0], ["jamur3", 12.6, 16.6], ["jamur1", 37.2, 16.8]])
	_marks([["akar1", 20.0, 8.0], ["akar2", 30.0, 9.0], ["akar1", 26.0, 13.0, true], ["getah", 22.0, 12.4], ["lumut1", 33.0, 14.0], ["lumut2", 16.0, 12.6], ["akar2", 16.8, 6.4], ["akar1", 34.4, 6.0]])
	var seed_ := k.action("tunas", 25.0 * T, 4.6 * T, "ui.ambil_benih", "rumah_kaca:benih")
	seed_.condition = "maw_kalah"
	seed_.hide_when_false = true
	seed_.flag = &"benih_verdant"
	seed_.gives = {"benih_verdant": 3}
	seed_.dialogue = "kaca_benih"
	seed_.sound = "ambil_penting"
	seed_.reach = 18.0
	k.mark("benih", 25.0 * T, 5.4 * T, "n")
	k.glow("green", 25.0 * T, 4.4 * T, 0.9, 0.12, false, "maw_kalah", 1.3)
	k.robot("rootbound", 25.6 * T, 26.0 * T, [[-160, 10], [160, 20]], "masuk_rumah_kaca", true)
	k.robot("sporeling", 12.0 * T, 26.0 * T, [[60, 0]], "")
	k.robot("sporeling", 37.6 * T, 25.8 * T, [[-60, 0]], "")
	k.robot("stalker", 15.4 * T, 25.8 * T, [], "")
	k.robot("glassback", 46.0 * T, 28.0 * T, [[60, 0], [-40, -20]], "masuk_rumah_kaca", true)
	k.decal("keset", 25 * T, 30.6 * T)
	k.glow("warm", 25 * T, 31.4 * T, 0.8)
	k.mark("masuk", 25 * T, 30.2 * T, "n")
	k.door("taman", "rumah_kaca", 25 * T, 33.2 * T)


# ======================================================================= MAL
func mal() -> void:
	k.start("mal", "tempat.mal", 62, 46, true, 505)
	k.root.tint = Color(0.44, 0.50, 0.72)
	k.root.lit_flag = "daya_mal"
	k.root.lit_tint = Color(0.92, 0.90, 0.96)
	k.root.music = "musik_metro"
	k.root.hunters.assign(["drone+hound", "crawler+crawler"])
	k.root.hunter_flag = "daya_mal"
	k.blank()
	k.carve("k", 17, 15, 44, 36)  # atrium
	k.carve("w", 3, 3, 14, 11)  # toko baju
	k.carve("K", 18, 3, 29, 11)  # kantor
	k.carve("k", 33, 3, 44, 11)  # toko elektronik
	k.carve("k", 8, 12, 9, 14)
	k.carve("k", 3, 15, 16, 19)  # lorong barat
	k.carve("k", 23, 12, 24, 14)
	k.carve("k", 38, 12, 39, 14)
	k.carve("c", 3, 27, 13, 36)  # ruang listrik
	k.carve("c", 14, 31, 16, 32)
	k.carve("k", 48, 15, 58, 24)  # tempat makan
	k.carve("k", 45, 18, 47, 20)
	k.carve("k", 52, 25, 53, 27)
	k.carve("c", 48, 28, 58, 36)  # gudang Laras
	k.carve("k", 30, 37, 31, 45)
	k.rooms("wg", "ceramic")
	# Atrium
	_put([["air_mancur", 31.0, 26.6], ["eskalator", 21.0, 17.0], ["eskalator", 41.0, 17.0], ["kios", 24.0, 31.6], ["kios", 38.2, 31.6, true], ["papan_neon", 31.0, 14.4], ["pot", 27.0, 21.0], ["pot", 35.0, 21.0], ["pot", 27.0, 29.6], ["pot", 35.0, 29.6], ["bangku", 24.4, 23.4], ["bangku", 37.8, 23.4],
		["etalase", 27.6, 15.8], ["etalase", 34.4, 15.8], ["manekin", 25.4, 15.6], ["manekin2", 36.8, 15.6], ["akar_dinding", 44.0, 14.6], ["rolling", 18.6, 14.8], ["semak1", 43.6, 35.4], ["rumput1", 42.6, 35.8], ["bunga1", 18.4, 35.6], ["semak2", 18.0, 34.4], ["troli", 28.0, 35.0]])
	k.loot("tong_sampah", 17.8 * T, 23.6 * T, "sampah")
	k.loot("mesin_minuman", 44.2 * T, 23.6 * T, "toko", {"air_bersih": 1}, false, "mal:minuman")
	k.loot("kardus", 43.4 * T, 29.6 * T, "kardus")
	_marks([["genangan1", 33.6, 28.6], ["kertas2", 22.4, 27.8], ["lumut1", 42.6, 34.4], ["lumut2", 19.0, 33.4], ["kertas1", 36.6, 19.4], ["akar1", 42.8, 18.4], ["gosong", 28.4, 24.2]])
	k.glow("cyan", 31.0 * T, 25.0 * T, 0.6, 0.1, false, "!daya_mal", 2.2)
	k.glow("warm", 31.0 * T, 20.0 * T, 0.8, 0.0, false, "daya_mal", 2.0)
	k.glow("red", 31.0 * T, 13.8 * T, 0.8, 0.4, false, "daya_mal", 1.2)
	# Toko baju
	_put([["etalase", 5.0, 4.0], ["manekin", 7.4, 4.2], ["manekin2", 9.2, 4.2], ["manekin", 12.8, 6.6, true], ["manekin2", 4.4, 8.0], ["manekin", 11.0, 9.4], ["sofa", 7.0, 10.6]])
	k.loot("lemari", 11.4 * T, 3.7 * T, "lemari", {"kain": 2}, false, "mal:baju1")
	k.loot("rak", 13.4 * T, 3.6 * T, "lemari", {"kain": 1})
	k.decal("karpet", 7.0 * T, 7.6 * T)
	# Kantor pengelola: kunci
	_put([["meja", 21.0, 6.8], ["kursi", 21.0, 5.6], ["meja", 26.4, 6.8], ["kursi", 27.6, 7.2], ["foto_dinding", 23.6, 2.3], ["jam", 20.0, 2.3], ["server_mati", 28.6, 4.0]])
	k.loot("laci", 19.2 * T, 3.6 * T, "laci", {"kunci_mal": 1}, false, "mal:laci_kunci")
	k.loot("rak", 25.6 * T, 3.6 * T, "laci", {"baterai": 1})
	k.note("mal_pengelola", "surat", 26.4 * T, 7.6 * T, "tahu_kunci")
	k.mark("kunci", 19.2 * T, 4.6 * T, "n")
	# Toko elektronik
	_put([["tv", 34.8, 3.8], ["tv", 37.0, 3.8], ["etalase", 41.4, 4.0], ["kasir", 38.0, 9.0], ["sekat_kayu", 43.4, 8.8]])
	k.loot("rak", 43.4 * T, 3.6 * T, "bengkel", {"baterai": 2, "kabel": 1}, false, "mal:elektronik")
	k.loot("kardus", 33.8 * T, 10.6 * T, "bengkel")
	# Ruang listrik
	k.prop("panel", 11.6 * T, 26.7 * T)
	for i in 3:
		var s := PowerSwitch.new()
		s.group = "mal"
		s.index = i
		s.pattern = "011"
		s.solved_flag = &"daya_mal"
		s.prompt = ["saklar.lampu", "saklar.pintu", "saklar.pompa"][i]
		s.prop_done = "saklar_on"
		k.thing(s, "saklar", (5.0 + i * 2.0) * T, 26.6 * T, "mal:saklar%d" % i)
	k.note("mal_listrik", "surat", 5.0 * T, 33.6 * T)
	k.loot("peti", 12.2 * T, 35.4 * T, "bengkel", {"kabel": 1, "besi": 1}, false, "mal:peti_listrik")
	k.mark("panel", 7.0 * T, 28.2 * T, "n")
	_marks([["oli", 8.4, 31.0], ["genangan2", 5.4, 35.0]])
	# Tempat makan dan gudang
	for p: Array in [[50.6, 18.6], [54.6, 18.6], [50.6, 22.2], [56.4, 22.4]]:
		k.prop("meja_makan", p[0] * T, p[1] * T)
	_put([["papan_neon", 53.0, 14.4], ["kompor", 50.0, 15.7], ["dapur", 56.0, 15.7]])
	k.loot("kulkas", 58.2 * T, 15.7 * T, "dapur", {"sarden": 1}, false, "mal:kulkas")
	k.flag_prop("pintu_geser", 53.0 * T, 28.0 * T - 1, "laras_selamat", "pintu_geser_buka")
	var lock := k.action("", 53.0 * T, 27.2 * T, "ui.buka_pintu", "mal:pintu")
	lock.condition = "dengar_laras&!daya_mal"
	lock.needs = {"kunci_mal": 1}
	lock.flag = &"laras_selamat"
	lock.dialogue = "laras_bebas"
	lock.missing_dialogue = "laras_kunci"
	lock.sound = "pintu"
	lock.reach = 20.0
	var power := k.action("", 53.0 * T, 27.2 * T, "ui.buka_pintu", "mal:pintu_listrik")
	power.condition = "dengar_laras&daya_mal"
	power.flag = &"laras_selamat"
	power.dialogue = "laras_bebas"
	power.sound = "pintu"
	power.reach = 20.0
	k.zone(53.0 * T, 25.4 * T, 130, 70, {"flag": &"dengar_laras", "dialogue": "laras_pintu"})
	k.mark("laras", 53.0 * T, 25.8 * T)
	k.npc("laras", 51.6 * T, 31.0 * T, "s", "idle", "!laras_selamat", ["|laras_kunci"])
	k.npc("jaya", 54.8 * T, 31.6 * T, "sw", "idle", "!laras_selamat", ["|laras_kunci"])
	_put([["matras", 49.4, 30.4], ["matras", 57.2, 30.4], ["lentera", 53.0, 33.0], ["sekat_kayu", 57.6, 35.4]])
	k.glow("warm", 53.0 * T, 32.6 * T, 0.9, 0.2)
	k.loot("kardus", 49.2 * T, 35.4 * T, "medis", {"penawar": 1})
	# Penghuni gelap
	k.robot("maw", 31.0 * T, 21.0 * T, [[-190, 20], [-180, 240], [170, 230], [190, 0]], "masuk_mal", true)
	k.robot("rift", 24.0 * T, 7.8 * T, [[-90, 40], [90, 40]], "masuk_mal", true)
	k.robot("rift", 53.6 * T, 20.6 * T, [[-70, 0], [60, 8]], "masuk_mal", true, false, 1)
	k.robot("sporeling", 8.6 * T, 17.0 * T, [[-70, 0]], "masuk_mal")
	k.robot("sporeling", 12.6 * T, 17.4 * T, [[-50, 0]], "masuk_mal")
	k.robot("weaver", 38.4 * T, 7.2 * T, [[-80, 20], [60, 10]], "masuk_mal")
	k.robot("choir", 31.0 * T, 33.6 * T, [], "daya_mal&!laras_selamat", true, true)
	k.decal("keset", 31 * T, 36.6 * T)
	k.glow("warm", 31 * T, 37.4 * T, 0.8)
	k.zone(31.0 * T, 35.4 * T, 220, 80, {"flag": &"masuk_mal", "dialogue": "mal_masuk"})
	k.mark("masuk", 31 * T, 36.2 * T, "n")
	k.door("taman", "mal", 31 * T, 39.2 * T)


# ======================================================================= HELIX
func helix() -> void:
	k.start("helix", "tempat.helix", 74, 54, true, 606)
	k.root.tint = Color(0.62, 0.72, 0.90)
	k.root.lit_flag = "daya_helix"
	k.root.lit_tint = Color(0.84, 0.92, 1.0)
	k.root.music = "musik_helix"
	k.root.ambience = "suasana_helix"
	k.root.hunters.assign(["hound+hound", "bulwark", "crawler+crawler+drone"])
	k.root.hunter_flag = "relai_a"
	k.blank()
	k.carve("l", 30, 42, 43, 48)  # lobi
	k.carve("l", 36, 39, 37, 41)
	k.carve("l", 5, 31, 68, 38)  # aula utama
	k.carve("l", 5, 17, 23, 27)  # lab barat
	k.carve("l", 13, 28, 14, 30)
	k.carve("l", 50, 17, 68, 27)  # server timur
	k.carve("l", 58, 28, 59, 30)
	k.carve("c", 26, 13, 47, 27)  # aula perakitan (arena)
	k.carve("c", 36, 28, 37, 30)
	k.carve("w", 5, 4, 16, 13)  # ruang kerja Ibu
	k.carve("l", 9, 14, 10, 16)
	k.carve("l", 56, 4, 68, 13)  # gudang spesimen
	k.carve("l", 62, 14, 63, 16)
	k.carve("l", 31, 3, 42, 8)  # pintu inti
	k.carve("l", 36, 9, 37, 12)
	k.carve("l", 36, 49, 37, 53)
	k.rooms("we", "lab")
	# Lobi
	_put([["patung", 32.0, 44.0], ["patung", 42.0, 44.0, true], ["kasir", 37.0, 44.4], ["sofa", 31.6, 48.2], ["sofa", 42.4, 48.2], ["panel_helix", 34.6, 41.8], ["jendela_helix", 31.6, 41.8], ["jendela_helix", 42.2, 41.8]])
	_marks([["lambang_helix", 37.0, 47.0], ["kertas1", 34.0, 46.4], ["akar1", 42.0, 46.0], ["gosong", 33.0, 45.6]])
	k.zone(37.0 * T, 46.6 * T, 260, 110, {"flag": &"di_helix", "dialogue": "helix_masuk", "place": "tempat.helix"})
	k.note("helix_lobi", "surat", 39.6 * T, 45.4 * T)
	# Aula utama
	for x: float in [8.0, 20.0, 27.0, 46.0, 53.0, 65.0]:
		k.prop("jendela_helix", x * T, 30.8 * T)
	for x: float in [16.4, 34.0, 40.0, 61.4]:
		k.prop("panel_helix", x * T, 30.8 * T)
	_put([["kapsul", 7.0, 32.0], ["kapsul", 10.0, 32.0], ["tabung_pecah", 24.0, 32.0], ["tabung", 50.0, 32.0], ["server", 66.4, 31.9], ["pilar", 22.0, 35.6], ["pilar", 52.0, 35.6], ["barikade", 30.0, 36.4], ["barikade", 44.4, 36.4], ["konveyor", 14.0, 37.6], ["konveyor", 60.0, 37.6, true]])
	k.loot("peti", 6.4 * T, 37.4 * T, "bengkel", {"emp": 1}, false, "helix:peti_aula")
	k.loot("rak_obat", 67.4 * T, 36.0 * T, "medis", {"obat": 1})
	for x: float in [12.0, 30.0, 44.0, 62.0]:
		k.glow("cyan", x * T, 32.0 * T, 0.7, 0.08, false, "", 1.3)
	_marks([["panah", 37.0, 33.2], ["oli", 26.0, 35.0], ["gosong", 47.0, 34.0], ["getah", 24.4, 33.4], ["kertas2", 56.0, 34.2]])
	# Lab barat: tabung percobaan + relai A
	for x: float in [6.6, 17.4, 20.2]:
		k.prop("tabung" if x < 18 else "tabung_pecah", x * T, 18.2 * T)
	_put([["meja_lab", 8.0, 22.6], ["meja_lab", 18.4, 22.6], ["meja_lab", 18.4, 26.0], ["kapsul", 22.4, 18.0], ["jendela_helix", 14.6, 16.8]])
	k.note("helix_verdant", "meja_lab", 8.0 * T, 26.0 * T, "tahu_mutasi", {"data_verdant": 1})
	k.loot("rak_obat", 5.8 * T, 24.0 * T, "medis", {"penawar": 1})
	var ra := k.action("relai", 13.4 * T, 19.6 * T, "ui.matikan_relai", "helix:relai_a")
	ra.flag = &"relai_a"
	ra.dialogue = "helix_relai_a"
	ra.sound = "daya_nyala"
	k.mark("relai_a", 13.4 * T, 20.6 * T, "n")
	k.glow("green", 8.0 * T, 18.4 * T, 0.8, 0.12, false, "", 1.2)
	k.glow("green", 19.0 * T, 18.4 * T, 0.8, 0.2, false, "", 1.2)
	_marks([["getah", 20.4, 20.4], ["spora2", 21.6, 24.6], ["kertas1", 10.6, 24.2]])
	# Server timur: teka-teki urutan daya + relai B
	for x: float in [51.4, 53.6, 55.8, 65.2, 67.4]:
		k.prop("server", x * T, 18.0 * T)
	for x: float in [52.6, 55.0, 64.2, 66.6]:
		k.prop("server" if x < 60 else "server_mati", x * T, 23.0 * T)
	for i in 3:
		var s := PowerSwitch.new()
		s.group = "helix"
		s.index = i
		s.pattern = "101"
		s.solved_flag = &"daya_helix"
		s.prompt = ["saklar.dingin", "saklar.alarm", "saklar.daya"][i]
		s.prop_done = "saklar_on"
		k.thing(s, "saklar", (58.0 + i * 1.4) * T, 16.6 * T, "helix:saklar%d" % i)
	k.note("helix_server", "surat", 60.4 * T, 24.4 * T)
	var rb := k.action("relai", 60.0 * T, 21.0 * T, "ui.matikan_relai", "helix:relai_b")
	rb.condition = "daya_helix"
	rb.flag = &"relai_b"
	rb.dialogue = "helix_relai_b"
	rb.sound = "daya_nyala"
	k.mark("relai_b", 60.0 * T, 22.0 * T, "n")
	k.mark("saklar", 59.4 * T, 18.0 * T, "n")
	k.glow("cyan", 53.6 * T, 18.4 * T, 0.8, 0.15, false, "", 1.3)
	k.glow("cyan", 65.2 * T, 18.4 * T, 0.8, 0.15, false, "", 1.3)
	k.loot("peti", 67.4 * T, 26.6 * T, "bengkel", {"baterai": 2}, false, "helix:peti_server")
	# Ruang kerja Ibu
	_put([["meja", 8.0, 7.6], ["foto_dinding", 8.0, 3.3], ["jam", 12.0, 3.3], ["rak", 13.6, 4.6], ["pot", 5.6, 4.8], ["pohon_muda", 15.6, 5.0], ["sofa", 14.0, 12.4], ["jendela_helix", 10.2, 3.8]])
	k.note("helix_ibu", "surat", 8.0 * T, 8.6 * T, "tahu_ibu")
	k.loot("laci", 6.6 * T, 4.6 * T, "laci", {"obat": 1}, false, "helix:laci_ibu")
	k.mark("ibu", 8.0 * T, 9.6 * T, "n")
	k.glow("warm", 9.0 * T, 6.4 * T, 0.9, 0.0, false, "", 1.4)
	k.decal("karpet", 9.0 * T, 10.4 * T)
	# Gudang spesimen
	for x: float in [57.4, 60.0, 65.0, 67.4]:
		k.prop("tabung" if x < 66 else "tabung_pecah", x * T, 5.2 * T)
	_put([["kapsul", 57.4, 9.6], ["kapsul", 67.2, 9.6], ["meja_lab", 62.4, 8.6]])
	k.loot("peti", 58.0 * T, 12.6 * T, "medis", {"spesimen": 2, "suar": 1}, false, "helix:peti_spesimen")
	k.loot("rak_obat", 66.6 * T, 12.4 * T, "medis")
	k.glow("green", 62.0 * T, 6.0 * T, 0.9, 0.2, false, "", 1.6)
	k.spore(62.4 * T, 9.4 * T, 220, 150, 6.0)
	# Aula perakitan: Iron Saint
	k.flag_prop("pintu_geser", 37.0 * T, 31.0 * T - 1, "relai_a&relai_b", "pintu_geser_buka")
	k.arena("saint", 37.0 * T, 20.4 * T, 680, 440, {"condition": "relai_a&relai_b&!saint_kalah", "win_flag": &"saint_kalah", "met_flag": &"saint_bertemu", "intro": "bos_saint", "music": "musik_bos",
		"boss_at": Vector2(0, -40), "gate_at": Vector2(0, 10.6 * T - 1), "gate_prop": "pintu_geser", "retry_mark": "aula", "drops": {"besi": 4, "kabel": 3, "baterai": 3, "obat": 1}})
	k.mark("arena", 37.0 * T, 25.0 * T, "n")
	k.mark("aula", 37.0 * T, 33.4 * T, "n")
	_put([["lengan", 28.0, 15.0], ["lengan", 45.6, 15.0, true], ["konveyor", 29.4, 27.4], ["konveyor", 44.4, 27.4, true], ["panel_helix", 33.0, 12.8], ["panel_helix", 41.0, 12.8]])
	_marks([["gosong", 33.0, 21.0], ["oli", 41.0, 19.0], ["gosong", 38.6, 24.6, true], ["lambang_helix", 37.0, 20.0], ["oli", 31.0, 24.0]])
	k.glow("red", 28.4 * T, 14.6 * T, 0.8, 0.3, false, "!saint_kalah", 1.3)
	k.glow("red", 45.4 * T, 14.6 * T, 0.8, 0.3, false, "!saint_kalah", 1.3)
	k.flag_prop("pintu_geser", 37.0 * T, 13.0 * T - 1, "saint_kalah", "pintu_geser_buka")
	# Pintu inti
	k.zone(37.0 * T, 6.6 * T, 150, 90, {"condition": "saint_kalah&!jaya_ikut", "flag": &"pintu_ditahan", "dialogue": "raka_pintu"})
	k.zone(37.0 * T, 6.6 * T, 150, 90, {"condition": "saint_kalah&jaya_ikut", "flag": &"pintu_ditahan", "dialogue": "jaya_pintu"})
	k.mark("pintu", 37.0 * T, 7.0 * T, "n")
	_put([["server", 32.4, 3.9], ["server", 41.6, 3.9], ["panel_helix", 34.8, 2.8], ["panel_helix", 39.2, 2.8]])
	k.prop("pintu_geser", 37.0 * T, 3.2 * T)
	var core := k.door("inti", "masuk", 37.0 * T, 3.7 * T, 16.0)
	core.locked_unless = "pintu_ditahan"
	k.mark("inti", 37.0 * T, 5.4 * T)
	k.glow("cyan", 37.0 * T, 3.4 * T, 0.9, 0.1, false, "", 1.2)
	# Musuh
	k.robot("bulwark", 37.0 * T, 35.6 * T, [[-160, 0], [160, 0]], "di_helix")
	k.robot("sentinel", 24.4 * T, 34.6 * T, [[-120, 10], [60, 0]], "di_helix")
	k.robot("hound", 56.0 * T, 34.0 * T, [[-120, 0], [120, 10]], "di_helix")
	k.robot("hound", 58.4 * T, 35.6 * T, [[-120, 0], [100, 0]], "di_helix", false, false, 1)
	k.robot("reclaimer", 48.0 * T, 33.4 * T, [[-60, 0], [60, 10]], "di_helix")
	k.robot("railstalk", 26.0 * T, 33.0 * T, [[-150, 0], [120, 0]], "relai_b")
	k.robot("pulse", 62.0 * T, 20.6 * T, [[-60, 30], [50, 20]], "di_helix", true)
	k.robot("grafted", 13.0 * T, 24.0 * T, [[-90, 0], [90, 20]], "di_helix", true)
	k.robot("choir", 59.4 * T, 25.4 * T, [], "di_helix", true, true)
	k.robot("weaver", 11.0 * T, 34.6 * T, [[-90, 0], [90, 10]], "di_helix")
	k.robot("rootbound", 62.4 * T, 11.0 * T, [[-60, 0]], "di_helix", true)
	k.robot("drone", 37.0 * T, 32.4 * T, [[-190, 10], [190, 10]], "relai_a")
	k.robot("bloom", 21.4 * T, 25.6 * T, [], "di_helix", true, true, 2)
	k.decal("keset", 37 * T, 48.6 * T)
	k.glow("warm", 37 * T, 49.4 * T, 0.8)
	k.mark("masuk", 37 * T, 48.2 * T, "n")
	k.door("taman", "helix", 37 * T, 51.2 * T)


# ======================================================================= INTI
func inti() -> void:
	k.start("inti", "tempat.inti", 42, 36, true, 707)
	k.root.tint = Color(0.56, 0.66, 0.92)
	k.root.music = "musik_helix"
	k.root.combat_music = ""
	k.root.ambience = "suasana_helix"
	k.blank()
	k.carve("l", 5, 5, 36, 21)
	k.carve("l", 20, 22, 21, 24)
	k.carve("l", 13, 25, 28, 30)
	k.carve("l", 20, 31, 21, 35)
	k.rooms("we", "lab")
	k.prop("inti_helix", 21.0 * T, 5.8 * T)
	k.glow("cyan", 21.0 * T, 4.0 * T, 1.0, 0.1, false, "!avatar_kalah", 2.6)
	k.glow("red", 21.0 * T, 7.6 * T, 0.9, 0.3, false, "avatar_kalah", 2.2)
	for x: float in [7.0, 9.4, 11.8, 14.2, 27.8, 30.2, 32.6, 35.0]:
		k.prop("server", x * T, 5.9 * T)
	for x: float in [16.6, 25.4]:
		k.prop("panel_helix", x * T, 4.8 * T)
	_marks([["lambang_helix", 21.0, 13.4], ["lambang_helix", 21.0, 27.6]])
	for x: float in [8.0, 14.0, 28.0, 34.0]:
		k.glow("cyan", x * T, 6.0 * T, 0.7, 0.12, false, "", 1.2)
	# Kursi Ibu, dan lubang ke reaktor yang terbuka setelah Avatar runtuh
	k.prop("kursi_ibu", 26.0 * T, 8.6 * T)
	k.mark("ibu", 21.0 * T, 11.2 * T, "n")
	k.zone(21.0 * T, 14.0 * T, 420, 220, {"condition": "avatar_kalah", "flag": &"kursi_kosong", "dialogue": "inti_kosong"})
	k.flag_prop("lubang", 21.0 * T, 9.4 * T, "avatar_kalah", "", true)
	var down := k.door("reaktor", "masuk", 21.0 * T, 9.9 * T, 18.0)
	down.prompt = "ui.turun"
	down.condition = "avatar_kalah"
	down.hide_when_false = true
	k.mark("reaktor", 21.0 * T, 11.4 * T)
	k.arena("avatar", 21.0 * T, 14.0 * T, 960, 420, {"condition": "pintu_ditahan&!avatar_kalah", "win_flag": &"avatar_kalah", "met_flag": &"avatar_bertemu", "intro": "bos_avatar", "music": "musik_avatar",
		"boss_at": Vector2(0, 0), "gate_at": Vector2(0, 11.0 * T - 1), "gate_prop": "pintu_geser", "retry_mark": "ruang", "drops": {}})
	k.mark("arena", 21.0 * T, 19.0 * T, "n")
	# Ruang antara
	k.mark("ruang", 21.0 * T, 28.0 * T, "n")
	k.zone(21.0 * T, 28.4 * T, 220, 70, {"flag": &"dengar_radio", "dialogue": "inti_radio"})
	k.loot("rak_obat", 14.6 * T, 26.0 * T, "medis", {"obat": 2, "perban": 2}, false, "inti:obat")
	k.loot("peti", 27.4 * T, 26.2 * T, "bengkel", {"emp": 1}, false, "inti:peti")
	k.note("inti_log", "meja_lab", 25.0 * T, 29.4 * T)
	_put([["kapsul", 13.8, 29.8], ["server_mati", 17.4, 25.9], ["server", 24.6, 25.9]])
	k.decal("keset", 21 * T, 30.6 * T)
	k.mark("masuk", 21 * T, 30.0 * T, "n")
	k.door("helix", "inti", 21 * T, 33.2 * T)


# ======================================================================= REAKTOR
func reaktor() -> void:
	k.start("reaktor", "tempat.reaktor", 40, 36, true, 808)
	k.root.tint = Color(0.62, 0.42, 0.50)
	k.root.music = "musik_runtuh"
	k.root.combat_music = ""
	k.root.ambience = "suasana_helix"
	k.blank()
	k.carve("c", 5, 5, 34, 22)
	k.carve("c", 19, 23, 20, 25)
	k.carve("c", 13, 26, 26, 31)
	k.carve("c", 19, 32, 20, 35)
	k.rooms("we", "concrete")
	k.prop("tabung_reaktor", 20.0 * T, 7.6 * T)
	k.glow("red", 20.0 * T, 5.4 * T, 1.0, 0.12, false, "", 2.8)
	for x: float in [8.0, 32.0]:
		k.glow("red", x * T, 14.0 * T, 0.7, 0.25, false, "", 1.5)
		k.prop("tabung_pecah", x * T, 6.0 * T)
	_put([["server_mati", 11.4, 5.9], ["server_mati", 13.6, 5.9], ["server_mati", 26.6, 5.9], ["server_mati", 28.8, 5.9], ["kapsul", 6.4, 20.6], ["kapsul", 33.2, 20.6]])
	_marks([["akar1", 14.0, 10.0], ["akar2", 26.0, 10.6], ["akar1", 20.0, 17.0, true], ["akar2", 10.0, 17.4], ["akar1", 30.0, 18.0], ["getah", 23.0, 14.0], ["getah", 16.6, 19.4], ["gosong", 12.0, 13.0], ["akar2", 20.0, 28.4]])
	k.arena("lasthost", 20.0 * T, 14.0 * T, 860, 500, {"condition": "di_reaktor&!inang_kalah", "win_flag": &"inang_kalah", "met_flag": &"inang_bertemu", "intro": "bos_inang", "music": "musik_abyss",
		"boss_at": Vector2(0, -70), "gate_at": Vector2(0, 12.0 * T - 1), "gate_prop": "pintu_geser", "retry_mark": "ruang", "drops": {}})
	k.mark("arena", 20.0 * T, 19.6 * T, "n")
	k.npc("ibu", 20.0 * T, 10.6 * T, "s", "idle", "inang_kalah&!keputusan", ["|ibu_akhir"])
	k.mark("ibu", 20.0 * T, 11.6 * T, "n")
	k.glow("warm", 20.0 * T, 10.0 * T, 0.9, 0.05, false, "inang_kalah", 1.4)
	# Ruang antara
	k.mark("ruang", 20.0 * T, 29.0 * T, "n")
	k.mark("masuk", 20.0 * T, 30.6 * T, "n")
	k.zone(20.0 * T, 29.6 * T, 200, 90, {"flag": &"di_reaktor", "place": "tempat.reaktor"})
	k.loot("rak_obat", 14.4 * T, 27.0 * T, "medis", {"obat": 2, "penenang": 2}, false, "reaktor:obat")
	k.loot("peti", 25.4 * T, 27.2 * T, "bengkel", {"emp": 1, "suar": 1}, false, "reaktor:peti")
	k.note("reaktor_ibu", "surat", 25.0 * T, 30.0 * T)
	k.glow("red", 20.0 * T, 28.0 * T, 0.6, 0.2, false, "", 1.4)
	k.decal("keset", 20.0 * T, 31.6 * T)
	k.door("inti", "reaktor", 20.0 * T, 34.2 * T)


# ======================================================================= RUMAH SAKIT KARANTINA
func rumah_sakit() -> void:
	k.start("rumah_sakit", "tempat.rumah_sakit", 50, 42, true, 909)
	k.root.tint = Color(0.58, 0.60, 0.74)
	k.root.music = "musik_karantina"
	k.root.ambience = "suasana_dalam"
	k.root.hunters.assign(["sporeling+sporeling", "stalker", "crawler+crawler"])
	k.root.hunter_flag = "masuk_rs"
	k.blank()
	k.carve("l", 19, 32, 30, 37)  # lobi
	k.carve("l", 24, 38, 25, 41)
	k.carve("l", 24, 28, 25, 31)
	k.carve("l", 4, 23, 45, 27)  # koridor karantina
	k.carve("l", 4, 13, 17, 20)  # bangsal anak
	k.carve("l", 10, 21, 11, 22)
	k.carve("l", 33, 13, 45, 20)  # bangsal dewasa
	k.carve("l", 38, 21, 39, 22)
	k.carve("l", 20, 15, 30, 20)  # arsip
	k.carve("l", 24, 21, 25, 22)
	k.carve("c", 13, 3, 36, 11)  # ruang uji (arena)
	k.carve("c", 24, 12, 25, 14)
	k.carve("l", 34, 31, 46, 34)  # sayap yang ambles, hanya bisa diseberangi dengan Hook Lash
	k.carve("l", 35, 28, 36, 30)
	k.rooms("we", "lab")
	# Lobi
	_put([["kasir", 28.0, 35.6], ["sofa", 20.6, 36.8], ["sofa", 29.0, 36.8], ["infus", 28.8, 33.4], ["ranjang_rs", 20.4, 34.8], ["panel_helix", 22.0, 31.8], ["jam", 28.0, 31.4]])
	_marks([["kertas1", 23.0, 35.0], ["kertas2", 27.4, 36.0], ["spora1", 21.6, 33.4], ["panah", 25.0, 30.4]])
	k.zone(25.0 * T, 35.6 * T, 260, 90, {"flag": &"masuk_rs", "dialogue": "rs_masuk", "place": "tempat.rumah_sakit"})
	k.note("rs_perawat", "surat", 26.0 * T, 34.6 * T)
	k.glow("warm", 25.0 * T, 33.0 * T, 0.7, 0.3, false, "", 1.4)
	# Koridor: lampu darurat yang dimakan Pulse Eater
	for x: float in [7.0, 14.0, 20.0, 30.0, 36.0, 43.0]:
		k.glow("red", x * T, 23.4 * T, 0.8, 0.15, false, "", 1.2)
	_put([["ranjang_rs", 6.8, 25.0], ["ranjang_rs", 28.6, 27.4], ["infus", 7.8, 24.6], ["tirai", 17.0, 24.0], ["tirai", 33.0, 24.0], ["barikade", 42.6, 27.4], ["server_mati", 5.0, 23.9], ["rak", 21.6, 23.8]])
	_marks([["gosong", 15.0, 26.0], ["akar1", 31.0, 25.6], ["akar2", 6.4, 26.4], ["getah", 40.4, 25.4], ["spora2", 12.6, 25.4], ["lumut1", 26.4, 26.4]])
	k.loot("peti", 4.8 * T, 26.8 * T, "medis", {"perban": 1}, false, "rumah_sakit:peti_koridor")
	# Bangsal anak: tujuh ranjang kecil
	for i in 7:
		k.prop("ranjang_kecil", (5.0 + (i % 4) * 3.4) * T, (15.4 if i < 4 else 19.0) * T)
	_put([["tirai", 9.0, 13.9], ["infus", 16.4, 15.0], ["laci", 16.6, 19.4]])
	k.zone(11.0 * T, 18.6 * T, 210, 90, {"flag": &"lihat_bangsal", "dialogue": "rs_bangsal"})
	k.note("rs_gambar", "surat", 15.4 * T, 17.4 * T)
	k.glow("green", 6.0 * T, 14.4 * T, 0.6, 0.1, false, "", 1.3)
	_marks([["kertas1", 8.0, 17.4], ["kertas2", 13.0, 16.6], ["lumut2", 5.4, 19.6]])
	# Bangsal dewasa
	for x: float in [34.6, 37.4, 42.0, 44.6]:
		k.prop("ranjang_rs", x * T, 15.6 * T)
	_put([["infus", 35.8, 15.0], ["tirai", 40.0, 13.9], ["ranjang_rs", 44.6, 19.6], ["tabung_pecah", 33.8, 19.4]])
	k.loot("rak_obat", 41.0 * T, 19.8 * T, "medis", {"obat": 1, "daun_obat": 1}, false, "rumah_sakit:rak_bangsal")
	k.spore(41.0 * T, 16.6 * T, 260, 140, 6.0)
	k.glow("green", 43.0 * T, 14.4 * T, 0.7, 0.2, false, "", 1.3)
	# Arsip: berkas Subjek 07
	_put([["server", 21.0, 15.9], ["server_mati", 23.0, 15.9], ["server", 27.6, 15.9], ["server_mati", 29.6, 15.9], ["rak", 20.8, 19.6], ["rak", 29.8, 19.6]])
	var file := k.action("meja_lab", 27.6 * T, 18.4 * T, "ui.baca_berkas", "rumah_sakit:arsip")
	file.flag = &"tahu_sam"
	file.dialogue = "rs_arsip"
	file.sound = "daya_nyala"
	k.mark("arsip", 27.6 * T, 19.4 * T, "n")
	k.glow("cyan", 27.6 * T, 16.0 * T, 0.8, 0.1, false, "", 1.3)
	# Ruang uji: ABYSS Mirror
	k.flag_prop("pintu_geser", 25.0 * T, 15.0 * T - 1, "tahu_sam", "pintu_geser_buka")
	k.arena("mirror", 25.0 * T, 7.6 * T, 740, 270, {"condition": "tahu_sam&!mirror_kalah", "win_flag": &"mirror_kalah", "met_flag": &"mirror_bertemu", "intro": "bos_cermin", "music": "musik_bos_mutan",
		"boss_at": Vector2(0, -20), "gate_at": Vector2(0, 7.4 * T - 1), "gate_prop": "pintu_geser", "retry_mark": "arsip", "drops": {"spesimen": 3, "obat": 1, "penenang": 1}})
	k.mark("arena", 25.0 * T, 10.4 * T, "n")
	for x: float in [14.4, 17.0, 33.0, 35.4]:
		k.prop("kapsul", x * T, 4.6 * T)
	_put([["tabung", 20.4, 4.2], ["tabung_pecah", 29.6, 4.2], ["panel_helix", 25.0, 2.8]])
	_marks([["lambang_helix", 25.0, 7.4], ["gosong", 18.0, 9.0], ["gosong", 32.0, 7.0, true]])
	k.glow("cyan", 20.4 * T, 4.0 * T, 0.8, 0.12, false, "", 1.4)
	k.glow("cyan", 32.0 * T, 6.0 * T, 0.7, 0.2, false, "", 1.6)
	# Sayap ambles: lubang memotong ruangan; sulur ABYSS menyeberanginya
	for y: float in [32.1, 33.2, 34.3, 35.4]:
		k.prop("lubang", 39.4 * T, y * T)
	for row: Array in [[41.8, 33.4, 20.0], [36.6, 33.4, -20.0]]:
		var h := Hook.new()
		h.name = k._name("kait")
		h.position = Vector2(row[0], row[1]) * T
		h.landing = Vector2(row[2], 6)
		k._add(k.objects, h)
	k.loot("rak_obat", 45.0 * T, 32.0 * T, "medis", {"obat": 2, "penenang": 1}, false, "rumah_sakit:farmasi")
	k.loot("peti", 43.6 * T, 32.4 * T, "bengkel", {"emp": 1, "baterai": 2}, false, "rumah_sakit:peti_farmasi")
	k.note("rs_abyss", "surat", 44.4 * T, 34.0 * T)
	k.glow("warm", 44.4 * T, 32.0 * T, 0.8, 0.1, false, "", 1.2)
	k.glow("red", 36.0 * T, 31.6 * T, 0.6, 0.3, false, "", 1.0)
	# Penghuni baru
	k.robot("glassback", 30.0 * T, 25.6 * T, [[-160, 0], [120, 0]], "masuk_rs", true)
	k.robot("pulse", 13.0 * T, 25.4 * T, [[-120, 0], [160, 0]], "masuk_rs", true)
	k.robot("stalker", 36.4 * T, 18.4 * T, [], "masuk_rs")
	k.robot("sporeling", 42.6 * T, 18.0 * T, [[-50, 0]], "masuk_rs")
	k.robot("sporeling", 38.0 * T, 26.4 * T, [[60, 0]], "masuk_rs")
	k.robot("grafted", 22.6 * T, 18.6 * T, [[40, 10]], "masuk_rs", true, false, 1)
	k.robot("pulse", 41.0 * T, 25.0 * T, [[-60, 0]], "lihat_bangsal", false, false, 1)
	k.decal("keset", 25.0 * T, 37.6 * T)
	k.mark("masuk", 25.0 * T, 36.8 * T, "n")
	k.door("taman", "rumah_sakit", 25.0 * T, 40.2 * T)
