extends Node
## Ruang uji yang bisa dimainkan: buka tests/ruang_uji.tscn di editor lalu tekan F6.
## Panel kiri memanggil musuh, memulai bos, mengatur ABYSS dan Instability, serta menyalakan bagian cerita. Tidak ikut masuk APK.

const FLAGS := ["di_luar", "punya_abyss", "gerbang_terbuka", "b07_bertemu", "b07_kalah", "mira_bebas", "kenal_raka", "generator_nyala", "bab1_tamat", "punya_masker", "di_metro"]
const BOSSES := {"B-07": ["distrik", "rusun", ["gerbang_terbuka"], "b07_kalah"], "Mother Spore": ["metro", "terowongan", ["pompa_1", "pompa_2", "spora_bertemu"], "spora_kalah"],
	"Green Maw": ["rumah_kaca", "akar", ["di_taman", "kunci_kebun", "akar_terbakar", "maw_bertemu"], "maw_kalah"], "ABYSS Mirror": ["rumah_sakit", "arsip", ["benih_verdant", "masuk_rs", "tahu_sam", "mirror_bertemu"], "mirror_kalah"],
	"Iron Saint": ["helix", "aula", ["di_taman", "bab4_tamat", "relai_a", "relai_b", "saint_bertemu"], "saint_kalah"], "HELIX Avatar": ["inti", "ruang", ["bab4_tamat", "pintu_ditahan", "avatar_bertemu", "dengar_radio"], "avatar_kalah"],
	"The Last Host": ["reaktor", "ruang", ["avatar_kalah", "di_reaktor", "inang_bertemu"], "inang_kalah"]}
const STORY := {"Malam rumah jatuh": ["distrik", "laundry", ["bab2_tamat", "malam_bersama"]], "Laundry yang runtuh": ["laundry", "masuk", ["bab2_tamat", "malam_bersama", "rumah_jatuh", "pilih_raka"]],
	"Kamp setelahnya": ["taman", "kamp", ["bab2_tamat", "di_taman", "laras_selamat", "kenal_kamp", "malam_bersama", "rumah_jatuh", "pilih_raka"]], "Keputusan terakhir": ["reaktor", "ibu", ["avatar_kalah", "di_reaktor", "inang_kalah"]]}

var _box: VBoxContainer
var _god := false


func _ready() -> void:
	SaveGame.folder = "user://ruang_uji/"  # tidak menimpa simpanan pemain
	if get_tree().current_scene == self:
		get_tree().current_scene = null  # panel ini tetap hidup saat dunia berganti
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_box = UiKit.vbox(2)
	_box.position = Vector2(4, 118)
	layer.add_child(_box)
	_pick("Musuh", RobotAttack.KINDS, func(k: String) -> void:
		var w := Router.world
		w.robots.summon(k, w.level.grid._grid.get_point_position(w.level.grid.nearest_free(w.player.global_position + Vector2(130, 0))), "bala:uji:%d" % Time.get_ticks_usec()))
	_pick("Bos", BOSSES.keys(), func(k: String) -> void: _go(BOSSES[k][0], BOSSES[k][1], BOSSES[k][2], BOSSES[k][3]))
	_pick("Cerita", STORY.keys(), func(k: String) -> void: _go(STORY[k][0], STORY[k][1], STORY[k][2], ""))
	for row: Array in [["Tenaga penuh", func() -> void: Game.energy = Game.ENERGY_MAX], ["Instability +25", func() -> void: Game.destabilize(25.0)], ["Instability 0", func() -> void: Game.calm(100.0)],
			["Sembuh", func() -> void: Game.health = 100.0], ["Kebal: ganti", func() -> void: _god = not _god]]:
		var b := UiKit.button(row[0], row[1])
		b.custom_minimum_size = Vector2(110, 18)
		_box.add_child(b)
	_go.call_deferred("distrik", "rusun", [], "")


func _pick(title: String, list: Array, run: Callable) -> void:
	var o := OptionButton.new()
	o.add_theme_font_size_override("font_size", 11)
	o.custom_minimum_size = Vector2(110, 18)
	o.add_item(title)
	for k: String in list:
		o.add_item(k)
	o.item_selected.connect(func(i: int) -> void:
		if i > 0 and Router.world:
			run.call(o.get_item_text(i))
		o.select(0))
	_box.add_child(o)


func _go(level: String, mark: String, extra: Array, off: String) -> void:
	Game.new_game(Game.NAME, 1)
	for id: StringName in [&"tongkat_kejut", &"masker"]:
		Game.give(id)
	for f: String in FLAGS + extra:
		Game.flags[f] = true
	if off != "":
		Game.flags.erase(off)
	Game.level_id = level
	Game.marker = mark
	Router.world = null
	Game.running = true
	get_tree().change_scene_to_file("res://scenes/world/game.tscn")


func _process(_delta: float) -> void:
	if _god:
		Game.health = 100.0
