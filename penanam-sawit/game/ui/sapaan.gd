class_name Sapaan
extends RefCounted
## Percakapan dengan warga biasa: berkenalan, bertanya kabar, mendengar gosip, mengenal keluarga dan temannya, memberi hadiah, dan berbelanja.

var ui: Antarmuka
var w: World
var sim: Sim
var s: GameState
var id := ""
var n: Warga
var d: Dictionary
var tanya := {}                     ## yang sudah ditanyakan dalam percakapan ini
var _putar := 0


func _init(ui_: Antarmuka, id_: String) -> void:
	ui = ui_
	w = ui.world
	sim = w.sim
	s = sim.s
	id = id_
	n = w.penduduk.per_id[id]
	d = n.def


func mulai() -> void:
	if n.gaya == "tamu":                                     # tamu negara: salam dan pertanyaan saja, tanpa gosip atau hadiah
		var g := Dialog.new(ui, id, [_celoteh()], tugas(ui, id))
		g.raut = "senang"
		ui.open(g)
		return
	var baru := not Hubungan.kenal(s, id)
	var janji := Cerita.menunggu(s, id)
	if janji != "":                                          # ia memang menunggu pemain di sini
		sim.sapa(id)
		sim.after()
		Kisah.buka(ui, janji)
		return
	if Batin.menolak(s, id):
		ditolak(ui, id)
		return
	var buka := Obrolan.pembuka(s, n)
	sim.sapa(id)
	sim.after()
	var kalimat := [buka]
	if baru:
		kalimat.append((Db.t("Aku %s, %s.") if n.anak() or n.gaya == "remaja" else Db.t("Saya %s, %s.")) % [d.nama, _kecil(NpcLogic.sebutan(d))])
	else:
		kalimat[0] += " " + _celoteh()
	var kemarin := Bicara.lanjutan(s, id)                   # yang diceritakan pemain kemarin tidak dilupakan
	if kemarin != "": kalimat.append(kemarin)
	var dari_video := Toktok.ucapan(s, id)
	if dari_video != "": kalimat.push_front(dari_video)
	var mirip: Array = Setelan.def(Setelan.kini(s)).get("mirip", [])
	if not mirip.is_empty() and not Layanan.sudah(s, "mirip_" + id) and (Setelan.tokoh(Setelan.kini(s)) or (s.day + absi(id.hash())) % 3 == 0):
		Layanan.tandai(s, "mirip_" + id)                   # penampilan pemain ikut dikomentari, sekali sehari
		kalimat.push_front(mirip[(s.day + absi(id.hash())) % mirip.size()])
	_tampil(kalimat)


static func _kecil(t: String) -> String:
	if t.length() > 1 and t[1] == t[1].to_upper() and t[1] != t[1].to_lower():       # singkatan seperti SDN tetap besar
		return t
	return t.left(1).to_lower() + t.substr(1)


## Ia sedang kesal kepada pemain. Satu-satunya jalan adalah minta maaf atau menunggu reda.
static func ditolak(ui_: Antarmuka, orang: String) -> void:
	var s_ := Game.sim.s
	var g := Dialog.new(ui_, orang, [Db.batin.tolak[(s_.day + absi(orang.hash())) % Db.batin.tolak.size()]], [[Db.t("Minta maaf"), func():
		var ok := Batin.maaf(s_, orang)
		if ok: Hubungan.catat(s_, orang, "maaf")
		var l: Array = Db.batin.terima_maaf if ok else Db.batin.belum_maaf
		var h := Dialog.new(ui_, orang, [l[s_.day % l.size()]])
		h.raut = "senang" if ok else "marah"
		Sfx.play("hati" if ok else "klik")
		ui_.open(h), "jabat", "Emas"]])
	g.raut = "marah"
	ui_.open(g)


## Raut wajah menurut perasaannya sekarang.
static func raut(s_: GameState, orang: String) -> String:
	match Batin.emosi(s_, orang):
		"senang", "tertawa", "bangga": return "senang"
		"marah", "tersinggung": return "marah"
		"terkejut": return "kaget"
		"": return "senang" if Hubungan.teman(s_, orang) >= 40.0 else "biasa"
	return "cemas"


