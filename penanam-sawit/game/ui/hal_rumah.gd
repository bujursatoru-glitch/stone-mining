class_name HalRumah
extends Halaman


func _init() -> void:
	super()
	judul = Db.t("Rumah")
	ikon = "rumah"


func isi() -> void:
	add_child(Kit.item(Kit.icon("tidur"), Db.t("Tidur sampai pukul 06.00"), Db.t("Energi pulih penuh, hari berganti, dan permainan tersimpan."), [Kit.button(Db.t("Tidur"), _sleep, "Emas")]))
	var ripe := 0
	var dry := 0
	for p: Palm in s.palms.values():
		ripe += int(p.is_ripe())
		dry += int(p.water < 40.0)
	var note := []
	if ripe > 0: note.append(Db.t("%d pohon matang belum dipanen") % ripe)
	if dry > 0: note.append(Db.t("%d pohon haus") % dry)
	if s.bag.total_kg() > 0.0: note.append(Db.t("%s tandan masih di tas") % Fmt.kg(s.bag.total_kg()))
	if not note.is_empty():
		add_child(Kit.label(Db.t("Sebelum tidur: %s.") % ", ".join(note), 12, Kit.SOFT, true))
	add_child(Kit.label(Db.t("Besok: %s.") % (Db.weather.jenis[s.weather_next].nama as String).to_lower(), 12, Kit.SOFT, true))
	var u := HalUsaha.new()
	u.pasang_diam(ui)
	u.induk = self
	add_child(u.kartu("rumah"))
	add_child(Kit.item(Kit.icon("simpan"), Db.t("Simpan permainan"), Db.t("Slot %d. Permainan juga tersimpan sendiri setiap tidur, setiap 90 detik, dan saat ditutup.") % Game.slot, [Kit.button(Db.t("Simpan"), func(): coba(Game.save_now(), Db.t("Tersimpan di slot %d") % Game.slot, "simpan", "stempel"), "Krem")]))
	tree_exited.connect(func(): if is_instance_valid(u): u.queue_free(), CONNECT_ONE_SHOT)


func _sleep() -> void:
	ui.tidur.emit()
