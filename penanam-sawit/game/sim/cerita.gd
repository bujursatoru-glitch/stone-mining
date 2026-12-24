class_name Cerita
extends RefCounted
## Cerita bercabang: misi utama, samping, hubungan, acara, dan harian milik para tokoh dan warga. Isinya di data/cerita.json.
## Keadaan satu cerita di `s.cerita[id]` = {st, l, h, j, v, pilih, jejak, akhir, hari, kali, tunda, kumpul}
##   st      aktif | selesai                       l       langkah sekarang; h dan j hari dan jam masuk ke langkah itu
##   v       {langkah: nilai tugasnya}             pilih   kode pilihan yang pernah diambil
##   jejak   langkah yang sudah dilewati           akhir   kode penutupnya, hari dan kali untuk yang bisa berulang
##
## Jenis langkah `k`:
##   bicara  temui `orang`. `di` [x, y, pandang x, pandang y] dan `jam` kalau ia menunggu di tempat tertentu
##           {orang, teks, kata: [..], pilihan: [{teks, jawab, ke, efek, jika, perlu, kode}] | ke, hadir, raut, tanya, lanjut}
##   tugas   deretan langkah lapangan              {teks, langkah, ke | [[nilai terendah, ke], ..], opsi, jam}
##   tunggu  waktu atau keadaan tertentu           {teks, hari, jam, syarat, stat, acara, ke}
##   cabang  langsung pindah menurut keadaan       {pilih: [[syarat, ke], ..], ke}
##   akhir   penutup dan akibatnya                 {kode, nama, pesan, orang, bintang, efek, kenang, gosip}
## `dini` jam lebih awal orang yang dipanggil mulai berjalan ke `di` (biasanya 0,8), untuk yang rumahnya jauh.
## Semua langkah boleh punya `efek` saat dimasuki, `benda` yang tampak selama berlaku, dan `lewat` [hari, ke] kalau dibiarkan.

const URUT := ["utama", "samping", "hubungan", "warga", "acara", "harian"]

static var _periksa := false        ## sedang memeriksa langkah tunggu, jangan masuk lagi


static func def(id: String) -> Dictionary:
	return Db.get_def("cerita", id)


static func jenis(k: String) -> String:
	return {"utama": Db.t("Misi utama"), "samping": Db.t("Misi samping"), "hubungan": Db.t("Misi hubungan"), "warga": Db.t("Urusan warga"), "acara": Db.t("Misi acara"), "harian": Db.t("Misi harian")}[k]


# ---------------------------------------------------------------- keadaan
static func aktif(s: GameState) -> Array:
	return s.cerita.keys().filter(func(id): return s.cerita[id].st == "aktif")


## Cerita ini sedang berjalan. Dipakai syarat dialog.
static func cocok(s: GameState, id: String) -> bool:
	return Kasus.aktif(s) if id == "curi_tbs" else s.cerita.get(id, {}).get("st", "") == "aktif"


## Cerita ini pernah tuntas, dengan salah satu penutup `kode` kalau disebutkan.
static func usai(s: GameState, id: String, kode: Array = []) -> bool:
	var c: Dictionary = s.cerita.get(id, {})
	return int(c.get("kali", 0)) > 0 and c.get("akhir", "") != "" and (kode.is_empty() or c.akhir in kode)


static func pernah(s: GameState, id: String, kode: String) -> bool:
	return kode in s.cerita.get(id, {}).get("pilih", [])


static func langkah(s: GameState, id: String) -> Dictionary:
	return def(id).langkah.get(s.cerita.get(id, {}).get("l", ""), {})


## Syarat di dalam cerita: nilai tugas dan pilihan sebelumnya, selain syarat umum NpcLogic.
static func _cocok(s: GameState, id: String, syarat: Dictionary) -> bool:
	var sisa := syarat.duplicate()
	var c: Dictionary = s.cerita.get(id, {})
	if sisa.has("nilai"):
		if float(c.get("v", {}).get(sisa.nilai[0], 0.0)) < float(sisa.nilai[1]):
			return false
		sisa.erase("nilai")
	if sisa.has("kode"):
		if not sisa.kode in c.get("pilih", []):
			return false
		sisa.erase("kode")
	if sisa.has("tanpa"):
		if sisa.tanpa in c.get("pilih", []):
			return false
		sisa.erase("tanpa")
	return NpcLogic.matches(s, sisa, def(id).tokoh)


