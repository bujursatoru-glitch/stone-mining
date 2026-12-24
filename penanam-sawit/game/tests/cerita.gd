extends LapanganUji
## Uji cerita bercabang: isi datanya, setiap cabang sampai penutupnya, letak adegannya di peta, dan beberapa cerita yang dimainkan di dunia.

const LANGKAH := ["bicara", "tugas", "tunggu", "cabang", "akhir"]
const EFEK := ["xp", "percaya", "rep", "sosial", "catat", "flags", "aman", "griya", "uang_tetap", "sementara", "bekal", "jam", "cuaca", "uang", "relasi", "lestari", "barang", "energi", "siaga", "amal", "stat", "flag", "sekolah", "bersih", "sempadan", "gosip", "putus", "jadwal"]
const SYARAT := ["nilai", "kode", "tanpa", "hari_maks", "hari_min", "cuaca", "musim", "jam", "pekan", "relasi", "relasi_maks", "percaya", "energi_maks", "harga_min", "harga_maks", "stat", "purnama", "dex", "kendaraan", "flag", "flag_tidak", "level", "reputasi", "pajak", "lestari", "lestari_maks", "pekerja", "kontrak", "event", "sakit", "cerita", "kejadian", "usai", "usai_tidak", "memilih", "uang", "barang", "akrab", "acara_dekat", "siaga", "putusan"]
const TOKOH := ["vina", "tio", "afan", "reza", "ariski", "bian", "riski", "geral"]


func _sim(jam := 9.0, hari := 22) -> Sim:
	var g := game(9)
	g.s.day = hari
	g.s.hour = jam
	g.s.flags["jembatan"] = true
	g.s.money = 3000000
	_mampu(g)
	return g


# ---------------------------------------------------------------- isi data
func _orang(id: String, di: String) -> void:
	yes(id == "" or not Db.orang(id).is_empty(), "%s: orang %s ada" % [di, id])


func _efek(h: Dictionary, di: String) -> void:
	for k in h:
		yes(k in EFEK, "%s: efek %s dikenal" % [di, k])
	for o in h.get("percaya", {}).keys() + h.get("relasi", {}).keys():
		_orang(o, di)
	for e in h.get("sosial", []):
		_orang(e[0], di)
		_orang(e[1], di)
	for i in h.get("barang", {}):
		yes(Db.items.has(i), "%s: barang %s ada" % [di, i])
	for a in h.get("bekal", {}):
		yes(Db.has_def("acara", a), "%s: acara %s ada" % [di, a])
	for g in h.get("rep", {}):
		yes(g in ["mutu", "patuh", "warga", "pekerja", "alam"], "%s: golongan %s ada" % [di, g])


func _syarat(h: Dictionary, di: String) -> void:
	for k in h:
		yes(k in SYARAT, "%s: syarat %s dikenal" % [di, k])


func _kata(l: Array, di: String) -> void:
	yes(not l.is_empty(), di + ": ada kalimatnya")
	for e in l:
		if e is Array:
			_orang(e[0], di)
			yes(e[1] != "" and (e.size() < 3 or e[2] in ["biasa", "senang", "cemas"]), di + ": sambungan kalimat sah")
		elif e is Dictionary:
			_syarat(e.jika, di)
			yes(e.teks != "", di + ": kalimat bersyarat ada isinya")
		else:
			yes(e != "", di + ": kalimat tidak kosong")


func _benda(l: Array, di: String) -> void:
	for b in l:
		yes(Art.has(b[0]) or Art.has("obj/" + b[0]) or Art.frames("obj/" + b[0]) > 0 or Art.frames(b[0]) > 0, "%s: gambar %s ada" % [di, b[0]])


