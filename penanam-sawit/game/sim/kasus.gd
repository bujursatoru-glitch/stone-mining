class_name Kasus
extends RefCounted
## Tandan yang dicuri malam hari: ketahuan pagi hari, bekasnya diperiksa di kebun, saksi ditanyai, lalu polisi yang memproses.
## Menuduh orang tidak pernah memberi hadiah. Ganti rugi baru kembali sesudah orangnya terbukti dan berkasnya selesai.
##
## `s.kasus` = {no, hari, tahap, kg, nilai, petak, pohon, ciri, bukti: [0,0,0], saksi: [{id, isi, tanya}], orang: [{nama, kerja, ciri, alibi, kuat, bebas}], pelaku, salah, lapor, sampai, tuduh}
##   tahap  hilang -> selidik -> periksa -> putusan, atau selidik -> polisi kalau diserahkan
##   ciri   tiga petunjuk yang benar: [kendaraan, alas kaki, ciri]; hanya pelakunya yang cocok dengan ketiganya
## `s.lapor.rawan` = 0..100, seberapa mudah desa kecolongan. Turun karena ronda, patroli, dan kasus yang tuntas.

const BAGIAN := ["kendaraan", "alas", "ciri"]
const JEDA := 12                   ## hari tenang sesudah satu pencurian
const BEKAS := 3                   ## hari sebelum jejak di kebun hilang terinjak
const SABAR := 5                   ## hari sebelum polisi menuntaskan sendiri kasus yang ditinggalkan


static func aktif(s: GameState) -> bool:
	return not s.kasus.is_empty()


static func rawan(s: GameState) -> float:
	return float(s.lapor.get("rawan", 30.0)) * Cerita.tetap(s, "rawan")


## Desa lebih tenang (atau lebih rawan kalau `n` negatif).
static func tenang(s: GameState, n: float) -> void:
	s.lapor["rawan"] = clampf(float(s.lapor.get("rawan", 30.0)) - n, 0.0, 100.0)


static func _isi(bagian: int, id: String) -> Dictionary:
	for e in Db.kasus[BAGIAN[bagian]]:
		if e.id == id:
			return e
	return {}


## Harga tandan yang hilang menurut pasar hari itu.
static func _harga(s: GameState, kg: float) -> int:
	return int(snappedf(kg * float(Db.bal.pasar.harga_dasar) * Economy.price_index(s), 1000.0))


# ---------------------------------------------------------------- pencurian
## Lewat tengah malam: apakah ada yang mengambil tandan malam ini. Kebun yang sedang ditunggui pemiliknya tidak didatangi.
static func _malam(sim: Sim) -> Array:
	var s := sim.s
	if s.day < 8 or s.day - int(s.lapor.get("curi", -99)) < JEDA or int(s.lapor.get("ronda", 0)) >= s.day - 1 or s.weather in ["deras", "petir"]:
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.seed_value, s.day, "curi"])
	if rng.randf() > (0.04 + rawan(s) * 0.0016) * Ternak.jasa(s, "jaga"):
		return []
	for id in s.parcels:
		if matang(s, id).size() >= 4 and (sim._tidur or not Rect2(_petak(id)).grow(380.0).has_point(s.player_pos)):
			mulai(sim, id, rng)
			return [Db.t("%s tandan hilang dari %s semalam. Jejaknya masih baru, periksa sebelum terinjak.") % [Fmt.kg(s.kasus.kg), Db.get_def("petak", id).nama]]
	return []


static func _petak(id: String) -> Rect2:
	var r: Array = Db.get_def("petak", id).rect
	return Rect2(r[0], r[1], r[2], r[3])


## Pohon di petak ini yang tandannya matang dan biasa saja. Tandan mutasi terlalu mencolok untuk dijual diam-diam.
static func matang(s: GameState, petak: String) -> Array:
	return s.palms.keys().filter(func(k): return s.palms[k].parcel == petak and s.palms[k].is_ripe() and s.palms[k].mutation_ids.is_empty())


