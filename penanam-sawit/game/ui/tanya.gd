class_name Tanya
extends Control
## Konfirmasi singkat.

var ui: Antarmuka
var _text := ""
var _yes := ""
var _cb: Callable
var _box := PanelContainer.new()
var _no: Button


func _init(u: Antarmuka, text: String, yes: String, cb: Callable) -> void:
	ui = u
	_text = text
	_yes = yes
	_cb = cb


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.09, 0.09, 0.5)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	add_child(_box)
	var v := Kit.col(10)
	_box.add_child(v)
	var l := Kit.label(_text, 13, Kit.INK, true)
	l.custom_minimum_size.x = minf(300, size.x - 60)
	v.add_child(l)
	var h := Kit.row(6)
	h.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(h)
	_no = Kit.button(Db.t("Batal"), close, "Krem")
	h.add_child(_no)
	h.add_child(Kit.button(_yes, func(): ui.closed(self); _cb.call(), "Hijau"))
	resized.connect(_fit)
	_fit.call_deferred()


func _fit() -> void:
	_box.reset_size()
	_box.position = ((size - _box.size) * 0.5).round()


func grab_first() -> void:
	_no.grab_focus()


func close() -> void:
	ui.closed(self)