func uji_data() -> bool:
	var n := {}
	for d in Db.cerita.isi:
		n[d.jenis] = int(n.get(d.jenis, 0)) + 1
		yes(d.jenis in Cerita.URUT, d.id + ": jenis dikenal")
		_orang(d.tokoh, d.id)
		yes(Art.has("ikon/" + d.ikon) and Art.has("ikon_k/" + d.ikon), "%s: ikon %s ada" % [d.id, d.ikon])
		yes(d.judul != "" and d.ringkas != "" and d.tawar != "", d.id + ": judul, ringkasan, dan tawaran ada")
		_syarat(d.get("syarat", {}), d.id)
		var awal := []
		if d.has("varian"):
			for v in d.varian:
				_kata(v.buka, d.id + ".varian")
				_syarat(v.get("jika", {}), d.id)
				awal.append(v.ke)
		else:
			_kata(d.buka, d.id + ".buka")
			awal = [d.awal]
		var sampai := {}
		while not awal.is_empty():
			var k: String = awal.pop_back()
			if sampai.has(k):
				continue
			sampai[k] = true
			var di := "%s.%s" % [d.id, k]
			yes(d.langkah.has(k), di + ": langkah ada")
			if not d.langkah.has(k):
				continue
			var l: Dictionary = d.langkah[k]
			yes(l.k in LANGKAH, di + ": jenis langkah dikenal")
			_efek(l.get("efek", {}), di)
			_benda(l.get("benda", []), di)
			for h in l.get("hadir", []):
				_orang(h[0], di)
			if l.has("lewat"):
				awal.append(l.lewat[1])
			match l.k:
				"bicara":
					_orang(l.orang, di)
					_kata(l.kata, di)
					yes(l.teks != "", di + ": ada teks papannya")
					yes(l.has("ke") or not l.get("pilihan", []).is_empty(), di + ": ada kelanjutannya")
					if l.has("ke"):
						awal.append(l.ke)
					for p in l.get("pilihan", []):
						yes(p.teks != "" and (p.has("ke") or l.has("ke")), di + ": pilihannya berlanjut")
						if p.has("ke"):
							awal.append(p.ke)
						_efek(p.get("efek", {}), di)
						_syarat(p.get("jika", {}), di)
						yes(p.get("ikon", "bicara") == "" or Art.has("ikon_k/" + p.get("ikon", "bicara")), "%s: ikon pilihan %s" % [di, p.get("ikon", "")])
					yes(l.get("pilihan", []).is_empty() or l.pilihan.any(func(p): return not p.has("jika") and not p.has("perlu")), di + ": selalu ada pilihan tanpa syarat")
				"tugas":
					yes(l.teks != "" and not l.langkah.is_empty(), di + ": ada tugasnya")
					if l.ke is Array:
						yes(float(l.ke[-1][0]) <= 0.0, di + ": nilai serendah apa pun punya kelanjutan")
						awal.append_array(l.ke.map(func(e): return e[1]))
					else:
						awal.append(l.ke)
					if l.get("opsi", {}).has("dinas"):
						yes(Db.has_def("vehicle", l.opsi.dinas), di + ": kendaraannya ada")
						yes(Db.map.parkir.has(l.opsi.parkir), di + ": tempat parkirnya ada")
						yes(Db.traffic.tugas.any(func(t): return t.id == l.opsi.lalin), di + ": kendaraan lalu lintasnya ada")
					for a in l.langkah:
						yes(a.teks != "" and Art.has("ikon_k/" + a.ikon), "%s: tugas %s punya ikon %s" % [di, a.teks, a.ikon])
						if a.k == "gim":
							yes(Db.gims.get(a.gim, {}).has(a.isi), "%s: permainan %s:%s ada" % [di, a.gim, a.isi])
						if a.k in ["temui", "iring"]:
							_orang(a.orang, di)
							_kata(a.kata, di)
				"tunggu":
					awal.append(l.ke)
					_syarat(l.get("syarat", {}), di)
					yes(l.teks != "", di + ": ada teks papannya")
					yes(l.has("hari") or l.has("jam") or l.has("syarat") or l.has("stat") or l.has("acara"), di + ": ada yang ditunggu")
				"cabang":
					awal.append(l.ke)
					for p in l.pilih:
						_syarat(p[0], di)
						awal.append(p[1])
				"akhir":
					yes(l.nama != "" and l.kode != "", di + ": penutupnya bernama")
					yes(not l.pesan is Array or l.pesan.size() == 3, di + ": tiga pesan menurut bintang")
					_orang(l.get("orang", ""), di)
					yes(not l.get("efek", {}).is_empty() or d.jenis == "harian", di + ": ada akibatnya")
					for o in l.get("kenang", {}):
						_orang(o, di)
		for k in d.langkah:
			yes(sampai.has(k), "%s: langkah %s bisa dicapai" % [d.id, k])
	for t in TOKOH:
		for j in ["utama", "samping", "hubungan", "acara", "harian"]:
			eq(Db.cerita.isi.filter(func(d): return d.tokoh == t and d.jenis == j).size(), 1, "%s punya misi %s" % [t, j])
	eq(int(n.get("warga", 0)), 5, "lima urusan warga")
	return true


## Setiap penanda yang dibaca bekas, manfaat, dan syarat memang ditulis oleh salah satu penutup.
func uji_penanda() -> bool:
	var tulis := {}
	for d in Db.cerita.isi:
		for k in d.langkah:
			var l: Dictionary = d.langkah[k]
			for e in [l.get("efek", {})] + l.get("pilihan", []).map(func(p): return p.get("efek", {})):
				for f in e.get("flags", {}):
					tulis[f] = e.flags[f]
	for b in Db.cerita.bekas:
		yes(tulis.has(b.flag), "bekas %s ditulis sebuah penutup" % b.flag)
		if b.has("tumbuh") or b.has("sampai"):
			eq(tulis.get(b.flag), "hari", "bekas %s mencatat harinya" % b.flag)
		_benda(b.get("benda", []), "bekas " + b.flag)
		_benda(b.get("tumbuh", []).map(func(t): return [t[1]]), "bekas " + b.flag)
	for t in Db.cerita.tetap:
		yes(tulis.has(t.flag), "manfaat %s ditulis sebuah penutup" % t.flag)
		yes(t.teks != "" and Art.has("ikon_k/" + t.ikon), "manfaat %s bisa ditampilkan" % t.flag)
	for n in Db.npcs:
		for e in n.get("jadwal_flag", []):
			yes(tulis.has(e[0]), "jadwal %s ditulis sebuah penutup" % e[0])
	return true


# ---------------------------------------------------------------- semua cabang
## Selesaikan tugas yang sedang berjalan menurut aturannya, tanpa dunia.
func _tugas(sim: Sim, nilai: float, jawaban: int) -> bool:
	for i in 400:
		if sim.s.tugas.is_empty():
			return true
		var l := Tugas.kini(sim.s)
		match l.k:
			"titik": Tugas.tandai(sim, l.st.find(0) if l.st.has(0) else l.st.find(0.0))
			"bawa", "ke", "rute", "iring": Tugas.tandai(sim, 0)
			"cari": Tugas.tandai(sim, int(l.ada))
			"gim": Tugas.nilai_gim(sim, nilai)
			"temui": Tugas.jawab(sim, -1 if l.get("pilihan", []).is_empty() else jawaban % l.pilihan.size())
			"jaga": Tugas.jaga(sim, 0.5, true, false)
	return false


