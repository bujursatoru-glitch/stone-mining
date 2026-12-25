class_name Pencipta
extends Control
## Pembuat karakter. Tokoh 3D di kiri bisa diputar; pilihan di kanan langsung terlihat.

const KULIT := ["e3b48f", "c98f66", "a06a48", "71472f"]
var u: Node
var selesai := Callable()
var batal := Callable()
var _v := Ui.vbox(8)
var _gulir: ScrollContainer
var _putar := false
var _nama: LineEdit

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	add_child(Ui.kabut(Vector2(1, 0), Vector2(.22, 0), .97, Color(.022, .034, .030), .93))
	add_child(Ui.kabut(Vector2(0, 1), Vector2(0, .80), .5))
	var w := Ui.vbox(14)
	w.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE)
	w.offset_left = -556
	w.offset_right = -Menu.TEPI
	w.offset_top = 34
	w.offset_bottom = -28
	add_child(w)
	w.add_child(Ui.judul("Siapa kamu?", 36))
	_gulir = Ui.gulir(_v)
	w.add_child(_gulir)
	var h := Ui.hbox()
	w.add_child(h)
	h.add_child(Ui.isi(Ui.tombol("Kembali", batal)))
	var m := Ui.tombol("Mulai Mengabdi", _mulai, true)
	h.add_child(Ui.isi(m))
	m.size_flags_stretch_ratio = 1.6
	var t := Ui.bayangan(Ui.label("Geser untuk memutar", 14, Ui.REDUP))
	t.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	t.offset_left = Menu.TEPI
	t.offset_top = -46
	add_child(t)
	_gambar(true)
	Ui.muncul(w, Vector2(26, 0), .3)

func _mulai() -> void:
	if Game.S.nama == "": Game.S.nama = "Ratih" if Game.S.gender == "p" else "Arif"
	selesai.call()

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: _putar = e.pressed
	elif e is InputEventMouseMotion and _putar: u.pemain.tokoh.rotation.y += e.relative.x * .012

func _ubah(f: Callable) -> void:
	f.call()
	var y: float = u.pemain.tokoh.rotation.y
	_gambar(true)
	u.pemain.tokoh.rotation.y = y

func _gambar(tokoh_baru := false) -> void:
	var S := Game.S
	if tokoh_baru:
		u.pemain.bentuk()
		u.pratinjau()
	var sc := _gulir.scroll_vertical
	Ui.bersih(_v)
	_v.add_child(Ui.bagian("Nama panggilan"))
	_nama = LineEdit.new()
	_nama.text = S.nama
	_nama.placeholder_text = "Ratih" if S.gender == "p" else "Arif"
	_nama.max_length = 14
	_nama.set_meta("lewat", true)
	_nama.text_changed.connect(func(t: String): S.nama = t.strip_edges())
	_v.add_child(_nama)
	_pilihan("Tubuh", [["p", "Perempuan"], ["l", "Laki-laki"]], S.gender, func(x): S.gender = x; S.rupa.rambut = 0; S.rupa.kepala = false)
	_kulit()
	var gaya: Array = ["Rapi", "Cepak", "Ikal"] if S.gender == "l" else ["Kuncir", "Bob", "Panjang"]
	var tutup: bool = S.gender == "p" and S.rupa.kepala
	_pilihan("Rambut", [[0, gaya[0]], [1, gaya[1]], [2, gaya[2]]], -1 if tutup else int(S.rupa.rambut), func(x):
		S.rupa.rambut = x
		if S.gender == "p": S.rupa.kepala = false)
	_pilihan("Pakaian mengajar", [["hitamputih", "Hitam putih"], ["batik", "Batik"], ["keki", "Keki"]], S.rupa.baju, func(x): S.rupa.baju = x)
	for x: Array in [["Peci" if S.gender == "l" else "Kerudung", "kepala"], ["Kacamata", "kacamata"]]:
		var h := Ui.hbox()
		var l := Ui.label(x[0], 18)
		l.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(Ui.isi(l))
		h.add_child(Ui.Saklar.new(S.rupa[x[1]], func(on: bool): _ubah(func(): S.rupa[x[1]] = on)))
		_v.add_child(h)
	_v.add_child(Ui.jarak(4))
	_v.add_child(Ui.bagian("Mata pelajaran"))
	_v.add_child(Ui.mini("Menentukan aktivitas utama di kelas"))
	var g := Ui.grid(3, 8)
	_v.add_child(g)
	for i in Game.MAPEL.size(): g.add_child(Ui.isi(_pil(Game.MAPEL[i], int(S.mapel) == i, func(): S.mapel = i)))
	await get_tree().process_frame
	if is_instance_valid(_gulir): _gulir.scroll_vertical = sc

func _pilihan(jd: String, o: Array, kini: Variant, cb: Callable) -> void:
	_v.add_child(Ui.jarak(2))
	_v.add_child(Ui.bagian(jd))
	var h := Ui.hbox(8)
	_v.add_child(h)
	for x: Array in o: h.add_child(Ui.isi(_pil(x[1], typeof(x[0]) == typeof(kini) and x[0] == kini, cb.bind(x[0]))))

func _pil(t: String, on: bool, cb: Callable) -> Button:
	var b := Ui.tombol(t, func(): _ubah(cb))
	b.custom_minimum_size.y = 46
	b.add_theme_font_size_override("font_size", int(16 * Setelan.v.teks))
	if on:
		for k: String in ["normal", "hover"]: b.add_theme_stylebox_override(k, Ui.kotak(Color(Ui.KUNYIT, .16), 10, 8, Ui.KUNYIT, 2))
	return b

func _kulit() -> void:
	_v.add_child(Ui.jarak(2))
	_v.add_child(Ui.bagian("Warna kulit"))
	var h := Ui.hbox(12)
	_v.add_child(h)
	for i in KULIT.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(52, 52)
		var on: bool = int(Game.S.rupa.tone) == i
		for k: String in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, Ui.kotak(Color(KULIT[i]), 26, 0, Ui.KUNYIT if on else Color(1, 1, 1, .18), 4 if on else 1))
		b.pressed.connect(func(): Sfx.main("klik", -8); _ubah(func(): Game.S.rupa.tone = i))
		h.add_child(b)
