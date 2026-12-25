extends Node
## Buka setiap jendela pada beberapa ukuran layar dan pastikan semuanya muat dan tidak ada galat.
## godot --headless --path . res://tests/muat.tscn -- [tempat | inggris][1 | 2]    Angka 1 dan 2: separuh ukuran layar, supaya bisa berjalan bersamaan.

const SIZES := [Vector2i(640, 360), Vector2i(360, 733), Vector2i(780, 351), Vector2i(960, 540)]
var ukuran := SIZES
var fails := 0
var checks := 0


func _ready() -> void:
	SaveStore.dir = "user://muat_simpanan"
	var pilih: String = (OS.get_cmdline_user_args() + PackedStringArray([""]))[0]
	if pilih.right(1) in ["1", "2"]:
		ukuran = SIZES.slice(0, 2) if pilih.ends_with("1") else SIZES.slice(2)
	if pilih.begins_with("inggris"):
		Settings.values.bahasa = "en"
		Db.set_language("en")
	Settings.values.goyang = false          # ukur letak akhir, bukan di tengah gerak membuka
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(3)
	SaveStore.write(1, Sim.new_game("Rani", "Kebun Rani", 4).s)
	for scale_ in [1.0, 1.3]:
		Settings.values.skala_ui = scale_
		for sz: Vector2i in ukuran:
			get_window().size = sz
			get_window().content_scale_size = sz
			Settings.berubah.emit()
			main.title.queue_free()
			main.show_title()
			await _wait(3)
			for c in main.title.get_children():
				_fits(c, main.ui, "judul %s ×%s" % [sz, scale_])
	main.title.queue_free()
	main.title = null
	var sim := Sim.new_game("Rani", "Kebun Rani", 4)
	Bot.new(sim).play(34)
	sim.s.hour = 9.2
	sim.s.bag.add_lot({"m": ["golden", "fresh", "giant"], "q": "A", "kg": 28.4, "n": 2})
	sim.s.bag.add("rotan", 2)
	Game.sim = sim
	main._enter()
	await _wait(2)
	var ui: Antarmuka = main.ui
	if pilih == "tempat":
		await _tempat(main, ui)
		print("%d pemeriksaan, %d gagal" % [checks, fails])
		get_tree().quit(1 if fails > 0 else 0)
		return
	for scale_ in [1.0, 1.3]:
		Settings.values.skala_ui = scale_
		for touch in ["mati", "selalu"]:
			Settings.values.sentuh = touch
			for sz: Vector2i in ukuran:
				get_window().size = sz
				get_window().content_scale_size = sz
				Settings.berubah.emit()
				await _wait(2)
				_hud(ui, "%s ×%s %s" % [sz, scale_, touch])
				if touch == "selalu":
					continue
				for open: Array in _screens(main, ui):
					open[1].call()
					await _wait(2)
					var top: Control = ui.stack[-1]
					var p: Control = top.get("_panel") if top.get("_panel") != null else top.get("_box")
					if p != null:
						if top is Layar:
							for i in top.pages.size():
								top.show_page(i)
								await _wait(2)
								_fits(p, ui, "%s/%s %s ×%s" % [open[0], top.pages[i].judul, sz, scale_])
						else:
							_fits(p, ui, "%s %s ×%s" % [open[0], sz, scale_])
					while ui.busy(): ui.closed(ui.stack[-1])
	print("%d pemeriksaan, %d gagal" % [checks, fails])
	get_tree().quit(1 if fails > 0 else 0)


## Buka setiap pintu di peta, di layar mendatar paling sempit dan di layar tegak, siang dan malam.
func _tempat(main: Node, ui: Antarmuka) -> void:
	var s := Game.sim.s
	s.flags["jembatan"] = true
	s.sakit = {"jenis": "demam", "sisa": 2, "ringan": false}
	s.bag.add("ikan", 2)
	s.bag.add("madu", 1)
	s.sewa = s.day + 5
	for sz: Vector2i in [SIZES[0], SIZES[1]]:
		Settings.values.skala_ui = 1.3 if sz.x > sz.y else 1.0
		get_window().size = sz
		get_window().content_scale_size = sz
		Settings.berubah.emit()
		await _wait(2)
		for jam in [10.5, 23.0]:
			s.hour = jam
			for id in Db.places.keys() + ["rumah_a", "rumah_vina"]:
				s.player_pos = Tempat.titik(id)
				main._door(id)
				await _wait(1)
				if not ui.busy():
					continue                                  # tutup: hanya pesan singkat
				var top: Control = ui.stack[-1]
				var p: Control = top.get("_panel") if top.get("_panel") != null else top.get("_box")
				if p != null: _fits(p, ui, "%s pukul %s %s" % [id, jam, sz])
				if top is Layar and top.pages[0] is HalTempat and Tempat.buka(s, id) and not Tempat.def(id).get("layanan", []).is_empty() and top.pages[0]._isi == 0:
					fails += 1
					print("GAGAL %s: tidak ada layanan yang tampil" % id)
				while ui.busy(): ui.closed(ui.stack[-1])


