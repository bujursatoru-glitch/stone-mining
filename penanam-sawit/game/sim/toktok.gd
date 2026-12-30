class_name Toktok
extends RefCounted
## TokTok, aplikasi video pendek rekaan. Warga mengunggah menurut jam, cuaca, harga, kejadian, dan ulah pemain; pemain bisa menonton, menyukai,
## berkomentar, membagikan, mengikuti, dan mengunggah sendiri. Semuanya luring dan dibuat dari gambar permainan. Isinya di data/toktok.json.
##
## `s.toktok` = {b: [unggahan], n: nomor terakhir, suka: [nomor], lihat: [nomor], ikut: [akun], pengikut, kabar: [pemberitahuan], tonggak, kolab: {id, h}, usai: [kerja sama], lalu: {video: hari}}
##   unggahan warga  {i, o: orang, v: id video, h, j, m: basah, p: puncak penonton, a: {isian}, k: [komentar tambahan]}
##   unggahan pemain {i, o: "@", y: jenis, g: gerak, l: latar, r: setelan, w: warna, x: aksesori, f: saringan, mu: musik, t: tulisan, d: berkas foto, h, j, m, p, q: [komentar yang akan datang], k: [komentar]}
##   komentar        [siapa, rujukan]; rujukan "v:2" komentar video, "j:makan:1" jenis, "k:akrab:0" watak, "t:prabowo:1" setelan, "b:puji:2" balasan, "=ketikan sendiri"
##   pemberitahuan   {k: macam, a: [siapa atau teks], i: unggahan, h, j, b: sudah dibaca}

const MAKS := 46
const MAKS_KABAR := 40
const PEMAIN := "@"
const LATAR_TEMPAT := {"kafe": "kafe", "warung": "warung", "kopdes": "kopdes", "dapur_mbg": "mbg", "laundry": "laundry", "bengkel": "bengkel", "los_desa": "pasar", "pasar_los": "pasar", "toko": "toko", "lapak": "timbang", "pembibitan": "bibit", "puskesmas": "medis", "rumah_sakit": "medis",
	"sma_gerbang": "sekolah", "smp_gerbang": "sekolah", "sd_gerbang": "sekolah", "panggung": "lapangan", "kandang": "kandang", "rumah": "kamar", "vila_iky": "bukit", "gerbang_pantai": "pantai"}
const LATAR_WILAYAH := [["Pantai", "pantai"], ["Mercusuar", "pantai"], ["Teluk", "pantai"], ["Bukit", "bukit"], ["Hutan", "hutan"], ["Persawahan", "sawah"], ["Pasar", "pasar"], ["Lapangan", "lapangan"], ["Taman", "lapangan"], ["Alun", "lapangan"], ["Sungai", "sungai"], ["Pelabuhan", "sungai"], ["Nelayan", "sungai"],
	["Kebun", "kebun"], ["Perkebunan", "kebun"], ["Pekarangan", "kebun"], ["Lahan", "kebun"], ["Kota", "kota"], ["Kawasan", "kota"], ["Terminal", "kota"], ["Pabrik", "kota"], ["Tambang", "kota"], ["Ladang", "kota"]]


static func siap(s: GameState) -> Dictionary:
	if s.toktok.is_empty():
		s.toktok = {"b": [], "n": 0, "suka": [], "lihat": [], "ikut": ["bang_dito", "kak_sela"], "pengikut": 0.0, "kabar": [], "tonggak": 0, "kolab": {}, "usai": [], "lalu": {}}
		for x in [[1, 19.0], [1, 16.7], [1, 12.4], [1, 8.0], [2, 18.2], [2, 13.0], [2, 9.5]]:      # beranda tidak pernah kosong saat pertama dibuka
			_warga_unggah(s, _pilih(s, s.day - x[0], x[1], true), s.day - x[0], x[1])
	return s.toktok


static func rapikan(s: GameState) -> void:
	var d := s.toktok
	if d.is_empty(): return
	if not (d.get("b") is Array and d.get("suka") is Array and d.get("ikut") is Array and d.get("kabar") is Array and d.get("lalu") is Dictionary and d.get("usai") is Array):
		s.toktok = {}
		return
	d["n"] = int(d.get("n", 0))
	d["pengikut"] = maxf(0.0, float(d.get("pengikut", 0.0)))
	d["tonggak"] = clampi(int(d.get("tonggak", 0)), 0, Db.toktok.tonggak.size())
	d["lihat"] = d.get("lihat", []) if d.get("lihat") is Array else []
	d["kolab"] = d.get("kolab", {}) if d.get("kolab") is Dictionary and (d.get("kolab", {}).is_empty() or not _kolab(str(d.kolab.get("id", ""))).is_empty()) else {}
	for k in ["suka", "lihat"]: d[k] = d[k].map(func(x): return int(x))
	d.ikut = d.ikut.filter(func(x): return x is String and not Db.orang(x).is_empty())
	d.b = d.b.filter(func(p): return p is Dictionary and p.has("i") and p.has("h") and p.has("j") and p.get("k") is Array and (p.get("o") == PEMAIN and not jenis(str(p.get("y", ""))).is_empty() and Db.toktok.latar.has(p.get("l", "")) or not video(str(p.get("v", ""))).is_empty() and not Db.orang(str(p.get("o", ""))).is_empty()))
	for p in d.b:
		p.i = int(p.i)
		p.h = int(p.h)
	d.kabar = d.kabar.filter(func(k): return k is Dictionary and Db.toktok.kabar.has(k.get("k", "")) and k.get("a") is Array)


