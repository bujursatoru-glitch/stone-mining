class_name Putusan
extends RefCounted
## Persoalan yang menunggu keputusan pemain. Setiap pilihan punya akibat langsung dan kadang akibat yang datang kemudian.
## Semua tokoh dan peristiwanya fiksi. Baris `fakta` di data adalah keterangan umum tentang dunia nyata.


static func eligible(s: GameState, d: Dictionary) -> bool:
	if s.putusan.any(func(x): return x.id == d.id):
		return false
	for j in range(s.jejak.size() - 1, -1, -1):
		if s.jejak[j].id == d.id:
			if d.get("sekali", false) or s.day - int(s.jejak[j].h) < int(d.get("jeda", 16)):
				return false
			break
	if s.day < int(d.get("mulai_hari", 4)):
		return false
	for k in d.get("syarat", {}):
		var v: Variant = d.syarat[k]
		match k:
			"bangunan":
				if not s.has_fac(v): return false
			"dok":
				if not s.has_doc(v): return false
			"tanpa_dok":
				if s.docs.has(v): return false
			"kabar":
				if not s.events.any(func(e): return (v as Array).has(e.id)): return false
			"lahan":
				if not (v as Array).any(func(x): return s.parcels.has(x)): return false
			"karier":
				if s.karier < int(v): return false
			"tua":
				if s.palms.values().filter(func(p): return p.growth_stage == Palm.TUA).size() < int(v): return false
			"berkendara":
				if s.garasi().is_empty(): return false
			_:
				if not NpcLogic.matches(s, {k: v}, d.dari): return false
	return true


## Undi persoalan baru di pagi hari. Kembali id atau "".
static func roll(s: GameState, rng: RandomNumberGenerator) -> String:
	var cfg: Dictionary = Db.bal.putusan
	if s.putusan.size() >= int(cfg.maks) or rng.randf() > cfg.peluang:
		return ""
	var pool := []
	var total := 0.0
	for d in Db.decisions:
		if eligible(s, d):
			pool.append(d)
			total += float(d.bobot)
	var r := rng.randf() * total
	for d in pool:
		r -= float(d.bobot)
		if r <= 0.0:
			s.putusan.append({"id": d.id, "sisa": int(d.get("tenggat", 2))})
			return d.id
	return ""


## Alasan satu pilihan tidak bisa diambil, atau "".
static func block(s: GameState, p: Dictionary) -> String:
	if s.money < int(p.get("biaya", 0)):
		return Db.t("Uang belum cukup")
	if s.energy < float(p.get("energi", 0)):
		return Db.t("Energi habis")
	for id in p.get("barang", {}):
		if s.bag.count(id) + s.store.count(id) < int(p.barang[id]):
			return Db.t("Butuh %d %s") % [int(p.barang[id]), Db.items[id].nama]
	if p.has("bangunan") and not s.has_fac(p.bangunan):
		return Db.t("Butuh ") + Db.get_def("fac", p.bangunan).nama
	if p.has("dok") and not s.has_doc(p.dok):
		return Db.t("Butuh ") + Db.get_def("doc", p.dok).nama
	return ""


## Ambil pilihan ke-i. Kembali {ok, pesan, hasil: [teks], jam}.
static func choose(s: GameState, id: String, i: int, rng: RandomNumberGenerator) -> Dictionary:
	var d := Db.get_def("putusan", id)
	if not s.putusan.any(func(x): return x.id == id) or i < 0 or i >= d.pilihan.size():
		return {"ok": false, "pesan": Db.t("Sudah diputuskan")}
	var p: Dictionary = d.pilihan[i]
	var why := block(s, p)
	if why != "":
		return {"ok": false, "pesan": why}
	if int(p.get("biaya", 0)) > 0:
		Economy.pay(s, int(p.biaya), str(p.get("kas", "Keputusan")))
	s.energy = maxf(0.0, s.energy - float(p.get("energi", 0)))
	for b in p.get("barang", {}):
		var n := int(p.barang[b])
		var bag_n := mini(n, int(s.bag.count(b)))
		if bag_n > 0: s.bag.take(b, bag_n)
		if n > bag_n: s.store.take(b, n - bag_n)
	_settle(s, id, i)
	var out := apply(s, p.get("akibat", {}), rng)
	if p.has("tunda"):
		s.tunda.append({"id": id, "i": i, "h": s.day + int(p.tunda.hari)})
	s.bump("putusan")
	return {"ok": true, "pesan": p.kabar, "hasil": out, "jam": float(p.get("jam", 0.0))}


static func _settle(s: GameState, id: String, i: int) -> void:
	s.putusan = s.putusan.filter(func(x): return x.id != id)
	s.jejak.append({"h": s.day, "id": id, "i": i})
	if s.jejak.size() > 40:
		s.jejak.pop_front()