func _screens(main: Node, ui: Antarmuka) -> Array:
	var out := [["menu", ui.menu.bind("tas")], ["rumah", main._door.bind("rumah")], ["pelabuhan", main._door.bind("gudang_pelabuhan")], ["gudang", main._ask.bind("lot", "gudang")], ["pohon", main._ask.bind("titik", "pemula:7")], ["papan", main._ask.bind("papan", "timur")],
		["slot", func(): ui.window([HalSlot.new("muat")], 0, Vector2(500, 230))], ["baru", func(): ui.window([HalBaru.new()], 0, Vector2(400, 250))], ["kredit", func(): ui.window([HalKredit.new()], 0, Vector2(480, 310))], ["tanya", ui.confirm.bind("Hapus slot 1 beserta cadangannya? Ini tidak bisa dibatalkan.", "Hapus dan mulai baru", func(): pass)]]
	for j in Db.gims:
		for id in Db.gims[j]:
			out.append(["permainan " + id, func(): Gim.buka(ui, j, id, func(_n): pass)])
			out.append(["permainan %s dimainkan" % id, func(): Gim.buka(ui, j, id, func(_n): pass).mulai()])
	for id in ["sopir", "kebersihan", "polisi"]:
		out.append(["hasil " + id, func(): ui.open(Layar.new(ui, [HalHasil.new({"kerja": id, "bintang": 3, "upah": 184000, "naik": 3, "bonus": Kerja.def(id).get("bonus", {}), "pesan": Kerja.def(id).kesan[2], "tahu": Kerja.def(id).tahu[0]})], 0, Vector2(470, 240)))])
	for id in ["angkot_desa", "bus", "ojek"]:
		out.append(["naik " + id, func(): ui.window([HalAngkut.new(id)], 0, Vector2(480, 230))])
	for id in ["warung", "sawah_barat"]:
		out.append(["kerja di " + id, func(): ui.window([HalKerja.new(id)], 0, Vector2(480, 220))])
	out.append(["kopdes", main._door.bind("kopdes")])
	out.append(["kopdes anggota", func():
		var s := Game.sim.s
		if not Kopdes.anggota(s):
			s.money += 3000000
			Kopdes.gabung(Game.sim)
			Kopdes.setor(Game.sim, 1000000)
			s.kopdes.gabung = s.day - 12
			s.bag.add("sayur", 4)
			Kopdes.pesan_pupuk(Game.sim, 10)
		main._door("kopdes")])
	out.append(["kopdes meminjam", func(): Kopdes.pinjam(Game.sim, 1000000, 4); main._door("kopdes")])
	for a in Db.acara:                                     # di tengah acaranya, dan sebelum mulai
		out.append(["acara " + a.id, func(): _hari_acara(a.id); main._ask("acara", a.id)])
		if a.has("ikut"):
			out.append(["hasil acara " + a.id, func():
				var s := Game.sim.s
				_hari_acara(a.id)
				s.acara["ikut"] = {}
				var h := Acara.selesai(Game.sim, a.id, 92.0)
				ui.open(Layar.new(ui, [HalHasil.new(h)], 0, Vector2(470, 240)))])
	for a in Db.acara:                                     # acara bertopik di setiap topiknya: aksi damai, titipan warga, musyawarah
		for t in a.get("topik", []):
			out.append(["acara %s membahas %s" % [a.id, t.id], func():
				_hari_acara(a.id)
				Game.sim.s.acara["bahas"] = {a.id: t.id}
				main._ask("acara", a.id)])
	for ikut in [false, true]:
		out.append(["lomba tandan " + ("sesudah ikut" if ikut else "sebelum ikut"), func():
			var s := Game.sim.s
			_hari_acara("festival_panen")
			s.sekali.erase("lomba_festival_panen")
			s.bag.add_lot({"m": ["golden"], "q": "A", "kg": 30.0, "n": 1})
			if ikut:
				Acara.ikut_lomba(Game.sim, "festival_panen")
			main._ask("acara", "festival_panen")])
	out.append(["papan kegiatan penuh", func():
		var s := Game.sim.s
		for t in ["jalan", "klinik", "titip"]:
			s.acara.get_or_add("putus", {})[t] = {"pilih": Suara.topik(t).putus.keys()[0], "hari": s.day - 1}
		s.flags.erase("kunjungan")
		Kunjungan.jadwalkan(s)
		main._door("panggung")
		ui.stack[-1].show_page(0)])
	out.append(["acara belum mulai", func(): Game.sim.s.hour = 5.0; main._ask("acara", "bazar")])
	out.append(["papan kegiatan", func(): Game.sim.s.hour = 9.0; main._door("panggung")])
	for d in Db.sekolah.sekolah:
		for hari in [1, 5]:
			out.append(["sekolah %s hari %d" % [d.id, hari], func(): _hari_ke(hari); main._door(d.id + "_kelas")])
	for hari in [1, 5]:
		out.append(["dapur hari %d" % hari, func(): _hari_ke(hari); main._door("dapur_mbg")])
	out.append(["kotak saran", func(): _hari_ke(2); Game.sim.s.mbg["saran"] = {"id": Db.mbg.saran[0].id, "hari": Game.sim.s.day}; main._door("dapur_mbg")])
	for j in Db.kejadian.jenis:                            # setiap jenis kejadian di setiap tahapnya
		var di: String = Db.kejadian.lokasi.filter(func(l): return l.jenis == j)[-1].id
		for t in Db.kejadian.jenis[j].tahap:
			out.append(["kejadian %s %s" % [j, t], func(): main._ask("kejadian", _kejadian(di, t))])
	for d in Db.dunia.peristiwa:
		out.append(["peristiwa " + d.id, func():
			Dunia.siap(Game.sim.s).kini.clear()
			Dunia.mulai(Game.sim, d.id, {"orang": ["bu_ningsih", "bu_romlah"], "arg": ["@bu_ningsih", "@bu_romlah"], "at": [-493, 1840]} if d.id == "cekcok" else {})
			main._ask("peristiwa", d.id)])
	for a in Db.acara.filter(func(x): return x.get("digagas", false)):
		out.append(["gagasan " + a.id, func():
			if a.get("rancang", "") == "pasangan": (Game.sim.s.acara.get_or_add("bahas", {}) as Dictionary)[a.id] = Db.dunia.pasangan.filter(func(p): return p.acara == a.id)[-1].id
			if a.get("rancang", "") == "ultah": (Game.sim.s.acara.get_or_add("bahas", {}) as Dictionary)[a.id] = "mbak_rani"
			main._ask("acara", a.id)])
	for t in ["hilang", "selidik", "lengkap", "salah", "periksa", "polisi", "putusan"]:
		for di in ["polisi", "pos_ronda"]:
			out.append(["%s kasus %s" % [di, t], func(): Bantu.kasus(Game.sim, t); main._door(di)])
		out.append(["berkas kasus " + t, func(): Bantu.kasus(Game.sim, t); main.ui.window([HalKasus.new()], 0, Vector2(540, 320))])
	out.append(["tanpa berkas", func(): Game.sim.s.kasus = {}; main.ui.window([HalKasus.new()], 0, Vector2(540, 320))])
	out.append(["pemadam", func(): Game.sim.s.lapor["riwayat"] = [{"jenis": "api", "di": "api_pasar", "hari": 4, "akhir": "buka", "orang": "", "jasa": true}]; main._door("damkar")])
	out.append(["titip barang", func(): Bantu.temuan(Game.sim, "dompet", "masjid", "bu_lilis", true); main._door("pos_ronda")])
	for m in Db.kasus.rujuk:
		out.append(["rujuk " + m.id, func(): main.ui.open(Dialog.new(main.ui, "bu_lilis", [m.temu[0], ["bu_ningsih", m.temu[1]]], m.pilihan.map(func(p): return [p.teks, Callable(), "jabat"])))])
	for i in Db.kasus.ronda.kejadian.size():
		out.append(["ronda %d" % i, func(): main.ui.open(Dialog.new(main.ui, "bang_somad", Db.kasus.ronda.kejadian[i].kata, Db.kasus.ronda.kejadian[i].pilihan.map(func(p): return [p.teks, Callable(), "senter"])))])
	out.append(["menjenguk", func():
		_kejadian("laka_rs", "rawat")
		Game.sim.s.bag.add("buah", 1)
		main._door("rumah_sakit")])
	for id in ["rumah0", "sd0"]:
		out.append(["bedengan " + id, func(): Game.sim.s.bedeng.erase(id); Game.sim.s.bag.add("benih_cabai", 2); main._ask("bedeng", id)])
	for n in ["bu_sari", "rina", "andi", "pak_joko", "pak_budi", "pak_rahmat"]:
		out.append([n, main._service.bind(n)])
	for n in Db.npcs:
		out.append(["bicara " + n.id, main._talk.bind(n.id)])
	return out


