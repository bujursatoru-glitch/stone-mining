class_name Kopdes
extends RefCounted
## Koperasi Desa Merah Putih: keanggotaan, simpanan, bagi hasil, stok toko, pinjaman, program, dan rapat anggota.
## Semua angkanya rancangan permainan, bukan aturan koperasi yang sebenarnya. Keadaannya di `s.kopdes`.
## Setiap aksi mengembalikan "" bila berhasil, atau alasan gagalnya.

const TANGGAL_USUL := 1             ## usul bulan ini ditempel
const TANGGAL_RAPAT := 9            ## suara ditutup dan dihitung malamnya; maju sehari kalau jatuh pada hari Minggu
const HADIR := 41                   ## yang biasa datang ke rapat selain pemain


static func d() -> Dictionary:
	return Db.kopdes


static func bulan(s: GameState) -> int:
	return floori((s.day - 1) / float(Db.bal.waktu.hari_per_bulan))


# ---------------------------------------------------------------- anggota
static func anggota(s: GameState) -> bool:
	return int(s.kopdes.get("gabung", 0)) > 0


## Anggota yang simpanan wajibnya lunas. Yang menunggak dua bulan tidak menikmati potongan dulu.
static func aktif(s: GameState) -> bool:
	return anggota(s) and int(s.kopdes.get("tunggak", 0)) < 2


static func simpanan(s: GameState) -> int:
	return int(s.kopdes.get("pokok", 0)) + int(s.kopdes.get("wajib", 0)) + int(s.kopdes.get("suka", 0))


static func gabung(sim: Sim) -> String:
	var s := sim.s
	if anggota(s):
		return Db.t("Kamu sudah menjadi anggota")
	if int(s.kopdes.get("keluar", -99)) + 10 > s.day:
		return Db.t("Kamu baru saja keluar. Pendaftaran berikutnya hari ke-%d.") % (int(s.kopdes.keluar) + 10)
	if not Economy.pindah(s, -int(d().pokok), "Simpanan koperasi"):
		return Db.t("Uang belum cukup")
	s.kopdes.merge({"gabung": s.day, "pokok": int(d().pokok), "wajib": 0, "suka": 0, "tunggak": 0, "belanja": 0, "jual": 0}, true)
	s.bump("koperasi")
	Reputasi.add(s, "warga", 2.0)
	Sosial.tentang_pemain(s, "anggota", ["#kopdes"], "bang_hadi")
	sim.gain_xp(40)
	sim.after()
	return ""


## Keluar baik-baik: semua simpanan kembali, asal tidak ada pinjaman.
static func keluar(sim: Sim) -> String:
	var s := sim.s
	if not anggota(s):
		return Db.t("Kamu belum menjadi anggota")
	if not pinjaman(s).is_empty():
		return Db.t("Lunasi dulu pinjamanmu.")
	Economy.pindah(s, simpanan(s), "Simpanan koperasi")
	s.kopdes = {"gabung": 0, "keluar": s.day, "stok": s.kopdes.get("stok", {}), "suara": s.kopdes.get("suara", {}), "putus": s.kopdes.get("putus", [])}
	sim.after()
	return ""


static func setor(sim: Sim, n: int) -> String:
	if not anggota(sim.s):
		return Db.t("Hanya untuk anggota koperasi")
	if n <= 0 or not Economy.pindah(sim.s, -n, "Simpanan koperasi"):
		return Db.t("Uang belum cukup")
	sim.s.kopdes.suka = int(sim.s.kopdes.suka) + n
	sim.after()
	return ""


## Sebagian simpanan sukarela ditahan sebagai jaminan selama masih ada pinjaman.
static func bisa_tarik(s: GameState) -> int:
	if not anggota(s):
		return 0
	return maxi(0, int(s.kopdes.suka) - int(int(pinjaman(s).get("sisa", 0)) * 0.2))


static func tarik(sim: Sim, n: int) -> String:
	n = mini(n, bisa_tarik(sim.s))
	if n <= 0:
		return Db.t("Tidak ada yang bisa ditarik sekarang")
	sim.s.kopdes.suka = int(sim.s.kopdes.suka) - n
	Economy.pindah(sim.s, n, "Simpanan koperasi")
	sim.after()
	return ""