## Terapkan akibat. Kembali ringkasan yang bisa ditampilkan.
static func apply(s: GameState, a: Dictionary, rng: RandomNumberGenerator) -> Array:
	var out := []
	for k in a:
		var v: Variant = a[k]
		match k:
			"uang":
				if v > 0:
					Economy.earn(s, int(v), str(a.get("kas", "Keputusan")), false)
				else:
					v = -mini(int(-v), s.money)          # uang tidak pernah menjadi negatif
					Economy.pay(s, int(-v), str(a.get("kas", "Keputusan")))
				out.append(["koin", Fmt.rp_sign(int(v)), v > 0])
			"rep":
				for u in v:
					Reputasi.add(s, u, v[u])
					out.append([Reputasi.ikon(u), "%s %s" % [Reputasi.nama(u), Fmt.sign(v[u])], v[u] > 0])
			"lestari":
				s.lestari = clampf(s.lestari + v, 0.0, 100.0)
				out.append(["daun", Db.t("Lestari %s") % Fmt.sign(v), v > 0])
			"relasi":
				for n in v:
					s.relations[n] = clampf(s.relations.get(n, 0.0) + v[n], 0.0, 100.0)
					out.append(["hati", "%s %s" % [Db.get_def("npc", n).nama, Fmt.sign(v[n])], v[n] > 0])
			"barang":
				for id in v:
					s.bag.add(id, int(v[id]))
					out.append([id, "+%d %s" % [int(v[id]), Db.items[id].nama], true])
			"energi":
				s.energy = clampf(s.energy + v, 0.0, s.max_energy())
			"kabar_pasar":
				s.events.append({"id": v, "sisa": int(Db.get_def("event", v).hari)})
			"hapus_kabar":
				s.events = s.events.filter(func(e): return e.id != v)
				out.append(["cek", Db.t("%s teratasi") % Db.get_def("event", v).nama, true])
			"tenaga":
				for w in s.workers:
					w.tenaga = clampf(w.tenaga + v, 0.0, 100.0)
				if not s.workers.is_empty(): out.append(["pekerja", Db.t("Tenaga pekerja %s") % Fmt.sign(v), v > 0])
			"pohon":
				var n := 0
				for p: Palm in s.palms.values():
					if p.growth_stage == Palm.PEREMAJAAN or v.has("lahan") and not (v.lahan as Array).has(p.parcel) or rng.randf() > v.get("bagian", 1.0):
						continue
					n += 1
					for f in ["water", "fertility", "health", "weeds", "pests"]:
						if v.has(f): p.set(f, clampf(p.get(f) + v[f], 5.0 if f == "health" else 0.0, 100.0))
				if n > 0: out.append(["kebun", Db.t("%d pohon terpengaruh") % n, v.get("health", 0) + v.get("water", 0) + v.get("fertility", 0) - v.get("weeds", 0) - v.get("pests", 0) > 0])
			"kondisi":
				for id in s.vehicles: s.vehicles[id].kondisi = clampf(s.vehicles[id].kondisi + v, 0.0, 100.0)
				out.append(["kendaraan", Db.t("Kondisi kendaraan %s%%") % Fmt.sign(v), v > 0])
			"tandan":
				var lost := 0.0
				for l in s.store.lots:
					var cut := snappedf(l.kg * -v, 0.1)
					l.kg = snappedf(l.kg - cut, 0.1)
					lost += cut
				s.store.lots = s.store.lots.filter(func(l): return l.kg > 0.1)
				if lost > 0.0: out.append(["tbs_normal", "-%s" % Fmt.kg(lost), false])
			"upah":
				s.flags["upah"] = snappedf(float(s.flags.get("upah", 1.0)) * v, 0.001)
				for w in s.workers: w.gaji = int(round(w.gaji * v / 500.0)) * 500
				out.append(["pekerja", Db.t("Upah naik %d%%") % int(round((v - 1.0) * 100.0)), true])
			"tanda":
				s.flags[v] = true
			"hitung":
				s.bump(v)
			"kas":
				pass
			_:
				push_error("Akibat keputusan tidak dikenal: " + k)
	return out


## Pagi hari: akibat tertunda jatuh tempo, tenggat berjalan. Kembali baris kabar.
static func day(s: GameState, rng: RandomNumberGenerator) -> Array:
	var news := []
	for t in s.tunda.duplicate():
		if s.day < int(t.h):
			continue
		s.tunda.erase(t)
		if not Db.has_def("putusan", t.id):
			continue
		var p: Dictionary = Db.get_def("putusan", t.id).pilihan[int(t.i)].get("tunda", {})
		if p.is_empty():
			continue
		var lucky: bool = rng.randf() < p.get("peluang", 1.0)
		var r: Dictionary = p if lucky else p.get("lain", {})
		if r.has("kabar"):
			news.append(r.kabar)
			apply(s, r.get("akibat", {}), rng)
	for x in s.putusan.duplicate():
		x.sisa = int(x.sisa) - 1
		if x.sisa < 0:
			var d := Db.get_def("putusan", x.id)
			_settle(s, x.id, -1)
			news.append(d.diam.kabar)
			apply(s, d.diam.get("akibat", {}), rng)
	return news
