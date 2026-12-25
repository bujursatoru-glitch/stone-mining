class_name Bidik
extends Control
## Jendela bidik kamera: antarmuka lain hilang, dunia berhenti sejenak, pemain memilih pembesaran lalu memotret.

const ZUM := [1.0, 1.5, 2.2]

var ui: Antarmuka
var can_close := true
var zum := 0
var _bawah := HBoxContainer.new()
var _putih := ColorRect.new()
var _sibuk := false


func _init(u: Antarmuka) -> void:
	ui = u


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	_bawah.add_theme_constant_override("separation", 10)
	_bawah.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_bawah)
	_bawah.add_child(Kit.button(Db.t("Album"), _album, "Krem", "kamera"))
	var j := Kit.button(Db.t("Potret"), potret, "Emas", "kamera")
	j.name = "potret"
	j.custom_minimum_size = Vector2(96, 40)
	_bawah.add_child(j)
	var z := Kit.button("1×", func(): pass, "Krem")
	z.pressed.connect(func():
		zum = (zum + 1) % ZUM.size()
		z.text = "%s×" % str(ZUM[zum]).trim_suffix(".0")
		queue_redraw())
	z.tooltip_text = Db.t("Perbesar")
	_bawah.add_child(z)
	_bawah.add_child(Kit.button("", close, "Merah", "tutup"))
	_putih.color = Color(1, 1, 1, 0)
	_putih.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_putih.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_putih)
	resized.connect(_pas)
	_pas.call_deferred()


func grab_first() -> void:
	_bawah.get_child(1).grab_focus()


func _pas() -> void:
	_bawah.reset_size()
	_bawah.position = Vector2((size.x - _bawah.size.x) * 0.5, size.y - _bawah.size.y - 8).round()
	queue_redraw()


## Bagian layar yang akan menjadi foto, dalam satuan antarmuka.
func bingkai() -> Rect2:
	var s := size / float(ZUM[zum])
	return Rect2((size - s) * 0.5, s)


func _draw() -> void:
	var r := bingkai().grow(-6 if zum == 0 else 0)
	if zum > 0:
		for q in [Rect2(0, 0, size.x, r.position.y), Rect2(0, r.end.y, size.x, size.y - r.end.y), Rect2(0, r.position.y, r.position.x, r.size.y), Rect2(r.end.x, r.position.y, size.x - r.end.x, r.size.y)]:
			draw_rect(q, Color(0, 0, 0, 0.55))
	var c := Color("fff6dd", 0.9)
	for a in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [Vector2(r.position.x, r.end.y), 1, -1], [r.end, -1, -1]]:
		draw_line(a[0], a[0] + Vector2(22 * a[1], 0), c, 2.0)
		draw_line(a[0], a[0] + Vector2(0, 22 * a[2]), c, 2.0)
	for i in [1, 2]:
		draw_line(r.position + Vector2(r.size.x * i / 3.0, 0), r.position + Vector2(r.size.x * i / 3.0, r.size.y), Color(1, 1, 1, 0.16))
		draw_line(r.position + Vector2(0, r.size.y * i / 3.0), r.position + Vector2(r.size.x, r.size.y * i / 3.0), Color(1, 1, 1, 0.16))


## Orang yang tampak di dalam bingkai, yang terdekat dengan tengah lebih dulu.
func di_dalam() -> Array:
	var w := ui.world
	var b := bingkai()
	var k := w.view.size / size
	var r := Rect2(w.view.position + b.position * k, b.size * k)
	var l := w.penduduk.per_id.values().filter(func(n): return not n.inside and r.has_point(n.pos - Vector2(0, 20)))
	l.sort_custom(func(p, q): return p.pos.distance_squared_to(r.get_center()) < q.pos.distance_squared_to(r.get_center()))
	return l.map(func(n): return n.def.id)


func potret() -> void:
	if _sibuk:
		return
	_sibuk = true
	var s := Game.sim.s
	var orang := di_dalam()
	var b := bingkai()
	ui.root.visible = false
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	var t := get_viewport().get_texture()
	var img: Image = t.get_image() if t != null else null
	ui.root.visible = true
	if img != null and not img.is_empty() and zum > 0:
		var k := Vector2(img.get_size()) / size
		img = img.get_region(Rect2i(b.position * k, b.size * k))
	var why := Hp.simpan_foto(s, img, ui.world.area(), orang)
	_sibuk = false
	if why != "":
		ui.toast(why, "kamera")
		return
	Sfx.play("kamera")
	if Settings.values.kilat:
		_putih.color.a = 0.85
		create_tween().tween_property(_putih, "color:a", 0.0, 0.35)
	ui.toast(Db.t("Foto tersimpan. Bersama %s.") % Db.orang(orang[0]).nama if not orang.is_empty() else Db.t("Foto tersimpan di album."), "kamera")


func _album() -> void:
	close()
	ui.ponsel("kamera")


func close() -> void:
	ui.closed(self)