## Jalankan satu cerita menurut deretan keputusan. Keputusan yang belum ditentukan mengambil yang pertama dan mencatat pilihan lainnya.
## Kembali {akhir, jejak, cabang: [deretan lain yang perlu dicoba]}.
func _telusur(id: String, putus: Array) -> Dictionary:
	var sim := _sim()
	var s := sim.s
	var d := Cerita.def(id)
	var cabang := []
	var st := {"ke": 0, "putus": putus.duplicate()}      # lambda menyalin variabel biasa, jadi keadaannya di dalam kamus
	var ditunggu := {}                                   # langkah yang batas waktunya sudah pernah ditawarkan: sekali saja, supaya tidak berputar
	var ambil := func(banyak: int) -> int:
		if banyak <= 1:
			return 0
		if st.ke >= st.putus.size():
			for j in range(1, banyak):
				cabang.append(st.putus + [j])
			st.putus.append(0)
		st.ke += 1
		return int(st.putus[st.ke - 1])
	if d.has("varian"):
		var v: int = ambil.call(d.varian.size())
		Cerita.mulai(sim, id)
		if s.cerita[id].l != d.varian[v].ke:
			if not s.tugas.is_empty():
				s.tugas = {}
			Cerita.masuk(sim, id, d.varian[v].ke)
	else:
		Cerita.mulai(sim, id)
	for i in 60:
		var c: Dictionary = s.cerita[id]
		if c.st == "selesai":
			return {"akhir": c.akhir, "jejak": c.jejak, "cabang": cabang, "sim": sim}
		var l := Cerita.langkah(s, id)
		match l.k:
			"bicara":
				if l.has("jam"):
					s.hour = float(l.jam[0]) + 0.1
				if l.has("lewat") and not ditunggu.has(c.l):
					ditunggu[c.l] = true
					if ambil.call(2) == 1:
						s.day += int(l.lewat[0])
						Cerita.periksa(sim)
						continue
				var p := Cerita.pilihan(s, id)
				Cerita.kata(s, id)
				Cerita.pilih(sim, id, -1 if p.is_empty() else p[ambil.call(p.size())])
			"tugas":
				if l.has("lewat") and not ditunggu.has(c.l):
					ditunggu[c.l] = true
					if ambil.call(2) == 1:
						s.tugas = {}
						s.day += int(l.lewat[0])
						Cerita.periksa(sim)
						continue
				if l.has("jam"):
					s.hour = float(l.jam[0]) + 0.1
				if s.tugas.is_empty():
					var why := Cerita.kerjakan(sim, id)
					if why != "":
						yes(false, "%s.%s tidak bisa dikerjakan: %s" % [id, c.l, why])
						return {}
				yes(Tugas.sah(JSON.parse_string(JSON.stringify(s.tugas))), "%s.%s: tugasnya sah di simpanan" % [id, c.l])
				var dinilai: bool = l.ke is Array and l.ke.size() > 1 or JSON.stringify(d.langkah).contains('"nilai":["%s"' % c.l)
				var rendah: int = ambil.call(2 if dinilai else 1)
				var lama: String = c.l
				if not _tugas(sim, 90.0 if rendah == 0 else 5.0, 0 if rendah == 0 else 1):
					yes(false, "%s.%s: tugasnya tidak pernah selesai" % [id, lama])
					return {}
			"tunggu":
				var lama: String = c.l
				for h in 40:
					if l.has("acara"):
						Acara.hari_ini(s)
						s.acara.id = [l.acara]
						s.hour = 23.5
						s.riwayat = s.riwayat
					elif l.has("jam"):
						s.hour = float(l.jam[0]) + 0.1
					if l.has("stat"):
						s.bump(l.stat[0], float(l.stat[1]))
					Cerita.periksa(sim)
					if c.l != lama or c.st == "selesai":
						break
					s.day += 1
				if c.l == lama and c.st != "selesai":
					yes(false, "%s.%s: tidak pernah selesai menunggu" % [id, lama])
					return {}
	yes(false, "%s %s: berputar-putar tanpa akhir" % [id, putus])
	return {}


