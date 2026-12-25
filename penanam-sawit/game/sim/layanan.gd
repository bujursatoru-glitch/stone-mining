class_name Layanan
extends RefCounted
## Yang bisa dilakukan di tempat umum. Setiap fungsi mengembalikan "" bila berhasil, atau alasan gagalnya.

const MILIK := ["jas_hujan", "senter", "pancing"]        ## cukup punya satu, tidak menempati tas
const WARNA := ["Hijau kebun", "Merah bata", "Biru sungai", "Kuning kunyit", "Putih kapur", "Cokelat kayu", "Ungu manggis", "Hitam arang"]
static var _laku := {}                                    ## barang -> pengali harga jual terbaik di pasar mana pun
const HARGA_BAJU := 85000
const KOPER := 0.03                                       ## selisih harga jual dan beli emas
const TUJUAN_ANGKUTAN := [["halte_desa", "Halte Desa", 5000, 0.35], ["pabrik", "Pabrik", 7000, 0.6], ["halte", "Halte Kota", 8000, 0.8], ["halte2", "Halte Taman", 8000, 0.85], ["terminal", "Terminal Etam", 9000, 0.95], ["pelabuhan", "Pelabuhan", 9000, 0.9], ["halte3", "Halte Pantai", 10000, 1.1], ["sma", "SMAN 10 Penajam", 7000, 0.7]]


static func lewat(sim: Sim, jam: float) -> void:
	sim.advance(jam * float(Db.bal.waktu.detik_per_hari) / 24.0, 1 << 30)


static func sudah(s: GameState, kunci: String) -> bool:
	return int(s.sekali.get(kunci, 0)) == s.day


static func tandai(s: GameState, kunci: String) -> void:
	s.sekali[kunci] = s.day


# ---------------------------------------------------------------- pos penyuluh: uji tanah
const TANAH_HARGA := 8000
const TANAH_HARI := 10
const TANAH_MANJUR := 1.25


## Berapa hari lagi hasil uji tanah lahan ini berlaku.
static func tanah(s: GameState, petak: String) -> int:
	return maxi(0, int(s.sekali.get("tanah:" + petak, -99)) + TANAH_HARI - s.day)


## Pupuk yang takarannya mengikuti hasil uji bekerja lebih baik.
static func manjur(s: GameState, petak: String) -> float:
	return TANAH_MANJUR if tanah(s, petak) > 0 else 1.0


static func uji_tanah(sim: Sim, petak: String) -> String:
	var s := sim.s
	if tanah(s, petak) > 2:
		return Db.t("Hasil uji yang lama masih berlaku")
	if not Economy.pay(s, TANAH_HARGA, "Sarana kebun"):
		return Db.t("Uang belum cukup")
	tandai(s, "tanah:" + petak)
	s.bump("uji_tanah")
	return ""


## Yang disarankan penyuluh untuk satu lahan, menurut keadaan pohonnya sekarang.
static func saran_tanah(s: GameState, petak: String) -> String:
	var l: Array = s.palms.values().filter(func(p): return p.parcel == petak)
	if l.is_empty():
		return Db.t("Belum ada pohon di lahan ini.")
	var hara := 0.0
	var lapar := 0
	var haus := 0
	var gulma := 0
	for p: Palm in l:
		hara += p.fertility
		lapar += int(p.fertility < 55.0)
		haus += int(p.water < 45.0)
		gulma += int(p.weeds >= 45.0)
	var out := [Db.t("Hara tanah rata-rata %d%%.") % roundi(hara / l.size())]
	if lapar > 0: out.append(Db.t("Yang perlu dipupuk: %d pohon.") % lapar)
	if haus > 0: out.append(Db.t("Yang perlu disiram: %d pohon.") % haus)
	if gulma > 0: out.append(Db.t("Gulma merebut hara dari %d pohon.") % gulma)
	if out.size() == 1: out.append(Db.t("Semuanya cukup. Simpan pupukmu untuk bulan depan."))
	return " ".join(out)


# ---------------------------------------------------------------- belanja
## Barang yang dijual di tempat ini: id -> pengali harga.
static func dagangan(tempat: String) -> Dictionary:
	for l in Tempat.def(tempat).get("layanan", []):
		if l[0] in ["beli", "grosir"]:
			return l[1]
	return {}


static func harga(s: GameState, tempat: String, id: String) -> int:
	return hitung(s, id, dagangan(tempat).get(id, 1.0))


