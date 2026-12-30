class_name HalAtur
extends Halaman
## Pengaturan suara, layar, kontrol, dan simpanan.

var _wait := ""                    ## tindakan yang sedang menunggu tombol baru


func _init() -> void:
	super()
	judul = Db.t("Pengaturan")
	tab = Db.t("Atur")
	ikon = "atur"


func isi() -> void:
	if Game.sim != null:
		var h := Kit.flow(5)
		add_child(h)
		h.add_child(Kit.button(Db.t("Simpan sekarang"), _save, "Hijau", "simpan"))
		h.add_child(Kit.button(Db.t("Ke layar judul"), ke_judul.bind(ui), "Krem", "rumah"))
	add_child(Kit.head(Db.t("Suara")))
	_slide(Db.t("Musik"), "musik", 0.0, 1.0)
	_slide(Db.t("Efek"), "efek", 0.0, 1.0)
	_slide(Db.t("Suasana alam"), "suasana", 0.0, 1.0)
	add_child(Kit.head(Db.t("Tampilan")))
	_pick("Bahasa / Language", "bahasa", [["id", "Indonesia"], ["en", "English"]])
	_pick(Db.t("Ukuran antarmuka"), "skala_ui", [[0.85, Db.t("Kecil")], [1.0, Db.t("Sedang")], [1.15, Db.t("Besar")], [1.3, Db.t("Sangat besar")]])
	_pick(Db.t("Mutu gambar"), "mutu", [["otomatis", Db.t("Otomatis")], ["tinggi", Db.t("Tinggi")], ["sedang", Db.t("Sedang")], ["hemat", Db.t("Hemat")]])
	add_child(Kit.label(Db.t("Otomatis memilih menurut memori perangkat, menurunkan mutu kalau berat, lalu mengunci 30 FPS kalau masih berat.") + (" " + Db.t("Sekarang: %s.") % [Db.t("Hemat"), Db.t("Sedang"), Db.t("Tinggi")][Settings.tier()] if Settings.values.mutu == "otomatis" else ""), 11, Kit.SOFT, true))
	_pick(Db.t("Bayangan"), "bayangan", [["otomatis", Db.t("Otomatis")], ["halus", Db.t("Lembut")], ["ringan", Db.t("Ringan")], ["mati", Db.t("Tidak")]])
	_pick(Db.t("Batas laju gambar"), "fps", [[60, Db.t("%d FPS, mengikuti layar") % Settings.layar_hz], [30, Db.t("30 FPS, hemat baterai")]])
	_flag(Db.t("Kilat saat badai"), "kilat")
	_flag(Db.t("Goyangan tanaman dan layar"), "goyang")
	if not OS.has_feature("mobile"):
		add_child(Kit.button(Db.t("Layar penuh"), _full, "Krem"))
	add_child(Kit.head(Db.t("Kontrol")))
	add_child(Kit.button(Db.t("Lihat tutorial kontrol"), ui.panduan, "Hijau", "tanya"))
	_pick(Db.t("Tombol layar sentuh"), "sentuh", [["otomatis", Db.t("Otomatis")], ["selalu", Db.t("Selalu")], ["mati", Db.t("Tidak")]])
	if Settings.use_touch():
		_pick(Db.t("Letak analog"), "analog", [["tetap", Db.t("Tetap")], ["ikut", Db.t("Mengikuti jari")]])
		_pick(Db.t("Ukuran tombol"), "skala_tombol", [[0.85, Db.t("Kecil")], [1.0, Db.t("Sedang")], [1.2, Db.t("Besar")], [1.4, Db.t("Sangat besar")]])
		_flag(Db.t("Getar"), "getar")
		return
	add_child(Kit.label(Db.t("Tekan satu baris, lalu tekan tombol baru. Angka 1 sampai 8 memilih alat."), 11, Kit.SOFT, true))
	for a in Settings.ACTIONS:
		var h := Kit.row()
		h.add_child(Kit.label(Db.t(Settings.ACTIONS[a][0]), 12, Kit.INK, true))
		h.add_child(Kit.button(Db.t("Tekan tombol...") if _wait == a else Settings.key_name(a), _rebind.bind(a), "Emas" if _wait == a else "Krem"))
		add_child(h)
	add_child(Kit.button(Db.t("Kembalikan tombol awal"), func(): Settings.reset_keys(); ulang(), "Krem"))


func _slide(name_: String, k: String, a: float, b: float) -> void:
	var h := Kit.row(8)
	var l := Kit.label(name_, 12)
	l.custom_minimum_size.x = 96
	h.add_child(l)
	var sl := HSlider.new()
	sl.min_value = a
	sl.max_value = b
	sl.step = 0.05
	sl.value = Settings.values[k]
	sl.size_flags_horizontal = SIZE_EXPAND_FILL
	sl.custom_minimum_size.y = 26
	var t := Kit.label("%d%%" % int(round(sl.value * 100)), 12, Kit.SOFT)
	t.custom_minimum_size.x = 34
	sl.value_changed.connect(func(v):
		Settings.put(k, v)
		t.text = "%d%%" % int(round(v * 100))
		if k == "efek": Sfx.play("klik"))
	h.add_child(sl)
	h.add_child(t)
	add_child(h)


func _pick(name_: String, k: String, opts: Array) -> void:
	var h := Kit.flow(4)
	var l := Kit.label(name_, 12)
	l.custom_minimum_size = Vector2(118, 30)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	for o in opts:
		var on: bool = Settings.values[k] == o[0] or (o[0] is float and is_equal_approx(float(Settings.values[k]), o[0]))
		h.add_child(Kit.button(o[1], func(): Settings.put(k, o[0]); ulang(), "Emas" if on else "Krem"))
	add_child(h)


func _flag(name_: String, k: String) -> void:
	_pick(name_, k, [[true, Db.t("Nyala")], [false, Db.t("Mati")]])


func _rebind(a: String) -> void:
	_wait = a
	ulang()


func _input(e: InputEvent) -> void:
	if _wait == "" or not (e is InputEventKey) or not e.pressed or e.echo:
		return
	get_viewport().set_input_as_handled()
	var a := _wait
	_wait = ""
	if e.physical_keycode != KEY_ESCAPE or a == "menu":
		var clash := Settings.rebind(a, e.physical_keycode)
		if clash != "":
			ui.toast(Db.t("Tombol itu sudah dipakai untuk %s") % clash.to_lower(), "kunci")
	ulang()


func _save() -> void:
	coba(Game.save_now(), Db.t("Tersimpan di slot %d") % Game.slot, "simpan", "stempel")


static func ke_judul(ui_: Antarmuka) -> void:
	ui_.confirm(Db.t("Kembali ke layar judul? Permainan disimpan dulu."), Db.t("Simpan dan keluar"), func():
		var err := Game.save_now()
		if err == "":
			ui_.keluar.emit()
		else:
			ui_.toast(err, "kunci"))


func _full() -> void:
	var w := get_window()
	w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
