class_name TutupBeku
extends Control
## Penutup sementara: gambar layar terakhir yang dibekukan, sedikit digelapkan, dengan garis kemajuan.

var nilai := 0.0:
	set(v):
		nilai = maxf(nilai, v)
		_bar.nilai = maxf(2, nilai)
var _bar := Ui.bar(0, Ui.KUNYIT, 320, 6) as Ui.Bar
var _foto := TextureRect.new()
var _gelap := ColorRect.new()
var _isi := Ui.vbox(14)

func _init(judul: String) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = Ui.tema()
	_foto.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foto.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_foto)
	_gelap.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_gelap.color = Color(.022, .034, .030, 1)   # tanpa foto, penutupnya warna polos
	add_child(_gelap)
	var p := Ui.panel(28)
	p.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_MINSIZE)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
	p.add_child(_isi)
	var l := Ui.judul(judul, 25)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_isi.add_child(l)
	_isi.add_child(_bar)
	add_child(p)

func gambar(im: Image) -> void:
	if im == null or im.is_empty(): return
	_foto.texture = ImageTexture.create_from_image(im)
	_gelap.color.a = .25

func buka() -> void:
	## Memudar ke gambar yang baru, lalu hilang.
	mouse_filter = MOUSE_FILTER_IGNORE
	if is_inside_tree():
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, .3)
		await tw.finished
	queue_free()
