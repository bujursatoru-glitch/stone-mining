class_name HalRumah
extends Halaman


func _init() -> void:
	super()
	judul = "Rumah"
	ikon = "rumah"


func isi() -> void:
	add_child(Kit.item(Kit.icon("tidur"), "Tidur sampai pukul 06.00", "Energi pulih penuh, hari berganti, dan permainan tersimpan.", [Kit.button("Tidur", _sleep, "Emas")]))
	var ripe := 0
	var dry := 0
	for p: Palm in s.palms.values():
		ripe += int(p.is_ripe())
		dry += int(p.water < 40.0)
	var note := []
	if ripe > 0: note.append("%d pohon matang belum dipanen" % ripe)
	if dry > 0: note.append("%d pohon haus" % dry)
	if s.bag.total_kg() > 0.0: note.append("%s tandan masih di tas" % Fmt.kg(s.bag.total_kg()))
	if not note.is_empty():
		add_child(Kit.label("Sebelum tidur: %s." % ", ".join(note), 12, Kit.SOFT, true))
	add_child(Kit.label("Besok: %s." % (Db.weather.jenis[s.weather_next].nama as String).to_lower(), 12, Kit.SOFT, true))
	var u := HalUsaha.new()
	u.pasang_diam(ui)
	u.induk = self
	add_child(u.kartu("rumah"))
	add_child(Kit.item(Kit.icon("simpan"), "Simpan permainan", "Slot %d. Permainan juga tersimpan sendiri setiap tidur, setiap 90 detik, dan saat ditutup." % Game.slot, [Kit.button("Simpan", func(): coba(Game.save_now(), "Tersimpan di slot %d" % Game.slot, "simpan", "stempel"), "Krem")]))
	tree_exited.connect(func(): if is_instance_valid(u): u.queue_free(), CONNECT_ONE_SHOT)


func _sleep() -> void:
	ui.tidur.emit()