static func mulai(sim: Sim, petak: String, rng: RandomNumberGenerator) -> void:
	var s := sim.s
	var l := matang(s, petak)
	var pohon := []
	var kg := 0.0
	for i in clampi(int(l.size() * 0.4), 1, 3):
		var k: String = l.pop_at(rng.randi() % l.size())
		kg += Growth.diambil(s.palms[k], rng)
		s.palms[k].note(s.day, "curi")
		pohon.append(k)
		sim.kabar.emit("pohon", {"key": k, "apa": "curi"})
	s.lapor["curi"] = s.day
	s.kasus = {"no": int(s.lapor.get("nomor", 0)) + 1, "hari": s.day, "tahap": "hilang", "kg": snappedf(kg, 0.1), "nilai": _harga(s, kg), "petak": petak, "pohon": pohon, "bukti": [0, 0, 0], "salah": 0, "lapor": 0, "sampai": 0, "tuduh": -1}
	s.lapor["nomor"] = s.kasus.no
	_susun(s.kasus, rng, Tempat.timur(Rect2(_petak(petak)).get_center()), haqi(s, rng))
	Lacak.pasang(s, "kasus")
	Sosial.tentang_pemain(s, "curi", [], s.kasus.saksi[2].id)
	sim.kabar.emit("kasus", {"apa": "hilang"})


## Peran Haqi dalam kasus baru: -1 tidak terseret, 0 memang pelakunya, 2 dituduh padahal punya saksi, 3 cuma disebut orang.
## Lebih sering namanya saja yang terbawa. Sesudah punya pekerjaan tetap ia tidak pernah lagi mengambil tandan.
static func haqi(s: GameState, rng: RandomNumberGenerator) -> int:
	var u := rng.randf()
	if Cerita.berlaku(s, "haqi_tahan", 6) or u > 0.7:
		return -1
	var jujur: bool = s.flags.get("haqi_kerja", false) or s.flags.get("sahabat_haqi", false) or Hubungan.percaya(s, "haqi") >= 60.0
	return 0 if u < 0.2 and not jujur else 2 if u < 0.38 else 3


static func _punya(id: String) -> int:
	return Db.kasus.orang.find_custom(func(e): return e.get("id", "") == id)


## Pelakunya orang yang dikenal pemain, atau "".
static func tokoh(o: Dictionary) -> String:
	return Db.kasus.orang[int(o.o)].get("id", "")


