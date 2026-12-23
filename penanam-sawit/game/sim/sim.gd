class_name Sim
extends RefCounted
## Pintu tunggal ke aturan main. Dunia, UI, bot, dan tes memakai fungsi yang sama.

signal kabar(kind: String, data: Dictionary)

const ACTION_TOOL := {"bersihkan": "cangkul", "tanam": "cangkul", "sabit": "sabit", "siram": "gembor", "pupuk": "tabur", "semprot": "semprot", "panen": "egrek", "remaja": "cangkul"}
const TOOL_ORDER := ["auto", "cangkul", "sabit", "gembor", "tabur", "semprot", "egrek", "periksa"]

var s: GameState
var rng := RandomNumberGenerator.new()
var report := {}                 ## laporan pagi terakhir
var selected_seed := "rakyat"

var _queue: Array = []           ## pohon yang belum dihitung untuk jam berjalan
var _env := {}


func _init(state: GameState) -> void:
	s = state
	rng.seed = s.seed_value
	if s.rng_state != 0:
		rng.state = s.rng_state


static func new_game(player: String, farm: String, seed_value: int) -> Sim:
	var st := GameState.new()
	st.seed_value = seed_value
	st.player_name = player
	st.farm_name = farm
	st.money = int(Db.bal.pemain.modal)
	st.energy = Db.bal.pemain.energi
	st.lestari = Db.bal.lestari.awal
	for t in Db.tools:
		st.tools[t] = 0
	st.parcels = ["pemula"]
	st.bag.items = {"pupuk": 4, "nasi": 1, "bibit_rakyat": 1}
	var rumah: Array = Db.map.tempat.rumah
	st.player_pos = Vector2(rumah[0], rumah[1] + 8)
	var sim := Sim.new(st)
	var r := sim.rng
	var spots: Array = Db.get_def("petak", "pemula").titik
	for i in spots.size():
		st.spots["pemula:%d" % i] = 0
	# lima pohon awal: dua matang, satu segera berbuah, dua lagi menyusul
	var first := [[7, 1.0, 45.0], [11, 1.0, 35.0], [6, 0.8, 50.0], [10, 0.62, 28.0], [3, 0.3, 40.0]]
	for i in int(Db.bal.pemain.pohon_awal):
		var p := sim._new_palm("pemula", int(first[i][0]), "rakyat")
		p.growth_stage = Palm.PRODUKTIF
		p.stage_hours = 60.0
		p.age = 300
		p.fruit = first[i][1]
		p.rolled = true
		p.water = 42.0
		p.fertility = 58.0
		p.weeds = first[i][2]
		p.fruit_quality = 66.0
	for i in [2, 5]:
		st.spots["pemula:%d" % i] = 1
	st.weather = "cerah"
	st.weather_next = "hujan"
	for i in 14:
		Economy.new_day(st, r)
	st.market.d = 1.02
	st.market.terjual = {}
	Business.make_offer(st, r)
	sim._spawn_world(true)
	Quests.start(st, "u1")
	sim._discover("normal")
	return sim


func _new_palm(parcel: String, spot: int, seed_type: String) -> Palm:
	var p := Palm.new()
	p.unique_id = s.next_palm_id
	s.next_palm_id += 1
	p.parcel = parcel
	p.spot = spot
	p.seed_type = seed_type
	s.palms[p.key()] = p
	s.spots[p.key()] = 2
	return p


# ---------------------------------------------------------------- waktu
## Majukan waktu nyata. Pohon dihitung bertahap: paling banyak `budget` pohon per panggilan.
func advance(seconds: float, budget := 24) -> void:
	s.play_seconds += seconds
	_drain(budget)
	var h := s.hour + seconds * 24.0 / float(Db.bal.waktu.detik_per_hari)
	if int(h) != int(s.hour):
		_drain(1 << 30)
		s.hour = h
		_hour()
	else:
		s.hour = h


func _hour() -> void:
	if s.hour >= 24.0:
		s.hour -= 24.0
		_new_day()
	_env = WeatherLogic.env(s)
	_queue = s.palms.keys()
	for id in s.vehicles:
		s.vehicles[id].kondisi = maxf(0.0, s.vehicles[id].kondisi - 0.02 * (0.5 if s.has_fac("garasi") else 1.0))
	kabar.emit("jam", {})


