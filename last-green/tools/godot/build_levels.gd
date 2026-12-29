extends RefCounted
## Menyusun area Bab 1 (dan memanggil build_levels_v2.gd untuk Bab 2-5) menjadi scenes/world/levels/*.tscn.
##   godot --headless --path . -s tools/godot/run.gd -- build_levels [nama_area ...]
## Hasilnya scene biasa: bisa dibuka dan digeser di editor. Menjalankan ulang skrip ini menimpanya.

const Kit := preload("res://tools/godot/level_kit.gd")
const T := 32.0

var k: Kit


func run(only: PackedStringArray) -> void:
	for n: String in ["rusun", "minimarket", "laundry", "apotek", "rumah2", "bengkel", "distrik"]:
		if only.is_empty() or n in only:
			k = Kit.new()
			call(n)
			k.save()
	var late: RefCounted = load("res://tools/godot/build_levels_v2.gd").new()
	late.run(only)


# ======================================================================= RUSUN
func rusun() -> void:
	k.start("rusun", "tempat.rusun", 28, 18, true, 11)
	k.root.tint = Color(0.82, 0.84, 0.94)
	var room := "#........##.......##.......#"
	var gap := "####..#######..#######..####"
	var hall := "#KKKKKKKKKKKKKKKKKKKKKKKKKK#"
	var full := "############################"
	k.interior([full, full, full, room, room, room, room, room, room, gap, gap, gap, hall, hall, hall, hall, "#############KK#############", "#############KK#############"], "wa", "wood")
	var y0 := 3 * T
	# Kamar pemain
	k.decal("karpet", 4.4 * T, 6.4 * T)
	k.prop("ranjang", 2.0 * T, y0 + 56)
	k.prop("jendela_siang", 3.7 * T, y0 - 6)
	k.glow("warm", 3.8 * T, 4.6 * T, 0.5, 0.0, false, "", 1.0)
	k.loot("lemari", 5.7 * T, y0 + 20, "lemari", {"tongkat_mekanik": 1, "perban": 1}, false, "rusun:lemari_sena")
	k.prop("poster1", 7.1 * T, y0 - 10)
	k.prop("kursi", 7.6 * T, 5.0 * T)
	k.note("surat_ibu", "meja", 7.6 * T, 6.2 * T)
	k.prop("pot", 1.7 * T, 8.6 * T)
	k.mark("mulai", 3.6 * T, 5.2 * T)
	k.mark("lemari", 5.7 * T, y0 + 26)
	# Dapur tetangga
	k.loot("kulkas", 11.9 * T, y0 + 20, "dapur", {"sarden": 1, "air_bersih": 1}, false, "rusun:kulkas")
	k.prop("dapur", 14.2 * T, y0 + 20)
	k.prop("jendela", 16.3 * T, y0 - 6)
	k.glow("cyan", 16.3 * T, 4.4 * T, 0.45)
	k.prop("meja", 15.6 * T, 7.0 * T)
	k.prop("kursi", 14.4 * T, 7.4 * T)
	k.loot("kardus", 11.8 * T, 8.0 * T, "kardus")
	# Kamar kosong berakar
	k.prop("akar_dinding", 21.2 * T, y0 - 4)
	k.loot("laci", 24.6 * T, y0 + 18, "laci", {"foto": 1}, false, "rusun:laci_foto")
	k.prop("foto_dinding", 24.6 * T, y0 - 24)
	k.prop("sofa", 25.3 * T, 7.4 * T)
	k.prop("rumput1", 20.8 * T, 4.2 * T)
	k.prop("rumput2", 21.6 * T, 3.9 * T)
	k.prop("bunga1", 22.1 * T, 4.4 * T)
	k.decal("lumut1", 21.4 * T, 4.3 * T)
	k.glow("green", 21.4 * T, 4.2 * T, 0.4)
	# Koridor
	k.decal("kertas1", 7.2 * T, 14.2 * T)
	k.decal("genangan2", 19.6 * T, 14.6 * T)
	k.decal("lumut2", 25.2 * T, 13.2 * T)
	k.prop("panel", 9.0 * T, 12 * T - 6)
	k.prop("jam", 17.6 * T, 12 * T - 20)
	k.prop("poster2", 19.4 * T, 12 * T - 12)
	k.loot("kantong", 2.0 * T, 13.0 * T, "sampah")
	k.loot("kardus", 25.6 * T, 14.8 * T, "kardus", {"kain": 1})
	k.prop("tong_sampah", 11.0 * T, 12 * T + 14)
	k.prop("pot", 16.4 * T, 15.6 * T)
	k.prop("galon", 26.2 * T, 12 * T + 16)
	k.prop("motor", 20.8 * T, 12 * T + 16)
	k.robot("crawler", 21.0 * T, 14.0 * T, [[-120, 0], [60, 10]], "item:tongkat_mekanik", true)
	k.decal("keset", 14 * T, 15.6 * T)
	k.glow("warm", 14 * T, 16.6 * T, 0.9)
	k.mark("keluar", 14 * T, 16.2 * T, "n")
	k.mark("masuk", 14 * T, 15.0 * T, "n")
	k.door("distrik", "rusun", 14 * T, 17.2 * T)


