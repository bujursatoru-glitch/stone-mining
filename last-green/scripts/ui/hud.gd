class_name Hud
extends Control
## Tampilan saat bermain: kondisi pemain, tujuan misi, petunjuk aksi, penanda arah, pesan singkat, dan bar bos.

const BAR_W := 92.0

const GOAL := preload("res://assets/ui/panel/penanda.png")
const GOAL_ARROW := preload("res://assets/ui/panel/penanda_arah.png")

var _health: TextureProgressBar
var _stamina: TextureProgressBar
var _needs: Dictionary = {}
var _effects: Label
var _quest_box: VBoxContainer
var _toasts: VBoxContainer
var _prompt: PanelContainer
var _prompt_label: Label
var _place: Label
var _boss_box: VBoxContainer
var _boss_bar: TextureProgressBar
var _boss_name: Label
var _flash: ColorRect
var _vignette := 0.0
var _goal := Vector2.INF
var _status_box: Control
var _back := StyleBoxFlat.new()
var _goal_t := 0.0
var _noise: NoiseMeter
var _spore: HBoxContainer
var _sky: TextureRect
var _recent: Dictionary = {}
var _abyss_row: HBoxContainer
var _stage: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_back.bg_color = Color(UiKit.INK, 0.5)
	_back.set_corner_radius_all(4)
	_back.anti_aliasing = false
	_flash = ColorRect.new()
	_flash.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_flash.mouse_filter = MOUSE_FILTER_IGNORE
	_flash.color = Color(0, 0, 0, 0)
	add_child(_flash)
	add_child(AbyssView.new())
	_build_status()
	_build_quest()
	_build_misc()
	Events.toast.connect(_toast)
	Events.item_gained.connect(_item_toast)
	Events.quest_started.connect(func(id: StringName) -> void: _quest_banner("ui.misi_baru", id, "misi_baru"))
	Events.quest_lost.connect(func(id: StringName) -> void: Events.toast.emit(tr("ui.misi_hilang") % tr("misi." + id), &"i_misi"))
	Events.quest_completed.connect(func(id: StringName) -> void: _quest_banner("ui.misi_tamat", id, "misi_selesai"))
	Events.quest_advanced.connect(func(_id: StringName) -> void:
		Sound.play("misi_maju", -4.0)
		refresh_quest())
	Events.inventory_changed.connect(refresh_quest)
	Events.level_ready.connect(func(l: Level) -> void: show_place(l.title_key))
	Events.boss_started.connect(func(b: Node2D) -> void:
		_boss_box.visible = true
		_boss_bar.value = 100.0
		_boss_name.text = tr(b.get("title_key")))
	Events.boss_health.connect(_boss_changed)
	Events.boss_ended.connect(func(_v: bool) -> void: _boss_box.visible = false)
	Events.flash.connect(_do_flash)
	Events.settings_changed.connect(refresh_quest)
	refresh_quest()


func _bar(fill: String, w: float, h := 10.0) -> TextureProgressBar:
	var b := TextureProgressBar.new()
	b.texture_under = load(UiKit.PANEL % "bar")
	b.texture_progress = load(UiKit.PANEL % ("isi_" + fill))
	b.nine_patch_stretch = true
	b.stretch_margin_left = 4
	b.stretch_margin_right = 4
	b.stretch_margin_top = 3
	b.stretch_margin_bottom = 3
	b.texture_progress_offset = Vector2(2, 2)
	b.custom_minimum_size = Vector2(w, h)
	b.max_value = 100.0
	b.step = 0.1
	b.mouse_filter = MOUSE_FILTER_IGNORE
	return b


func _build_status() -> void:
	var m := UiKit.safe_margins(self)
	var v := UiKit.vbox(2)
	v.position = Vector2(m.x + 2, m.y + 1)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(v)
	_status_box = v
	for row: Array in [["i_hati", "merah", 0], ["i_petir", "hijau", 1]]:
		var h := UiKit.hbox(3)
		h.add_child(UiKit.icon(DB.ui_icon(row[0]), 16))
		var b := StatusBar.new(row[1], BAR_W)
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(b)
		v.add_child(h)
		_needs[row[1]] = b
	_abyss_row = UiKit.hbox(3)
	_abyss_row.add_child(UiKit.icon(DB.ui_icon(&"i_abyss"), 16))
	for row: Array in [["tenaga", Color("ff5a50"), 44.0], ["retak", Color("b98ae0"), 44.0]]:
		if row[0] == "retak":
			_abyss_row.add_child(UiKit.icon(DB.ui_icon(&"i_retak"), 14))
		var b := StatusBar.new("putih", row[2] - 14.0 if row[0] == "retak" else row[2], row[1])
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		_abyss_row.add_child(b)
		_needs[row[0]] = b
	_stage = UiKit.outlined(UiKit.label("", 10, Color("ff8a7a")))
	_abyss_row.add_child(_stage)
	v.add_child(_abyss_row)
	var n := UiKit.hbox(4)
	v.add_child(n)
	for row: Array in [["i_makan", "jingga"], ["i_air", "biru"], ["i_lelah", "putih"]]:
		n.add_child(UiKit.icon(DB.ui_icon(row[0]), 14))
		var b := StatusBar.new(row[1], 22.0)
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		n.add_child(b)
		_needs[row[1]] = b
	var x := UiKit.hbox(4)
	v.add_child(x)
	x.add_child(UiKit.icon(DB.ui_icon(&"i_suara"), 14))
	_noise = NoiseMeter.new()
	_noise.size_flags_vertical = SIZE_SHRINK_CENTER
	x.add_child(_noise)
	_spore = UiKit.hbox(4)
	_spore.add_child(UiKit.icon(DB.ui_icon(&"i_spora"), 14))
	var sb := StatusBar.new("putih", 34.0, Color("c78cff"))
	sb.size_flags_vertical = SIZE_SHRINK_CENTER
	_spore.add_child(sb)
	_needs["spora"] = sb
	x.add_child(_spore)
	_sky = UiKit.icon(DB.ui_icon(&"i_awan"), 14)
	x.add_child(_sky)
	_effects = UiKit.outlined(UiKit.label("", 10, UiKit.GREEN))
	v.add_child(_effects)


func _build_quest() -> void:
	_quest_box = UiKit.vbox(0)
	_quest_box.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	_quest_box.grow_horizontal = GROW_DIRECTION_BEGIN
	var m := UiKit.safe_margins(self)
	_quest_box.offset_right = -m.z - 4
	_quest_box.offset_top = m.y + 40
	_quest_box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_quest_box)


func _build_misc() -> void:
	_toasts = UiKit.vbox(2)
	_toasts.set_anchors_and_offsets_preset(PRESET_CENTER_LEFT)
	_toasts.offset_left = UiKit.safe_margins(self).x + 4
	_toasts.offset_top = -90
	_toasts.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_toasts)
	_prompt = UiKit.box("panel_tipis")
	_prompt.mouse_filter = MOUSE_FILTER_IGNORE
	_prompt.visible = false
	_prompt_label = UiKit.label("", 11)
	_prompt.add_child(_prompt_label)
	add_child(_prompt)
	_place = UiKit.outlined(UiKit.label("", 22, UiKit.CREAM), 6)
	_place.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_place.grow_horizontal = GROW_DIRECTION_BOTH
	_place.offset_top = 92
	_place.modulate.a = 0.0
	add_child(_place)
	_boss_box = UiKit.vbox(1)
	_boss_box.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	_boss_box.grow_horizontal = GROW_DIRECTION_BOTH
	_boss_box.offset_top = 10
	_boss_box.visible = false
	_boss_box.mouse_filter = MOUSE_FILTER_IGNORE
	_boss_name = UiKit.outlined(UiKit.label(tr("ui.b07"), 13, UiKit.CREAM))
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_name)
	_boss_bar = _bar("merah", 230.0, 12.0)
	_boss_box.add_child(_boss_bar)
	add_child(_boss_box)
	var hint := HintBox.new()
	hint.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	hint.grow_horizontal = GROW_DIRECTION_BOTH
	hint.offset_top = 40
	add_child(hint)


# ---------------------------------------------------------------- isi
func _process(delta: float) -> void:
	(_needs["merah"] as StatusBar).put(Game.health, Game.HP_MAX)
	(_needs["hijau"] as StatusBar).put(Game.stamina, Game.STAMINA_MAX, Game.stamina_cap())
	(_needs["jingga"] as StatusBar).put(Game.hunger, 100.0)
	(_needs["biru"] as StatusBar).put(Game.thirst, 100.0)
	(_needs["putih"] as StatusBar).put(100.0 - Game.tired, 100.0)
	_noise.put(Game.noise)
	_abyss_row.visible = Game.has_abyss()
	if _abyss_row.visible:
		(_needs["tenaga"] as StatusBar).put(Game.energy, Game.ENERGY_MAX)
		(_needs["retak"] as StatusBar).put(Game.instability, 100.0)
		var st := Game.stage()
		_stage.text = "" if st == 0 else ["", "Resonance", "Hunger", "Override", "Blackout"][st]
	_spore.visible = Game.exposure > 0.5
	if _spore.visible:
		(_needs["spora"] as StatusBar).put(Game.exposure, 100.0)
	_sky.visible = Weather.now() != Weather.Kind.CLEAR
	var parts := PackedStringArray()
	for e: String in Game.effects:
		parts.append("%s %ds" % [tr("ui.efek_" + e), int(Game.effects[e])])
	_effects.text = "  ".join(parts)
	_flash.color.a = maxf(_flash.color.a - delta * 1.6, 0.0)
	_goal_t -= delta
	if _goal_t <= 0.0 and Router.world:
		_goal_t = 0.25
		_goal = Router.world.goal_point() if Settings.value("quest_marker") and Router.world.boss == null else Vector2.INF
	_place_prompt()
	queue_redraw()


