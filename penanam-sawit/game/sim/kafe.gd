class_name Kafe
extends RefCounted
## Kopi Senja: pesan di meja kasir, duduk, lalu pesanannya diantar. `s.badan.kafe` = {no, m: [id menu], h: hari, bayar, meja: sudah di meja}

const MAKS := 3


static func menu(id: String) -> Dictionary:
	for m in Db.badan.kafe:
		if m.id == id:
			return m
	return {}


static func pesanan(s: GameState) -> Dictionary:
	return Badan.isi(s).kafe


## Banyaknya tamu yang dilayani lebih dulu, dipakai untuk nomor antrean dan lama menunggu.
static func pesan(sim: Sim, id: String) -> String:
	var s := sim.s
	var m := menu(id)
	var p := pesanan(s)
	if m.is_empty():
		return Db.t("Barang tidak dijual")
	if not p.is_empty() and p.m.size() >= MAKS:
		return Db.t("Mejanya kecil. Habiskan dulu yang ini.")
	if not Economy.pay(s, int(m.harga), "Makan"):
		return Db.t("Uang belum cukup")
	if p.is_empty():
		s.badan.no = int(s.badan.no) + 1
		s.badan.kafe = {"no": int(s.badan.no), "m": [], "h": s.day, "bayar": 0, "meja": false}
	s.badan.kafe.m.append(id)
	s.badan.kafe.bayar = int(s.badan.kafe.bayar) + int(m.harga)
	s.badan.kafe.meja = false
	s.bump("kafe")
	sim.after()
	return ""


## Ditraktir teman: pesanannya masuk tanpa memotong uang, dan tidak bisa diuangkan.
static func traktir(sim: Sim, id: String) -> void:
	var s := sim.s
	if pesanan(s).is_empty():
		s.badan.no = int(s.badan.no) + 1
		s.badan.kafe = {"no": int(s.badan.no), "m": [], "h": s.day, "bayar": 0, "meja": false}
	if s.badan.kafe.m.size() < MAKS:
		s.badan.kafe.m.append(id)
		s.badan.kafe.gratis = int(s.badan.kafe.get("gratis", 0)) + int(menu(id).harga)
		s.badan.kafe.meja = false


## Santap satu hidangan. Kembali menunya, atau {} kalau sudah habis.
static func santap(sim: Sim) -> Dictionary:
	var s := sim.s
	var p := pesanan(s)
	if p.is_empty():
		return {}
	var m := menu(str(p.m.pop_front()))
	if p.m.is_empty(): s.badan.kafe = {}
	if m.is_empty():
		return {}
	Badan.telan(s, m.isi)
	s.energy = minf(s.max_energy(), s.energy + float(m.energi))
	sim.after()
	return m


## Kedai tutup sebelum pesanannya sempat dinikmati: uangnya kembali.
static func jam(sim: Sim) -> void:
	var s := sim.s
	var p := pesanan(s)
	if p.is_empty() or Tempat.buka(s, "kafe") and int(p.h) == s.day:
		return
	var n := 0
	for id in p.m: n += int(menu(str(id)).get("harga", 0))
	n = maxi(0, n - int(p.get("gratis", 0)))
	s.badan.kafe = {}
	if n > 0:
		Economy.pindah(s, n, "Makan")
		sim.kabar.emit("toast", {"teks": Db.t("Kopi Senja sudah tutup. Pesananmu yang belum diantar dikembalikan %s.") % Fmt.rp(n), "ikon": "kafe"})
