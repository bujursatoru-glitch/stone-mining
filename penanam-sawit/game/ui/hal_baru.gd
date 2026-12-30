class_name HalBaru
extends Halaman
## Nama petani dan nama kebun.

signal siap(nama: String, kebun: String)

var _a: LineEdit
var _b: LineEdit
var pilih := "petani"              ## setelan pertama


func _init() -> void:
	super()
	judul = Db.t("Kebun baru")
	ikon = "bibit_rakyat"
	kaki = [[Db.t("Mulai bertani"), _go, "Emas", "cek"]]


func isi() -> void:
	add_child(Kit.label(Db.t("Keluargamu meninggalkan lima pohon sawit dan sebidang tanah di Desa Sotek. Sekarang giliranmu."), 13, Kit.INK, true))
	Art.muat("pratinjau")
	var r := Kit.row(6)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(r)
	for id in ["petani", "putri"]:
		var b := Kit.button("", _pilih.bind(id), "KartuPilih" if pilih == id else "Kartu")
		b.custom_minimum_size = Vector2(64, 62)
		b.tooltip_text = Setelan.def(id).nama
		var m := HalLemari.muka(id, "senang" if pilih == id else "potret", 52)
		m.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE)
		b.add_child(m)
		r.add_child(b)
	add_child(Kit.strong(Db.t("Namamu")))
	_a = _edit(Db.t("Petani"))
	add_child(Kit.strong(Db.t("Nama kebun")))
	_b = _edit(Db.t("Kebun Sotek Jaya"))


func _pilih(id: String) -> void:
	pilih = id
	var t := [_a.text, _b.text]
	ulang()
	_a.text = t[0]
	_b.text = t[1]


func _edit(hint: String) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.max_length = 20
	e.custom_minimum_size.y = 32
	# Enter di papan ketik ponsel tidak langsung memulai permainan: pindah ke kolom berikutnya, lalu tutup papan ketiknya
	e.text_submitted.connect(func(_t):
		if e == _a: _b.grab_focus()
		elif Settings.use_touch(): ui.tutup_ketik()
		else: _go())
	add_child(e)
	return e


func _go() -> void:
	siap.emit(_clean(_a.text, Db.t("Petani")), _clean(_b.text, Db.t("Kebun Sotek Jaya")))


static func _clean(t: String, other: String) -> String:
	t = t.strip_edges().strip_escapes()
	return t if t != "" else other