func _semua(cerita: Array) -> void:
	for d in cerita:
		var coba := [[]]
		var dapat := {}
		var lewat := {}
		var n := 0
		while not coba.is_empty() and n < 260:
			var h := _telusur(d.id, coba.pop_back())
			n += 1
			if h.is_empty():
				continue
			coba.append_array(h.cabang)
			dapat[h.akhir] = true
			for k in h.jejak:
				lewat[k] = true
			var s: GameState = h.sim.s
			yes(Cerita.usai(s, d.id) and Cerita.usai(s, d.id, [h.akhir]) and s.tugas.is_empty(), d.id + ": tercatat tuntas")
			yes(s.tracked != "cerita:" + d.id, d.id + ": tidak lagi dilacak")
			var t := SaveCodec.decode(SaveCodec.encode(s))
			yes(t.ok and t.state.cerita.has(d.id), d.id + ": tersimpan")
			Dekor.daftar(s)
			for o in Cerita.penutup(d.id, h.akhir).get("kenang", {}):
				yes(not Cerita.kenangan(s, o, 6).is_empty(), "%s: %s mengenangnya" % [d.id, o])
		yes(coba.is_empty(), "%s: semua cabangnya terjangkau dalam %d jalan" % [d.id, n])
		for k in d.langkah:
			var l: Dictionary = d.langkah[k]
			if l.k == "akhir":
				yes(dapat.has(l.kode), "%s: penutup %s bisa dicapai" % [d.id, l.kode])
			else:
				yes(lewat.has(k), "%s: langkah %s pernah dilewati" % [d.id, k])
		if OS.has_environment("RINCI"):
			print("      %-16s %d jalan, penutup %s" % [d.id, n, dapat.keys()])


func uji_cabang_a() -> bool:
	_semua(Db.cerita.isi.filter(func(d): return d.tokoh in ["vina", "tio", "afan"]))
	return true


func uji_cabang_b() -> bool:
	_semua(Db.cerita.isi.filter(func(d): return d.tokoh in ["reza", "ariski", "bian"]))
	return true


func uji_cabang_c() -> bool:
	_semua(Db.cerita.isi.filter(func(d): return not d.tokoh in ["vina", "tio", "afan", "reza", "ariski", "bian"]))
	return true


# ---------------------------------------------------------------- letak di dunia
func _bebas(q: Vector2, di: String) -> void:
	var g := w.grid
	yes(not g.blocked(q, Pemain.HALF), "%s: titik %s tidak di dalam benda %s" % [di, q, w.grid.unstuck(q, Pemain.HALF)])
	yes(not g.is_water(q), "%s: titik %s bukan air" % [di, q])
	var j := w.penduduk.jalan.dekat(q, false, 1200.0)
	yes(not j.is_empty(), "%s: titik %s dekat jalan" % [di, q])
	if not j.is_empty():
		var l := g.path(j.titik, q)
		yes(not l.is_empty() and l[-1].distance_to(q) < 40.0, "%s: titik %s bisa dicapai dari %s" % [di, q, j.titik])


func _titik(at: Variant) -> Vector2:
	return Vector2(at[0], at[1]) if at is Array else Tempat.titik(at)


func uji_letak() -> bool:
	await _dunia(9.0, true)
	for d in Db.cerita.isi:
		for k in d.langkah:
			var l: Dictionary = d.langkah[k]
			var di := "%s.%s" % [d.id, k]
			var pasang: Array[Rect2] = []
			for b in l.get("benda", []):
				if b.size() > 3:
					var r := Rect2(b[1] - b[3][0] * 0.5, b[2] - b[3][1] + (b[4] if b.size() > 4 else 0.0), b[3][0], b[3][1])
					pasang.append(r)
					w.grid.add_solid(r)
			var orang := []
			if l.has("di"):
				orang.append([l.orang] + l.di)
			orang.append_array(l.get("hadir", []))
			for h in orang:
				var q := Vector2(h[1], h[2])
				_bebas(q, "%s %s" % [di, h[0]])
				var act: String = h[5] if h.size() > 5 else ""
				var rupa := Db.rupa(h[0])
				yes(act == "" or Art.frames("orang/%s/%s/d" % [rupa, act]) > 0 or Art.frames("%s/%s/d" % [rupa, act]) > 0 or Orang.GANTI.has(act), "%s: %s (%s) punya gerak %s" % [di, h[0], rupa, act])
				for h2 in orang:
					if h2 != h:
						yes(q.distance_to(Vector2(h2[1], h2[2])) > 15.0, "%s: %s dan %s tidak bertumpuk" % [di, h[0], h2[0]])
			for a in l.get("langkah", []):
				var t := "%s '%s'" % [di, a.teks]
				match a.k:
					"titik":
						if a.di is Array:
							for q in a.di:
								if q.begins_with("@"): _bebas(Tempat.titik(q), t)
						elif a.di.begins_with("@"): _bebas(Tempat.titik(a.di), t)
					"ke", "gim", "jaga", "iring":
						if a.di.begins_with("@"): _bebas(Tempat.titik(a.di), t)
						else: yes(Tempat.titik(a.di) != Vector2.ZERO, t + ": tempatnya ada")
					"bawa":
						for q in [a.dari, a.ke]:
							if q.begins_with("@"): _bebas(Tempat.titik(q), t)
					"cari":
						for q in a.di if a.di is Array else []:
							if q is String and q.begins_with("@"): _bebas(Tempat.titik(q), t)
			for r in pasang:
				w.grid.remove_solid(r)
	return true


