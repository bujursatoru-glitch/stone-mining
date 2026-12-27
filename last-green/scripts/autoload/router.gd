extends CanvasLayer
## Pindah layar dan pindah area, dengan transisi gelap. Juga pintu ke dunia yang sedang aktif.

const TITLE := "res://scenes/menus/title.tscn"
const GAME := "res://scenes/world/game.tscn"
const PROLOGUE := "res://scenes/dialogue/cutscene.tscn"

var world: GameWorld
var busy := false
var _fade: ColorRect


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade = ColorRect.new()
	_fade.color = Color(0.043, 0.047, 0.078, 0.0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func fade_out(time := 0.28) -> void:
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, time)
	await t.finished


func fade_in(time := 0.38) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", 0.0, time)
	await t.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _swap(scene: String) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	world = null
	get_tree().change_scene_to_file(scene)
	await get_tree().scene_changed


func to_title() -> void:
	if busy:
		return
	busy = true
	await fade_out()
	Game.running = false
	Sound.ambience("")
	Events.threat_changed.emit(0.0)
	await _swap(TITLE)
	busy = false
	fade_in()


func start_new(name_: String, difficulty: int) -> void:
	if busy:
		return
	busy = true
	await fade_out()
	Game.new_game(name_, difficulty)
	await _swap(PROLOGUE)
	busy = false
	fade_in()


func enter_game() -> void:
	if busy:
		return
	busy = true
	await fade_out()
	Sound.duck(false)
	await _swap(GAME)
	busy = false
	fade_in(0.6)


## `retry`: mencoba lagi setelah kalah; pemain mulai dengan badan bugar supaya tidak terjebak di simpanan yang lemah.
func load_slot(slot: int, retry := false) -> bool:
	if busy or SaveGame.peek(slot).is_empty():
		return false
	busy = true
	await fade_out()
	SaveGame.restore(slot)
	if retry:
		Game.recover()
	await _swap(GAME)
	busy = false
	fade_in(0.5)
	return true


## Pindah area di dalam permainan (pintu, tangga).
func go_level(id: String, at: String) -> void:
	if busy or world == null:
		return
	busy = true
	get_tree().paused = true
	await fade_out(0.2)
	Game.position = Vector2.INF
	Engine.time_scale = 1.0  # gerak lambat adegan bos tidak boleh terbawa ke area lain
	world.load_level(id, at)
	await get_tree().process_frame
	get_tree().paused = false
	busy = false
	SaveGame.request_autosave()
	fade_in(0.3)


func capture_player() -> void:
	if world and world.player and is_instance_valid(world.player):
		Game.position = world.safe_spot if world.safe_spot.is_finite() else world.player.global_position
		Game.facing = world.player.facing


func can_autosave() -> bool:
	return world != null and not busy and not world.in_danger() and Game.health > 0.0


func listener() -> Vector2:
	return world.player.global_position if world and world.player else Vector2.ZERO