# ---------------------------------------------------------------- isi data
static func _cari(l: Array, id: String) -> Dictionary:
	for x in l:
		if x.id == id: return x
	return {}


static func video(id: String) -> Dictionary:
	return _cari(Db.toktok.video, id)


static func jenis(id: String) -> Dictionary:
	return _cari(Db.toktok.jenis, id)


static func _kolab(id: String) -> Dictionary:
	return _cari(Db.toktok.kolab, id)


static func akun(s: GameState, o: String) -> String:
	if o == PEMAIN:
		return "@" + _polos(s.player_name) + ".petani"
	return Db.toktok.akun[o][0] if Db.toktok.akun.has(o) else "@" + _polos(Db.orang(o).get("nama", o))


static func _polos(t: String) -> String:
	var out := ""
	for c in t.to_lower():
		if c >= "a" and c <= "z" or c >= "0" and c <= "9": out += c
	return out if out != "" else "petani"


static func nama(s: GameState, o: String) -> String:
	return s.player_name if o == PEMAIN else Db.orang(o).get("nama", o)


static func tentang(s: GameState, o: String) -> String:
	if o == PEMAIN: return "%s. %s." % [Setelan.def(Setelan.kini(s)).nama, Karier.now(s).nama]
	return Db.toktok.akun[o][1] if Db.toktok.akun.has(o) else NpcLogic.sebutan(Db.orang(o))


static func pengikut(s: GameState, o: String) -> int:
	if o == PEMAIN: return int(siap(s).pengikut)
	var dasar: int = int(Db.toktok.akun[o][2]) if Db.toktok.akun.has(o) else 40 + absi((o + "ikut").hash()) % 260
	return dasar + int(s.day * dasar * 0.002) + (1 if diikuti(s, o) else 0)


static func diikuti(s: GameState, o: String) -> bool:
	return o in siap(s).ikut


# ---------------------------------------------------------------- waktu
static func umur(s: GameState, p: Dictionary) -> float:
	return maxf(0.0, (s.day - int(p.h)) * 24.0 + s.hour - float(p.j))


static func umur_teks(s: GameState, p: Dictionary) -> String:
	var u := umur(s, p)
	return Db.t("baru saja") if u < 0.6 else (Db.t("%d jam lalu") % int(ceil(u)) if u < 24.0 else Db.t("%d hari lalu") % int(u / 24.0))


# ---------------------------------------------------------------- warga mengunggah
static func _cocok(s: GameState, v: Dictionary, jam_: float) -> bool:
	var q: Dictionary = v.get("syarat", {})
	for k in q:
		match k:
			"jam":
				if jam_ < q.jam[0] or jam_ > q.jam[1]: return false
			"basah":
				if not WeatherLogic.is_wet(s.weather): return false
			"musim":
				if Musim.id(s) != q.musim: return false
			"harga":
				var i := Economy.price_index(s)
				if q.harga == "naik" and i < 1.09 or q.harga == "turun" and i > 0.91: return false
			"kejadian":
				if not s.kejadian.any(func(x): return x.jenis == q.kejadian and Kejadian.umum(x) and not x.has("usai")): return false
			"acara":
				if _acara(s) == "": return false
			"panen":
				if int(s.dunia.get("tt_panen", -9)) < s.day - 1: return false
			"mutasi":
				if int(s.dunia.get("tt_mutasi", -9)) < s.day - 1: return false
			"tokoh":
				if not Setelan.tokoh(Setelan.kini(s)): return false
			"kepleset":
				if int(s.dunia.get("tt_kepleset", -9)) < s.day - 1: return false
	if not q.has("basah") and not v.get("latar", "") in ["kamar"] and WeatherLogic.is_wet(s.weather) and not q.has("kejadian"): return absi(hash([v.id, s.day])) % 3 == 0
	return true


static func _acara(s: GameState) -> String:
	for e in Acara.mendatang(s, 1):
		if int(e[0]) == s.day: return e[1].nama
	return ""


