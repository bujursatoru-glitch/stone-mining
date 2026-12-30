class_name Quests
extends RefCounted
## Misi berbasis data. Langkah dinilai dari statistik dan keadaan, jadi urutan bermain bebas.


static func check(s: GameState, what: String) -> float:
	if what.begins_with("dok:"):
		return 1.0 if s.has_doc(what.substr(4)) else 0.0
	if what.begins_with("bangunan:"):
		return 1.0 if s.has_fac(what.substr(9)) else 0.0
	if what.begins_with("punya:"):
		return 1.0 if s.parcels.has(what.substr(6)) else 0.0
	if what.begins_with("stat:"):
		return s.stat(what.substr(5))
	match what:
		"karier": return s.karier
		"uang": return s.money
		"dex": return s.dex_count()
		"lestari": return floorf(s.lestari)
		"reputasi": return floorf(s.reputation)
		"lahan": return s.parcels.size()
		"pohon": return s.palms.size()
		"kendaraan": return s.garasi().size()
		"pekerja": return s.workers.size()
	push_error("Pemeriksaan misi tidak dikenal: " + what)
	return 0.0


## Kemajuan satu langkah: [sekarang, target].
static func progress(s: GameState, qid: String, i: int) -> Array:
	var step: Dictionary = Db.get_def("quest", qid).langkah[i]
	var q: Dictionary = s.quests.get(qid, {})
	var n := float(step.n)
	var have := 0.0
	if q.get("st", "") == "selesai":
		have = n
	elif step.has("stat"):
		have = s.stat(step.stat) - (0.0 if step.get("total", false) else float(q.get("dasar", {}).get(str(i), 0.0)))
		if step.stat == "sempadan" and s.bank.size() >= Db.map.sempadan.size(): have = n      # tepi sungainya sudah penuh, sebagian ditanam warga
	elif step.has("cek"):
		have = check(s, step.cek)
	elif step.has("serah"):
		have = s.bag.count(step.serah)
	elif step.has("serah_uang"):
		have = 1.0 if s.money >= int(step.serah_uang) else 0.0
	elif step.has("temui"):
		have = (q.get("temui", []) as Array).size()
	return [clampf(floorf(have), 0.0, n), n]


static func ready_to_finish(s: GameState, qid: String) -> bool:
	if s.quests.get(qid, {}).get("st", "") != "aktif":
		return false
	for i in Db.get_def("quest", qid).langkah.size():
		var p := progress(s, qid, i)
		if p[0] < p[1]:
			return false
	return true


static func available(s: GameState, q: Dictionary) -> bool:
	return not s.quests.has(q.id) and s.level >= int(q.get("level", 1)) and (not q.has("setelah") or s.quests.get(q.setelah, {}).get("st", "") == "selesai")


static func start(s: GameState, qid: String) -> void:
	var def := Db.get_def("quest", qid)
	var base := {}
	for i in def.langkah.size():
		if def.langkah[i].has("stat"):
			base[str(i)] = s.stat(def.langkah[i].stat)
	s.quests[qid] = {"st": "aktif", "dasar": base, "temui": []}
	if def.get("utama", false) or s.tracked == "" or s.quests.get(s.tracked, {}).get("st", "") != "aktif":
		s.tracked = qid


## Serahkan barang dan uang yang diminta. Semua diperiksa dulu lewat ready_to_finish.
static func finish(s: GameState, qid: String) -> bool:
	if not ready_to_finish(s, qid):
		return false
	var def := Db.get_def("quest", qid)
	for st in def.langkah:
		if st.has("serah"):
			s.bag.take(st.serah, int(st.n))
		elif st.has("serah_uang"):
			Economy.pay(s, int(st.serah_uang), "Sumbangan desa")
	s.quests[qid].st = "selesai"
	s.quests[qid].erase("dasar")
	var r: Dictionary = def.hadiah
	if r.has("uang"):
		Economy.earn(s, int(r.uang), "Hadiah misi")
	for id in r.get("item", {}):
		s.bag.add(id, int(r.item[id]))
	if r.has("rep"):
		var main: String = {"pak_budi": "mutu", "pak_rahmat": "patuh", "bu_maya": "alam", "dimas": "pekerja"}.get(def.pemberi, "warga")
		for k in Reputasi.UNSUR:
			Reputasi.add(s, k, r.rep * (2.0 if k == main else 0.75))
	if r.has("relasi"):
		s.relations[def.pemberi] = minf(100.0, s.relations.get(def.pemberi, 0.0) + r.relasi)
	if def.has("efek"):
		s.flags[def.efek] = true
	s.bump("misi")
	if s.tracked == qid:
		s.tracked = ""
		for id in s.quests:
			if s.quests[id].st == "aktif":
				s.tracked = id
				break
	return true


## Misi yang bisa diberikan atau diselesaikan NPC ini. Selesai didahulukan.
static func for_npc(s: GameState, npc: String) -> Array:
	var out := []
	for q in Db.quests:
		if q.pemberi != npc:
			continue
		if ready_to_finish(s, q.id):
			out.push_front([q.id, "selesai"])
		elif available(s, q):
			out.append([q.id, "baru"])
	return out


static func marker(s: GameState, npc: String) -> String:
	var l := for_npc(s, npc)
	if s.putusan.any(func(x): return Db.get_def("putusan", x.id).dari == npc):
		return "putusan" if l.is_empty() or l[0][1] != "selesai" else "seru"
	return "" if l.is_empty() else ("seru" if l[0][1] == "selesai" else "tanya")
