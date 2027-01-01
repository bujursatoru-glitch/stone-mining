class_name SaveCodec
extends RefCounted
## Simpanan: sandi JSON, tanda tangan isi, validasi batas nilai, dan migrasi versi.


static func encode(s: GameState) -> String:
	return bungkus(s.to_dict())


## Potret keadaan (GameState.to_dict) menjadi teks simpanan. Aman dipanggil dari utas lain.
static func bungkus(potret: Dictionary) -> String:
	var body := JSON.stringify(potret, "", true, true)
	return JSON.stringify({"game": "aku-sang-penanam-sawit", "v": GameState.VERSION, "sum": body.sha256_text(), "body": body})


## Baca teks simpanan sampai isinya terbukti utuh, tanpa membuat GameState. Kembali [kode galat, isi].
## Aman dipanggil dari utas lain: tidak menyentuh data permainan maupun terjemahan.
static func buka(text: String) -> Array:
	if text.strip_edges() == "":
		return ["kosong", {}]
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return ["rusak", {}]
	var wrap: Dictionary = json.data
	if wrap.get("game", "") != "aku-sang-penanam-sawit" or not wrap.get("body") is String:
		return ["asing", {}]
	if str(wrap.get("sum", "")) != (wrap.body as String).sha256_text():
		return ["tanda", {}]
	var inner := JSON.new()
	if inner.parse(wrap.body) != OK or not inner.data is Dictionary:
		return ["isi", {}]
	var from := int((inner.data as Dictionary).get("v", 0))
	if from < 1:
		return ["versi", {}]
	if from > GameState.VERSION:
		return ["baru", {}]
	return ["", inner.data]


static func galat(kode: String) -> String:
	match kode:
		"kosong": return Db.t("Berkas simpanan kosong")
		"rusak": return Db.t("Berkas simpanan rusak")
		"asing": return Db.t("Ini bukan simpanan permainan ini")
		"tanda": return Db.t("Isi simpanan tidak cocok dengan tandanya")
		"isi": return Db.t("Isi simpanan rusak")
		"versi": return Db.t("Versi simpanan tidak dikenal")
		"baru": return Db.t("Simpanan ini dari versi permainan yang lebih baru")
	return ""


## Kembali {ok, state, pesan, migrasi}.
static func decode(text: String) -> Dictionary:
	var isi := buka(text)
	if isi[0] != "":
		return {"ok": false, "pesan": galat(isi[0])}
	var d: Dictionary = isi[1]
	var from := int(d.get("v", 0))
	d = migrate(d)
	var s := from_dict(d)
	if from < 3:
		# usaha lama langsung mendapat jenjang yang pantas, tanpa perayaan dan hadiah berulang
		while Karier.ready(s):
			s.karier += 1
			s.jenjang.append(s.day)
	return {"ok": true, "state": s, "pesan": "", "migrasi": from != GameState.VERSION}


static func migrate(d: Dictionary) -> Dictionary:
	# v1 -> v2: lahan disimpan sebagai angka jumlah pohon sempadan, gudang belum terpisah
	if int(d.get("v", 0)) == 1:
		if d.has("inventory"):
			d["bag"] = d.inventory
			d.erase("inventory")
		if d.get("bank") is Array:
			var b := {}
			for i in d.bank:
				b[str(int(i))] = 1
			d["bank"] = b
		d["v"] = 2
	# v2 -> v3: reputasi menjadi lima unsur, jenjang karier, kendaraan punya tempat parkir dan bak sendiri
	if int(d.get("v", 0)) == 2:
		var r := float(d.get("reputation", 30.0))
		d["rep"] = {"mutu": r, "patuh": r, "warga": r, "pekerja": r, "alam": r}
		for id in d.get("vehicles", {}):
			d.vehicles[id]["mogok"] = false
			d.vehicles[id]["lots"] = []
		d["v"] = 3
	# v3 -> v4: dunia diperluas. Semua keadaan baru punya nilai awal, jadi yang lama cukup diteruskan
	if int(d.get("v", 0)) == 3:
		d["v"] = 4
	# v4 -> v5: hubungan antarwarga, cerita, kejadian, kerja sampingan, dan koperasi. Yang sudah dikenal langsung agak dipercaya
	if int(d.get("v", 0)) == 4:
		var kenal := {}
		for id in d.get("relations", {}):
			kenal[id] = clampf(20.0 + float(d.relations[id]) * 0.4, 0.0, 100.0)
		d["percaya"] = kenal
		d["v"] = 5
	# v5 -> v6: batin warga, pinjaman bank, aset, ponsel, ternak, dan tutorial. Pemain lama tidak diajari dari awal lagi
	if int(d.get("v", 0)) == 5:
		d["latihan"] = {"lewat": true}
		d["v"] = 6
	# v6 -> v7: kebutuhan tubuh, lemari, dan TokTok. Semuanya punya nilai awal yang ramah
	if int(d.get("v", 0)) == 6:
		d["badan"] = Badan.AWAL.duplicate(true)
		d["v"] = 7
	return d


