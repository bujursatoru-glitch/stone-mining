class_name Judul
extends Control
## Layar judul di atas dunia yang hidup.

signal pilih(what: String)

var ui: Antarmuka
var _t := 0.0
var _menu := VBoxContainer.new()
var _logo := VBoxContainer.new()


func _init(u: Antarmuka) -> void:
	ui = u
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	_logo.add_theme_constant_override("separation", -6)
	_logo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_logo)
	var a := Kit.outline(Kit.title("Aku Sang", 24, Color("fff3d6")), Color("12211f"), 8)
	var b := Kit.outline(Kit.title("Penanam Sawit", 46, Color("ffd76a")), Color("12211f"), 12)
	for l in [a, b]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_logo.add_child(l)
	_menu.add_theme_constant_override("separation", 5)
	add_child(_menu)
	var last := SaveStore.latest()
	var list := []
	if last > 0:
		list.append(["lanjut", "Lanjutkan", "Emas", "cek"])
	list.append(["baru", "Permainan baru", "Emas" if last == 0 else "Hijau", "bibit_rakyat"])
	if last > 0:
		list.append(["slot", "Simpanan", "Hijau", "simpan"])
	list.append(["dex", "SAWITDEX", "Hijau", "dex"])
	list.append(["atur", "Pengaturan", "Hijau", "atur"])
	list.append(["tentang", "Tentang", "Hijau", "hati"])
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		list.append(["keluar", "Keluar", "Krem", "tutup"])
	for e in list:
		var btn := Kit.button(e[1], func(): pilih.emit(e[0]), e[2], e[3])
		btn.custom_minimum_size = Vector2(176, 31)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_menu.add_child(btn)
	resized.connect(_fit)
	_fit.call_deferred()
	if not Settings.use_touch():
		(_menu.get_child(0) as Button).grab_focus.call_deferred()


func _fit() -> void:
	_logo.reset_size()
	_menu.reset_size()
	var tall := size.y > size.x
	if tall:
		var k := minf(1.0, (size.x - 16) / _logo.size.x)
		_logo.scale = Vector2(k, k)
		_logo.position = Vector2((size.x - _logo.size.x * k) * 0.5, size.y * 0.14)
		_menu.position = Vector2((size.x - _menu.size.x) * 0.5, size.y * 0.42).round()
	else:
		_logo.scale = Vector2.ONE
		_logo.position = Vector2(size.x * 0.05, size.y * 0.09)
		_menu.position = Vector2(size.x * 0.07, _logo.position.y + _logo.size.y + 10).round()


func _process(d: float) -> void:
	_t += d
