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
var _kumpul := {}                ## pertemuan warga jam ini yang belum selesai dihitung
var _env := {}
var _tidur := false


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
	Bedeng.piket_tanam(st)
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
		p.stage_hours = 170.0
		p.age = 650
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
	if not _kumpul.is_empty() and Sosial.cicil(s, _kumpul, 10):
		_kumpul = {}
	var h := s.hour + seconds * 24.0 / float(Db.bal.waktu.detik_per_hari)
	Batin.cicil(s, seconds * 24.0 / float(Db.bal.waktu.detik_per_hari))
	if int(h) != int(s.hour):
		settle()
		s.hour = h
		_hour()
	else:
		s.hour = h
	Kejadian.maju(self)


func _hour() -> void:
	if s.hour >= 24.0:
		s.hour -= 24.0
		_new_day()
	var apa := WeatherLogic.jam(s)
	if apa != "": kabar.emit("langit", {"apa": apa})
	if not _tidur:
		Istirahat.jam(s)
		Badan.jam(s)
		_kesehatan()
	Cucian.jam(self)
	Kafe.jam(self)
	Musim.jam(s)
	Ternak.jam(s)
	if _tidur: Sosial.jam(s)
	else: _kumpul = Sosial.siapkan(s)
	Acara.jam(self)
	Dunia.jam(self)
	Cerita.periksa(self)
	Hp.jam(self)
	Toktok.jam(self)
	if not _tidur: Dramok.jam(self)
	if _tidur:
		Kejadian.maju(self)
	s.basah = WeatherLogic.wetness(s)
	_env = WeatherLogic.env(s)
	_queue = s.palms.keys()
	for id in s.vehicles:
		s.vehicles[id].kondisi = maxf(0.0, s.vehicles[id].kondisi - 0.02 * (0.5 if s.has_fac("garasi") else 1.0))
	kabar.emit("jam", {})


## Kehujanan tanpa jas hujan, kurang tidur, dan bekerja sampai habis tenaga bisa berujung demam.
func _kesehatan() -> void:
	if not s.sakit.is_empty() or s.vitamin >= s.day or s.day < 4:
		return
	var p := 0.0
	if s.condition() == "kuyup": p += 0.012
	if s.utang >= 2.0: p += 0.008
	if s.energy < s.max_energy() * 0.12: p += 0.010
	if Badan.nilai(s, "b") < 12.0: p += 0.004
	if p > 0.0 and rng.randf() < p * Badan.rawan(s):
		jatuh_sakit("demam", 3)


func jatuh_sakit(jenis: String, hari: int) -> void:
	s.sakit = {"jenis": jenis, "sisa": hari, "ringan": false}
	s.energy = minf(s.energy, s.max_energy())
	var dana := Kopdes.darurat(s)
	if dana > 0:
		s.news.append(Db.t("Dana darurat koperasi %s sudah kamu terima.") % Fmt.rp(dana))
	kabar.emit("toast", {"teks": Db.t("Badanmu panas dan pegal. Berobat ke puskesmas atau minum obat.") if jenis == "demam" else Db.t("Kamu cedera ringan. Berobat ke puskesmas atau rumah sakit."), "ikon": "kesehatan"})


func _drain(n: int) -> void:
	while n > 0 and not _queue.is_empty():
		n -= 1
		var k: String = _queue.pop_back()
		var p: Palm = s.palms.get(k)
		if p == null:
			continue
		_env["tanah"] = Tanah.laju(s, p.parcel)
		_env["mutu_tanah"] = Tanah.mutu(s, p.parcel)
		var r := Growth.tick_hour(p, _env, rng)
		if r != "":
			kabar.emit("pohon", {"key": k, "apa": r})
			if r == "mutasi":
				s.bump("mutasi_muncul")


func settle() -> void:
	_drain(1 << 30)
	Sosial.cicil(s, _kumpul, 1 << 30)
	_kumpul = {}


