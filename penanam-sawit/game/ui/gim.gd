class_name Gim
extends Halaman
## Dasar permainan keterampilan: petunjuk, beberapa ronde, lalu nilai 0..100. Turunannya mengisi `_atur`, `_ronde`, dan `_meja`.
## Semua bisa dimainkan dengan papan ketik, tetikus, maupun sentuhan.

signal usai(nilai: float)

const RUPA := {"egrek": "panen", "aduk": "aduk", "palu": "palu", "baut": "palu", "perban": "ambil", "stempel": "catat", "samsak": "tinju", "pancing": "pancing", "selang": "selang"}

var jenis := ""
var isi_id := ""
var d := {}                         ## isinya dari data/gim.json
var n := 1                          ## jumlah ronde
var hasil: Array = []               ## nilai setiap ronde, 0..1
var babak := "siap"                 ## siap, main, hasil
var rng := RandomNumberGenerator.new()
var layar: Layar
var _pesan := ""
var _warna := Kit.SOFT
var _siapa := Setelan.rupa()
var _sela := 0.0                    ## jeda sebelum ronde berikutnya
var _gambar_orang: TextureRect
var _gerak := -1.0                  ## fase gerak orang di samping papan, -1 berarti diam


static func buat(jenis_: String, isi_: String, bibit := 0) -> Gim:
	var g: Gim = {"irama": GimIrama, "tahan": GimTahan, "pilah": GimPilah, "urut": GimUrut, "kuis": GimKuis, "kasir": GimKasir, "beda": GimBeda, "tawar": GimTawar, "ring": GimRing}[jenis_].new()
	g.jenis = jenis_
	g.isi_id = isi_
	g.d = Db.gims[jenis_][isi_]
	g.judul = g.d.judul
	g.ikon = g.d.ikon
	g.rng.seed = bibit if bibit != 0 else randi()
	return g


## Buka sebagai jendela. `cb` menerima nilai 0..100.
static func buka(ui_: Antarmuka, jenis_: String, isi_: String, cb: Callable) -> Gim:
	var g := buat(jenis_, isi_)
	g.usai.connect(cb)
	g.layar = Layar.new(ui_, [g], 0, Vector2(486, 252))
	g.layar.jaga = g._boleh_tutup
	ui_.open(g.layar)
	return g


# ---------------------------------------------------------------- diisi turunannya
func _atur() -> void:
	pass


func _ronde() -> void:
	pass


func _meja() -> void:
	pass


## Tombol utama ditekan: spasi, E, atau tombol besar di layar.
func tekan() -> void:
	pass


## Pilihan ke-i: angka 1..9.
func pilih(_i: int) -> void:
	pass


# ---------------------------------------------------------------- alur
func isi() -> void:
	match babak:
		"siap":
			var h := Kit.row(12)
			add_child(h)
			h.add_child(Kit.icon(ikon, 2.0))
			var v := Kit.col(4)
			h.add_child(v)
			v.add_child(Kit.label(d.petunjuk, 13, Kit.INK, true))
			v.add_child(Kit.label(_cara(), 11, Kit.SOFT, true))
			var b := Kit.button(Db.t("Mulai"), mulai, "Emas", "cek")
			b.custom_minimum_size = Vector2(170, 38)
			b.size_flags_horizontal = SIZE_SHRINK_CENTER
			add_child(b)
		"main":
			var h := Kit.row(8)
			add_child(h)
			var l := Kit.strong(_pesan, 13, _warna, true)
			l.custom_minimum_size.y = 20
			h.add_child(l)
			var p := Control.new()
			p.custom_minimum_size = Vector2(n * 12, 14)
			p.size_flags_vertical = SIZE_SHRINK_CENTER
			p.draw.connect(_pip.bind(p))
			h.add_child(p)
			_meja()
		"hasil":
			var b := Kerja.bintang(nilai())
			var h := Kit.row(4)
			h.alignment = BoxContainer.ALIGNMENT_CENTER
			add_child(h)
			for i in 3:
				var ic := Kit.icon("bintang", 2.0)
				ic.modulate = Color.WHITE if i < b else Color(0.25, 0.2, 0.15, 0.28)
				h.add_child(ic)
			var t := Kit.strong([Db.t("Belum berhasil. Tidak apa-apa, besok coba lagi."), Db.t("Lumayan untuk permulaan."), Db.t("Kerja yang rapi."), Db.t("Luar biasa!")][b], 14, Kit.INK, true)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			add_child(t)
			if d.has("tahu"):
				add_child(Kit.item(Kit.icon("petunjuk"), Db.t("Tahukah kamu?"), d.tahu))
			var k := Kit.button(Db.t("Lanjut"), _akhiri, "Emas", "cek")
			k.custom_minimum_size = Vector2(170, 36)
			k.size_flags_horizontal = SIZE_SHRINK_CENTER
			add_child(k)


func _cara() -> String:
	return ""


func mulai() -> void:
	if babak != "siap":
		return
	hasil = []
	_atur()
	babak = "main"
	_ronde()
	ulang()
	if is_inside_tree():
		var f := get_viewport().gui_get_focus_owner()
		if f != null: f.release_focus()


func nilai() -> float:
	return 0.0 if hasil.is_empty() else hasil.reduce(func(a, b): return a + b, 0.0) / hasil.size() * 100.0


## Nilai ronde ini, 0..1, beserta tanggapannya. Ronde berikutnya datang sebentar lagi.
func catat(v: float, teks: String, sela := 0.6) -> void:
	hasil.append(clampf(v, 0.0, 1.0))
	_kata(teks, Kit.GREEN if v >= 0.75 else (Kit.GOLD if v >= 0.4 else Kit.RED))
	Sfx.play("betul" if v >= 0.4 else "salah", 0.7)
	Settings.vibrate(14 if v >= 0.4 else 40)
	_sela = sela
	ulang()


func _kata(teks: String, warna: Color) -> void:
	_pesan = teks
	_warna = warna


func lanjut() -> void:
	_sela = 0.0
	if hasil.size() >= n:
		_tamat()
	else:
		_ronde()
		ulang()


func _tamat() -> void:
	babak = "hasil"
	Sfx.play("misi" if nilai() >= 70.0 else "buka", 0.7)
	ulang()
	if ui != null and not Settings.use_touch() and is_inside_tree():
		var b := _buttons()
		if not b.is_empty():
			b[-1].grab_focus.call_deferred()


## Menyerah di tengah jalan: yang belum dikerjakan bernilai nol.
func berhenti() -> void:
	while hasil.size() < n:
		hasil.append(0.0)
	_tamat()


func _akhiri() -> void:
	var v := nilai()
	if layar != null:
		layar.jaga = Callable()
		layar.close()
	usai.emit(v)


func _boleh_tutup() -> bool:
	if babak == "main":
		ui.confirm(Db.t("Berhenti sekarang? Bagian yang belum dikerjakan dihitung nol."), Db.t("Berhenti"), berhenti)
		return false
	if babak == "hasil":
		_akhiri.call_deferred()
		return false
	return true


## Sedang dimainkan dan tidak tertutup jendela lain.
func jalan() -> bool:
	return babak == "main" and _sela <= 0.0 and (layar == null or ui.stack.is_empty() or ui.stack[-1] == layar)


func _process(delta: float) -> void:
	if _gambar_orang != null and is_instance_valid(_gambar_orang) and _gerak >= 0.0:
		_gerak += delta * 1.9
		_rupa_orang()
	if babak == "main" and _sela > 0.0 and (layar == null or ui.stack.is_empty() or ui.stack[-1] == layar):
		_sela -= delta
		if _sela <= 0.0:
			lanjut()


func _unhandled_input(e: InputEvent) -> void:
	if babak != "main" or not e.is_pressed() or e.is_echo() or not is_visible_in_tree() or (layar != null and ui.stack[-1] != layar):
		return
	if e.is_action("aksi") or e.is_action("interaksi") or e.is_action("ui_accept"):
		tekan()
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_9:
		pilih(e.physical_keycode - KEY_1)
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- bagian yang dipakai bersama
func _pip(p: Control) -> void:
	for i in n:
		var c := Color("c9b990")
		if i < hasil.size():
			c = Kit.GREEN if hasil[i] >= 0.75 else (Color("dc9a2e") if hasil[i] >= 0.4 else Kit.RED)
		p.draw_rect(Rect2(i * 12, 2, 10, 10), Color("5e4215"))
		p.draw_rect(Rect2(i * 12 + 1, 3, 8, 8), c)


func tombol_besar(teks: String, ico := "") -> Button:
	var b := Kit.button(teks, tekan, "Emas", ico)
	b.custom_minimum_size = Vector2(190, 42)
	b.size_flags_horizontal = SIZE_SHRINK_CENTER
	b.focus_mode = FOCUS_NONE
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS       # yang dinilai saat jari menyentuh, bukan saat dilepas
	add_child(b)
	return b


## Pemain di samping papan, bergerak setiap kali menekan.
func orang() -> TextureRect:
	_gambar_orang = TextureRect.new()
	_gambar_orang.custom_minimum_size = Vector2(108, 118)
	_gambar_orang.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_gambar_orang.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gambar_orang.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gambar_orang.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_gambar_orang.mouse_filter = MOUSE_FILTER_IGNORE
	if s != null:
		_gambar_orang.material = Pemain.kain(s.warna, false, s.tugas.get("warna", ""))
	_rupa_orang()
	return _gambar_orang


func _rupa_orang() -> void:
	var a: String = RUPA.get(isi_id, "diam")
	var arah := "s" if Art.frames("%s/%s/s" % [_siapa, a]) > 0 else "d"
	var m := maxi(1, Art.frames("%s/%s/%s" % [_siapa, a, arah]))
	if _gerak >= 1.0 and jenis != "tahan":
		_gerak = -1.0
	_gambar_orang.texture = Art.tex("%s/%s/%s/%d" % [_siapa, a, arah, 0 if _gerak < 0.0 else int(_gerak * m) % m])