# ---------------------------------------------------------------- tawaran
static func bisa(s: GameState, d: Dictionary) -> bool:
	var c: Dictionary = s.cerita.get(d.id, {})
	if c.get("st", "") == "aktif":
		return false
	if c.get("st", "") == "selesai" and (not d.has("ulang") or s.day - int(c.get("hari", 0)) < int(d.ulang)):
		return false
	return NpcLogic.matches(s, d.get("syarat", {}), d.tokoh) and (not d.has("varian") or not varian(s, d).is_empty())


## Cerita yang bisa dimulai sekarang, semuanya atau hanya yang ditawarkan orang ini.
static func tersedia(s: GameState, orang := "") -> Array:
	var out := []
	for d in Db.cerita.isi:
		if (orang == "" or d.tokoh == orang) and bisa(s, d):
			out.append(d.id)
	return out


## Isi misi harian berganti setiap hari.
static func varian(s: GameState, d: Dictionary) -> Dictionary:
	var l: Array = d.varian.filter(func(v): return NpcLogic.matches(s, v.get("jika", {}), d.tokoh))
	return {} if l.is_empty() else l[absi(hash("%s%d%d" % [d.id, s.day, s.seed_value])) % l.size()]


## Yang diucapkan pemberinya saat menawarkan.
static func pembuka(s: GameState, id: String) -> Array:
	var d := def(id)
	return _ucap(s, id, varian(s, d).buka if d.has("varian") else d.buka)


static func mulai(sim: Sim, id: String) -> void:
	var s := sim.s
	var d := def(id)
	var awal: String = varian(s, d).ke if d.has("varian") else d.awal
	var lama: Dictionary = s.cerita.get(id, {})
	s.cerita[id] = {"st": "aktif", "l": "", "h": s.day, "j": s.hour, "v": {}, "pilih": [], "jejak": [], "akhir": lama.get("akhir", ""), "hari": int(lama.get("hari", 0)), "kali": int(lama.get("kali", 0)), "tunda": 0, "kumpul": []}
	Lacak.pasang(s, "cerita:" + id)
	Hubungan.tambah(s, d.tokoh, 1.0, 0.5)
	sim.kabar.emit("cerita", {"apa": "mulai", "id": id})
	masuk(sim, id, awal)


# ---------------------------------------------------------------- berpindah langkah
static func masuk(sim: Sim, id: String, ke: String) -> void:
	var s := sim.s
	var c: Dictionary = s.cerita[id]
	var l := {}
	for i in 16:                                       # cabang boleh berantai
		if c.l != "":
			c.jejak.append(c.l)
		c.l = ke
		c.h = s.day
		c.j = s.hour
		c.tunda = 0
		l = langkah(s, id)
		if l.has("efek") and l.k != "akhir":
			c.kumpul.append_array(efek(sim, l.efek))
		if l.k != "cabang":
			break
		ke = l.get("ke", "")
		for p in l.pilih:
			if _cocok(s, id, p[0]):
				ke = p[1]
				break
	match l.k:
		"akhir":
			_tamat(sim, id, l)
			return
		"tunggu":
			if l.has("stat"):
				c["dasar"] = s.stat(l.stat[0])
	sim.kabar.emit("cerita", {"apa": "langkah", "id": id})
	if l.k == "tugas":
		kerjakan(sim, id)
	elif l.k == "tunggu" and _siap(s, id, l):
		masuk(sim, id, l.ke)


## Jam langkah ini berlaku.
static func waktunya(s: GameState, l: Dictionary, lebih := 0.0) -> bool:
	return not l.has("jam") or s.hour >= float(l.jam[0]) - lebih and s.hour < float(l.jam[1])


