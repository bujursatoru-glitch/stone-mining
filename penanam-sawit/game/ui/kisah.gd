class_name Kisah
extends RefCounted
## Percakapan cerita bercabang (sim/cerita.gd): tawaran, pilihan, tanggapan, dan sambungannya. Dipakai untuk tokoh maupun warga biasa.


## Pilihan yang muncul saat menyapa orang ini: urusan yang sedang berjalan dulu, lalu yang ditawarkannya.
static func opsi(ui: Antarmuka, orang: String) -> Array:
	var s := Game.sim.s
	var o := []
	for id in Cerita.urusan(s, orang):
		var l := Cerita.langkah(s, id)
		o.append([l.get("tanya", l.teks), buka.bind(ui, id), Cerita.def(id).ikon, "Emas"])
	for id in Cerita.tersedia(s, orang):
		o.append([Cerita.def(id).tawar, tawarkan.bind(ui, id), "seru" if Cerita.def(id).jenis != "harian" else Cerita.def(id).ikon, "Emas"])
	return o


static func tawarkan(ui: Antarmuka, id: String) -> void:
	var s := Game.sim.s
	var d := Cerita.def(id)
	if not Cerita.bisa(s, d):
		return
	var g := _dialog(ui, d.tokoh, Cerita.pembuka(s, id), [[d.get("terima", Db.t("Saya bantu")), _terima.bind(ui, id), "cek", "Emas"]])
	g.raut = d.get("raut", "biasa")
	ui.open(g)


static func _terima(ui: Antarmuka, id: String) -> void:
	Sfx.play("misi", 0.7)
	Cerita.mulai(Game.sim, id)
	Game.sim.after()
	if Cerita.sambung(Game.sim.s, id, {"orang": Cerita.def(id).tokoh}):
		buka(ui, id)


## Langkah bicara yang sekarang. `depan` kalimat tanggapan atas pilihan sebelumnya.
static func buka(ui: Antarmuka, id: String, depan: Array = []) -> void:
	var s := Game.sim.s
	var l := Cerita.langkah(s, id)
	if l.get("k", "") != "bicara":
		return
	var why := Cerita.belum(s, id)
	if why != "":
		ui.open(_dialog(ui, l.orang, [Db.t("Nanti saja kita bicarakan, ya.") + " " + why]))
		return
	var tunggu := _tunggu(ui.world, l)
	if tunggu != "":
		ui.toast(Db.t("Tunggu %s sampai di sini dulu.") % Db.orang(tunggu).nama, "istirahat")
		return
	var o := []
	for i in Cerita.pilihan(s, id):
		var p: Dictionary = l.pilihan[i]
		o.append([p.teks, _pilih.bind(ui, id, i), p.get("ikon", "bicara")])
	if o.is_empty():
		o.append([l.get("lanjut", Db.t("Baik")), _pilih.bind(ui, id, -1), "cek", "Emas"])
	var g := _dialog(ui, l.orang, depan + Cerita.kata(s, id), o)
	g.raut = l.get("raut", "biasa")
	g.boleh_pergi = not l.get("wajib", false) and depan.is_empty()
	ui.open(g)


## Yang ikut dalam pembicaraan dan masih dalam perjalanan. Ditunggu paling lama satu jam sejak waktunya.
static func _tunggu(w: World, l: Dictionary) -> String:
	if not l.has("di") or l.has("jam") and w.sim.s.hour > float(l.jam[0]) + 1.0:
		return ""
	var pusat := Vector2(l.di[0], l.di[1])
	for o in [l.orang] + l.get("hadir", []).map(func(h): return h[0]):
		var n: Warga = w.penduduk.per_id.get(o)
		if n != null and (n.inside or n.naik or n.pos.distance_to(pusat) > 190.0):
			return o
	return ""


static func _pilih(ui: Antarmuka, id: String, i: int) -> void:
	var sim := Game.sim
	var lama := Cerita.langkah(sim.s, id)
	if lama.get("k", "") != "bicara":
		return
	var jawab := []
	if i >= 0:
		var p: Dictionary = lama.pilihan[i]
		var why := Cerita.kurang(sim.s, p)
		if why != "":
			Sfx.play("tolak", 0.6)
			ui.toast(why, "kunci")
			buka(ui, id)
			return
		var j: Variant = p.get("jawab", [])
		jawab = Cerita._ucap(sim.s, id, j if j is Array else [j])
	Cerita.pilih(sim, id, i)
	if Cerita.sambung(sim.s, id, lama):
		buka(ui, id, jawab.map(func(x): return x if x is Array else [lama.orang, x]))
	elif not jawab.is_empty():
		var g := _dialog(ui, lama.orang, jawab)
		g.raut = lama.pilihan[i].get("raut", "biasa")
		ui.open(g)


static func _dialog(ui: Antarmuka, orang: String, kata: Array, o: Array = []) -> Dialog:
	var g := Dialog.new(ui, orang, kata, o)
	g.bond = Hubungan.teman(Game.sim.s, orang)
	if ui.world != null and ui.world.penduduk.per_id.has(orang):
		var n: Warga = ui.world.penduduk.per_id[orang]
		n.talking = maxf(n.talking, 1.0)
		if not n.inside and not n.terpaku():
			n.face(ui.world.player.pos - n.pos)
	return g


## Pasang tanda di atas kepala setiap orang yang punya urusan dengan pemain.
static func tandai(w: World) -> void:
	var t := Cerita.tanda(w.sim.s)
	w.bertanda.clear()
	for n: Warga in w.penduduk.semua:
		var m := Quests.marker(w.sim.s, n.id) if n.tokoh else ""
		n.set_mark(m if m != "" and (m == "seru" or t.get(n.id, "") != "seru") else t.get(n.id, ""))
		if n._mark != "":
			w.bertanda.append(n)