## Kalimat khas orang ini, bergantian dengan kalimat khas pekerjaannya.
func _celoteh() -> String:
	var baru := Cerita.kenangan(s, id, 6)
	if not baru.is_empty() and _putar < baru.size():         # yang baru saja terjadi dibicarakan lebih dulu
		_putar += 1
		return baru[_putar - 1]
	var hati := Batin.ujar(s, id)
	if hati != "" and _putar == 0:                           # perasaannya sekarang lebih dulu
		_putar += 1
		return hati
	var l: Array = Batin.kenang(s, id) + d.ujar + Cerita.kenangan(s, id) + Db.folk.ujar.get(n.gaya, [])
	_putar += 1
	return l[(s.day + _putar - 1 + absi(id.hash())) % l.size()]


func _tampil(kalimat: Array, wajah := "", tambahan: Array = []) -> void:
	var o := tambahan.duplicate()
	if Dagang.buka(n):
		o.append([Db.t("Lihat dagangan"), _belanja, "pasar", "Emas"])
	o.append_array(_urusan())
	o.append([Db.t("Ngobrol bebas"), func(): ui.open(Ngobrol.new(ui, id)), "pesan", "Emas"])
	if not tanya.has("kabar"):
		o.append([Db.t("Apa kabar?"), _kabar, "senang" if Art.has("ikon/senang") else "bicara"])
	if not tanya.has("gosip"):
		o.append([Db.t("Ada berita apa?"), _gosip, "gosip"])
	if not tanya.has("diri") and Hubungan.kenal(s, id):
		o.append([Db.t("Cerita tentang dirimu"), _diri, "teman"])
	var khas: Dictionary = Setelan.def(Setelan.kini(s)).get("tanya", {})
	if not khas.is_empty() and not tanya.has("khas"):
		o.append([khas.teks, _khas, "bintang"])
	if n.gaya in ["murid_sd", "kecil"] and not tanya.has("goda"):
		o.append([Db.t("Goda sedikit"), _goda, "tawa"])
	if int(s.gifted.get(id, 0)) != s.day and s.bag.items.keys().any(Main.boleh_hadiah):
		o.append([Db.t("Beri hadiah"), _hadiah, "hati"])
	var g := Dialog.new(ui, id, kalimat, o)
	g.raut = wajah if wajah != "" else raut(s, id)
	g.bond = Hubungan.teman(s, id)
	ui.open(g)


## Urusan yang sedang berjalan dengan orang ini. Diisi oleh cerita dan kejadian.
func _urusan() -> Array:
	var o := tugas(ui, id) + urusan(ui, id)
	if tanya.has("kabar") and Hubungan.percaya(s, id) >= 35.0 and Siaga.bisa_dibantu(id, Sosial.lawan(s, id)):
		o.append([Db.t("Boleh saya bantu bicara dengan %s?") % Db.orang(Sosial.lawan(s, id)).nama, _rukun, "jabat", "Emas"])
	for j in Kerja.milik(id):
		if Kerja.tutup(s, j.id) == "":
			o.append([Db.t("Minta kerja: %s") % j.nama, tawaran.bind(ui, j), "kerja", "Emas"])
	return o


## Pemain sedang mencari orang ini untuk satu langkah tugas.
static func tugas(ui_: Antarmuka, orang: String) -> Array:
	var l := Tugas.kini(Game.sim.s)
	return [[l.teks, func(): ui_.world.minta.emit("temui", ""), l.ikon if Art.has("ikon/" + l.ikon) else "bicara", "Emas"]] if l.get("k", "") == "temui" and l.orang == orang else []