static func _siap(s: GameState, id: String, l: Dictionary) -> bool:
	var c: Dictionary = s.cerita[id]
	if s.day - int(c.h) < int(l.get("hari", 0)) or not waktunya(s, l):
		return false
	if l.has("stat") and s.stat(l.stat[0]) - float(c.get("dasar", 0.0)) < float(l.stat[1]):
		return false
	if l.has("acara") and not acara_lewat(s, l.acara, int(c.h), float(c.j)):
		return false
	return not l.has("syarat") or _cocok(s, id, l.syarat)


## Acara itu sudah berlangsung sampai selesai sejak hari dan jam tersebut.
static func acara_lewat(s: GameState, acara: String, hari_: int, jam: float) -> bool:
	var a := Acara.def(acara)
	for h in range(hari_, s.day + 1):
		if (h > hari_ or jam < float(a.jam[1])) and (h < s.day or s.hour >= float(a.jam[1])) and a in Acara.pada(s, h):
			return true
	return false


## Tiap jam: yang ditunggu sudah tiba, atau urusannya dibiarkan terlalu lama.
static func periksa(sim: Sim) -> void:
	if _periksa:
		return
	_periksa = true
	var s := sim.s
	for id in aktif(s):
		var l := langkah(s, id)
		if l.is_empty():
			continue
		if l.has("lewat") and s.day - int(s.cerita[id].h) >= int(l.lewat[0]) and Tugas.dari(s, "cerita") != id:
			masuk(sim, id, l.lewat[1])
		elif l.k == "tunggu" and _siap(s, id, l):
			masuk(sim, id, l.ke)
		elif l.k == "tugas" and s.tracked == "cerita:" + id and int(s.cerita[id].tunda) != s.day and l.has("jam"):
			kerjakan(sim, id)
	_periksa = false


## Setiap pagi: misi harian yang kemarin tidak selesai dianggap lewat.
static func hari(sim: Sim) -> Array:
	var s := sim.s
	for id in aktif(s):
		if def(id).jenis == "harian":
			_gugur(sim, id)
	periksa(sim)
	var out := []
	if berlaku(s, "sahabat_vina"):
		var b := _bisik(s)
		if b != "":
			out.append(b)
	for id in aktif(s):
		var l := langkah(s, id)
		if l.has("jam") and l.k in ["bicara", "tugas"]:
			out.append("%s: %s" % [def(id).judul, _teks(l)])
	return out


## Siapa yang sedang membutuhkan bantuan, untuk Papan Kabar dan bisikan Vina.
static func pencari(s: GameState) -> Array:
	return tersedia(s).filter(func(id): return def(id).jenis != "harian").map(func(id): return Db.t("%s sedang mencari orang yang bisa dipercaya.") % Db.orang(def(id).tokoh).nama)


## Kabar pagi dari Vina, sahabat pemain: selalu benar, dan berganti jenis setiap hari.
static func _bisik(s: GameState) -> String:
	var l := pencari(s).slice(0, 1)
	for e in Acara.mendatang(s, 2).slice(0, 1):
		l.append((Db.t("hari ini ada %s, mulai pukul %s.") if e[0] == s.day else Db.t("besok ada %s, mulai pukul %s.")) % [e[1].nama, Fmt.clock(e[1].jam[0])])
	l.append(Db.t("besok cuacanya %s.") % (Db.weather.jenis[s.weather_next].nama as String).to_lower())
	if Kasus.rawan(s) > 55.0:
		l.append(Db.t("ada orang tak dikenal menanyakan kebun yang sepi. Kunci gudangmu."))
	return Db.t("Bisikan Vina: %s") % l[s.day % l.size()]


