class_name Karier
extends RefCounted
## Delapan jenjang dari petani pemula sampai tokoh nasional. Datanya di data/karier.json.


static func now(s: GameState) -> Dictionary:
	return Db.career[clampi(s.karier, 0, Db.career.size() - 1)]


static func next(s: GameState) -> Dictionary:
	return {} if s.karier + 1 >= Db.career.size() else Db.career[s.karier + 1]


## Kemajuan syarat jenjang berikutnya: [[teks, sekarang, target]].
static func progress(s: GameState) -> Array:
	var out := []
	for c in next(s).get("syarat", []):
		out.append([c.teks, minf(floorf(Quests.check(s, c.cek)), c.n), float(c.n)])
	return out


static func ready(s: GameState) -> bool:
	var p := progress(s)
	return not p.is_empty() and p.all(func(e): return e[1] >= e[2])


## Naikkan sejauh syaratnya terpenuhi. Kembali daftar jenjang baru.
static func advance(s: GameState) -> Array:
	var got := []
	while ready(s):
		s.karier += 1
		s.jenjang.append(s.day)
		Sosial.tentang_pemain(s, "jabatan", ["$karier:%d" % s.karier], "pak_rahmat")
		got.append(now(s))
		if int(now(s).get("hadiah", 0)) > 0:
			Economy.earn(s, int(now(s).hadiah), "Hadiah misi", false)
	return got


static func effect(s: GameState, k: String, none: float) -> float:
	return float(now(s).efek.get(k, none))


## Jenjang yang membuka sesuatu, 0 kalau tidak dikunci jenjang.
static func gate(kind: String, id: String) -> int:
	for i in Db.career.size():
		if (Db.career[i].buka as Dictionary).get(kind, []).has(id):
			return i
	return 0


## Alasan terkunci karena jenjang, atau "".
static func block(s: GameState, kind: String, id: String) -> String:
	var g := gate(kind, id)
	return "" if s.karier >= g else Db.t("Jenjang %s") % Db.career[g].nama


static func unlock_names(c: Dictionary) -> Array:
	var out := []
	for kind in c.buka:
		for id in c.buka[kind]:
			out.append(Db.workers.peran[id].nama if kind == "role" else Db.get_def("petak" if kind == "plot" else kind, id).nama)
	return out
