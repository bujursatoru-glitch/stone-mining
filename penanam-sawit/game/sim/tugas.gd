class_name Tugas
extends RefCounted
## Tugas lapangan yang sedang dikerjakan: kerja sampingan, bantuan untuk cerita, dan kegiatan warga. Keadaannya di `s.tugas`, jadi ikut tersimpan.
## Satu tugas adalah deretan langkah, dan setiap langkah punya jenis `k`:
##   titik  kerjakan beberapa titik di dunia          {at: [[x,y]..], st: [0..], anim, detik, suara, urut}
##   ke     datangi satu tempat                       {at}
##   gim    permainan keterampilan di satu tempat     {at, gim, isi, jam}
##   bawa   angkut barang bolak-balik                 {dari, ke, n, j, pegang, muat, taruh}
##   rute   kemudikan kendaraan dinas ke perhentian   {henti: [{at, teks, ikon, detik}], j}
##   temui  bicara dengan seseorang                   {orang, kata: [..], pilihan: [{teks, jawab, nilai, hasil}]}
##   cari   periksa beberapa tempat sampai ketemu     {at: [[x,y]..], nama: [..], ada, st: [0..], salah, dapat, kosong: [..]}
##   jaga   berada di sekitar satu tempat sekian detik {at, jari, detik, j, luar, amati: [[detik, teks]..], jauhi: [x,y,r], tegur}
##   iring  berjalan bersama seseorang sampai tujuan   {orang, at, kata: [..]}
## Semuanya memakai `teks` untuk papan tugas dan `ikon` untuk penanda di dunia.

const JANGKAU := {"titik": 40.0, "ke": 46.0, "gim": 46.0, "bawa": 42.0, "rute": 96.0, "temui": 54.0, "cari": 42.0, "jaga": 90.0, "iring": 60.0}
const TEBAKAN := [100.0, 85.0, 70.0, 55.0]       ## nilai langkah cari menurut banyaknya salah periksa


static func ada(s: GameState) -> bool:
	return not s.tugas.is_empty()


## Tugas ini berasal dari urusan tertentu, misalnya "kerja" atau "cerita".
static func dari(s: GameState, asal: String) -> String:
	var id: String = s.tugas.get("id", "")
	return id.get_slice(":", 1) if id.begins_with(asal + ":") else ""


static func kini(s: GameState) -> Dictionary:
	return {} if s.tugas.is_empty() else s.tugas.langkah[int(s.tugas.i)]


## Mulai tugas baru. `opsi`: dinas (id kendaraan dinas), lalin (kendaraan warga yang dipinjam), warna (seragam).
static func buat(sim: Sim, id: String, judul: String, ikon: String, langkah: Array, opsi := {}) -> String:
	var s := sim.s
	if ada(s):
		return Db.t("Selesaikan dulu pekerjaan yang sedang berjalan.")
	for l in langkah:
		match l.k:
			"titik": l["st"] = l.at.map(func(_e): return 0)
			"bawa": l.merge({"j": 0, "pegang": false})
			"rute": l["j"] = 0
			"cari": l.merge({"st": l.at.map(func(_e): return 0), "salah": 0})
			"jaga": l.merge({"j": 0.0, "luar": 0.0, "tegur": 0, "ke": 0})
		l["w"] = 0.0
	s.tugas = {"id": id, "judul": judul, "ikon": ikon, "langkah": langkah, "i": 0, "nilai": [], "bentur": 0.0, "hari": s.day, "jam": s.hour}
	s.tugas.merge(opsi)
	if opsi.get("dinas", "") != "":
		var p: Array = Db.map.parkir[opsi.parkir]
		s.vehicles[opsi.dinas] = {"bbm": Db.get_def("vehicle", opsi.dinas).tangki, "kondisi": 100.0, "mogok": false, "lots": [], "x": float(p[0]), "y": float(p[1]), "arah": int(p[2]), "dinas": true}
	sim.kabar.emit("tugas", {"apa": "mulai"})
	return ""