# ---------------------------------------------------------------- tugas lapangan
## Mulai deretan tugas langkah ini. Kembali alasan belum bisa, atau "".
static func kerjakan(sim: Sim, id: String) -> String:
	var s := sim.s
	var l := langkah(s, id)
	if l.get("k", "") != "tugas":
		return Db.t("Belum ada yang bisa dikerjakan.")
	var why := belum(s, id)
	if why != "":
		return why
	var d := def(id)
	return Tugas.buat(sim, "cerita:" + id, d.judul, d.ikon, Kerja.langkah(s, l.langkah, absi(hash("%s%s%d%d" % [id, s.cerita[id].l, s.cerita[id].h, s.seed_value]))), l.get("opsi", {}).duplicate())


## Alasan langkah sekarang belum bisa dijalani, atau "".
static func belum(s: GameState, id: String) -> String:
	var l := langkah(s, id)
	if l.k == "tugas" and Tugas.ada(s):
		return Db.t("Selesaikan dulu pekerjaan yang sedang berjalan.")
	if not waktunya(s, l):
		return Db.t("Waktunya pukul %s sampai %s.") % [Fmt.clock(l.jam[0]), Fmt.clock(l.jam[1])]
	return ""


## Dipanggil Tugas saat deretan tugasnya selesai.
static func tugas_usai(sim: Sim, id: String, nilai: float, t: Dictionary) -> void:
	var c: Dictionary = sim.s.cerita.get(id, {})
	var l := langkah(sim.s, id)
	if c.get("st", "") != "aktif" or l.get("k", "") != "tugas":
		return
	c.v[c.l] = roundf(nilai)
	c.kumpul.append_array(t.get("hasil", []))
	var ke: Variant = l.ke
	if ke is Array:
		for e in ke:
			if nilai >= float(e[0]):
				ke = e[1]
				break
	masuk(sim, id, ke)


## Pemain berhenti di tengah tugas: cerita tetap menunggu, misi hariannya gugur.
static func ditinggal(sim: Sim, id: String) -> void:
	var c: Dictionary = sim.s.cerita.get(id, {})
	if c.get("st", "") != "aktif":
		return
	if def(id).jenis == "harian":
		_gugur(sim, id)
	else:
		c.tunda = sim.s.day


static func _gugur(sim: Sim, id: String) -> void:
	var s := sim.s
	if Tugas.dari(s, "cerita") == id:
		Tugas.batal(sim)
		if s.cerita[id].st != "aktif":
			return
	s.cerita[id].st = "selesai"
	s.cerita[id].hari = s.day
	Lacak.lepas(s, "cerita:" + id)
	sim.kabar.emit("cerita", {"apa": "langkah", "id": id})


# ---------------------------------------------------------------- percakapan
## Cerita yang sedang menunggu pembicaraan dengan orang ini.
static func urusan(s: GameState, orang: String) -> Array:
	return aktif(s).filter(func(id): return langkah(s, id).get("k", "") == "bicara" and langkah(s, id).orang == orang)


## Orang ini sedang berdiri di tempat yang disepakati, jadi sapaan langsung menjadi urusannya. "" kalau tidak.
static func menunggu(s: GameState, orang: String) -> String:
	for id in urusan(s, orang):
		var l := langkah(s, id)
		if l.has("di") and waktunya(s, l):
			return id
	return ""


## Kalimat langkah bicara sekarang: teks, atau [orang, teks] kalau yang lain menyambung.
static func kata(s: GameState, id: String) -> Array:
	return _ucap(s, id, langkah(s, id).kata)


static func _ucap(s: GameState, id: String, asal: Array) -> Array:
	var out := []
	for e in asal:
		var x: Variant = e
		if e is Dictionary:
			if not _cocok(s, id, e.jika):
				continue
			x = [e.orang, e.teks] if e.has("orang") else e.teks
		if x is Array:
			var y: Array = (x as Array).duplicate()
			y[1] = (y[1] as String).replace("{pemain}", s.player_name)
			out.append(y)
		else:
			out.append((x as String).replace("{pemain}", s.player_name))
	return out


## Pilihan yang boleh tampil: [nomor, ...].
static func pilihan(s: GameState, id: String) -> Array:
	var l := langkah(s, id)
	return range(l.get("pilihan", []).size()).filter(func(i): return _cocok(s, id, l.pilihan[i].get("jika", {})))


