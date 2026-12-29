extends Node
## Keadaan permainan yang sedang berjalan. Semua yang perlu disimpan ada di sini.

enum Difficulty { STORY, SURVIVOR, NIGHTMARE, EXTINCTION }

const BASE_SLOTS: Array[int] = [24, 24, 20, 16]  # tas awal per tingkat kesulitan
const WEAPONS: Array[StringName] = [&"tongkat_mekanik", &"tongkat_kejut", &"parang_kebun"]
const NAME := "Sam"
const HP_MAX := 100.0
const STAMINA_MAX := 100.0
const ENERGY_MAX := 100.0
## Ambang tahap Instability: Resonance, Hunger, Override, Blackout.
const STAGES: Array[float] = [25.0, 50.0, 75.0, 100.0]

const XP := {"drone": 10, "crawler": 12, "sentinel": 20, "hound": 14, "bulwark": 30, "weaver": 22, "reclaimer": 18, "stalker": 24, "grazer": 34, "sporeling": 6, "rift": 24,
	"glassback": 34, "pulse": 26, "railstalk": 28,
	"matriarch": 70, "bloom": 40, "maw": 45, "rootbound": 55, "grafted": 50, "choir": 60}

var running := false
var player_name := NAME
var difficulty := Difficulty.SURVIVOR
var world_seed := 0
var play_time := 0.0
var day := 1

var health := HP_MAX
var stamina := STAMINA_MAX
var hunger := 80.0
var thirst := 75.0
var tired := 0.0  ## 0 segar .. 100 lelah
var effects: Dictionary = {}  ## nama -> sisa detik
## Dialog yang sedang berjalan: [id, baris]. Ikut disimpan supaya cerita tidak terputus bila aplikasi ditutup di tengahnya.
var talk: Array = []
var exposure := 0.0  ## paparan spora 0..100
var wear: Dictionary = {}  ## senjata -> aus 0..100
var xp := 0
var level := 0
var points := 0  ## poin keahlian yang belum dipakai
var skills: Dictionary = {}
var noise := 0.0  ## 0..1, seberapa berisik pemain barusan (untuk meter suara)
var breath := 1  ## sisa "bangkit lagi" sampai istirahat berikutnya
var energy := ENERGY_MAX  ## tenaga ABYSS 0..100
var instability := 0.0  ## Instability 0..100; lihat stage()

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
var stats := {"robot": 0, "wadah": 0, "rakit": 0, "jatuh": 0, "wujud": 0, "blackout": 0}


func _ready() -> void:
	bag.changed.connect(func() -> void:
		_clean_quick()
		Events.inventory_changed.emit()
		quests.check())
	Events.robot_destroyed.connect(func(kind: StringName, _at: Vector2) -> void: gain_xp(int(XP.get(String(kind), 14))))
	Events.flag_changed.connect(func(f: StringName, v: Variant) -> void:
		if f == &"rumah_jatuh" and v:  # yang hanya bisa diselesaikan di rumah itu ikut hilang
			quests.lose([&"s_kursi", &"s_taman"] as Array[StringName])
			for id: String in HomeUpgrades.TABLE:  # semua yang dibangun di sana hilang
				flags.erase(id)
			if flag("raka_gugur"):
				quests.lose([&"s_obat"] as Array[StringName]))
	Events.quest_completed.connect(func(_id: StringName) -> void: gain_xp(90 if flag("rumah_papan") else 60))
	Events.quest_advanced.connect(func(_id: StringName) -> void: gain_xp(12))


func new_game(name_: String, diff: int) -> void:
	player_name = name_ if name_.strip_edges() != "" else NAME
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
	exposure = 0.0
	talk = []
	wear = {}
	xp = 0
	level = 0
	points = 0
	skills = {}
	noise = 0.0
	breath = 1
	energy = ENERGY_MAX
	instability = 0.0
	bag.capacity = base_slots()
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
	stats = {"robot": 0, "wadah": 0, "rakit": 0, "jatuh": 0, "wujud": 0, "blackout": 0}
	running = true
	quests.start(&"utama")


# ---------------------------------------------------------------- kesulitan
## Kesulitan mengubah perilaku, persediaan, dan tekanan; pengali kerusakan sengaja tidak dinaikkan tajam.
func enemy_damage_factor() -> float:
	return [0.55, 1.0, 1.25, 1.35][difficulty]


func enemy_sense_factor() -> float:
	return [0.75, 1.0, 1.2, 1.3][difficulty] * (0.88 if skill("mata_tajam") else 1.0)


func survival_factor() -> float:
	return [0.45, 1.0, 1.35, 1.5][difficulty]


func loot_factor() -> float:
	return [1.25, 1.0, 0.8, 0.7][difficulty]


