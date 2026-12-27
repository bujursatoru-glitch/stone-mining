class_name GameUI
extends CanvasLayer
## Mengatur semua lapisan antarmuka di dalam permainan dan kapan dunia dijeda.

var hud: Hud
var touch: TouchControls
var dialogue: DialogueBox
var menu: MenuScreen
var overlay: Control  ## layar tunggal yang sedang terbuka (catatan, istirahat, kalah, akhir bab)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hud = Hud.new()
	touch = TouchControls.new()
	dialogue = DialogueBox.new()
	menu = MenuScreen.new()
	for c: Control in [hud, touch, dialogue, menu]:
		add_child(c)
	add_child(PerfView.new())
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	touch.tapped.connect(_on_tap)
	menu.closed.connect(_sync)
	dialogue.finished.connect(func(_id: String) -> void: _sync())
	Events.open_screen.connect(open)
	Events.player_died.connect(_on_died)
	_sync()


func _on_tap(id: String) -> void:
	match id:
		"pause": menu.open("system")
		"map": menu.open("map")
		"bag": menu.open("bag")
		"quick_1", "quick_2", "quick_3": Router.world.player.use_quick(int(id.right(1)) - 1)
		_: Router.world.player.press(id)
	_sync()


func _unhandled_input(event: InputEvent) -> void:
	if Router.busy or is_blocked():
		return
	for pair: Array in [["pause", "system"], ["bag", "bag"], ["map", "map"]]:
		if event.is_action_pressed(pair[0]):
			menu.open(pair[1])
			get_viewport().set_input_as_handled()
			_sync()
			return


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_node_ready():
		if menu.visible:
			menu.close()
		elif not is_blocked():
			menu.open("system")
			_sync()
	elif what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready() and not is_blocked():
		menu.open("system")
		_sync()


func is_blocked() -> bool:
	return dialogue.active or menu.visible or is_instance_valid(overlay)


func start_dialogue(id: String, from := -1) -> void:
	if not dialogue.active:
		dialogue.start(id, from)
	_sync()


func open(screen: StringName, arg: Variant = null) -> void:
	if not is_inside_tree():
		return
	match screen:
		&"craft":
			menu.open("craft", arg)
		&"note":
			_show(NoteView.new(str(arg)))
		&"rest":
			_show(RestView.new(true))
		&"save":
			_show(RestView.new(false))
		&"chapter_end":
			_show(ChapterEnd.new(str(arg) if arg else "bab1"))
		&"home":
			_show(HomeView.new())
		&"ending":
			_show(EndingView.new())
	_sync()


func _show(c: Control) -> void:
	if is_instance_valid(overlay):
		overlay.queue_free()
	overlay = c
	add_child(c)
	c.tree_exited.connect(func() -> void:
		if overlay == c:
			overlay = null
		if is_inside_tree():
			_sync())


func _on_died() -> void:
	if not is_inside_tree():
		return
	await get_tree().create_timer(1.9, true).timeout
	if Router.world and Game.health <= 0.0:
		_show(GameOver.new())
		_sync()


## Dunia dijeda selama ada layar terbuka; kontrol pemain mati selama dialog.
func _sync() -> void:
	if not is_inside_tree():
		return
	var blocked := is_blocked()
	touch.enabled = not blocked
	hud.visible = not dialogue.active and not menu.visible
	get_tree().paused = blocked
