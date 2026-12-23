class_name Tugas
extends RefCounted
## Tugas lapangan yang sedang dikerjakan: kerja sampingan, bantuan untuk cerita, dan kegiatan warga. Keadaannya di `s.tugas`, jadi ikut tersimpan.
## Satu tugas adalah deretan langkah, dan setiap langkah punya jenis `k`:
##   titik  kerjakan beberapa titik di dunia          {at: [[x,y]..], st: [0..], anim, detik, suara, urut}
##   ke     datangi satu tempat                       {at}
##   gim    permainan keterampilan di satu tempat     {at, gim, isi, jam}
##   bawa   angkut barang bolak-balik                 {dari, ke, n, j, pegang, muat, taruh}
##   rute   kemudikan kendaraan dinas ke perhentian   {henti: [{at, teks, ikon, detik}], j}
## Semuanya memakai `teks` untuk papan tugas dan `ikon` untuk penanda di dunia.

const JANGKAU := {"titik": 40.0, "ke": 46.0, "gim": 46.0, "bawa": 42.0, "rute": 96.0}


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
		"ke", "gim":
			out.append(_titik(0, l.at, l, l.get("aksi", l.teks)))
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
			l.j = int(l.j) + 1
			if l.j >= l.henti.size():
				_lanjut(sim, clampf(100.0 - float(s.tugas.bentur) * 7.0, 40.0, 100.0))
				return
		"ke":
			_lanjut(sim, -1.0)
			return
		_:
			return
	sim.kabar.emit("tugas", {"apa": "titik"})


## Nilai ketepatan waktu: penuh sampai batas wajarnya, lalu turun pelan.
static func _tepat(l: Dictionary, wajar: float) -> float:
	return clampf(100.0 - maxf(0.0, float(l.w) - wajar) / wajar * 45.0, 60.0, 100.0)


## Hasil permainan keterampilan 0..100.
static func nilai_gim(sim: Sim, nilai: float) -> void:
	var l := kini(sim.s)
	if l.get("k", "") != "gim":
		return
	sim.s.energy = maxf(0.0, sim.s.energy - float(l.get("energi", 4.0)))
	Layanan.lewat(sim, float(l.get("jam", 0.6)))
	if ada(sim.s):
		_lanjut(sim, nilai)


static func _lanjut(sim: Sim, nilai: float) -> void:
	var t := sim.s.tugas
	if nilai >= 0.0:
		t.nilai.append(roundf(nilai))
	t.i = int(t.i) + 1
	if t.i < t.langkah.size():
		sim.kabar.emit("tugas", {"apa": "langkah"})
		return
	_lepas_kendaraan(sim)
	sim.s.tugas = {}
	var rata := 100.0
	if not t.nilai.is_empty():
		rata = t.nilai.reduce(func(a, b): return a + b, 0.0) / t.nilai.size()
	var hasil := {"apa": "selesai", "id": t.id, "nilai": rata}
	match (t.id as String).get_slice(":", 0):
		"kerja": hasil.merge(Kerja.selesai(sim, t.id.get_slice(":", 1), rata))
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


## Hari berganti: giliran kerja kemarin dianggap ditinggalkan. Tugas cerita dan acara boleh dilanjutkan.
static func hari(sim: Sim) -> void:
	if dari(sim.s, "kerja") != "":
		batal(sim)


## Simpanan memuat tugas yang masih bisa dilanjutkan.
static func sah(t: Dictionary) -> bool:
	if not t.get("langkah") is Array or t.langkah.is_empty() or not t.get("id") is String or not t.get("nilai") is Array:
		return false
	var i := int(t.get("i", -1))
	if i < 0 or i >= t.langkah.size():
		return false
	if t.id.begins_with("kerja:") and not Db.has_def("kerja", t.id.get_slice(":", 1)):
		return false
	return not t.langkah.any(func(l): return l.get("k", "") == "gim" and not Db.gims.get(l.gim, {}).has(l.isi))


## Berhenti di tengah jalan.
static func batal(sim: Sim) -> void:
	if not ada(sim.s):
		return
	_lepas_kendaraan(sim)
	var id: String = sim.s.tugas.id
	sim.s.tugas = {}
	if id.begins_with("kerja:"):
		Kerja.ditinggal(sim, id.get_slice(":", 1))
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
