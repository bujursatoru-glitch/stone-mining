class_name AbyssView
extends Control
## Lapisan layar untuk ABYSS: urat merah di tepi layar menurut tahap Instability, tantangan kendali, penglihatan Predator Sense, dan layar menggelap.

const VEINS := preload("res://assets/ui/urat.png")
const STAGE_KEYS := ["", "ui.tahap_1", "ui.tahap_2", "ui.tahap_3", "ui.tahap_4"]
const EDGE := 26.0

var _veins := 0.0
var _dark := 0.0
var _dark_goal := 0.0
var _dark_left := 0.0
var _want := ""
var _want_time := 1.0
var _want_left := 0.0
var _banner: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	show_behind_parent = true
	_banner = UiKit.outlined(UiKit.label("", 16, Color("ff6a5a")), 6)
	_banner.set_anchors_and_offsets_preset(PRESET_CENTER)
	_banner.grow_horizontal = GROW_DIRECTION_BOTH
	_banner.grow_vertical = GROW_DIRECTION_BOTH
	_banner.offset_top = 46
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.modulate.a = 0.0
	add_child(_banner)
	Events.abyss_stage.connect(_on_stage)
	Events.abyss_challenge.connect(func(a: String, t: float) -> void:
		_want = a
		_want_time = maxf(t, 0.1)
		_want_left = t)
	Events.darken.connect(func(v: float, t: float) -> void:
		_dark_goal = v
		_dark_left = t)


func _on_stage(now: int, before: int) -> void:
	if not is_inside_tree() or now == 4:
		return
	if now > before:
		_say(tr(STAGE_KEYS[now]))
		Sound.play("abs_tahap", -2.0 + now)
		Settings.vibrate(60 * now, 0.5)
	elif now > 0:
		_say(tr("ui.mereda"))


func _say(text: String) -> void:
	_banner.text = text
	var t := _banner.create_tween()
	t.tween_property(_banner, "modulate:a", 1.0, 0.15)
	t.tween_interval(2.0)
	t.tween_property(_banner, "modulate:a", 0.0, 0.6)


func _process(delta: float) -> void:
	var p := Router.world.player if Router.world else null
	if p == null or p.abyss == null:
		return
	var goal := clampf((Game.instability - 18.0) / 82.0, 0.0, 1.0) * (1.0 if p.abyss.on else 0.55)
	if _want != "":
		goal = 1.0
		_want_left = maxf(_want_left - delta, 0.0)
	_veins = lerpf(_veins, goal, 1.0 - exp(-delta * 4.0))
	_dark_left -= delta
	if _dark_left <= 0.0:
		_dark_goal = 0.0
	_dark = move_toward(_dark, _dark_goal, delta * (2.6 if _dark_goal > _dark else 0.9))
	if _veins > 0.01 or _dark > 0.0 or p.abyss.sense > 0.0 or _want != "" or visible_draw:
		queue_redraw()


var visible_draw := false  ## bingkai terakhir menggambar sesuatu, jadi perlu satu kali dibersihkan


func _draw() -> void:
	visible_draw = false
	var p := Router.world.player if Router.world else null
	if p == null or p.abyss == null:
		return
	var now := Time.get_ticks_msec() * 0.001
	var full := Rect2(Vector2.ZERO, size)
	if _dark > 0.0:
		draw_rect(full, Color(0.04, 0.0, 0.02, _dark))
		visible_draw = true
	if p.abyss.sense > 0.0:
		draw_rect(full, Color(0.35, 0.02, 0.06, 0.16 * minf(p.abyss.sense, 1.0)))
		_draw_sense(p, minf(p.abyss.sense, 1.0))
		visible_draw = true
	if _veins > 0.01:
		var beat := 0.86 + 0.14 * sin(now * (2.0 + 5.0 * _veins)) * float(Settings.value("flash"))
		draw_texture_rect(VEINS, full.grow(18.0 * (1.0 - _veins)), false, Color(1, 1, 1, _veins * beat))
		visible_draw = true
	if _want != "":
		_draw_challenge(now)
		visible_draw = true


## Predator Sense: letak musuh menembus dinding, arah tujuannya, dan bekas jalannya.
func _draw_sense(p: Player, a: float) -> void:
	var hud: Hud = get_parent()
	for id: String in Router.world.robots.active:
		var r: Robot = Router.world.robots.active[id]
		if r.dead or not r.visible:
			continue
		var c := Color("ff4a40") if r.hunting() else Color("d9a0ff")
		var s := hud.to_screen(r.global_position + Vector2(0, -14))
		var d := r.global_position.distance_to(p.global_position)
		if d > 760.0:
			continue
		var fade := a * clampf(1.2 - d / 760.0, 0.25, 1.0)
		if Rect2(Vector2.ZERO, size).grow(-EDGE).has_point(s):
			draw_circle(s, 13.0, Color(c, 0.18 * fade))
			draw_arc(s, 13.0, 0.0, TAU, 20, Color(c, fade), 1.5)
			draw_circle(s + Vector2(-3, -1), 1.6, Color(c, fade))
			draw_circle(s + Vector2(3, -1), 1.6, Color(c, fade))
			var from := s
			for i in mini(r.path.size(), 6):
				var q := hud.to_screen(r.path[i])
				draw_dashed_line(from, q, Color(c, fade * 0.6), 1.5, 5.0)
				from = q
		else:
			var at := s.clamp(Vector2(EDGE, EDGE), size - Vector2(EDGE, EDGE))
			var v := (s - size / 2.0).normalized()
			draw_colored_polygon(PackedVector2Array([at + v * 9.0, at + v.orthogonal() * 6.0, at - v.orthogonal() * 6.0]), Color(c, fade))


func _draw_challenge(now: float) -> void:
	var c := size / 2.0 + Vector2(0, -34)
	var k := clampf(_want_left / _want_time, 0.0, 1.0)
	var pulse := 1.0 + 0.06 * sin(now * 18.0)
	draw_circle(c, 31.0, Color(0.05, 0.02, 0.05, 0.82))
	draw_arc(c, 31.0 * pulse, -PI / 2.0, -PI / 2.0 + TAU * k, 40, Color("ff4a40"), 4.0)
	var t := DB.ui_icon(StringName({"attack": "b_sabet", "dodge": "b_rift", "interact": "b_aksi"}[_want]))
	var s := t.get_size() * 0.9
	draw_texture_rect(t, Rect2(c - s / 2.0, s), false)
	var f := get_theme_default_font()
	var text := tr("ui.lawan") + ("" if Settings.touch_visible() else "  [%s]" % Settings.key_name(_want))
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(14)).x
	draw_string_outline(f, c + Vector2(-w / 2.0, -40), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(14), 6, UiKit.INK)
	draw_string(f, c + Vector2(-w / 2.0, -40), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(14), Color("ffd0b8"))
