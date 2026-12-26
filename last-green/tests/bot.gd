extends RefCounted
## Pemain otomatis. Semua tindakan lewat peristiwa sentuh sungguhan: joystick, tombol aksi, dan tombol layar.
## Dipakai uji tamat (tanpa layar) dan uji rekam layar (tests/play.gd).

var t: SceneTree
var pick := 0  ## pilihan dialog yang diambil
var deaths := 0
var taps := 0
var shots := ""  ## folder tangkapan layar; kosong = tidak merekam
var fail := ""
var log_lines := PackedStringArray()
var _shot_n := 0
var _stick := false
var _tap_wait := 0
var _dodge_wait := 0.0
var _hp_low := 100.0

var world: GameWorld:
	get:
		return Router.world
var player: Player:
	get:
		return Router.world.player if Router.world else null
var ui: GameUI:
	get:
		return Router.world.ui if Router.world else null


func note(s: String) -> void:
	log_lines.append(s)
	print("   [%s] %s" % [UiKit.time_text(Game.play_time), s])


func frame() -> void:
	_tap_wait -= 1
	_dodge_wait -= 1.0 / 60.0
	_hp_low = minf(_hp_low, Game.health)
	await t.physics_frame


func frames(n: int) -> void:
	for i in n:
		await frame()


# ---------------------------------------------------------------- sentuhan
func _touch(index: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = t.root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)


func tap(at: Vector2, index := 0) -> void:
	taps += 1
	_touch(index, at, true)
	await frames(3)
	_touch(index, at, false)
	await frames(2)


func stick(v: Vector2) -> void:
	if ui == null:
		return
	var c := ui.touch.center("stick")
	if v == Vector2.ZERO:
		if _stick:
			_touch(3, c, false)
		_stick = false
		return
	if not _stick or not 3 in ui.touch._fingers:
		_touch(3, c, true)
		_stick = true
	var d := InputEventScreenDrag.new()
	d.index = 3
	d.position = t.root.get_final_transform() * (c + v.limit_length(1.0) * TouchControls.STICK_R)
	Input.parse_input_event(d)


func button(id: String) -> void:
	if _tap_wait > 0:
		return
	_tap_wait = 7
	taps += 1
	var c := ui.touch.center(id)
	_touch(1, c, true)
	_touch(1, c, false)


## Mengetuk tombol antarmuka yang tulisannya cocok.
func press(text_: String, last := false) -> bool:
	for i in 60:
		var all := t.root.find_children("*", "Button", true, false)
		if last:
			all.reverse()
		for n in all:
			var b := n as Button
			if b.is_visible_in_tree() and not b.disabled and b.text == text_:
				var p := b.get_parent()
				while p:
					if p is ScrollContainer:
						(p as ScrollContainer).ensure_control_visible(b)
						await frames(2)
						break
					p = p.get_parent()
				await tap(b.get_global_rect().get_center())
				return true
		await frame()
	fail = "tombol tidak ditemukan: " + text_
	return false


func snap(name_: String) -> void:
	if shots == "":
		return
	_shot_n += 1
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await t.process_frame
	await RenderingServer.frame_post_draw
	t.root.get_texture().get_image().save_png("%s/%02d_%s.png" % [shots, _shot_n, name_])
	RenderingServer.render_loop_enabled = false


# ---------------------------------------------------------------- layar yang menutupi permainan
## Menyelesaikan dialog, catatan, dan layar kalah. Mengembalikan true bila ada yang ditangani.
func settle() -> bool:
	if world == null or Router.busy:
		await frame()
		return true
	if Game.health <= 0.0 or ui.overlay is GameOver:
		stick(Vector2.ZERO)
		for i in 400:
			if ui.overlay is GameOver:
				break
			await frame()
		deaths += 1
		note("kalah ke-%d di %s" % [deaths, Game.level_id])
		await frames(30)
		await press(t.root.tr("ui.coba_lagi"))
		await frames(60)
		return true
	if ui.dialogue.active:
		stick(Vector2.ZERO)
		var id := ui.dialogue._id
		var asked := false
		while ui and ui.dialogue.active:
			if ui.dialogue._choosing:
				if not asked:
					await snap("pilihan_" + id)
				asked = true
				await frames(8)
				var list := ui.dialogue._choices.get_children().filter(func(c: Node) -> bool: return not c.is_queued_for_deletion())
				await tap((list[mini(pick, list.size() - 1)] as Control).get_global_rect().get_center())
			else:
				if shots != "" and not asked and ui.dialogue._i == 1:
					await frames(60)
					await snap("dialog_" + id)
				await tap(Vector2(320, 320))
			await frames(4)
		note("dialog %s" % id)
		return true
	if ui.overlay is NoteView:
		await snap("catatan")
		await press(t.root.tr("ui.tutup"))
		await frames(4)
		return true
	return false