## Batas bawah harga beli bahan pangan: sedikit di atas harga jual terbaik pemain di mana pun, jadi memborong untuk dijual lagi tidak pernah untung.
static func lantai(s: GameState, id: String) -> float:
	var best := 0.0
	if Db.kopdes.pangan.has(id):
		best = Kopdes.harga_pangan(s, id)
	if Db.mbg.harga.has(id):
		best = maxf(best, Mbg.harga(s, id) + float(Db.mbg.bonus))
	if Db.items[id].get("jual", 0) > 0:
		if _laku.is_empty():
			for t in Db.places:
				for l in Db.places[t].get("layanan", []):
					if l[0] == "jual_barang":
						for i in l[1]:
							_laku[i] = maxf(_laku.get(i, 1.0), float(l[2]))
		best = maxf(best, float(Db.items[id].jual) * float(_laku.get(id, 1.0)))
	return best * 1.04 if best > 0.0 else 0.0


## Harga eceran hari ini kali `k`, sudah termasuk kabar yang memengaruhinya.
static func hitung(s: GameState, id: String, k: float) -> int:
	if id == "bbm": k *= s.event_effect("bbm")
	elif id in ["pupuk", "pupuk_super"]: k *= s.event_effect("pupuk")
	elif id in ["beras", "sayur", "telur", "buah", "ikan", "bumbu"]: k *= s.event_effect("pangan")
	return maxi(100, int(ceilf(maxf(roundf(Db.items[id].get("harga", 0) * k / 100.0), lantai(s, id) / 100.0))) * 100)


static func beli(sim: Sim, tempat: String, id: String, n: int) -> String:
	var s := sim.s
	if n <= 0 or not dagangan(tempat).has(id):
		return Db.t("Barang tidak dijual")
	if id in MILIK and s.stat(id) > 0:
		return Db.t("Sudah punya")
	if id in MILIK:
		n = 1
	if not Economy.pay(s, harga(s, tempat, id) * n, Buku.barang(id)):
		return Db.t("Uang belum cukup")
	if id in MILIK:
		s.bump(id)
	else:
		s.bag.add(id, n)
	s.bump("belanja", n)
	sim.after()
	return ""


static func jual(sim: Sim, id: String, n: int, k: float) -> int:
	var h := int(round(Db.items.get(id, {}).get("jual", 0) * k / 100.0)) * 100
	if h <= 0 or n <= 0 or not sim.s.bag.take(id, n):
		return 0
	Economy.earn(sim.s, h * n, "Hasil tangkapan" if id == "ikan" else "Hasil hutan")
	sim.after()
	return h * n


# ---------------------------------------------------------------- badan
static func berobat(sim: Sim, biaya: int, sisa: int) -> String:
	var s := sim.s
	if s.sakit.is_empty():
		return Db.t("Kamu sehat. Perawat hanya mengingatkan minum air yang cukup.")
	if not Economy.pay(s, biaya, "Kesehatan"):
		return Db.t("Uang belum cukup")
	lewat(sim, 0.5)
	if sisa <= 0:
		s.sakit = {}
	else:
		s.sakit.sisa = mini(int(s.sakit.sisa), sisa)
		s.sakit["ringan"] = true
	s.bump("berobat")
	sim.after()
	return ""


static func minum_obat(sim: Sim, id: String) -> String:
	var s := sim.s
	if id == "vitamin":
		if s.vitamin >= s.day + 4:
			return Db.t("Masih terlindung sampai hari ke-%d.") % s.vitamin
		if not s.bag.take("vitamin", 1):
			return Db.t("Barangnya tidak ada")
		s.vitamin = s.day + 5
		return ""
	if s.sakit.is_empty():
		return Db.t("Kamu tidak sakit")
	if not s.bag.take("obat", 1):
		return Db.t("Barangnya tidak ada")
	s.sakit.sisa = int(s.sakit.sisa) - 1
	s.sakit["ringan"] = true
	if int(s.sakit.sisa) <= 0:
		s.sakit = {}
	return ""


static func duduk(sim: Sim, tempat: String, n: float) -> String:
	if sudah(sim.s, "duduk_" + tempat):
		return Db.t("Hari ini sudah cukup duduk di sini.")
	tandai(sim.s, "duduk_" + tempat)
	lewat(sim, 0.5)
	sim.s.energy = minf(sim.s.max_energy(), sim.s.energy + n)
	sim.after()
	return ""


static func sedekah(sim: Sim) -> String:
	if sudah(sim.s, "sedekah"):
		return Db.t("Hari ini sudah. Terima kasih.")
	if not Economy.pay(sim.s, 10000, "Sedekah"):
		return Db.t("Uang belum cukup")
	tandai(sim.s, "sedekah")
	Reputasi.add(sim.s, "warga", 0.6)
	sim.after()
	return ""