## Video yang pantas diunggah sekarang: yang sedang terjadi didahulukan, yang baru saja muncul tidak diulang.
static func _pilih(s: GameState, h: int, j: float, awal := false) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.seed_value, h, int(j * 10.0), "tt"])
	var l := []
	var jumlah := 0.0
	for v in Db.toktok.video:
		var q: Dictionary = v.get("syarat", {})
		if awal and not q.is_empty() or int(s.toktok.lalu.get(v.id, -99)) > h - (5 if not q.is_empty() else 13) or not _cocok(s, v, j): continue
		var oleh: Array = v.oleh.filter(func(o): return awal or not Batin.emosi(s, o) in ["sedih", "marah"] and not Cerita.berlaku(s, o + "_tahan", 2) and not Batin.sakit(s, o))
		if oleh.is_empty(): continue
		var o: String = oleh[rng.randi() % oleh.size()]
		var w := (6.0 if not q.is_empty() else 1.0) * (1.6 if o in s.toktok.ikut else 1.0) * float(v.suka)
		l.append([w, v.id, o])
		jumlah += w
	var u := rng.randf() * jumlah
	for x in l:
		u -= x[0]
		if u <= 0.0: return [x[1], x[2]]
	return []


static func _warga_unggah(s: GameState, x: Array, h: int, j: float) -> Dictionary:
	if x.is_empty(): return {}
	var v := video(x[0])
	var t := s.toktok
	t.n += 1
	var p := {"i": t.n, "o": x[1], "v": x[0], "h": h, "j": snappedf(j, 0.01), "m": v.get("syarat", {}).has("basah") or WeatherLogic.is_wet(s.weather) and v.latar != "kamar" and h == s.day, "p": 0.0, "a": {}, "k": []}
	p.p = snappedf((60.0 + pengikut(s, x[1]) * 0.55) * float(v.suka) * (0.7 + 0.6 * (absi(hash([s.seed_value, t.n])) % 100) / 100.0), 0.1)
	if v.teks.contains("{acara}"): p.a["acara"] = _acara(s)
	if v.aktor.any(func(a): return a.g == "pemain"): p.a["pemain"] = [Setelan.kini(s), s.warna]
	if v.teks.contains("{tokoh}"): p.a["tokoh"] = Setelan.kini(s)
	t.b.append(p)
	t.lalu[x[0]] = h
	_rampingkan(t)
	return p


## Yang paling lama dibuang. Unggahan pemain bertahan lebih lama, tetapi beranda selalu menyisakan tempat untuk warga.
static func _rampingkan(t: Dictionary) -> void:
	while t.b.size() > MAKS:
		var milikku: int = t.b.filter(func(p): return p.o == PEMAIN).size()
		for i in t.b.size():
			if (t.b[i].o == PEMAIN) == (milikku > MAKS / 2):
				t.b.remove_at(i)
				break


static func _isi(s: GameState, p: Dictionary, teks: String) -> String:
	var a: Dictionary = p.get("a", {})
	return teks.replace("{pemain}", s.player_name).replace("{acara}", Db.t(str(a.get("acara", "")))).replace("{tokoh}", _nama_tokoh(str(a.get("tokoh", ""))))


static func _nama_tokoh(id: String) -> String:
	var d := Setelan.def(id)
	return d.kunci[0].capitalize() if d.has("tokoh") else ""


static func teks(s: GameState, p: Dictionary) -> String:
	return p.t if p.o == PEMAIN else _isi(s, p, video(p.v).teks)


static func musik(s: GameState, p: Dictionary) -> String:
	return Db.toktok.musik[clampi(int(p.mu), 0, Db.toktok.musik.size() - 1)][0] if p.o == PEMAIN else video(p.v).musik


# ---------------------------------------------------------------- angka
static func tonton(s: GameState, p: Dictionary) -> int:
	return int(float(p.p) * (1.0 - exp(-umur(s, p) / 8.0))) + (1 if int(p.i) in s.toktok.lihat else 0)


static func jumlah_suka(s: GameState, p: Dictionary) -> int:
	var r := 0.09 + 0.12 * (absi(hash([int(p.i), "r"])) % 100) / 100.0
	return int(tonton(s, p) * r) + (1 if int(p.i) in s.toktok.suka else 0)


static func angka(n: int) -> String:
	if n < 1000: return str(n)
	var t := "%.1f" % (n / 1000.0)
	return (t if Fmt.en else t.replace(".", ",")).trim_suffix(",0").trim_suffix(".0") + (Db.t("rb") if not Fmt.en else "K")


