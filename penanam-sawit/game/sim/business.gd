class_name Business
extends RefCounted
## Lahan, dokumen, bangunan, pekerja, kontrak, dan pabrik mini.


# ---------------------------------------------------------------- lahan dan dokumen
static func plot_block(s: GameState, id: String) -> String:
	var p := Db.get_def("plot", id)
	if s.parcels.has(id):
		return Db.t("Sudah milikmu")
	if s.level < int(p.level):
		return Db.t("Butuh level %d") % int(p.level)
	if Karier.block(s, "plot", id) != "":
		return Karier.block(s, "plot", id)
	if p.has("perlu") and not s.has_doc(p.perlu):
		return Db.t("Butuh ") + Db.get_def("doc", p.perlu).nama
	if id == "timur" and not s.flags.get("jembatan", false):
		return Db.t("Jembatan belum diperbaiki")
	if s.money < int(p.harga):
		return Db.t("Uang belum cukup")
	return ""


static func doc_block(s: GameState, id: String) -> String:
	var d := Db.get_def("doc", id)
	if s.docs.has(id):
		return Db.t("Selesai") if int(s.docs[id]) == 0 else Db.t("Diproses, %d hari lagi") % int(s.docs[id])
	if s.level < int(d.level):
		return Db.t("Butuh level %d") % int(d.level)
	for k in d.get("perlu", []):
		if not s.has_doc(k):
			return Db.t("Butuh ") + Db.get_def("doc", k).nama
	if s.lestari < d.get("lestari", 0.0):
		return Db.t("Nilai lestari %d dari %d") % [int(s.lestari), int(d.lestari)]
	if s.bank.size() < int(d.get("sempadan", 0)):
		return Db.t("Pohon sempadan %d dari %d") % [s.bank.size(), int(d.sempadan)]
	if s.reputation < d.get("reputasi", 0.0):
		return Db.t("Reputasi %d dari %d") % [int(s.reputation), int(d.reputasi)]
	if d.get("pajak", false) and int(s.tax.tagihan) > 0:
		return Db.t("Lunasi pajak dulu")
	if s.money < int(d.harga):
		return Db.t("Uang belum cukup")
	return ""


static func request_doc(s: GameState, id: String) -> bool:
	var d := Db.get_def("doc", id)
	if doc_block(s, id) != "" or not Economy.pay(s, int(d.harga), "Administrasi"):
		return false
	s.docs[id] = int(d.hari)
	return true


# ---------------------------------------------------------------- bangunan
static func fac_block(s: GameState, id: String) -> String:
	var f := Db.get_def("fac", id)
	var lv := int(s.fac(id).get("lv", -1))
	if id == "rumah":
		lv = int(s.fac(id).get("lv", 0))
	if lv + 1 >= (f.kapasitas as Array).size():
		return Db.t("Sudah maksimal")
	if s.level < int(f.level) + (maxi(0, lv + 1) * 2 if id != "rumah" else (lv + 1) * 4):
		return Db.t("Butuh level %d") % (int(f.level) + (maxi(0, lv + 1) * 2 if id != "rumah" else (lv + 1) * 4))
	if not s.has_fac(id) and Karier.block(s, "fac", id) != "":
		return Karier.block(s, "fac", id)
	if f.has("perlu") and not s.has_doc(f.perlu):
		return Db.t("Butuh ") + Db.get_def("doc", f.perlu).nama
	if f.has("perlu_bangunan") and not s.has_fac(f.perlu_bangunan):
		return Db.t("Butuh ") + Db.get_def("fac", f.perlu_bangunan).nama
	if s.money < fac_price(s, id):
		return Db.t("Uang belum cukup")
	return ""


static func fac_price(s: GameState, id: String) -> int:
	var f := Db.get_def("fac", id)
	var n: float = f.harga if not s.has_fac(id) and id != "rumah" else f.naik[mini(int(s.fac(id).get("lv", 0)) + 1, f.naik.size() - 1)]
	return int(snappedf(n * Cerita.tetap(s, "bangun"), 1000.0))