## Pilih pelaku, tiga orang lain yang mirip sebagian, dan tiga saksi. `peran_haqi` dari `haqi()`.
static func _susun(k: Dictionary, rng: RandomNumberGenerator, timur: bool, peran_haqi := -1) -> void:
	var benar := []
	var lain := []                                            # untuk tiap petunjuk: dua pilihan yang salah
	for b in BAGIAN:
		var l: Array = Db.kasus[b].map(func(e): return e.id)
		benar.append(l.pop_at(rng.randi() % l.size()))
		lain.append(l)
	k["ciri"] = benar
	var orang := range(Db.kasus.orang.size()).filter(func(i): return not Db.kasus.orang[i].has("id"))
	var lemah := range(Db.kasus.alibi.lemah.size())
	var ciri := [benar, [benar[0], lain[1][rng.randi() % 2], benar[2]], [lain[0][rng.randi() % 2], benar[1], benar[2]], [lain[0][rng.randi() % 2], lain[1][rng.randi() % 2], benar[2]]]
	var out := []
	for i in 4:
		var kuat := i == 2                                      # yang satu ini memang sedang di tempat lain
		var o: int = orang.pop_at(rng.randi() % orang.size())
		out.append({"o": _punya("haqi") if i == peran_haqi else o, "ciri": ciri[i], "alibi": rng.randi() % Db.kasus.alibi.kuat.size() if kuat else lemah.pop_at(rng.randi() % lemah.size()), "kuat": kuat, "bebas": false, "benar": i == 0, "kabar": i == 3})
	for i in range(3, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Dictionary = out[i]
		out[i] = out[j]
		out[j] = t
	k["orang"] = out
	k["pelaku"] = out.find_custom(func(e): return e.benar)
	var saksi: Array = Db.kasus.saksi["timur" if timur else "barat"].duplicate()
	k["saksi"] = []
	for i in 3:
		k.saksi.append({"id": saksi.pop_at(rng.randi() % saksi.size()), "isi": i, "tanya": false})
	if rng.randf() < 0.5:                                       # yang cuma mendengar kabar tidak selalu di urutan terakhir
		k.saksi.push_front(k.saksi.pop_back())


static func nama(o: Dictionary) -> String:
	return Db.kasus.orang[int(o.o)].nama


static func alibi(o: Dictionary) -> String:
	if o.kuat and tokoh(o) != "":
		return Db.kasus.alibi[tokoh(o)][int(o.alibi)]
	return Db.kasus.alibi["kuat" if o.kuat else "lemah"][int(o.alibi)]


# ---------------------------------------------------------------- bekas di kebun
## Letak ketiga bekas: jalur ban di jalan depan kebun, jejak dan barang yang tertinggal di samping pohon yang diambil.
static func letak(k: Dictionary) -> Array:
	var p := Db.get_def("petak", k.petak)
	var a: Array = p.titik[int((k.pohon[0] as String).get_slice(":", 1))]
	var b: Array = p.titik[int((k.pohon[-1] as String).get_slice(":", 1))]
	var ban: Array = Db.kasus.ban[k.petak]
	return [Vector2(ban[0], ban[1]), Vector2(a[0] + 40, a[1] + 26), Vector2(b[0] - 38, b[1] + 28)]


## Masih ada bekas yang bisa diperiksa.
static func berbekas(s: GameState) -> bool:
	return aktif(s) and s.kasus.tahap in ["hilang", "selidik"] and s.day <= int(s.kasus.hari) + BEKAS


static func benda(s: GameState) -> Array:
	var out := []
	if not berbekas(s):
		return out
	var at := letak(s.kasus)
	out.append({"id": "kasus:0", "gbr": "jejak_ban", "at": at[0], "padat": Vector2.ZERO})
	out.append({"id": "kasus:1", "gbr": "jejak", "at": at[1], "padat": Vector2.ZERO})
	if int(s.kasus.bukti[2]) == 0:                              # barang yang ditemukan ikut dibawa sebagai bukti
		out.append({"id": "kasus:2", "gbr": _isi(2, s.kasus.ciri[2]).gbr, "at": at[2], "padat": Vector2.ZERO})
	return out


static func sasaran(s: GameState) -> Array:
	var out := []
	if not berbekas(s):
		return out
	var at := letak(s.kasus)
	for i in 3:
		if int(s.kasus.bukti[i]) == 0:
			out.append({"jenis": "perkara", "id": "bukti:%d" % i, "pos": at[i], "r": 44.0, "teks": [Db.t("Periksa bekas ban"), Db.t("Periksa jejak kaki"), Db.t("Periksa barang yang tertinggal")][i], "ikon": "periksa"})
	return out


## Keterangan bekas ke-`i`: 0 ban, 1 jejak kaki, 2 barang yang tertinggal.
static func bekas(k: Dictionary, i: int) -> String:
	return _isi(i, k.ciri[i]).bekas


static func periksa(sim: Sim, i: int) -> String:
	var k := sim.s.kasus
	if not berbekas(sim.s) or int(k.bukti[i]) != 0:
		return ""
	k.bukti[i] = 1
	sim.gain_xp(6)
	sim.after()
	return bekas(k, i)


static func ketemu(s: GameState) -> int:
	return s.kasus.bukti.reduce(func(n, x): return n + int(x), 0)


# ---------------------------------------------------------------- laporan dan saksi
## Tempat melapor yang terjangkau: kantor polisi di kota, pos ronda di desa. Pos ronda meneruskannya ke Ariski.
static func loket(s: GameState) -> String:
	return "polisi" if Tempat.timur(s.player_pos) else "pos_ronda"


static func lapor(sim: Sim) -> String:
	var s := sim.s
	if not aktif(s) or s.kasus.tahap != "hilang":
		return Db.t("Tidak ada yang perlu dilaporkan.")
	s.kasus.tahap = "selidik"
	s.kasus.lapor = s.day
	s.bump("lapor")
	Reputasi.add(s, "patuh", 0.8)
	sim.kabar.emit("kasus", {"apa": "lapor"})
	sim.after()
	return ""


## Keterangan yang belum ditanyakan ke orang ini, atau {}.
static func saksi(s: GameState, id: String) -> Dictionary:
	if aktif(s) and s.kasus.tahap == "selidik":
		for x in s.kasus.saksi:
			if x.id == id:
				return x
	return {}


static func keterangan(s: GameState, x: Dictionary) -> String:
	var k := s.kasus
	match int(x.isi):
		0: return _isi(0, k.ciri[0]).lihat
		1: return _isi(2, k.ciri[2]).lihat
	var o: Dictionary = k.orang[k.orang.find_custom(func(e): return e.kabar)]
	var kata: Array = Db.kasus["katanya_haqi" if tokoh(o) == "haqi" else "katanya"]
	return (kata[int(k.no) % kata.size()] as String).format({"nama": nama(o)})


static func dengar(sim: Sim, id: String) -> String:
	var x := saksi(sim.s, id)
	if x.is_empty():
		return ""
	if not x.tanya:
		x.tanya = true
		Hubungan.tambah(sim.s, id, 1.0, 2.0)
		sim.gain_xp(6)
		sim.after()
	return keterangan(sim.s, x)


static func ditanyai(s: GameState) -> int:
	return s.kasus.saksi.filter(func(x): return x.tanya).size()


static func sebut(bagian: int, id: String) -> String:
	return _isi(bagian, id).nama


# ---------------------------------------------------------------- kesimpulan
## Alasan belum bisa menyerahkan kesimpulan, atau "".
static func cukup(s: GameState) -> String:
	if not aktif(s) or s.kasus.tahap != "selidik":
		return Db.t("Tidak ada yang perlu dilaporkan.")
	if ketemu(s) < 2 or ditanyai(s) < 1:
		return Db.t("Belum cukup. Perlu dua bekas dari kebun dan satu keterangan saksi. Menuduh tanpa bukti bisa melukai orang yang tidak bersalah.")
	return ""


## Serahkan kesimpulan ke polisi. Kembali {benar, teks}.
static func tuduh(sim: Sim, i: int) -> Dictionary:
	var s := sim.s
	var k := s.kasus
	var o: Dictionary = k.orang[i]
	k.tuduh = i
	if i == int(k.pelaku):
		k.tahap = "periksa"
		k.sampai = s.day + 1
		sim.gain_xp(20)
		sim.kabar.emit("kasus", {"apa": "periksa"})
		sim.after()
		return {"benar": true, "teks": Db.t("Semua bekasnya cocok. Kami panggil %s sekarang. Besok pagi kamu kami kabari.") % nama(o)}
	o.bebas = true
	k.salah = int(k.salah) + 1
	Hubungan.tambah(s, "ariski", 0.0, -5.0)
	Reputasi.add(s, "patuh", -1.5)
	Reputasi.add(s, "warga", -1.5)
	Sosial.tentang_pemain(s, "tuduh", [], "vina")
	if tokoh(o) != "":
		Hubungan.tambah(s, tokoh(o), -4.0, -14.0)
		Hubungan.catat(s, tokoh(o), "kecewa", "dituduh mencuri tanpa bukti yang cukup")
	var teks := (Db.t("%s punya saksi. Malam itu orangnya memang di tempat lain.") if o.kuat else Db.t("%s sudah kami periksa. Ada bekas yang tidak cocok dengan orangnya.")) % nama(o)
	if int(k.salah) >= 2:
		_serah(sim)
		teks += " " + Db.t("Sisanya biar kami yang urus.")
	sim.after()
	return {"benar": false, "teks": teks}


## Pemain memilih tidak menuduh siapa pun. Polisi menuntaskan sendiri dalam beberapa hari.
static func serahkan(sim: Sim) -> void:
	Hubungan.tambah(sim.s, "ariski", 0.0, 2.0)
	_serah(sim)
	sim.after()


static func _serah(sim: Sim) -> void:
	sim.s.kasus.tahap = "polisi"
	sim.s.kasus.sampai = sim.s.day + 3
	sim.kabar.emit("kasus", {"apa": "polisi"})


## Orangnya sudah mengaku. `cara`: hukum, damai, atau sendiri. Kembali isi halaman hasilnya.
static func putus(sim: Sim, cara: String) -> Dictionary:
	var s := sim.s
	var k := s.kasus
	var a: Dictionary = Db.kasus.akhir[cara]
	var ganti := int(snappedf(float(k.nilai) * float(a.ganti), 1000.0))
	var hasil := []
	Economy.earn(s, ganti, "Ganti rugi")
	hasil.append(["koin", Db.t("Ganti rugi %s") % Fmt.rp(ganti)])
	for g in a.rep:
		Reputasi.add(s, g, float(a.rep[g]))
	tenang(s, -float(a.rawan))
	hasil.append(["percaya", Db.t("Kebun sekitar sini lebih aman")])
	if a.has("sabit"):
		for p: Palm in s.palms.values():
			if p.parcel == k.petak:
				p.weeds = 0.0
		hasil.append(["sabit", Db.t("Gulma di %s dibersihkan") % Db.get_def("petak", k.petak).nama])
	var bintang := clampi(3 - int(k.salah), 1, 3)
	if cara != "sendiri":
		s.bump("kasus")
		Hubungan.tambah(s, "ariski", 4.0, 8.0)
		Hubungan.catat(s, "ariski", "bantu")
		sim.gain_xp(60)
	Sosial.tentang_pemain(s, "tuntas", [], "ariski")
	if tokoh(k.orang[int(k.pelaku)]) == "haqi":
		if cara == "damai":
			Hubungan.tambah(s, "haqi", 4.0, 12.0)
			hasil.append(["percaya", Db.t("%s makin percaya kepadamu") % "Haqi"])
		else:
			s.flags["haqi_tahan"] = s.day
			Hubungan.tambah(s, "haqi", 0.0, -3.0)
			hasil.append(["polisi", Db.t("Haqi ditahan tiga hari di kantor polisi")])
	_tutup(s)
	sim.kabar.emit("kasus", {"apa": "usai"})
	sim.after()
	return {"judul": Db.t("Kasus selesai"), "ikon": "polisi", "orang": "ariski", "bintang": bintang, "pesan": a.jawab, "hasil": hasil}


static func _tutup(s: GameState) -> void:
	s.kasus = {}
	Lacak.lepas(s, "kasus")


# ---------------------------------------------------------------- hari baru
static func hari(sim: Sim) -> Array:
	var s := sim.s
	var out := []
	tenang(s, -(0.6 if Acara.putusan(s, "ronda") != "" else 1.7))
	if not aktif(s):
		return _malam(sim)
	var k := s.kasus
	match k.tahap:
		"hilang":
			if s.day > int(k.hari) + BEKAS:
				tenang(s, -10.0)
				_tutup(s)
				out.append(Db.t("Jejak pencuri tandan sudah hilang terinjak. Tanpa laporan, kasusnya tidak bisa diusut."))
		"selidik":
			if s.day > int(k.lapor) + SABAR:
				_serah(sim)
				out.append(Db.t("Ariski melanjutkan sendiri kasus tandan yang hilang."))
		"periksa":
			if s.day >= int(k.sampai):
				k.tahap = "putusan"
				k.sampai = s.day + 6
				out.append(Db.t("%s mengaku mengambil tandanmu. Polisi menunggu pendapatmu soal penyelesaiannya.") % nama(k.orang[int(k.pelaku)]))
		"putusan":
			if s.day > int(k.sampai):
				putus(sim, "hukum")
				out.append(Db.t("Kasus tandan yang hilang diselesaikan lewat proses hukum. Ganti ruginya sudah masuk."))
		"polisi":
			if s.day >= int(k.sampai):
				putus(sim, "sendiri")
				out.append(Db.t("Polisi menemukan pencuri tandanmu. Sebagian uangnya sudah kembali."))
	return out


# ---------------------------------------------------------------- pelacak
## Isi papan misi untuk kasus ini: {judul, ikon, papan, tuju}.
static func pelacak(s: GameState) -> Dictionary:
	var k := s.kasus
	var papan := []
	var tuju := ""
	match k.tahap:
		"hilang", "selidik":
			if berbekas(s):
				papan.append([Db.t("Periksa bekasnya di kebun (%d/3)") % ketemu(s), ketemu(s) == 3])
				if ketemu(s) < 3:
					var at: Vector2 = letak(k)[k.bukti.find_custom(func(x): return int(x) == 0)]
					tuju = "@%d,%d" % [at.x, at.y]
			if k.tahap == "hilang":
				papan.append([Db.t("Laporkan ke %s") % Tempat.nama(loket(s)), false])
				tuju = loket(s) if tuju == "" else tuju
			else:
				papan.append([Db.t("Tanyai orang yang terjaga malam itu (%d/3)") % ditanyai(s), ditanyai(s) == 3])
				for x in k.saksi:
					if tuju == "" and not x.tanya:
						tuju = "orang:" + x.id
				papan.append([Db.t("Serahkan kesimpulanmu di %s") % Tempat.nama(loket(s)), false])
				tuju = loket(s) if tuju == "" else tuju
		"periksa": papan.append([Db.t("Polisi sedang memeriksa. Kabarnya besok pagi."), false])
		"polisi": papan.append([Db.t("Polisi melanjutkan sendiri. Tunggu kabarnya."), false])
		"putusan":
			papan.append([Db.t("Tentukan penyelesaiannya di %s") % Tempat.nama(loket(s)), false])
			tuju = loket(s)
	return {"judul": Db.t("Tandan yang hilang"), "ikon": "polisi", "papan": papan, "tuju": tuju}


## Simpanan memuat kasus yang utuh.
static func sah(k: Dictionary) -> bool:
	return k.is_empty() or Db.has_def("petak", str(k.get("petak", ""))) and k.get("orang") is Array and k.orang.size() == 4 and k.get("saksi") is Array and k.saksi.all(func(x): return not Db.orang(x.id).is_empty()) and k.get("pohon") is Array and not k.pohon.is_empty() and k.get("ciri") is Array and k.ciri.size() == 3