func _drain(n: int) -> void:
	while n > 0 and not _queue.is_empty():
		n -= 1
		var k: String = _queue.pop_back()
		var p: Palm = s.palms.get(k)
		if p == null:
			continue
		var r := Growth.tick_hour(p, _env, rng)
		if r != "":
			kabar.emit("pohon", {"key": k, "apa": r})
			if r == "mutasi":
				s.bump("mutasi_muncul")


func settle() -> void:
	_drain(1 << 30)


## Tidur sampai pukul 6. Kembali laporan pagi.
func sleep(fainted := false) -> Dictionary:
	settle()
	var before := s.day
	var guard := 0
	while guard < 48:
		guard += 1
		s.hour = floorf(s.hour) + 1.0
		_hour()
		_drain(1 << 30)
		if int(s.hour) == int(Db.bal.waktu.jam_bangun):
			break
	s.energy = s.max_energy() * (0.55 if fainted else 1.0)
	if not fainted:
		s.bump("tidur")
	if s.day == before and int(report.get("hari", 0)) != s.day:
		report = {"ringkas": true}
	report["pingsan"] = fainted
	var ripe := 0
	for p: Palm in s.palms.values():
		if p.is_ripe():
			ripe += 1
	report["matang"] = ripe
	after()
	return report


func _new_day() -> void:
	s.day += 1
	report = {"hari": s.day, "kabar": []}
	s.weather_prev = s.weather
	s.weather = s.weather_next
	s.weather_next = WeatherLogic.pick(s.month(), rng)
	report["pekerja"] = Business.workers_day(s, rng)
	report["bangunan"] = Business.facilities_day(s, rng)
	for m in report.pekerja.mutasi:
		_record_mutations(m, 0.0)
	Economy.new_day(s, rng)
	var tax := Economy.tax_day(s)
	if tax != "":
		report.kabar.append(tax)
	for id in s.docs:
		if int(s.docs[id]) > 0:
			s.docs[id] = int(s.docs[id]) - 1
			if int(s.docs[id]) == 0:
				report.kabar.append(Db.t("%s selesai diurus.") % Db.get_def("doc", id).nama)
	match Business.check_contract(s):
		"selesai":
			report.kabar.append(Db.t("Kontrak pabrik selesai. Bonus sudah masuk."))
		"gagal":
			report.kabar.append(Db.t("Kontrak pabrik lewat tenggat. Reputasi turun 5."))
	if s.contract.is_empty() and (s.offer.is_empty() or rng.randf() < 0.3):
		Business.make_offer(s, rng)
	if s.day % 3 == 0 or s.candidates.is_empty():
		Business.make_candidates(s, rng)
	_events_day()
	for k in s.palms:
		if rng.randf() < Db.bal.tumbuh.peluang_hama_harian * (1.0 + s.palms[k].weeds / 60.0) and s.palms[k].pests <= 0.0 and s.palms[k].growth_stage < Palm.PEREMAJAAN:
			s.palms[k].pests = 12.0
	_spawn_world(false)
	s.lestari = clampf(s.lestari - s.trash.size() * Db.bal.lestari.turun_sampah * 0.2, 0.0, 100.0)
	s.news = report.kabar.duplicate()


func _events_day() -> void:
	for i in range(s.events.size() - 1, -1, -1):
		var def := Db.get_def("event", s.events[i].id)
		if def.get("siaga", false):
			_fire_check()
		s.events[i].sisa = int(s.events[i].sisa) - 1
		if int(s.events[i].sisa) <= 0:
			s.events.remove_at(i)
	for e in Db.events:
		if e.has("tanggal") and s.date() == int(e.tanggal[0]) and s.month() == int(e.tanggal[1]) - 1:
			_start_event(e)
			return
	if s.events.size() >= 2 or rng.randf() > 0.26:
		return
	var pool := []
	var total := 0.0
	for e in Db.events:
		if e.bobot <= 0 or s.day < int(e.get("mulai_hari", 1)) or s.events.any(func(x): return x.id == e.id):
			continue
		if e.has("cuaca") and not e.cuaca.has(s.weather):
			continue
		if e.get("perlu", "") == "pekerja" and s.workers.is_empty() or e.get("perlu", "") == "pabrik_mini" and not s.has_fac("pabrik_mini"):
			continue
		if e.has("banjir") and not e.banjir.any(func(x): return s.parcels.has(x)):
			continue
		pool.append(e)
		total += e.bobot
	var r := rng.randf() * total
	for e in pool:
		r -= e.bobot
		if r <= 0.0:
			_start_event(e)
			return