# ---------------------------------------------------------------- beranda
## Untukmu: yang belum ditonton lebih dulu, lalu yang hangat, yang diikuti, dan yang akrab.
static func beranda(s: GameState, hanya_ikut := false) -> Array:
	var t := siap(s)
	var l: Array = t.b.filter(func(p): return umur(s, p) >= 0.0 and (not hanya_ikut or p.o == PEMAIN or p.o in t.ikut))
	var nilai := {}
	for p in l:
		var o: String = p.o
		nilai[p.i] = (0.0 if p.i in t.lihat else 60.0) - umur(s, p) * 0.8 + (12.0 if o in t.ikut else 0.0) + (0.0 if o == PEMAIN else Hubungan.teman(s, o) * 0.12 + (14.0 if video(p.v).has("syarat") else 0.0)) + absi(hash([p.i, s.day])) % 9
	l.sort_custom(func(a, b): return nilai[a.i] > nilai[b.i])
	return l


static func milik(s: GameState, o: String) -> Array:
	var l: Array = siap(s).b.filter(func(p): return p.o == o)
	l.reverse()
	return l


static func unggahan(s: GameState, i: int) -> Dictionary:
	for p in siap(s).b:
		if p.i == i: return p
	return {}


static func ditonton(s: GameState, p: Dictionary) -> void:
	var t := siap(s)
	if not p.i in t.lihat:
		t.lihat.append(p.i)
		if t.lihat.size() > 120: t.lihat.pop_front()
		s.bump("tt_tonton")


# ---------------------------------------------------------------- komentar
static func teks_komen(s: GameState, p: Dictionary, r: String) -> String:
	if r.begins_with("="): return r.substr(1)
	var a := r.split(":")
	var l: Array = []
	match a[0]:
		"v": l = video(p.get("v", "")).get("komen", [])
		"j": l = jenis(a[1]).get("komen", [])
		"k": l = Db.toktok.komentar.get(a[1], [])
		"b": l = Db.toktok.balas.get(a[1], [])
		"t": l = Setelan.def(a[1]).get("gaya", {}).get("tanggap", [])
		"m": l = Setelan.def(a[1]).get("mirip", [])
	return "" if l.is_empty() else _isi(s, p, l[int(a[-1]) % l.size()])


## Semua komentar yang sudah terlihat: [[siapa, teks], ...]. Milik warga tersusun dari nomor unggahannya sehingga selalu sama.
static func komentar(s: GameState, p: Dictionary) -> Array:
	var out := []
	if p.o != PEMAIN:
		var orang := _penonton(s, p, 7)
		var n: int = video(p.v).komen.size()
		var tampak := 1 + int(umur(s, p) * 0.8)
		for i in mini(orang.size(), mini(tampak, n + 2)):
			out.append([orang[i], teks_komen(s, p, "v:%d" % i if i < n else "k:%s:%d" % [_watak(s, orang[i]), absi(hash([p.i, i])) % 7])])
	for k in p.k: out.append([k[0], teks_komen(s, p, k[1])])
	return out


static func _watak(s: GameState, id: String) -> String:
	var g := NpcLogic.gaya(Db.orang(id))
	if g == "kreator": return "kreator"
	if Batin.umur(id) >= 60: return "lansia"
	if Batin.emosi(s, id) in ["marah", "kesal"] and Hubungan.teman(s, id) < 25.0: return "kesal"
	if g == "ibu": return "ibu"
	if Hubungan.teman(s, id) >= 40.0: return "akrab"
	return "usil" if Batin.sifat(id, "usil") > 0.5 else "umum"


## Warga berponsel yang ikut menonton unggahan ini, selalu sama untuk unggahan yang sama.
static func _penonton(s: GameState, p: Dictionary, n: int) -> Array:
	var l := []
	for d in Db.npcs + Db.folk.orang:
		if d.id != p.o and Hp.berponsel(d.id): l.append([absi(hash([d.id, int(p.i), "lihat"])) % 1000 - (Hubungan.teman(s, d.id) * 6.0 if p.o == PEMAIN else 0.0), d.id])
	l.sort_custom(func(a, b): return a[0] < b[0])
	return l.slice(0, n).map(func(x): return x[1])


## Pemain menulis komentar. Pemilik video membalas menurut nadanya, dan perasaannya sungguh terpengaruh.
static func tulis_komentar(sim: Sim, p: Dictionary, t: String) -> String:
	var s := sim.s
	t = t.strip_edges().left(90)
	if t == "": return Db.t("Tulis dulu komentarnya")
	if p.k.filter(func(k): return k[0] == PEMAIN).size() >= 5: return Db.t("Komentarmu di video ini sudah banyak. Beri giliran yang lain.")
	p.k.append([PEMAIN, "=" + t])
	s.bump("tt_komen")
	var o: String = p.o
	if o != PEMAIN:
		var n := Paham.nada(t)
		p.k.append([o, "b:%s:%d" % [n, absi(hash([p.i, p.k.size(), s.seed_value])) % 30]])
		var pertama := not Layanan.sudah(s, "tt_k_" + o)
		match n:
			"kasar":
				Hubungan.tambah(s, o, -3.0, -1.5)
				Batin.rasa(s, o, "tersinggung" if Batin.sifat(o, "marah") > 0.45 else "sedih", 0.6)
				Batin.ingat(s, o, "ganggu", "", 0.5)
			"puji", "lucu":
				if pertama:
					Hubungan.tambah(s, o, 1.4, 0.3)
					Batin.rasa(s, o, "senang" if n == "puji" else "tertawa", 0.4)
			_:
				if pertama: Hubungan.tambah(s, o, 0.7, 0.2)
		Layanan.tandai(s, "tt_k_" + o)
		_kabari(s, "balas", [o, p.k[-1][1]], p.i, true)
	sim.after()
	return ""