static func bayar_tunggak(sim: Sim) -> String:
	var s := sim.s
	var n := int(s.kopdes.get("tunggak", 0)) * int(d().wajib)
	if n <= 0:
		return Db.t("Tidak ada tunggakan")
	if not Economy.pindah(s, -n, "Simpanan koperasi"):
		return Db.t("Uang belum cukup")
	s.kopdes.wajib = int(s.kopdes.wajib) + n
	s.kopdes.tunggak = 0
	sim.after()
	return ""


# ---------------------------------------------------------------- keputusan rapat
## Keputusan yang berlaku bulan ini (atau bulan lain), atau {}. `s.kopdes.putus` = [[bulan, id usul], ...]
static func putusan(s: GameState, b := -1) -> Dictionary:
	if b < 0:
		b = bulan(s)
	for p in s.kopdes.get("putus", []):
		if int(p[0]) == b:
			return usul(p[1])
	return {}


static func efek(s: GameState, kunci: String, biasa: float) -> float:
	var p := putusan(s)
	return float(p.efek.get(kunci, biasa)) if not p.is_empty() else biasa


static func usul(id: String) -> Dictionary:
	for u in d().usul:
		if u.id == id:
			return u
	return {}


## Tiga usul bulan ini. Tetap sama sepanjang bulan.
static func daftar_usul(s: GameState) -> Array:
	var v: Dictionary = s.kopdes.get("suara", {})
	if v.is_empty() or int(v.bulan) != bulan(s):
		return []
	return v.usul.map(func(id): return usul(id))


static func boleh_suara(s: GameState) -> String:
	if not aktif(s):
		return Db.t("Hanya anggota yang bisa memberi suara. Satu anggota satu suara.")
	if s.date() > tanggal_rapat(s) or daftar_usul(s).is_empty():
		return Db.t("Suara bulan ini sudah dihitung.")
	return ""


static func pilih(sim: Sim, id: String) -> String:
	var why := boleh_suara(sim.s)
	if why == "":
		sim.s.kopdes.suara["pilih"] = id
		sim.after()
	return why


static func tanggal_rapat(s: GameState) -> int:
	return hari_rapat(s.day) - s.day + s.date()


## Hari rapat pada bulan yang memuat hari itu.
static func hari_rapat(hari: int) -> int:
	var h := hari - (hari - 1) % int(Db.bal.waktu.hari_per_bulan) + TANGGAL_RAPAT - 1
	return h - (1 if (h - 1) % 7 == 6 else 0)


## Rapat berlangsung sore hari di depan kantor koperasi.
static func sedang_rapat(s: GameState) -> bool:
	return s.date() == tanggal_rapat(s) and s.hour >= 15.5 and s.hour < 17.0


## Berbicara di rapat: suaranya tetap satu, tetapi yang ragu bisa ikut.
static func bicara(sim: Sim) -> String:
	var s := sim.s
	var why := boleh_suara(s)
	if why != "":
		return why
	if not sedang_rapat(s):
		return Db.t("Rapat anggota tanggal %d, pukul 15.30 sampai 17.00.") % tanggal_rapat(s)
	if s.kopdes.suara.get("pilih", "") == "":
		return Db.t("Pilih dulu usul yang kamu dukung.")
	if s.kopdes.suara.get("bicara", false):
		return Db.t("Kamu sudah berbicara. Beri kesempatan yang lain.")
	s.kopdes.suara["bicara"] = true
	Reputasi.add(s, "warga", 1.5)
	for id in ["bang_hadi", "mbak_sri"]:
		Hubungan.tambah(s, id, 2.0, 3.0)
	Layanan.lewat(sim, 0.8)
	s.bump("rapat")
	sim.gain_xp(25)
	sim.after()
	return ""


## Perolehan suara setiap usul: id -> jumlah. Pemain menyumbang satu, dan beberapa lagi kalau berbicara di rapat.
static func hitung(s: GameState) -> Dictionary:
	var v: Dictionary = s.kopdes.get("suara", {})
	var out := {}
	if v.is_empty():
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d rapat %d" % [s.seed_value, int(v.bulan)])
	var w := {}
	var total := 0.0
	for id in v.usul:
		var u := usul(id)
		var b: float = float(u.bobot) * rng.randf_range(0.6, 1.4)
		if u.has("kalau") and s.events.any(func(e): return e.id == u.kalau.event):
			b += float(u.kalau.tambah)
		w[id] = b
		total += b
	var sisa := HADIR
	for id in v.usul:
		out[id] = int(HADIR * w[id] / total)
		sisa -= out[id]
	out[v.usul[0]] += sisa
	var p: String = v.get("pilih", "")
	if p != "":
		out[p] += 1
		if v.get("bicara", false):
			for i in 3 + int(float(s.rep.warga) / 18.0):          # yang tadinya ragu berpindah dari usul terkuat lain
				var lain := ""
				for id in out:
					if id != p and (lain == "" or out[id] > out[lain]):
						lain = id
				if lain != "" and out[lain] > 1:
					out[lain] -= 1
					out[p] += 1
	return out


