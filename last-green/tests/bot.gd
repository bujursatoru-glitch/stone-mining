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
var _shift_wait := 0.0
var shifts := 0  ## berapa kali berubah menjadi ABYSS
var beast_time := 0.0
var source := {}  ## luka dari bos menurut pola
var _dodge_wait := 0.0
var _hp_low := 100.0
var chapters_seen := 0
var boss_left := 1.0  ## sisa kesehatan bos saat terakhir dilihat
var wounds := {}  ## luka menurut jenis penyerang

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
	_shift_wait -= 1.0 / 60.0
	_dodge_wait -= 1.0 / 60.0
	_hp_low = minf(_hp_low, Game.health)
	var before := Game.health
	await t.physics_frame
	if Game.health < before - 1.0 and player:
		var by := "bos" if world.boss else "lain"
		var near := 170.0
		for r: Robot in world.robots.active.values():
			if not r.dead and r.global_position.distance_to(player.global_position) < near and r.state_name() == "attack":
				near = r.global_position.distance_to(player.global_position)
				by = String(r.data.id)
		wounds[by] = int(wounds.get(by, 0) + before - Game.health)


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


## Menahan sebuah tombol selama beberapa bingkai, lalu melepasnya.
func hold(id: String, n := 4) -> void:
	var c := ui.touch.center(id)
	_touch(1, c, true)
	await frames(n)
	_touch(1, c, false)
	_tap_wait = 4
	taps += 1


## Memakai wujud ABYSS seperti pemain yang hati-hati: menjawab tantangan Override, berubah saat perlu, dan kembali sebelum terlambat.
func abyss(want: bool) -> void:
	if not Game.has_abyss():
		return
	var a := player.abyss
	if a.want != "":
		button(a.want)
		return
	if a.on:
		beast_time += 1.0 / 60.0
	if player.state_name() not in ["idle", "move"] or _shift_wait > 0.0:
		return
	if a.on and (not want or Game.instability > 80.0 or Game.energy < 6.0):
		_shift_wait = 1.5
		await hold("abyss")
	elif not a.on and want and Game.energy > 45.0 and Game.instability < 60.0 and not world.level.is_safe():
		_shift_wait = 1.5
		shifts += 1
		await hold("abyss")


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
		if boss_left < 1.0:
			note("sisa kesehatan bos %d%%" % roundi(boss_left * 100.0))
			boss_left = 1.0
		note("kalah ke-%d di %s, luka %s, musuh sekitar %s" % [deaths, Game.level_id, wounds, world.robots.active.values().filter(func(r: Robot) -> bool: return not r.dead and r.global_position.distance_to(player.global_position) < 200.0).map(func(r: Robot) -> String: return "%s/%s" % [r.data.id, r.state_name()])])
		wounds.clear()
		await frames(30)
		await press(t.root.tr("ui.coba_lagi"))
		await frames(60)
		return true
	if player and player.abyss.on and world.boss == null and not world.in_danger() and not ui.dialogue.active:
		await abyss(false)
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
	if ui.overlay is ChapterEnd:
		chapters_seen += 1
		note("layar akhir bab")
		await snap("akhir_bab")
		await press(t.root.tr("ui.terus_jelajah"))
		await frames(10)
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
		var d := r.global_position.distance_to(player.global_position) * (0.5 if "relays" in r.attack_kit else 1.0)
		if d < best_d and world.level.grid.clear_line(player.global_position, r.global_position):
			best_d = d
			best = r
	return best