## Tidur sampai pagi. Kembali laporan pagi. `tempat` menentukan mutu istirahatnya.
func sleep(fainted := false, tempat := "rumah") -> Dictionary:
	settle()
	var sampai := int(Istirahat.bangun(s))
	var lama := fposmod(sampai - s.hour, 24.0)
	if lama == 0.0: lama = 24.0
	_tidur = true
	var before := s.day
	var guard := 0
	while guard < 48:
		guard += 1
		s.hour = floorf(s.hour) + 1.0
		_hour()
		_drain(1 << 30)
		if int(s.hour) == sampai:
			break
	_tidur = false
	Badan.malam(s, lama)
	var pulih := Istirahat.pulih(s, lama, float(Istirahat.TEMPAT.get(tempat, 1.0)), fainted)
	if fainted:
		Sosial.tentang_pemain(s, "pingsan", [], "bang_somad")
	if not fainted:
		s.bump("tidur")
	elif s.sakit.is_empty() and s.vitamin < s.day and rng.randf() < 0.45:
		jatuh_sakit("demam", 2)
	if s.day == before and int(report.get("hari", 0)) != s.day:
		report = {"ringkas": true}
	report["pingsan"] = fainted
	report["tidur"] = pulih
	var ripe := 0
	for p: Palm in s.palms.values():
		if p.is_ripe():
			ripe += 1
	report["matang"] = ripe
	after()
	return report


func _new_day() -> void:
	var giliran := Tugas.dari(s, "kerja")
	Tugas.hari(self)
	s.day += 1
	report = {"hari": s.day, "kabar": []}
	if giliran != "":
		report.kabar.append(Db.t("Giliran kerja kemarin tidak selesai: %s.") % Kerja.def(giliran).nama)
	s.weather_prev = WeatherLogic.tadi(s)
	s.weather = s.weather_next
	report.kabar.append_array(Musim.hari(s, rng))
	s.weather_next = Musim.cuaca(s, rng)
	report["pekerja"] = Business.workers_day(s, rng)
	report["bangunan"] = Business.facilities_day(s, rng)
	for m in report.pekerja.mutasi:
		_record_mutations(m, 0.0)
	Economy.new_day(s, rng)
	Sosial.hari(s)
	Batin.hari(s)
	Batin.desas_hari(s)
	var griya := Griya.maju(s, Griya.HARIAN)
	if griya != "":
		report.kabar.append(griya)
	report.kabar.append_array(Layanan.hari(s, rng))
	var mt := Layanan.mitra_cek(s)
	if mt != "":
		report.kabar.append(mt)
	report.kabar.append_array(Buku.hari(s))
	report.kabar.append_array(Kopdes.hari(s))
	report.kabar.append_array(Kredit.hari(s))
	report.kabar.append_array(Properti.hari(s, rng))
	report.kabar.append_array(Ternak.hari(s, rng))
	Tanah.hari(s)
	report.kabar.append_array(Bedeng.hari(s, WeatherLogic.is_wet(s.weather_prev)))
	report.kabar.append_array(Mbg.hari(s))
	report.kabar.append_array(Sekolah.hari(s))
	report.kabar.append_array(Acara.hari(s))
	report.kabar.append_array(Kejadian.hari(self))
	report.kabar.append_array(Kasus.hari(self))
	report.kabar.append_array(Siaga.hari(self))
	report.kabar.append_array(Suara.hari(self))
	report.kabar.append_array(Kunjungan.hari(self))
	report.kabar.append_array(Cerita.hari(self))
	report.kabar.append_array(Dunia.hari(self))
	WeatherLogic.rencana(s)
	Hp.hari(self)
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
	report["reputasi"] = s.reputation
	report.kabar.append_array(Putusan.day(s, rng))
	Reputasi.day(s)
	_events_day()
	var ask := Putusan.roll(s, rng)
	if ask != "":
		report.kabar.append(Db.t("%s menunggu keputusanmu: %s.") % [Db.get_def("npc", Db.get_def("putusan", ask).dari).nama, Db.get_def("putusan", ask).judul])
	for k in s.palms:
		if rng.randf() < Db.bal.tumbuh.peluang_hama_harian * Ternak.jasa(s, "hama") * (1.0 + s.palms[k].weeds / 60.0) and s.palms[k].pests <= 0.0 and s.palms[k].growth_stage < Palm.PEREMAJAAN:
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
	Dunia.catat(s, "e:" + e.id)
	report.kabar.append(e.teks)
	Kejadian.dari_peristiwa(self, e.id)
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
		_dana_darurat()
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
			Reputasi.add(s, "alam", -4.0)
			report.kabar.append(Db.t("Api kecil di %s sempat membakar gulma dan melukai beberapa pohon. Warga membantu memadamkan.") % Db.get_def("petak", id).nama)
			_dana_darurat()
			return