## Yang belum dipunyai untuk pilihan ini, atau "".
static func kurang(s: GameState, p: Dictionary) -> String:
	var n: Dictionary = p.get("perlu", {})
	if s.money < int(n.get("uang", 0)):
		return Db.t("Uang belum cukup")
	for i in n.get("barang", {}):
		if s.bag.count(i) < int(n.barang[i]):
			return Db.t("Belum punya %d %s.") % [int(n.barang[i]), Db.items[i].nama]
	if s.energy < float(n.get("energi", 0)):
		return Db.t("Energi belum cukup.")
	return ""


## Ambil pilihan ke-i, atau lanjut saja (-1) kalau langkahnya tidak bercabang.
static func pilih(sim: Sim, id: String, i: int) -> void:
	var s := sim.s
	var l := langkah(s, id)
	var ke: String = l.get("ke", "")
	if i >= 0:
		var p: Dictionary = l.pilihan[i]
		var n: Dictionary = p.get("perlu", {})
		if int(n.get("uang", 0)) > 0:
			Economy.pay(s, int(n.uang), "Kegiatan warga")
		for x in n.get("barang", {}):
			s.bag.take(x, int(n.barang[x]))
		s.energy = maxf(0.0, s.energy - float(n.get("energi", 0)))
		if p.has("kode"):
			s.cerita[id].pilih.append(p.kode)
		if p.has("efek"):
			s.cerita[id].kumpul.append_array(efek(sim, p.efek))
		ke = p.get("ke", ke)
	Hubungan.tambah(s, l.orang, 0.5, 0.5)
	masuk(sim, id, ke)
	sim.after()


## Percakapan berikutnya menyambung tanpa jeda dengan orang yang sama atau yang juga ada di sini.
static func sambung(s: GameState, id: String, lama: Dictionary) -> bool:
	if s.cerita.get(id, {}).get("st", "") != "aktif":
		return false
	var l := langkah(s, id)
	if l.get("k", "") != "bicara":
		return false
	var hadir_: Array = [lama.get("orang", "")] + lama.get("hadir", []).map(func(h): return h[0])
	return l.orang in hadir_ and l.get("di", []) == lama.get("di", []) or l.orang == lama.get("orang", "") and not l.has("di") and not l.has("jam")


# ---------------------------------------------------------------- penutup dan akibat
static func _tamat(sim: Sim, id: String, l: Dictionary) -> void:
	var s := sim.s
	var d := def(id)
	var c: Dictionary = s.cerita[id]
	c.st = "selesai"
	c.akhir = l.kode
	c.hari = s.day
	c.kali = int(c.kali) + 1
	var nilai := 100.0
	if not c.v.is_empty():
		nilai = c.v.values().reduce(func(a, b): return a + b, 0.0) / c.v.size()
	var n := int(l.get("bintang", Kerja.bintang(nilai)))
	var hasil: Array = c.kumpul + efek(sim, l.get("efek", {}), n)
	c.kumpul = []
	var orang: String = l.get("orang", d.tokoh)
	if d.jenis != "harian":
		Hubungan.catat(s, d.tokoh, "misi", "$cerita:" + id)
		s.bump("cerita")
		if d.jenis == "hubungan":
			s.bump("cerita_hubungan")
	else:
		s.bump("cerita_harian")
	if l.has("gosip"):
		Sosial.kabar(s, "kisah", ["$kisah:%s.%s" % [id, l.kode]], orang)
	Lacak.lepas(s, "cerita:" + id)
	var pesan: String = l.pesan[clampi(n - 1, 0, l.pesan.size() - 1)] if l.pesan is Array else l.pesan
	var satu := []                                     # hasil yang sama cukup disebut sekali
	for h in hasil:
		if not satu.has(h):
			satu.append(h)
	sim.kabar.emit("cerita", {"apa": "usai", "id": id, "hasil": {"judul": d.judul, "ikon": d.ikon, "orang": orang, "bintang": n, "pesan": pesan.replace("{pemain}", s.player_name), "hasil": satu}})