# ---------------------------------------------------------------- toko
static func stok(s: GameState, id: String) -> int:
	return int(s.kopdes.get("stok", {}).get(id, 0))


static func maks_stok(s: GameState, id: String) -> int:
	return int(float(d().stok[id][0]) * efek(s, "stok", 1.0))


static func harga(s: GameState, id: String) -> int:
	var k: float = d().stok[id][1]
	if aktif(s):
		k *= float(d().potongan)
	if id in ["pupuk", "pupuk_super", "pestisida"]:
		k *= efek(s, "pupuk", 1.0)
	return Layanan.hitung(s, id, k) if id != "kompos" else int(round(float(d().kompos) * k / 100.0)) * 100


static func beli(sim: Sim, id: String, n: int) -> String:
	var s := sim.s
	if n <= 0 or not d().stok.has(id):
		return Db.t("Barang tidak dijual")
	if stok(s, id) < n:
		return Db.t("Stoknya tinggal %d. Kiriman berikutnya hari %s.") % [stok(s, id), hari_kirim(s)]
	var total := harga(s, id) * n
	if not Economy.pay(s, total, "Belanja"):
		return Db.t("Uang belum cukup")
	s.kopdes.stok[id] = stok(s, id) - n
	s.bag.add(id, n)
	if anggota(s):
		s.kopdes.belanja = int(s.kopdes.belanja) + total
	s.bump("belanja", n)
	sim.after()
	return ""


static func hari_kirim(s: GameState) -> String:
	for i in range(1, 8):
		if (d().kirim as Array).any(func(h): return int(h) == (s.weekday() + i) % 7):
			return Db.t(["Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu", "Minggu"][(s.weekday() + i) % 7])
	return ""


## Hasil pekarangan warga: dibeli lebih murah daripada harga toko supaya tidak bisa diputar.
static func harga_pangan(s: GameState, id: String) -> int:
	return int(round(Db.items[id].harga * float(d().pangan[id]) * efek(s, "pangan", 1.0) / 100.0)) * 100


static func jual_pangan(sim: Sim, id: String, n: int) -> int:
	var h := harga_pangan(sim.s, id)
	if n <= 0 or not sim.s.bag.take(id, n):
		return 0
	Economy.earn(sim.s, h * n, "Hasil pekarangan")
	siapkan(sim.s)
	sim.s.kopdes.stok[id] = mini(stok(sim.s, id) + n, 200)
	if anggota(sim.s):
		sim.s.kopdes.jual = int(sim.s.kopdes.jual) + h * n
	sim.after()
	return h * n


## Pengali harga tandan untuk anggota.
static func bonus(s: GameState) -> float:
	return efek(s, "bonus", float(d().bonus)) if aktif(s) else 1.0


static func catat_jual(s: GameState, uang: int) -> void:
	if anggota(s):
		s.kopdes.jual = int(s.kopdes.jual) + uang


## Perkiraan bagi hasil dari belanja, penjualan, dan simpanan bulan ini.
static func shu(s: GameState) -> int:
	if not aktif(s):
		return 0
	var n := float(s.kopdes.belanja) * float(d().shu_belanja) + float(s.kopdes.jual) * float(d().shu_jual)
	return int(round(n * efek(s, "shu", 1.0) / 100.0)) * 100


# ---------------------------------------------------------------- pinjaman
static func pinjaman(s: GameState) -> Dictionary:
	return s.kopdes.get("pinjam", {})


## Batas pinjaman: lima kali seluruh simpanan. Yang pernah macet hanya separuhnya.
static func plafon(s: GameState) -> int:
	if not aktif(s):
		return 0
	var p: Dictionary = d().pinjam
	var n := mini(int(p.maks), simpanan(s) * int(p.kali))
	if s.kopdes.get("macet", false):
		n = int(n / 2.0)
	return int(n / 50000.0) * 50000