## Titik yang perlu didatangi sekarang: [{i, at, teks, ikon, r}]. Nomor -1 hanya penunjuk arah, misalnya ke kendaraan dinas.
static func sasaran(s: GameState) -> Array:
	var l := kini(s)
	if l.is_empty():
		return []
	var out := []
	match l.k:
		"titik":
			for i in l.at.size():
				if int(l.st[i]) == 0:
					out.append(_titik(i, l.at[i], l, l.get("aksi", l.teks)))
					if l.get("urut", false):
						break
		"ke", "gim", "temui":
			out.append(_titik(0, l.at, l, l.get("aksi", l.teks)))
		"jaga", "iring":                                       # berjalan sendiri selama pemain berada di sana
			out.append({"i": -1, "at": Vector2(l.at[0], l.at[1]), "teks": l.teks, "ikon": l.ikon, "r": float(l.get("jari", JANGKAU[l.k])), "zona": l.k == "jaga"})
		"cari":
			for i in l.at.size():
				if int(l.st[i]) == 0:
					out.append(_titik(i, l.at[i], l, l.nama[i]))
		"bawa":
			out.append(_titik(0, l.ke if l.pegang else l.dari, l, l.taruh if l.pegang else l.muat))
		"rute":
			var d: String = s.tugas.get("dinas", "")
			if d != "" and s.active_vehicle != d and s.vehicles.has(d):
				out.append({"i": -1, "at": Vector2(s.vehicles[d].x, s.vehicles[d].y), "teks": "", "ikon": "kendaraan", "r": 0.0})
			else:
				var h: Dictionary = l.henti[int(l.j)]
				out.append({"i": 0, "at": Vector2(h.at[0], h.at[1]), "teks": h.teks, "ikon": h.get("ikon", l.ikon), "r": JANGKAU.rute})
	return out


static func _titik(i: int, at: Array, l: Dictionary, teks: String) -> Dictionary:
	return {"i": i, "at": Vector2(at[0], at[1]), "teks": teks, "ikon": l.ikon, "r": JANGKAU[l.k]}


## Yang tampil di papan tugas: [[teks, selesai], ...]
static func papan(s: GameState) -> Array:
	var out := []
	if s.tugas.is_empty():
		return out
	for i in s.tugas.langkah.size():
		var l: Dictionary = s.tugas.langkah[i]
		if i < int(s.tugas.i):
			out.append([l.teks, true])
		elif i == int(s.tugas.i):
			var t: String = l.teks
			match l.k:
				"titik": t += " (%d/%d)" % [l.st.count(1) + l.st.count(1.0), l.st.size()]
				"bawa": t += " (%d/%d)" % [int(l.j), int(l.n)]
				"cari": t += " (%d/%d)" % [l.st.count(1) + l.st.count(1.0), l.st.size()]
				"jaga": t += " (%d%%)" % int(clampf(float(l.j) / float(l.detik), 0.0, 1.0) * 100.0)
				"rute":
					if s.tugas.get("dinas", "") != "" and s.active_vehicle != s.tugas.dinas:
						t = Db.t("Naik %s") % Db.get_def("vehicle", s.tugas.dinas).nama
					else:
						t = "%s (%d/%d)" % [l.henti[int(l.j)].teks, int(l.j) + 1, l.henti.size()]
			out.append([t, false])
	return out


## Kerja di sasaran ini butuh gerak tangan apa: {anim, detik, suara}.
static func gerak(s: GameState) -> Dictionary:
	var l := kini(s)
	var h: Dictionary = l.henti[int(l.j)] if l.get("k", "") == "rute" else l
	return {"anim": h.get("anim", "ambil"), "detik": float(h.get("detik", 0.8)), "suara": h.get("suara", "ambil")}