func _start_event(e: Dictionary) -> void:
	s.events.append({"id": e.id, "sisa": int(e.hari)})
	report.kabar.append(e.teks)
	s.bump("event")
	if e.has("hama"):
		for p: Palm in s.palms.values():
			if rng.randf() < e.hama and p.growth_stage != Palm.PEREMAJAAN:
				p.pests = maxf(p.pests, 25.0)
	if e.has("banjir"):
		var guard_ := clampf(s.bank.size() / 12.0, 0.0, 1.0)
		for p: Palm in s.palms.values():
			if e.banjir.has(p.parcel):
				p.water = 100.0
				p.health = maxf(10.0, p.health - 32.0 * (1.0 - 0.85 * guard_))
				p.fertility = maxf(0.0, p.fertility - 25.0 * (1.0 - 0.7 * guard_))
	if e.has("sakit") and not s.workers.is_empty():
		var w: Dictionary = s.workers[rng.randi() % s.workers.size()]
		w.tenaga = minf(w.tenaga, 20.0)
		w.libur = true
		report.kabar[-1] = Db.t("%s demam dan istirahat dulu.") % w.nama
	if e.has("rusak") and s.has_fac("pabrik_mini"):
		s.facilities.pabrik_mini.kondisi = maxf(5.0, s.facilities.pabrik_mini.kondisi - e.rusak)


## Saat siaga kebakaran, lahan yang dibiarkan bergulma bisa terbakar kecil. Lahan bersih aman.
func _fire_check() -> void:
	for id in s.parcels:
		var sum := 0.0
		var list := []
		for p: Palm in s.palms.values():
			if p.parcel == id:
				sum += p.weeds
				list.append(p)
		if list.is_empty() or sum / list.size() < 40.0:
			continue
		if rng.randf() < 0.45:
			for i in mini(3, list.size()):
				var p: Palm = list[rng.randi() % list.size()]
				p.health = maxf(8.0, p.health - 38.0)
				p.fruit = minf(p.fruit, 0.4) if p.fruit < 1.0 else 0.4
				p.weeds = 0.0
			s.lestari = maxf(0.0, s.lestari - 5.0)
			report.kabar.append(Db.t("Api kecil di %s sempat membakar gulma dan melukai beberapa pohon. Warga membantu memadamkan.") % Db.get_def("petak", id).nama)
			return


func _spawn_world(first: bool) -> void:
	var pts: Array = Db.map.hutan
	for i in pts.size():
		if s.forage.any(func(f): return int(f.i) == i) or rng.randf() > (0.7 if first else 0.24):
			continue
		var wet := WeatherLogic.is_wet(s.weather) or WeatherLogic.is_wet(s.weather_prev)
		var table := {"rotan": 4, "madu": 3, "damar": 3, "jamur": 7 if wet else 2}
		var total := 0
		for k in table:
			total += table[k]
		var r := rng.randi() % total
		for k in table:
			r -= table[k]
			if r < 0:
				s.forage.append({"i": i, "id": k})
				break
	for i in Db.map.sampah.size():
		if not s.trash.has(i) and s.trash.size() < (7 if first else 8) and rng.randf() < (0.8 if first else 0.12):
			s.trash.append(i)


# ---------------------------------------------------------------- tindakan di kebun
func can_reach_parcel(key: String) -> bool:
	return s.parcels.has(key.get_slice(":", 0))


## Tindakan yang paling masuk akal di titik ini untuk alat terpilih. "" kalau tidak ada.
func suggest(key: String, tool := "auto") -> String:
	if not can_reach_parcel(key):
		return ""
	var st := int(s.spots.get(key, 0))
	if st == 0:
		return "bersihkan" if tool in ["auto", "cangkul"] else ""
	if st == 1:
		return "tanam" if tool in ["auto", "cangkul"] else ""
	var p: Palm = s.palms.get(key)
	if p == null:
		return ""
	match tool:
		"cangkul": return "remaja" if p.growth_stage == Palm.TUA else "periksa"
		"sabit": return "sabit" if p.weeds >= 5.0 else "periksa"
		"gembor": return "siram" if p.water < 95.0 else "periksa"
		"tabur": return "pupuk" if p.fertility < 95.0 else "periksa"
		"semprot": return "semprot" if p.pests > 0.0 else "periksa"
		"egrek": return "panen" if p.is_ripe() else "periksa"
		"periksa": return "periksa"
	if p.is_ripe():
		return "panen"
	if p.pests > 0.0 and s.bag.count("pestisida") > 0:
		return "semprot"
	if p.weeds >= 25.0:
		return "sabit"
	if p.water < 50.0:
		return "siram"
	if p.fertility < 45.0 and fertilizer() != "":
		return "pupuk"
	return "periksa"