func _dana_darurat() -> void:
	var dana := Kopdes.darurat(s)
	if dana > 0:
		report.kabar.append(Db.t("Dana darurat koperasi %s sudah kamu terima.") % Fmt.rp(dana))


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
	if s.condition() == "kuyup":
		k *= Db.bal.kerja.kuyup
	if s.vehicles.has("mobil") and Vector2(s.vehicles.mobil.get("x", -1e6), s.vehicles.mobil.get("y", 0.0)).distance_to(s.player_pos) < Db.bal.kerja.jangkau_mobil:
		k *= Db.bal.kerja.dekat_mobil
	return maxf(0.5, Db.bal.energi.get(action, 0) * k * Badan.boros(s))


func _tool(id: String) -> Dictionary:
	return Db.tools[id].tingkat[int(s.tools.get(id, 0))]


func neighbours(key: String, radius := 122.0) -> Array:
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
			if s.bag.total_kg() >= s.capacity() and not stow():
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
	Badan.kerja(s)
	var x: Dictionary = Db.bal.xp
	var p: Palm = s.palms.get(key)
	var out := {"ok": true, "pesan": "", "aksi": action, "juga": []}
	var fert := fertilizer()
	match action:
		"bersihkan":
			s.spots[key] = 1
			gain_xp(x.rawat)
		"tanam":
			var sd := seed_in_bag()
			s.bag.take("bibit_" + sd, 1)
			_new_palm(key.get_slice(":", 0), int(key.get_slice(":", 1)), sd).note(s.day, "tanam")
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
					q.note(s.day, action)
					s.bump(action)
					gain_xp(x.rawat)
					if k != key:
						out.juga.append(k)
		"pupuk":
			var id := fertilizer()
			s.bag.take(id, 1)
			p.fertility = minf(100.0, p.fertility + Db.items[id].nilai * _tool("tabur").bonus * Layanan.manjur(s, p.parcel))
			p.note(s.day, "pupuk")
			s.bump("pupuk")
			gain_xp(x.rawat)
		"panen":
			var lot := Growth.harvest(p, s.day, _tool("egrek").mutu, rng)
			s.bag.add_lot(lot)
			s.bump("panen")
			s.bump("panen_kg", lot.kg)
			p.note(s.day, "panen")
			out["khas"] = _perks(key, p, lot.m)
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
			p.note(s.day, "remaja")
			s.bump("remaja")
			s.lestari = minf(100.0, s.lestari + 0.6)
			gain_xp(x.tanam * 2)
	Tanah.garap(s, key.get_slice(":", 0), fert if action == "pupuk" else action)
	after()
	return out


## Efek khas mutasi yang bekerja saat dipanen. Kembali daftar id yang berefek.
func _perks(key: String, p: Palm, ids: Array) -> Array:
	var near := neighbours(key)
	for id in ids:
		match id:
			"fresh":
				for k in near: s.palms[k].water = minf(100.0, s.palms[k].water + 25.0)
			"golden":
				Reputasi.add(s, "warga", 3.0)
			"crystal":
				for k in near:
					s.palms[k].pests = 0.0
					s.palms[k].weeds = 0.0
			"electric":
				for k in near:
					var q: Palm = s.palms[k]
					if q.bears() and q.fruit < 0.5: q.fruit = minf(0.49, q.fruit + 0.25)
					elif q.bears() and q.fruit < 1.0: q.fruit = minf(0.99, q.fruit + 0.25)
			"rainbow":
				for k in near: s.palms[k].luck = 3.0
			"mossy":
				Tanah.ubah(s, p.parcel, 6.0)
			"ember":
				for k in near: s.palms[k].weeds = 0.0
				p.stage_hours += 6.0
			"honey":
				s.bag.add("madu", 1)
				for k in near: s.palms[k].luck = maxf(s.palms[k].luck, 1.6)
			"celestial":
				s.energy = s.max_energy()
			"ancient":
				p.elder = true
				for q: Palm in s.palms.values():
					if q.parcel == p.parcel: q.fertility = minf(100.0, q.fertility + 20.0)
	return ids.filter(func(i): return Db.get_def("mut", i).has("khas"))