static func latih(sim: Sim) -> String:
	var s := sim.s
	if sudah(s, "latih"):
		return Db.t("Otot butuh istirahat. Datang lagi besok.")
	if s.tenaga >= 20.0:
		return Db.t("Staminamu sudah di puncak. Tinggal dijaga.")
	if s.energy < 28.0:
		return Db.t("Energi belum cukup untuk berlatih")
	if not Economy.pay(s, 10000, "Olahraga"):
		return Db.t("Uang belum cukup")
	tandai(s, "latih")
	s.energy -= 24.0
	s.tenaga = minf(20.0, s.tenaga + 1.0)
	s.bump("latihan")
	lewat(sim, 1.5)
	sim.after()
	return ""


static func pangkas(sim: Sim, biaya: int) -> String:
	if sim.s.rapi >= sim.s.day + 2:
		return Db.t("Rambutmu masih rapi")
	if not Economy.pay(sim.s, biaya, "Lain-lain"):
		return Db.t("Uang belum cukup")
	sim.s.rapi = sim.s.day + 3
	lewat(sim, 0.5)
	sim.after()
	return ""


static func ganti_baju(sim: Sim, i: int) -> String:
	var s := sim.s
	if s.warna == i:
		return Db.t("Itu baju yang sedang kamu pakai")
	if not s.lemari.has(i):
		if not Economy.pay(s, HARGA_BAJU, "Belanja"):
			return Db.t("Uang belum cukup")
		s.lemari.append(i)
	s.warna = i
	sim.after()
	return ""


# ---------------------------------------------------------------- uang
static func nabung(sim: Sim, n: int) -> String:
	if n <= 0 or not Economy.pindah(sim.s, -n, "Tabungan"):
		return Db.t("Uang belum cukup")
	sim.s.tabungan += n
	return ""


static func tarik(sim: Sim, n: int) -> String:
	n = mini(n, sim.s.tabungan)
	if n <= 0:
		return Db.t("Tabungan kosong")
	sim.s.tabungan -= n
	Economy.pindah(sim.s, n, "Tabungan")
	return ""


static func premi(s: GameState) -> int:
	return 30000 * s.parcels.size()


static func asuransi(sim: Sim) -> String:
	if sim.s.asuransi > sim.s.day + 2:
		return Db.t("Masih berlaku sampai hari ke-%d.") % sim.s.asuransi
	if not Economy.pay(sim.s, premi(sim.s), "Asuransi"):
		return Db.t("Uang belum cukup")
	sim.s.asuransi = sim.s.day + int(Db.bal.waktu.hari_per_bulan)
	return ""


## Ganti rugi setelah api atau banjir. `rusak` = perkiraan kerugian rupiah.
static func klaim(s: GameState, rusak: int) -> int:
	if s.asuransi < s.day or rusak <= 0:
		return 0
	var n := int(round(rusak * 0.7 / 1000.0)) * 1000
	Economy.earn(s, n, "Asuransi")
	return n


static func emas_harga(s: GameState, jual_: bool) -> int:
	return int(round(Db.bal.layanan.emas_dasar * float(s.market.get("emas", 1.0)) * (1.0 - KOPER if jual_ else 1.0) / 1000.0)) * 1000


static func emas(sim: Sim, gram: int) -> String:
	var s := sim.s
	if gram > 0:
		if not Economy.pay(s, emas_harga(s, false) * gram, "Emas"):
			return Db.t("Uang belum cukup")
		s.emas += gram
	else:
		if s.emas < -gram:
			return Db.t("Emasmu tidak sebanyak itu")
		s.emas += gram
		Economy.earn(s, emas_harga(s, true) * -gram, "Emas")
	return ""


## Sekali sehari: bunga tabungan tanggal 1 dan gerak harga emas.
static func hari(s: GameState, rng: RandomNumberGenerator) -> Array:
	var out := []
	s.market["emas"] = snappedf(clampf(float(s.market.get("emas", 1.0)) * (1.0 + rng.randfn(0.0008, 0.011)), 0.7, 2.2), 0.0001)
	if s.date() == 1 and s.tabungan >= 1000:
		var b := int(s.tabungan * float(Db.bal.layanan.bunga_tabungan))
		s.tabungan += b
		out.append(Db.t("Bunga tabungan masuk %s.") % Fmt.rp(b))
	if s.asuransi == s.day:
		out.append(Db.t("Asuransi kebun berakhir hari ini."))
	if s.sewa > 0 and s.sewa == s.day:
		out.append(Db.t("Sewa kamar apartemen berakhir hari ini."))
	if not s.sakit.is_empty():
		s.sakit.sisa = int(s.sakit.sisa) - 1
		if int(s.sakit.sisa) <= 0:
			s.sakit = {}
			out.append(Db.t("Badanmu sudah pulih."))
	return out