func fertilizer() -> String:
	for id in ["kompos", "pupuk", "pupuk_super"]:
		if s.bag.count(id) > 0:
			return id
	return ""


func seed_in_bag() -> String:
	if s.bag.count("bibit_" + selected_seed) > 0:
		return selected_seed
	for d in Db.seeds:
		if s.bag.count(d.item) > 0:
			return d.id
	return ""


func energy_cost(action: String) -> float:
	var t: String = ACTION_TOOL.get(action, "")
	var k := 1.0
	if t != "":
		k = Db.tools[t].tingkat[int(s.tools.get(t, 0))].get("hemat", 1.0)
	return maxf(0.5, Db.bal.energi.get(action, 0) * k)


func _tool(id: String) -> Dictionary:
	return Db.tools[id].tingkat[int(s.tools.get(id, 0))]


func neighbours(key: String, radius := 110.0) -> Array:
	var pid := key.get_slice(":", 0)
	var pts: Array = Db.get_def("petak", pid).titik
	var me: Array = pts[int(key.get_slice(":", 1))]
	var out := []
	for i in pts.size():
		var k := "%s:%d" % [pid, i]
		if k != key and s.palms.has(k) and Vector2(pts[i][0] - me[0], pts[i][1] - me[1]).length() <= radius:
			out.append(k)
	return out


## Alasan tindakan tidak bisa dilakukan, atau "".
func blocked(key: String, action: String) -> String:
	var p: Palm = s.palms.get(key)
	if not can_reach_parcel(key):
		return Db.t("Lahan ini belum milikmu")
	if action in ["sabit", "siram", "pupuk", "semprot", "panen", "remaja"] and p == null:
		return Db.t("Belum ada pohon")
	if action != "periksa" and s.energy < energy_cost(action):
		return Db.t("Energi habis. Makan sesuatu atau tidur dulu.")
	match action:
		"bersihkan":
			if int(s.spots.get(key, 0)) != 0:
				return Db.t("Sudah bersih")
		"tanam":
			if int(s.spots.get(key, 0)) != 1:
				return Db.t("Titik ini belum siap")
			if seed_in_bag() == "":
				return Db.t("Bibit habis. Rina menjualnya di pembibitan.")
		"pupuk":
			if fertilizer() == "":
				return Db.t("Pupuk habis. Bu Sari menjualnya.")
		"semprot":
			if p.pests <= 0.0:
				return Db.t("Tidak ada hama")
			if s.bag.count("pestisida") < 1:
				return Db.t("Pengendali hama habis. Bu Sari menjualnya.")
		"panen":
			if not p.is_ripe():
				return Db.t("Belum matang")
			if s.bag.total_kg() >= s.capacity():
				return Db.t("Muatan penuh. Jual atau simpan dulu.")
		"remaja":
			if p.growth_stage != Palm.TUA:
				return Db.t("Hanya sawit tua yang diremajakan")
	return ""


