class_name RestView
extends Control
## Tempat tidur safehouse: istirahat dan simpan manual.

var _can_rest := true
var _panel: VBoxContainer


func _init(can_rest := true) -> void:
	_can_rest = can_rest


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.06, 0.1, 0.62)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(dim)
	var p := UiKit.box("dialog")
	p.set_anchors_and_offsets_preset(PRESET_CENTER)
	p.grow_horizontal = GROW_DIRECTION_BOTH
	p.grow_vertical = GROW_DIRECTION_BOTH
	add_child(p)
	_panel = UiKit.vbox(6)
	p.add_child(_panel)
	_main()


func _main() -> void:
	UiKit.clear(_panel)
	_panel.custom_minimum_size = Vector2(300, 0)
	_panel.add_child(UiKit.label(tr("ui.safehouse"), 16, UiKit.AMBER))
	if _can_rest:
		_panel.add_child(UiKit.label(tr("ui.istirahat_info"), 11, UiKit.DIM, true))
		_panel.add_child(UiKit.button(tr("ui.istirahat"), _rest, true, DB.ui_icon(&"i_hati")))
	_panel.add_child(UiKit.button(tr("ui.simpan"), _save, false, DB.ui_icon(&"i_simpan")))
	_panel.add_child(UiKit.button(tr("ui.tutup"), queue_free, false, DB.ui_icon(&"i_kembali")))


func _rest() -> void:
	await Router.fade_out(0.5)
	Game.rest()
	if Siege.due() and Game.level_id == "laundry" and Game.day % 2 == 0:
		Game.set_flag(&"serangan")
	Sound.play("pulih")
	await get_tree().create_timer(0.7, true).timeout
	SaveGame.request_autosave()
	Router.fade_in(0.6)
	Events.toast.emit(tr("ui.segar"), &"i_hati")
	queue_free()


func _save() -> void:
	UiKit.clear(_panel)
	_panel.add_child(UiKit.label(tr("ui.pilih_slot"), 14, UiKit.AMBER))
	var l := SaveList.new(true)
	_panel.add_child(l)
	l.chosen.connect(func(slot: int) -> void:
		var ok := SaveGame.save(slot)
		Sound.play("simpan" if ok else "ui_gagal")
		Events.toast.emit(tr("ui.tersimpan") if ok else tr("ui.gagal_simpan"), &"i_simpan")
		l.fill())
	_panel.add_child(UiKit.button(tr("ui.kembali"), _main, false, DB.ui_icon(&"i_kembali")))