## Yang bisa dibicarakan dengan siapa saja, tokoh maupun warga: keterangan saksi dan barang yang tercecer.
static func urusan(ui_: Antarmuka, orang: String) -> Array:
	var si := Game.sim
	var o := Kisah.opsi(ui_, orang)
	if orang == Latihan.MENTOR and Latihan.aktif(si.s):
		var l := Latihan.kini(si.s)
		o.append([Db.t("Sekarang aku harus apa?"), func(): ui_.open(Dialog.new(ui_, orang, [l.kata, Latihan.cara(l, Settings.use_touch(), Settings.key_name)])), "tanya", "Emas"])
	if not Hp.menunggu(si.s, orang).is_empty():
		o.append([Db.t("Kita jadi bertemu, kan?"), func():
			var d := Dialog.new(ui_, orang, [Hp.bertemu(si, orang), Batin.ujar(si.s, orang) if Batin.ujar(si.s, orang) != "" else Db.hp.obrol[si.s.day % Db.hp.obrol.size()]])
			d.raut = "senang"
			Sfx.play("hati")
			ui_.open(d), "jabat", "Emas"])
	if Hp.bisa_minta(si.s, orang):
		o.append([Db.t("Boleh minta nomormu?"), func():
			var r := Hp.minta(si, orang)
			var d := Dialog.new(ui_, orang, [r.teks])
			d.raut = "senang" if r.ok else "biasa"
			ui_.open(d)
			if r.ok:
				Sfx.play("betul", 0.7)
				ui_.toast(Db.t("Nomor %s tersimpan di handphone") % Db.orang(orang).nama, "kontak"), "kontak"])
	if Dunia.bisa_ucap(si.s, orang):
		o.append([Db.t("Selamat ulang tahun!"), func():
			var d := Dialog.new(ui_, orang, [Dunia.ucapkan(si, orang)])
			d.raut = "senang"
			Sfx.play("hati")
			ui_.open(d), "kue", "Emas"])
	for k in Dunia.siap(si.s).kini:
		if orang in k.orang.slice(0, 2) and Dunia.ramai(si.s, k):
			o.append([Dunia.def(k.id).bantu.judul if Dunia.def(k.id).has("bantu") else Db.t("Lerai mereka"), func(): ui_.window([HalPeristiwa.new(k.id)], 0, Vector2(470, 270)), Dunia.def(k.id).ikon, "Emas"])
	var rencana := Dunia.bisa_siap(si.s, orang)
	if not rencana.is_empty():
		var g: Dictionary = Dunia.gagasan(rencana.id).siap
		o.append([Db.t("Ada yang bisa kubantu untuk acaranya?"), func():
			ui_.open(Dialog.new(ui_, orang, [g.kata], [[Db.t("Siap, saya bantu"), func():
				var why := Dunia.siapkan(si, rencana)
				if why != "": ui_.toast(why, "seru")
				else: Sfx.play("misi", 0.7), Acara.def(rencana.id).ikon, "Emas"]])), "kalender", "Emas"])
	if Batin.bisa_dihibur(si.s, orang):
		o.append([Db.t("Kenapa? Cerita saja, saya dengarkan."), func():
			Batin.hibur(si.s, orang)
			si.after()
			var l: Array = Db.batin.terima_hibur
			var d := Dialog.new(ui_, orang, [l[si.s.day % l.size()]])
			d.raut = "senang"
			Sfx.play("hati")
			ui_.open(d), "hati", "Emas"])
	var kabar := Batin.bisa_dicek(si.s, orang)
	if not kabar.is_empty():
		var judul := Sosial.teks(si.s, kabar)
		o.append([Db.t("Benarkah kabar ini: %s") % judul, func():
			Batin.sahkan(si.s, kabar)
			var e := Batin.desas((kabar.a[0] as String).get_slice(":", 1))
			si.gain_xp(6)
			ui_.open(Dialog.new(ui_, orang, [e.ya if int(kabar.s) > 0 else e.tidak]))
			ui_.toast(Db.t("Kabar dicek: %s") % Batin.status_kabar(si.s, kabar), "gosip"), "tanya", "Emas"])
	if Siaga.milik(si.s, orang):
		o.append([Db.t("Ini barangmu, bukan?"), func():
			var d := Dialog.new(ui_, orang, [Siaga.kembalikan(si, orang)])
			d.raut = "senang"
			Sfx.play("hati")
			ui_.open(d), Siaga.barang(Siaga.temuan(si.s).jenis).ikon, "Emas"])
	if Suara.juru(si.s, orang):
		var why := Suara.bisa_temu(si.s)
		o.append([Db.t("Soal aksi itu, bagaimana kalau bertemu dulu?"), func():
			if why != "":
				ui_.toast(why, "jabat")
				return
			Suara.temu(si)
			Sfx.play("misi", 0.7)
			ui_.open(Dialog.new(ui_, orang, [Db.t("Boleh. Aksi itu jalan terakhir, bukan jalan pertama. Dengarkan dulu semuanya, ya.")])), "jabat", "Emas"])
	var x := Kasus.saksi(si.s, orang)
	if not x.is_empty() and not x.tanya:
		o.append([Db.t("Malam itu kamu melihat sesuatu?"), func():
			ui_.open(Dialog.new(ui_, orang, [Kasus.dengar(si, orang), Db.t("Mudah-mudahan membantu. Jangan bilang-bilang dulu, ya.")]))
			ui_.toast(Db.t("Keterangan dicatat di berkas kasus"), "catat" if Art.has("ikon/catat") else "dokumen"), "tanya", "Emas"])
	return o


