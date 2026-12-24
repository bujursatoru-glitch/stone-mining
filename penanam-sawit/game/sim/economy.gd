class_name Economy
extends RefCounted
## Harga, penjualan, buku kas, dan pajak simulasi. Setiap harga bisa dijelaskan lewat daftar faktornya.


## Uang keluar atau masuk hanya lewat sini, supaya buku kas selalu cocok dengan saldo.
static func pay(s: GameState, amount: int, category: String) -> bool:
	if amount < 0 or s.money < amount:
		return false
	s.money -= amount
	if amount > 0:
		_log(s, category, -amount)
		s.bump("pengeluaran", amount)
	return true


static func earn(s: GameState, amount: int, category: String, taxable := true) -> void:
	if amount <= 0:
		return
	s.money = mini(s.money + amount, 999_999_999_999)
	_log(s, category, amount)
	s.bump("pemasukan", amount)
	if taxable:
		s.tax.omzet = int(s.tax.omzet) + amount


## Uang berpindah antara dompet dan tabungan. Tercatat di buku kas, tetapi bukan pemasukan atau pengeluaran.
static func pindah(s: GameState, amount: int, category: String) -> bool:
	if s.money + amount < 0:
		return false
	s.money += amount
	_log(s, category, amount)
	return true


static func _log(s: GameState, category: String, n: int) -> void:
	s.ledger_month[category] = int(s.ledger_month.get(category, 0)) + n
	if not s.ledger.is_empty() and s.ledger[-1].k == category and int(s.ledger[-1].h) == s.day:
		s.ledger[-1].n = int(s.ledger[-1].n) + n
		return
	s.ledger.append({"h": s.day, "k": category, "n": n})
	if s.ledger.size() > 60:
		s.ledger.pop_front()


static func price_index(s: GameState) -> float:
	var f: float = s.market.d * s.event_effect("harga")
	if s.day % int(Db.bal.pasar.hari_pasar) == 0:
		f *= Db.bal.pasar.bonus_hari_pasar
	return f


## Harga satu lot di satu pembeli. Kembali {unit, total, faktor: [[teks, pengali]], kg}.
static func quote(s: GameState, buyer: String, lot: Dictionary, kg := -1.0) -> Dictionary:
	var ps: Dictionary = Db.bal.pasar
	var by: Dictionary = Db.bal.pembeli[buyer]
	if kg < 0.0:
		kg = lot.kg
	var f: Array = []
	f.append([Db.t("Permintaan pasar"), s.market.d])
	var warga := Acara.efek(s, "harga")
	var sahabat := Cerita.tetap(s, "harga")
	var ev := s.event_effect("harga") / warga / sahabat
	if not is_equal_approx(ev, 1.0):
		f.append([Db.t("Kabar pasar"), ev])
	if not is_equal_approx(warga, 1.0):
		f.append([Db.t("Kesepakatan warga"), warga])
	if not is_equal_approx(sahabat, 1.0):
		f.append([Db.t("Nama baikmu di mata juragan"), sahabat])
	if s.day % int(ps.hari_pasar) == 0:
		f.append([Db.t("Hari pasar"), ps.bonus_hari_pasar])
	f.append([by.nama, by.faktor])
	if buyer == "kopdes" and Kopdes.bonus(s) > 1.0:
		f.append([Db.t("Harga anggota koperasi"), Kopdes.bonus(s)])
	if by.jauh:
		var sepakat := Acara.efek(s, "jauh")
		var jh := s.event_effect("jauh") / sepakat
		if not is_equal_approx(jh, 1.0):
			f.append([Db.t("Jalan rusak"), jh])
		if not is_equal_approx(sepakat, 1.0):
			f.append([Db.t("Harga dasar petani kecil"), sepakat])
	f.append([Db.t("Mutu %s") % lot.q, ps.mutu[lot.q]])
	if s.has_fac("timbang") and not s.fac("timbang").get("mogok", false):
		f.append([Db.t("Timbangan sendiri"), ps.bonus_timbang])
	var used: float = s.market.terjual.get(buyer, 0.0)
	var room := maxf(0.0, kuota(s, buyer) - used)
	if kg > room:
		var over := (room + (kg - room) * float(ps.lewat_kuota)) / kg
		f.append([Db.t("Lewat kuota harian"), snappedf(over, 0.01)])
	if buyer == "pabrik" and not s.contract.is_empty():
		var part := minf(kg, s.contract.sisa) / kg
		f.append([Db.t("Bonus kontrak"), snappedf(1.0 + (s.contract.bonus - 1.0) * part, 0.01)])
	if not (lot.m as Array).is_empty():
		var m := Mutation.multiplier(lot.m)
		f.append([Db.t("Mutasi ") + Mutation.label(lot.m), m])
		if not is_equal_approx(by.mutasi, 1.0):
			f.append([Db.t("Minat kolektor"), by.mutasi])
		var st := saturation(s, lot.m)
		if st < 0.995:
			f.append([Db.t("Kolektor mulai jenuh"), snappedf(st, 0.01)])
	var unit: float = ps.harga_dasar
	for e in f:
		unit *= e[1]
	return {"unit": unit, "total": int(round(unit * kg)), "faktor": f, "kg": kg, "dasar": ps.harga_dasar}