func to_screen(world_pos: Vector2) -> Vector2:
	var cam := Router.world.camera
	return world_pos - cam.get_screen_center_position() + size / 2.0


func _place_prompt() -> void:
	var p := Router.world.player if Router.world else null
	var t: Interactable = p.target if p and is_instance_valid(p.target) else null
	_prompt.visible = t != null and p.control
	if not _prompt.visible:
		return
	var key := "" if Settings.touch_visible() else "[%s] " % Settings.key_name("interact")
	_prompt_label.text = key + t.prompt_text()
	_prompt.reset_size()
	var at := to_screen(t.label_point()) - Vector2(_prompt.size.x / 2.0, _prompt.size.y)
	_prompt.position = at.clamp(Vector2(4, 4), size - _prompt.size - Vector2(4, 4)).round()


func _draw() -> void:
	if Router.world == null or Router.world.player == null:
		return
	# Alas gelap tipis supaya status dan misi tetap terbaca di atas latar yang ramai.
	for c: Control in [_status_box, _quest_box]:
		if c.visible and c.get_child_count() > 0:
			draw_style_box(_back, c.get_rect().grow_individual(4, 2, 4, 3))
	if Game.health < 30.0:
		var a := (1.0 - Game.health / 30.0) * (0.28 + 0.10 * sin(Time.get_ticks_msec() * 0.005))
		for i in 4:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-i * 5.0), Color(0.8, 0.12, 0.18, a * (1.0 - i * 0.24)), false, 5.0)
	if not _goal.is_finite():
		return
	var s := to_screen(_goal - Vector2(0, 46))
	var frame := Rect2(Vector2(26, 60), size - Vector2(52, 120))
	var bob := Vector2(0, roundf(sin(Time.get_ticks_msec() * 0.005) * 2.0))
	if frame.has_point(s):
		var tex := GOAL
		if Router.world.player.global_position.distance_to(_goal) > 36.0:
			draw_texture(tex, (s - tex.get_size() / 2.0).round() + bob)
	else:
		var c := size / 2.0
		var dir := (s - c).normalized()
		var k := minf(frame.size.x / 2.0 / maxf(absf(dir.x), 0.001), frame.size.y / 2.0 / maxf(absf(dir.y), 0.001))
		var at := c + dir * k
		for box: Control in [_quest_box, _status_box]:  # jangan menutupi teks misi dan status
			if box.visible and box.get_rect().grow(12.0).has_point(at):
				at.y = box.get_rect().end.y + 16.0
		draw_set_transform(at, dir.angle())
		draw_texture(GOAL_ARROW, Vector2(-8, -8))
		draw_set_transform(Vector2.ZERO)
		var m := int(Router.world.player.global_position.distance_to(_goal) / 32.0)
		draw_string_outline(get_theme_default_font(), at + Vector2(-8, 18), "%dm" % m, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(9), 4, UiKit.INK)
		draw_string(get_theme_default_font(), at + Vector2(-8, 18), "%dm" % m, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.fs(9), UiKit.CREAM)


func refresh_quest() -> void:
	if not is_inside_tree():
		return
	UiKit.clear(_quest_box)
	var id := Game.quests.tracked
	if id == &"" or not Game.quests.active.has(id):
		return
	var title := UiKit.outlined(UiKit.label(tr("misi.%s" % id), 11, UiKit.AMBER))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_quest_box.add_child(title)
	var st := Game.quests.step(id)
	var l := UiKit.outlined(UiKit.label(tr("misi.%s.%s" % [id, st.get("id", "")]), 11))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(178, 0)
	_quest_box.add_child(l)
	for row: Array in Game.quests.progress(id):
		var ok: bool = row[1] >= row[2]
		var key := "item.%s" % row[0] if DB.item(StringName(str(row[0]))) else str(row[0])
		var p := UiKit.outlined(UiKit.label("%s %d/%d" % [tr(key), row[1], row[2]], 10, UiKit.GREEN if ok else UiKit.DIM))
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_quest_box.add_child(p)


func _toast(text: String, icon: StringName) -> void:
	if not is_inside_tree():
		return
	if text == "" or Time.get_ticks_msec() - int(_recent.get(text, -5000)) < 1600:
		return
	_recent[text] = Time.get_ticks_msec()
	_push_toast(text, DB.ui_icon(icon) if icon != &"" else null)