## Bekas cerita tidak menutup jalan, pintu, atau tempat berdiri orang.
func uji_letak_bekas() -> bool:
	await _dunia(9.0, true, 100)
	var s := w.sim.s
	for b in Db.cerita.bekas:
		s.flags = {"jembatan": true, b.flag: s.day - (0 if b.has("sampai") else 80)}
		w.dekor.segarkan()
		var ada := Cerita.benda(s)
		yes(not ada.is_empty(), "bekas %s tampak di dunia" % b.flag)
		for e in ada:
			yes(w.dekor.isi.has(e.id), "bekas %s terpasang" % e.gbr)
			var r: Rect2 = w.dekor.isi[e.id].padat
			for t in Db.map.tempat:
				yes(r.size == Vector2.ZERO or not r.grow(6.0).has_point(Vector2(Db.map.tempat[t][0], Db.map.tempat[t][1])), "bekas %s tidak menutup %s" % [e.gbr, t])
		for p in Db.map.parkir:
			var q := Vector2(Db.map.parkir[p][0], Db.map.parkir[p][1])
			for e in ada:
				yes(e.padat == Vector2.ZERO or e.at.distance_to(q) > 60.0, "bekas %s tidak di tempat parkir %s" % [e.gbr, p])
	s.flags = {"jembatan": true}
	w.dekor.segarkan()
	eq(Cerita.benda(s).size(), 0, "tanpa penanda tidak ada bekas")
	return true


# ---------------------------------------------------------------- dimainkan di dunia
## Jalankan jam dan dunia bersama-sama sampai jam tertentu.
func _sampai(jam: float) -> void:
	var s := w.sim.s
	for i in 60000:
		if s.hour >= jam:
			return
		w.sim.advance(World.LANGKAH)
		w._process(World.LANGKAH)
		s.energy = 100.0


func _adegan(di: int, dari: int) -> Array:
	var out := []
	for d in Db.cerita.isi:
		for k in d.langkah:
			var l: Dictionary = d.langkah[k]
			if (l.has("di") or l.has("hadir")) and l.k in ["bicara", "tunggu"]:
				out.append([d.id, k])
	return range(out.size()).filter(func(i): return i % dari == di).map(func(i): return out[i])


