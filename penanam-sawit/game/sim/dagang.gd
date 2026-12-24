class_name Dagang
extends RefCounted
## Dagangan pedagang keliling, kantin, dan lapak: tiap orang punya barang, harga, jam, dan persediaan harian sendiri.
## Isi data/dagang.json: ["makan", nama, harga, energi, ikon, stok] dimakan di tempat, atau ["barang", id, pengali, stok] masuk tas.


static func punya(id: String) -> bool:
	return Db.vendors.has(id)


## Sedang berjualan, bukan pulang atau beristirahat.
static func buka(n: Warga) -> bool:
	return punya(n.id) and not n.place.begins_with("@") and not n.place.begins_with("pulang:") and n._work in ["gerobak", "lambai", "kotak"]


static func _laku(s: GameState) -> Dictionary:
	if int(s.laku.get("hari", 0)) != s.day:
		s.laku = {"hari": s.day, "x": {}}
	return s.laku.x


## Daftar dagangan hari ini: {nama, teks, ikon, harga, energi, item, sisa}.
static func isi(s: GameState, id: String) -> Array:
	var out := []
	var x := _laku(s)
	var k := s.event_effect("pangan") * lerpf(1.0, 0.85, clampf((Hubungan.teman(s, id) - 30.0) / 70.0, 0.0, 1.0))
	var l: Array = Db.vendors[id].jual
	for i in l.size():
		var e: Array = l[i]
		var laku := int(x.get("%s:%d" % [id, i], 0))
		if e[0] == "makan":
			out.append({"nama": e[1], "ikon": e[4], "harga": _bulat(float(e[2]) * k), "energi": float(e[3]), "item": "", "sisa": int(e[5]) - laku, "teks": Db.t("Dimakan di sini. Energi +%d.") % int(e[3])})
		else:
			var it: Dictionary = Db.items[e[1]]
			out.append({"nama": it.nama, "ikon": e[1], "harga": _bulat(maxf(float(it.harga) * float(e[2]) * k, Layanan.lantai(s, e[1]) + 240.0)), "energi": 0.0, "item": e[1], "sisa": int(e[3]) - laku, "teks": it.teks})
	return out


static func _bulat(h: float) -> int:
	return maxi(500, int(round(h / 500.0)) * 500)


static func beli(sim: Sim, id: String, i: int) -> String:
	var s := sim.s
	var b: Dictionary = isi(s, id)[i]
	if int(b.sisa) <= 0:
		return Db.t("Sudah habis untuk hari ini")
	if b.item != "" and b.item in Layanan.MILIK and s.stat(b.item) > 0:
		return Db.t("Sudah punya")
	if b.item == "" and s.energy >= s.max_energy() - 0.5:
		return Db.t("Masih kenyang")
	if not Economy.pay(s, int(b.harga), "Makan" if b.item == "" else Buku.barang(b.item)):
		return Db.t("Uang belum cukup")
	if b.item == "":
		s.energy = minf(s.max_energy(), s.energy + float(b.energi))
		s.bump("makan")
	elif b.item in Layanan.MILIK:
		s.bump(b.item)
	else:
		s.bag.add(b.item, 1)
	var k := "%s:%d" % [id, i]
	_laku(s)[k] = int(_laku(s).get(k, 0)) + 1
	s.bump("belanja")
	if not Layanan.sudah(s, "dagang_" + id):             # sekali sehari, belanja mendekatkan
		Layanan.tandai(s, "dagang_" + id)
		Hubungan.tambah(s, id, 1.5, 0.5)
		Hubungan.catat(s, id, "beli")
	sim.after()
	return ""
