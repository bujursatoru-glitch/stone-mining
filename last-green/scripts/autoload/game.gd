extends Node
## Keadaan permainan yang sedang berjalan. Semua yang perlu disimpan ada di sini.

enum Difficulty { STORY, NORMAL, SURVIVOR }

const BASE_SLOTS := 16
const WEAPONS: Array[StringName] = [&"tongkat_mekanik", &"tongkat_kejut"]
const HP_MAX := 100.0
const STAMINA_MAX := 100.0

var running := false
var player_name := "Sena"
var difficulty := Difficulty.NORMAL
var world_seed := 0
var play_time := 0.0
var day := 1

var health := HP_MAX
var stamina := STAMINA_MAX
var hunger := 80.0
var thirst := 75.0
var tired := 0.0  ## 0 segar .. 100 lelah
var effects: Dictionary = {}  ## nama -> sisa detik

var bag := Inventory.new()
var weapon: StringName
var armor: StringName
var grip: StringName
var gadget: StringName
var quick: Array[StringName] = [&"", &"", &""]

var flags: Dictionary = {}
var quests := QuestLog.new()
var world: Dictionary = {}  ## uid -> keadaan objek dunia
var fog: Dictionary = {}  ## id level -> PackedByteArray petak yang sudah dilihat
var places: Array = []  ## lokasi yang sudah ditemukan
var level_id := "rusun"
var marker := "mulai"
var position := Vector2.INF
var facing := 0
var stats := {"robot": 0, "wadah": 0, "rakit": 0, "jatuh": 0}


func _ready() -> void:
	bag.changed.connect(func() -> void:
		_clean_quick()
		Events.inventory_changed.emit()
		quests.check())


func new_game(name_: String, diff: int) -> void:
	player_name = name_ if name_.strip_edges() != "" else "Sena"
	difficulty = diff as Difficulty
	world_seed = randi()
	play_time = 0.0
	day = 1
	health = HP_MAX
	stamina = STAMINA_MAX
	hunger = 80.0
	thirst = 75.0
	tired = 0.0
	effects = {}
	bag.capacity = BASE_SLOTS
	bag.slots.clear()
	weapon = &""
	armor = &""
	grip = &""
	gadget = &""
	quick = [&"", &"", &""]
	flags = {}
	quests = QuestLog.new()
	world = {}
	fog = {}
	places = []
	level_id = "rusun"
	marker = "mulai"
	position = Vector2.INF
	facing = 0
	stats = {"robot": 0, "wadah": 0, "rakit": 0, "jatuh": 0}
	running = true
	quests.start(&"utama")


# ---------------------------------------------------------------- kesulitan
func enemy_damage_factor() -> float:
	return [0.55, 1.0, 1.4][difficulty]


func enemy_sense_factor() -> float:
	return [0.75, 1.0, 1.2][difficulty]


func survival_factor() -> float:
	return [0.45, 1.0, 1.5][difficulty]


func loot_factor() -> float:
	return [1.25, 1.0, 0.85][difficulty]


# ---------------------------------------------------------------- cerita
func flag(name_: String) -> bool:
	var v: Variant = flags.get(name_, false)
	return v if v is bool else bool(v)


func set_flag(name_: StringName, v: Variant = true) -> void:
	if flags.get(String(name_)) == v:
		return
	flags[String(name_)] = v
	Events.flag_changed.emit(name_, v)
	quests.check()


## Syarat sederhana: "bendera", "!bendera", "item:id", "quest:id", "step:quest/langkah", "done:quest"; beberapa syarat dipisah "&".
func test(cond: String) -> bool:
	for part in cond.split("&", false):
		var c := part.strip_edges()
		var want := true
		if c.begins_with("!"):
			want = false
			c = c.substr(1)
		var ok := false
		if c.begins_with("item:"):
			ok = bag.count(StringName(c.substr(5))) > 0
		elif c.begins_with("quest:"):
			ok = quests.active.has(StringName(c.substr(6)))
		elif c.begins_with("done:"):
			ok = quests.done.has(StringName(c.substr(5)))
		elif c.begins_with("step:"):
			var p := c.substr(5).split("/")
			ok = quests.at_step(StringName(p[0]), p[1])
		elif c.begins_with("past:"):
			var p := c.substr(5).split("/")
			ok = quests.passed(StringName(p[0]), p[1])
		else:
			ok = flag(c)
		if ok != want:
			return false
	return true