## Mulai kejadian di `di` lalu tunggu sampai tahap `t`.
func _kejadian(di: String, t: String) -> String:
	var sim: Sim = Game.sim
	sim.s.kejadian.clear()
	sim.s.tugas = {}
	sim.s.flags["jembatan"] = true
	sim.s.weather = "cerah"
	sim.s.hour = 9.0
	var k := Kejadian.mulai(sim, Db.get_def("lokasi", di).jenis, di)
	sim._tidur = true
	for i in 3000:
		if k.tahap == t:
			break
		sim.s.hour += 0.05
		if sim.s.hour >= 24.0:
			sim.s.hour -= 24.0
			sim.s.day += 1
		Kejadian.maju(sim)
	sim._tidur = false
	if k.tahap != t:
		fails += 1
		print("GAGAL kejadian %s tidak sampai tahap %s" % [di, t])
	return k.id


## Pindah ke hari kerja ke-`h` dalam pekan ini, pukul sembilan.
func _hari_ke(h: int) -> void:
	var s := Game.sim.s
	s.tugas = {}
	while s.weekday() != h:
		s.day += 1
	s.hour = 9.0


func _hari_acara(id: String) -> void:
	var s := Game.sim.s
	s.tugas = {}
	s.flags["jembatan"] = true
	var a := Acara.def(id)
	while not Acara.pada(s, s.day).any(func(b): return b.id == id):
		s.day += 1
		if not a.has("pekan") and not a.has("tanggal") and not a.has("jadwal"):      # hanya lewat agenda: karyawisata, aksi damai, kunjungan
			Acara.jadwalkan(s, id, s.day)
	s.hour = (float(a.jam[0]) + float(a.jam[1])) * 0.5