## Satu sasaran selesai dikerjakan.
static func tandai(sim: Sim, i: int) -> void:
	var s := sim.s
	var l := kini(s)
	if l.is_empty():
		return
	s.energy = maxf(0.0, s.energy - float(l.get("energi", 1.0)))
	match l.k:
		"titik":
			if i < 0 or i >= l.st.size() or int(l.st[i]) != 0:
				return
			l.st[i] = 1
			if not l.st.any(func(x): return int(x) == 0):
				_lanjut(sim, _tepat(l, l.st.size() * (float(l.get("detik", 0.8)) + 3.4) + 14.0))
				return
		"bawa":
			l.pegang = not l.pegang
			if not l.pegang:
				l.j = int(l.j) + 1
				if l.j >= int(l.n):
					_lanjut(sim, _tepat(l, l.n * (4.0 + 2.0 * Vector2(l.dari[0], l.dari[1]).distance_to(Vector2(l.ke[0], l.ke[1])) / 62.0) + 14.0))
					return
		"rute":
			var isi := int(l.henti[int(l.j)].get("muat", -1))
			if isi >= 0 and s.vehicles.has(s.tugas.get("dinas", "")):
				s.vehicles[s.tugas.dinas]["penuh"] = isi == 1
			if l.henti[int(l.j)].get("tiba", "") != "":
				Mbg.tiba(s, l.henti[int(l.j)].tiba)
			l.j = int(l.j) + 1
			if l.j >= l.henti.size():
				_lanjut(sim, clampf(100.0 - float(s.tugas.bentur) * 7.0, 40.0, 100.0))
				return
		"ke", "iring":
			_lanjut(sim, -1.0)
			return
		"cari":
			if i < 0 or i >= l.st.size() or int(l.st[i]) != 0:
				return
			if i == int(l.ada):
				sim.kabar.emit("tugas", {"apa": "ketemu", "teks": l.dapat, "ikon": l.ikon})
				_lanjut(sim, TEBAKAN[mini(int(l.salah), TEBAKAN.size() - 1)])
				return
			l.st[i] = 1
			sim.kabar.emit("tugas", {"apa": "kosong", "teks": l.kosong[int(l.salah) % l.kosong.size()]})
			l.salah = int(l.salah) + 1
			return
		_:
			return
	sim.kabar.emit("tugas", {"apa": "titik"})


## Nilai ketepatan waktu: penuh sampai batas wajarnya, lalu turun pelan.
static func _tepat(l: Dictionary, wajar: float) -> float:
	return clampf(100.0 - maxf(0.0, float(l.w) - wajar) / wajar * 45.0, 60.0, 100.0)


## Pemain sedang berjaga. `dalam` berada di tempatnya, `dekat` terlalu dekat dengan yang diamati.
static func jaga(sim: Sim, delta: float, dalam: bool, dekat: bool) -> void:
	var l := kini(sim.s)
	if l.get("k", "") != "jaga":
		return
	if dekat:
		if not l.get("dekat", false):
			l.tegur = int(l.tegur) + 1
			sim.kabar.emit("tugas", {"apa": "kosong", "teks": l.get("tegur_teks", Db.t("Terlalu dekat. Mundur sedikit."))})
		l["dekat"] = true
		return
	l["dekat"] = false
	if not dalam:
		if float(l.j) > 0.0:
			l.luar = float(l.luar) + delta
		return
	l.j = float(l.j) + delta
	var a: Array = l.get("amati", [])
	if int(l.ke) < a.size() and float(l.j) >= float(a[int(l.ke)][0]):
		sim.kabar.emit("tugas", {"apa": "ketemu", "teks": a[int(l.ke)][1], "ikon": l.ikon})
		l.ke = int(l.ke) + 1
	if float(l.j) >= float(l.detik):
		_lanjut(sim, clampf(100.0 - maxf(0.0, float(l.luar) - 4.0) * 2.5 - int(l.tegur) * 14.0, 40.0, 100.0))