static func syarat_pinjam(s: GameState) -> String:
	var p: Dictionary = d().pinjam
	if not anggota(s):
		return Db.t("Hanya untuk anggota koperasi")
	if not pinjaman(s).is_empty():
		return Db.t("Selesaikan dulu pinjaman yang berjalan.")
	if int(s.kopdes.tunggak) > 0:
		return Db.t("Lunasi dulu simpanan wajib yang tertunggak.")
	if s.day - int(s.kopdes.gabung) < int(p.gabung):
		return Db.t("Bisa meminjam sesudah %d hari menjadi anggota.") % int(p.gabung)
	if plafon(s) < int(p.min):
		return Db.t("Simpananmu belum cukup untuk meminjam.")
	return ""


## Hitungan pinjaman sebelum ditandatangani: {pokok, jasa, kali, angsur, total, akhir}.
static func rencana(s: GameState, n: int, kali: int) -> Dictionary:
	var p: Dictionary = d().pinjam
	var lama := kali * int(p.selang)
	var jasa := int(ceil(n * float(p.jasa) * lama / 10.0 / 500.0)) * 500
	return {"pokok": n, "jasa": jasa, "kali": kali, "total": n + jasa, "angsur": int(ceil((n + jasa) / float(kali) / 500.0)) * 500, "akhir": s.day + lama}


static func pinjam(sim: Sim, n: int, kali: int) -> String:
	var s := sim.s
	var why := syarat_pinjam(s)
	if why != "":
		return why
	if n < int(d().pinjam.min) or n > plafon(s) or not (d().pinjam.tenor as Array).any(func(x): return int(x) == kali):
		return Db.t("Di luar batas pinjamanmu")
	var r := rencana(s, n, kali)
	s.kopdes["pinjam"] = {"pokok": n, "jasa": r.jasa, "kali": kali, "bayar": 0, "angsur": r.angsur, "total": r.total, "sisa": r.total, "jatuh": s.day + int(d().pinjam.selang), "denda": 0, "telat": 0}
	Economy.pindah(s, n, "Pinjaman koperasi")
	s.bump("pinjam")
	sim.after()
	return ""


## Yang harus dibayar untuk satu angsuran, termasuk dendanya.
static func tagihan(s: GameState) -> int:
	var p := pinjaman(s)
	return 0 if p.is_empty() else mini(int(p.angsur), int(p.sisa)) + int(p.denda)


## Pelunasan lebih awal: jasa untuk angsuran yang belum berjalan tidak ditagih.
static func pelunasan(s: GameState) -> int:
	var p := pinjaman(s)
	if p.is_empty():
		return 0
	var bebas := int(floorf(float(p.jasa) * maxi(0, int(p.kali) - int(p.bayar) - 1) / float(p.kali)))
	return maxi(0, int(p.sisa) - bebas) + int(p.denda)


static func angsur(sim: Sim) -> String:
	var s := sim.s
	if pinjaman(s).is_empty():
		return Db.t("Tidak ada pinjaman")
	if s.money < tagihan(s):
		return Db.t("Uang belum cukup")
	_bayar(s, mini(int(s.kopdes.pinjam.angsur), int(s.kopdes.pinjam.sisa)), false)
	sim.after()
	return ""


static func lunasi(sim: Sim) -> String:
	var s := sim.s
	if pinjaman(s).is_empty():
		return Db.t("Tidak ada pinjaman")
	if s.money < pelunasan(s):
		return Db.t("Uang belum cukup")
	var p := pinjaman(s)
	_denda(s, false)
	var n := pelunasan(s)
	var pokok := maxi(0, int(p.sisa) - int(ceil(float(p.sisa) * float(p.jasa) / maxf(1.0, float(p.total)))))
	Economy.pindah(s, -mini(n, pokok), "Pinjaman koperasi")
	Economy.pay(s, maxi(0, n - pokok), "Jasa pinjaman")
	_selesai(s)
	sim.after()
	return ""


static func _denda(s: GameState, dari_simpanan: bool) -> void:
	var p := pinjaman(s)
	var n := int(p.denda)
	if n <= 0:
		return
	if dari_simpanan:
		s.kopdes.suka = int(s.kopdes.suka) - n
	else:
		Economy.pay(s, n, "Denda")
	p.denda = 0


