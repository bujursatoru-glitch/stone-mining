class_name ItemSlot
extends Button
## Kotak barang: ikon, jumlah, dan bingkai terpilih.

var id: StringName
var count := 0
var dim := false


func _init(id_: StringName = &"", count_ := 0, size_ := 38.0) -> void:
	id = id_
	count = count_
	custom_minimum_size = Vector2(size_, size_)
	toggle_mode = true
	for s: String in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(s, UiKit.stylebox("slot_pilih" if s == "pressed" else ("slot" if id != &"" else "slot_kosong"), 0))
	add_theme_stylebox_override("hover_pressed", UiKit.stylebox("slot_pilih", 0))
	disabled = id == &""


func _draw() -> void:
	var d := DB.item(id)
	if d == null:
		return
	var s := d.icon.get_size()
	draw_texture_rect(d.icon, Rect2(((size - s) / 2.0).round(), s), false, Color(1, 1, 1, 0.35 if dim else 1.0))
	if count > 1:
		var f := get_theme_default_font()
		var t := str(count)
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(10)).x
		draw_string_outline(f, Vector2(size.x - w - 4, size.y - 5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(10), 4, UiKit.INK)
		draw_string(f, Vector2(size.x - w - 4, size.y - 5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(10), UiKit.CREAM)