func _discover(id: String) -> bool:
	if s.dex.has(id):
		return false
	s.dex[id] = {"hari": s.day, "n": 0, "kg": 0.0}
	return true


## Catat temuan. Kembali {jenis: [id baru], kombinasi: bool}.
func _record_mutations(ids: Array, kg: float) -> Dictionary:
	s.dunia["tt_panen"] = s.day
	var fresh := []
	for id in (ids if not ids.is_empty() else ["normal"]):
		if _discover(id):
			fresh.append(id)
			if id != "normal":
				s.dunia["tt_mutasi"] = s.day
				Sosial.tentang_pemain(s, "panen", ["$mut:" + id], "pak_tani")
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
	Reputasi.add(s, "alam", 1.5)
	s.bump("sempadan")
	gain_xp(Db.bal.xp.sempadan)
	after()
	return {"ok": true}


func eat(id: String) -> bool:
	if makan_ditolak(id) != "" or not s.bag.take(id, 1):
		return false
	s.energy = minf(s.max_energy(), s.energy + float(Db.items[id].energi))
	if not Badan.makanan(id).is_empty():
		Badan.telan(s, Badan.makanan(id))
	return true


## Alasan barang ini tidak bisa dimakan sekarang, atau "".
func makan_ditolak(id: String) -> String:
	if float(Db.items.get(id, {}).get("energi", 0)) <= 0.0:
		return Db.t("Itu bukan makanan")
	if s.bag.count(id) < 1:
		return Db.t("Barangnya tidak ada")
	return "" if Badan.muat(s, Badan.makanan(id)) else Db.t("Masih kenyang")


# ---------------------------------------------------------------- jual beli
func price_of(id: String) -> int:
	var it: Dictionary = Db.items[id]
	var seller: String = {"sari": "bu_sari", "rina": "rina", "andi": "andi"}.get(it.get("toko", ""), "")
	var k := s.event_effect("bbm") if id == "bbm" else (s.event_effect("pupuk") if id in ["pupuk", "pupuk_super"] else 1.0)
	return int(ceil(it.get("harga", 0) * k * NpcLogic.discount(s, seller) / 100.0)) * 100


func buy(id: String, n: int, to_store := false) -> String:
	var it: Dictionary = Db.items.get(id, {})
	if n <= 0 or not it.has("harga") or it.get("toko", "") == "":
		return Db.t("Barang tidak dijual")
	if s.level < int(it.level):
		return Db.t("Butuh level %d") % int(it.level)
	if it.has("bibit") and Karier.block(s, "seed", it.bibit) != "":
		return Karier.block(s, "seed", it.bibit)
	if id in Layanan.MILIK:                            # cukup punya satu
		n = 1
		if s.stat(id) > 0:
			return Db.t("Sudah punya")
	if to_store and not s.has_fac("gudang"):
		return Db.t("Belum punya gudang")
	if not Economy.pay(s, price_of(id) * n, Buku.barang(id)):
		return Db.t("Uang belum cukup")
	if id in Layanan.MILIK:
		s.bump(id)
	else:
		(s.store if to_store else s.bag).add(id, n)
	if not to_store: s.bump("belanja_toko")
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
		r["tiket"] = Economy.ticket(s, buyer, [r], _weighed())
		_cek_mitra()
		gain_xp(r.uang / 10000.0 * Db.bal.xp.jual_per_10rb)
		_finish_contract()
		after()
	return r


## Jual semua lot. mutated=false hanya menjual yang normal.
func sell_all(inv: Inventory, buyer: String, mutated := true) -> Dictionary:
	var kg := 0.0
	var uang := 0
	var sold := []
	for i in range(inv.lots.size() - 1, -1, -1):
		if not mutated and not inv.lots[i].m.is_empty():
			continue
		var r := Economy.sell_lot(s, inv, i, buyer)
		if not r.is_empty():
			kg += r.lot.kg
			uang += r.uang
			sold.append(r)
	if uang > 0:
		Economy.ticket(s, buyer, sold, _weighed())
		_cek_mitra()
		gain_xp(minf(400.0, uang / 10000.0 * Db.bal.xp.jual_per_10rb))
		_finish_contract()
		after()
	return {"kg": kg, "uang": uang, "tiket": s.tiket[-1] if uang > 0 else {}}