func _fight(r: Robot) -> void:
	await abyss(world.robots.hunters() >= 2 or Game.health < 55.0 or player.abyss.on)
	var at := player.global_position
	# Keluar dari lingkaran bahaya di lantai.
	if r.telegraph.visible and r.telegraph._kind == "circle" and Telegraph.inside(at - r.telegraph.global_position, r.telegraph._size.x + 8.0):
		var away := (at - r.telegraph.global_position).normalized()
		for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8, 2.6]:
			var v := (away if away != Vector2.ZERO else Vector2.DOWN).rotated(turn)
			if world.level.grid.is_free(at + v * 20.0) and world.level.grid.is_free(at + v * 40.0):
				stick(v)
				return
	# Musuh yang dilindungi relai atau sarang: hancurkan pelindungnya dulu.
	var goal := r.global_position
	if "relays" in r.attack_kit or "nests" in r.attack_kit:
		var cover := _nearest(Anchor.living(r.attack_kit.get("relays" if "relays" in r.attack_kit else "nests")), at)
		if cover:
			goal = cover.global_position
			if at.distance_to(goal) > 30.0:
				var route := world.level.grid.path(at, goal)
				while route.size() > 1 and at.distance_to(route[0]) < 9.0:
					route.remove_at(0)
				stick(((route[0] if route.size() > 1 else goal) - at).normalized())
				return
	var to := goal - at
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
		var nid := n.get_instance_id()
		var got := func() -> bool: return is_instance_id_valid(nid) and player.target != null and player.target.get_instance_id() == nid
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
	for hop in 8:
		if Game.level_id == id:
			return true
		var door: Doorway = null
		for d: Doorway in things("Doorway"):
			if d.to_level == WorldMap.next_step(Game.level_id, id):
				door = d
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


## Mencari bekal tidak boleh membawa bot melewati arena yang bosnya masih hidup.
func _through_arena(route: PackedVector2Array) -> bool:
	if world.boss != null:
		return false
	for a: BossArena in things("BossArena"):
		if not Game.test(a.condition):
			continue
		var area := Rect2(a.global_position - a.size / 2.0, a.size).grow(12.0)
		for i in range(1, route.size()):
			for k in 9:
				if area.has_point(route[i - 1].lerp(route[i], k / 8.0)):
					return true
	return false


func loot_nearest(limit_d := INF) -> bool:
	var best: LootContainer = null
	var best_d := limit_d
	for c: LootContainer in things("LootContainer"):
		if c.can_interact() and (not c.is_done() or Game.bag.used() < Game.bag.capacity) and not c.has_meta("gagal"):
			var route := world.level.grid.path(player.global_position, c.focus_point())
			var d := 0.0
			for i in range(1, route.size()):
				d += route[i - 1].distance_to(route[i])
			if route.size() > 0 and d < best_d and not _through_arena(route):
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
	var areas := [first, "distrik", "bengkel", "rumah2", "minimarket", "apotek", "rusun", "distrik"]
	if Game.flag("di_taman"):  # setelah Bab 2: area terdekat dulu
		areas = [Game.level_id, first, "taman", "mal", "rumah_kaca", "metro"] + areas
	elif Game.flag("di_metro"):
		areas = [Game.level_id, first, "metro"] + areas
	for area: String in areas:
		if done.call():
			return true
		if area == "rumah_kaca" and not Game.flag("kunci_kebun"):
			continue
		if area == "" or not await goto_level(area):
			continue
		var n0: int = Game.stats.wadah
		while not done.call() and await loot_nearest():
			pass
		note("%s: %d wadah" % [area, Game.stats.wadah - n0])
	if not done.call():
		fail = "bahan kurang; tas: %s; tersisa: %s" % [Game.bag.slots, things("LootContainer").filter(func(c: LootContainer) -> bool: return c.can_interact()).map(func(c: LootContainer) -> String: return c.uid)]
	return done.call()


## Benda di area ini yang menyalakan sebuah penanda.
func by_flag(flag: String) -> Node:
	for n in things("ActionPoint"):
		if String(n.flag) == flag and n.can_interact():
			return n
	for n in things("PowerSwitch"):
		if String(n.solved_flag) == flag:
			return n
	for n in world.level.find_children("*", "BossArena", true, false):
		if String(n.win_flag) == flag:
			return n
	return null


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
var hurt := 0.0  ## jumlah kesehatan yang hilang selama pertarungan bos terakhir
var tough := false  ## uji mekanik: kesehatan dijaga supaya pola tetap teruji sampai akhir
var seen := {}  ## pola bos yang sudah muncul
var opened := 0  ## berapa kali celahnya terbuka