## Semua orang yang dipanggil sebuah adegan benar-benar sampai di tempatnya, berangkat dari kegiatan mereka hari itu.
func _hadir(di: int) -> bool:
	for a in _adegan(di, 4):
		var l: Dictionary = Cerita.def(a[0]).langkah[a[1]]
		var jam: Array = l.get("jam", [10.0, 18.0])
		var hari := 2
		if a[0] == "afan_libur":
			hari = 3                                         # Rabu: Afan memang di puskesmas
		var awal := maxf(5.6, float(jam[0]) - float(l.get("dini", 0.8)))
		await _dunia(awal, true, hari)
		var s := w.sim.s
		s.flags["afan_istirahat"] = a[0].begins_with("afan") and a[0] != "afan_pulang"
		s.cerita[a[0]] = {"st": "aktif", "l": a[1], "h": s.day, "j": s.hour, "v": {}, "pilih": [], "jejak": [], "akhir": "", "hari": 0, "kali": 0, "tunda": 0, "kumpul": []}
		w.dekor.segarkan()
		_sampai(maxf(float(jam[0]), awal) + 0.9)
		for h in ([[l.orang] + l.di] if l.has("di") else []) + l.get("hadir", []):
			var n: Warga = w.penduduk.per_id[h[0]]
			yes(not n.inside and not n.naik and n.pos.distance_to(Vector2(h[1], h[2])) < 26.0, "%s.%s: %s sampai di (%d, %d), kini di %s %s dalam %s naik %s" % [a[0], a[1], h[0], h[1], h[2], n.pos.round(), n.place, n.inside, n.naik])
			if h.size() > 6:
				yes(n.alas == float(h[6]), "%s.%s: %s di atas ring" % [a[0], a[1], h[0]])
	return true


func uji_hadir_a() -> bool: return await _hadir(0)
func uji_hadir_b() -> bool: return await _hadir(1)
func uji_hadir_c() -> bool: return await _hadir(2)
func uji_hadir_d() -> bool: return await _hadir(3)


## Mainkan satu cerita dari awal sampai penutup lewat dunia, selalu mengambil pilihan ke-`pilih`.
func _mainkan(d: Dictionary, pilih: int) -> void:
	await _dunia(9.0, true, 4)
	var s := w.sim.s
	s.money = 3000000
	Cerita.mulai(w.sim, d.id)
	for i in 40:
		var c: Dictionary = s.cerita[d.id]
		if c.st == "selesai":
			yes(true, d.id + " tuntas")
			w._process(0.05)
			return
		var l := Cerita.langkah(s, d.id)
		var lama: String = c.l
		s.energy = 100.0
		match l.k:
			"bicara":
				if l.has("jam"):
					s.hour = float(l.jam[0]) + 0.1
				var p := Cerita.pilihan(s, d.id)
				Cerita.pilih(w.sim, d.id, -1 if p.is_empty() else p[pilih % p.size()])
			"tugas":
				if l.has("jam"):
					s.hour = float(l.jam[0]) + 0.1
				if s.tugas.is_empty():
					var why := Cerita.kerjakan(w.sim, d.id)
					if why != "":
						yes(false, "%s.%s tidak bisa dikerjakan: %s" % [d.id, lama, why])
						return
				if not _kerjakan({"id": d.id + "." + lama}):
					return
				if w.player.vehicle != "":
					w._dismount()
			"tunggu":
				for h in 40:
					if l.has("acara"):
						Acara.hari_ini(s)
						s.acara.id = [l.acara]
						s.hour = 23.5
					elif l.has("jam"):
						s.hour = float(l.jam[0]) + 0.1
					if l.has("stat"):
						s.bump(l.stat[0], float(l.stat[1]))
					Cerita.periksa(w.sim)
					if c.l != lama or c.st == "selesai":
						break
					s.day += 1
				s.hour = 9.0
	yes(false, d.id + ": tidak pernah tuntas")


func _main(di: int) -> bool:
	var pilih := int(OS.get_environment("PILIH")) if OS.has_environment("PILIH") else 0
	for i in Db.cerita.isi.size():
		var d: Dictionary = Db.cerita.isi[i]
		if i % 4 != di or OS.has_environment("CERITA") and not d.id in OS.get_environment("CERITA").split(","):
			continue
		var t := Time.get_ticks_msec()
		await _mainkan(d, pilih)
		if OS.has_environment("RINCI"):
			print("      %-16s %.1f detik" % [d.id, (Time.get_ticks_msec() - t) / 1000.0])
	return true


func uji_main_a() -> bool: return await _main(0)
func uji_main_b() -> bool: return await _main(1)
func uji_main_c() -> bool: return await _main(2)
func uji_main_d() -> bool: return await _main(3)