static func _bayar(s: GameState, n: int, dari_simpanan: bool) -> void:
	var p := pinjaman(s)
	_denda(s, dari_simpanan)
	if dari_simpanan:
		s.kopdes.suka = int(s.kopdes.suka) - n
	else:
		var j := int(round(n * float(p.jasa) / maxf(1.0, float(p.total))))      # bagian jasa dicatat sebagai biaya, pokoknya tidak
		Economy.pindah(s, -(n - j), "Pinjaman koperasi")
		Economy.pay(s, j, "Jasa pinjaman")
	p.sisa = int(p.sisa) - n
	p.bayar = int(p.bayar) + 1
	p.telat = 0
	p.jatuh = maxi(int(p.jatuh), s.day) + int(d().pinjam.selang) if s.day > int(p.jatuh) else int(p.jatuh) + int(d().pinjam.selang)
	if int(p.sisa) <= 0:
		_selesai(s)


static func _selesai(s: GameState) -> void:
	s.kopdes.erase("pinjam")
	s.bump("pinjam_lunas")
	s.kopdes.erase("macet")
	Reputasi.add(s, "patuh", 1.5)
	Hubungan.tambah(s, "mbak_sri", 2.0, 4.0)


# ---------------------------------------------------------------- program
static func pesan_pupuk(sim: Sim, n: int) -> String:
	var s := sim.s
	var p: Dictionary = d().pupuk
	if not aktif(s):
		return Db.t("Hanya untuk anggota koperasi")
	if s.kopdes.has("pesan"):
		return Db.t("Pesanan sebelumnya belum diambil.")
	if n < int(p.min) or n > int(p.maks):
		return Db.t("Pesanan antara %d dan %d karung.") % [int(p.min), int(p.maks)]
	if not Economy.pay(s, harga_bersama(s) * n, "Belanja"):
		return Db.t("Uang belum cukup")
	s.kopdes["pesan"] = {"n": n, "hari": s.day + int(p.hari), "tiba": false}
	s.kopdes.belanja = int(s.kopdes.belanja) + harga_bersama(s) * n
	sim.after()
	return ""


static func harga_bersama(s: GameState) -> int:
	return Layanan.hitung(s, "pupuk", float(d().pupuk.potong))


static func ambil_pupuk(sim: Sim) -> String:
	var p: Dictionary = sim.s.kopdes.get("pesan", {})
	if p.is_empty() or not p.tiba:
		return Db.t("Pesananmu belum datang.")
	sim.s.bag.add("pupuk", int(p.n))
	sim.s.kopdes.erase("pesan")
	sim.after()
	return ""


## Bibit unggul setengah harga untuk anggota yang mencatat usahanya, beberapa batang sebulan.
static func syarat_bibit(s: GameState) -> String:
	var b: Dictionary = d().bibit
	if not aktif(s):
		return Db.t("Hanya untuk anggota koperasi")
	if s.day - int(s.kopdes.gabung) < int(b.hari):
		return Db.t("Untuk anggota yang sudah %d hari bergabung.") % int(b.hari)
	if int(s.docs.get("buku_usaha", -1)) != 0:
		return Db.t("Perlu Buku Catatan Usaha dari kantor desa.")
	if sisa_bibit(s) <= 0:
		return Db.t("Jatah bulan ini sudah diambil.")
	return ""


static func sisa_bibit(s: GameState) -> int:
	var b: Array = s.kopdes.get("bibit", [-1, 0])
	return int(d().bibit.maks) - (int(b[1]) if int(b[0]) == bulan(s) else 0)


static func harga_bibit() -> int:
	return int(Db.items.bibit_unggul.harga * float(d().bibit.potong))


static func ambil_bibit(sim: Sim) -> String:
	var s := sim.s
	var why := syarat_bibit(s)
	if why != "":
		return why
	if not Economy.pay(s, harga_bibit(), "Bibit"):
		return Db.t("Uang belum cukup")
	s.kopdes["bibit"] = [bulan(s), int(d().bibit.maks) - sisa_bibit(s) + 1]
	s.bag.add("bibit_unggul", 1)
	sim.after()
	return ""


## Truk koperasi mengambil tandan di gudang kebun besok pagi.
static func jemput(sim: Sim) -> String:
	var s := sim.s
	if not aktif(s):
		return Db.t("Hanya untuk anggota koperasi")
	if not s.has_fac("gudang"):
		return Db.t("Belum punya gudang")
	if int(s.kopdes.get("jemput", 0)) > s.day:
		return Db.t("Truk sudah dijadwalkan besok pagi.")
	s.kopdes["jemput"] = s.day + 1
	sim.after()
	return ""