## Bertarung melawan bos apa pun dengan cara pemain: membaca tanda di lantai, memakai benda arena, dan memukul saat celahnya terbuka.
func boss(limit := 240.0, win := "b07_kalah") -> bool:
	_hp_low = 100.0
	var home := Game.level_id
	var arena := func() -> bool: return world.boss != null
	var was_open := false
	var hp := Game.health
	var died := deaths
	while limit > 0.0 and not Game.flag(win):
		if deaths - died >= 3:  # jangan mengulang tanpa bekal; pulang dan bersiap dulu seperti pemain
			fail = "kalah tiga kali berturut-turut"
			return false
		if await settle():
			hp = Game.health
			continue
		if Game.level_id != home:
			fail = "keluar dari area bos"
			return false
		var b := world.boss as Boss
		if b == null:
			await walk(world.level.marker("arena"), 30.0, 40.0, arena)
			limit -= 1.0
			continue
		limit -= 1.0 / 60.0
		if not player.control or not b.awake or b.dead:
			stick(Vector2.ZERO)
			await frame()
			continue
		if Game.health < hp:
			hurt += hp - Game.health
			source[b.pattern_name] = source.get(b.pattern_name, 0.0) + roundf(hp - Game.health)
		if tough:
			Game.health = maxf(Game.health, 70.0)
		hp = Game.health
		boss_left = b.health / b.max_health
		seen[b.pattern_name] = true
		if b.exposed and not was_open:
			opened += 1
		was_open = b.exposed
		_heal()
		await abyss(_beast(b))
		if world.boss == null:
			continue
		var plan := _plan(b)
		var at := player.global_position
		var goal: Vector2 = plan.goal
		var prey: Node2D = plan.get("hit")
		var pull: Interactable = plan.get("use")
		var danger := _danger(b, at)
		var v := Vector2.ZERO
		if danger > 0.0 or at.distance_to(goal) > float(plan.get("near", 8.0)):
			v = _steer(b, at, goal)
		if danger >= 2.0 and _dodge_wait <= 0.0 and Game.stamina > 25.0:
			stick(v)
			await frame()
			button("dodge")
			_dodge_wait = 0.95
		elif prey and at.distance_to(prey.global_position) < 34.0 + float(prey.aim_radius()) and danger < 2.0:
			v = (prey.global_position - at).normalized() * 0.3
			button("heavy" if b is AbyssMirror and (b as AbyssMirror).guarding > 0.0 and prey == b else "attack")
		elif pull and player.target == pull and danger < 1.0:
			v = Vector2.ZERO
			button("interact")
		stick(v)
		await frame()
	stick(Vector2.ZERO)
	boss_left = 1.0
	return Game.flag(win)


## Kapan bos dilawan dalam wujud ABYSS.
func _beast(b: Boss) -> bool:
	if b.kind == "lasthost":
		return b.phase == 2
	return b.exposed or b.kind == "mirror" or (player.abyss.on and b.phase > 1)


## Tujuan saat ini: siapa yang dipukul, saklar mana yang ditekan, atau di mana berdiri.
func _plan(b: Boss) -> Dictionary:
	var at := player.global_position
	var c := b.arena.get_center()
	if b.exposed:
		return {"goal": b.global_position + (at - b.global_position).normalized() * (b.body + 16.0), "hit": b, "near": 6.0}
	var minion: Robot = null
	for r: Robot in world.robots.active.values():
		if not r.dead and r.is_targetable() and r.global_position.distance_to(at) < (150.0 if minion == null else minion.global_position.distance_to(at)):
			minion = r
	if minion and minion.global_position.distance_to(at) < 70.0:
		return {"goal": minion.global_position, "hit": minion, "near": 26.0}
	match b.kind:
		"motherspore":
			var best: Interactable = null
			for s: ArenaSwitch in t.get_nodes_in_group("saklar_bos"):
				if not s.on and (best == null or s.focus_point().distance_to(at) < best.focus_point().distance_to(at)):
					best = s
			if best:
				return {"goal": best.focus_point() + (Vector2(0, 26) if best.focus_point().y < c.y else Vector2(0, -26)), "use": best, "near": 5.0}
		"saint":
			var p := _nearest(Anchor.living((b as IronSaint).pylons), at)
			if p:
				return {"goal": p.global_position + (p.global_position - b.global_position).normalized() * 40.0, "near": 10.0}
		"mirror":
			return {"goal": b.global_position + (at - b.global_position).normalized() * (b.body + 16.0), "hit": b, "near": 6.0}
		"lasthost":
			var pod := _nearest(Anchor.living((b as LastHost).pods), at)
			if b.phase == 1 and pod:
				return {"goal": pod.global_position + (at - pod.global_position).normalized() * 24.0, "hit": pod, "near": 6.0}
			if b.phase > 1:
				return {"goal": b.global_position + (at - b.global_position).normalized() * (b.body + 16.0), "hit": b, "near": 6.0}
		"avatar":
			var r := _nearest(Anchor.living((b as HelixAvatar).relays), at)
			if r and b.phase == 1:
				return {"goal": r.global_position + (at - r.global_position).normalized() * 24.0, "hit": r, "near": 6.0}
			if b.phase > 1:
				return {"goal": b.global_position + (at - b.global_position).normalized() * (b.body + 16.0), "hit": b, "near": 6.0}
	if minion:
		return {"goal": minion.global_position, "hit": minion, "near": 26.0}
	# Menjaga jarak sambil mengitari bos.
	var out := (at - b.global_position).normalized()
	return {"goal": b.in_arena(b.global_position + out.rotated(0.5) * 125.0, 40.0), "near": 10.0}


