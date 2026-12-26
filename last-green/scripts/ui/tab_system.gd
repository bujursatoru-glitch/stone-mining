class_name TabSystem
extends HBoxContainer
## Tab sistem: lanjutkan, muat, kembali ke judul, dan semua pengaturan.

var _menu: MenuScreen


func _init(menu: MenuScreen = null) -> void:
	_menu = menu


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var left := UiKit.vbox(5)
	left.custom_minimum_size = Vector2(150, 0)
	add_child(left)
	left.add_child(UiKit.label("%s  ·  %s %d" % [Game.player_name, tr("ui.hari"), Game.day], 12, UiKit.AMBER))
	left.add_child(UiKit.label(UiKit.time_text(Game.play_time), 11, UiKit.DIM))
	left.add_child(UiKit.button(tr("ui.lanjutkan"), _menu.close, true, DB.ui_icon(&"i_main")))
	left.add_child(UiKit.button(tr("ui.muat_terakhir"), func() -> void:
		_menu.close()
		Router.load_slot(SaveGame.latest()), false, DB.ui_icon(&"i_simpan")))
	left.add_child(UiKit.button(tr("ui.ke_judul"), func() -> void:
		if Router.can_autosave():
			SaveGame.save(SaveGame.AUTO)
		_menu.close()
		Router.to_title(), false, DB.ui_icon(&"i_rumah")))
	left.add_child(UiKit.label(tr("ui.info_simpan"), 10, UiKit.DIM, true))
	var s := SettingsPanel.new()
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(s)