## Penutup sebuah cerita menurut kodenya, untuk halaman Misi dan kabar.
static func penutup(id: String, kode: String) -> Dictionary:
	for k in def(id).get("langkah", {}):
		var l: Dictionary = def(id).langkah[k]
		if l.k == "akhir" and l.kode == kode:
			return l
	return {}


## Jalankan akibat, lalu kembalikan yang perlu diketahui pemain: [[ikon, teks], ...].
static func efek(sim: Sim, h: Dictionary, bintang := 2) -> Array:
	var s := sim.s
	var out := []
	var umum := {}
	for k in h:
		match k:
			"xp": sim.gain_xp(float(h.xp))
			"percaya":
				for o in h.percaya:
					var n := float(h.percaya[o])
					Hubungan.tambah(s, o, 0.0, n)
					out.append(["percaya" if n > 0.0 else "seru", (Db.t("%s makin percaya kepadamu") if n > 0.0 else Db.t("Kepercayaan %s berkurang")) % Db.orang(o).nama])
			"rep":
				var naik := {}
				for g in h.rep:
					if float(h.rep[g]) < 0.0:
						Reputasi.add(s, g, float(h.rep[g]))
						out.append(["seru", Db.t("%s menurun") % Reputasi.nama(g)])
					else:
						naik[g] = h.rep[g]
				if not naik.is_empty():
					umum["rep"] = naik
			"sosial":
				for e in h.sosial:
					Sosial.ubah(s, e[0], e[1], float(e[2]))
					if absf(float(e[2])) >= 15.0:
						out.append(["jabat" if float(e[2]) > 0.0 else "seru", (Db.t("%s dan %s makin akrab") if float(e[2]) > 0.0 else Db.t("%s dan %s merenggang")) % [Db.orang(e[0]).nama, Db.orang(e[1]).nama]])
			"catat":
				for e in h.catat:
					Hubungan.catat(s, e[0], e[1], e[2] if e.size() > 2 else "")
			"flags":
				for f in h.flags:
					s.flags[f] = s.day if h.flags[f] is String and h.flags[f] == "hari" else h.flags[f]
					for t in Db.cerita.tetap:
						if t.flag == f and t.has("teks"):
							out.append([t.ikon, t.teks])
			"aman":                                       # desa lebih sulit dicuri
				Kasus.tenang(s, float(h.aman))
				out.append(["polisi", Db.t("Kebun dan gudang lebih aman di malam hari")])
			"griya":
				var kabar := Griya.maju(s, float(h.griya))
				out.append(["rumah", kabar if kabar != "" else Db.t("Pembangunan Griya Etam maju")])
			"uang_tetap":
				var n := int(h.uang_tetap)
				if n >= 0:
					Economy.earn(s, n, "Kegiatan warga")
				else:
					Economy.pay(s, mini(-n, s.money), "Kegiatan warga")
				out.append(["koin", ("+" if n >= 0 else "-") + Fmt.rp(absi(n))])
			"sementara":                                  # {kunci: [pengali, lama hari]}
				for e in h.sementara:
					sementara(s, e, float(h.sementara[e][0]), int(h.sementara[e][1]))
			"bekal":                                      # tambahan untuk acara: {acara: kunci}
				var b: Dictionary = s.acara.get_or_add("bekal", {})
				for a in h.bekal:
					b[a] = [h.bekal[a], s.day]
			"jam": Layanan.lewat(sim, float(h.jam))
			"cuaca": s.weather = h.cuaca
			_: umum[k] = h[k]
	return out + Acara.hasil(sim, umum, bintang, "")


## Penanda ini berlaku: benar, atau hari terjadinya, paling lama `sampai` hari yang lalu.
static func berlaku(s: GameState, flag: String, sampai := 99999) -> bool:
	var f: Variant = s.flags.get(flag, false)
	return bool(f) if f is bool else s.day - int(f) <= sampai