# ---------------------------------------------------------------- pengetahuan
static func legalisir(sim: Sim) -> String:
	var s := sim.s
	if sudah(s, "legalisir"):
		return Db.t("Berkas hari ini sudah dilengkapi.")
	for id in s.docs:
		if int(s.docs[id]) > 1:
			if not Economy.pay(s, 10000, "Administrasi"):
				return Db.t("Uang belum cukup")
			tandai(s, "legalisir")
			s.docs[id] = int(s.docs[id]) - 1
			return ""
	return Db.t("Tidak ada berkas yang masih lama diproses.")


static func baca(sim: Sim) -> String:
	var s := sim.s
	if sudah(s, "baca"):
		return Db.t("Hari ini sudah membaca. Biar mengendap dulu.")
	if not s.bag.take("buku", 1):
		return Db.t("Belum punya buku untuk dibaca")
	tandai(s, "baca")
	s.bump("baca")
	lewat(sim, 1.0)
	sim.gain_xp(70)
	sim.after()
	return ""


# ---------------------------------------------------------------- bepergian
## Angkutan berangkat setiap setengah jam antara pukul 5 dan 21. Kembali jam berangkat berikutnya, atau -1.
static func berangkat(s: GameState) -> float:
	var j := ceilf(s.hour * 2.0 + 0.01) / 2.0
	return j if j >= 5.0 and j <= 21.0 else -1.0


static func angkutan(sim: Sim, dari: String, ke: Array) -> String:
	var s := sim.s
	var j := berangkat(s)
	if j < 0.0:
		return Db.t("Angkutan berhenti malam ini. Yang pertama berangkat pukul 05.00.")
	if not Tempat.terjangkau(s, Tempat.titik(ke[0])):
		return Db.t("Jembatan belum diperbaiki")
	if not Economy.pay(s, int(ke[2]), "Ojek"):
		return Db.t("Uang belum cukup")
	lewat(sim, j - s.hour + absf(float(ke[3]) - _jauh(dari)) + 0.2)
	s.player_pos = Tempat.titik(ke[0])
	s.bump("angkutan")
	sim.after()
	return ""


static func _jauh(dari: String) -> float:
	for t in TUJUAN_ANGKUTAN:
		if t[0] == dari:
			return t[3]
	return 0.35


# ---------------------------------------------------------------- tempat tinggal kedua
static func harga_sewa(s: GameState) -> int:
	return int(snappedf(float(Db.bal.layanan.sewa_kamar) * Cerita.tetap(s, "sewa"), 1000.0))


static func sewa(sim: Sim) -> String:
	if sim.s.sewa > sim.s.day + 2:
		return Db.t("Kamarmu masih tersewa sampai hari ke-%d.") % sim.s.sewa
	if not Economy.pay(sim.s, harga_sewa(sim.s), "Sewa"):
		return Db.t("Uang belum cukup")
	sim.s.sewa = maxi(sim.s.day, sim.s.sewa) + int(Db.bal.waktu.hari_per_bulan)
	return ""


# ---------------------------------------------------------------- kerja lingkungan
## Setor sampah yang sudah dipungut di sungai. Dinas membayar per kantong.
static func setor_sampah(sim: Sim) -> int:
	var s := sim.s
	var n := int(s.stat("sampah") - s.stat("sampah_setor"))
	if n <= 0:
		return 0
	s.stats["sampah_setor"] = s.stat("sampah")
	Economy.earn(s, n * 3500, "Setor sampah")
	sim.after()
	return n * 3500


static func reklamasi(sim: Sim) -> String:
	var s := sim.s
	if int(s.flags.get("reklamasi", 0)) + 2 > s.day:
		return Db.t("Lubang tanam berikutnya baru siap lusa.")
	if s.energy < 20.0:
		return Db.t("Energi habis")
	s.flags["reklamasi"] = s.day
	s.energy -= 18.0
	lewat(sim, 1.5)
	Economy.earn(s, 65000, "Upah kerja")
	Reputasi.add(s, "alam", 1.0)
	s.bump("reklamasi")
	sim.gain_xp(20)
	sim.after()
	return ""