## Jalankan satu tindakan. Kembali {ok, pesan, ...}.
func act(key: String, action: String) -> Dictionary:
	if action == "periksa" or action == "":
		return {"ok": false, "pesan": ""}
	var why := blocked(key, action)
	if why != "":
		return {"ok": false, "pesan": why}
	settle()
	s.energy = maxf(0.0, s.energy - energy_cost(action))
	var x: Dictionary = Db.bal.xp
	var p: Palm = s.palms.get(key)
	var out := {"ok": true, "pesan": "", "aksi": action, "juga": []}
	match action:
		"bersihkan":
			s.spots[key] = 1
			gain_xp(x.rawat)
		"tanam":
			var sd := seed_in_bag()
			s.bag.take("bibit_" + sd, 1)
			_new_palm(key.get_slice(":", 0), int(key.get_slice(":", 1)), sd)
			s.bump("tanam")
			gain_xp(x.tanam)
		"sabit", "siram", "semprot":
			var targets := [key]
			var tl := _tool(ACTION_TOOL[action])
			if int(tl.get("luas", 0)) > 0:
				targets.append_array(neighbours(key))
			if action == "semprot":
				s.bag.take("pestisida", 1)
			for k in targets:
				var q: Palm = s.palms[k]
				var useful := false
				match action:
					"sabit":
						useful = q.weeds >= 5.0
						q.weeds = 0.0
					"siram":
						useful = q.water < 95.0
						q.water = minf(100.0, q.water + tl.nilai)
					"semprot":
						useful = q.pests > 0.0
						q.pests = 0.0
				if useful:
					s.bump(action)
					gain_xp(x.rawat)
					if k != key:
						out.juga.append(k)
		"pupuk":
			var id := fertilizer()
			s.bag.take(id, 1)
			p.fertility = minf(100.0, p.fertility + Db.items[id].nilai * _tool("tabur").bonus)
			s.bump("pupuk")
			gain_xp(x.rawat)
		"panen":
			var lot := Growth.harvest(p, s.day, _tool("egrek").mutu, rng)
			s.bag.add_lot(lot)
			s.bump("panen")
			s.bump("panen_kg", lot.kg)
			gain_xp(x.panen)
			out["lot"] = lot
			out["baru"] = _record_mutations(lot.m, lot.kg)
		"remaja":
			p.growth_stage = Palm.PEREMAJAAN
			p.stage_hours = 0.0
			p.age = 0
			p.fruit = 0.0
			p.mutation_ids = []
			p.rolled = false
			p.health = 90.0
			p.weeds = 0.0
			p.pests = 0.0
			p.fertility = minf(100.0, p.fertility + 30.0)
			s.bump("remaja")
			s.lestari = minf(100.0, s.lestari + 0.6)
			gain_xp(x.tanam * 2)
	after()
	return out


func _discover(id: String) -> bool:
	if s.dex.has(id):
		return false
	s.dex[id] = {"hari": s.day, "n": 0, "kg": 0.0}
	return true


## Catat temuan. Kembali {jenis: [id baru], kombinasi: bool}.
func _record_mutations(ids: Array, kg: float) -> Dictionary:
	var fresh := []
	for id in (ids if not ids.is_empty() else ["normal"]):
		if _discover(id):
			fresh.append(id)
		s.dex[id].n = int(s.dex[id].n) + 1
		s.dex[id].kg = snappedf(s.dex[id].kg + kg, 0.1)
		if id != "normal":
			s.bump("mut_" + id)
	var combo := false
	if ids.size() > 1:
		var k := Mutation.combo_key(ids)
		if not s.combos.has(k):
			s.combos[k] = s.day
			combo = true
			gain_xp(Db.bal.xp.kombinasi_baru)
	if not fresh.is_empty():
		gain_xp(Db.bal.xp.mutasi_baru * fresh.size())
		kabar.emit("mutasi_baru", {"ids": fresh})
		if s.dex.size() == Db.muts.size():
			s.flags["gelar_dex"] = true
			kabar.emit("toast", {"teks": Db.t("SAWITDEX lengkap! Gelar baru: Penjaga Warna Sotek"), "ikon": "mahkota"})
	return {"jenis": fresh, "kombinasi": combo}


# ---------------------------------------------------------------- dunia
func pick_forage(i: int) -> Dictionary:
	for f in s.forage:
		if int(f.i) == i:
			if s.energy < Db.bal.energi.pungut:
				return {"ok": false, "pesan": Db.t("Energi habis")}
			s.forage.erase(f)
			s.energy -= Db.bal.energi.pungut
			s.bag.add(f.id, 1)
			s.bump("pungut")
			gain_xp(Db.bal.xp.pungut)
			after()
			return {"ok": true, "item": f.id}
	return {"ok": false, "pesan": ""}


func pick_trash(i: int) -> Dictionary:
	if not s.trash.has(i):
		return {"ok": false, "pesan": ""}
	if s.energy < Db.bal.energi.pungut:
		return {"ok": false, "pesan": Db.t("Energi habis")}
	s.trash.erase(i)
	s.energy -= Db.bal.energi.pungut
	s.lestari = minf(100.0, s.lestari + Db.bal.lestari.per_sampah)
	s.bump("sampah")
	gain_xp(Db.bal.xp.sampah)
	after()
	return {"ok": true}