func _cek_mitra() -> void:
	if not s.mitra.is_empty() and float(s.mitra.sisa) <= 0.05:
		kabar.emit("toast", {"teks": Layanan.mitra_cek(s), "ikon": "jabat"})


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
			p.stage_hours = rng.randf_range(20.0, 400.0)
			p.age = 1900 + int(p.stage_hours)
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
	Sosial.tentang_pemain(s, "bangun", ["$fac:" + id], "andi")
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
	if id != "" and Properti.disewa(s, id):
		return Db.t("Sedang disewa sampai besok")
	var before := s.active_vehicle
	if before == id:
		return ""
	# muatan tinggal di bak kendaraan yang ditinggalkan, muatan kendaraan baru ikut terhitung
	s.active_vehicle = ""
	if before != "" and s.vehicles.has(before):
		_unload_to(before)
	s.active_vehicle = id
	if id != "":
		for l in s.vehicles[id].get("lots", []):
			s.bag.add_lot(l)
		s.vehicles[id].lots = []
	return ""


## Pindahkan kelebihan muatan tas ke bak kendaraan `id`.
func _unload_to(id: String) -> void:
	var v: Dictionary = s.vehicles[id]
	var box := Inventory.new()
	box.lots = v.get("lots", [])
	var room: float = Db.get_def("vehicle", id).muatan - box.total_kg()
	var over := s.bag.total_kg() - s.capacity() * 0.25
	while over > 0.05 and room > 0.05 and not s.bag.lots.is_empty():
		var l := s.bag.take_lot(s.bag.lots.size() - 1, minf(over, room))
		if l.is_empty():
			break
		over -= l.kg
		room -= l.kg
		box.add_lot(l)
	v.lots = box.lots


## Kendaraan terparkir yang bisa dijangkau dengan berjalan sebentar.
func near_vehicles(reach := 330.0) -> Array:
	var out := s.garasi().filter(func(id): return id != s.active_vehicle and s.vehicles[id].has("x") and Vector2(s.vehicles[id].x, s.vehicles[id].y).distance_to(s.player_pos) < reach)
	out.sort_custom(func(a, b): return Vector2(s.vehicles[a].x, s.vehicles[a].y).distance_squared_to(s.player_pos) < Vector2(s.vehicles[b].x, s.vehicles[b].y).distance_squared_to(s.player_pos))
	return out


## Kendaraan yang ikut naik ke timbangan: yang dikendarai, atau yang terparkir paling dekat.
func _weighed() -> String:
	var near := near_vehicles(460.0)
	return s.active_vehicle if s.active_vehicle != "" else ("" if near.is_empty() else near[0])


## Tas penuh: muat ke bak kendaraan terdekat. Kembali true kalau ada yang pindah.
func stow() -> bool:
	for id in near_vehicles():
		var before := s.bag.total_kg()
		_unload_to(id)
		if s.bag.total_kg() < before - 0.05:
			kabar.emit("muat", {"id": id, "kg": before - s.bag.total_kg()})
			return true
	return false


## Turunkan semua muatan kendaraan di dekat pemain ke tas, misalnya sebelum menimbang.
func gather() -> void:
	for id in near_vehicles(460.0):
		for l in s.vehicles[id].get("lots", []):
			s.bag.add_lot(l)
		s.vehicles[id].lots = []


## Kembalikan yang tidak muat di tas ke kendaraan terdekat sesudah berjualan.
func settle_load() -> void:
	if s.bag.total_kg() > s.capacity():
		for id in near_vehicles(460.0):
			_unload_to(id)