static func build(s: GameState, id: String) -> bool:
	if fac_block(s, id) != "" or not Economy.pay(s, fac_price(s, id), "Bangunan"):
		return false
	if s.has_fac(id):
		s.facilities[id].lv = int(s.facilities[id].lv) + 1
	else:
		s.facilities[id] = {"lv": 1 if id == "rumah" else 0, "kondisi": 100.0, "mogok": false}
	return true


static func repair_cost(s: GameState, id: String) -> int:
	var f := Db.get_def("fac", id)
	return int(ceil((100.0 - s.fac(id).kondisi) / 100.0 * f.harga * 0.06 / 500.0)) * 500


static func repair(s: GameState, id: String) -> bool:
	if not s.has_fac(id) or s.fac(id).kondisi >= 99.5 or not Economy.pay(s, repair_cost(s, id), "Perawatan"):
		return false
	s.facilities[id].kondisi = 100.0
	s.facilities[id].mogok = false
	return true


# ---------------------------------------------------------------- pekerja
static func worker_limit(s: GameState) -> int:
	return int(Db.workers.batas_awal) + (4 if s.has_fac("kantor") else 0) + (6 if s.has_fac("mess") else 0) + int(Karier.effect(s, "pekerja", 0.0))


static func make_candidates(s: GameState, rng: RandomNumberGenerator) -> void:
	s.candidates = []
	var roles: Array = []
	for r in Db.workers.peran:
		if s.level >= int(Db.workers.peran[r].level) and Karier.block(s, "role", r) == "":
			roles.append(r)
	var used: Array = s.workers.map(func(w): return w.nama)
	for i in mini(4, roles.size() + 1):
		if roles.is_empty():
			break
		var nm: String = Db.workers.nama[rng.randi() % Db.workers.nama.size()]
		if used.has(nm):
			continue
		used.append(nm)
		var skill := 1 + (1 if rng.randf() < 0.35 else 0) + (1 if rng.randf() < 0.12 else 0)
		var r: String = roles[i % roles.size()] if i < roles.size() else roles[rng.randi() % roles.size()]
		s.candidates.append({"nama": nm, "peran": r, "skill": skill, "gaji": wage(r, skill, float(s.flags.get("upah", 1.0)))})


static func wage(role: String, skill: int, k := 1.0) -> int:
	return int(round(Db.workers.peran[role].gaji * k * (1.0 + Db.workers.upah_naik_per_skill * (skill - 1)) / 500.0)) * 500


static func hire(s: GameState, i: int) -> String:
	if i < 0 or i >= s.candidates.size():
		return Db.t("Pelamar tidak ada")
	if s.workers.size() >= worker_limit(s):
		return Db.t("Tempat kerja penuh. Kantor dan mess menambah batas.")
	if s.candidates[i].peran in ["kebun", "panen", "angkut"] and not s.has_fac("gudang"):
		return Db.t("Bangun gudang dulu supaya pekerja punya tempat menaruh barang")
	var c: Dictionary = s.candidates.pop_at(i)
	s.workers.append({"nama": c.nama, "peran": c.peran, "skill": int(c.skill), "gaji": int(c.gaji), "tenaga": 100.0, "kerja": 0, "libur": false})
	s.bump("rekrut")
	return ""


static func fire(s: GameState, i: int) -> bool:
	if i < 0 or i >= s.workers.size():
		return false
	var cost := int(s.workers[i].gaji) * int(Db.workers.pesangon_hari)
	if not Economy.pay(s, cost, "Gaji"):
		return false
	s.workers.remove_at(i)
	return true


static func crew_bonus(s: GameState) -> float:
	var k := 1.0
	for w in s.workers:
		if w.peran in ["awas", "manajer"] and not w.libur:
			k += Db.workers.peran[w.peran].tenaga * (1.0 + 0.25 * (int(w.skill) - 1))
	return minf(k, 1.6)