## Berat tandan yang ditampung pembeli ini dalam sehari dengan harga penuh.
static func kuota(s: GameState, buyer: String) -> float:
	var k := float(Db.bal.pembeli[buyer].kuota)
	return Kopdes.efek(s, "kuota", k) if buyer == "kopdes" else k


static func saturation(s: GameState, m: Array) -> float:
	var j: float = s.market.jenuh.get(Mutation.combo_key(m), 0.0)
	return clampf(1.0 - j, Db.bal.mutasi.jenuh_min, 1.0)


## Jual dari inventori ke pembeli. Atomik: barang keluar dan uang masuk dalam satu langkah.
static func sell_lot(s: GameState, inv: Inventory, index: int, buyer: String, kg := INF) -> Dictionary:
	if index < 0 or index >= inv.lots.size() or not Db.bal.pembeli.has(buyer):
		return {}
	var amount := minf(kg, inv.lots[index].kg)
	if amount <= 0.0:
		return {}
	var q := quote(s, buyer, inv.lots[index], amount)
	var out := inv.take_lot(index, amount)
	if out.is_empty():
		return {}
	s.mutu_jual = lerpf(s.mutu_jual, {"A": 100.0, "B": 66.0, "C": 25.0}[out.q], clampf(out.kg / 260.0, 0.02, 0.5))
	earn(s, q.total, "Penjualan TBS" if (out.m as Array).is_empty() else "Penjualan mutasi")
	s.market.terjual[buyer] = s.market.terjual.get(buyer, 0.0) + out.kg
	s.bump("jual_kg", out.kg)
	if not (out.m as Array).is_empty():
		var k := Mutation.combo_key(out.m)
		s.market.jenuh[k] = minf(1.0, s.market.jenuh.get(k, 0.0) + out.kg * Db.bal.mutasi.jenuh_per_kg)
	if buyer == "kopdes":
		Kopdes.catat_jual(s, q.total)
	if buyer == "pabrik" and not s.contract.is_empty():
		s.contract.sisa = maxf(0.0, s.contract.sisa - out.kg)
	Layanan.mitra_catat(s, buyer, out)
	return {"lot": out, "uang": q.total}


## Nota timbang untuk satu kali penjualan. Bruto = tara kendaraan atau keranjang + netto.
static func ticket(s: GameState, buyer: String, sold: Array, veh := "") -> Dictionary:
	var kg := 0.0
	var uang := 0
	var rows := []
	for r in sold:
		kg += r.lot.kg
		uang += r.uang
		rows.append([Mutation.label(r.lot.m), r.lot.q, snappedf(r.lot.kg, 0.1), r.uang])
	var tara: float = Db.get_def("vehicle", veh).get("tara", 3.0) if veh != "" else 3.0
	s.no_tiket += 1
	var t := {"no": s.no_tiket, "h": s.day, "j": snappedf(s.hour, 0.01), "b": buyer, "bruto": snappedf(tara + kg, 0.1), "tara": tara, "netto": snappedf(kg, 0.1), "uang": uang, "isi": rows.slice(0, 6), "k": veh}
	s.tiket.append(t)
	if s.tiket.size() > 24:
		s.tiket.pop_front()
	return t