static func restorasi(sim: Sim) -> String:
	var s := sim.s
	if s.bag.count("bibit_pohon") < 1:
		return Db.t("Butuh bibit pohon. Pos ini menjualnya lebih murah.")
	if s.energy < 8.0:
		return Db.t("Energi habis")
	if s.pulih_hutan >= 100.0:
		return Db.t("Semua petak sudah tertanam. Sekarang tugasnya menjaga.")
	s.bag.take("bibit_pohon", 1)
	s.energy -= 6.0
	lewat(sim, 0.4)
	s.pulih_hutan = minf(100.0, s.pulih_hutan + 2.5)
	s.lestari = minf(100.0, s.lestari + 1.5)
	Reputasi.add(s, "alam", 0.8)
	s.bump("restorasi")
	sim.gain_xp(12)
	sim.after()
	return ""


# ---------------------------------------------------------------- kemitraan dengan juragan
static func mitra_tawaran(s: GameState, siapa: String) -> Dictionary:
	var b: Dictionary = Db.bal.layanan.mitra[siapa]
	var kg := snappedf((b.kg + s.palms.size() * b.per_pohon) * (0.85 + 0.3 * absf(sin(s.day * 1.7 + siapa.length()))), 10.0)
	return {"siapa": siapa, "kg": kg, "sisa": kg, "hari": int(b.hari), "bonus": float(b.bonus), "mutu": b.mutu}


static func mitra_terima(sim: Sim, siapa: String) -> String:
	var s := sim.s
	if not s.mitra.is_empty():
		return Db.t("Selesaikan dulu kesepakatan yang berjalan.")
	if int(s.flags.get("mitra_jeda", 0)) > s.day:
		return Db.t("Tawaran berikutnya hari ke-%d.") % int(s.flags.mitra_jeda)
	if s.level < 3:
		return Db.t("Butuh level %d") % 3
	var t := mitra_tawaran(s, siapa)
	t["tenggat"] = s.day + int(t.hari)
	s.mitra = t
	s.bump("mitra")
	sim.after()
	return ""


## Dipanggil setiap tandan terjual. Hanya mutu yang diminta yang dihitung.
static func mitra_catat(s: GameState, buyer: String, lot: Dictionary) -> void:
	if s.mitra.is_empty() or s.mitra.siapa != buyer or not (s.mitra.mutu as String).contains(lot.q):
		return
	s.mitra.sisa = maxf(0.0, float(s.mitra.sisa) - lot.kg)


## Kembali teks kabar bila kesepakatan selesai atau gagal.
static func mitra_cek(s: GameState) -> String:
	if s.mitra.is_empty():
		return ""
	var siapa: String = s.mitra.siapa
	var lawan := "bian" if siapa == "riski" else "riski"
	var nama: String = Db.bal.pembeli[siapa].nama
	if float(s.mitra.sisa) <= 0.05:
		var n := int(round(s.mitra.kg * Db.bal.pasar.harga_dasar * (float(s.mitra.bonus) - 1.0) / 1000.0)) * 1000
		Economy.earn(s, n, "Bonus kemitraan")
		s.relations[siapa] = minf(100.0, s.relations.get(siapa, 0.0) + 8.0)
		s.relations[lawan] = maxf(0.0, s.relations.get(lawan, 0.0) - 3.0)
		Reputasi.add(s, "mutu", 2.0)
		s.bump("mitra_" + siapa)
		s.mitra = {}
		s.flags["mitra_jeda"] = s.day + 2
		return Db.t("Kesepakatan dengan %s tuntas. Bonus %s sudah masuk.") % [nama, Fmt.rp(n)]
	if s.day > int(s.mitra.tenggat):
		s.relations[siapa] = maxf(0.0, s.relations.get(siapa, 0.0) - 8.0)
		Reputasi.add(s, "patuh", -2.0)
		s.mitra = {}
		s.flags["mitra_jeda"] = s.day + 3
		return Db.t("Kesepakatan dengan %s lewat tenggat. Hubungan kalian merenggang.") % nama
	return ""


# ---------------------------------------------------------------- dapur di rumah
static func resep_kurang(s: GameState, r: Dictionary) -> Array:
	return r.bahan.keys().filter(func(id): return s.bag.count(id) < int(r.bahan[id]))


static func masak(sim: Sim, i: int) -> String:
	var r: Dictionary = Db.bal.layanan.resep[i]
	if not resep_kurang(sim.s, r).is_empty():
		return Db.t("Bahan belum lengkap")
	for id in r.bahan:
		sim.s.bag.take(id, int(r.bahan[id]))
	sim.s.bag.add(r.hasil, int(r.n))
	lewat(sim, 0.75)
	sim.s.bump("masak")
	sim.after()
	return ""