## Catat jarak berkendara dalam pixel. Kembali true kalau kendaraan baru saja mogok.
func drive(px: float, muka := "a") -> bool:
	if s.active_vehicle == "" or px <= 0.0:
		return false
	var def := Db.get_def("vehicle", s.active_vehicle)
	var v: Dictionary = s.vehicles[s.active_vehicle]
	if v.get("mogok", false):
		return false
	var km := px / 12000.0
	s.bump("jarak", km * 1000.0)
	v.bbm = maxf(0.0, v.bbm - km * def.liter_km * lerpf(1.0, 1.35, 1.0 - Db.ground(muka).laju))
	v.kondisi = maxf(0.0, v.kondisi - km * 1.1 * def.get("aus", 1.0) * Db.ground(muka).aus * (0.5 if s.has_fac("garasi") else 1.0) * (Kopdes.efek(s, "aus", 1.0) if muka in ["t", "u", "l"] else 1.0))
	if def.tangki > 0 and not v.get("dinas", false) and v.kondisi < Db.bal.mogok.batas and rng.randf() < km * Db.bal.mogok.peluang_per_km * (1.0 + (Db.bal.mogok.batas - v.kondisi) / 4.0):
		v.mogok = true
		s.bump("mogok")
		return true
	return false


## Laju tertinggi kendaraan di permukaan ini, px per detik.
func vehicle_speed(muka := "a") -> float:
	var def := Db.get_def("vehicle", s.active_vehicle)
	var v: Dictionary = s.vehicles[s.active_vehicle]
	if v.get("mogok", false):
		return 0.0
	var m := Db.ground(muka)
	var dry: float = 1.0 - (1.0 - lerpf(m.laju, m.basah, s.basah)) * (1.0 - def.tangguh * 0.85)
	var k: float = def.laju * dry * lerpf(1.0, Db.weather.jenis[s.weather].jalan, 0.5)
	if muka in ["t", "a", "u", "l"]:
		k *= lerpf(s.event_effect("jalan"), 1.0, def.tangguh * 0.6)
	var full: float = def.muatan
	k *= 1.0 - 0.22 * clampf(1.0 if v.get("penuh", false) else s.bag.total_kg() / full, 0.0, 1.0)
	k *= 1.0 - 0.5 * Kejadian.genangan(s, s.player_pos)
	if def.tangki > 0 and v.bbm <= 0.0:
		return 42.0                                      # habis bensin: didorong
	return maxf(48.0, k * (1.0 if v.kondisi > 25.0 else 0.7))


## Daya cengkeram ban 0..1. Lumpur basah membuat motor tergelincir, traktor tidak.
func grip(muka: String) -> float:
	var m := Db.ground(muka)
	return clampf(lerpf(m.gigit, m.licin, s.basah) + Db.get_def("vehicle", s.active_vehicle).tangguh * 0.25, 0.1, 1.0)


func rough(muka: String) -> float:
	return Db.ground(muka).kasar


## Pengali laju berjalan kaki di permukaan ini.
func foot_speed(muka: String) -> float:
	var m := Db.ground(muka)
	return Badan.laju(s) * (1.0 - (1.0 - lerpf(m.laju, m.basah, s.basah)) * 0.30) * (1.0 - 0.42 * Kejadian.genangan(s, s.player_pos))


func hurt_vehicle(n: float) -> void:
	if s.active_vehicle != "":
		var v: Dictionary = s.vehicles[s.active_vehicle]
		v.kondisi = maxf(40.0 if v.get("dinas", false) else 0.0, v.kondisi - n)       # kendaraan dinas dirawat pemiliknya, jadi tidak sampai mogok


## Minta kendaraan diantar ke dekat pemain. Perahu hanya bisa dipanggil ke tepi sungai.
func fetch_vehicle(id: String, at: Vector2) -> String:
	if not s.vehicles.has(id):
		return Db.t("Belum punya")
	if Properti.disewa(s, id):
		return Db.t("Sedang disewa sampai besok")
	if s.vehicles[id].get("mogok", false):
		return Db.t("Masih mogok. Panggil Andi dulu.")
	if Db.get_def("vehicle", id).get("air", false):
		var best: Array = Db.map.tambat[0]
		for t in Db.map.tambat:
			if at.distance_to(Vector2(t[0], t[1])) < at.distance_to(Vector2(best[0], best[1])):
				best = t
		if at.distance_to(Vector2(best[0], best[1])) > 420.0:
			return Db.t("Perahu hanya bisa diantar ke dermaga. Pergi ke dermaga dulu.")
		at = Vector2(best[0], best[1])
	if not Economy.pay(s, int(Db.bal.mogok.antar), "Kendaraan"):
		return Db.t("Uang belum cukup")
	s.vehicles[id].x = at.x + 40.0
	s.vehicles[id].y = at.y + 18.0
	advance(0.25 * Db.bal.waktu.detik_per_hari / 24.0, 1 << 30)
	after()
	return ""


