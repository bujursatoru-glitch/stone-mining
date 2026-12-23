class_name HalPekerja
extends Halaman


func _init() -> void:
	super()
	judul = "Pekerja"
	ikon = "pekerja"


func isi() -> void:
	var cost := 0
	for w in s.workers: cost += int(w.gaji)
	add_child(Kit.label("%d dari %d tempat terisi. Gaji %s per hari, dibayar tiap malam." % [s.workers.size(), Business.worker_limit(s), Fmt.rp(cost)], 12, Kit.INK, true))
	for i in s.workers.size():
		var w: Dictionary = s.workers[i]
		var r: Dictionary = Db.workers.peran[w.peran]
		var st := "sedang libur memulihkan tenaga" if w.libur else "tenaga %d%%" % int(w.tenaga)
		add_child(Kit.item(Kit.picture("%s/idle/d/0" % r.sprite, 0.9), "%s, %s" % [w.nama, r.nama], "Keahlian %d, %s, %s per hari" % [int(w.skill), st, Fmt.rp(w.gaji)],
			[Kit.bar(w.tenaga, 100, Kit.bar_color(w.tenaga), 46), Kit.button("Berhentikan", _fire.bind(i), "Krem")]))
	if not s.workers.is_empty():
		_rules()
	add_child(Kit.head("Pelamar"))
	if s.level < 4:
		add_child(Kit.label("Warga mulai melamar saat kamu level 4.", 12, Kit.SOFT, true))
	elif s.candidates.is_empty():
		add_child(Kit.label("Belum ada pelamar hari ini. Daftarnya berganti setiap tiga hari.", 12, Kit.SOFT, true))
	for i in s.candidates.size():
		var c: Dictionary = s.candidates[i]
		var r: Dictionary = Db.workers.peran[c.peran]
		add_child(Kit.item(Kit.picture("%s/idle/d/0" % r.sprite, 0.9), "%s, %s" % [c.nama, r.nama], "%s Keahlian %d, %s per hari." % [r.teks, int(c.skill), Fmt.rp(c.gaji)], [Kit.button("Rekrut", _hire.bind(i), "Emas")]))
	add_child(Kit.label("Pekerja yang lelah bekerja lebih lambat, lalu libur sampai pulih. Tiga hari tanpa gaji, mereka pergi.", 11, Kit.SOFT, true))


func _rules() -> void:
	add_child(Kit.head("Aturan kerja"))
	var h := Kit.flow(5)
	add_child(h)
	h.add_child(Kit.label("Pengangkut menjual ke:", 12))
	for b in ["", "joko", "pabrik", "pasar"]:
		var far: bool = b != "" and Db.bal.pembeli[b].jauh and not s.flags.get("jembatan", false)
		if far:
			continue
		var on: bool = s.settings_work.get("jual_ke", "") == b
		h.add_child(Kit.button("Simpan saja" if b == "" else Db.bal.pembeli[b].nama, _rule.bind("jual_ke", b), "Emas" if on else "Krem"))
	var f: bool = s.settings_work.get("pupuk", true)
	h.add_child(Kit.button("Pakai pupuk gudang: %s" % ("ya" if f else "tidak"), _rule.bind("pupuk", not f), "Emas" if f else "Krem"))


func _rule(k: String, v: Variant) -> void:
	s.settings_work[k] = v
	ulang()


func _hire(i: int) -> void:
	var nm: String = s.candidates[i].nama
	coba(Business.hire(s, i), "%s mulai bekerja besok" % nm, "pekerja", "naik")
	sim.after()
	ui.world.refresh_crew()


func _fire(i: int) -> void:
	var w: Dictionary = s.workers[i]
	ui.confirm("Berhentikan %s? Pesangonnya %s." % [w.nama, Fmt.rp(int(w.gaji) * int(Db.workers.pesangon_hari))], "Berhentikan", func():
		coba("" if Business.fire(s, i) else "Uang belum cukup untuk pesangon", "%s pamit baik-baik" % w.nama, "pekerja")
		ui.world.refresh_crew())
