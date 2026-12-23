class_name HalAtur
extends Halaman
## Pengaturan suara, layar, kontrol, dan simpanan.

var _wait := ""                    ## tindakan yang sedang menunggu tombol baru


func _init() -> void:
	super()
	judul = "Atur"
	ikon = "atur"


func isi() -> void:
	if Game.sim != null:
		var h := Kit.flow(5)
		add_child(h)
		h.add_child(Kit.button("Simpan sekarang", _save, "Hijau", "simpan"))
		h.add_child(Kit.button("Ke layar judul", _title, "Krem", "rumah"))
	add_child(Kit.head("Suara"))
	_slide("Musik", "musik", 0.0, 1.0)
	_slide("Efek", "efek", 0.0, 1.0)
	_slide("Suasana alam", "suasana", 0.0, 1.0)
	add_child(Kit.head("Tampilan"))
	_pick("Ukuran antarmuka", "skala_ui", [[0.85, "Kecil"], [1.0, "Sedang"], [1.15, "Besar"], [1.3, "Sangat besar"]])
	_pick("Batas laju gambar", "fps", [[60, "60 FPS"], [30, "30 FPS, hemat baterai"]])
	_flag("Kilat saat badai", "kilat")
	_flag("Goyangan tanaman dan layar", "goyang")
	if not OS.has_feature("mobile"):
		add_child(Kit.button("Layar penuh", _full, "Krem"))
	add_child(Kit.head("Kontrol sentuh"))
	_pick("Tampilkan", "sentuh", [["otomatis", "Otomatis"], ["selalu", "Selalu"], ["mati", "Tidak"]])
	_pick("Ukuran tombol", "skala_tombol", [[0.85, "Kecil"], [1.0, "Sedang"], [1.2, "Besar"], [1.4, "Sangat besar"]])
	_flag("Getar", "getar")
	add_child(Kit.head("Tombol keyboard"))
	add_child(Kit.label("Tekan satu baris, lalu tekan tombol baru. Angka 1 sampai 8 memilih alat. Klik tanah untuk berjalan ke sana.", 11, Kit.SOFT, true))
	for a in Settings.ACTIONS:
		var h := Kit.row()
		h.add_child(Kit.label(Settings.ACTIONS[a][0], 12, Kit.INK, true))
		h.add_child(Kit.button("Tekan tombol..." if _wait == a else Settings.key_name(a), _rebind.bind(a), "Emas" if _wait == a else "Krem"))
		add_child(h)
	add_child(Kit.button("Kembalikan tombol awal", func(): Settings.reset_keys(); ulang(), "Krem"))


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
	_pick(name_, k, [[true, "Nyala"], [false, "Mati"]])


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
			ui.toast("Tombol itu sudah dipakai untuk %s" % clash.to_lower(), "kunci")
	ulang()


func _save() -> void:
	coba(Game.save_now(), "Tersimpan di slot %d" % Game.slot, "simpan", "stempel")


func _title() -> void:
	ui.confirm("Kembali ke layar judul? Permainan disimpan dulu.", "Simpan dan keluar", func():
		var err := Game.save_now()
		if err == "":
			ui.keluar.emit()
		else:
			ui.toast(err, "kunci"))


func _full() -> void:
	var w := get_window()
	w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
