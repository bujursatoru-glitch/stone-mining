class_name HpKamera
extends Halaman
## Kamera dan album. Fotonya disimpan di perangkat bersama catatan tempat, hari, dan orang di dalamnya.

var hp: Ponsel
var foto := {}                     ## yang sedang dilihat


func _init() -> void:
	super()
	judul = Db.t("Kamera")
	ikon = "kamera"


func mundur() -> bool:
	if foto.is_empty():
		return false
	foto = {}
	ulang()
	return true


static func gambar(g: Dictionary) -> Texture2D:
	var p := Hp.folder().path_join(g.f)
	if not FileAccess.file_exists(p):
		return null
	var i := Image.load_from_file(p)
	return null if i == null or i.is_empty() else ImageTexture.create_from_image(i)


func isi() -> void:
	if not foto.is_empty():
		_lihat()
		return
	add_child(Kit.button(Db.t("Ambil foto"), _buka, "Emas", "kamera"))
	var l: Array = Hp.siap(s).g
	add_child(Kit.head(Db.t("Album %d/%d") % [l.size(), Hp.MAKS_FOTO]))
	if l.is_empty():
		add_child(Kit.label(Db.t("Album masih kosong. Kebun, sahabat, dan matahari terbenam menunggu difoto."), 12, Kit.SOFT, true))
		return
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 5)
	add_child(g)
	for i in range(l.size() - 1, -1, -1):
		var b := Button.new()
		b.theme_type_variation = "Krem"
		b.custom_minimum_size = Vector2(134, 82)
		b.icon = gambar(l[i])
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if b.icon == null: b.text = Db.t("Berkas hilang")
		b.tooltip_text = _ket(l[i])
		b.pressed.connect(func(): foto = l[i]; ulang())
		g.add_child(b)


func _ket(g: Dictionary) -> String:
	return Db.t("Hari ke-%d, %s, %s") % [int(g.h), Fmt.clock(g.j), g.di]


func _lihat() -> void:
	var t := gambar(foto)
	if t != null:
		var r := TextureRect.new()
		r.texture = t
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.custom_minimum_size = Vector2(270, 270.0 * t.get_height() / t.get_width())
		add_child(r)
	else:
		add_child(Kit.label(Db.t("Berkas fotonya tidak ada di perangkat ini."), 12, Kit.SOFT, true))
	add_child(Kit.label(_ket(foto), 12, Kit.INK, true))
	if not foto.o.is_empty():
		add_child(Kit.label(Db.t("Bersama %s") % ", ".join(foto.o.map(func(id): return Db.orang(id).get("nama", id))), 12, Kit.SOFT, true))
	add_child(Kit.button(Db.t("Hapus foto"), func(): ui.confirm(Db.t("Hapus foto ini dari album?"), Db.t("Hapus"), func():
		Hp.hapus_foto(s, foto)
		foto = {}
		ulang()), "Merah", "tutup"))


func _buka() -> void:
	hp.close()
	ui.open(Bidik.new(ui))
