class_name Buku
extends RefCounted
## Buku kas dan pajak permainan. Pemain menggolongkan setiap jenis uang: urusan usaha atau urusan rumah.
## Biaya usaha yang tercatat mengurangi dasar pajak bulan itu. Tarif, batas bebas, dan dendanya rekaan untuk permainan.
##
## `s.tax`: omzet bulan berjalan, tagihan (jumlah semua yang harus dibayar), tenggat, tanda {"+Kategori"|"-Kategori": "u"|"r"},
## lalu {b, o, k, bayar} laporan bulan lalu yang belum lunas, tunggakan beserta pokok, denda, dan hari mulai telat, arsip laporan.

const ARSIP := 12


static func aturan() -> Dictionary:
	return Db.bal.pajak


static func siap(s: GameState) -> Dictionary:
	if not s.tax.has("tanda"):                          # simpanan lama hanya mengenal satu angka tagihan
		s.tax.merge({"tanda": {}, "lalu": {}, "arsip": [], "telat": 0, "denda": 0, "pokok": int(s.tax.tagihan), "tunggakan": int(s.tax.tagihan)}, true)
	return s.tax


# ---------------------------------------------------------------- nota
## Golongan yang semestinya: "u" usaha, "r" rumah, "" pajak dan denda, "-" uang yang hanya berpindah tempat.
static func benar(k: String, n: int) -> String:
	return (Db.kas.get(k, {}).get("m" if n > 0 else "k", ["r"]) as Array)[0]


static func alasan(k: String, n: int) -> String:
	var e: Array = Db.kas.get(k, {}).get("m" if n > 0 else "k", [])
	return e[1] if e.size() > 1 else ""


## Belanja barang masuk catatan yang berbeda menurut barangnya.
static func barang(id: String) -> String:
	var it: Dictionary = Db.items.get(id, {})
	if it.has("bibit"):
		return "Bibit"
	if id == "bbm":
		return "Bahan bakar"
	return "Sarana kebun" if id in ["pupuk", "pupuk_super", "pestisida", "kompos", "kit_servis", "bibit_pohon", "apar"] or id.begins_with("benih_") else "Belanja"


static func _kunci(k: String, n: int) -> String:
	return ("+" if n > 0 else "-") + k


static func tanda(s: GameState, k: String, n: int) -> String:
	return siap(s).tanda.get(_kunci(k, n), "")


## Catatan satu bulan yang bisa digolongkan: [[kategori, jumlah, golongan pilihan pemain], ...]. Uang masuk dulu, dari yang terbesar.
static func nota(s: GameState, kas: Dictionary) -> Array:
	var out := []
	for k: String in kas:
		var n := int(kas[k])
		if n != 0 and benar(k, n) in ["u", "r"]:
			out.append([k, n, tanda(s, k, n)])
	out.sort_custom(func(a, b): return a[1] > b[1] if a[1] > 0 or b[1] > 0 else a[1] < b[1])
	return out


static func belum(s: GameState, kas: Dictionary) -> int:
	return nota(s, kas).filter(func(e): return e[2] == "").size()


static func salah(s: GameState, kas: Dictionary) -> Array:
	return nota(s, kas).filter(func(e): return e[2] != "" and e[2] != benar(e[0], e[1]))


static func rapi(s: GameState, kas: Dictionary) -> bool:
	return not nota(s, kas).is_empty() and belum(s, kas) == 0 and salah(s, kas).is_empty()


## Pilihannya diingat, jadi jenis yang sama tidak perlu dicatat ulang bulan depan.
static func catat(s: GameState, k: String, n: int, g: String) -> void:
	var t: Dictionary = siap(s).tanda
	if not t.has(_kunci(k, n)):
		s.bump("nota")
	t[_kunci(k, n)] = g
	hitung(s)


## Pekerjaan staf administrasi.
static func catat_semua(s: GameState) -> void:
	for kas: Dictionary in [s.ledger_month, siap(s).lalu.get("k", {})]:
		for e in nota(s, kas):
			if e[2] != benar(e[0], e[1]):
				catat(s, e[0], e[1], benar(e[0], e[1]))