static func suka(sim: Sim, p: Dictionary) -> bool:
	var s := sim.s
	var t := siap(s)
	if p.i in t.suka:
		t.suka.erase(p.i)
		return false
	t.suka.append(p.i)
	if t.suka.size() > 200: t.suka.pop_front()
	s.bump("tt_suka")
	if p.o != PEMAIN and not Layanan.sudah(s, "tt_s_" + p.o):
		Layanan.tandai(s, "tt_s_" + p.o)
		Hubungan.tambah(s, p.o, 0.5, 0.0)
	return true


static func ikuti(s: GameState, o: String) -> bool:
	var t := siap(s)
	if o in t.ikut:
		t.ikut.erase(o)
		return false
	t.ikut.append(o)
	if not s.dunia.has("tt_ikut_" + o):
		s.dunia["tt_ikut_" + o] = s.day
		Hubungan.tambah(s, o, 1.0, 0.3)
	return true


## Teruskan video ke seorang kenalan. Sekali sehari per orang ia membalas dan menjadi lebih akrab.
static func bagikan(sim: Sim, p: Dictionary, ke: String) -> String:
	var s := sim.s
	if not Hp.punya(s, ke): return Db.t("Nomornya belum tersimpan")
	if Layanan.sudah(s, "tt_b_" + ke): return Db.t("%s sudah kamu kirimi hari ini") % Db.orang(ke).nama
	Layanan.tandai(s, "tt_b_" + ke)
	Hubungan.tambah(s, ke, 0.8, 0.0)
	if Batin.butuh(s, ke) == "bosan" or Batin.emosi(s, ke) == "sedih": Batin.rasa(s, ke, "tertawa", 0.4)
	if p.o == PEMAIN: siap(s).pengikut = float(s.toktok.pengikut) + 0.6
	Hp.kirim(s, ke, "terima_video", [], 0.4)
	s.bump("tt_bagi")
	sim.after()
	return ""


# ---------------------------------------------------------------- pemberitahuan
static func _kabari(s: GameState, k: String, a: Array, i := 0, dibaca := false) -> void:
	siap(s).kabar.append({"k": k, "a": a, "i": i, "h": s.day, "j": snappedf(s.hour, 0.01), "b": dibaca})
	while s.toktok.kabar.size() > MAKS_KABAR: s.toktok.kabar.pop_front()


static func kabar_teks(s: GameState, x: Dictionary) -> String:
	var p := unggahan(s, int(x.i))
	match x.k:
		"komen", "balas": return (Db.toktok.kabar[x.k] as String).format([nama(s, x.a[0]), teks_komen(s, p, x.a[1])])
		"tonggak":
			var m: Dictionary = Db.toktok.tonggak[clampi(int(x.a[0]), 0, Db.toktok.tonggak.size() - 1)]
			return "%s. %s" % [m.judul, m.teks]
		"ramai": return (Db.toktok.kabar.ramai as String).format([teks(s, p).left(32) if not p.is_empty() else ""])
	return (Db.toktok.kabar[x.k] as String).format([nama(s, x.a[0])])


static func belum(s: GameState) -> int:
	return s.toktok.get("kabar", []).filter(func(x): return not x.b).size()


static func baca_kabar(s: GameState) -> void:
	for x in siap(s).kabar: x.b = true


# ---------------------------------------------------------------- pemain mengunggah
static func latar(s: GameState) -> String:
	var dekat := ""
	var j := 230.0
	for id in LATAR_TEMPAT:
		var q := Tempat.titik(id)
		if q != Vector2.ZERO and q.distance_to(s.player_pos) < j:
			j = q.distance_to(s.player_pos)
			dekat = LATAR_TEMPAT[id]
	if dekat != "": return dekat
	for w in Db.map.wilayah:
		if Rect2(w.rect[0], w.rect[1], w.rect[2], w.rect[3]).has_point(s.player_pos):
			for x in LATAR_WILAYAH:
				if (w.get("kode", w.nama) as String).contains(x[0]): return x[1]
			return {"hutan": "hutan", "kebun": "kebun", "kota": "kota"}.get(w.get("suasana", ""), "jalan")
	return "jalan"