## Pengali yang menetap dari sahabat dan kesepakatan: harga, pupuk, bangun, berobat, puskesmas, losmen, rawan, energi, sewa.
static func tetap(s: GameState, k: String) -> float:
	var n := 1.0
	for t in Db.cerita.tetap:
		if t.efek.has(k) and berlaku(s, t.flag):
			n *= float(t.efek[k])
	return n


## Semua pengali dari cerita yang masih berlaku, termasuk yang hanya beberapa hari.
static func pengali(s: GameState, k: String) -> float:
	var e: Array = s.lapor.get("cerita", {}).get(k, [])
	return tetap(s, k) * (float(e[0]) if not e.is_empty() and s.day <= int(e[1]) else 1.0)


## Pengali yang berlaku beberapa hari. Yang sedang berjalan dan lebih kuat tidak ditimpa.
static func sementara(s: GameState, k: String, kali: float, lama: int) -> void:
	var l: Dictionary = s.lapor.get_or_add("cerita", {})
	var e: Array = l.get(k, [])
	if e.is_empty() or s.day > int(e[1]) or absf(float(e[0]) - 1.0) <= absf(kali - 1.0):
		l[k] = [kali, s.day + lama]


## Buah cerita yang sedang dirasakan pemain: [[ikon, teks, hari terakhir (0 = menetap)], ...].
static func buah(s: GameState) -> Array:
	var out := []
	for t in Db.cerita.tetap:
		if berlaku(s, t.flag):
			out.append([t.ikon, t.teks, 0])
	var l: Dictionary = s.lapor.get("cerita", {})
	for k in l:
		var kali := float(l[k][0])
		if s.day > int(l[k][1]) or is_equal_approx(kali, 1.0):
			continue
		var p := roundi(absf(kali - 1.0) * 100.0)
		match k:
			"harga": out.append(["pasar", Db.t("Harga tandan turun %d%% sesudah perang harga") % p if kali < 1.0 else Db.t("Harga tandan naik %d%%") % p, int(l[k][1])])
			"rusak": out.append(["jalan", Db.t("Jalan lebih jarang berlubang"), int(l[k][1])])
			"rawat": out.append(["kesehatan", Db.t("Korban kecelakaan pulang lebih cepat dari rumah sakit"), int(l[k][1])])
	return out


## Tambahan untuk acara ini dari sebuah misi, paling lama sepuluh hari lalu dan hanya untuk satu kali acara. "" kalau tidak ada.
static func bekal(s: GameState, acara: String) -> String:
	var e: Array = s.acara.get("bekal", {}).get(acara, [])
	return e[0] if not e.is_empty() and s.day - int(e[1]) <= 10 and (e.size() < 3 or int(e[2]) == s.day) else ""


# ---------------------------------------------------------------- orang dan benda di dunia
## Tempat orang ini menunggu untuk sebuah cerita, seperti Siaga.panggil. [] kalau tidak ada urusan.
static func panggil(s: GameState, orang: String) -> Array:
	for id in s.cerita:
		if s.cerita[id].st != "aktif":
			continue
		var l := langkah(s, id)
		if l.is_empty() or not waktunya(s, l, float(l.get("dini", 0.8))):
			continue
		if l.has("di") and l.get("orang", "") == orang:
			return _janji(l.di)
		for h in l.get("hadir", []):
			if h[0] == orang:
				return _janji(h.slice(1))
	if Tugas.dari(s, "cerita") != "" and s.hour >= 5.0 and s.hour < 22.5:
		for l in s.tugas.langkah.slice(int(s.tugas.i)):
			if l.get("orang", "") == orang and l.has("janji"):
				return _janji(l.janji)
			for h in l.get("hadir", []):
				if h[0] == orang:
					return _janji(h.slice(1))
	return []


## [x, y, pandang x, pandang y, kegiatan, tinggi panggungnya]
static func _janji(q: Array) -> Array:
	return ["janji:%d,%d:%d,%d%s" % [int(q[0]), int(q[1]), int(q[2]), int(q[3]), ":t%d" % int(q[5]) if q.size() > 5 else ""], q[4] if q.size() > 4 else ""]


