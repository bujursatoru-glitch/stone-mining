class_name HintBox
extends PanelContainer
## Petunjuk singkat untuk pemain baru. Tiap petunjuk hanya muncul sekali, tepat saat dibutuhkan.

const TIME := 7.0

var _label: Label
var _left := 0.0
var _wait := 1.4


func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.stylebox("panel_tipis"))
	mouse_filter = MOUSE_FILTER_IGNORE
	_label = UiKit.label("", 12, UiKit.CREAM, true)
	_label.custom_minimum_size = Vector2(250, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	modulate.a = 0.0


## id -> [syarat, aksi untuk nama tombol papan ketik]
func _ready_hint() -> String:
	var w := Router.world
	var p := w.player
	if p == null or not p.control or w.boss:
		return ""
	var danger := w.robots.threat()
	if not _seen("gerak"):
		return "gerak"
	if Game.has_abyss():
		if not _seen("abyss"):
			return "abyss"
		if p.abyss.on and not _seen("retak"):
			return "retak"
		if not p.abyss.on and Game.stats.wujud > 0 and not _seen("sebagian"):
			return "sebagian"
	if danger >= 1.0 and not _seen("hindar"):
		return "hindar"
	if Game.weapon != &"" and not _seen("serang"):
		return "serang"
	if Game.weapon == &"" and not _seen("aksi") and is_instance_valid(p.target):
		return "aksi"
	if _seen("serang") and not _seen("senyap") and danger < 0.3:
		for id: String in w.robots.active:
			if (w.robots.active[id] as Robot).near_player(190.0):
				return "senyap"
	if danger < 0.3 and not _seen("rakit") and Game.bag.count(&"kain") >= 2:
		return "rakit"
	if danger < 0.3 and not _seen("lapar") and minf(Game.hunger, Game.thirst) < 60.0 and Game.quick[0] != &"":
		return "lapar"
	return ""


func _seen(id: String) -> bool:
	return Game.flag("p_" + id)


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			create_tween().tween_property(self, "modulate:a", 0.0, 0.3)
			_wait = 1.6
		return
	_wait -= delta
	if _wait > 0.0 or Router.world == null:
		return
	_wait = 0.4
	var id := _ready_hint()
	if id == "":
		return
	Game.flags["p_" + id] = true
	_left = TIME
	_label.text = _text(id)
	reset_size()
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	Sound.play("ui_geser", -4.0)


func _text(id: String) -> String:
	var key := "petunjuk." + id
	if Settings.touch_visible():
		return tr(key)
	match id:
		"gerak": return tr(key + "_pc")
		"abyss", "sebagian": return tr(key + "_pc") % Settings.key_name("abyss")
		"aksi": return tr(key + "_pc") % Settings.key_name("interact")
		"hindar": return tr(key + "_pc") % Settings.key_name("dodge")
		"serang": return tr(key + "_pc") % [Settings.key_name("attack"), Settings.key_name("heavy")]
	return tr(key)