## Uang masuk dan keluar yang sebenarnya, tanpa tabungan dan pinjaman yang hanya berpindah tempat.
static func untung(kas: Dictionary) -> Array:
	var masuk := 0
	var keluar := 0
	for k: String in kas:
		var n := int(kas[k])
		if benar(k, n) == "-":
			continue
		if n > 0: masuk += n
		else: keluar -= n
	return [masuk, keluar]


# ---------------------------------------------------------------- hitungan pajak
## Biaya usaha yang boleh mengurangi dasar pajak. `semua` menghitung juga yang belum dicatat.
static func biaya(s: GameState, kas: Dictionary, semua := false) -> int:
	var t := 0
	for e in nota(s, kas):
		if e[1] < 0 and benar(e[0], e[1]) == "u" and (semua or e[2] == "u"):
			t -= e[1]
	return t


static func pajak(omzet: int, potong: int) -> int:
	return int(maxf(0.0, omzet - float(aturan().bebas) - potong) * float(aturan().tarif))


## Perkiraan tagihan untuk bulan yang sedang berjalan.
static func perkiraan(s: GameState, semua := false) -> int:
	return pajak(int(s.tax.omzet), biaya(s, s.ledger_month, semua))


## Jumlah semua yang harus dibayar, disimpan di `s.tax.tagihan`.
static func hitung(s: GameState) -> void:
	var t := siap(s)
	t.tagihan = int(t.tunggakan) + _sisa(s)


static func _sisa(s: GameState) -> int:
	var l: Dictionary = s.tax.lalu
	return 0 if l.is_empty() else maxi(0, pajak(int(l.o), biaya(s, l.k)) - int(l.get("bayar", 0)))


static func menunggak(s: GameState) -> bool:
	return int(s.tax.tagihan) > 0 and (int(s.tax.get("telat", 0)) > 0 or s.day > int(s.tax.tenggat))


# ---------------------------------------------------------------- hari dan bulan
## Dipanggil sekali setiap pagi. Kembali kabar untuk pemain.
static func hari(s: GameState) -> Array:
	var t := siap(s)
	var out := []
	if s.date() == 1 and s.day > 1:
		out.append_array(_tutup(s))
	elif int(t.tagihan) > 0 and int(t.telat) == 0 and s.day > int(t.tenggat):
		_lewat(s)
	elif int(t.tagihan) > 0 and s.day == int(t.tenggat):
		out.append(Db.t("Hari ini batas akhir membayar pajak %s.") % Fmt.rp(int(t.tagihan)))
	if s.date() == int(Db.bal.waktu.hari_per_bulan) and belum(s, s.ledger_month) > 0 and int(t.omzet) > int(aturan().bebas):
		out.append(Db.t("Buku kas bulan ini ditutup malam ini. %d nota belum dicatat.") % belum(s, s.ledger_month))
	if int(t.telat) > 0 and int(t.tunggakan) > 0:
		var n := mini(int(int(t.tunggakan) * float(aturan().denda_harian)) + 1, int(int(t.pokok) * float(aturan().denda_maks)) - int(t.denda))
		Reputasi.add(s, "patuh", -2.5)
		if n > 0:
			t.denda = int(t.denda) + n
			t.tunggakan = int(t.tunggakan) + n
			out.append(Db.t("Pajak lewat tenggat. Denda permainan hari ini %s.") % Fmt.rp(n))
		else:
			out.append(Db.t("Pajak masih menunggak. Dendanya sudah berhenti di batasnya."))
	hitung(s)
	return out


