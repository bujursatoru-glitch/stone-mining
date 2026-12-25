class_name Kredit
extends RefCounted
## Pinjaman Bank Etam: usaha, kendaraan, dan pengembangan kebun. Pinjaman koperasi diurus Kopdes.
## Semua angka ditunjukkan sebelum pemain setuju. Batas seluruh utang mengikuti usaha dan riwayat bayarnya.
##
## `s.kredit` = {skor, aktif: [{jenis, pokok, jasa, kali, bayar, angsur, total, sisa, jatuh, denda, macet, barang}], lunas}


static func d() -> Dictionary:
	return Db.modal.aturan


static func siap(s: GameState) -> Dictionary:
	if s.kredit.is_empty():
		s.kredit = {"skor": float(d().skor_awal), "aktif": [], "lunas": 0}
	return s.kredit


static func jenis(id: String) -> Dictionary:
	return Db.get_def("pinjaman", id)


static func aktif(s: GameState, id := "") -> Array:
	return siap(s).aktif.filter(func(p): return id == "" or p.jenis == id)


static func ambil(s: GameState, id: String) -> Dictionary:
	var l := aktif(s, id)
	return {} if l.is_empty() else l[0]


## Seluruh utang pemain, termasuk pinjaman koperasi dan pajak yang belum dibayar.
static func utang(s: GameState) -> int:
	var t := int(Kopdes.pinjaman(s).get("sisa", 0)) + int(Kopdes.pinjaman(s).get("denda", 0)) + int(s.tax.get("tagihan", 0))
	for p in aktif(s):
		t += int(p.sisa) + int(p.denda)
	return t


## Rata-rata uang masuk harian sepuluh hari terakhir.
static func masuk_harian(s: GameState) -> float:
	var l: Array = s.harian.slice(-10)
	var t := 0.0
	for h in l:
		t += float(h.m)
	return t / maxf(1.0, l.size())


static func batas(s: GameState) -> int:
	var k := clampf(float(siap(s).skor) / 60.0, 0.3, 1.5)
	var n := (float(d().batas_dasar) * (1.0 + s.karier) + masuk_harian(s) * float(d().batas_kali)) * k
	return int(minf(n, float(d().batas_maks)) / 50000.0) * 50000


## Sisa ruang utang sebelum bank menolak.
static func ruang(s: GameState) -> int:
	return maxi(0, batas(s) - utang(s))


static func syarat(s: GameState, id: String) -> String:
	var j := jenis(id)
	if s.level < int(j.get("level", 1)):
		return Db.t("Perlu level %d") % int(j.level)
	if j.has("perlu") and not s.has_doc(j.perlu):
		return Db.t("Butuh ") + Db.get_def("doc", j.perlu).nama
	if s.reputation < float(j.get("reputasi", 0.0)):
		return Db.t("Perlu reputasi %d") % int(j.reputasi)
	if not ambil(s, id).is_empty():
		return Db.t("Selesaikan dulu pinjaman yang berjalan.")
	if aktif(s).any(func(p): return p.get("macet", false)):
		return Db.t("Ada pinjaman yang macet. Bank belum mau memberi yang baru.")
	if float(siap(s).skor) < float(d().skor_min):
		return Db.t("Riwayat bayarmu sedang buruk. Coba lagi sesudah beberapa hari tertib.")
	if maks(s, id) < int(j.min):
		return Db.t("Batas utangmu tersisa %s. Belum cukup.") % Fmt.rp(ruang(s))
	return ""


static func maks(s: GameState, id: String) -> int:
	return int(mini(int(jenis(id).maks), ruang(s)) / 50000.0) * 50000


## Hitungan lengkap sebelum tanda tangan: {pokok, admin, terima, jasa, kali, angsur, total, akhir}.
static func rencana(s: GameState, id: String, n: int, kali: int) -> Dictionary:
	var j := jenis(id)
	var lama := kali * int(d().selang)
	var jasa := int(ceil(n * float(j.bunga) * lama / 10.0 / 500.0)) * 500
	var admin := int(ceil(n * float(j.admin) / 500.0)) * 500
	return {"pokok": n, "admin": admin, "terima": n - admin, "jasa": jasa, "kali": kali, "total": n + jasa, "angsur": int(ceil((n + jasa) / float(kali) / 500.0)) * 500, "akhir": s.day + lama}


