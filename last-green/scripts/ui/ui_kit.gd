class_name UiKit
extends RefCounted
## Pembuat elemen antarmuka yang seragam, plus ukuran teks yang mengikuti pengaturan aksesibilitas.

const CREAM := Color("f3ead2")
const DIM := Color("9fb0ac")
const GREEN := Color("a8dc6a")
const AMBER := Color("f0a93a")
const RED := Color("ff8a7a")
const INK := Color("12141d")
const PANEL := "res://assets/ui/panel/%s.png"


## Ukuran nominal -> ukuran huruf Jersey 15 (kisi hurufnya pas di kelipatan 15).
static func fs(size: int) -> int:
	return roundi(size * 1.25 * float(Settings.value("text_scale")))


static func label(text: String, size := 12, color := CREAM, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs(size))
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func outlined(l: Label, width := 4) -> Label:
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", width)
	return l


static func button(text: String, action: Callable, primary := false, icon: Texture2D = null) -> Button:
	var b := Button.new()
	b.text = text
	b.icon = icon
	b.custom_minimum_size = Vector2(0, 28)
	b.add_theme_font_size_override("font_size", fs(13))
	if primary:
		b.theme_type_variation = "TombolUtama"
	b.pressed.connect(func() -> void:
		Sound.play("ui_ok")
		action.call())
	b.focus_entered.connect(func() -> void: Sound.play("ui_geser", -8.0))
	return b


## Fokus untuk papan ketik dan gamepad, ditunda satu bingkai. Panel bisa saja sudah ditutup saat giliran itu tiba.
static func focus(c: Control) -> void:
	var id := c.get_instance_id()
	(func() -> void:
		var n := instance_from_id(id) as Control
		if n and n.is_inside_tree() and not n.is_queued_for_deletion():
			n.grab_focus()).call_deferred()


static func box(style := "panel") -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", stylebox(style))
	return p


static func stylebox(style: String, pad := -1) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load(PANEL % style)
	var m := {"panel": 7, "panel_tipis": 7, "kartu": 6, "kartu_pilih": 6, "dialog": 12, "nama": 11, "slot": 5, "slot_pilih": 5, "slot_kosong": 5}.get(style, 6) as int
	s.set_texture_margin_all(m)
	s.set_content_margin_all(pad if pad >= 0 else {"panel": 10, "dialog": 12, "nama": 5, "kartu": 7, "kartu_pilih": 7}.get(style, 6))
	return s


static func vbox(gap := 4) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	return b


static func hbox(gap := 4) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", gap)
	return b


static func icon(tex: Texture2D, size := 16) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func scroll(child: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(child)
	return s


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


## Jarak aman dari poni/lubang kamera layar: (kiri, atas, kanan, bawah) dalam satuan UI.
static func safe_margins(from: Control) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4(6, 6, 6, 6)
	var screen := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	var k := from.get_viewport_rect().size.x / maxf(screen.x, 1.0)
	return Vector4(maxf(safe.position.x * k, 6), maxf(safe.position.y * k, 6), maxf((screen.x - safe.end.x) * k, 6), maxf((screen.y - safe.end.y) * k, 6))


static func time_text(sec: float) -> String:
	var s := int(sec)
	return "%d:%02d:%02d" % [s / 3600, s / 60 % 60, s % 60]


static func fill_name(text: String) -> String:
	return text.replace("{nama}", Game.player_name)