static func has_role(s: GameState, role: String) -> bool:
	return s.workers.any(func(w): return w.peran == role and not w.libur)


## Kerja satu hari penuh. Dipanggil saat hari berganti. Kembali ringkasan untuk laporan pagi.
static func workers_day(s: GameState, rng: RandomNumberGenerator) -> Dictionary:
	var rep := {"gaji": 0, "rawat": 0, "panen": 0, "panen_kg": 0.0, "jual": 0, "keluar": "", "mutasi": []}
	var bonus := crew_bonus(s)
	var manager := has_role(s, "manajer")
	for i in range(s.workers.size() - 1, -1, -1):
		var w: Dictionary = s.workers[i]
		if w.libur:
			w.tenaga = minf(100.0, w.tenaga + Db.workers.pulih * (2.0 if s.has_fac("mess") else 1.0))
			if w.tenaga >= 95.0:
				w.libur = false
			continue
		if not Economy.pay(s, int(w.gaji), "Gaji"):
			w["tunggak"] = int(w.get("tunggak", 0)) + 1
			if int(w.tunggak) >= 3:
				rep.keluar = w.nama
				s.workers.remove_at(i)
				Reputasi.add(s, "pekerja", -14.0)
				Reputasi.add(s, "warga", -5.0)
			continue
		w.erase("tunggak")
		rep.gaji += int(w.gaji)
		var role: Dictionary = Db.workers.peran[w.peran]
		var power: float = role.tenaga * (1.0 + 0.3 * (int(w.skill) - 1)) * lerpf(0.5, 1.0, w.tenaga / 100.0) * bonus * float(Musim.def(s).kerja) * (0.8 if not s.ekstrem.is_empty() else 1.0)
		var done := 0
		match str(w.peran):
			"kebun": done = _tend(s, int(power))
			"panen":
				var h := _harvest(s, int(power), rng)
				done = h.n
				rep.panen += h.n
				rep.panen_kg += h.kg
				rep.mutasi.append_array(h.m)
			"angkut":
				var u := _haul(s, power)
				rep.jual += u
				done = 1 if u > 0 else 0
			"mekanik":
				for id in s.facilities:
					var f: Dictionary = s.facilities[id]
					f.kondisi = minf(100.0, f.kondisi + power * 0.5)
					if f.kondisi > 45.0:
						f.mogok = false
				for v in s.garasi():
					s.vehicles[v].kondisi = minf(100.0, s.vehicles[v].kondisi + power * 0.5)
				done = 1
			"admin":
				Buku.catat_semua(s)
				if int(s.tax.tagihan) > 0 and Buku.bayar(s) == "":
					done = 1
		if w.peran == "kebun":
			rep.rawat += done
		w.kerja = int(w.kerja) + done
		s.bump("kerja_pekerja", done)
		w.tenaga = maxf(0.0, w.tenaga - Db.workers.lelah_harian)
		if int(w.kerja) >= int(w.skill) * 160 and int(w.skill) < 5:
			w.skill = int(w.skill) + 1
			w.kerja = 0
			w.gaji = wage(w.peran, w.skill, float(s.flags.get("upah", 1.0)))
		if w.tenaga <= (25.0 if manager else 8.0):
			w.libur = true
			if w.tenaga <= 8.0:
				s.lestari = maxf(0.0, s.lestari - 0.4)
	return rep


static func _tend(s: GameState, limit: int) -> int:
	var list: Array = s.palms.values()
	list.sort_custom(func(a, b): return Growth.care(a) < Growth.care(b))
	var n := 0
	for p: Palm in list:
		if n >= limit:
			break
		var used := false
		if p.weeds > 25.0:
			p.weeds = 0.0
			used = true
		if p.water < 60.0:
			p.water = minf(100.0, p.water + 50.0)
			used = true
		if p.pests > 0.0 and s.store.take("pestisida", 1):
			p.pests = 0.0
			used = true
		if s.settings_work.get("pupuk", true) and p.fertility < 55.0:
			for id in ["kompos", "pupuk", "pupuk_super"]:
				if s.store.take(id, 1):
					p.fertility = minf(100.0, p.fertility + Db.items[id].nilai * Layanan.manjur(s, p.parcel))
					used = true
					break
		if used:
			p.note(s.day, "pekerja")
			n += 1
	return n