## Harga produk olahan di pelabuhan.
static func product_price(s: GameState, id: String) -> float:
	var base: float = Db.bal.pasar.harga_cpo if id == "cpo" else Db.bal.pasar.harga_kernel
	return base * s.market.cpo * (1.12 if s.has_fac("distribusi") else 1.0) * s.event_effect("jauh")


static func sell_product(s: GameState, id: String, kg: float) -> int:
	kg = minf(kg, s.store.count(id))
	if kg <= 0.0 or not s.store.take(id, kg):
		return 0
	var total := int(round(product_price(s, id) * kg))
	earn(s, total, "Penjualan CPO dan inti")
	s.bump("jual_" + id, kg)
	return total


static func new_day(s: GameState, rng: RandomNumberGenerator) -> void:
	var ps: Dictionary = Db.bal.pasar
	var m := s.market
	var last: Dictionary = {"m": 0, "k": 0, "p": 0.0} if s.harian.is_empty() else s.harian[-1].get("total", {"m": 0, "k": 0, "p": 0.0})
	var now := {"m": s.stat("pemasukan"), "k": s.stat("pengeluaran"), "p": s.stat("panen_kg") + s.stat("panen_pekerja_kg")}
	s.harian.append({"h": s.day, "u": s.money, "m": now.m - last.m, "k": now.k - last.k, "p": snappedf(now.p - last.p, 0.1), "r": s.reputation, "total": now})
	if s.harian.size() > 1: s.harian[-2].erase("total")
	while s.harian.size() > 40:
		s.harian.pop_front()
	m.riwayat.append(snappedf(price_index(s), 0.001))
	while m.riwayat.size() > 30:
		m.riwayat.pop_front()
	m.arah = lerpf(m.arah, rng.randfn(0.0, ps.gerak), 0.7)
	m.d = snappedf(clampf(m.d + m.arah + (1.0 - m.d) * ps.kembali, ps.permintaan_min, ps.permintaan_maks), 0.001)
	m.cpo = snappedf(clampf(m.cpo + rng.randfn(0.0, 0.04) + (1.0 - m.cpo) * 0.15, 0.8, 1.25), 0.001)
	m.terjual = {}
	for k in m.jenuh.keys():
		m.jenuh[k] = m.jenuh[k] - Db.bal.mutasi.jenuh_pulih
		if m.jenuh[k] <= 0.0:
			m.jenuh.erase(k)


## Pajak simulasi. Kembali teks kabar atau "".
static func tax_day(s: GameState) -> String:
	var t: Dictionary = Db.bal.pajak
	if s.date() == 1 and s.day > 1:
		var due := int(maxf(0.0, s.tax.omzet - t.bebas) * t.tarif)
		s.ledger_last = s.ledger_month.duplicate()
		s.ledger_month = {}
		s.tax.omzet = 0
		if due > 0:
			s.tax.tagihan = int(s.tax.tagihan) + due
			s.tax.tenggat = s.day + int(t.tenggat_hari)
			return Db.t("Tagihan pajak bulan lalu %s. Bayar sebelum %d hari lagi.") % [Fmt.rp(s.tax.tagihan), int(t.tenggat_hari)]
	if int(s.tax.tagihan) > 0 and s.day > int(s.tax.tenggat):
		s.tax.tagihan = int(s.tax.tagihan * (1.0 + t.denda_harian)) + 1
		Reputasi.add(s, "patuh", -2.5)
		return Db.t("Pajak lewat tenggat. Denda hariannya berjalan.")
	return ""


static func pay_tax(s: GameState) -> bool:
	if int(s.tax.tagihan) <= 0 or not pay(s, int(s.tax.tagihan), "Pajak simulasi"):
		return false
	s.tax.tagihan = 0
	s.tax.tenggat = 0
	s.bump("pajak_dibayar")
	return true