func _item_toast(id: StringName, amount: int) -> void:
	if not is_inside_tree():
		return
	_push_toast("%s +%d" % [DB.item(id).display_name(), amount], DB.item(id).icon, UiKit.GREEN)


func _push_toast(text: String, tex: Texture2D, color := UiKit.CREAM) -> void:
	while _toasts.get_child_count() >= 6:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	var b := UiKit.box("panel_tipis")
	b.mouse_filter = MOUSE_FILTER_IGNORE
	b.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var h := UiKit.hbox(5)
	if tex:
		h.add_child(UiKit.icon(tex, 16))
	h.add_child(UiKit.label(text, 11, color))
	b.add_child(h)
	b.modulate.a = 0.0
	_toasts.add_child(b)
	var t := b.create_tween()
	t.tween_property(b, "modulate:a", 1.0, 0.12)
	t.tween_interval(2.3)
	t.tween_property(b, "modulate:a", 0.0, 0.4)
	t.tween_callback(b.queue_free)


func _quest_banner(kind: String, id: StringName, sfx: String) -> void:
	if not is_inside_tree():
		return
	Sound.play(sfx, -2.0)
	_push_toast("%s: %s" % [tr(kind), tr("misi.%s" % id)], DB.ui_icon(&"i_misi"), UiKit.AMBER)
	refresh_quest()


func show_place(key: String) -> void:
	if not is_inside_tree():
		return
	if key == "":
		return
	_place.text = tr(key)
	var t := _place.create_tween()
	t.tween_property(_place, "modulate:a", 1.0, 0.5).set_delay(0.3)
	t.tween_interval(1.5)
	t.tween_property(_place, "modulate:a", 0.0, 0.7)


func _boss_changed(ratio: float, phase: int) -> void:
	if not is_inside_tree():
		return
	create_tween().tween_property(_boss_bar, "value", ratio * 100.0, 0.18)
	_boss_name.modulate = Color(1, 0.7, 0.62) if phase >= 2 else Color.WHITE


func _do_flash(c: Color) -> void:
	c.a *= float(Settings.value("flash"))
	_flash.color = c


class StatusBar extends Control:
	## Bar kecil yang digambar sendiri: murah, dan bisa menunjukkan batas maksimum yang sedang turun.
	var _fill: Texture2D
	var _v := 1.0
	var _cap := 1.0
	var _shown := 1.0
	var _back: Texture2D = load("res://assets/ui/panel/bar.png")

	var _tint := Color.WHITE

	func _init(color: String, width: float, tint := Color.WHITE) -> void:
		_tint = tint
		_fill = load("res://assets/ui/panel/isi_%s.png" % color)
		custom_minimum_size = Vector2(width, 9)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func put(v: float, top: float, cap := -1.0) -> void:
		_v = v / top
		_cap = 1.0 if cap < 0.0 else cap / top
		var was := _shown
		_shown = _v if _v > _shown else lerpf(_shown, _v, 0.12)
		if absf(was - _shown) > 0.0005 or absf(_shown - _v) > 0.0005:
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(0, 0, size.x, 9), Color("12141d"))
		draw_rect(Rect2(1, 1, size.x - 2, 7), Color("2a3940"))
		var w := size.x - 4.0
		draw_rect(Rect2(2, 2, w, 5), Color("0d1218"))
		if _cap < 1.0:
			draw_rect(Rect2(2 + w * _cap, 2, w * (1.0 - _cap), 5), Color("5a2a34"))
		if _shown > _v:
			draw_rect(Rect2(2, 2, w * _shown, 5), Color("f3ead2"))
		var low := _tint == Color.WHITE and _v < 0.22 and fmod(Time.get_ticks_msec() * 0.001, 0.6) < 0.3
		draw_texture_rect(_fill, Rect2(2, 2, roundf(w * _v), 5), false, Color(1.4, 1.2, 1.2) if low else _tint)
		if low:
			queue_redraw.call_deferred()


class NoiseMeter extends Control:
	## Seberapa berisik pemain barusan: lima batang, dari hening sampai terdengar satu blok.
	var _v := 0.0
	var _n := -1

	func _init() -> void:
		custom_minimum_size = Vector2(28, 10)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func put(v: float) -> void:
		_v = maxf(v, _v - 0.03)
		var n := ceili(_v * 5.0 - 0.05)
		if n != _n:
			_n = n
			queue_redraw()

	func _draw() -> void:
		for i in 5:
			var h := 3.0 + i * 1.6
			draw_rect(Rect2(i * 5.5, 10.0 - h - 1.0, 5, h + 1.0), Color("12141d"))
			var c := Color("2f3e46") if i >= _n else (Color("a8dc6a") if i < 2 else (Color("f0a93a") if i < 4 else Color("ff6a5a")))
			draw_rect(Rect2(i * 5.5 + 1.0, 10.0 - h, 3, h - 1.0), c)