## Perbaiki kendaraan mogok: "kit" memakai Kit Servis di tas, "andi" memanggil bengkel.
func fix_vehicle(id: String, how: String) -> String:
	var v: Dictionary = s.vehicles.get(id, {})
	if v.is_empty():
		return Db.t("Belum punya")
	if how == "kit":
		if not s.bag.take("kit_servis", 1):
			return Db.t("Kit Servis habis. Andi menjualnya.")
		v.kondisi = minf(100.0, v.kondisi + Db.bal.mogok.kit)
		advance(0.5 * Db.bal.waktu.detik_per_hari / 24.0, 1 << 30)
	else:
		if not Economy.pay(s, int(Db.bal.mogok.derek), "Perawatan"):
			return Db.t("Uang belum cukup")
		v.kondisi = maxf(v.kondisi, 60.0)
		advance(1.0 * Db.bal.waktu.detik_per_hari / 24.0, 1 << 30)
	v.mogok = false
	after()
	return ""


func fuel_price() -> int:
	return int(round(Db.bal.mogok.bbm_liter * s.event_effect("bbm") / 50.0)) * 50


## Isi tangki di SPBU sampai penuh atau sebanyak `liters`.
func fill_tank(id: String, liters: float) -> String:
	var def := Db.get_def("vehicle", id)
	if not s.vehicles.has(id) or def.tangki <= 0:
		return Db.t("Tidak perlu bahan bakar")
	var n := ceili(minf(liters, def.tangki - s.vehicles[id].bbm))
	if n < 1:
		return Db.t("Tangki sudah penuh")
	if not Economy.pay(s, n * fuel_price(), "Bahan bakar"):
		return Db.t("Uang belum cukup")
	s.vehicles[id].bbm = minf(def.tangki, s.vehicles[id].bbm + n)
	after()
	return ""


## Makan di warung. Tidak masuk tas, langsung menambah energi, dan memakan seperempat jam.
func eat_out(id: String, price: int, energy: float) -> String:
	var m := Badan.hidangan(id, energy)
	if not Badan.muat(s, m):
		return Db.t("Masih kenyang")
	if not Economy.pay(s, price, "Makan"):
		return Db.t("Uang belum cukup")
	s.energy = minf(s.max_energy(), s.energy + energy)
	Badan.telan(s, m)
	s.bump("warung")
	advance(0.25 * Db.bal.waktu.detik_per_hari / 24.0, 1 << 30)
	after()
	return ""


## Ambil keputusan. Kembali {ok, pesan, hasil}.
func decide(id: String, i: int) -> Dictionary:
	settle()
	var r := Putusan.choose(s, id, i, rng)
	if r.ok:
		if r.jam > 0.0:
			advance(r.jam * Db.bal.waktu.detik_per_hari / 24.0, 1 << 30)
		gain_xp(Db.bal.xp.sempadan)
		after()
	return r


func refuel() -> bool:
	if s.active_vehicle == "":
		return false
	var def := Db.get_def("vehicle", s.active_vehicle)
	var v: Dictionary = s.vehicles[s.active_vehicle]
	if def.tangki <= 0 or v.bbm >= def.tangki - 0.5 or not s.bag.take("bbm", 1):
		return false
	v.bbm = minf(def.tangki, v.bbm + 10.0)
	return true


## Ojek dekat memakai tarif dasar, yang jauh bertambah menurut jaraknya.
func ojek_harga(place: String) -> int:
	var d := Tempat.titik(place).distance_to(s.player_pos)
	return int(Db.bal.ojek.harga) + maxi(0, int((d - 3200.0) / 900.0)) * 1500