# ---------------------------------------------------------------- bergerak dan bertarung
func threat() -> Robot:
	var best: Robot = null
	var best_d := 130.0
	for r: Robot in world.robots.active.values():
		if r.dead or not r.hunting():
			continue
		var d := r.global_position.distance_to(player.global_position)
		if d < best_d and world.level.grid.clear_line(player.global_position, r.global_position):
			best_d = d
			best = r
	return best


func _fight(r: Robot) -> void:
	var to := r.global_position - player.global_position
	var d := to.length()
	if r.state_name() == "attack" and d < 60.0 and _dodge_wait <= 0.0 and Game.stamina > 40.0:
		stick(to.normalized().rotated(PI * 0.6))
		await frame()
		button("dodge")
		_dodge_wait = 1.1
	elif d > 30.0:
		stick(to.normalized())
	else:
		stick(to.normalized() * 0.4)
		button("attack")


func _heal() -> void:
	if Game.health > 48.0 or not player.state_name() in ["idle", "move"]:
		return
	for id: StringName in [&"perban", &"obat"]:
		if Game.bag.count(id) > 0 and not (Game.quests.active.has(&"s_obat") and Game.bag.count(id) <= 1):
			player.use_item(id)
			return


func _eat() -> void:
	if not player.state_name() in ["idle", "move"]:
		return
	if Game.hunger < 30.0:
		for id: StringName in [&"sarden", &"biskuit", &"sup_hangat"]:
			if Game.bag.count(id) > 0:
				player.use_item(id)
				return
	if Game.thirst < 30.0:
		for id: StringName in [&"air_bersih", &"teh_herbal", &"air_kotor"]:
			if Game.bag.count(id) > 0:
				player.use_item(id)
				return


## Berjalan ke titik lewat peta jalan. Berhenti bila sudah dekat, pindah area, atau syarat berhenti terpenuhi.
func walk(goal: Vector2, near := 10.0, limit := 60.0, stop := Callable()) -> bool:
	var route := PackedVector2Array()
	var lid := Game.level_id
	var again := 0.0
	var still := 0.0
	var last := player.global_position
	while limit > 0.0:
		if await settle():
			if world == null or Game.level_id != lid:
				return Game.level_id != lid
			again = 0.0
			continue
		if Game.level_id != lid or (stop.is_valid() and stop.call()):
			stick(Vector2.ZERO)
			return true
		var at := player.global_position
		if at.distance_to(goal) <= near:
			stick(Vector2.ZERO)
			return true
		_heal()
		_eat()
		var foe := threat()
		if foe and Game.weapon != &"":
			await _fight(foe)
			again = 0.0
		else:
			again -= 1.0 / 60.0
			if again <= 0.0 or route.is_empty():
				again = 0.5
				route = world.level.grid.path(at, goal)
			while route.size() > 1 and at.distance_to(route[0]) < 9.0:
				route.remove_at(0)
			var aim := route[0] if route.size() > 1 else goal
			if route.size() > 2 and world.level.grid.clear_line(at, route[1]):
				aim = route[1]
			stick((aim - at).normalized() if at.distance_to(aim) > 12.0 else (aim - at).normalized() * 0.55)
		still = still + 1.0 / 60.0 if at.distance_to(last) < 0.35 else maxf(still - 0.05, 0.0)
		last = at
		if still > 1.2:
			still = 0.0
			stick(Vector2.from_angle(randf() * TAU))
			await frames(14)
		limit -= 1.0 / 60.0
		await frame()
	stick(Vector2.ZERO)
	return false


## Mendatangi benda, menghadapnya, lalu menekan tombol aksi.
func use(n: Interactable) -> bool:
	if n == null:
		fail = "benda tidak ada"
		return false
	var lid := Game.level_id
	var reach: Vector2 = (n._shape.shape as RectangleShape2D).size / 2.0
	var spots: Array[Vector2] = []
	for i in 16:
		var q := n.focus_point() + Vector2.from_angle(PI / 2.0 + i * TAU / 16.0) * (reach + Vector2(4, 4))
		if world.level.grid.is_free(q):
			spots.append(q)
	var from := player.global_position
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(from) < b.distance_squared_to(from))
	for q in spots.slice(0, 7):
		var got := func() -> bool: return is_instance_valid(n) and player.target == n
		await walk(q, 6.0, 40.0, got)
		if Game.level_id != lid or not is_instance_valid(n):
			return true
		for i in 14:
			if got.call():
				break
			stick((n.focus_point() - player.global_position).normalized() * 0.35)
			await frame()
		stick(Vector2.ZERO)
		await frames(4)
		if not got.call():
			continue
		for tries in 4:
			_tap_wait = 0
			button("interact")
			for i in 70:
				await frame()
				if world == null or Game.level_id != lid or Router.busy or not is_instance_valid(n) or ui.is_blocked():
					break
				if i > 6 and player.state_name() in ["idle", "move"]:
					break
			if world and player.state_name() != "hurt":
				break
		while await settle():
			pass
		return true
	fail = "tidak bisa memakai %s di %s (pemain %s, benda %s, titik %d, sasaran %s, bisa %s)" % [n.name, lid, player.global_position, n.focus_point(), spots.size(), player.target, n.can_interact()]
	return false