# ======================================================================= MINIMARKET
func minimarket() -> void:
	k.start("minimarket", "tempat.minimarket", 28, 20, true, 22)
	k.root.tint = Color(0.56, 0.60, 0.80)
	k.root.lit_flag = "daya_minimarket"
	k.root.lit_tint = Color(0.96, 0.97, 1.0)
	var f := "############################"
	var a := "#ccccccc#..........#ccccccc#"
	var b := "###cc####..........####cc###"
	var c := "#..........................#"
	k.interior([f, f, f, a, a, a, a, b, b, b, c, c, c, c, c, c, c, "############..##############", "############..##############", "############..##############"], "wb", "ceramic")
	var y0 := 3 * T
	var y1 := 10 * T
	# Ruang listrik
	var names := [[2.0, "saklar.lampu"], [4.0, "saklar.ac"], [6.0, "saklar.pintu"]]
	k.prop("panel", 7.3 * T, y0 - 8)
	for i in 3:
		var s := PowerSwitch.new()
		s.group = "minimarket"
		s.index = i
		s.pattern = "101"
		s.solved_flag = &"daya_minimarket"
		s.prompt = names[i][1]
		s.prop_done = "saklar_on"
		k.thing(s, "saklar", names[i][0] * T, y0 - 12, "minimarket:saklar%d" % i)
	k.loot("kardus", 6.9 * T, 6.6 * T, "kardus", {"plastik": 1})
	k.loot("laci", 1.7 * T, 5.4 * T, "laci", {"baterai": 1})
	k.decal("oli", 4.6 * T, 5.4 * T)
	k.mark("panel", 4.0 * T, 4.0 * T)
	k.glow("red", 7.3 * T, y0 - 30, 0.5, 0.4, false, "!daya_minimarket", 0.6)
	# Gudang tempat Mira terjebak
	k.flag_prop("pintu_geser", 24 * T, y1 - 1, "daya_minimarket", "pintu_geser_buka")
	k.loot("rak", 21.4 * T, y0 + 16, "toko", {"sarden": 1}, false, "minimarket:rak_gudang")
	k.prop("rak_kosong", 25.0 * T, y0 + 16)
	k.loot("kardus", 26.4 * T, 6.3 * T, "kardus")
	k.prop("matras", 21.2 * T, 6.6 * T)
	k.npc("mira", 23.8 * T, 5.4 * T, "s", "idle", "!mira_bebas", ["daya_minimarket|mira_bebas", "|mira_terjebak"])
	k.glow("warm", 22.4 * T, 5.8 * T, 0.7, 0.25, false, "", 0.8)
	k.mark("gudang", 23.8 * T, 6.4 * T)
	k.zone(24 * T, 10.8 * T, 96, 40, {"condition": "!daya_minimarket", "flag": &"dengar_mira", "dialogue": "mira_pintu"})
	# Toko
	for row: Array in [[10.6, 5.2, "toko", {}], [14.6, 5.2, "toko", {"biskuit": 1}], [10.6, 7.6, "", {}], [14.6, 7.6, "toko", {}], [6.4, 13.4, "toko", {"air_bersih": 1}], [6.4, 15.6, "", {}], [19.6, 13.6, "", {}], [23.6, 13.6, "toko", {}]]:
		if row[2] == "":
			k.prop("rak_kosong", row[0] * T, row[1] * T)
		else:
			k.loot("rak", row[0] * T, row[1] * T, row[2], row[3])
	k.prop("kulkas_buka", 17.4 * T, y0 + 20)
	k.prop("mesin_minuman", 1.9 * T, y1 + 20)
	k.prop("kasir", 16.6 * T, 14.8 * T)
	k.note("kasir", "surat", 18.6 * T, 14.9 * T)
	k.prop("troli", 21.4 * T, 16.2 * T)
	k.prop("troli", 9.8 * T, 12.4 * T, true)
	k.loot("kantong", 26.2 * T, 16.4 * T, "sampah")
	k.prop("poster1", 11.2 * T, y0 - 10)
	k.prop("poster2", 13.4 * T, y0 - 12)
	k.prop("jatuhan", 14.6 * T, 11.6 * T)
	k.decal("genangan1", 13.2 * T, 11.4 * T)
	k.decal("kertas2", 17.4 * T, 16.0 * T)
	k.decal("lumut1", 2.2 * T, 15.6 * T)
	k.prop("rumput1", 1.8 * T, 15.8 * T)
	k.prop("bunga2", 2.6 * T, 16.2 * T)
	k.robot("crawler", 12.6 * T, 9.0 * T, [[-40, 100], [110, 90]])
	k.robot("crawler", 21.4 * T, 14.8 * T, [[110, 10], [40, -60]])
	k.decal("keset", 13 * T, 16.6 * T)
	k.glow("warm", 13 * T, 17.4 * T, 0.8)
	k.zone(13 * T, 15.8 * T, 110, 50, {"flag": &"masuk_minimarket", "dialogue": "minimarket_masuk"})
	k.mark("masuk", 13 * T, 16.2 * T, "n")
	k.door("distrik", "minimarket", 13 * T, 18.4 * T)