## Kembali "" kalau jenis unggahan ini bisa dibuat sekarang, selain itu alasannya.
static func syarat(s: GameState, y: String) -> String:
	match jenis(y).get("syarat", ""):
		"senja":
			if s.hour < 16.4 or s.hour > 18.9 or WeatherLogic.is_wet(s.weather): return Db.t("Tunggu sore yang cerah, pukul 16.30 sampai 18.50")
		"hujan":
			if not WeatherLogic.is_wet(s.weather): return Db.t("Hanya bisa waktu hujan")
		"foto":
			if Hp.siap(s).g.is_empty(): return Db.t("Album masih kosong")
	return ""


static func hari_ini(s: GameState) -> int:
	return siap(s).b.filter(func(p): return p.o == PEMAIN and p.h == s.day).size()


## Perkiraan daya tarik unggahan: tempat yang cocok, cahaya, setelan, saringan, dan jangan itu-itu saja. Kembali [nilai, [alasan, ...]].
static func daya(s: GameState, u: Dictionary) -> Array:
	var y := jenis(u.y)
	var n := float(y.dasar)
	var kata := []
	if u.l in y.cocok:
		n *= 1.35
		kata.append([true, Db.t("Tempatnya cocok")])
	elif not y.cocok.is_empty():
		n *= 0.85
		kata.append([false, Db.t("Tempatnya kurang cocok")])
	if s.hour >= 16.3 and s.hour <= 18.6 and not WeatherLogic.is_wet(s.weather) or s.hour >= 6.0 and s.hour <= 7.6:
		n *= 1.2
		kata.append([true, Db.t("Cahayanya bagus")])
	elif (s.hour < 5.4 or s.hour > 19.2) and not u.l in ["kafe", "kamar", "kota"]:
		n *= 0.75
		kata.append([false, Db.t("Terlalu gelap")])
	if Setelan.tokoh(u.r):
		var pernah: bool = siap(s).b.any(func(p): return p.o == PEMAIN and p.r == u.r)
		n *= 1.15 if pernah else 1.6
		kata.append([true, Db.t("Setelanmu bikin orang menengok dua kali")])
	elif u.r != "petani": n *= 1.08
	if not (u.x as Dictionary).is_empty(): n *= 1.05
	if y.id == "gaya" and u.g == "khas": n *= 1.15
	if u.f != "asli": n *= 1.04
	n *= float(Db.toktok.musik[int(u.mu)][1])
	if (u.t as String).length() >= 12: n *= 1.06
	var sama: int = milik(s, PEMAIN).slice(0, 5).filter(func(p): return p.y == u.y and p.l == u.l).size()
	if sama > 0:
		n *= pow(0.72, sama)
		kata.append([false, Db.t("Sudah sering kamu unggah yang seperti ini")])
	var tadi := hari_ini(s)
	if tadi >= 3:
		n *= pow(0.6, tadi - 2)
		kata.append([false, Db.t("Hari ini kamu sudah banyak mengunggah")])
	if Hp.sinyal(s) <= 1:
		n *= 0.8
		kata.append([false, Db.t("Sinyalnya lemah")])
	if Badan.noda(s) > 0.6 and y.id != "kerja" and y.id != "hujan":
		n *= 0.92
		kata.append([false, Db.t("Bajumu belepotan")])
	return [n, kata]


## Draf dengan isian yang masuk akal untuk keadaan sekarang.
static func draf(s: GameState, y: String) -> Dictionary:
	var d := jenis(y)
	return {"o": PEMAIN, "i": 0, "y": y, "g": d.gerak if d.gerak != "" else ("khas" if Setelan.def(Setelan.kini(s)).has("gaya") else "joget"), "l": latar(s), "r": Setelan.kini(s), "w": s.warna, "x": Setelan.isi(s).aks.duplicate(), "f": "asli", "mu": 0, "t": d.teks[(s.day + siap(s).n) % d.teks.size()], "d": "", "m": WeatherLogic.is_wet(s.weather) and latar(s) != "kamar", "h": s.day, "j": s.hour}