## Tanggal 1: buku bulan lalu diperiksa Pak Rahmat, laporannya masuk arsip, dan pajaknya ditagih.
static func _tutup(s: GameState) -> Array:
	var t := siap(s)
	var out := []
	_lewat(s)
	var kas := s.ledger_month.duplicate()
	var omzet := int(t.omzet)
	s.ledger_last = kas
	s.ledger_month = {}
	t.omzet = 0
	var coret := salah(s, kas)
	var cap := 0
	if not coret.is_empty():
		cap = -1
		Reputasi.add(s, "patuh", -float(mini(3, coret.size())))
		out.append(Db.t("Pak Rahmat membetulkan %d catatan di buku kasmu. Uang rumah dan uang usaha masih tercampur.") % coret.size())
	elif rapi(s, kas):
		cap = 1
		s.bump("buku_rapi")
		Reputasi.add(s, "patuh", 1.5)
		out.append(Db.t("Buku kas bulan lalu rapi. Pak Rahmat memberinya cap."))
	t.lalu = {"b": floori((s.day - 2) / float(Db.bal.waktu.hari_per_bulan)), "o": omzet, "k": kas, "bayar": 0}
	hitung(s)
	var p := _sisa(s)
	var u := untung(kas)
	t.arsip.append({"b": t.lalu.b, "m": u[0], "k": u[1], "o": omzet, "c": biaya(s, kas), "p": p, "r": cap, "h": 0, "t": 0, "d": 0})
	while t.arsip.size() > ARSIP:
		t.arsip.pop_front()
	if p <= 0:
		t.lalu = {}
		t.arsip[-1].h = s.day
		return out
	t.tenggat = s.day + int(aturan().tenggat_hari)
	out.append(Db.t("Tagihan pajak bulan lalu %s. Bayar sebelum %d hari lagi.") % [Fmt.rp(p), int(aturan().tenggat_hari)])
	var hemat := p - pajak(omzet, biaya(s, kas, true))
	if hemat > 0:
		out.append(Db.t("Masih ada biaya usaha yang belum dicatat. Kalau dicatat, tagihannya turun %s.") % Fmt.rp(hemat))
	return out


## Tagihan bulan lalu yang tidak dibayar menjadi tunggakan. Sejak itu dendanya berjalan.
static func _lewat(s: GameState) -> void:
	var t := siap(s)
	var n := _sisa(s)
	_segarkan(s)
	t.lalu = {}
	if n > 0:
		t.tunggakan = int(t.tunggakan) + n
		t.pokok = int(t.pokok) + n
	if int(t.telat) == 0 and int(t.tunggakan) > 0:
		t.telat = int(t.tenggat)


## Nota susulan mengubah pajak bulan lalu, jadi laporan di arsip ikut dibetulkan sebelum ditutup.
static func _segarkan(s: GameState) -> void:
	var l: Dictionary = s.tax.lalu
	if l.is_empty() or s.tax.arsip.is_empty():
		return
	var a: Dictionary = s.tax.arsip[-1]
	a.c = biaya(s, l.k)
	a.p = pajak(int(l.o), a.c)


## Bayar seluruh tagihan, atau `n` rupiah dulu. Kembali "" atau alasan gagalnya.
static func bayar(s: GameState, n := 0) -> String:
	var t := siap(s)
	hitung(s)
	n = int(t.tagihan) if n <= 0 else mini(n, int(t.tagihan))
	if n <= 0:
		return Db.t("Tidak ada tagihan")
	if not Economy.pay(s, n, "Pajak simulasi"):
		return Db.t("Uang belum cukup")
	var lama := mini(n, int(t.tunggakan))
	t.tunggakan = int(t.tunggakan) - lama
	if n > lama:
		t.lalu.bayar = int(t.lalu.get("bayar", 0)) + n - lama
	hitung(s)
	if int(t.tagihan) > 0:
		return ""
	_segarkan(s)
	var telat := int(t.telat)
	for a in t.arsip:
		if int(a.h) == 0:
			a.h = s.day
			a.t = maxi(0, s.day - telat) if telat > 0 else 0
			a.d = int(t.denda)
			t.denda = 0                                    # denda gabungan ditulis pada laporan yang paling lama
	t.merge({"lalu": {}, "tunggakan": 0, "pokok": 0, "denda": 0, "telat": 0, "tenggat": 0}, true)
	s.bump("pajak_dibayar")
	if telat == 0:                                         # setoran tepat waktu ikut dipakai menambal jalan
		s.bump("pajak_tepat")
		Reputasi.add(s, "patuh", 1.0)
		Cerita.sementara(s, "rusak", 0.8, 10)
	return ""