static func _buka(s: GameState, id: String, n: int, kali: int) -> Dictionary:
	var r := rencana(s, id, n, kali)
	var p := {"jenis": id, "pokok": n, "jasa": r.jasa, "kali": kali, "bayar": 0, "angsur": r.angsur, "total": r.total, "sisa": r.total, "jatuh": s.day + int(d().selang), "denda": 0, "macet": false, "barang": ""}
	siap(s).aktif.append(p)
	s.bump("kredit")
	return p


static func pinjam(sim: Sim, id: String, n: int, kali: int) -> String:
	var s := sim.s
	var why := syarat(s, id)
	if why != "":
		return why
	if id == "kendaraan" or n < int(jenis(id).min) or n > maks(s, id) or not jenis(id).tenor.any(func(x): return int(x) == kali):
		return Db.t("Di luar batas pinjamanmu")
	var r := rencana(s, id, n, kali)
	_buka(s, id, n, kali)
	Economy.pindah(s, n, "Pinjaman bank")
	Economy.pay(s, int(r.admin), "Jasa pinjaman")
	sim.after()
	return ""


static func muka(id: String) -> int:
	return int(ceil(float(Db.get_def("vehicle", id).harga) * float(jenis("kendaraan").muka) / 1000.0)) * 1000


## Beli kendaraan dengan uang muka. Kembali "" atau alasan gagalnya.
static func kendaraan(sim: Sim, id: String, kali: int) -> String:
	var s := sim.s
	var why := kendaraan_block(s, id)
	if why != "":
		return why
	var n := int(Db.get_def("vehicle", id).harga) - muka(id)
	var r := rencana(s, "kendaraan", n, kali)
	Economy.pindah(s, n, "Pinjaman bank")
	why = Business.buy_vehicle(s, id)
	if why != "":
		Economy.pindah(s, -n, "Pinjaman bank")
		return why
	Economy.pay(s, int(r.admin), "Jasa pinjaman")
	_buka(s, "kendaraan", n, kali)["barang"] = id
	sim.after()
	return ""


static func kendaraan_block(s: GameState, id: String) -> String:
	var v := Db.get_def("vehicle", id)
	var n := int(v.harga) - muka(id)
	var why := syarat(s, "kendaraan")
	if why != "":
		return why
	if s.vehicles.has(id):
		return Db.t("Sudah punya")
	if s.level < int(v.level):
		return Db.t("Butuh level %d") % int(v.level)
	if Karier.block(s, "vehicle", id) != "":
		return Karier.block(s, "vehicle", id)
	if n < int(jenis("kendaraan").min):
		return Db.t("Harganya terlalu kecil untuk dicicil")
	if n > ruang(s):
		return Db.t("Batas utangmu tersisa %s. Belum cukup.") % Fmt.rp(ruang(s))
	if s.money < muka(id) + int(rencana(s, "kendaraan", n, 6).admin):
		return Db.t("Uang muka belum cukup")
	return ""


# ---------------------------------------------------------------- membayar
static func tagihan(p: Dictionary) -> int:
	return mini(int(p.angsur), int(p.sisa)) + int(p.denda)


## Pelunasan lebih awal: bunga untuk angsuran yang belum berjalan tidak ditagih.
static func pelunasan(p: Dictionary) -> int:
	var bebas := int(floorf(float(p.jasa) * maxi(0, int(p.kali) - int(p.bayar) - 1) / float(p.kali)))
	return maxi(0, int(p.sisa) - bebas) + int(p.denda)


static func angsur(sim: Sim, id: String) -> String:
	var p := ambil(sim.s, id)
	if p.is_empty():
		return Db.t("Tidak ada pinjaman")
	if sim.s.money < tagihan(p):
		return Db.t("Uang belum cukup")
	_setor(sim.s, p, mini(int(p.angsur), int(p.sisa)))
	sim.after()
	return ""


static func lunasi(sim: Sim, id: String) -> String:
	var s := sim.s
	var p := ambil(s, id)
	if p.is_empty():
		return Db.t("Tidak ada pinjaman")
	var n := pelunasan(p)
	if s.money < n:
		return Db.t("Uang belum cukup")
	n -= int(p.denda)
	Economy.pay(s, int(p.denda), "Denda")
	var pokok := mini(n, int(p.sisa) - int(ceil(float(p.sisa) * float(p.jasa) / maxf(1.0, float(p.total)))))
	Economy.pindah(s, -pokok, "Pinjaman bank")
	Economy.pay(s, n - pokok, "Jasa pinjaman")
	_selesai(s, p)
	sim.after()
	return ""