# ---------------------------------------------------------------- barang
## Memberi barang ke pemain. Mengembalikan jumlah yang tidak muat.
func give(id: StringName, amount := 1, quiet := false) -> int:
	var data := DB.item(id)
	if data == null:
		return amount
	if data.category == ItemData.Category.UPGRADE:
		_apply_upgrade(data)
		Events.item_gained.emit(id, amount)
		return 0
	var left := bag.add(id, amount)
	if left < amount:
		if id in WEAPONS and (weapon == &"" or data.damage > DB.item(weapon).damage):
			weapon = id
			Events.inventory_changed.emit()
		if data.is_quick():
			_auto_quick(id)
		if data.category == ItemData.Category.GADGET and gadget == &"":
			gadget = id
		if not quiet:
			Events.item_gained.emit(id, amount - left)
	if left > 0:
		Events.toast.emit(tr("ui.tas_penuh"), &"i_tas")
	return left


func _apply_upgrade(data: ItemData) -> void:
	if data.bag_slots > 0:
		bag.capacity = maxi(bag.capacity, BASE_SLOTS + data.bag_slots)
	if data.armor > 0.0:
		armor = data.id
	if data.stun > 0.0:
		grip = data.id
	set_flag(StringName("punya_" + data.id))
	Events.inventory_changed.emit()


func _auto_quick(id: StringName) -> void:
	if id in quick or DB.item(id).category == ItemData.Category.GADGET:
		return
	var i := quick.find(&"")
	if i >= 0:
		quick[i] = id


func _clean_quick() -> void:
	if gadget != &"" and bag.count(gadget) == 0:
		gadget = &""
		for s in bag.slots:
			if DB.item(s.id).category == ItemData.Category.GADGET:
				gadget = s.id
				break


func can_use(id: StringName) -> bool:
	var d := DB.item(id)
	if d == null or not d.is_usable() or bag.count(id) == 0:
		return false
	return (d.health > 0.0 and health < HP_MAX) or (d.hunger > 0.0 and hunger < 99.0) or (d.thirst > 0.0 and thirst < 99.0) or d.effect != &""


## Memakai makanan atau obat. Dipanggil saat animasi pemain mencapai bagian minum/makan.
func use_item(id: StringName) -> bool:
	if not can_use(id):
		return false
	var d := DB.item(id)
	bag.remove(id, 1)
	health = clampf(health + d.health, 1.0, HP_MAX)
	hunger = clampf(hunger + d.hunger, 0.0, 100.0)
	thirst = clampf(thirst + d.thirst, 0.0, 100.0)
	stamina = clampf(stamina + d.stamina, 0.0, stamina_cap())
	if d.effect != &"":
		effects[String(d.effect)] = d.effect_time
	set_flag(StringName("pakai_" + id))
	Events.stats_changed.emit()
	return true


func weapon_damage() -> float:
	var d := DB.item(weapon)
	return (d.damage if d else 5.0) * (1.15 if grip != &"" else 1.0)


func weapon_stun() -> float:
	var d := DB.item(weapon)
	return (d.stun if d else 0.0) + (DB.item(grip).stun if grip != &"" else 0.0)


# ---------------------------------------------------------------- bertahan hidup
func stamina_cap() -> float:
	var cap := STAMINA_MAX
	if hunger < 20.0:
		cap -= 20.0
	if thirst < 20.0:
		cap -= 20.0
	if tired > 80.0:
		cap -= 15.0
	return cap


func stamina_regen() -> float:
	var r := 30.0
	if effects.has("hangat"):
		r *= 1.35
	if effects.has("mual"):
		r *= 0.6
	if tired > 60.0:
		r *= 0.8
	return r


func hurt(amount: float) -> float:
	var a := DB.item(armor)
	var dealt := amount * enemy_damage_factor() * (1.0 - (a.armor if a else 0.0))
	health = maxf(health - dealt, 0.0)
	Events.stats_changed.emit()
	return dealt


## Dipanggil Player tiap frame fisika selama dunia berjalan.
func tick_survival(delta: float, running_fast: bool) -> void:
	if health <= 0.0:
		return
	play_time += delta
	var k := survival_factor() * delta
	hunger = maxf(hunger - 0.055 * k, 0.0)
	thirst = maxf(thirst - 0.075 * k * (1.5 if running_fast else 1.0), 0.0)
	tired = minf(tired + 0.06 * k * (1.6 if running_fast else 1.0), 100.0)
	for e: String in effects.keys():
		effects[e] -= delta
		if effects[e] <= 0.0:
			effects.erase(e)
	# Lapar dan haus menekan pelan-pelan, tidak pernah membunuh.
	if (hunger <= 0.0 or thirst <= 0.0) and health > 30.0:
		health = maxf(health - 0.35 * k, 30.0)
	elif hunger > 60.0 and thirst > 60.0 and health < HP_MAX:
		health = minf(health + 0.25 * delta, HP_MAX)


