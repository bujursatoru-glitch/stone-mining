class_name Tujuan
extends RefCounted
## Tempat yang perlu didatangi untuk misi yang dilacak.


## Titik yang ditandai pemain di peta. Terhapus sendiri setelah sampai.
static func penanda(w: World) -> Vector2:
	var id := w.sim.s.penanda
	if id == "":
		return Vector2.INF
	var p := Tempat.titik(id)
	if p == Vector2.INF or p.distance_to(w.player.pos) < 100.0:
		w.sim.s.penanda = ""
		if p != Vector2.INF:
			w.pesan.emit(Db.t("Sampai di tempat yang kamu tandai"), "seru")
		return Vector2.INF
	return p


static func of(w: World) -> Vector2:
	var s := w.sim.s
	var id := s.tracked
	if id == "" or s.quests.get(id, {}).get("st", "") != "aktif":
		# tidak ada misi aktif: tunjuk pemberi misi utama berikutnya
		for q in Db.quests:
			if q.get("utama", false) and Quests.available(s, q):
				return _npc(w, q.pemberi)
		return Vector2.INF
	if Quests.ready_to_finish(s, id):
		return _npc(w, Db.get_def("quest", id).pemberi)
	var def := Db.get_def("quest", id)
	for i in def.langkah.size():
		var p := Quests.progress(s, id, i)
		if p[0] < p[1]:
			var st: Dictionary = def.langkah[i]
			if st.get("stat", "") == "panen" or (st.get("stat", "") in ["sabit", "siram"]):
				return _palm(w, st.stat)
			if st.has("temui"):
				for n in st.temui:
					if not s.quests[id].temui.has(n):
						return _npc(w, n)
			return Tempat.titik(st.tuju)
	return Vector2.INF


static func _npc(w: World, id: String) -> Vector2:
	for n in w.npcs:
		if n.id == id:
			return n.pos
	return Vector2.INF


static func _palm(w: World, need: String) -> Vector2:
	var best := Vector2.INF
	var top := INF
	for k in w.sim.s.palms:
		var p: Palm = w.sim.s.palms[k]
		if (need == "panen" and p.is_ripe()) or (need == "sabit" and p.weeds >= 5.0) or (need == "siram" and p.water < 95.0):
			var d: float = w.palms[k].position.distance_to(w.player.pos)
			if d < top:
				top = d
				best = w.palms[k].position
	return best
