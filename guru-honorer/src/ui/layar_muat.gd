class_name LayarMuat
extends Control
## Layar memuat: gambar desa, judul, saran bergantian, dan garis kemajuan di tepi bawah.

const SARAN := ["Honor guru dalam cerita ini datang terlambat. Catat setiap pengeluaran di ponsel.", "Murid yang diam belum tentu tidak paham. Dekati, lalu tanyakan pelan-pelan.", "Bahan ajar yang disiapkan pagi hari membuat kelas lebih hidup.", "Bensin motor berkurang sesuai jarak. Acil Imah menjual bensin botolan.", "Buka Pengaturan, lalu Deteksi Otomatis, bila gambar terasa patah-patah.", "Guru lain punya cerita sendiri. Sapa mereka di ruang guru sebelum pukul 14.00."]
var nilai := 0.0:
	set(v):
		nilai = maxf(nilai, v)
var ket := ""
var _tampil := 0.0
var _l: Label
var _s: Label
var _t := 0.0
var _i := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/ui/muat.jpg"):
		var g := TextureRect.new()
		g.texture = load("res://assets/ui/muat.jpg")
		g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		g.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		add_child(g)
	add_child(Ui.kabut(Vector2(0, 1), Vector2(0, .30), .96))
	add_child(Ui.kabut(Vector2(0, 0), Vector2(.5, 0), .45))
	var v := Ui.vbox(2)
	v.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	v.offset_left = 84
	v.offset_right = -84
	v.offset_top = -230
	v.offset_bottom = -44
	v.alignment = BoxContainer.ALIGNMENT_END
	add_child(v)
	v.add_child(Ui.label("Aku Seorang", 26, Ui.KUNYIT, "Lora-Italic"))
	v.add_child(Ui.label("Guru Honorer", 56, Ui.KERTAS, "Lora-SemiBold"))
	v.add_child(Ui.jarak(10))
	_i = randi() % SARAN.size()
	_s = Ui.label(SARAN[_i], 17, Ui.KERTAS, "Jakarta-Regular", true)
	v.add_child(_s)
	_l = Ui.label("", 14, Ui.REDUP)
	v.add_child(_l)

func _process(d: float) -> void:
	_tampil = lerpf(_tampil, nilai, 1 - exp(-minf(d, .1) * 6))
	_l.text = "%d%%  %s" % [int(nilai), ket]
	_t += d
	if _t > 6.0:
		_t = 0
		_i = (_i + 1) % SARAN.size()
		_s.text = SARAN[_i]
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, size.y - 4, size.x, 4), Color(1, 1, 1, .12))
	draw_rect(Rect2(0, size.y - 4, size.x * _tampil / 100.0, 4), Ui.KUNYIT)