# ---------------------------------------------------------------- setiap hari
## Koperasi sudah berdiri sebelum pemain datang: rak terisi dan usul bulan ini tertempel.
static func siapkan(s: GameState) -> void:
	if not s.kopdes.has("stok"):
		var st := {}
		for id in d().stok:
			st[id] = maks_stok(s, id)
		s.kopdes["stok"] = st
	var v: Dictionary = s.kopdes.get("suara", {})
	if v.is_empty() or int(v.bulan) != bulan(s):
		_usul_baru(s)


## Kembali daftar kabar untuk papan berita.
static func hari(s: GameState) -> Array:
	var out := []
	siapkan(s)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d kopdes %d" % [s.seed_value, s.day])
	_stok_hari(s, rng, out)
	if s.date() == TANGGAL_USUL:
		_awal_bulan(s, out)
	if s.date() == tanggal_rapat(s) + 1:
		_hasil_rapat(s, out)
	if anggota(s):
		_pinjaman_hari(s, out)
		_program_hari(s, out)
		if s.date() == tanggal_rapat(s):
			out.append(Db.t("Rapat anggota koperasi sore ini, pukul 15.30 di depan kantor Kopdes."))
	return out


static func _stok_hari(s: GameState, rng: RandomNumberGenerator, out: Array) -> void:
	var st: Dictionary = s.kopdes.stok
	for id in st:                                               # warga lain juga belanja
		var m := maks_stok(s, id) if d().stok.has(id) else 60
		st[id] = maxi(0, int(st[id]) - rng.randi_range(0, maxi(1, int(m * 0.16))))
	if s.event_effect("jalan") < 0.99:
		return                                                    # jalan rusak: truk pemasok tertahan
	if (d().kirim as Array).any(func(h): return int(h) == s.weekday()):
		for id in d().stok:
			st[id] = maxi(int(st.get(id, 0)), maks_stok(s, id))
		if anggota(s):
			out.append(Db.t("Kiriman barang Kopdes datang pagi ini."))


static func _awal_bulan(s: GameState, out: Array) -> void:
	if not anggota(s):
		return
	var k := s.kopdes
	var kali := 1.0                                            # bagi hasil mengikuti keputusan bulan lalu
	var p := putusan(s, bulan(s) - 1)
	if not p.is_empty():
		kali = float(p.efek.get("shu", 1.0))
	var n := int(round((float(k.belanja) * float(d().shu_belanja) + float(k.jual) * float(d().shu_jual)) * kali / 100.0)) * 100
	var bunga := int(round(int(k.suka) * float(d().jasa_simpan) / 100.0)) * 100
	if int(k.tunggak) < 2 and n + bunga > 0:
		Economy.earn(s, n + bunga, "Bagi hasil koperasi", false)
		Economy.pindah(s, -(n + bunga), "Simpanan koperasi")
		k.suka = int(k.suka) + n + bunga
		s.bump("shu", n)
		out.append(Db.t("Bagi hasil koperasi %s masuk ke simpanan sukarelamu.") % Fmt.rp(n + bunga))
	k.belanja = 0
	k.jual = 0
	if int(k.gabung) >= s.day:
		return
	var w := int(d().wajib)
	if int(k.suka) >= w:
		k.suka = int(k.suka) - w
		k.wajib = int(k.wajib) + w
	elif Economy.pindah(s, -w, "Simpanan koperasi"):
		k.wajib = int(k.wajib) + w
	else:
		k.tunggak = int(k.tunggak) + 1
		out.append(Db.t("Simpanan wajib koperasi belum terbayar. Dua bulan menunggak, potongan anggota berhenti dulu."))


static func _usul_baru(s: GameState) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d usul %d" % [s.seed_value, bulan(s)])
	var l: Array = (d().usul as Array).map(func(u): return [rng.randf() * float(u.bobot) + (20.0 if u.has("kalau") and s.events.any(func(e): return e.id == u.kalau.event) else 0.0), u.id])
	l.sort_custom(func(a, b): return a[0] > b[0])
	var lama: String = putusan(s).get("id", "")
	var pilihan: Array = l.map(func(e): return e[1]).filter(func(id): return id != lama)
	s.kopdes["suara"] = {"bulan": bulan(s), "usul": pilihan.slice(0, 3), "pilih": "", "bicara": false}