## Jeda antar kiriman pemburu dari EncounterDirector.
func pressure() -> float:
	return [0.0, 0.55, 1.0, 1.5][difficulty]


# ---------------------------------------------------------------- ABYSS
## Tahap Instability: 0 tenang, 1 Resonance, 2 Hunger, 3 Override, 4 Blackout.
func stage() -> int:
	var n := 0
	for s in STAGES:
		if instability >= s:
			n += 1
	return n


func has_abyss() -> bool:
	return flag("punya_abyss")


## Menambah (atau mengurangi) Instability. Kenaikan mengikuti kesulitan dan keahlian; perpindahan tahap selalu diberitahukan.
func destabilize(amount: float) -> void:
	if not has_abyss():
		return
	var before := stage()
	if amount > 0.0:
		amount *= [0.65, 1.0, 1.15, 1.3][difficulty] * (0.85 if skill("jangkar") else 1.0)
	instability = clampf(instability + amount, 0.0, 100.0)
	if stage() != before:
		Events.abyss_stage.emit(stage(), before)


## Dalam wujud manusia ABYSS mengendap pelan, tetapi tidak pernah turun ke tahap sebelumnya dengan sendirinya.
func settle(delta: float) -> void:
	var n := stage()
	var bottom := STAGES[n - 1] if n > 0 else 0.0
	instability = maxf(instability - 0.22 * delta, minf(bottom, instability))


func abyss_damage() -> float:
	return (17.0 + mini(level, 12) * 0.7) * [1.0, 1.1, 1.2, 1.25, 1.25][stage()] * (1.12 if skill("cakar_dalam") else 1.0)


# ---------------------------------------------------------------- keahlian
func skill(id: String) -> bool:
	return skills.has(id)


func gain_xp(amount: int) -> void:
	if not running:
		return
	xp += amount
	while xp >= SkillTree.cost(level):
		xp -= SkillTree.cost(level)
		level += 1
		points += 1
		Events.toast.emit(tr("ui.poin_baru"), &"i_misi")
		Sound.play("misi_maju", -4.0)
	Events.stats_changed.emit()


## Lawan yang pernah dihadapi masuk ke arsip makhluk.
func know(kind: String) -> void:
	var list: Array = flags.get("arsip", [])
	if not kind in list:
		flags["arsip"] = list + [kind]
		Events.toast.emit("%s: %s" % [tr("ui.arsip"), tr("musuh." + kind)], &"i_tengkorak")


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


## Syarat sederhana: "bendera", "!bendera", "item:id", "quest:id", "malam", "step:quest/langkah", "done:quest"; beberapa syarat dipisah "&".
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
		elif c == "malam":
			ok = Router.world != null and Router.world.level != null and Router.world.level.night > 0.5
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
## must: untuk pemberian yang hanya terjadi sekali (hadiah misi, dialog, barang wajib), supaya tidak hilang saat tas penuh.
func give(id: StringName, amount := 1, quiet := false, must := false) -> int:
	var data := DB.item(id)
	if data == null:
		return amount
	if data.category == ItemData.Category.UPGRADE:
		_apply_upgrade(data)
		Events.item_gained.emit(id, amount)
		return 0
	var left := bag.add(id, amount, must)
	if left < amount:
		if id in WEAPONS and (weapon == &"" or (weapon == &"tongkat_mekanik" and data.damage > DB.item(weapon).damage)):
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
		bag.capacity = maxi(bag.capacity, base_slots() + data.bag_slots)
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
	return (d.health > 0.0 and health < HP_MAX) or (d.hunger > 0.0 and hunger < 99.0) or (d.thirst > 0.0 and thirst < 99.0) or d.effect != &"" or (d.cleanse > 0.0 and exposure > 1.0) or (d.calm > 0.0 and instability > 1.0)


## Memakai makanan atau obat. Dipanggil saat animasi pemain mencapai bagian minum/makan.
func use_item(id: StringName) -> bool:
	if not can_use(id):
		return false
	var d := DB.item(id)
	bag.remove(id, 1)
	var k := 1.3 if skill("tangan_cermat") and d.category == ItemData.Category.MEDICINE else 1.0
	health = clampf(health + d.health * k, 1.0, HP_MAX)
	exposure = maxf(exposure - d.cleanse, 0.0)
	if d.calm > 0.0:  # obat penenang menekan ABYSS, dan tenaganya ikut habis
		destabilize(-d.calm)
		energy = maxf(energy - 45.0, 0.0)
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
	return (d.damage if d else 5.0) * (1.15 if grip != &"" else 1.0) * (0.72 if worn(weapon) else 1.0) * (1.12 if skill("penghancur") else 1.0)


func weapon_stun() -> float:
	var d := DB.item(weapon)
	return (d.stun if d else 0.0) + (DB.item(grip).stun if grip != &"" else 0.0)