static func _setor(s: GameState, p: Dictionary, n: int) -> void:
	Economy.pay(s, int(p.denda), "Denda")
	p.denda = 0
	var j := int(round(n * float(p.jasa) / maxf(1.0, float(p.total))))
	Economy.pindah(s, -(n - j), "Pinjaman bank")
	Economy.pay(s, j, "Jasa pinjaman")
	p.sisa = int(p.sisa) - n
	p.bayar = int(p.bayar) + 1
	siap(s).skor = clampf(float(s.kredit.skor) + (2.0 if s.day <= int(p.jatuh) else 0.5), 0.0, 100.0)
	p.jatuh = maxi(s.day, int(p.jatuh)) + int(d().selang)
	p.macet = false
	if int(p.sisa) <= 0:
		_selesai(s, p)


static func _selesai(s: GameState, p: Dictionary) -> void:
	siap(s).aktif.erase(p)
	s.kredit.lunas = int(s.kredit.lunas) + 1
	s.kredit.skor = clampf(float(s.kredit.skor) + 6.0, 0.0, 100.0)
	s.bump("kredit_lunas")
	Reputasi.add(s, "patuh", 2.0)


# ---------------------------------------------------------------- setiap pagi
static func hari(s: GameState) -> Array:
	var out := []
	for p: Dictionary in siap(s).aktif.duplicate():
		var nama: String = jenis(p.jenis).nama
		var telat := s.day - int(p.jatuh)
		if telat == -1:
			out.append(Db.t("Besok jatuh tempo %s: %s.") % [nama, Fmt.rp(tagihan(p))])
		elif telat == 0:
			out.append(Db.t("Hari ini jatuh tempo %s: %s. Bayar lewat ponsel atau Bank Etam.") % [nama, Fmt.rp(tagihan(p))])
		elif telat > int(d().macet):
			_macet(s, p, nama, out)
		elif telat > int(d().tenggang):
			var n := int(ceil(int(p.angsur) * float(d().denda) / 500.0)) * 500
			p.denda = int(p.denda) + n
			s.kredit.skor = maxf(0.0, float(s.kredit.skor) - 3.0)
			Reputasi.add(s, "patuh", -0.8)
			out.append(Db.t("%s terlambat %d hari. Denda bertambah %s. Sesudah %d hari bank bertindak.") % [nama, telat, Fmt.rp(n), int(d().macet)])
	if s.kredit.aktif.is_empty() and float(s.kredit.skor) < 55.0:
		s.kredit.skor = float(s.kredit.skor) + 0.8
	return out


static func _macet(s: GameState, p: Dictionary, nama: String, out: Array) -> void:
	if not p.macet:
		p.macet = true
		s.kredit.skor = maxf(0.0, float(s.kredit.skor) - 15.0)
		Reputasi.add(s, "patuh", -4.0)
	var id: String = p.barang
	if id != "" and s.vehicles.has(id) and id != s.active_vehicle and (s.vehicles[id].get("lots", []) as Array).is_empty():
		s.vehicles.erase(id)
		s.kredit.aktif.erase(p)
		var kembali := int(maxf(0.0, float(Db.get_def("vehicle", id).harga) * 0.7 - pelunasan(p)) / 1000.0) * 1000
		if kembali > 0:
			Economy.earn(s, kembali, "Ganti rugi")
		out.append(Db.t("%s ditarik bank karena angsurannya macet. Uang yang kembali %s.") % [Db.get_def("vehicle", id).nama, Fmt.rp(kembali)])
		return
	var potong := mini(int(s.money / 3.0), int(p.sisa))
	if potong > 0:
		Economy.pindah(s, -potong, "Pinjaman bank")
		p.sisa = int(p.sisa) - potong
	out.append(Db.t("%s macet. Bank memotong %s dari uangmu pagi ini. Bayar satu angsuran untuk menghentikannya.") % [nama, Fmt.rp(potong)])
	if int(p.sisa) <= 0:
		s.kredit.aktif.erase(p)


## Angsuran terdekat dari semua pinjaman: [[nama, jumlah, hari jatuh tempo], ...] urut dari yang paling dekat.
static func jadwal(s: GameState) -> Array:
	var out := []
	for p in aktif(s):
		out.append([jenis(p.jenis).nama, tagihan(p), int(p.jatuh)])
	if not Kopdes.pinjaman(s).is_empty():
		out.append([Db.t("Pinjaman koperasi"), Kopdes.tagihan(s), int(Kopdes.pinjaman(s).jatuh)])
	if int(s.tax.get("tagihan", 0)) > 0:
		out.append([Db.t("Pajak"), int(s.tax.tagihan), int(s.tax.tenggat)])
	out.sort_custom(func(a, b): return a[2] < b[2])
	return out