func _nearest(list: Array[Anchor], at: Vector2) -> Anchor:
	var best: Anchor = null
	for n in list:
		if best == null or n.global_position.distance_to(at) < best.global_position.distance_to(at):
			best = n
	return best


## Seberapa berbahaya berdiri di titik ini: 0 aman, 1 akan kena, 2 atau lebih sebentar lagi kena.
func _danger(b: Boss, p: Vector2) -> float:
	var sum := 0.0
	for m: Telegraph in [b.telegraph] + b._marks:
		if not m.visible or m._time < 0.18:
			continue
		var to := p - m.global_position
		var hit := false
		match m._kind:
			"circle":
				hit = Telegraph.inside(to, m._size.x + 12.0)
			"cone":
				hit = to.length() < m._size.x + 14.0 and absf(angle_difference(to.angle(), m._angle)) < m._size.y + 0.25
			"line":
				var d := Vector2.from_angle(m._angle)
				hit = to.dot(d) > -20.0 and to.dot(d) < m._size.x + 20.0 and absf(to.cross(d)) < m._size.y / 2.0 + 14.0
		if hit:
			sum += 2.0 if m._len - m._time < 0.3 else 1.0
	if b.pattern_name == "charge" and b.velocity.length() > 150.0:
		var to := p - b.global_position
		var d := b.velocity.normalized()
		if to.dot(d) > -20.0 and to.dot(d) < 170.0 and absf(to.cross(d)) < 40.0:
			sum += 2.0
	for s in world._shots:
		if s.live and s.global_position.distance_to(p) < 80.0:
			var rel: Vector2 = p - s.global_position
			var dir: Vector2 = s.velocity.normalized() if "velocity" in s else s._vel.normalized()
			if rel.dot(dir) > 0.0 and absf(rel.cross(dir)) < 15.0:
				sum += 1.0
	for c in t.get_nodes_in_group("awan_spora"):
		if is_instance_valid(c) and c.global_position.distance_to(p) < 40.0:
			sum += 0.45
	return sum


## Memilih arah terbaik dari enam belas arah: menghindari bahaya dulu, baru mendekati tujuan.
func _steer(b: Boss, at: Vector2, goal: Vector2) -> Vector2:
	var g := world.level.grid
	var aim := goal
	if not g.clear_line(at, goal):
		var route := g.path(at, goal)
		while route.size() > 1 and at.distance_to(route[0]) < 10.0:
			route.remove_at(0)
		if not route.is_empty():
			aim = route[0]
	var best := Vector2.ZERO
	var best_s := _danger(b, at) * 60.0 + at.distance_to(aim)
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		var near := at + d * 16.0
		var q := at + d * 34.0
		var inside := b.arena.grow(-14.0)
		if not g.is_free(near) or not (inside.has_point(q) or (not inside.has_point(at) and q.distance_to(inside.get_center()) < at.distance_to(inside.get_center()))):
			continue
		var s := minf(_danger(b, q), _danger(b, near) + 0.2) * 60.0 + q.distance_to(aim)
		if s < best_s:
			best_s = s
			best = d
	return best