## Hasil permainan keterampilan 0..100.
static func nilai_gim(sim: Sim, nilai: float) -> void:
	var l := kini(sim.s)
	if l.get("k", "") != "gim":
		return
	sim.s.energy = maxf(0.0, sim.s.energy - float(l.get("energi", 4.0)))
	Layanan.lewat(sim, float(l.get("jam", 0.6)))
	if ada(sim.s):
		_lanjut(sim, nilai)


## Percakapan pada langkah `temui` selesai. `i` adalah pilihan yang diambil, -1 kalau tidak ada pilihan.
static func jawab(sim: Sim, i: int) -> void:
	var l := kini(sim.s)
	if l.get("k", "") != "temui":
		return
	var nilai := -1.0
	if i >= 0:
		if dari(sim.s, "kejadian") != "":
			Kejadian.langkah_usai(sim.s, dari(sim.s, "kejadian"), int(sim.s.tugas.i), i)
		var p: Dictionary = l.pilihan[i]
		nilai = float(p.nilai)
		if not p.get("hasil", {}).is_empty():
			(sim.s.tugas.get_or_add("hasil", []) as Array).append_array(Acara.hasil(sim, p.hasil, 2, ""))
	Hubungan.tambah(sim.s, l.orang, 0.5, 0.5)
	_lanjut(sim, nilai)


static func _lanjut(sim: Sim, nilai: float) -> void:
	var t := sim.s.tugas
	if nilai >= 0.0:
		t.nilai.append(roundf(nilai))
	if dari(sim.s, "kejadian") != "":
		Kejadian.langkah_usai(sim.s, dari(sim.s, "kejadian"), int(t.i))
	t.i = int(t.i) + 1
	if t.i < t.langkah.size():
		sim.kabar.emit("tugas", {"apa": "langkah"})
		return
	_akhir(sim)


## Selesaikan sekarang dengan nilai langkah yang sudah dikerjakan. Yang belum mulai apa-apa dianggap batal.
static func tutup(sim: Sim) -> void:
	if ada(sim.s):
		if int(sim.s.tugas.i) > 0:
			_akhir(sim)
		else:
			batal(sim)


static func _akhir(sim: Sim) -> void:
	var t := sim.s.tugas
	_lepas_kendaraan(sim)
	sim.s.tugas = {}
	var rata := 100.0
	if not t.nilai.is_empty():
		rata = t.nilai.reduce(func(a, b): return a + b, 0.0) / t.nilai.size()
	var hasil := {"apa": "selesai", "id": t.id, "nilai": rata}
	match (t.id as String).get_slice(":", 0):
		"kerja": hasil.merge(Kerja.selesai(sim, t.id.get_slice(":", 1), rata))
		"acara": hasil.merge(Acara.selesai(sim, t.id.get_slice(":", 1), rata))
		"sekolah": hasil.merge(Sekolah.selesai(sim, t.id.get_slice(":", 1), t.id.get_slice(":", 2), rata))
		"kejadian": hasil.merge(Kejadian.selesai(sim, t.id.get_slice(":", 1), t.id.get_slice(":", 2), rata))
		"siaga": hasil.merge(Siaga.selesai(sim, t.id.get_slice(":", 1), rata, t))
		"suara": hasil.merge(Suara.selesai(sim, t.id.get_slice(":", 1), rata))
		"dunia": hasil.merge(Dunia.selesai(sim, t.id.get_slice(":", 1), rata))
		"siap": hasil.merge(Dunia.siap_usai(sim, t.id.get_slice(":", 1), rata))
		"cerita": Cerita.tugas_usai(sim, t.id.get_slice(":", 1), rata, t)
	if hasil.has("hasil"):
		hasil.hasil = t.get("hasil", []) + hasil.hasil
	sim.kabar.emit("tugas", hasil)
	sim.after()


