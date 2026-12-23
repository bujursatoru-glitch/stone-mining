class_name HalBaru
extends Halaman
## Nama petani dan nama kebun.

signal siap(nama: String, kebun: String)

var _a: LineEdit
var _b: LineEdit


func _init() -> void:
	super()
	judul = "Kebun baru"
	ikon = "bibit_rakyat"


func isi() -> void:
	add_child(Kit.label("Keluargamu meninggalkan lima pohon sawit dan sebidang tanah di Desa Sotek. Sekarang giliranmu.", 13, Kit.INK, true))
	add_child(Kit.strong("Namamu"))
	_a = _edit("Petani")
	add_child(Kit.strong("Nama kebun"))
	_b = _edit("Kebun Sotek Jaya")
	add_child(Kit.button("Mulai bertani", _go, "Emas", "cek"))


func _edit(hint: String) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.max_length = 20
	e.custom_minimum_size.y = 32
	e.text_submitted.connect(func(_t): _go())
	add_child(e)
	return e


func _go() -> void:
	siap.emit(_clean(_a.text, "Petani"), _clean(_b.text, "Kebun Sotek Jaya"))


static func _clean(t: String, other: String) -> String:
	t = t.strip_edges().strip_escapes()
	return t if t != "" else other