static func _harvest(s: GameState, limit: int, rng: RandomNumberGenerator) -> Dictionary:
	var out := {"n": 0, "kg": 0.0, "m": []}
	for p: Palm in s.palms.values():
		if out.n >= limit or s.store.total_kg() >= s.store_capacity() - 45.0:
			break
		if p.is_ripe():
			var lot := Growth.harvest(p, s.day, -4.0, rng)
			s.store.add_lot(lot)
			out.n += 1
			out.kg += lot.kg
			if not lot.m.is_empty():
				out.m.append(lot.m)
			s.bump("panen_pekerja")
			s.bump("panen_pekerja_kg", lot.kg)
			p.note(s.day, "panen")
	return out


static func _haul(s: GameState, limit: float) -> int:
	var buyer: String = s.settings_work.get("jual_ke", "")
	if buyer == "" or (Db.bal.pembeli[buyer].jauh and not s.flags.get("jembatan", false)):
		return 0
	var total := 0
	var left := minf(limit * (3.0 if s.vehicles.has("truk") else (1.6 if s.vehicles.has("pickup") else (1.3 if s.vehicles.has("traktor") else 1.0))), Economy.kuota(s, buyer) - s.market.terjual.get(buyer, 0.0))
	for i in range(s.store.lots.size() - 1, -1, -1):
		if left <= 0.0:
			break
		if not s.store.lots[i].m.is_empty():
			continue
		var r := Economy.sell_lot(s, s.store, i, buyer, left)
		if not r.is_empty():
			left -= r.lot.kg
			total += r.uang
	return total


# ---------------------------------------------------------------- operasi harian bangunan
static func facilities_day(s: GameState, rng: RandomNumberGenerator) -> Dictionary:
	var rep := {"biaya": 0, "olah": 0.0, "cpo": 0.0, "kernel": 0.0, "mogok": []}
	for id in s.facilities:
		var def := Db.get_def("fac", id)
		var f: Dictionary = s.facilities[id]
		if int(def.operasi) == 0:
			continue
		var paid := Economy.pay(s, int(def.operasi), "Operasional")
		if paid:
			rep.biaya += int(def.operasi)
		f.kondisi = maxf(0.0, f.kondisi - def.aus * (1.0 if paid else 3.0))
		if not f.mogok and f.kondisi < 30.0 and rng.randf() < 0.25:
			f.mogok = true
			rep.mogok.append(def.nama)
		if id == "pabrik_mini" and paid and not f.mogok:
			var o: Dictionary = Db.bal.olah
			var cap: float = def.kapasitas[int(f.lv)] * lerpf(0.6, 1.0, f.kondisi / 100.0)
			var done := 0.0
			for i in range(s.store.lots.size() - 1, -1, -1):
				if done >= cap - 0.05:
					break
				if not s.store.lots[i].m.is_empty():
					continue
				var want: float = minf(cap - done, s.store.lots[i].kg)
				if not Economy.pay(s, int(want * o.biaya_per_kg), "Operasional"):
					break
				var lot := s.store.take_lot(i, want)
				done += lot.kg
			if done > 0.0:
				rep.olah = done
				rep.cpo = snappedf(done * o.rendemen_cpo, 0.1)
				rep.kernel = snappedf(done * o.rendemen_kernel, 0.1)
				s.store.add("cpo", rep.cpo)
				s.store.add("kernel", rep.kernel)
				s.store.add("kompos", int(done / 200.0))
				s.bump("olah_kg", done)
				s.lestari = maxf(0.0, s.lestari - Db.bal.lestari.limbah_harian * (0.25 if s.has_doc("kajian_lingkungan") else 1.0))
	return rep


