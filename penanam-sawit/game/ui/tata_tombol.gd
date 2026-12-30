class_name TataTombol
extends Control
## Menata letak tombol sentuh: seret analog dan tiap tombol ke tempat yang nyaman. Disimpan sebagai pecahan layar.

const NAMA := ["analog", "interaksi", "aksi", "lari", "kendaraan", "tas"]
const IKON := {"analog": "", "interaksi": "bicara", "aksi": "sabit", "lari": "lari", "kendaraan": "kendaraan", "tas": "tas"}

var ui: Antarmuka
var _pegang := ""
var _geser := Vector2.ZERO
var _ada := {}                      ## nama -> Rect2


func _init(u: Antarmuka) -> void:
	ui = u
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP


func _ready() -> void:
	var p := PanelContainer.new()
	p.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	add_child(p)
	var v := Kit.col(6)
	p.add_child(v)
	v.add_child(Kit.title(Db.t("Tata letak tombol"), 17, Kit.GREEN))
	v.add_child(Kit.label(Db.t("Seret analog dan tombol ke tempat yang nyaman untuk jarimu."), 12, Kit.INK))
	var h := Kit.row(6)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	h.add_child(Kit.button(Db.t("Kembalikan"), _awal, "Krem", "putar" if Art.has("ikon/putar") else ""))
	h.add_child(Kit.button(Db.t("Selesai"), close, "Hijau", "cek"))
	await get_tree().process_frame
	p.position = Vector2((size.x - p.size.x) * 0.5, 14)
	_baca()


func _baca() -> void:
	ui.touch.refresh()
	_ada = {"analog": ui.touch.letak_analog()}
	for n in NAMA.slice(1):
		if ui.touch.letak(n).size.x > 0.0: _ada[n] = ui.touch.letak(n)
	queue_redraw()


func _awal() -> void:
	Settings.put("tata", {})
	_baca()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			var top := INF
			for n in _ada:
				var d: float = e.position.distance_to(_ada[n].get_center())
				if d < _ada[n].size.x * 0.5 + 8.0 and d < top:
					top = d
					_pegang = n
					_geser = _ada[n].get_center() - e.position
		elif _pegang != "":
			_simpan()
			_pegang = ""
		accept_event()
	elif e is InputEventMouseMotion and _pegang != "":
		var r: Rect2 = _ada[_pegang]
		var q: Vector2 = (e.position + _geser).clamp(r.size * 0.5, size - r.size * 0.5)
		_ada[_pegang] = Rect2(q - r.size * 0.5, r.size)
		queue_redraw()
		accept_event()


## Dua tombol yang bertumpuk tidak bisa dibedakan jari, jadi yang baru digeser dikembalikan.
func _simpan() -> void:
	var r: Rect2 = _ada[_pegang]
	for n in _ada:
		if n != _pegang and r.get_center().distance_to(_ada[n].get_center()) < (r.size.x + _ada[n].size.x) * 0.5 - 3.0:
			ui.toast(Db.t("Terlalu dekat dengan tombol lain"), "tutup")
			_baca()
			return
	var t: Dictionary = Settings.values.tata.duplicate()
	t[_pegang] = r.get_center() / size
	Settings.put("tata", t)
	Sfx.play("klik", 0.6)
	_baca()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.09, 0.07, 0.72))
	for n in _ada:
		var r: Rect2 = _ada[n]
		var a := Color(1, 1, 1, 0.95)
		draw_texture_rect(Art.tex("ui/joy_alas" if n == "analog" else ("ui/btn_emas" if n == _pegang else "ui/btn_bulat")), r, false, a)
		if n == "analog": draw_texture_rect(Art.tex("ui/joy_knop"), Rect2(r.get_center() - r.size * 0.23, r.size * 0.46), false, a)
		else: draw_texture_rect(Art.icon(IKON[n]), Rect2(r.get_center() - r.size * 0.3, r.size * 0.6), false, a)
		if n == _pegang: draw_arc(r.get_center(), r.size.x * 0.56, 0, TAU, 32, Color("ffd84d"), 2.0)


func close() -> void:
	ui.closed(self)