func _fits(p: Control, ui: Antarmuka, what: String) -> void:
	checks += 1
	var r := Rect2(p.position, p.size * p.scale)
	if r.position.x < -0.5 or r.position.y < -0.5 or r.end.x > ui.root.size.x + 0.5 or r.end.y > ui.root.size.y + 0.5:
		fails += 1
		print("TIDAK MUAT ", what, " ", r, " layar ", ui.root.size)


	for l: Label in p.find_children("*", "Label", true, false):      # tulisan yang terpotong tanpa bisa dibaca seluruhnya
		if l.clip_text and l.is_visible_in_tree() and l.autowrap_mode == TextServer.AUTOWRAP_OFF and not l.has_meta("ringkas"):
			checks += 1
			var perlu := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
			if perlu > l.size.x + 1.0:
				fails += 1
				print("TERPOTONG ", what, " '", l.text, "' perlu ", roundi(perlu), " ada ", roundi(l.size.x))


func _hud(ui: Antarmuka, what: String) -> void:
	var h := ui.hud
	h.refresh()
	h._layout()
	var list := {"kotak": h._box, "menu": h._menu, "peta": h._mini, "misi": h._quest, "alat": h._tools}
	for k in list:
		if not list[k].visible: continue
		_fits(list[k], ui, "hud %s %s" % [k, what])
		for j in list:
			if j > k and list[j].visible:
				checks += 1
				if Rect2(list[k].position, list[k].size).grow(-1).intersects(Rect2(list[j].position, list[j].size)):
					fails += 1
					print("BERTUMPUK ", k, " dan ", j, " ", what)


func _wait(n: int) -> void:
	Engine.max_fps = 0                       # pengaturan mengembalikannya ke 60; uji tidak perlu menunggu layar
	for i in n:
		await get_tree().process_frame
