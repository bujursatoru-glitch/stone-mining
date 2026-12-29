class_name QuestLog
extends RefCounted
## Buku misi. Langkah misi selesai sendiri ketika syaratnya terpenuhi: penanda cerita ("flag") atau isi tas ("collect").

var active: Dictionary = {}  ## id -> nomor langkah
var done: Array[StringName] = []
var lost: Array[StringName] = []  ## misi yang hilang bersama rumah atau orangnya
var tracked: StringName
var _checking := false


func start(id: StringName) -> void:
	if active.has(id) or done.has(id) or lost.has(id) or not DB.quests.has(String(id)):
		return
	active[id] = 0
	if tracked == &"" or is_main(id):
		tracked = id
	Events.quest_started.emit(id)
	check()


func is_main(id: StringName) -> bool:
	return DB.quests.get(String(id), {}).get("type", "") == "main"


func quest(id: StringName) -> Dictionary:
	return DB.quests.get(String(id), {})


func step(id: StringName) -> Dictionary:
	var steps: Array = quest(id).get("steps", [])
	var i := int(active.get(id, -1))
	return _moved(steps[i]) if i >= 0 and i < steps.size() else {}


## Setelah rumah jatuh, Mira dan Raka tinggal di kamp: tujuan misi mereka ikut pindah.
func _moved(s: Dictionary) -> Dictionary:
	if s.has("at") and s.at[0] == "laundry" and s.at[1] in ["mira", "raka"] and Game.flag("rumah_jatuh"):
		s = s.duplicate()
		s.at = ["taman", s.at[1]]
	return s


## Misi yang tidak bisa diselesaikan lagi karena orang atau tempatnya sudah tidak ada.
func lose(ids: Array[StringName]) -> void:
	for id in ids:
		if active.has(id):
			active.erase(id)
			lost.append(id)
			if tracked == id:
				tracked = &"" if active.is_empty() else active.keys()[0]
			Events.quest_lost.emit(id)
		elif not done.has(id) and not lost.has(id):
			lost.append(id)


func at_step(id: StringName, step_id: String) -> bool:
	return step(id).get("id", "") == step_id


## Apakah langkah ini sudah lewat (atau misinya selesai)?
func passed(id: StringName, step_id: String) -> bool:
	if done.has(id):
		return true
	var steps: Array = quest(id).get("steps", [])
	for i in steps.size():
		if steps[i].id == step_id:
			return int(active.get(id, -1)) > i
	return false


## Kemajuan bahan untuk langkah "collect": daftar [nama, punya, butuh].
func progress(id: StringName) -> Array:
	var out := []
	for need: Dictionary in step(id).get("collect", []):
		var have := 0
		for it: String in need.items:
			have += Game.bag.count(StringName(it))
		out.append([need.items[0] if need.items.size() == 1 else need.name, mini(have, int(need.n)), int(need.n)])
	return out


func _step_ok(s: Dictionary) -> bool:
	if s.has("flag") and not Game.flag(s.flag):
		return false
	for need: Dictionary in s.get("collect", []):
		var have := 0
		for it: String in need.items:
			have += Game.bag.count(StringName(it))
		if have < int(need.n):
			return false
	return s.has("flag") or s.has("collect")


func check() -> void:
	if _checking:
		return
	_checking = true
	for id: String in DB.quests:
		var auto: String = DB.quests[id].get("auto", "")
		if auto != "" and Game.test(auto):
			start(StringName(id))
	var moved := true
	while moved:
		moved = false
		for id: StringName in active.keys():
			var s := step(id)
			if s.is_empty() or not _step_ok(s):
				continue
			moved = true
			active[id] = int(active[id]) + 1
			_apply(s.get("on_done", {}))
			if int(active[id]) >= quest(id).steps.size():
				_finish(id)
			else:
				_apply(step(id).get("on_start", {}))
				Events.quest_advanced.emit(id)
	_checking = false


func _finish(id: StringName) -> void:
	active.erase(id)
	done.append(id)
	if tracked == id:
		tracked = &""
		for other: StringName in active:
			if tracked == &"" or is_main(other):
				tracked = other
	var q := quest(id)
	for item: String in q.get("reward", {}):
		Game.give(StringName(item), int(q.reward[item]), false, true)
	Events.quest_completed.emit(id)
	if q.has("next"):
		start(StringName(q.next))


func _apply(act: Dictionary) -> void:
	for f: String in act.get("set", {}):
		Game.set_flag(StringName(f), act.set[f])
	for q: String in act.get("quest", []):
		start(StringName(q))
	if act.get("save", false):
		SaveGame.request_autosave()


func to_data() -> Dictionary:
	var a := {}
	var at := {}
	for id: StringName in active:
		var s := step(id)
		a[String(id)] = s.get("id", "")
		at[String(id)] = int(active[id])
	return {"active": a, "index": at, "done": done.map(func(x: StringName) -> String: return String(x)), "lost": lost.map(func(x: StringName) -> String: return String(x)), "tracked": String(tracked)}


func from_data(d: Dictionary) -> void:
	active.clear()
	done.clear()
	lost.clear()
	for id: String in d.get("active", {}):
		if not DB.quests.has(id):
			continue
		var steps: Array = DB.quests[id].steps
		# Nama langkah yang utama; bila tidak dikenal lagi, pakai nomornya supaya misi tidak mengulang dari awal.
		var at := clampi(int((d.get("index", {}) as Dictionary).get(id, 0)), 0, steps.size() - 1)
		for i in steps.size():
			if steps[i].id == str(d.active[id]):
				at = i
		active[StringName(id)] = at
	for id: Variant in d.get("done", []):
		done.append(StringName(str(id)))
	for id: Variant in d.get("lost", []):
		lost.append(StringName(str(id)))
	tracked = StringName(str(d.get("tracked", "")))
	if not active.has(tracked):
		tracked = &"" if active.is_empty() else active.keys()[0]