func rest() -> void:
	day += 1
	health = HP_MAX
	tired = 0.0
	hunger = maxf(hunger - 12.0, 10.0)
	thirst = maxf(thirst - 12.0, 10.0)
	stamina = stamina_cap()
	effects["hangat"] = 180.0
	# Robot patroli biasa kembali setelah pemain beristirahat.
	for uid: String in world.keys():
		if world[uid] is Dictionary and world[uid].has("mati"):
			world.erase(uid)
	Events.stats_changed.emit()


## Dipakai saat mencoba lagi setelah kalah: badan pulih, kebutuhan pokok tidak di titik kritis. Isi tas tetap.
func recover() -> void:
	health = HP_MAX
	hunger = maxf(hunger, 40.0)
	thirst = maxf(thirst, 40.0)
	stamina = stamina_cap()
	Events.stats_changed.emit()


# ---------------------------------------------------------------- simpan / muat
func to_data() -> Dictionary:
	var fog_out := {}
	for k: String in fog:
		fog_out[k] = Marshalls.raw_to_base64((fog[k] as PackedByteArray).compress(FileAccess.COMPRESSION_DEFLATE)) + ":" + str(fog[k].size())
	return {
		"name": player_name, "difficulty": int(difficulty), "seed": world_seed, "time": play_time, "day": day,
		"stats": [health, stamina, hunger, thirst, tired], "effects": effects.duplicate(), "bag": bag.to_data(), "capacity": bag.capacity,
		"equip": [String(weapon), String(armor), String(grip), String(gadget)], "quick": quick.map(func(q: StringName) -> String: return String(q)),
		"flags": flags.duplicate(true), "quests": quests.to_data(), "world": world.duplicate(true), "fog": fog_out, "places": places.duplicate(),
		"level": level_id, "marker": marker, "pos": [position.x, position.y] if position.is_finite() else [], "facing": facing, "count": stats.duplicate(),
	}


func from_data(d: Dictionary) -> void:
	new_game(str(d.get("name", "Sena")), clampi(int(d.get("difficulty", 1)), 0, 2))
	world_seed = int(d.get("seed", 0))
	play_time = float(d.get("time", 0.0))
	day = int(d.get("day", 1))
	var s: Array = d.get("stats", [])
	if s.size() == 5:
		health = clampf(float(s[0]), 1.0, HP_MAX)
		stamina = clampf(float(s[1]), 0.0, STAMINA_MAX)
		hunger = clampf(float(s[2]), 0.0, 100.0)
		thirst = clampf(float(s[3]), 0.0, 100.0)
		tired = clampf(float(s[4]), 0.0, 100.0)
	effects = d.get("effects", {}).duplicate()
	flags = d.get("flags", {}).duplicate(true)
	world = d.get("world", {}).duplicate(true)
	quests.from_data(d.get("quests", {}))
	bag.capacity = clampi(int(d.get("capacity", BASE_SLOTS)), BASE_SLOTS, 40)
	var e: Array = d.get("equip", ["", "", "", ""])
	weapon = StringName(str(e[0]))
	armor = StringName(str(e[1]))
	grip = StringName(str(e[2]))
	gadget = StringName(str(e[3]))
	var q: Array = d.get("quick", [])
	for i in mini(3, q.size()):
		quick[i] = StringName(str(q[i]))
	bag.from_data(d.get("bag", []))
	for k: String in d.get("fog", {}):
		var p := str(d.fog[k]).split(":")
		if p.size() == 2:
			fog[k] = Marshalls.base64_to_raw(p[0]).decompress(int(p[1]), FileAccess.COMPRESSION_DEFLATE)
	places = d.get("places", []).duplicate()
	level_id = str(d.get("level", "rusun"))
	marker = str(d.get("marker", "mulai"))
	var pos: Array = d.get("pos", [])
	position = Vector2(pos[0], pos[1]) if pos.size() == 2 else Vector2.INF
	facing = int(d.get("facing", 0))
	var count: Dictionary = d.get("count", {})
	for k: String in stats:  # JSON mengembalikan semua angka sebagai pecahan
		stats[k] = int(count.get(k, 0))
	running = true
