class_name PerfView
extends Label
## Info kinerja opsional untuk pengujian di ponsel: FPS, musuh aktif, jumlah node, memori, dan lama memuat area.

static var load_ms := 0

var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	grow_vertical = GROW_DIRECTION_BEGIN
	offset_left = 8
	offset_bottom = -4
	add_theme_font_size_override("font_size", UiKit.fs(9))
	add_theme_color_override("font_outline_color", UiKit.INK)
	add_theme_constant_override("outline_size", 4)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = Settings.value("perf_info")
	Events.settings_changed.connect(func() -> void: visible = Settings.value("perf_info"))


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or not visible or Router.world == null or Router.world.robots == null:
		return
	_t = 0.5
	text = "%d FPS  ·  %s %d  ·  node %d  ·  %d MB  ·  %d ms" % [Engine.get_frames_per_second(), tr("ui.musuh"), Router.world.robots.active.size(),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(OS.get_static_memory_usage() / 1048576.0), load_ms]