func _rukun() -> void:
	var why := Siaga.rukun(sim, id)
	if why != "":
		ui.toast(why, "jabat")
	else:
		w.minta.emit("temui", "")


## Tawaran kerja dari orang yang punya pekerjaannya.
static func tawaran(ui_: Antarmuka, j: Dictionary) -> void:
	var si := Game.sim
	ui_.open(Dialog.new(ui_, j.bos, [j.teks, Db.t("Upahnya %s, lebih kalau rapi. Bagaimana?") % Fmt.rp(Kerja.upah(si.s, j.id))], [[Db.t("Siap, mulai sekarang"), func():
		var why := Kerja.mulai(si, j.id)
		if why != "": ui_.toast(why, "kunci")
		else: Sfx.play("misi", 0.7), "cek", "Emas"]]))


func _belanja() -> void:
	ui.window([HalDagang.new(id)], 0, Vector2(470, 280))


func _kabar() -> void:
	tanya["kabar"] = true
	var t: Dictionary = Db.talks.tanya
	var i := Economy.price_index(s)
	var k := "baik"
	if n.anak(): k = "anak"
	elif WeatherLogic.is_wet(s.weather): k = "hujan"
	elif s.weather == "kemarau": k = "kemarau"
	elif s.hour >= 15.5 and randf() < 0.6: k = "lelah"
	elif i >= 1.12: k = "harga_naik"
	elif i <= 0.9: k = "harga_turun"
	var out := [Obrolan.kalimat(t[k], n)]
	if not Layanan.sudah(s, "kabar_" + id):
		Layanan.tandai(s, "kabar_" + id)
		Hubungan.tambah(s, id, 1.0, 1.0)
	if Hubungan.percaya(s, id) >= 35.0:
		var m := Sosial.lawan(s, id)
		if m != "":
			out.append(Db.t("Cuma sedang tidak enak dengan %s. Sudahlah.") % Db.orang(m).nama)
	_tampil(out, "cemas" if out.size() > 1 else "")


func _gosip() -> void:
	tanya["gosip"] = true
	var g := Sosial.untuk(s, id)
	if g.is_empty():
		_tampil([Db.t("Belum ada yang baru. Coba tanya Vina, biasanya dia sudah tahu besok.") if not n.anak() else Db.t("Tadi ada kucing masuk kelas. Itu saja.")])
		return
	var o := []
	if g.a.has(Sosial.PEMAIN) and int(g.n) > 0:
		o.append([Db.t("Luruskan ceritanya"), _luruskan.bind(g), "bicara", "Emas"])
	if not g.t.has(Sosial.PEMAIN): g.t.append(Sosial.PEMAIN)
	_tampil([Batin.cerita(s, id, g)], "", o)


## Kabar tentang pemain yang sudah melebar dikembalikan ke cerita sebenarnya.
func _luruskan(g: Dictionary) -> void:
	g.n = 0
	Hubungan.tambah(s, id, 0.0, 4.0)
	Reputasi.add(s, "warga", 0.4)
	_tampil([Db.t("Oh, begitu ceritanya. Yang sampai ke sini sudah ke mana-mana. Nanti saya sampaikan yang benar.")])