func plant_bank(i: int) -> Dictionary:
	if s.bank.has(str(i)):
		return {"ok": false, "pesan": ""}
	if s.bag.count("bibit_pohon") < 1:
		return {"ok": false, "pesan": Db.t("Butuh bibit pohon sungai. Rina menjualnya.")}
	if s.energy < Db.bal.energi.tanam_sempadan:
		return {"ok": false, "pesan": Db.t("Energi habis")}
	s.bag.take("bibit_pohon", 1)
	s.energy -= Db.bal.energi.tanam_sempadan
	s.bank[str(i)] = s.day
	s.lestari = minf(100.0, s.lestari + Db.bal.lestari.per_sempadan)
	s.reputation = minf(100.0, s.reputation + 0.5)
	s.bump("sempadan")
	gain_xp(Db.bal.xp.sempadan)
	after()
	return {"ok": true}


func eat(id: String) -> bool:
	var e: float = Db.items.get(id, {}).get("energi", 0)
	if e <= 0.0 or s.energy >= s.max_energy() or not s.bag.take(id, 1):
		return false
	s.energy = minf(s.max_energy(), s.energy + e)
	return true


# ---------------------------------------------------------------- jual beli
func price_of(id: String) -> int:
	var it: Dictionary = Db.items[id]
	var seller: String = {"sari": "bu_sari", "rina": "rina", "andi": "andi"}.get(it.get("toko", ""), "")
	var k := s.event_effect("bbm") if id == "bbm" else 1.0
	return int(ceil(it.get("harga", 0) * k * NpcLogic.discount(s, seller) / 100.0)) * 100


func buy(id: String, n: int, to_store := false) -> String:
	var it: Dictionary = Db.items.get(id, {})
	if n <= 0 or not it.has("harga") or it.get("toko", "") == "":
		return Db.t("Barang tidak dijual")
	if s.level < int(it.level):
		return Db.t("Butuh level %d") % int(it.level)
	if to_store and not s.has_fac("gudang"):
		return Db.t("Belum punya gudang")
	if not Economy.pay(s, price_of(id) * n, "Bibit" if it.has("bibit") else ("Bahan bakar" if id == "bbm" else "Belanja")):
		return Db.t("Uang belum cukup")
	(s.store if to_store else s.bag).add(id, n)
	after()
	return ""


func sell_item(id: String, n: int) -> int:
	var price := int(Db.items.get(id, {}).get("jual", 0))
	if price <= 0 or n <= 0 or not s.bag.take(id, n):
		return 0
	Economy.earn(s, price * n, "Hasil hutan")
	after()
	return price * n


func sell(inv: Inventory, index: int, buyer: String, kg := INF) -> Dictionary:
	var r := Economy.sell_lot(s, inv, index, buyer, kg)
	if not r.is_empty():
		gain_xp(r.uang / 10000.0 * Db.bal.xp.jual_per_10rb)
		_finish_contract()
		after()
	return r


## Jual semua lot. mutated=false hanya menjual yang normal.
func sell_all(inv: Inventory, buyer: String, mutated := true) -> Dictionary:
	var kg := 0.0
	var uang := 0
	for i in range(inv.lots.size() - 1, -1, -1):
		if not mutated and not inv.lots[i].m.is_empty():
			continue
		var r := Economy.sell_lot(s, inv, i, buyer)
		if not r.is_empty():
			kg += r.lot.kg
			uang += r.uang
	if uang > 0:
		gain_xp(minf(400.0, uang / 10000.0 * Db.bal.xp.jual_per_10rb))
		_finish_contract()
		after()
	return {"kg": kg, "uang": uang}


func _finish_contract() -> void:
	if Business.check_contract(s) == "selesai":
		kabar.emit("toast", {"teks": Db.t("Kontrak pabrik selesai. Bonus masuk!"), "ikon": "cek"})


## Pindahkan lot antara tas dan gudang dengan batas muatan.
func move_lot(from_bag: bool, i: int, kg := INF) -> float:
	var a := s.bag if from_bag else s.store
	var b := s.store if from_bag else s.bag
	if i < 0 or i >= a.lots.size():
		return 0.0
	var room := (s.store_capacity() if from_bag else s.capacity()) - b.total_kg()
	var amount := minf(minf(kg, a.lots[i].kg), room)
	if amount < 0.1:
		return 0.0
	var l := a.take_lot(i, amount)
	b.add_lot(l)
	return l.get("kg", 0.0)


func move_item(from_bag: bool, id: String, n: int) -> bool:
	if not s.has_fac("gudang"):
		return false
	var a := s.bag if from_bag else s.store
	var b := s.store if from_bag else s.bag
	if not a.take(id, n):
		return false
	b.add(id, n)
	return true