func ojek(place: String) -> bool:
	var n := ojek_harga(place)
	var d := Tempat.titik(place).distance_to(s.player_pos)
	if not Economy.pay(s, n, "Ojek"):
		return false
	advance((Db.bal.ojek.jam + maxf(0.0, d - 3200.0) / 9000.0) * Db.bal.waktu.detik_per_hari / 24.0, 1 << 30)
	s.player_pos = Tempat.titik(place)
	return true


# ---------------------------------------------------------------- warga
## Menyapa siapa saja: sekali sehari menambah keakraban. Kembali true kalau ini sapaan pertama hari ini.
func sapa(id: String) -> bool:
	if int(s.talked.get(id, 0)) == s.day:
		return false
	s.talked[id] = s.day
	if not Hubungan.kenal(s, id):
		Hubungan.catat(s, id, "kenal")
		s.bump("kenalan")
	var fest := s.events.any(func(e): return e.id == "festival")
	Hubungan.tambah(s, id, (8.0 if fest else 3.0) * (1.4 if s.rapi >= s.day else 1.0), 0.5)
	s.bump("sapa")
	if fest:
		Reputasi.add(s, "warga", 2.0)
	return true


## Berbicara dengan tokoh di suatu tempat. Kembali {teks, misi: [[id, "selesai"|"baru"]], pertama: bool}.
func talk(npc_id: String, di := "") -> Dictionary:
	var npc := Db.get_def("npc", npc_id)
	var first := sapa(npc_id)
	for id in s.quests:
		if s.quests[id].st != "aktif":
			continue
		for st in Db.get_def("quest", id).langkah:
			if st.has("temui") and st.temui.has(npc_id) and not s.quests[id].temui.has(npc_id):
				s.quests[id].temui.append(npc_id)
	var kata: Array = NpcLogic.urutan(s, npc, di)[0]
	NpcLogic.ingat(s, npc_id, kata[0])
	Latihan.tanda(s, "bicara:" + npc_id)
	var out := {"teks": kata[1], "misi": Quests.for_npc(s, npc_id), "pertama": first}
	after()
	return out


func gift(npc_id: String, item: String) -> Dictionary:
	if int(s.gifted.get(npc_id, 0)) == s.day:
		return {"ok": false, "pesan": Db.t("Cukup satu hadiah sehari")}
	if not s.bag.take(item, 1):
		return {"ok": false, "pesan": Db.t("Barangnya tidak ada")}
	s.gifted[npc_id] = s.day
	var loved := Hubungan.suka(npc_id) == item
	Hubungan.tambah(s, npc_id, 12.0 if loved else 4.0, 1.5 if loved else 0.5)
	Hubungan.catat(s, npc_id, "hadiah", "$item:" + item)
	Hp.dibawakan(s, npc_id, item)
	after()
	return {"ok": true, "suka": loved}


func finish_quest(id: String) -> bool:
	if not Quests.finish(s, id):
		return false
	var q := Db.get_def("quest", id)
	gain_xp(q.hadiah.get("xp", 0))
	Hubungan.tambah(s, q.pemberi, 0.0, 9.0)
	Hubungan.catat(s, q.pemberi, "misi", "$quest:" + id)
	Sosial.tentang_pemain(s, "bantu", ["@" + q.pemberi], q.pemberi)
	if q.get("efek", "") == "jembatan":
		Sosial.tentang_pemain(s, "jembatan", [], q.pemberi)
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
	for k in Reputasi.UNSUR: Reputasi.add(s, k, 25.0)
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
	Cerita.periksa(self)
	for c in Karier.advance(s):
		kabar.emit("jenjang", {"id": c.id})
	for a in Db.achievements:
		if s.achievements.has(a.id):
			continue
		var v: float = s.stat(a.syarat.stat) if a.syarat.has("stat") else Quests.check(s, a.syarat.cek)
		if v >= a.syarat.n:
			s.achievements[a.id] = s.day
			if int(a.hadiah) > 0:
				Economy.earn(s, int(a.hadiah), "Pencapaian")
			kabar.emit("capaian", {"id": a.id})
	if s.quests.has(s.tracked) and not s.flags.get("siap_" + s.tracked, false) and Quests.ready_to_finish(s, s.tracked):
		s.flags["siap_" + s.tracked] = true
		kabar.emit("misi_siap", {"id": s.tracked})
	kabar.emit("ubah", {})
