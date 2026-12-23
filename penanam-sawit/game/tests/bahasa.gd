extends Node
## Buka semua layar dalam bahasa Inggris dan laporkan kata Indonesia yang tertinggal.

var left := {}
var _local := {}
var _letters := RegEx.create_from_string("[^a-z]+")


func _ready() -> void:
	get_tree().root.set_meta("tes", true)
	SaveStore.dir = "user://bahasa_simpanan"
	Settings.values.bahasa = "id"
	Db.set_language("id")
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(3)
	Settings.put("bahasa", "en")
	await _wait(3)
	_scan(main.ui, "judul")
	main._title_pick("atur")
	Settings.put("bahasa", "id")
	await _wait(2)
	if main.ui.stack.size() != 1 or main.title == null: left["pengaturan tidak terbuka lagi di layar judul"] = "judul"
	while main.ui.busy(): main.ui.closed(main.ui.stack[-1])
	main.title.queue_free()
	main.title = null
	var sim := Sim.new_game("Rani", "Rani Farm", 4)
	Bot.new(sim).play(40)
	sim.s.hour = 9.2
	sim.s.bag.add_lot({"m": ["golden", "fresh"], "q": "A", "kg": 28.4, "n": 2})
	sim.s.bag.add("madu", 2)
	Game.sim = sim
	main._enter()
	await _wait(2)
	var before := JSON.stringify(sim.s.to_dict())
	main.ui.menu("atur")
	Settings.put("bahasa", "en")
	await _wait(3)
	if JSON.stringify(sim.s.to_dict()) != before: left["isi permainan berubah saat ganti bahasa"] = "main"
	if not main.ui.busy(): left["pengaturan tidak terbuka lagi"] = "main"
	while main.ui.busy(): main.ui.closed(main.ui.stack[-1])
	var ui: Antarmuka = main.ui
	var list := [["laporan", main._sleep.bind(false)], ["rumah", main._door.bind("rumah")], ["pelabuhan", main._door.bind("gudang_pelabuhan")], ["gudang", main._ask.bind("lot", "gudang")], ["kantor", main._ask.bind("lot", "kantor")], ["papan", main._ask.bind("papan", "timur")], ["baru", func(): ui.window([HalBaru.new()])], ["slot", func(): ui.window([HalSlot.new("baru")])], ["kredit", func(): ui.window([HalKredit.new()])], ["penyuluh", main._door.bind("penyuluh")], ["info", main._sign.bind("papan_info")], ["temuan", func(): ui.open(Temuan.new(ui, ["golden"]))], ["akhir", func(): ui.open(Penghargaan.new(ui))], ["menu", ui.menu.bind("tas")]]
	list.append_array([["warung", main._door.bind("warung")], ["spbu", main._door.bind("spbu")], ["mogok", func():
		sim.s.vehicles.values()[0]["mogok"] = true
		main._ask("mogok", sim.s.vehicles.keys()[0])
		sim.s.vehicles.values()[0]["mogok"] = false]])
	for i in range(1, Db.career.size()): list.append(["jenjang", func(): ui.open(NaikJenjang.new(ui, i))])
	for d in Db.decisions:
		list.append(["putusan " + d.id, func():
			sim.s.putusan = [{"id": d.id, "sisa": 1}]
			main._ask("putusan", d.id)])
	for k in sim.s.palms.keys().slice(0, 40): list.append(["pohon", main._ask.bind("titik", k)])
	for n in ["bu_sari", "rina", "andi", "pak_joko", "pak_budi", "pak_rahmat"]: list.append([n, main._service.bind(n)])
	for n in Db.npcs:
		for i in 6: list.append(["bicara " + n.id, main._talk.bind(n.id)])
	for e in list:
		e[1].call()
		if e[0] == "laporan":
			while not (ui.busy() and ui.stack[-1] is Layar): await _wait(1)
		await _wait(1)
		if ui.stack.is_empty():
			print("tidak membuka layar: ", e[0])
			continue
		var top: Control = ui.stack[-1]
		if top is Layar:
			for i in top.pages.size():
				top.show_page(i)
				if top.pages[i] is HalJual and not top.pages[i].s.bag.lots.is_empty(): top.pages[i]._row(0)
				if top.pages[i] is HalDex:
					for m in Db.muts:
						top.pages[i].pick = m.id
						top.pages[i].ulang()
						_scan(ui, e[0])
				_scan(ui, "%s/%s" % [e[0], top.pages[i].judul])
		else:
			if top is Dialog: _check(" ".join(top.lines), e[0])
			if top is Penghargaan: _check(" ".join(top._lines), e[0])
			_scan(ui, e[0])
		while ui.busy(): ui.closed(ui.stack[-1])
	for ember in main.world._targets.values():
		for x in ember:
			_check(main.world.describe(x).get("teks", ""), "sasaran")
	var s := sim.s
	s.flags["jembatan"] = true
	s.hour = 10.5
	for id in Db.places:
		main._door(id)
		await _wait(1)
		if main.ui.busy(): _scan(main.ui, "tempat " + id)
		while main.ui.busy(): main.ui.closed(main.ui.stack[-1])
	for a in ["panen", "tanam", "sabit", "siram", "pupuk", "semprot", "bersihkan", "remaja"]:
		for k in sim.s.palms.keys().slice(0, 12): _check(sim.blocked(k, a), "alasan")
	Settings.put("bahasa", "id")
	for k in left: print("TERTINGGAL [%s] %s" % [left[k], k])
	print("%d teks tertinggal" % left.size())
	get_tree().quit(1 if left.size() > 0 else 0)


func _scan(ui: Antarmuka, where: String) -> void:
	for c in ui.root.find_children("*", "Label", true, false) + ui.root.find_children("*", "Button", true, false):
		_check(c.text, where)
		_check((c as Control).tooltip_text, where)


## Kata yang hanya ada di teks Indonesia, tidak pernah di terjemahannya.
func _learn() -> void:
	var words: Dictionary = Db.load_json("en")
	var english := {}
	for k in words:
		for w in _split(words[k]): english[w] = true
	for l in [Db.npcs, Db.workers.nama, Db.folk.orang]:
		for n in l:
			for w in _split(n.nama if n is Dictionary else n): english[w] = true
	for w in ["bahasa", "indonesia", "sotek", "jaya"]: english[w] = true
	for k in words:
		for w in _split(k):
			if w.length() > 2 and not english.has(w): _local[w] = true


func _split(t: String) -> PackedStringArray:
	return _letters.sub(t.to_lower(), " ", true).split(" ", false)


func _check(t: String, where: String) -> void:
	if _local.is_empty(): _learn()
	if t.to_lower().contains("penanam sawit") or t == "Aku Sang":  # nama permainan tidak diterjemahkan
		return
	for w in _split(t):
		if _local.has(w):
			left[t] = "%s: %s" % [where, w]
			return


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame
