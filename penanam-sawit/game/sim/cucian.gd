class_name Cucian
extends RefCounted
## Laundry Tante Lisya: nota, tahap pengerjaan, dan pengambilan. Pesanan disimpan di `s.badan.cuci`:
##   {no, l: layanan, n: setelan, mulai, siap (jam mutlak), biaya, kabar: sudah diberi tahu}


static func layanan(id: String) -> Dictionary:
	for l in Db.badan.laundry:
		if l.id == id:
			return l
	return {}


static func harga(s: GameState, id: String, n: int) -> int:
	var k := 0.9 if int(Badan.isi(s).langganan) >= 5 else 1.0
	return int(round(float(layanan(id).harga) * n * k * NpcLogic.discount(s, "lisya") / 500.0)) * 500


static func pesan(sim: Sim, id: String) -> String:
	var s := sim.s
	var x := Badan.isi(s)
	var n := int(x.kotor)
	if n < 1:
		return Db.t("Tidak ada cucian kotor. Ganti baju dulu di rumah.")
	var biaya := harga(s, id, n)
	if not Economy.pay(s, biaya, "Belanja"):
		return Db.t("Uang belum cukup")
	x.no = int(x.no) + 1
	var now := Kejadian.sekarang(s)
	x.cuci.append({"no": int(x.no), "l": id, "n": n, "mulai": snappedf(now, 0.01), "siap": snappedf(now + float(layanan(id).jam), 0.01), "biaya": biaya, "kabar": false})
	x.kotor = 0
	x.langganan = int(x.langganan) + 1
	s.bump("laundry")
	sim.after()
	return ""


## 0 antre, 1 dicuci, 2 dijemur, 3 siap diambil.
static func tahap(s: GameState, p: Dictionary) -> int:
	var k := (Kejadian.sekarang(s) - float(p.mulai)) / maxf(0.1, float(p.siap) - float(p.mulai))
	return 3 if k >= 1.0 else (2 if k >= 0.55 else (1 if k >= 0.12 else 0))


static func siap(s: GameState) -> Array:
	return Badan.isi(s).cuci.filter(func(p): return tahap(s, p) == 3)


static func ambil(sim: Sim, no: int) -> String:
	var s := sim.s
	var x := Badan.isi(s)
	for p in x.cuci:
		if int(p.no) == no:
			if tahap(s, p) < 3:
				return Db.t("Belum selesai. Siap sekitar pukul %s.") % Fmt.clock(fposmod(float(p.siap), 24.0))
			x.siap = int(x.siap) + int(p.n)
			if p.l == "setrika": x.wangi = s.day + 2
			x.cuci.erase(p)
			Hubungan.tambah(s, "lisya", 1.0, 1.0)
			sim.after()
			return ""
	return Db.t("Nota tidak ditemukan")


## Setiap jam: kabari kalau cuciannya sudah selesai dan laundry sedang buka.
static func jam(sim: Sim) -> void:
	var s := sim.s
	if not Tempat.buka(s, "laundry"):
		return
	for p in siap(s):
		if not p.get("kabar", false):
			p.kabar = true
			if Hp.punya(s, "lisya"): Hp.kirim(s, "lisya", "cucian", ["n:%d" % int(p.no)])
			else: sim.kabar.emit("toast", {"teks": Db.t("Cucian nomor %d sudah selesai di Laundry Lisya.") % int(p.no), "ikon": "laundry"})