## Tongkat kejut unggul melawan mesin, parang kebun unggul melawan jaringan hidup.
func weapon_match(family: String) -> float:
	match [String(weapon), family]:
		["tongkat_kejut", "helix"]: return 1.2
		["tongkat_kejut", "mutan"]: return 0.8
		["parang_kebun", "mutan"]: return 1.3
		["parang_kebun", "helix"]: return 0.75
	return 1.0


func worn(id: StringName) -> bool:
	return float(wear.get(String(id), 0.0)) >= 100.0


## Senjata aus pelan-pelan. Diperingatkan di 75%, dan tetap bisa dipakai (lebih lemah) saat tumpul.
func use_weapon(cost: float) -> void:
	if weapon == &"":
		return
	var k := String(weapon)
	var before := float(wear.get(k, 0.0))
	var now := minf(before + cost * (0.6 if skill("ayunan_mantap") else 1.0) * [0.5, 1.0, 1.2, 1.2][difficulty], 100.0)
	wear[k] = now
	if before < 75.0 and now >= 75.0:
		Events.toast.emit(tr("ui.senjata_aus") % DB.item(weapon).display_name(), &"i_rakit")
	elif before < 100.0 and now >= 100.0:
		Events.toast.emit(tr("ui.senjata_tumpul") % DB.item(weapon).display_name(), &"i_rakit")


## Memperbaiki senjata di meja kerja: 1 besi + 1 kabel.
func repair_cost() -> Dictionary:
	return {&"besi": 1} if flag("rumah_meja") else {&"besi": 1, &"kabel": 1}


func repair(id: StringName) -> bool:
	var need := repair_cost()
	if float(wear.get(String(id), 0.0)) <= 0.0 or not bag.has_all(need):
		return false
	for k: StringName in need:
		bag.remove(k, need[k])
	wear.erase(String(id))
	Events.inventory_changed.emit()
	return true


# ---------------------------------------------------------------- bertahan hidup
func stamina_cap() -> float:
	var cap := STAMINA_MAX
	if hunger < 20.0:
		cap -= 20.0
	if thirst < 20.0:
		cap -= 20.0
	if tired > 80.0:
		cap -= 15.0
	if exposure > 60.0:
		cap -= 20.0
	if skill("napas_panjang"):
		cap += 0.0 if cap < STAMINA_MAX else 15.0
	return cap


func stamina_regen() -> float:
	var r := 30.0
	if effects.has("hangat"):
		r *= 1.35
	if effects.has("mual"):
		r *= 0.6
	if tired > 60.0:
		r *= 0.8
	if skill("paru_kuat"):
		r *= 1.2
	return r


func base_slots() -> int:
	return BASE_SLOTS[difficulty]


func hurt(amount: float) -> float:
	var a := DB.item(armor)
	var dealt := amount * enemy_damage_factor() * (1.0 - (a.armor if a else 0.0)) * (0.9 if skill("keras_kepala") else 1.0)
	health = maxf(health - dealt, 0.0)
	if health <= 0.0 and breath > 0 and skill("bangkit_lagi"):
		breath = 0
		health = 28.0
		Events.toast.emit(tr("ui.bangkit_lagi"), &"i_hati")
	Events.stats_changed.emit()
	return dealt


## Dipanggil Player tiap frame fisika selama dunia berjalan.
func tick_survival(delta: float, running_fast: bool) -> void:
	if health <= 0.0:
		return
	play_time += delta
	var k := survival_factor() * delta
	noise = maxf(noise - delta * 0.8, 0.0)
	# Di luar zona spora paparan turun sendiri; di dalamnya SporeZone yang menaikkan.
	exposure = maxf(exposure - delta * 1.6, 0.0)
	if exposure >= 85.0 and health > 12.0:
		health = maxf(health - 1.4 * delta, 12.0)
	hunger = maxf(hunger - 0.055 * k * (0.7 if skill("perut_baja") else 1.0), 0.0)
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
	exposure = 0.0
	breath = 1
	tired = 0.0
	hunger = maxf(hunger - 12.0, 10.0)
	thirst = maxf(thirst - 12.0, 10.0)
	stamina = stamina_cap()
	effects["hangat"] = 180.0
	energy = ENERGY_MAX
	if instability > 0.0:  # tidur menenangkan ABYSS, tetapi tubuh yang membayar
		hunger = maxf(hunger - 6.0, 10.0)
		destabilize(-(24.0 if flag("rumah_jatuh") else 32.0))
	if flag("rumah_medis"):
		give(&"perban", 1)
		give(&"penawar", 1)
	_lifeline()
	# Robot patroli biasa kembali setelah pemain beristirahat.
	for uid: String in world.keys():
		if world[uid] is Dictionary and world[uid].has("mati"):
			world.erase(uid)
	Events.stats_changed.emit()