func _diri() -> void:
	tanya["diri"] = true
	var out := []
	var serumah: Array = w.penghuni(d.rumah).filter(func(m): return m != n).map(func(m): return m.def.nama)
	if serumah.size() > 0 and not d.rumah in ["barak", "barak_riski", "apartemen", "sasana"]:
		out.append(Db.t("Saya tinggal serumah dengan %s.") % _dan(serumah) if not n.anak() and n.gaya != "remaja" else Db.t("Aku tinggal sama %s.") % _dan(serumah))
	var dekat := Sosial.terdekat(s, id)
	if dekat != "":
		out.append(Db.t("Paling sering ngobrol dengan %s.") % Db.orang(dekat).nama if not n.anak() else Db.t("Teman mainku %s.") % Db.orang(dekat).nama)
	out.append(_celoteh())
	Hubungan.catat(s, id, "cerita")
	Hubungan.tambah(s, id, 0.5, 1.0)
	_tampil([" ".join(out.slice(0, 2)), out[-1]] if out.size() > 2 else out)


static func _dan(l: Array) -> String:
	return l[0] if l.size() == 1 else Db.t("%s dan %s") % [", ".join(l.slice(0, -1)), l[-1]]


## Obrolan khas setelan yang sedang dipakai, misalnya kuis tiga nama ikan.
func _khas() -> void:
	tanya["khas"] = true
	var l: Array = Setelan.def(Setelan.kini(s)).tanya.jawab
	if not Layanan.sudah(s, "khas_" + id):
		Layanan.tandai(s, "khas_" + id)
		Hubungan.tambah(s, id, 1.2, 0.5)
		Batin.rasa(s, id, "senang", 0.4)
		sim.after()
	_tampil([l[(s.day * 7 + absi(id.hash())) % l.size()]], "senang")


## Menggoda anak kecil: yang ceria balas tertawa. Yang sedang sensitif, atau digoda terus, bisa menangis dan mengadu ke orang tuanya.
func _goda() -> void:
	tanya["goda"] = true
	var k := int(s.sekali.get("godakali_" + id, 0)) + 1 if Layanan.sudah(s, "goda_" + id) else 1
	Layanan.tandai(s, "goda_" + id)
	s.sekali["godakali_" + id] = k
	var peka := Batin.sifat(id, "takut") * 0.5 + (1.0 - Batin.sifat(id, "ceria")) * 0.4 + (k - 1) * 0.38 + (0.3 if Batin.emosi(s, id) in ["sedih", "takut", "kecewa"] else 0.0)
	var l: Dictionary = Db.drama.goda
	if peka > 0.72:
		Batin.rasa(s, id, "sedih", 0.8)
		Batin.ingat(s, id, "ganggu", "", 0.6)
		while ui.busy(): ui.closed(ui.stack[-1])
		w.drama.diganggu_pemain(n)
	elif peka > 0.5:
		Hubungan.tambah(s, id, -1.0, -1.0)
		_tampil([l.sebal[randi() % l.sebal.size()]], "marah")
	else:
		Hubungan.tambah(s, id, 1.0, 0.5)
		_tampil([l.teks[randi() % l.teks.size()]], "senang")


func _hadiah() -> void:
	var o := []
	for i in s.bag.items.keys().filter(Main.boleh_hadiah):
		o.append(["%s (%d)" % [Db.items[i].nama, int(s.bag.count(i))], _beri.bind(i), i])
	ui.open(Dialog.new(ui, id, [Db.t("Untuk saya? Coba lihat.") if not n.anak() else Db.t("Buat aku? Mana, mana?")], o))


func _beri(item: String) -> void:
	var r := sim.gift(id, item)
	if not r.ok:
		ui.toast(r.pesan, "hati")
		return
	Sfx.play("hati")
	_tampil([Db.t("Wah, %s! Ini kesukaan saya. Kok kamu tahu?") % (Db.items[item].nama as String).to_lower() if r.suka else Db.t("Terima kasih, akan saya pakai baik-baik.")], "senang")