static func unggah(sim: Sim, u: Dictionary) -> Dictionary:
	var s := sim.s
	var why := syarat(s, u.y)
	if why == "" and hari_ini(s) >= 6: why = Db.t("Enam unggahan sehari sudah cukup. Istirahatkan jempolmu.")
	if why == "" and jenis(u.y).get("syarat", "") == "foto" and u.d == "": why = Db.t("Pilih fotonya dulu")
	if why != "": return {"ok": false, "pesan": why}
	var t := siap(s)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.seed_value, s.day, t.n, "unggah"])
	var n: float = daya(s, u)[0]
	var untung := rng.randf_range(0.6, 1.5)
	var viral := rng.randf() < 0.05 + 0.05 * clampf(n - 1.0, 0.0, 1.5)
	if viral: untung *= 4.5
	t.n += 1
	var p := u.duplicate(true)
	p.merge({"i": t.n, "o": PEMAIN, "h": s.day, "j": snappedf(s.hour, 0.01), "p": snappedf((26.0 + float(t.pengikut) * 0.8) * n * untung, 0.1), "k": [], "q": [], "v": ""}, true)
	p.t = (u.t as String).strip_edges().left(120)
	var orang := _penonton(s, p, 3 + int(clampf(n * 2.0, 0.0, 4.0)))
	var kapan := s.day * 24.0 + s.hour
	for i in orang.size():
		var r := "j:%s:%d" % [u.y, rng.randi() % 9]
		if Setelan.tokoh(u.r) and rng.randf() < 0.45: r = "%s:%s:%d" % ["t" if u.y == "gaya" and u.g == "khas" else "m", u.r, rng.randi() % 9]
		elif rng.randf() < 0.45: r = "k:%s:%d" % [_watak(s, orang[i]), rng.randi() % 9]
		if p.q.any(func(q): return q[3] == r): r = "k:umum:%d" % i
		kapan += rng.randf_range(0.2, 2.6)
		p.q.append([int(kapan / 24.0), snappedf(fmod(kapan, 24.0), 0.01), orang[i], r])
	t.b.append(p)
	_rampingkan(t)
	s.bump("tt_unggah")
	sim.gain_xp(6)
	var bayar := _penuhi(sim, p)
	sim.after()
	return {"ok": true, "p": p, "viral": viral, "kolab": bayar}


static func hapus(s: GameState, p: Dictionary) -> void:
	siap(s).b.erase(p)


# ---------------------------------------------------------------- kerja sama
static func kolab(s: GameState) -> Dictionary:
	return _kolab(str(siap(s).kolab.get("id", "")))


static func _penuhi(sim: Sim, p: Dictionary) -> Dictionary:
	var s := sim.s
	var k := kolab(s)
	if k.is_empty() or not s.toktok.kolab.get("mau", false) or p.y != k.jenis or p.l != k.latar: return {}
	s.toktok.kolab = {}
	s.toktok.usai.append(k.id)
	Economy.earn(s, int(k.bayar), "Kerja sampingan")
	Hubungan.tambah(s, k.dari, 4.0, 3.0)
	return k


static func jawab_kolab(s: GameState, mau: bool) -> void:
	if mau: siap(s).kolab["mau"] = true
	else:
		s.dunia["tt_kolab"] = s.day
		s.toktok.kolab = {}


# ---------------------------------------------------------------- setiap jam
## Dipanggil sekali sejam: warga mengunggah, komentar masuk, pengikut bertambah.
static func jam(sim: Sim) -> void:
	var s := sim.s
	if s.toktok.is_empty(): siap(s)
	var t := s.toktok
	var kini := s.day * 24.0 + s.hour
	var baru := []
	for p in t.b:
		if p.o != PEMAIN: continue
		for q in p.q.duplicate():
			if int(q[0]) * 24.0 + float(q[1]) <= kini:
				p.q.erase(q)
				p.k.append([q[2], q[3]])
				_kabari(s, "komen", [q[2], q[3]], p.i)
				baru.append(Db.t("%s mengomentari videomu") % nama(s, q[2]))
		var u := umur(s, p)
		if u < 72.0:
			var naik := float(p.p) * (exp(-maxf(0.0, u - 1.0) / 8.0) - exp(-u / 8.0))
			t.pengikut = float(t.pengikut) + naik * 0.022
			if float(p.p) > 300.0 + float(t.pengikut) * 1.6 and u >= 3.0 and not p.has("ramai"):
				p["ramai"] = true
				_kabari(s, "ramai", [], p.i)
				baru.append(Db.t("Videomu sedang ramai!"))
	while int(t.tonggak) < Db.toktok.tonggak.size() and int(t.pengikut) >= int(Db.toktok.tonggak[int(t.tonggak)].n):
		var m: Dictionary = Db.toktok.tonggak[int(t.tonggak)]
		_kabari(s, "tonggak", [int(t.tonggak)])
		t.tonggak = int(t.tonggak) + 1
		sim.gain_xp(int(m.xp))
		if m.has("warga"): Reputasi.add(s, "warga", float(m.warga))
		if m.has("ikut"):
			_kabari(s, "ikut", [m.ikut])
			Hubungan.tambah(s, m.ikut, 2.0, 0.5)
		baru.append(m.judul)
	if t.kolab.is_empty() and s.hour >= 8.0 and s.hour < 18.0 and s.day - int(s.dunia.get("tt_kolab", -9)) >= 2:
		for k in Db.toktok.kolab:
			if not k.id in t.usai and int(t.pengikut) >= int(k.min):
				t.kolab = {"id": k.id, "h": s.day}
				s.dunia["tt_kolab"] = s.day
				_kabari(s, "kolab", [k.dari])
				baru.append(Db.t("%s mengajak kerja sama") % nama(s, k.dari))
				break
	if s.hour >= 6.0 and s.hour < 23.5:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([s.seed_value, s.day, int(s.hour), "jam_tt"])
		var hari_: int = t.b.filter(func(p): return p.o != PEMAIN and p.h == s.day).size()
		if hari_ < 8 and rng.randf() < 0.45:
			_warga_unggah(s, _pilih(s, s.day, s.hour), s.day, s.hour)
	if not baru.is_empty() and not sim._tidur:
		sim.kabar.emit("toast", {"teks": "TokTok: " + baru[-1] + (Db.t(", dan %d kabar lain") % (baru.size() - 1) if baru.size() > 1 else ""), "ikon": "toktok"})