# ======================================================================= LAUNDRY (SAFEHOUSE)
func laundry() -> void:
	k.start("laundry", "tempat.laundry", 24, 16, true, 33)
	k.root.music = "musik_rumah"
	k.root.tint = Color(0.72, 0.72, 0.86)
	k.root.lit_flag = "generator_nyala"
	k.root.lit_tint = Color(1.0, 0.97, 0.92)
	k.root.ruin_flag = "rumah_jatuh"
	k.root.ruin_tint = Color(0.50, 0.46, 0.62)
	k.root.ruin_music = "musik_runtuh"
	var f := "########################"
	var a := "#wwwwwwwwww#...........#"
	var b := "#wwwwwwwwww####..#######"
	var c := "#wwwwwwwwww............#"
	k.interior([f, f, f, a, a, a, a, b, b, b, c, c, c, c, "##########..############", "##########..############"], "wb", "ceramic")
	var y0 := 3 * T
	var y1 := 10 * T
	# Ruang tidur dan meja peta
	k.decal("karpet", 5.6 * T, 8.0 * T)
	var bed := RestPoint.new()
	k.thing(bed, "ranjang", 1.9 * T, y0 + 56, "laundry:ranjang")
	k.prop("matras", 3.6 * T, y0 + 52)
	k.prop("jendela", 2.7 * T, y0 - 6)
	k.prop("foto_dinding", 4.6 * T, y0 - 22)
	k.prop("buku", 5.6 * T, y0 + 18)
	k.prop("sofa", 8.6 * T, y0 + 26)
	k.prop("jam", 8.6 * T, y0 - 24)
	k.note("peta_raka", "meja_peta", 5.6 * T, 8.0 * T, "tahu_taman")
	k.loot("peti", 1.8 * T, 7.4 * T, "", {"perban": 1, "air_bersih": 1, "sarden": 1}, false, "laundry:peti")
	k.prop("pot", 10.4 * T, y0 + 12)
	k.npc("raka", 7.2 * T, 9.2 * T, "sw", "guard", "!raka_ikut&!raka_gugur&!rumah_jatuh", [
		"step:bab3/pulang|raka_malam", "step:s_kursi/serahkan|raka_kursi_beri", "bab2_tamat&!quest:s_kursi&!done:s_kursi|raka_kursi", "bab2_tamat|raka_peta", "bab2_mulai|raka_bab2",
		"inti_terpasang&!bab1_tamat|tamat", "bab1_tamat|raka_akhir", "step:s_obat/serahkan|raka_obat_beri", "past:utama/rakit_senjata&!b07_kalah&!dengar_b07|raka_kartu",
		"kenal_raka&!quest:s_obat&!done:s_obat|raka_luka", "past:utama/rakit_senjata&!b07_kalah|raka_gerbang", "step:utama/rakit_senjata|raka_rakit", "step:utama/perbaiki_generator|raka_pasang", "kenal_raka|raka_tunggu", "|raka_kenal"])
	k.mark("raka", 7.2 * T, 9.7 * T)
	# Bengkel kecil
	var hiss := k.action("radio", 12.8 * T, y0 + 18, "ui.dengarkan", "laundry:radio")
	hiss.condition = "bab2_mulai&!rumah_jatuh"
	hiss.flag = &"sinyal_apt"
	hiss.dialogue = "radio_apt"
	hiss.sound = "radio"
	var bench := Station.new()
	bench.station = RecipeData.Station.WORKBENCH
	bench.prompt = "ui.pakai_meja"
	k.thing(bench, "workbench", 15.8 * T, y0 + 24, "laundry:meja")
	k.mark("meja", 15.8 * T, y0 + 30)
	var gen := k.action("generator", 20.6 * T, y0 + 30, "ui.perbaiki_generator", "laundry:generator")
	gen.needs = {"kabel": 3, "besi": 4, "sekring": 1}
	gen.condition = "past:utama/bicara_raka"
	gen.flag = &"generator_nyala"
	gen.prop_done = "generator_on"
	gen.dialogue = "generator_nyala"
	gen.sound = "daya_nyala"
	var core := k.action("", 20.6 * T, y0 + 34, "ui.pasang_inti", "laundry:inti")
	core.needs = {"inti_daya": 1}
	core.condition = "past:utama/kalahkan_b07"
	core.flag = &"inti_terpasang"
	core.dialogue = "tamat"
	core.sound = "daya_nyala"
	core.reach = 26.0
	core.rank = 1.0
	k.mark("generator", 20.6 * T, y0 + 40)
	k.glow("warm", 20.6 * T, y0 + 6, 0.8, 0.12, false, "generator_nyala", 1.2)
	k.glow("cyan", 12.8 * T, y0 + 2, 0.6, 0.2, false, "generator_nyala", 0.7)
	k.glow("warm", 6.0 * T, 6.0 * T, 0.7, 0.0, false, "generator_nyala", 1.5)
	k.glow("warm", 15.0 * T, 12.0 * T, 0.7, 0.0, false, "generator_nyala", 1.5)
	k.glow("warm", 5.6 * T, 7.4 * T, 0.75, 0.3, false, "!generator_nyala", 0.9)
	# Ruang cuci, dapur, kebun
	for i in 3:
		k.prop("mesin_cuci" if i != 1 else "mesin_cuci_rusak", (12.6 + i * 1.12) * T, 11.6 * T)
	var cook := Station.new()
	cook.station = RecipeData.Station.KITCHEN
	cook.prompt = "ui.pakai_dapur"
	k.thing(cook, "dapur", 19.2 * T, y1 + 20, "laundry:dapur")
	k.prop("galon", 21.4 * T, y1 + 18)
	var garden := k.action("hidroponik", 20.4 * T, 13.4 * T, "ui.tanam_benih", "laundry:kebun")
	garden.needs = {"benih": 1}
	garden.condition = "quest:s_taman"
	garden.flag = &"benih_ditanam"
	garden.dialogue = "benih_ditanam"
	garden.sound = "ambil_penting"
	k.mark("kebun", 20.4 * T, 13.7 * T)
	var sprout := k.flag_prop("tunas", 20.2 * T, 13.4 * T + 1, "benih_ditanam", "", true)
	sprout.solid = false
	k.glow("green", 20.4 * T, 12.8 * T, 0.8, 0.1, false, "benih_ditanam", 0.7)
	k.npc("mira", 15.8 * T, 12.9 * T, "s", "idle", "mira_bebas&!mira_ikut&!rumah_jatuh", [
		"step:s_protokol/serahkan|mira_protokol", "step:s_apt12/serahkan|mira_kaset", "bab2_tamat|mira_tanya",
		"step:bab2/siap|mira_siap", "step:bab2/masker|mira_masker", "step:bab2/rapat|bab2_rapat",
		"bab1_tamat|mira_akhir", "step:s_foto/serahkan|mira_foto_beri", "generator_nyala&!quest:s_foto&!done:s_foto|mira_foto", "generator_nyala|mira_santai", "kenal_raka|mira_tunggu", "|mira_sampai"])
	k.mark("mira", 15.8 * T, 13.4 * T)
	# Papan rencana dan perabot hasil peningkatan rumah aman
	var plan := HomeBoard.new()
	plan.condition = "generator_nyala&!rumah_jatuh"
	k.thing(plan, "surat", 4.4 * T, 12.4 * T, "laundry:rencana")
	k.mark("rencana", 4.4 * T, 12.9 * T)
	var lab := Station.new()
	lab.station = RecipeData.Station.RESEARCH
	lab.prompt = "ui.meja_riset"
	lab.condition = "rumah_riset"
	lab.hide_when_false = true
	k.thing(lab, "meja_riset", 2.4 * T, 11.0 * T, "laundry:riset")
	k.flag_prop("rak_obat", 1.9 * T, 9.5 * T, "rumah_medis", "", true)
	k.flag_prop("papan_misi", 8.6 * T, y1 + 14, "rumah_papan", "", true)
	k.flag_prop("barikade", 13.2 * T, 13.9 * T, "rumah_barikade", "", true)
	k.flag_prop("kursi_raka", 7.6 * T, 7.4 * T, "kursi_dibuat", "", true)
	k.flag_prop("kursi_raka", 7.6 * T, 7.4 * T, "rumah_jatuh&!kursi_dibuat", "", true)
	k.flag_prop("lentera", 6.6 * T, 7.0 * T, "raka_gugur", "", true)
	k.glow("warm", 6.8 * T, 6.6 * T, 0.8, 0.2, false, "raka_gugur", 0.6)
	# Setelah rumah jatuh: lubang di lantai, puing, lampu yang tersisa, dan barang yang tertinggal
	k.flag_prop("lubang", 6.4 * T, 12.7 * T, "rumah_jatuh", "", true)
	for p: Array in [["puing1", 9.4, 10.6], ["puing2", 13.4, 5.9], ["puing1", 17.8, 6.2]]:
		k.flag_prop(p[0], p[1] * T, p[2] * T, "rumah_jatuh", "", true)
	k.glow("red", 6.4 * T, 11.8 * T, 0.7, 0.35, false, "rumah_jatuh", 1.1)
	for row: Array in [["", 7.6, 7.7, "sisa_kursi"], ["panci_sup", 17.4, 11.0, "sisa_sup"], ["", 15.8, 10.7, "sisa_foto"]]:
		var left := k.action(row[0], row[1] * T, row[2] * T, "ui.periksa", "laundry:" + row[3])
		left.condition = "rumah_jatuh"
		left.hide_when_false = true
		left.dialogue = row[3]
		left.sound = "ui_geser"
		left.repeatable = true
	k.zone(11 * T, 12.6 * T, 110, 60, {"condition": "rumah_jatuh", "flag": &"rumah_sunyi", "dialogue": "rumah_sunyi"})
	k.flag_prop("foto17", 15.8 * T, y1 - 8, "foto_diserahkan", "", true)
	k.decal("keset", 11 * T, 13.6 * T)
	k.glow("warm", 11 * T, 14.4 * T, 0.8)
	k.zone(11 * T, 13.2 * T, 90, 40, {"flag": &"di_laundry"})
	k.mark("masuk", 11 * T, 13.4 * T, "n")
	k.door("distrik", "laundry", 11 * T, 15.2 * T)


# ======================================================================= APOTEK
func apotek() -> void:
	k.start("apotek", "tempat.apotek", 20, 15, true, 44)
	k.root.tint = Color(0.70, 0.78, 0.88)
	var f := "####################"
	var a := "#kkkkkkkkkk##kkkkkk#"
	var c := "#kkkkkkkkkkkkkkkkkk#"
	k.interior([f, f, f, a, a, a, c, c, c, c, c, c, "#####kk#############", "#####kk#############", "#####kk#############"], "wb", "ceramic")
	var y0 := 3 * T
	k.loot("rak", 2.4 * T, y0 + 16, "medis", {"perban": 1}, false, "apotek:rak1")
	k.loot("rak", 5.2 * T, y0 + 16, "medis", {}, false, "apotek:rak2")
	k.loot("lemari", 9.0 * T, y0 + 20, "medis", {"obat": 1}, false, "apotek:lemari")
	k.prop("poster2", 7.2 * T, y0 - 12)
	k.prop("kasir", 4.4 * T, 7.6 * T)
	k.note("apoteker", "surat", 7.6 * T, 7.8 * T, "resep_obat", {"daun_obat": 1})
	k.prop("kursi", 8.8 * T, 10.8 * T)
	k.prop("kursi", 9.7 * T, 10.8 * T)
	k.prop("ranjang", 14.2 * T, y0 + 56)
	k.loot("laci", 16.0 * T, y0 + 18, "laci", {"foto": 1}, false, "apotek:laci_foto")
	k.prop("jendela", 17.6 * T, y0 - 6)
	k.glow("cyan", 17.6 * T, 4.6 * T, 0.6)
	k.loot("kardus", 18.0 * T, 10.8 * T, "medis")
	k.decal("genangan3", 12.8 * T, 9.2 * T)
	k.decal("kertas1", 7.0 * T, 9.8 * T)
	k.decal("lumut1", 16.6 * T, 10.6 * T)
	k.prop("rumput2", 16.2 * T, 10.9 * T)
	k.robot("drone", 13.4 * T, 8.6 * T, [[-120, 20], [90, 10]])
	k.robot("crawler", 15.4 * T, 10.0 * T, [[-90, 0]])
	k.decal("keset", 6 * T, 11.6 * T)
	k.glow("warm", 6 * T, 12.4 * T, 0.8)
	k.mark("masuk", 6 * T, 11.2 * T, "n")
	k.door("distrik", "apotek", 6 * T, 13.6 * T)


