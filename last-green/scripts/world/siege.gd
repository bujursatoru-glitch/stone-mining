class_name Siege
extends Node2D
## Serangan ke rumah aman (Mimpi Buruk dan Kepunahan). Musuh datang bergelombang ke pintu Laundry; pintu punya ketahanan.
## Malam rumah jatuh (Bab 3) memakai gelombang yang sama, tetapi pertahanannya tidak bisa dimenangkan: mereka datang dari bawah.
## Dimulai saat pemain keluar rumah setelah beristirahat. Gagal bukan akhir permainan: pintunya rusak dan harus diperbaiki.

const WAVES := [["crawler", "crawler", "sporeling"], ["hound", "hound", "sporeling", "sporeling"], ["bulwark", "crawler", "crawler", "weaver"]]

const LAST_NIGHT := [["crawler", "crawler", "sporeling"], ["glassback", "hound", "sporeling"]]

const LATE := 50.0  ## satu gelombang tidak boleh menahan cerita lebih lama dari ini, walau ada musuh yang tersangkut

var story := false
var _since := 0.0
var _stir := 0.0
var hp := 100.0
var hp_max := 100.0
var wave := -1
var _wait := 0.0
var _on := false
var _nag := 0.0


static func due() -> bool:
	return Game.difficulty >= Game.Difficulty.NIGHTMARE and Game.flag("bab2_tamat") and not Game.flag("pintu_rusak") and not Game.flag("rumah_jatuh") and not Game.flag("malam_bersama")


static func last_night() -> bool:
	return Game.flag("malam_bersama") and not Game.flag("rumah_jatuh")


func _ready() -> void:
	z_index = 6
	visible = false


func _physics_process(delta: float) -> void:
	var w := Router.world
	if w == null or w.player == null:
		return
	if not _on:
		if (last_night() or (Game.flag("serangan") and due() and not w.in_danger())) and not w.ui.dialogue.active and w.player.global_position.distance_to(global_position) < 220.0:
			_begin()
		return
	queue_redraw()
	var near := 0
	var alive := 0
	_since += delta
	_stir -= delta
	for id: String in w.robots.active:
		if id.begins_with("bala:rumah"):
			var r: Robot = w.robots.active[id]
			if r.dead:
				continue
			alive += 1
			if r.global_position.distance_to(global_position) < 86.0:
				near += 1
			elif _stir <= 0.0 and _since > 10.0 and not r.hunting():  # yang kehilangan arah dipanggil lagi ke pintu
				r.change("investigate", {"at": global_position + Vector2(randf_range(-40, 40), 30), "heard": true})
	if _stir <= 0.0:
		_stir = 6.0
	hp = maxf(hp - near * 3.6 * delta, 0.0)
	_nag -= delta
	if near > 0 and _nag <= 0.0:
		_nag = 1.1
		Sound.play_at("tangkis", global_position, -2.0)
		Fx.spawn("dust", global_position + Vector2(randf_range(-16, 16), 0))
	if hp <= 0.0:
		_end(false)
	elif alive == 0 or _since > LATE:
		_wait -= delta
		if _wait <= 0.0:
			if wave + 1 >= waves().size():
				_end(true)
			else:
				_send()
	if _on and (w.player.global_position.distance_to(global_position) > 900.0 or Game.health <= 0.0):
		_end(false)


func waves() -> Array:
	return LAST_NIGHT if story else WAVES


func _begin() -> void:
	_on = true
	story = last_night()
	visible = true
	hp_max = 170.0 if Game.flag("rumah_barikade") else 100.0
	hp = hp_max
	wave = -1
	_wait = 2.5
	_since = 0.0
	if not story:
		Game.set_flag(&"serangan_1")
	Events.toast.emit(tr("ui.serangan_mulai"), &"i_petir")
	Sound.play("sirene")


func _send() -> void:
	wave += 1
	_since = 0.0
	_wait = 4.0
	var w := Router.world
	Events.toast.emit(tr("ui.gelombang") % [wave + 1, waves().size()], &"i_tengkorak")
	var i := 0
	for kind: String in waves()[wave]:
		var at := w.director.spot(global_position)
		if at.is_finite():
			var r := w.robots.summon(kind, at, "bala:rumah:%d:%d" % [wave, i])
			r.senses.awareness = 0.4
			r.change("investigate", {"at": global_position + Vector2(randf_range(-40, 40), 30), "heard": true})
		i += 1


func _end(won: bool) -> void:
	_on = false
	visible = false
	Game.set_flag(&"serangan", false)
	if story:
		if won or hp <= 0.0:
			Router.world.talk("rumah_jatuh")
		return
	if won:
		Game.set_flag(&"serangan_ditahan")
		Game.gain_xp(80)
		Game.give(&"besi", 3, false, true)
		Events.toast.emit(tr("ui.serangan_menang"), &"i_perisai")
		Sound.play("misi_selesai")
	else:
		Game.set_flag(&"pintu_rusak")
		Events.toast.emit(tr("ui.serangan_kalah"), &"i_kunci")
		Sound.play("ui_gagal")


func _draw() -> void:
	draw_rect(Rect2(-31, -74, 62, 7), Color(0.05, 0.06, 0.1, 0.85))
	draw_rect(Rect2(-29, -72, 58.0 * hp / hp_max, 3), Color(0.98, 0.72, 0.3) if hp > hp_max * 0.35 else Color(0.95, 0.3, 0.28))