## Tanda di atas kepala setiap orang yang punya urusan: {orang: "seru" | "tanya"}.
static func tanda(s: GameState) -> Dictionary:
	var out := {}
	for id in tersedia(s):
		if def(id).jenis != "harian":
			out[def(id).tokoh] = "tanya"
	for id in aktif(s):
		var l := langkah(s, id)
		if l.get("k", "") == "bicara":
			out[l.orang] = "seru"
	return out


## Benda selama sebuah langkah, dan bekas yang menetap sesudah cerita tertentu tuntas.
static func benda(s: GameState) -> Array:
	var out := []
	for id in aktif(s):
		_benda(out, "cr_%s_" % id, langkah(s, id).get("benda", []))
	for i in Db.cerita.bekas.size():
		var b: Dictionary = Db.cerita.bekas[i]
		if not berlaku(s, b.flag, int(b.get("sampai", 99999))) or b.has("tanpa") and berlaku(s, b.tanpa):
			continue
		var l: Array = b.get("benda", [])
		for t in b.get("tumbuh", []):                      # [umur hari, gambar, [lebar, tinggi padat]]: bibit yang membesar
			if s.day - int(s.flags[b.flag]) >= int(t[0]):
				l = b.get("benda", []) + b.titik.map(func(p): return [t[1], p[0], p[1]] + t.slice(2))
		_benda(out, "ck_%d_" % i, l)
	return out


static func _benda(out: Array, awalan: String, l: Array) -> void:
	for i in l.size():
		var b: Array = l[i]
		out.append({"id": awalan + str(i), "gbr": b[0], "at": Vector2(b[1], b[2]), "padat": Vector2(b[3][0], b[3][1]) if b.size() > 3 else Vector2.ZERO, "geser": float(b[4]) if b.size() > 4 else 0.0})


# ---------------------------------------------------------------- papan misi
static func _teks(l: Dictionary) -> String:
	return l.teks + (" " + Db.t("(pukul %s sampai %s)") % [Fmt.clock(l.jam[0]), Fmt.clock(l.jam[1])] if l.has("jam") else "")


## Isi untuk Lacak: {judul, ikon, papan, tuju}.
static func pelacak(s: GameState, id: String) -> Dictionary:
	var d := def(id)
	var l := langkah(s, id)
	var papan := []
	for k in s.cerita[id].jejak:
		if d.langkah.has(k) and d.langkah[k].has("teks"):
			papan = [[d.langkah[k].teks, true]]              # cukup yang terakhir
	papan.append([_teks(l), false])
	var tuju: String = l.get("tuju", "")
	if tuju == "" and l.k == "bicara":
		tuju = "@%d,%d" % [int(l.di[0]), int(l.di[1])] if l.has("di") else "orang:" + l.orang
	elif tuju == "" and l.k == "tugas":
		var a: Dictionary = l.langkah[0]
		if a.get("orang", "") != "": tuju = "orang:" + a.orang
		elif a.get("di") is String and not Db.map.area.has(a.di): tuju = a.di
	return {"judul": d.judul, "ikon": d.ikon, "papan": papan, "tuju": tuju}


## Kalimat orang ini tentang cerita yang sudah lewat. Yang masih baru didahulukan oleh pemanggilnya.
static func kenangan(s: GameState, orang: String, umur := 9999) -> Array:
	var out := []
	for id in s.cerita:
		var c: Dictionary = s.cerita[id]
		if int(c.get("kali", 0)) > 0 and c.get("akhir", "") != "" and s.day - int(c.hari) <= umur and def(id).get("jenis", "harian") != "harian":
			out.append_array(penutup(id, c.akhir).get("kenang", {}).get(orang, []))
	return out


# ---------------------------------------------------------------- simpanan
static func sah(id: String, c: Variant) -> bool:
	if not c is Dictionary or def(id).is_empty() or not c.get("st", "") in ["aktif", "selesai"]:
		return false
	for k in ["v", "pilih", "jejak", "kumpul"]:
		if not c.has(k):
			return false
	return c.st == "selesai" or def(id).langkah.has(c.get("l", ""))