## Kendaraan dinas dikembalikan. Muatan pemain yang tertinggal di baknya kembali ke tas.
static func _lepas_kendaraan(sim: Sim) -> void:
	var s := sim.s
	var d: String = s.tugas.get("dinas", "")
	if d == "" or not s.vehicles.has(d):
		return
	sim.kabar.emit("dinas_kembali", {"id": d})         # dunia menurunkan pemain dulu selagi kendaraannya masih ada
	if s.active_vehicle == d:
		sim.set_vehicle("")
	for l in s.vehicles[d].get("lots", []):
		s.bag.add_lot(l)
	s.vehicles.erase(d)
	sim.kabar.emit("dinas_lepas", {"id": d, "lalin": s.tugas.get("lalin", "")})


## Hari berganti: giliran kerja, acara, dan bantuan sekolah kemarin sudah lewat. Tugas cerita boleh dilanjutkan.
static func hari(sim: Sim) -> void:
	if ["kerja", "acara", "sekolah"].any(func(k): return dari(sim.s, k) != "") or dari(sim.s, "suara") != "" and sim.s.day >= int(sim.s.lapor.get("suara", {}).get("hari", 0)):
		batal(sim)
	var d := dari(sim.s, "dunia")
	var a := dari(sim.s, "siap")
	if d != "" and Kejadian.sekarang(sim.s) >= float(Dunia.ambil(sim.s, d).get("sampai", 0.0)) or a != "" and int(Dunia.rencana(sim.s, a).get("hari", 0)) <= sim.s.day:
		batal(sim)


## Simpanan memuat tugas yang masih bisa dilanjutkan.
static func sah(t: Dictionary) -> bool:
	if not t.get("langkah") is Array or t.langkah.is_empty() or not t.get("id") is String or not t.get("nilai") is Array:
		return false
	var i := int(t.get("i", -1))
	if i < 0 or i >= t.langkah.size():
		return false
	var asal: String = t.id.get_slice(":", 0)
	if asal in ["kerja", "acara", "sekolah", "cerita"] and not Db.has_def(asal, t.id.get_slice(":", 1)):
		return false
	if asal == "dunia" and Dunia.def(t.id.get_slice(":", 1)).is_empty() or asal == "siap" and Dunia.gagasan(t.id.get_slice(":", 1)).is_empty():
		return false
	return t.langkah.all(_langkah_sah)


static func _langkah_sah(l: Dictionary) -> bool:
	match l.get("k", ""):
		"gim": return Db.gims.get(l.get("gim", ""), {}).has(l.get("isi", ""))
		"temui", "iring": return not Db.orang(l.get("orang", "")).is_empty() and l.get("at") is Array
		"jaga": return l.get("at") is Array and l.has("j") and l.has("detik")
		"cari": return l.get("st") is Array and l.get("ada") != null
	return JANGKAU.has(l.get("k", ""))


## Berhenti di tengah jalan.
static func batal(sim: Sim) -> void:
	if not ada(sim.s):
		return
	_lepas_kendaraan(sim)
	var id: String = sim.s.tugas.id
	sim.s.tugas = {}
	if id.begins_with("kerja:"):
		Kerja.ditinggal(sim, id.get_slice(":", 1))
	elif id.begins_with("cerita:"):
		Cerita.ditinggal(sim, id.get_slice(":", 1))
	sim.kabar.emit("tugas", {"apa": "batal", "id": id})
	sim.after()


## Waktu bermain yang terpakai pada langkah ini.
static func tick(s: GameState, detik: float) -> void:
	var l := kini(s)
	if not l.is_empty():
		l.w = float(l.w) + detik


static func bentur(s: GameState, kuat: float) -> void:
	if ada(s) and s.active_vehicle != "" and s.active_vehicle == s.tugas.get("dinas", ""):
		s.tugas.bentur = float(s.tugas.bentur) + clampf(kuat, 0.2, 1.2)