func upgrade_block(id: String) -> String:
	var lv := int(s.tools.get(id, 0)) + 1
	var t: Array = Db.tools[id].tingkat
	if lv >= t.size():
		return Db.t("Sudah maksimal")
	if s.level < int(t[lv].get("level", 1)):
		return Db.t("Butuh level %d") % int(t[lv].level)
	return "" if s.money >= int(t[lv].harga) else Db.t("Uang belum cukup")


func upgrade_tool(id: String) -> bool:
	if upgrade_block(id) != "" or not Economy.pay(s, int(Db.tools[id].tingkat[int(s.tools[id]) + 1].harga), "Alat"):
		return false
	s.tools[id] = int(s.tools[id]) + 1
	after()
	return true


func buy_plot(id: String) -> bool:
	if Business.plot_block(s, id) != "" or not Economy.pay(s, int(Db.get_def("plot", id).harga), "Lahan"):
		return false
	s.parcels.append(id)
	var n: int = Db.get_def("petak", id).titik.size()
	for i in n:
		var k := "%s:%d" % [id, i]
		s.spots[k] = 0
		if Db.get_def("plot", id).get("tua", false):
			var p := _new_palm(id, i, "rakyat")
			p.growth_stage = Palm.TUA
			p.age = 2000 + rng.randi() % 400
			p.weeds = rng.randf_range(20, 60)
			p.water = 60.0
			p.fertility = 30.0
			p.health = 55.0
			p.fruit = rng.randf()
			p.rolled = p.fruit >= 0.5
	gain_xp(Db.bal.xp.bangun)
	after()
	return true


func build(id: String) -> bool:
	if not Business.build(s, id):
		return false
	gain_xp(Db.bal.xp.bangun)
	after()
	return true


func request_doc(id: String) -> bool:
	var ok := Business.request_doc(s, id)
	after()
	return ok


func set_vehicle(id: String) -> String:
	if id != "" and not s.vehicles.has(id):
		return Db.t("Belum punya")
	var before := s.active_vehicle
	s.active_vehicle = id
	if s.bag.total_kg() > s.capacity() + 0.05:
		s.active_vehicle = before
		return Db.t("Muatanmu terlalu berat untuk pindah. Jual atau simpan dulu.")
	return ""


## Catat jarak berkendara dalam pixel. Kembali pengali laju (0 kalau kehabisan bahan bakar).
func drive(px: float) -> void:
	if s.active_vehicle == "" or px <= 0.0:
		return
	var def := Db.get_def("vehicle", s.active_vehicle)
	var v: Dictionary = s.vehicles[s.active_vehicle]
	var m := px / 12.0
	s.bump("jarak", m)
	v.bbm = maxf(0.0, v.bbm - m / 1000.0 * def.liter_km)
	v.kondisi = maxf(0.0, v.kondisi - m / 1000.0 * 1.1 * (0.5 if s.has_fac("garasi") else 1.0))


func vehicle_speed(on_road: bool) -> float:
	var def := Db.get_def("vehicle", s.active_vehicle)
	var v: Dictionary = s.vehicles[s.active_vehicle]
	var k: float = def.laju * (1.0 if on_road else def.offroad)
	k *= Db.weather.jenis[s.weather].jalan * (s.event_effect("jalan") if on_road else 1.0)
	if def.tangki > 0 and v.bbm <= 0.0:
		return 70.0
	return maxf(90.0, k * (1.0 if v.kondisi > 25.0 else 0.65))


func refuel() -> bool:
	if s.active_vehicle == "":
		return false
	var def := Db.get_def("vehicle", s.active_vehicle)
	var v: Dictionary = s.vehicles[s.active_vehicle]
	if def.tangki <= 0 or v.bbm >= def.tangki - 0.5 or not s.bag.take("bbm", 1):
		return false
	v.bbm = minf(def.tangki, v.bbm + 10.0)
	return true


func ojek(place: String) -> bool:
	if not Economy.pay(s, int(Db.bal.ojek.harga), "Ojek"):
		return false
	advance(Db.bal.ojek.jam * Db.bal.waktu.detik_per_hari / 24.0, 1 << 30)
	s.player_pos = Vector2(Db.map.tempat[place][0], Db.map.tempat[place][1])
	return true