## Bahan misi wajib yang tidak punya sumber terbarukan. Bila habis terpakai, Mira mencarikannya saat pemain beristirahat,
## supaya cerita tidak pernah buntu pada kesulitan mana pun.
const LIFELINES := [["bab2_mulai&!punya_masker", {&"kain": 2, &"plastik": 2}], ["kunci_kebun&!akar_terbakar", {&"suar": 1}], ["bab1_tamat&!pompa_1", {&"kabel": 1}], ["pompa_1&!pompa_2", {&"baterai": 1}],
	["kenal_raka&!generator_nyala", {&"kabel": 3, &"besi": 4}], ["generator_nyala&!rakit_tongkat_kejut", {&"baterai": 2, &"besi": 2, &"kabel": 2, &"tongkat_mekanik": 1}]]


func _lifeline() -> void:
	var gave := false
	for row: Array in LIFELINES:
		if test(row[0]):
			for id: StringName in row[1]:
				var lack: int = row[1][id] - bag.count(id)
				if lack > 0:
					give(id, lack, false, true)
					gave = true
	if gave:
		Events.toast.emit(tr("ui.bantuan_mira"), &"i_tas")


## Dipakai saat mencoba lagi setelah kalah: badan pulih, kebutuhan pokok tidak di titik kritis. Isi tas tetap.
func recover() -> void:
	health = HP_MAX
	exposure = 0.0
	energy = maxf(energy, 60.0)
	instability = minf(instability, 74.0)
	breath = 1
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
		"stats": [health, stamina, hunger, thirst, tired], "effects": effects.duplicate(), "bag": bag.to_data(), "capacity": bag.capacity, "base": base_slots(),
		"equip": [String(weapon), String(armor), String(grip), String(gadget)], "quick": quick.map(func(q: StringName) -> String: return String(q)),
		"flags": flags.duplicate(true), "quests": quests.to_data(), "world": world.duplicate(true), "fog": fog_out, "places": places.duplicate(),
		"level": level_id, "marker": marker, "pos": [position.x, position.y] if position.is_finite() else [], "facing": facing, "count": stats.duplicate(),
		"exposure": exposure, "wear": wear.duplicate(), "xp": [xp, level, points, breath], "skills": skills.keys(), "weather": Weather.to_data(), "talk": talk.duplicate(), "abyss": [energy, instability],
	}


## Simpanan sebelum v3: ABYSS sudah bangun, dan yang sudah melewati Bab 3 dianggap memilih menyelamatkan Raka.
func _from_v2(d: Dictionary) -> void:
	if flags.has("punya_abyss") or not flags.has("di_luar"):
		return
	flags["punya_abyss"] = true
	if not flags.has("bab3_tamat"):
		return
	for f: String in ["malam_bersama", "rumah_jatuh", "pilih_raka"]:
		flags[f] = true
	if flags.has("bab4_tamat"):
		flags["tahu_sam"] = true
		flags["mirror_kalah"] = true
		flags["jaya_gugur"] = true
	if flags.has("raka_gugur"):
		flags["pintu_ditahan"] = true
	var q: Dictionary = d.get("quests", {})
	if (q.get("active", {}) as Dictionary).get("bab4", "") == "malam":  # langkah rumah sakit belum ada di simpanan lama
		q.active["bab4"] = "rs"


func from_data(d: Dictionary) -> void:
	new_game(NAME, clampi(int(d.get("difficulty", 1)), 0, 3))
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
	_from_v2(d)
	quests.from_data(d.get("quests", {}))
	# Yang dibawa adalah tambahannya: simpanan v0.1.0 memakai tas dasar 16.
	bag.capacity = clampi(base_slots() + int(d.get("capacity", 16)) - int(d.get("base", 16)), base_slots(), 40)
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
	exposure = clampf(float(d.get("exposure", 0.0)), 0.0, 100.0)
	var w: Dictionary = d.get("wear", {})
	for k: String in w:
		wear[k] = clampf(float(w[k]), 0.0, 100.0)
	var x: Array = d.get("xp", [])
	if x.size() == 4:
		xp = int(x[0])
		level = int(x[1])
		points = int(x[2])
		breath = int(x[3])
	for k: Variant in d.get("skills", []):
		skills[str(k)] = true
	Weather.from_data(d.get("weather", {}))
	var ab: Array = d.get("abyss", [])
	if ab.size() == 2:
		energy = clampf(float(ab[0]), 0.0, ENERGY_MAX)
		instability = clampf(float(ab[1]), 0.0, 99.0)
	var tk: Array = d.get("talk", [])
	talk = [str(tk[0]), int(tk[1])] if tk.size() == 2 else []