# ---------------------------------------------------------------- di dunia nyata
## Ucapan warga yang menonton unggahan pemain, sekali per unggahan. "" kalau tidak ada.
static func ucapan(s: GameState, id: String) -> String:
	if s.toktok.is_empty() or not Hp.berponsel(id): return ""
	for p in milik(s, PEMAIN):
		var u := umur(s, p)
		if u < 1.0 or u > 60.0 or p.get("sapa", []).has(id): continue
		if absi(hash([id, p.i])) % 100 > 14 + Hubungan.teman(s, id) * 0.5 + minf(30.0, float(p.p) * 0.05): continue
		p["sapa"] = p.get("sapa", []) + [id]
		var w := _watak(s, id)
		var l: Array = Db.toktok.ditonton.filter(func(x): return x[0] == w)
		if l.is_empty(): l = Db.toktok.ditonton.filter(func(x): return x[0] == "umum")
		return (l[absi(hash([p.i, id])) % l.size()][1] as String).format([(jenis(p.y).nama as String).to_lower()])
	return ""


# ---------------------------------------------------------------- adegan
## Susunan gambar sebuah unggahan untuk diputar Tayangan.
static func adegan(s: GameState, p: Dictionary) -> Dictionary:
	if p.o != PEMAIN:
		var v := video(p.v)
		var d := v.duplicate(true)
		d["jam"] = p.j
		d["basah"] = p.m
		d["saring"] = "asli"
		d["setelan"] = {}
		d.tulis = v.tulis.map(func(x): return [x[0], x[1], _isi(s, p, x[2])])
		var rupa: String = Db.orang(p.o).get("sprite", p.o)
		for a in d.aktor:
			if a.g == "@": a.g = rupa
			elif a.g == "pemain":
				var q: Array = p.a.get("pemain", ["petani", 0])
				a.g = q[0] if q[0] == "petani" or Art.muat(q[0]) else "petani"
				a["warna"] = int(q[1])
		return d
	var y := jenis(p.y)
	var r: String = p.r if p.r == "petani" or Art.muat(p.r) else "petani"
	var g: Dictionary = Setelan.def(p.r).get("gaya", {}) if p.g == "khas" else {}
	if p.y == "gaya" and g.is_empty():
		for x in Db.skin.gaya:
			if x.id == p.g: g = x
	var gerak: String = g.get("anim", p.g if p.y != "gaya" else "joget")
	var tulis := [[0.0, 2.6, y.tulis[0]], [4.2, 7.6, g.ujar[int(p.get("i", 1)) % g.ujar.size()] if not g.is_empty() else y.tulis[1]]]
	var d := {"latar": p.l, "lama": 8.0, "jam": p.j, "basah": p.m, "saring": p.f, "tulis": tulis.filter(func(x): return x[2] != ""), "bunyi": [], "foto": p.get("d", ""),
		"aktor": [{"g": r, "warna": int(p.w), "aks": p.x, "k": [[0, 78, 144, "lambai/d"], [1.6, 78, 144, gerak + ("/d" if Art.has("%s/%s/d/0" % [r, gerak]) else "/s")], [7.0, 78, 144, "tawa/d"]]}]}
	match p.y:
		"panen": d.aktor.append({"g": "ikon/tbs_matang", "k": [[3.0, 78, 92, ""], [8, 78, 84, ""]]})
		"kucing": d.aktor.append({"g": "obj/kucing1", "k": [[0, 140, 148, "jalan"], [1.6, 96, 148, "jalan"], [1.7, 96, 148, "duduk"]]})
		"tips": d.aktor.append({"g": "ikon/daun", "k": [[1.6, 104, 110, ""]]})
	if p.y in ["senja"]: d["efek"] = "kilau"
	return d