# ---------------------------------------------------------------- warga
## Sapa NPC. Kembali {teks, misi: [[id, "selesai"|"baru"]], pertama: bool}.
func talk(npc_id: String, turn := 0) -> Dictionary:
	var npc := Db.get_def("npc", npc_id)
	var first := int(s.talked.get(npc_id, 0)) != s.day
	if first:
		s.talked[npc_id] = s.day
		var fest := s.events.any(func(e): return e.id == "festival")
		s.relations[npc_id] = minf(100.0, s.relations.get(npc_id, 0.0) + (8.0 if fest else 3.0))
		s.bump("sapa")
		if fest:
			s.reputation = minf(100.0, s.reputation + 1.0)
	for id in s.quests:
		if s.quests[id].st != "aktif":
			continue
		for st in Db.get_def("quest", id).langkah:
			if st.has("temui") and st.temui.has(npc_id) and not s.quests[id].temui.has(npc_id):
				s.quests[id].temui.append(npc_id)
	var out := {"teks": NpcLogic.line(s, npc, turn), "misi": Quests.for_npc(s, npc_id), "pertama": first}
	after()
	return out


func gift(npc_id: String, item: String) -> Dictionary:
	if int(s.gifted.get(npc_id, 0)) == s.day:
		return {"ok": false, "pesan": Db.t("Cukup satu hadiah sehari")}
	if not s.bag.take(item, 1):
		return {"ok": false, "pesan": Db.t("Barangnya tidak ada")}
	s.gifted[npc_id] = s.day
	var loved: bool = Db.get_def("npc", npc_id).suka == item
	s.relations[npc_id] = minf(100.0, s.relations.get(npc_id, 0.0) + (12.0 if loved else 4.0))
	after()
	return {"ok": true, "suka": loved}


func finish_quest(id: String) -> bool:
	if not Quests.finish(s, id):
		return false
	gain_xp(Db.get_def("quest", id).hadiah.get("xp", 0))
	kabar.emit("misi_selesai", {"id": id})
	after()
	return true


func start_quest(id: String) -> void:
	Quests.start(s, id)
	kabar.emit("misi_baru", {"id": id})


func award_ready() -> bool:
	return s.quests.get("u11", {}).get("st", "") == "aktif"


func receive_award() -> void:
	s.bump("penghargaan")
	s.reputation = 100.0
	finish_quest("u11")


# ---------------------------------------------------------------- kemajuan
static func xp_need(level: int) -> int:
	return int(round(Db.bal.level.dasar * pow(Db.bal.level.naik, level - 1)))


func gain_xp(n: float) -> void:
	s.xp += int(ceil(n))
	while s.level < int(Db.bal.level.maks) and s.xp >= xp_need(s.level):
		s.xp -= xp_need(s.level)
		s.level += 1
		kabar.emit("level", {"level": s.level, "buka": unlocks(s.level)})


static func unlocks(lv: int) -> Array:
	var out := []
	for d in Db.seeds:
		if int(d.level) == lv: out.append(d.nama)
	for id in Db.items:
		if not Db.items[id].has("bibit") and Db.items[id].get("toko", "") != "" and int(Db.items[id].level) == lv: out.append(Db.items[id].nama)
	for d in Db.plots:
		if int(d.level) == lv: out.append(Db.get_def("petak", d.id).nama)
	for d in Db.vehicles:
		if int(d.level) == lv: out.append(d.nama)
	for d in Db.facilities:
		if int(d.level) == lv: out.append(d.nama)
	for d in Db.docs:
		if int(d.level) == lv: out.append(d.nama)
	for r in Db.workers.peran:
		if int(Db.workers.peran[r].level) == lv: out.append(Db.workers.peran[r].nama)
	for t in Db.tools:
		for l in Db.tools[t].tingkat.size():
			if int(Db.tools[t].tingkat[l].get("level", 0)) == lv: out.append(Db.t("%s tingkat %d") % [Db.tools[t].nama, l + 1])
	return out


## Periksa pencapaian setelah setiap perubahan.
func after() -> void:
	s.rng_state = rng.state
	for a in Db.achievements:
		if s.achievements.has(a.id):
			continue
		var v: float = s.stat(a.syarat.stat) if a.syarat.has("stat") else Quests.check(s, a.syarat.cek)
		if v >= a.syarat.n:
			s.achievements[a.id] = s.day
			if int(a.hadiah) > 0:
				Economy.earn(s, int(a.hadiah), "Pencapaian", false)
			kabar.emit("capaian", {"id": a.id})
	if s.quests.has(s.tracked) and not s.flags.get("siap_" + s.tracked, false) and Quests.ready_to_finish(s, s.tracked):
		s.flags["siap_" + s.tracked] = true
		kabar.emit("misi_siap", {"id": s.tracked})
	kabar.emit("ubah", {})
