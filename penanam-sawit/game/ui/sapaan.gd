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
	var buka := Obrolan.pembuka(s, n)
	sim.sapa(id)
	sim.after()
	var kalimat := [buka]
	if baru:
		kalimat.append((Db.t("Aku %s, %s.") if n.anak() or n.gaya == "remaja" else Db.t("Saya %s, %s.")) % [d.nama, _kecil(NpcLogic.sebutan(d))])
	else:
		kalimat[0] += " " + _celoteh()
	_tampil(kalimat)


static func _kecil(t: String) -> String:
	if t.length() > 1 and t[1] == t[1].to_upper() and t[1] != t[1].to_lower():       # singkatan seperti SDN tetap besar
		return t
	return t.left(1).to_lower() + t.substr(1)


## Kalimat khas orang ini, bergantian dengan kalimat khas pekerjaannya.
func _celoteh() -> String:
	var baru := Cerita.kenangan(s, id, 6)
	if not baru.is_empty() and _putar < baru.size():         # yang baru saja terjadi dibicarakan lebih dulu
		_putar += 1
		return baru[_putar - 1]
	var l: Array = d.ujar + Cerita.kenangan(s, id) + Db.folk.ujar.get(n.gaya, [])
	_putar += 1
	return l[(s.day + _putar - 1 + absi(id.hash())) % l.size()]


func _tampil(kalimat: Array, raut := "", tambahan: Array = []) -> void:
	var o := tambahan.duplicate()
	if Dagang.buka(n):
		o.append([Db.t("Lihat dagangan"), _belanja, "pasar", "Emas"])
	o.append_array(_urusan())
	if not tanya.has("kabar"):
		o.append([Db.t("Apa kabar?"), _kabar, "senang" if Art.has("ikon/senang") else "bicara"])
	if not tanya.has("gosip"):
		o.append([Db.t("Ada berita apa?"), _gosip, "gosip"])
	if not tanya.has("diri") and Hubungan.kenal(s, id):
		o.append([Db.t("Cerita tentang dirimu"), _diri, "teman"])
	if int(s.gifted.get(id, 0)) != s.day and s.bag.items.keys().any(Main.boleh_hadiah):
		o.append([Db.t("Beri hadiah"), _hadiah, "hati"])
	var g := Dialog.new(ui, id, kalimat, o)
	g.raut = raut if raut != "" else ("senang" if Hubungan.teman(s, id) >= 40.0 else "biasa")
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
	var t := Sosial.teks(s, g)
	var o := []
	if g.a.has(Sosial.PEMAIN) and int(g.n) > 0:
		o.append([Db.t("Luruskan ceritanya"), _luruskan.bind(g), "bicara", "Emas"])
	_tampil([Db.t("Katanya, ") + t], "", o)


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
