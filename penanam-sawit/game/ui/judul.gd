class_name Judul
extends Control
## Layar judul di atas dunia yang hidup.

signal pilih(what: String)

var ui: Antarmuka
var _t := 0.0
var _menu := GridContainer.new()
var _logo := VBoxContainer.new()
var _lang: Button
var _line: Label
var _pita := Motif.new()


func _init(u: Antarmuka) -> void:
	ui = u
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	_logo.add_theme_constant_override("separation", -12)
	_logo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_logo)
	var top := Kit.row(6)
	top.mouse_filter = MOUSE_FILTER_IGNORE
	_logo.add_child(top)
	top.add_child(Kit.icon("tbs_normal", 1.0))
	top.add_child(Kit.outline(Kit.title("Aku Sang", 24, Color("fff3d6")), Color("1b1412"), 8))
	_logo.add_child(Kit.outline(Kit.title("Penanam Sawit", 44, Color("ffd76a")), Color("1b1412"), 12))
	add_child(_pita)
	_pita.size = Vector2(256, 8)
	_line = Kit.outline(Kit.label(Db.t("Kisah kebun kecil di Desa Sotek, Kalimantan Timur"), 11, Kit.CREAM), Color("1b1412"), 4)
	add_child(_line)
	_menu.add_theme_constant_override("h_separation", 6)
	_menu.add_theme_constant_override("v_separation", 5)
	add_child(_menu)
	var last := SaveStore.latest()
	var list := []
	if last > 0:
		list.append(["lanjut", Db.t("Lanjutkan"), "Emas", "bibit_rakyat"])
	list.append(["baru", Db.t("Permainan baru"), "Emas" if last == 0 else "Hijau", "subur"])
	if last > 0:
		list.append(["slot", Db.t("Simpanan"), "Hijau", "simpan"])
	list.append(["dex", "SAWITDEX", "Hijau", "dex"])
	list.append(["atur", Db.t("Pengaturan"), "Hijau", "atur"])
	list.append(["tentang", Db.t("Kredit"), "Hijau", "hati"])
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		list.append(["keluar", Db.t("Keluar"), "Krem", "tutup"])
	for e in list:
		var btn := Kit.button(e[1], func(): pilih.emit(e[0]), e[2], e[3])
		btn.custom_minimum_size = Vector2(176, 31)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_menu.add_child(btn)
	_lang = Kit.button("English" if Settings.values.bahasa == "id" else "Bahasa Indonesia", func(): Settings.put("bahasa", "en" if Settings.values.bahasa == "id" else "id"), "Krem")
	add_child(_lang)
	resized.connect(_fit)
	_fit.call_deferred()
	if not Settings.use_touch():
		(_menu.get_child(0) as Button).grab_focus.call_deferred()


func _fit() -> void:
	_lang.reset_size()
	_lang.position = Vector2(size.x - _lang.size.x - 8, 8)
	_logo.reset_size()
	_menu.columns = 1
	_menu.reset_size()
	var tall := size.y > size.x
	if tall:
		var k := minf(1.0, (size.x - 16) / _logo.size.x)
		_logo.scale = Vector2(k, k)
		_logo.position = Vector2((size.x - _logo.size.x * k) * 0.5, size.y * 0.14)
		_menu.position = Vector2((size.x - _menu.size.x) * 0.5, size.y * 0.42).round()
	else:
		var k := minf(1.0, size.x * 0.5 / _logo.size.x)
		_logo.scale = Vector2(k, k)
		_logo.position = Vector2(roundf(size.x * 0.045), roundf(size.y * 0.05) if size.y > 300.0 else 2.0)
		_menu.position = Vector2(_logo.position.x + 4, _logo.position.y + _logo.size.y * k + (26 if size.y > 300.0 else 20)).round()
		if _menu.position.y + _menu.size.y > size.y - 6:  # layar pendek: dua lajur
			_menu.columns = 2
			_menu.reset_size()
	_line.visible = not tall
	_line.position = Vector2(_logo.position.x + 5, _logo.position.y + _logo.size.y * _logo.scale.y + 5).round()
	_pita.size = Vector2(floorf(_logo.size.x * _logo.scale.x / 16.0) * 16.0, 8)
	_pita.position = Vector2(_logo.position.x + 4, _logo.position.y + _logo.size.y * _logo.scale.y - 5).round()
	queue_redraw()


## Sisi kiri digelapkan perlahan supaya tulisan terbaca di atas dunia yang ramai.
func _draw() -> void:
	if size.y > size.x:
		return
	var w := size.x * 0.56
	var dark := Color(0.07, 0.06, 0.05, 0.8)
	var none := Color(0.07, 0.06, 0.05, 0.0)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w * 0.8, size.y), Vector2(0, size.y)]), PackedColorArray([dark, none, none, dark]))


func _process(d: float) -> void:
	_t += d