# ======================================================================= RUMAH KELUARGA
func rumah2() -> void:
	k.start("rumah2", "tempat.rumah2", 22, 16, true, 55)
	k.root.tint = Color(0.80, 0.76, 0.84)
	var f := "######################"
	var a := "#wwwwwww##kkkkkkkkkkk#"
	var g := "###ww####kkkkkkkkkkkk#"
	k.interior([f, f, f, a, a, a, a, "###ww########kk#######", "###ww########kk#######", "###ww########kk#######", "#wwwwwwwwwwwwwwwwwwww#", "#wwwwwwwwwwwwwwwwwwww#", "#wwwwwwwwwwwwwwwwwwww#", "######ww##############", "######ww##############", "######ww##############"], "wa", "wood")
	var y0 := 3 * T
	var y1 := 10 * T
	k.prop("ranjang", 1.9 * T, y0 + 56)
	k.loot("lemari", 4.4 * T, y0 + 20, "lemari", {"kain": 2}, false, "rumah2:lemari")
	k.loot("laci", 6.4 * T, y0 + 18, "laci", {"foto": 1}, false, "rumah2:laci_foto")
	k.prop("foto_dinding", 6.4 * T, y0 - 24)
	k.prop("jendela_siang", 2.9 * T, y0 - 6)
	k.glow("warm", 2.9 * T, 4.6 * T, 0.5)
	k.loot("kulkas", 11.4 * T, y0 + 20, "dapur", {"sarden": 1}, false, "rumah2:kulkas")
	k.prop("dapur", 14.0 * T, y0 + 20)
	k.prop("kompor", 16.2 * T, y0 + 16)
	k.loot("rak", 18.8 * T, y0 + 16, "dapur", {"air_kotor": 2}, false, "rumah2:rak")
	k.prop("meja", 17.0 * T, 6.0 * T)
	k.prop("kursi", 15.7 * T, 6.3 * T)
	k.prop("kursi", 18.4 * T, 6.3 * T)
	k.prop("tv", 9.0 * T, y1 + 16)
	k.prop("sofa", 9.0 * T, 12.6 * T)
	k.decal("karpet", 9.0 * T, 11.6 * T)
	k.note("keluarga", "surat", 11.6 * T, 11.4 * T, "", {"biskuit": 1})
	k.loot("kardus", 19.8 * T, 12.4 * T, "kardus")
	k.prop("akar_dinding", 18.4 * T, y1 - 4)
	k.prop("pot", 2.0 * T, y1 + 14)
	k.robot("crawler", 16.0 * T, 11.6 * T, [[-140, 10], [70, 0]])
	k.decal("keset", 7 * T, 12.7 * T)
	k.glow("warm", 7 * T, 13.4 * T, 0.8)
	k.mark("masuk", 7 * T, 12.2 * T, "n")
	k.door("distrik", "rumah2", 7 * T, 14.6 * T)


# ======================================================================= BENGKEL
func bengkel() -> void:
	k.start("bengkel", "tempat.bengkel", 24, 16, true, 66)
	k.root.tint = Color(0.74, 0.72, 0.82)
	var f := "########################"
	var a := "#cccccccccccccccc#ccccc#"
	var b := "#cccccccccccccccc##cc###"
	var c := "#cccccccccccccccccccccc#"
	k.interior([f, f, f, a, a, a, b, b, b, c, c, c, c, "###########cc###########", "###########cc###########", "###########cc###########"], "wc", "concrete")
	var y0 := 3 * T
	k.prop("workbench", 3.0 * T, y0 + 24)
	k.loot("rak", 6.4 * T, y0 + 16, "bengkel", {"besi": 2, "kabel": 1}, false, "bengkel:rak1")
	k.loot("rak", 9.4 * T, y0 + 16, "bengkel", {"besi": 1, "kabel": 2}, false, "bengkel:rak2")
	k.prop("jendela", 12.6 * T, y0 - 6)
	k.glow("cyan", 12.6 * T, 4.6 * T, 0.55)
	k.prop("poster1", 14.8 * T, y0 - 10)
	k.loot("sedan_wreck", 5.4 * T, 8.4 * T, "mobil", {"besi": 2, "baterai": 1}, false, "bengkel:mobil")
	k.prop("motor", 11.8 * T, 7.4 * T)
	k.prop("motor", 13.6 * T, 7.2 * T, true)
	k.decal("oli", 9.0 * T, 9.0 * T)
	k.decal("gosong", 14.6 * T, 11.0 * T)
	k.decal("oli", 4.0 * T, 10.8 * T, true)
	k.note("pak_dul", "surat", 3.0 * T, 6.2 * T, "resep_grip")
	k.loot("peti", 20.6 * T, y0 + 20, "bengkel", {"sekring": 1, "baterai": 1}, false, "bengkel:peti_sekring")
	k.mark("sekring", 20.6 * T, y0 + 30)
	k.prop("panel", 18.8 * T, y0 - 8)
	k.loot("laci", 22.0 * T, y0 + 18, "bengkel", {}, false, "bengkel:laci")
	k.loot("kardus", 1.9 * T, 12.2 * T, "kardus")
	k.loot("tong_sampah", 22.2 * T, 12.2 * T, "sampah")
	k.prop("barrier", 17.0 * T, 12.2 * T)
	k.robot("crawler", 8.4 * T, 10.8 * T, [[-120, 10], [80, -20]])
	k.robot("sentinel", 17.4 * T, 10.4 * T, [[-150, 0], [90, 0]])
	k.decal("keset", 12 * T, 12.7 * T)
	k.glow("warm", 12 * T, 13.4 * T, 0.8)
	k.mark("masuk", 12 * T, 12.2 * T, "n")
	k.door("distrik", "bengkel", 12 * T, 14.6 * T)


# ======================================================================= DISTRIK
const W := 88
const H := 60
var land := PackedStringArray()