# ---------------------------------------------------------------- perjalanan antar-area
func things(kind: String) -> Array:
	return world.level.find_children("*", kind, true, false)


func by_uid(uid: String) -> Interactable:
	for n in things("Interactable"):
		if n.uid == uid:
			return n
	return null


func goto_level(id: String) -> bool:
	for hop in 4:
		if Game.level_id == id:
			return true
		var door: Doorway = null
		for d: Doorway in things("Doorway"):
			if d.to_level == id or (door == null and d.to_level == "distrik"):
				door = d
				if d.to_level == id:
					break
		var before := Game.level_id
		if not await use(door):
			note(fail)
			return false
		for i in 240:
			if Game.level_id != before and not Router.busy:
				break
			await frame()
		while await settle():
			pass
	fail = "tidak sampai ke " + id
	return Game.level_id == id


func loot_nearest(limit_d := INF) -> bool:
	var best: LootContainer = null
	var best_d := limit_d
	for c: LootContainer in things("LootContainer"):
		if c.can_interact() and (not c.is_done() or Game.bag.slots.size() < Game.bag.capacity) and not c.has_meta("gagal"):
			var route := world.level.grid.path(player.global_position, c.focus_point())
			var d := 0.0
			for i in range(1, route.size()):
				d += route[i - 1].distance_to(route[i])
			if route.size() > 0 and d < best_d:
				best_d = d
				best = c
	if best == null:
		return false
	if not await use(best):
		best.set_meta("gagal", true)
		note("lewati wadah %s: %s" % [best.uid, fail])
		fail = ""
	return true


## Mengumpulkan bahan: area yang disarankan dulu, lalu jalanan, lalu interior lain.
func gather(done: Callable, first := "") -> bool:
	for area: String in [first, "distrik", "bengkel", "rumah2", "minimarket", "apotek", "rusun", "distrik"]:
		if done.call():
			return true
		if area == "" or not await goto_level(area):
			continue
		var n0: int = Game.stats.wadah
		while not done.call() and await loot_nearest():
			pass
		note("%s: %d wadah" % [area, Game.stats.wadah - n0])
	if not done.call():
		fail = "bahan kurang; tas: %s; tersisa: %s" % [Game.bag.slots, things("LootContainer").filter(func(c: LootContainer) -> bool: return c.can_interact()).map(func(c: LootContainer) -> String: return c.uid)]
	return done.call()


func craft(id: StringName, station_uid: String) -> bool:
	if not await use(by_uid(station_uid)):
		return false
	await frames(10)
	var r := DB.recipes[id]
	await press(DB.item(r.result).display_name() + (" x%d" % r.amount if r.amount > 1 else ""))
	await frames(6)
	await snap("rakit_" + String(id))
	await press(t.root.tr("ui.masak" if r.station == RecipeData.Station.KITCHEN else "ui.rakit"), true)
	await frames(10)
	ui.menu.close()
	await frames(10)
	return true


# ---------------------------------------------------------------- bos
func boss(limit := 240.0) -> bool:
	_hp_low = 100.0
	while limit > 0.0 and not Game.flag("b07_kalah"):
		if await settle():
			if world and world.boss == null and Game.level_id == "distrik":
				await walk(world.level.marker("arena"), 30.0, 40.0, func() -> bool: return world.boss != null)
			continue
		var b := world.boss as Brute
		if b == null:
			await walk(world.level.marker("arena"), 30.0, 40.0, func() -> bool: return world.boss != null)
			continue
		if not player.control or not b.awake or b.dead:
			await frame()
			limit -= 1.0 / 60.0
			continue
		_heal()
		var to := b.global_position - player.global_position
		var d := to.length()
		var v := Vector2.ZERO
		if b.exposed:
			if d > 44.0:
				v = to.normalized()
			else:
				v = to.normalized() * 0.3
				button("attack")
		else:
			v = to.normalized().rotated(PI / 2.0) - to.normalized() * (0.9 if d < 130.0 else -0.4)
			if not b.arena.grow(-30.0).has_point(player.global_position + v * 20.0):
				v = (b.arena.get_center() - player.global_position).normalized().rotated(0.7)
			if b.pattern_name == "charge" and _dodge_wait <= 0.0 and d < 110.0:
				button("dodge")
				_dodge_wait = 0.9
		stick(v)
		limit -= 1.0 / 60.0
		await frame()
	stick(Vector2.ZERO)
	return Game.flag("b07_kalah")