static func _hasil_rapat(s: GameState, out: Array) -> void:
	var v: Dictionary = s.kopdes.get("suara", {})
	if v.is_empty() or int(v.bulan) != bulan(s) or v.has("hasil"):
		return
	var h := hitung(s)
	var menang := ""
	for id in h:
		if menang == "" or h[id] > h[menang]:
			menang = id
	v["hasil"] = h
	var l: Array = s.kopdes.get_or_add("putus", [])
	l.append([bulan(s) + 1, menang])
	while l.size() > 3:
		l.pop_front()
	if anggota(s) or s.day < 30:
		out.append(Db.t("Rapat anggota koperasi memilih: %s. Berlaku mulai bulan depan.") % usul(menang).nama)
	if v.get("pilih", "") == menang:
		s.bump("rapat_menang")


static func _pinjaman_hari(s: GameState, out: Array) -> void:
	var p := pinjaman(s)
	if p.is_empty() or s.day < int(p.jatuh):
		return
	if int(s.kopdes.suka) >= tagihan(s):
		var n := tagihan(s)
		_bayar(s, mini(int(p.angsur), int(p.sisa)), true)
		out.append(Db.t("Angsuran koperasi %s dipotong dari simpanan sukarela.") % Fmt.rp(n))
		return
	var a: Dictionary = d().pinjam
	var telat := s.day - int(p.jatuh)
	if telat == 0:
		out.append(Db.t("Angsuran koperasi %s jatuh tempo hari ini.") % Fmt.rp(tagihan(s)))
	elif telat > int(a.tenggang) and telat <= int(a.denda_hari):
		p.denda = int(p.denda) + int(a.denda)
		Reputasi.add(s, "patuh", -0.8)
		out.append(Db.t("Angsuran koperasi terlambat %d hari. Denda bertambah %s.") % [telat, Fmt.rp(a.denda)])
	elif telat > int(a.denda_hari):
		s.kopdes["macet"] = true
		p.merge({"kali": 6, "bayar": 0, "jasa": 0, "total": int(p.sisa) + int(p.denda), "sisa": int(p.sisa) + int(p.denda), "denda": 0, "jatuh": s.day + int(a.selang)}, true)
		p.angsur = int(ceil(int(p.sisa) / 6.0 / 500.0)) * 500
		Reputasi.add(s, "patuh", -3.0)
		Hubungan.tambah(s, "mbak_sri", -2.0, -6.0)
		out.append(Db.t("Pengurus koperasi mengajakmu bermusyawarah. Sisa pinjaman dibagi ulang jadi 6 angsuran tanpa jasa tambahan."))


static func _program_hari(s: GameState, out: Array) -> void:
	var p: Dictionary = s.kopdes.get("pesan", {})
	if not p.is_empty() and not p.tiba and s.day >= int(p.hari) and s.event_effect("jalan") > 0.99:
		p.tiba = true
		out.append(Db.t("Pupuk bersama sudah datang. Ambil %d karung di Kopdes.") % int(p.n))
	if int(s.kopdes.get("jemput", 0)) == s.day:
		s.kopdes.erase("jemput")
		var kg := 0.0
		var uang := 0
		var sold := []
		for i in range(s.store.lots.size() - 1, -1, -1):
			var r := Economy.sell_lot(s, s.store, i, "kopdes", maxf(0.0, Economy.kuota(s, "kopdes") - float(s.market.terjual.get("kopdes", 0.0))))
			if not r.is_empty():
				kg += r.lot.kg
				uang += r.uang
				sold.append(r)
		if kg <= 0.0:
			out.append(Db.t("Truk koperasi datang menjemput, tetapi gudangmu kosong."))
			return
		Economy.ticket(s, "kopdes", sold)
		var ongkos := int(kg * float(d().jemput.ongkos))
		Economy.pay(s, ongkos, "Angkutan")
		out.append(Db.t("Truk koperasi menjemput %s tandan: %s, ongkos angkut %s.") % [Fmt.kg(kg), Fmt.rp(uang), Fmt.rp(ongkos)])


## Dana darurat hasil keputusan rapat, sekali sebulan. Dipanggil saat kebun terkena bencana atau pemain jatuh sakit.
static func darurat(s: GameState) -> int:
	var n := int(efek(s, "darurat", 0.0))
	if n <= 0 or not aktif(s) or int(s.kopdes.get("bantu", -1)) == bulan(s):
		return 0
	s.kopdes["bantu"] = bulan(s)
	Economy.earn(s, n, "Bantuan koperasi", false)
	return n