func _fill(ch: String, x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(maxi(y0, 0), mini(y1, H - 1) + 1):
		for x in range(maxi(x0, 0), mini(x1, W - 1) + 1):
			land[y * W + x] = ch


func _at(x: int, y: int) -> String:
	return land[clampi(y, 0, H - 1) * W + clampi(x, 0, W - 1)]


func distrik() -> void:
	k.start("distrik", "tempat.distrik", W, H, false, 7)
	land.resize(W * H)
	land.fill("g")
	# Trotoar dulu, lalu aspal di atasnya.
	for r: Array in [[0, 13, 87, 18], [0, 31, 87, 40], [3, 51, 64, 56], [41, 0, 47, 59], [3, 12, 8, 56], [77, 12, 82, 39]]:
		_fill("s", r[0], r[1], r[2], r[3])
	for r: Array in [[4, 14, 81, 17], [0, 34, 87, 38], [4, 52, 60, 55], [42, 0, 46, 59], [4, 14, 7, 55], [78, 14, 81, 38]]:
		_fill("a", r[0], r[1], r[2], r[3])
	# Halaman dan jalan setapak
	for r: Array in [[15, 30, 25, 31], [52, 30, 62, 32], [64, 30, 78, 32], [12, 49, 30, 51], [33, 40, 37, 52], [61, 39, 65, 43], [35, 41, 41, 44]]:
		_fill("s", r[0], r[1], r[2], r[3])
	for r: Array in [[10, 24, 13, 28], [27, 20, 33, 23], [50, 20, 56, 24], [66, 21, 71, 25], [55, 46, 71, 53], [53, 48, 73, 51], [19, 43, 27, 46], [62, 44, 64, 46], [31, 26, 40, 27], [9, 7, 11, 9], [31, 8, 33, 11]]:
		_fill("d", r[0], r[1], r[2], r[3])
	_ground()
	_buildings()
	_street()
	_park()
	_secret()
	_late()
	_nature()
	_edges()


func _ground() -> void:
	var base := k.layer("Aspal")
	var side := k.layer("Trotoar", true)
	var dirt := k.layer("Tanah", true)
	var grass := k.layer("Rumput", true)
	var paint := k.layer("Marka")
	var detail := k.layer("Rincian")
	var g := k.rng
	for y in H:
		for x in W:
			var ch := _at(x, y)
			k.root.surface[y * W + x] = 1 if ch in ["g", "d"] else 0
			k.root.map_colors[y * W + x] = {"a": 0, "s": 1, "g": 2, "d": 6}[ch]
			var r := g.randf()
			k.tile(base, x, y, "asphalt%d" % (g.randi() % 8) if r < 0.93 or ch != "a" else k.pick(["asphalt_crack0", "asphalt_crack1", "asphalt_crack2", "asphalt_crack3", "asphalt_crack3"]))
			if ch == "a" and g.randf() < 0.10:
				k.tile(detail, x, y, k.pick(["leaves0", "leaves1", "leaves2", "leaves3", "tuft0", "crack1"]))
			elif ch == "s" and g.randf() < 0.13:
				k.tile(detail, x, y, k.pick(["leaves0", "leaves1", "tuft0", "tuft1", "tuft2", "crack0", "crack2"]))
			elif ch == "d" and g.randf() < 0.16:
				k.tile(detail, x, y, k.pick(["tuft0", "tuft1", "leaves3"]))
	k.dual(side, ["side"], func(x: int, y: int) -> bool: return _at(x, y) != "a", ["pave0", "pave1", "pave2", "pave0", "pave1", "pave5", "pave3", "pave6", "pave4", "pave7"])
	k.dual(dirt, ["dirt"], func(x: int, y: int) -> bool: return _at(x, y) in ["d", "g"], ["dirt_full"])
	k.dual(grass, ["grass0", "grass1"], func(x: int, y: int) -> bool: return _at(x, y) == "g", ["grass_f0", "grass_f1", "grass_f2", "grass_f3", "grass_f0", "grass_f1", "grass_f2", "grass_f3", "flower0", "flower1", "flower2", "flower3"])
	# Marka jalan
	for x in range(0, W, 2):
		if x < 40 or x > 48:
			k.tile(paint, x, 36, "dash_h")
	for y in range(18, 52, 2):
		if y < 32 or y > 40:
			k.tile(paint, 44, y, "dash_v")
	for x in range(42, 47):
		k.tile(paint, x, 32, "zebra_v")
		k.tile(paint, x, 40, "zebra_v")
	for y in range(34, 39):
		k.tile(paint, 40, y, "zebra_h")
		k.tile(paint, 48, y, "zebra_h")
	for c: Array in [[12, 35], [30, 37], [55, 35], [70, 37], [44, 24], [20, 15], [60, 16], [24, 54]]:
		k.tile(base, c[0], c[1], "manhole")
	for c: Array in [[9, 34], [27, 34], [52, 34], [66, 38], [35, 38], [16, 14], [55, 14]]:
		k.tile(base, c[0], c[1], "drain")
	k.finish_tiles()


func _way(bid: String, x: float, y: float, dx: float, to: String, mark: String, step := 6.0) -> void:
	k.prop(bid, x, y)
	if to != "":
		var d := k.door(to, "masuk", x + dx, y + step)
		d.prompt = "ui.masuk"
		k.mark(mark, x + dx, y + step + 24.0)
		k.zone(x + dx, y + step + 26.0, 110, 60, {"place": "tempat." + to})


func _buildings() -> void:
	var n := 12.4 * T
	k.prop("rumah1", 12.5 * T, n)
	_way("rumah2", 21.5 * T, n, -30, "rumah2", "rumah2", 30.0)
	k.prop("rumah3", 30.0 * T, n)
	k.prop("reruntuhan", 37.0 * T, n)
	k.prop("rumah4", 52.5 * T, n)
	k.prop("kos", 61.5 * T, n)
	k.prop("rumah3", 70.0 * T, n)
	k.prop("reruntuhan", 77.5 * T, n)
	var m := 31.4 * T
	k.prop("rumah4", 11.0 * T, m)
	_way("rusun", 20.0 * T, m, 0, "rusun", "rusun", 14.0)
	k.zone(20 * T, m + 44, 180, 70, {"flag": &"di_luar", "dialogue": "di_luar"})
	_way("kos", 33.0 * T, m, 0, "apt12", "apt12")
	_way("minimarket", 57.0 * T, m, 0, "minimarket", "minimarket")
	_way("apotek", 67.0 * T, m, -33, "apotek", "apotek")
	k.prop("metro", 74.0 * T, m)
	var sub := k.door("metro", "masuk", 74.0 * T, m + 10)
	sub.prompt = "ui.masuk"
	sub.locked_unless = "punya_masker"
	sub.locked_text = "ui.terkunci_metro"
	k.mark("metro", 74.0 * T, m + 36)
	k.zone(74.0 * T, m + 20, 120, 60, {"place": "tempat.metro", "flag": &"lihat_metro", "dialogue": "metro"})
	k.glow("cyan", 74.0 * T, m - 40, 0.9, 0.3, false, "bab1_tamat", 1.4)
	var s := 50.4 * T
	_way("laundry", 17.0 * T, s, 36, "laundry", "laundry")
	k.glow("warm", 17.0 * T - 38, s - 97, 0.9, 0.08, false, "", 0.8)
	_way("bengkel", 27.0 * T, s, 42, "bengkel", "bengkel")
	k.prop("rumah1", 10.6 * T, s, true)
	k.prop("gapura", 35.5 * T, 41.4 * T)
	k.prop("pos_ronda", 39.6 * T, 43.6 * T)
	k.loot("laci", 39.4 * T, 44.4 * T, "laci", {"kartu_akses": 1}, false, "distrik:pos_ronda")
	k.mark("pos_ronda", 39.4 * T, 45.4 * T)
	k.zone(39.5 * T, 44.6 * T, 130, 70, {"place": "tempat.pos_ronda"})


func _street() -> void:
	# Jalan utama
	k.loot("angkot", 26.6 * T, 35.4 * T, "mobil", {"kabel": 1}, false, "distrik:angkot")
	k.loot("sedan", 14.4 * T, 37.6 * T, "mobil", {}, true)
	k.prop("bus_halte", 30.5 * T, 33.2 * T)
	k.loot("sedan_red", 37.6 * T, 35.0 * T, "mobil", {"besi": 1}, false, "distrik:sedan_merah")
	k.loot("pickup", 50.6 * T, 37.8 * T, "mobil", {"besi": 1, "kabel": 1}, false, "distrik:pickup")
	k.loot("sedan_wreck", 61.4 * T, 35.2 * T, "mobil", {"baterai": 1}, false, "distrik:bangkai")
	k.prop("motor", 53.4 * T, 33.2 * T)
	k.prop("motor", 9.4 * T, 33.0 * T, true)
	k.loot("gerobak", 23.4 * T, 33.6 * T, "toko", {"biskuit": 1}, false, "distrik:gerobak")
	k.mark("bekal", 23.4 * T, 34.2 * T)
	k.loot("gerobak", 63.8 * T, 33.4 * T, "toko", {"air_bersih": 1}, true)
	k.prop("mesin_minuman", 62.2 * T, 31.9 * T)
	k.loot("tong_sampah", 28.4 * T, 33.2 * T, "sampah")
	k.loot("tong_sampah", 51.0 * T, 33.2 * T, "sampah")
	k.loot("kantong", 48.8 * T, 40.2 * T, "sampah")
	k.loot("kantong", 9.8 * T, 40.2 * T, "sampah")
	k.loot("kardus", 70.8 * T, 32.0 * T, "medis")
	k.prop("bangku", 71.6 * T, 33.6 * T)
	k.prop("bangku", 17.0 * T, 40.8 * T)
	k.prop("billboard", 52.6 * T, 41.4 * T)
	for x: float in [10.0, 31.0, 49.4, 65.6, 77.0]:
		k.prop("lampu_jalan", x * T, 33.6 * T)
		k.glow("warm", x * T + 24, 33.6 * T - 84, 1.0, 0.05, true, "", 1.0)
		k.glow("warm", x * T + 24, 33.6 * T + 6, 0.55, 0.05, true, "", 1.7)
	for x: float in [20.0, 58.6, 69.4]:
		k.prop("lampu_mati", x * T, 40.6 * T)
	for p: Array in [[14.2, 33.4], [47.6, 33.3], [60.0, 40.9], [41.2, 33.4]]:
		k.prop("tiang_listrik" if p[0] != 41.2 else "lampu_merah", p[0] * T, p[1] * T)
	k.prop("lampu_merah", 47.8 * T, 40.8 * T, true)
	for p: Array in [[44.2, 33.2], [45.4, 38.4]]:
		k.prop("kerucut", p[0] * T, p[1] * T)
	k.decal("genangan1", 33.6 * T, 36.4 * T)
	k.decal("genangan2", 56.0 * T, 37.2 * T)
	k.decal("gosong", 62.6 * T, 36.2 * T)
	k.decal("oli", 40.0 * T, 35.8 * T)
	k.decal("genangan3", 18.0 * T, 35.4 * T)
	# Jalan utara
	k.loot("sedan", 34.2 * T, 15.6 * T, "mobil")
	k.loot("sedan_red", 57.0 * T, 16.8 * T, "mobil", {"kabel": 1}, true)
	k.prop("gerobak", 25.6 * T, 14.2 * T)
	k.loot("kardus", 27.2 * T, 13.4 * T, "kardus")
	k.loot("tong_sampah", 16.2 * T, 13.4 * T, "sampah")
	k.loot("kantong", 65.0 * T, 13.5 * T, "sampah")
	k.loot("peti", 77.0 * T, 13.2 * T, "bengkel", {"umpan_suara": 1}, false, "distrik:peti_utara")
	for x: float in [10.0, 26.0, 40.4, 57.0, 74.4]:
		k.prop("tiang_listrik", x * T, 18.6 * T)
	k.decal("genangan2", 48.6 * T, 15.6 * T)
	k.decal("gosong", 70.4 * T, 15.8 * T)
	# Persimpangan dan jalan selatan
	k.prop("barrier", 43.4 * T, 27.2 * T)
	k.prop("barrier", 45.6 * T, 26.6 * T)
	k.loot("angkot", 44.4 * T, 45.8 * T, "mobil", {"besi": 1}, true)
	k.loot("sedan_wreck", 36.4 * T, 54.4 * T, "mobil", {"besi": 1, "baterai": 1})
	k.loot("pickup", 10.6 * T, 53.4 * T, "mobil", {}, true)
	k.loot("tong_sampah", 22.2 * T, 51.3 * T, "sampah")
	k.loot("kardus", 31.0 * T, 51.2 * T, "kardus")
	k.loot("kantong", 50.4 * T, 51.6 * T, "sampah")
	k.prop("lampu_jalan", 21.2 * T, 51.4 * T)
	k.glow("warm", 21.2 * T + 24, 51.4 * T - 84, 1.0, 0.05, true)
	k.glow("warm", 21.2 * T + 24, 51.4 * T + 6, 0.55, 0.05, true, "", 1.7)
	k.prop("lampu_mati", 40.4 * T, 51.4 * T)
	k.prop("jemuran", 21.8 * T, 47.6 * T)
	k.prop("tandon", 31.0 * T, 49.0 * T)
	# Gang belakang
	k.prop("jemuran", 30.0 * T, 21.6 * T)
	k.loot("peti", 12.0 * T, 25.6 * T, "bengkel", {"baterai": 2}, false, "distrik:peti_gang")
	k.prop("tandon", 28.0 * T, 26.6 * T)
	k.loot("kardus", 54.4 * T, 21.8 * T, "kardus")
	k.loot("tong_sampah", 51.6 * T, 23.6 * T, "sampah")
	k.loot("peti", 69.0 * T, 22.6 * T, "medis", {"emp": 1}, false, "distrik:peti_timur")
	k.prop("ayunan", 68.4 * T, 25.0 * T)
	k.note("grafiti", "surat", 33.4 * T, 27.0 * T)
	# Robot
	k.robot("crawler", 33.0 * T, 36.8 * T, [[-110, 10], [70, -30]], "di_luar")
	k.robot("crawler", 47.6 * T, 35.0 * T, [[50, 30], [-60, 40]], "di_luar")
	k.robot("drone", 44.0 * T, 30.0 * T, [[0, 150], [40, 300], [-30, 80]], "di_luar")
	k.robot("crawler", 58.0 * T, 38.6 * T, [[120, -20], [-60, -40]], "past:utama/minimarket")
	k.robot("sentinel", 71.0 * T, 36.0 * T, [[130, 10], [-60, 20]], "di_luar")
	k.robot("sentinel", 44.6 * T, 42.0 * T, [[0, 190], [30, 60]], "past:utama/bebaskan_mira")
	k.robot("crawler", 35.4 * T, 47.0 * T, [[0, 120], [10, -40]], "past:utama/bebaskan_mira")
	k.robot("drone", 28.0 * T, 53.4 * T, [[-190, 10], [140, 0]], "past:utama/bicara_raka")
	k.robot("crawler", 40.0 * T, 53.6 * T, [[-90, -30], [70, 20]])
	k.robot("crawler", 6.0 * T, 44.0 * T, [[0, -130], [10, 120]])
	k.robot("crawler", 18.0 * T, 16.0 * T, [[130, 10], [-60, 10]])
	k.robot("drone", 36.0 * T, 16.0 * T, [[-150, 10], [120, 10]])
	k.robot("sentinel", 61.0 * T, 15.6 * T, [[-130, -24], [120, 20]])
	k.robot("crawler", 72.4 * T, 16.4 * T, [[100, 0], [-70, 10]])
	k.robot("crawler", 79.6 * T, 26.0 * T, [[0, 140], [10, -120]])
	k.robot("crawler", 54.0 * T, 22.8 * T, [[70, 10], [-20, 40]])


func _park() -> void:
	# Taman RW 07: arena berpagar 640 x 384, gerbangnya di utara.
	var x0 := 53.0 * T
	var x1 := 73.0 * T
	var y0 := 44.0 * T
	var y1 := 56.0 * T
	var gx := 63.0 * T
	k.flag_prop("gerbang", gx, y0, "gerbang_terbuka", "gerbang_buka")
	var x := gx - 65.0 - 32.0
	while x > x0 - 20:
		k.prop("tembok", x, y0)
		k.prop("tembok", 2.0 * gx - x, y0)
		x -= 64.0
	x = x0 + 12.0
	while x < x1 + 20:
		k.prop("tembok", x, y1 + 8)
		x += 64.0
	var y := y0 + 60.0
	while y < y1 + 10:
		k.prop("tembok_v", x0 - 10, y)
		k.prop("tembok_v", x1 + 10, y)
		y += 62.0
	k.prop("beringin", 55.0 * T, 47.0 * T)
	k.prop("ayunan", 70.6 * T, 46.6 * T)
	k.prop("perosotan", 71.0 * T, 54.6 * T)
	k.prop("bangku", 55.4 * T, 55.0 * T)
	k.prop("tiang_listrik", 72.2 * T, 50.6 * T)
	k.decal("gosong", 63.0 * T, 50.0 * T)
	k.decal("gosong", 59.6 * T, 52.4 * T, true)
	k.decal("oli", 66.4 * T, 48.6 * T)
	var t := k.action("terminal", 58.6 * T, 42.6 * T, "ui.buka_gerbang", "distrik:terminal")
	t.needs = {"kartu_akses": 1}
	t.condition = "past:utama/rakit_senjata"
	t.flag = &"gerbang_terbuka"
	t.prop_done = "terminal_mati"
	t.dialogue = "gerbang_buka"
	t.missing_dialogue = "gerbang_kunci"
	k.glow("red", 58.6 * T, 41.6 * T, 0.7, 0.2, false, "!gerbang_terbuka", 0.6)
	k.zone(63.0 * T, 42.6 * T, 220, 60, {"place": "tempat.taman", "condition": "!gerbang_terbuka", "flag": &"lihat_gerbang", "dialogue": "gerbang_lihat"})
	k.mark("gerbang", 58.6 * T, 43.2 * T, "n")
	k.mark("arena", 63.0 * T, 49.0 * T)
	var a := BossArena.new()
	a.name = "ArenaB07"
	a.size = Vector2(600, 330)
	a.position = Vector2(63.0 * T, 50.6 * T)
	a.boss_at = Vector2(0, -10)
	a.gate_at = Vector2(0, y0 - 50.6 * T)
	k._add(k.root, a)


func _late() -> void:
	# Bab 2 dan seterusnya: mutan mulai mengisi distrik.
	k.root.hunters.assign(["crawler+crawler", "hound+hound", "sporeling+sporeling+sporeling", "drone+crawler", "stalker"])
	k.root.hunter_flag = "bab1_tamat"
	k.robot("stalker", 24.8 * T, 24.2 * T, [], "bab2_mulai")
	k.robot("sporeling", 70.0 * T, 33.6 * T, [[-90, 10], [-40, 0]], "bab2_mulai")
	k.robot("sporeling", 72.4 * T, 34.8 * T, [[-40, 0]], "bab2_mulai")
	k.robot("grazer", 34.0 * T, 24.4 * T, [[-60, 10], [50, 20]], "bab2_mulai")
	k.robot("glassback", 60.0 * T, 36.4 * T, [[-120, 0], [100, 0]], "bab3_tamat")
	k.robot("pulse", 40.0 * T, 37.0 * T, [[-100, 0], [100, 10]], "bab2_tamat&malam")
	k.robot("hound", 54.0 * T, 35.0 * T, [[-120, 10], [100, 0]], "bab2_tamat")
	k.robot("hound", 14.0 * T, 53.6 * T, [[-36, 0], [100, 0]], "bab2_tamat")
	k.robot("weaver", 36.6 * T, 37.6 * T, [[-80, 0], [80, 0]], "bab2_tamat")
	k.robot("bulwark", 44.4 * T, 36.4 * T, [[-140, 0], [140, 0]], "bab3_tamat")
	k.robot("reclaimer", 48.8 * T, 36.0 * T, [[-60, 0], [80, 10]], "bab3_tamat")
	k.spore(70.6 * T, 35.4 * T, 260, 130, 7.0, "spora_kalah")
	k.decal("spora1", 71.0 * T, 35.6 * T)
	k.decal("spora2", 68.4 * T, 36.2 * T)
	# Makam di kebun rahasia, untuk yang tidak sempat pulang
	var grave := k.action("makam", 23.2 * T, 44.2 * T, "ui.berdoa", "distrik:makam")
	grave.condition = "raka_gugur&rumah_jatuh"
	grave.hide_when_false = true
	grave.dialogue = "makam_raka"
	grave.sound = "ambil_penting"
	grave.repeatable = true
	k.mark("makam", 23.2 * T, 45.2 * T, "n")
	# Pertahanan rumah aman
	var fix := k.action("", 17.0 * T + 36, 50.4 * T + 12, "ui.perbaiki_pintu", "distrik:pintu_rusak")
	fix.condition = "pintu_rusak"
	fix.needs = {"kayu": 2, "besi": 2}
	fix.repeatable = true
	fix.clears = &"pintu_rusak"
	fix.sound = "rakit"
	fix.rank = 1.0
	fix.reach = 14.0
	var siege := Siege.new()
	siege.name = "Serangan"
	siege.position = Vector2(17.0 * T + 36, 50.4 * T + 14)
	k._add(k.root, siege)


func _secret() -> void:
	# Petak hijau tersembunyi di belakang laundry.
	k.note("taman_rahasia", "surat", 24.6 * T, 46.0 * T, "tahu_taman")
	var s := k.action("tunas", 22.4 * T, 44.6 * T, "ui.ambil_benih", "distrik:tunas")
	s.flag = &"benih_diambil"
	s.gives = {"benih": 1}
	s.sound = "ambil_penting"
	s.dialogue = "benih"
	s.reach = 16.0
	k.mark("tunas", 22.4 * T, 45.0 * T)
	k.glow("green", 22.4 * T, 44.4 * T, 0.9, 0.15, false, "!benih_diambil", 1.1)
	k.glow("green", 23.4 * T, 45.0 * T, 0.45, 0.1, false, "", 1.8)
	k.zone(22.8 * T, 45.0 * T, 150, 90, {"place": "tempat.taman_rahasia"})
	k.prop("bangku", 25.8 * T, 44.0 * T)
	for p: Array in [["bunga1", 20.4, 44.4], ["bunga2", 21.3, 45.6], ["bunga1", 23.6, 43.8], ["bunga2", 24.0, 45.4], ["bunga1", 20.8, 46.0], ["pohon1", 18.6, 44.6], ["pohon2", 27.6, 45.8]]:
		k.prop(p[0], p[1] * T, p[2] * T)


func _nature() -> void:
	for p: Array in [["beringin", 11.6, 22.6], ["pohon1", 16.4, 21.4], ["pohon3", 22.0, 22.0], ["pohon2", 25.0, 25.4], ["pisang", 36.4, 22.6], ["pohon1", 39.2, 24.6], ["pohon3", 37.6, 27.6], ["pohon2", 49.6, 27.4],
		["pohon1", 59.0, 22.4], ["beringin", 63.2, 24.8], ["pohon3", 74.6, 23.0], ["pisang", 72.8, 26.2], ["pohon2", 10.2, 43.4], ["pohon1", 13.4, 44.8], ["pisang", 15.8, 43.0], ["pohon3", 30.0, 43.2], ["pohon2", 31.2, 45.8],
		["pohon1", 50.0, 44.6], ["pohon3", 50.4, 49.0], ["pohon2", 48.8, 54.2], ["pohon1", 76.6, 44.0], ["pohon3", 78.6, 47.6], ["pohon2", 76.8, 51.8], ["beringin", 81.2, 53.4], ["pohon1", 83.0, 43.0], ["pohon2", 80.6, 42.6],
		["pohon3", 66.0, 7.0], ["pohon2", 24.8, 7.4], ["pohon1", 56.8, 7.6], ["pisang", 34.0, 7.8], ["pohon3", 48.8, 9.2], ["pohon1", 74.0, 7.6], ["pohon2", 16.8, 7.4], ["pohon1", 7.0, 9.6]]:
		k.prop(p[0], p[1] * T, p[2] * T)
	# Tanaman obat yang bisa dipetik.
	for p: Array in [[14.6, 23.4], [23.6, 23.8], [38.8, 21.6], [60.4, 26.4], [70.8, 27.6], [13.0, 46.4], [32.4, 42.4], [51.6, 46.8], [76.0, 47.2], [52.0, 26.2]]:
		var l := k.loot("semak3", p[0] * T, p[1] * T, "alam")
		l.prompt = "ui.petik"
		l.prop_done = "semak2"
	for p: Array in [[29.0, 24.2], [55.8, 26.8], [12.2, 41.8]]:
		var l := k.loot("puing1", p[0] * T, p[1] * T, "kayu")
		l.prompt = "ui.ambil"
	# Semak dan rumput liar: hanya di petak hijau, jauh dari tapak bangunan.
	var g := k.rng
	var made := 0
	for i in 2600:
		if made >= 330:
			break
		var p := Vector2(g.randf_range(2, W - 2), g.randf_range(3, H - 1)) * T
		var ch := _at(int(p.x / T), int(p.y / T))
		var ok := ch == "g" or (ch == "d" and g.randf() < 0.25) or (ch == "s" and g.randf() < 0.045)
		if not ok or not k.free_spot(p, 7.0) or Rect2(54 * T, 45 * T, 18 * T, 10.4 * T).has_point(p):
			continue
		k.prop(k.pick(["semak1", "semak2", "rumput1", "rumput2", "rumput1", "rumput2", "bunga1", "bunga2", "semak3"] if ch == "g" else ["rumput1", "rumput2"]), p.x, p.y, g.randf() < 0.5)
		made += 1
	for i in 40:
		var p := Vector2(g.randf_range(3, W - 3), g.randf_range(12, 57)) * T
		if _at(int(p.x / T), int(p.y / T)) == "s" and k.free_spot(p, 16.0):
			k.decal(k.pick(["lumut1", "lumut2", "kertas1", "kertas2", "genangan3", "lumut2"]), p.x, p.y, g.randf() < 0.5)


func _edges() -> void:
	# Tepi peta: tak bisa dilewati, ditutup pepohonan, puing, dan barikade.
	for x in W:
		for y in [0, 1, 2, 3]:
			k.tile(k.solid, x, y, "solid")
		for y in [H - 2, H - 1]:
			k.tile(k.solid, x, y, "solid")
	for y in H:
		for x in [0, 1, W - 2, W - 1]:
			k.tile(k.solid, x, y, "solid")
	# Barikade ujung jalan
	for p: Array in [["puing2", 2.6, 35.6], ["bus_halte", 0, 0], ["puing2", 3.0, 38.2], ["barrier", 3.4, 34.6], ["puing2", 85.0, 35.4], ["puing2", 84.8, 38.4], ["barrier", 83.6, 36.6], ["kerucut", 82.8, 35.2], ["kerucut", 82.6, 38.0],
		["puing2", 43.2, 9.0], ["puing2", 45.6, 9.4], ["barrier", 43.2, 10.8], ["barrier", 45.6, 11.0], ["puing2", 43.4, 57.8], ["puing2", 45.8, 58.0], ["barrier", 44.4, 57.0]]:
		if p[1] > 0:
			k.prop(p[0], p[1] * T, p[2] * T)
	for y in [34, 35, 36, 37, 38]:
		for x in [2, 85]:
			k.tile(k.solid, x, y, "solid")
	for x in range(42, 47):
		for y in [4, 5, 6, 7]:
			k.tile(k.solid, x, y, "solid")
	var g := k.rng
	var x := 1.0
	while x < W:
		if x < 40.5 or x > 48.0:
			k.prop(k.pick(["pohon1", "pohon2", "pohon3", "pohon1", "pohon2", "pisang"]), x * T, g.randf_range(3.5, 4.2) * T, g.randf() < 0.5, false)
			k.prop(k.pick(["pohon1", "pohon2", "pohon3", "semak1"]), (x + 1.2) * T, g.randf_range(2.2, 2.9) * T, g.randf() < 0.5, false)
		if x < 41.0 or x > 48.0:
			k.prop(k.pick(["semak1", "semak2", "semak3", "pohon1", "pohon3"]), x * T, g.randf_range(58.6, 59.6) * T, g.randf() < 0.5, false)
		x += g.randf_range(1.7, 2.5)
	var y := 5.0
	while y < H:
		if y < 32.5 or y > 40.0:
			k.prop(k.pick(["pohon1", "pohon2", "pohon3", "semak1"]), g.randf_range(0.6, 1.7) * T, y * T, false, false)
			k.prop(k.pick(["pohon1", "pohon2", "pohon3", "semak1"]), g.randf_range(86.2, 87.4) * T, y * T, true, false)
		y += g.randf_range(1.4, 2.2)
	# Pagar yang menutup sudut kosong sisi tenggara dan selatan.
	for q: Array in [[63, 58.0], [65, 58.0], [67, 58.0], [69, 58.0], [71, 58.0]]:
		k.prop("semak1", q[0] * T, q[1] * T, false, false)