# ---------------------------------------------------------------- kontrak pabrik
## Ukuran kontrak mengikuti jumlah pohon berbuah, bukan level, supaya selalu bisa dikerjakan.
static func make_offer(s: GameState, rng: RandomNumberGenerator) -> void:
	var trees := 0
	for p: Palm in s.palms.values():
		if p.bears():
			trees += 1
	var days := rng.randi_range(4, 7)
	var size := maxf(60.0, trees * 11.0 * days * 0.5 * rng.randf_range(0.7, 1.05))
	var k := Karier.effect(s, "kontrak", 1.0)
	s.offer = {"kg": int(round(size / 10.0)) * 10, "hari": days, "bonus": snappedf(rng.randf_range(1.15, 1.32) + (k - 1.0) * 0.12, 0.01)}


static func accept_offer(s: GameState) -> bool:
	if s.offer.is_empty() or not s.contract.is_empty():
		return false
	s.contract = {"kg": s.offer.kg, "sisa": float(s.offer.kg), "tenggat": s.day + int(s.offer.hari), "bonus": s.offer.bonus}
	s.offer = {}
	return true


## Kembali "selesai", "gagal", atau "".
static func check_contract(s: GameState) -> String:
	if s.contract.is_empty():
		return ""
	if s.contract.sisa <= 0.05:
		var bonus := int(s.contract.kg * Db.bal.pasar.harga_dasar * 0.12)
		s.contract = {}
		Economy.earn(s, bonus, "Kontrak pabrik")
		s.bump("kontrak")
		Reputasi.add(s, "mutu", 7.0)
		Reputasi.add(s, "patuh", 4.0)
		return "selesai"
	if s.day > int(s.contract.tenggat):
		s.contract = {}
		Reputasi.add(s, "mutu", -14.0)
		Reputasi.add(s, "patuh", -8.0)
		return "gagal"
	return ""


# ---------------------------------------------------------------- kendaraan
static func buy_vehicle(s: GameState, id: String) -> String:
	var v := Db.get_def("vehicle", id)
	if s.vehicles.has(id):
		return Db.t("Sudah punya")
	if s.level < int(v.level):
		return Db.t("Butuh level %d") % int(v.level)
	if Karier.block(s, "vehicle", id) != "":
		return Karier.block(s, "vehicle", id)
	if v.has("perlu") and not s.has_fac(v.perlu):
		return Db.t("Butuh ") + Db.get_def("fac", v.perlu).nama
	if not Economy.pay(s, int(v.harga), "Kendaraan"):
		return Db.t("Uang belum cukup")
	s.vehicles[id] = {"bbm": float(v.tangki), "kondisi": 100.0, "mogok": false, "lots": []}
	park(s, id)
	Sosial.tentang_pemain(s, "kendaraan", ["$vehicle:" + id], "andi")
	return ""


## Taruh kendaraan di tempat parkirnya: perahu di dermaga desa, yang lain di depan bengkel.
static func park(s: GameState, id: String) -> void:
	var v: Dictionary = s.vehicles[id]
	var at: Array = Db.map.tambat[1] if Db.get_def("vehicle", id).get("air", false) else [Db.map.tempat.bengkel[0] + 96, Db.map.tempat.bengkel[1] + 16]
	v.x = float(at[0])
	v.y = float(at[1])
	v.arah = 4


static func service_cost(s: GameState, id: String) -> int:
	return int(ceil((100.0 - s.vehicles[id].kondisi) / 10.0)) * int(Db.get_def("vehicle", id).rawat)


static func service(s: GameState, id: String) -> bool:
	if not s.vehicles.has(id) or s.vehicles[id].kondisi > 99.0 or not Economy.pay(s, service_cost(s, id), "Perawatan"):
		return false
	s.vehicles[id].kondisi = 100.0
	s.vehicles[id].mogok = false
	return true