static func from_dict(d: Dictionary) -> GameState:
	var s := GameState.new()
	for f in GameState.PLAIN:
		if not d.has(f) or f == "rng_state":
			continue
		var cur: Variant = s.get(f)
		var v: Variant = d[f]
		match typeof(cur):
			TYPE_INT:
				if v is float or v is int: s.set(f, int(v))
			TYPE_FLOAT:
				if (v is float or v is int) and is_finite(float(v)): s.set(f, float(v))
			TYPE_STRING: s.set(f, str(v))
			TYPE_DICTIONARY:
				if v is Dictionary:
					var m: Dictionary = cur.duplicate(true)
					m.merge(v, true)
					s.set(f, m)
			TYPE_ARRAY:
				if v is Array: s.set(f, v)
	s.rng_state = str(d.get("rng_state", "0")).to_int()
	# JSON mengubah bilangan bulat menjadi pecahan, dan [2.0].has(2) bernilai salah
	var left := {}
	for i in s.trash:
		if int(i) >= 0 and int(i) < Db.map.sampah.size():
			left[int(i)] = true
	s.trash = left.keys()
	s.bag = Inventory.from_dict(d.get("bag", {}))
	s.store = Inventory.from_dict(d.get("store", {}))
	var pos: Array = d.get("pos", [0, 0])
	s.player_pos = Vector2(float(pos[0]), float(pos[1]))
	# batas yang masuk akal
	s.money = clampi(s.money, 0, 999_999_999_999)
	s.day = maxi(1, s.day)
	s.hour = clampf(s.hour, 0.0, 23.999)
	s.level = clampi(s.level, 1, int(Db.bal.level.maks))
	s.xp = maxi(0, s.xp)
	s.reputation = clampf(s.reputation, 0.0, 100.0)
	s.lestari = clampf(s.lestari, 0.0, 100.0)
	for w in ["weather", "weather_next", "weather_prev"]:
		if not Db.weather.jenis.has(s.get(w)):
			s.set(w, "cerah")
	WeatherLogic.rapikan(s)
	for t in Db.tools:
		s.tools[t] = clampi(int(s.tools.get(t, 0)), 0, Db.tools[t].tingkat.size() - 1)
	s.parcels = s.parcels.filter(func(p): return Db.has_def("petak", str(p)))
	if not s.parcels.has("pemula"):
		s.parcels.push_front("pemula")
	for id in s.facilities.keys():
		if not Db.has_def("fac", id):
			s.facilities.erase(id)
		else:
			s.facilities[id].lv = clampi(int(s.facilities[id].lv), 0, Db.get_def("fac", id).kapasitas.size() - 1)
	s.kejadian = s.kejadian.filter(Kejadian.sah)
	Badan.rapikan(s)
	Setelan.rapikan(s)
	Toktok.rapikan(s)
	Dramok.rapikan(s)
	Sosial.rapikan(s)
	DramaWarga.rapikan(s)
	MemeLogic.rapikan(s)
	Bicara.rapikan(s)
	Dunia.rapikan(s)
	Latihan.rapikan(s)
	if not Hp.sah(s.hp):
		s.hp = {}
	if not Kasus.sah(s.kasus):
		s.kasus = {}
	for id in s.cerita.keys():
		if not Cerita.sah(str(id), s.cerita[id]):
			s.cerita.erase(id)
	if s.lapor.has("temuan") and not Siaga.sah(s.lapor.temuan):
		s.lapor.erase("temuan")
	if not s.tugas.is_empty() and (not Tugas.sah(s.tugas) or Tugas.dari(s, "kejadian") != "" and Kejadian.ambil(s, Tugas.dari(s, "kejadian")).is_empty() or Tugas.dari(s, "cerita") != "" and s.cerita.get(Tugas.dari(s, "cerita"), {}).get("st", "") != "aktif"):
		s.tugas = {}
	for id in s.vehicles.keys():
		if not Db.has_def("vehicle", id) or (s.vehicles[id].get("dinas", false) and s.tugas.get("dinas", "") != id):
			s.vehicles.erase(id)
		else:
			var v: Dictionary = s.vehicles[id]
			v.lots = Inventory.from_dict({"lots": v.get("lots", [])}).lots
			v.mogok = bool(v.get("mogok", false))
			if not v.has("x") or not is_finite(float(v.get("x", 0.0))) or not is_finite(float(v.get("y", 0.0))):
				Business.park(s, id)
	if not s.vehicles.has(s.active_vehicle):
		s.active_vehicle = ""
	s.sungai = clampf(s.sungai, 0.0, 1.0)
	s.gersang = clampf(s.gersang, 0.0, 1.0)
	s.utang = clampf(s.utang, 0.0, 3.0)
	s.jaga = clampf(s.jaga, 0.0, 48.0)
	if not Musim.EKSTREM.has(str(s.ekstrem.get("id", ""))) or int(s.ekstrem.get("sisa", 0)) <= 0:
		s.ekstrem = {}
	s.lemari = s.lemari.map(func(i): return clampi(int(i), 0, Layanan.WARNA.size() - 1))
	if not s.lemari.has(0): s.lemari.push_front(0)
	s.warna = s.warna if s.lemari.has(s.warna) else 0
	s.tenaga = clampf(s.tenaga, 0.0, 20.0)
	s.pulih_hutan = clampf(s.pulih_hutan, 0.0, 100.0)
	s.tabungan = clampi(s.tabungan, 0, 999_999_999_999)
	s.emas = clampi(s.emas, 0, 1_000_000)
	if not s.mitra.is_empty() and not Db.bal.layanan.mitra.has(s.mitra.get("siapa", "")):
		s.mitra = {}
	s.karier = clampi(s.karier, 0, Db.career.size() - 1)
	for k in Reputasi.UNSUR:
		s.rep[k] = clampf(float(s.rep.get(k, 30.0)), 0.0, 100.0)
	Reputasi.recount(s)
	s.putusan = s.putusan.filter(func(x): return Db.has_def("putusan", str(x.get("id", ""))))
	s.tunda = s.tunda.filter(func(x): return Db.has_def("putusan", str(x.get("id", ""))) and int(x.i) >= 0 and int(x.i) < Db.get_def("putusan", x.id).pilihan.size())
	for id in s.quests.keys():
		if not Db.has_def("quest", id):
			s.quests.erase(id)
	for id in s.dex.keys():
		if not Db.has_def("mut", id):
			s.dex.erase(id)
	s.gosip = s.gosip.filter(func(g): return g is Dictionary and g.has("t") and Db.talks.gosip.has(str(g.get("k", ""))))
	for id in s.percaya:
		s.percaya[id] = clampf(float(s.percaya[id]), 0.0, 100.0)
	for id in s.relations:
		s.relations[id] = clampf(float(s.relations[id]), 0.0, 100.0)
	s.events = s.events.filter(func(e): return Db.has_def("event", str(e.id)))
	s.workers = s.workers.filter(func(w): return Db.workers.peran.has(w.get("peran", "")))
	s.candidates = s.candidates.filter(func(w): return Db.workers.peran.has(w.get("peran", "")))
	# titik dan pohon: satu titik satu pohon, id unik
	s.palms = {}
	var ids := {}
	for pd in d.get("palms", []):
		var p := Palm.from_dict(pd)
		var petak := Db.get_def("petak", p.parcel)
		if petak.is_empty() or p.spot < 0 or p.spot >= petak.titik.size() or s.palms.has(p.key()) or not s.parcels.has(p.parcel):
			continue
		p.growth_stage = clampi(p.growth_stage, 0, Palm.PEREMAJAAN)
		for f in ["health", "fertility", "water", "weeds", "pests", "fruit_quality"]:
			p.set(f, clampf(p.get(f), 0.0, 100.0))
		p.fruit = clampf(p.fruit, 0.0, 1.0)
		if not Db.has_def("seed", p.seed_type):
			p.seed_type = "rakyat"
		p.mutation_ids = p.mutation_ids.filter(func(m): return Db.has_def("mut", str(m)))
		if ids.has(p.unique_id):
			p.unique_id = s.next_palm_id
			s.next_palm_id += 1
		ids[p.unique_id] = true
		s.next_palm_id = maxi(s.next_palm_id, p.unique_id + 1)
		s.palms[p.key()] = p
	for id in s.parcels:
		for i in Db.get_def("petak", id).titik.size():
			var k := "%s:%d" % [id, i]
			s.spots[k] = 2 if s.palms.has(k) else mini(1, int(s.spots.get(k, 0)))
	s.energy = clampf(s.energy, 0.0, s.max_energy())
	return s
