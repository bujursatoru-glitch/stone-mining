class_name Main
extends Node
## Titik masuk: layar judul, membangun dunia, dan menyambungkan dunia dengan antarmuka.

const TOKO := {"bu_sari": "sari", "rina": "rina", "andi": "andi"}

var _tunggu_matang := false
var ui := Antarmuka.new()
var world: World
var title: Judul
var _pan := 0.0
var _sapaan: Sapaan               ## percakapan warga yang sedang berjalan
var _lelah_warned := false
var _night_warned := false


func _ready() -> void:
	get_tree().quit_on_go_back = false
	if Pantau.wanted():
		add_child(Pantau.new(self))
	add_child(ui)
	ui.keluar.connect(show_title)
	ui.tidur.connect(func(tempat): _sleep(false, tempat))
	Settings.ganti_bahasa.connect(_relang)
	show_title()


## Tombol kembali Android: tutup jendela teratas, atau buka menu.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if ui.tutup_ketik():                 # papan ketik terbuka: tombol kembali hanya menutup papan ketiknya
		return
	if ui.busy():
		if ui.stack[-1].has_method("close"):
			ui.stack[-1].close()
	elif title != null:
		get_tree().quit()
	else:
		ui.jeda()


func _build(sim: Sim) -> void:
	if world != null:
		world.queue_free()
		remove_child(world)
	world = World.new()
	add_child(world)
	move_child(world, 0)
	world.setup(sim)


# ---------------------------------------------------------------- layar judul
func show_title() -> void:
	ui.detach()
	Game.sim = null
	Game.paused = true
	var demo := Sim.new_game(Db.t("Petani"), Db.t("Kebun"), 12)
	demo.s.hour = 16.9
	for k in ["pemula:10", "pemula:6", "pemula:11"]:
		demo.s.palms[k].fruit = 1.0
	demo.s.palms["pemula:10"].mutation_ids = ["golden"]
	_build(demo)
	world.control = false
	world.player.visible = false
	world.player.pos = Vector2(700, 1330)
	world._camera(0.0, true)
	title = Judul.new(ui)
	ui.root.add_child(title)
	title.pilih.connect(_title_pick)


func _title_pick(what: String) -> void:
	match what:
		"lanjut": _load(SaveStore.latest())
		"baru":
			var h := HalSlot.new("baru")
			h.dipilih.connect(func(i):
				while ui.busy(): ui.closed(ui.stack[-1])
				_new_form(i))
			ui.window([h], 0, Vector2(470, 230))
		"slot":
			var h := HalSlot.new("muat")
			h.dipilih.connect(func(i):
				while ui.busy(): ui.closed(ui.stack[-1])
				_load(i))
			ui.window([h], 0, Vector2(500, 230))
		"dex": ui.window([_dex_preview()], 0, Vector2(560, 320))
		"atur": ui.window([HalAtur.new()], 0, Vector2(500, 320))
		"tentang": ui.window([HalKredit.new()], 0, Vector2(480, 310))
		"keluar": get_tree().quit()


func _dex_preview() -> Halaman:
	var h := HalDex.new()
	var last := SaveStore.latest()
	var r := SaveStore.read(last) if last > 0 else {"ok": false}
	h.contoh = Sim.new(r.state) if r.ok else Sim.new_game("", "", 1)
	return h


func _new_form(slot: int) -> void:
	var f := HalBaru.new()
	f.siap.connect(func(a, b):
		while ui.busy(): ui.closed(ui.stack[-1])
		Game.start_new(slot, a, b)
		Setelan.pakai(Game.sim.s, f.pilih)
		await _masuk()
		HalTawaran.tawarkan(ui)
		ui.later(Dialog.new(ui, "pak_tani", [Db.t("Kamu %s, ya? Wajahmu mirip ayahmu. Selamat datang kembali di Desa Sotek.") % a, Db.t("Lima sawit peninggalan keluargamu masih berdiri di sebelah barat rumah. Dua sudah matang, buahnya merah."), Db.t("Kita mulai pelan-pelan. Ikuti papan latihan di kiri atas, saya tunggu di depan rumahmu.")]))
	)
	ui.window([f], 0, Vector2(400, 290))


func _load(slot: int) -> void:
	var err := Game.load_slot(slot)
	if err != "":
		ui.toast(err, "seru")
		return
	await _masuk()
	if Game.boot_message != "":
		ui.toast(Game.boot_message, "simpan")
	HalTawaran.tawarkan(ui)


## Masuk dunia di balik layar pemuatan. Uji langsung masuk supaya tidak menunggu gambar.
func _masuk() -> void:
	if get_tree().root.has_meta("tes"):
		_enter()
		return
	get_viewport().gui_release_focus()               # tombol judul tidak boleh terpicu dua kali
	var l := Memuat.new(Game.sim.s)
	add_child(l)
	await l.terlihat()
	_enter()
	l.usai()


func _enter() -> void:
	if title != null:
		title.queue_free()
		title = null
	_build(Game.sim)
	ui.attach(world)
	world.minta.connect(_ask)
	world.pesan.connect(ui.toast)
	world.panen.connect(_harvested)
	if not Game.sim.kabar.is_connected(_news):
		Game.sim.kabar.connect(_news)
	ui._sync()
	# pertama kali bermain di perangkat ini: tunjukkan kontrol yang sesuai
	if not Settings.values["panduan_sentuh" if Settings.use_touch() else "panduan_pc"] and not get_tree().root.has_meta("tes"):
		ui.panduan()


## Bahasa diganti: susun ulang dunia dan antarmuka, permainan yang berjalan tetap sama.
func _relang() -> void:
	var again := ui.busy()
	if title != null:
		while ui.busy(): ui.closed(ui.stack[-1])
		title.queue_free()
		title = null
		show_title()
		if again:
			_title_pick("atur")
		return
	ui.detach()
	_enter()
	if again:
		ui.menu("atur")


# ---------------------------------------------------------------- permintaan dari dunia
func _ask(kind: String, id: String) -> void:
	match kind:
		"senja": ui.open(Senja.new(ui, world))
		"drama", "duo":
			var x: Callable = (world.duo if kind == "duo" else world.drama).kini.get("dialog", Callable())
			if x.is_valid(): ui.open(x.call(ui))
		"film": dramok()
		"sopir":
			var g := world.traffic.sopir.dialog(ui, id)
			if g != null: ui.open(g)
		"warga": _talk(id)
		"orang":
			_sapaan = Sapaan.new(ui, id)
			_sapaan.mulai()
		"titik": ui.window([HalPohon.new(id)], 0, Vector2(400, 300))
		"papan": ui.window([HalPapan.new(id)], 0, Vector2(430, 190))
		"lot":
			if id == "gudang" and Game.sim.s.has_fac("gudang"):
				_loaded([HalGudang.new(), HalUsaha.new(id)])
			elif id == "kandang" and Game.sim.s.has_fac("kandang"):
				ui.window([HalTernak.new(), HalUsaha.new(id)], 0, Vector2(560, 320))
			else:
				ui.window([HalUsaha.new(id)], 0, Vector2(500, 190))
		"petunjuk": _sign(id)
		"kendaraan": ui.menu("kendaraan")
		"putusan": ui.window([HalPutusan.new(id)], 0, Vector2(560, 330))
		"mogok": ui.window([HalMogok.new(id)], 0, Vector2(430, 210))
		"pintu": _door(id)
		"jual": _loaded([HalJual.new(id)])
		"kerja": ui.window([HalKerja.new(Kerja.def(id).tempat)], 0, Vector2(480, 220))
		"umum": ui.window([HalAngkut.new(id)], 0, Vector2(480, 230))
		"lewati": _gelap(world.tumpang.langsung)
		"gim":
			var l := Tugas.kini(Game.sim.s)
			if l.get("k", "") == "gim":
				Gim.buka(ui, l.gim, l.isi, func(n): Tugas.nilai_gim(Game.sim, n))
		"temui": _temui()
		"acara":
			var pintu: String = Acara.def(id).get("pintu", "")
			if pintu == "kopdes":
				_kopdes(4)
			else:
				ui.window([HalAcara.new(id)], 0, Vector2(500, 300))
		"peristiwa": ui.window([HalPeristiwa.new(id)], 0, Vector2(470, 270))
		"bedeng": ui.window([HalBedeng.new(id)], 0, Vector2(480, 290))
		"kejadian":
			if not Kejadian.ambil(Game.sim.s, id).is_empty():
				ui.window([HalKejadian.new(id)], 0, Vector2(500, 300))
		"kail": Gim.buka(ui, "tahan", "pancing", func(n: float):
			var r := Mancing.tarik(Game.sim, id, n)
			Sfx.play("temuan" if r.ikan > 0 else "cipak", 0.8)
			ui.toast(r.pesan, "ikan" if r.ikan > 0 else "pancing"))


## Bicara dengan orang yang dicari pada langkah tugas sekarang.
func _temui() -> void:
	var s := Game.sim.s
	var l := Tugas.kini(s)
	if l.get("k", "") != "temui":
		return
	var o := []
	for i in l.get("pilihan", []).size():
		o.append([l.pilihan[i].teks, _jawab.bind(l, i), "bicara"])
	var bebas := o.is_empty()
	if bebas:
		o.append([Db.t("Baik, terima kasih"), func(): Tugas.jawab(Game.sim, -1), "cek", "Emas"])
	var d := Dialog.new(ui, l.orang, l.kata, o)
	d.boleh_pergi = not bebas
	d.bond = Hubungan.teman(s, l.orang)
	d.raut = l.get("raut", "senang" if d.bond >= 40.0 else "biasa")
	ui.open(d)


## Jawaban pemain langsung berlaku, lalu orangnya menanggapi. Halaman hasil menunggu tanggapannya selesai dibaca.
func _jawab(l: Dictionary, i: int) -> void:
	Tugas.jawab(Game.sim, i)
	var kata: Variant = l.pilihan[i].get("jawab", "")
	if kata is String and kata == "":
		return
	var d := Dialog.new(ui, l.orang, kata if kata is Array else [kata])
	d.raut = l.pilihan[i].get("raut", "biasa")
	ui.open(d)


## Kantor koperasi. `at` = lembar yang terbuka lebih dulu.
func _kopdes(at := 0) -> void:
	Sfx.play("buka", 0.6)
	var jual := HalJual.new("kopdes")
	jual.tab = Db.t("Jual tandan")
	_loaded([HalKopdes.new("koperasi"), HalKopdes.new("toko"), jual, HalKopdes.new("pinjam"), HalKopdes.new("rapat")], at)


## Tempat yang punya halaman sendiri. Kembali false kalau pintunya dilayani cara biasa.
func _halaman(d: Dictionary) -> bool:
	var s := Game.sim.s
	if d.get("halaman", "") in ["kafe", "laundry"] and not Tempat.buka(s, d.halaman):
		Sfx.play("tolak", 0.6)
		ui.toast(Tempat.tutup(s, d.halaman), "kunci")
		return true
	match d.get("halaman", ""):
		"sekolah":
			if s.hour < 5.5 or s.hour >= 18.0:
				Sfx.play("tolak", 0.6)
				ui.toast(Db.t("Gerbang sekolah dikunci. Satpam membukanya pukul 05.30."), "kunci")
				return true
			Sekolah.siapkan(s)
			(s.sekolah.get_or_add("mampir", {}) as Dictionary)[d.sekolah] = s.day
			Sfx.play("buka", 0.6)
			ui.window([HalSekolah.new(d.sekolah, "hari"), HalSekolah.new(d.sekolah, "bantu"), HalSekolah.new(d.sekolah, "sahabat")], 0, Vector2(520, 310))
		"mbg":
			Sfx.play("buka", 0.6)
			ui.window([HalMbg.new("hari"), HalMbg.new("bahan"), HalMbg.new("saran")], 0, Vector2(520, 310))
		"kafe":
			Sfx.play("buka", 0.6)
			ui.window([HalKafe.new()], 0, Vector2(500, 316))
		"laundry":
			Sfx.play("buka", 0.6)
			ui.window([HalLaundry.new()], 0, Vector2(500, 316))
		"agenda":
			ui.window([HalAgenda.new()], 0, Vector2(500, 300))
		"polisi", "damkar", "ronda":
			Sfx.play("buka", 0.6)
			ui.window([HalSiaga.new({"polisi": "polisi", "damkar": "damkar", "ronda": "pos_ronda"}[d.halaman])], 0, Vector2(520, 310))
		_:
			return false
	return true


func _door(id: String) -> void:
	var s := Game.sim.s
	var d := Tempat.def(id)
	if _halaman(d):
		return
	if id == "rumah":
		ui.window([HalRumah.new(), HalDapur.new()], 0, Vector2(500, 290))
	elif Tempat.hunian(id):
		ui.window([HalTamu.new(id)], 0, Vector2(470, 210))
	elif id == "balai" and Game.sim.award_ready():
		ui.open(Penghargaan.new(ui))
	elif id == "gudang_pelabuhan":
		ui.window([HalPelabuhan.new()], 0, Vector2(500, 250))
	elif id == "spbu":
		ui.window([HalSpbu.new()], 0, Vector2(500, 260))
	elif id == "pos_hutan":
		ui.window([HalSinggah.new("pos_hutan")], 0, Vector2(470, 220))
	elif id == "menara":
		_sign("menara")
	elif id == "kopdes" and Tempat.buka(s, id):
		_kopdes()
	elif d.has("npc") or id == "warung":
		var why := Tempat.tutup(s, id)
		if why != "":
			ui.toast(why, "kunci")
		elif id == "warung":
			ui.window([HalWarung.new(), HalKerja.new("warung")], 0, Vector2(480, 290))
		else:
			_service(d.npc)
	else:
		Sfx.play("buka", 0.6)
		ui.window([HalTempat.new(id)], 0, Vector2(500, 230 if (d.get("layanan", []) as Array).size() < 2 else 312))


## Jendela jual dan gudang: muatan kendaraan di dekat pemain ikut terhitung, sisanya dikembalikan ke bak saat ditutup.
func _loaded(pages: Array, at := 0) -> void:
	Game.sim.gather()
	var w := ui.window(pages, at, Vector2(550, 318))
	w.on_close = func():
		Game.sim.settle_load()
		world.refresh_parked()


func _service(npc: String) -> void:
	Sfx.play("buka", 0.7)
	match npc:
		"bu_sari": ui.window([HalToko.new("sari")], 0, Vector2(540, 316))
		"rina": ui.window([HalToko.new("rina")], 0, Vector2(540, 316))
		"andi":
			var u := HalUsaha.new()
			u.bangunan_saja = true
			u.judul = Db.t("Bangunan")
			ui.window([HalBengkel.new("kendaraan"), HalBengkel.new("alat"), u, HalToko.new("andi"), HalKerja.new("bengkel")], 0, Vector2(596, 330))
		"pak_joko": _loaded([HalJual.new("joko")])
		"pak_budi": _loaded([HalJual.new("pabrik"), HalKerja.new("pabrik")])
		"pak_rahmat": ui.window([HalDokumen.new(true)], 0, Vector2(560, 322))


func _talk(id: String) -> void:
	var s := Game.sim.s
	var janji := Cerita.menunggu(s, id)
	if janji != "":                                          # ia memang menunggu pemain di sini
		Game.sim.sapa(id)
		Game.sim.after()
		Kisah.buka(ui, janji)
		return
	if Batin.menolak(s, id):
		Sapaan.ditolak(ui, id)
		return
	var def := Db.get_def("npc", id)
	var n: Warga = world.penduduk.per_id[id]
	var r := Game.sim.talk(id, NpcLogic.di(def, n.place) if n.path.is_empty() else "jalan")
	var opts := Sapaan.tugas(ui, id) + Sapaan.urusan(ui, id)
	for m in r.misi:
		var q := Db.get_def("quest", m[0])
		if m[1] == "selesai":
			opts.append([Db.t("Selesaikan: ") + q.judul, _finish.bind(m[0], id), "cek", "Emas"])
		else:
			opts.append([Db.t("Misi: ") + q.judul, _offer.bind(m[0], id), "tanya", "Emas"])
	for x in s.putusan:
		var d := Db.get_def("putusan", x.id)
		if d.dari == id:
			opts.append([Db.t("Bahas: ") + d.judul, _ask.bind("putusan", x.id), "putusan", "Emas"])
	if def.has("toko") or def.has("pembeli") or def.has("kantor"):
		if NpcLogic.is_open(s, def):
			opts.append([{"bu_sari": Db.t("Belanja"), "rina": Db.t("Lihat bibit"), "andi": Db.t("Bengkel"), "pak_joko": Db.t("Jual tandan"), "pak_budi": Db.t("Jual dan kontrak"), "pak_rahmat": Db.t("Urus berkas")}[id], _service.bind(id), "pasar"])
	if id == "lisya" and Tempat.buka(s, "laundry"):
		opts.append([Db.t("Titip atau ambil cucian"), _door.bind("laundry"), "laundry", "Emas"])
	for j in Kerja.milik(id):
		if Kerja.tutup(s, j.id) == "":
			opts.append([Db.t("Minta kerja: %s") % j.nama, Sapaan.tawaran.bind(ui, j), "kerja"])
	if id in Dramok.DUO:
		if FilmDramok.ada() or world.duo.konteks(true).di == "halaman": opts.append([Db.t("Dramok, dong!"), dramok, "video", "Emas"])
		opts.append([Db.t("Pancing reaksinya"), _pancing.bind(id), "tawa", "Emas"])
		opts.append([Db.t("Dramok yang pernah kutonton"), func(): ui.window([HalDramok.new()], 0, Vector2(470, 320)), "buku"])
	opts.append([Db.t("Ngobrol bebas"), func(): ui.open(Ngobrol.new(ui, id)), "pesan", "Emas"])
	if not Layanan.sudah(s, "gosip_" + id):
		opts.append([Db.t("Ada berita apa?"), _gossip.bind(id), "gosip"])
	if int(s.gifted.get(id, 0)) != s.day and s.bag.items.keys().any(boleh_hadiah):
		opts.append([Db.t("Beri hadiah"), _gift_menu.bind(id), "hati"])
	var khas := Dramok.ucapan(s, id) if id in Dramok.DUO else ""
	var d := Dialog.new(ui, id, [khas.format({"pemain": s.player_name}) if khas != "" else r.teks], opts)
	d.raut = Sapaan.raut(s, id)
	d.bond = s.relations.get(id, 0.0)
	ui.open(d)


## DRAMOK dari awal sampai akhir: filmnya kalau dipasang, kalau tidak dimainkan langsung oleh keduanya di halaman.
func dramok() -> void:
	if world == null: return
	if not FilmDramok.ada():
		for id in Dramok.DUO: world.penduduk.per_id[id].talking = 0.0          # baru saja diajak bicara: percakapannya sudah selesai
		if world.duo.coba("dramok") == "": ui.toast(Db.t("Tunggu Reza dan Ladesh sama-sama di halaman mereka."), "tawa")
		return
	if ui.stack.any(func(l): return l is FilmDramok): return
	world.duo.film_mulai()
	var f := FilmDramok.new(ui)
	f.usai.connect(world.duo.film_usai)
	ui.open(f)


## Memancing Reza atau Ladesh: reaksinya menurut orangnya, kedekatan, suasana hati mereka berdua, dan sudah berapa kali dipancing hari ini.
func _pancing(id: String) -> void:
	var o := []
	for k in Db.dramok.pancing:
		var p: Dictionary = Db.dramok.pancing[k]
		o.append([p.nama if k != "puji" else Db.t("Puji %s di depannya") % Db.orang(Dramok.teman(id)).nama, _terpancing.bind(id, k), p.ikon])
	ui.open(Dialog.new(ui, id, [Db.t("Kenapa senyum-senyum begitu? Aku kenal senyum itu.")], o))


func _terpancing(id: String, apa: String) -> void:
	var s := Game.sim.s
	var h := Dramok.pancing(s, id, apa)
	Game.sim.after()
	var d := Dialog.new(ui, id, [(h.teks as String).format({"pemain": s.player_name})], [] if h.bosan else [[Db.t("Pancing lagi"), _pancing.bind(id), "tawa"]])
	d.raut = h.raut
	ui.open(d)
	world.duo.pancing(world.penduduk.per_id[id], h)


## Kabar desa dari mulut tokoh. Vina selalu punya paling banyak, dan belum tentu semuanya benar.
func _gossip(id: String) -> void:
	var s := Game.sim.s
	Layanan.tandai(s, "gosip_" + id)
	var l := []
	for g in Sosial.terbaru(s):
		if (id == "vina" or g.t.has(id)) and not g.a.has("@" + id):
			l.append(g)
	var teks := l.slice(0, 3 if id == "vina" else 1).map(func(g): return Batin.cerita(s, id, g))
	var o := []
	var lebih := l.slice(0, 3).filter(func(g): return g.a.has(Sosial.PEMAIN) and int(g.n) > 0)
	if not lebih.is_empty():
		o.append([Db.t("Luruskan ceritanya"), func():
			for g in lebih: g.n = 0
			Hubungan.tambah(s, id, 0.0, 4.0)
			Reputasi.add(s, "warga", 0.6)
			ui.open(Dialog.new(ui, id, [Db.t("Oh, begitu ceritanya. Yang sampai ke sini sudah ke mana-mana. Nanti saya sampaikan yang benar.")])), "bicara", "Emas"])
	if teks.is_empty():
		teks = [Db.t("Belum ada yang baru. Tenang begini malah bikin saya curiga.") if id == "vina" else Db.t("Belum ada yang baru. Coba tanya Vina, biasanya dia sudah tahu besok.")]
	ui.open(Dialog.new(ui, id, teks, o))


static func boleh_hadiah(i: String) -> bool:
	return i in ["madu", "damar", "rotan", "jamur", "kopi", "pisang", "nasi", "buah", "roti", "susu", "telur", "bumbu", "beras", "sayur", "ikan", "bekal", "pepes", "vitamin", "buku"]


func _gift_menu(id: String) -> void:
	var s := Game.sim.s
	var opts := []
	for i in s.bag.items.keys().filter(boleh_hadiah):
		opts.append(["%s (%d)" % [Db.items[i].nama, int(s.bag.count(i))], _gift.bind(id, i), i])
	ui.open(Dialog.new(ui, id, [Db.t("Untuk saya? Coba lihat.")], opts))


func _gift(id: String, item: String) -> void:
	var r := Game.sim.gift(id, item)
	if not r.ok:
		ui.toast(r.pesan, "hati")
		return
	Sfx.play("hati")
	var d := Dialog.new(ui, id, [Db.t("Wah, %s! Ini kesukaan saya. Kok kamu tahu?") % (Db.items[item].nama as String).to_lower() if r.suka else Db.t("Terima kasih, akan saya pakai baik-baik.")])
	d.bond = Game.sim.s.relations.get(id, 0.0)
	ui.open(d)


func _offer(q: String, npc: String) -> void:
	var def := Db.get_def("quest", q)
	ui.open(Dialog.new(ui, npc, [def.buka], [[Db.t("Siap, saya kerjakan"), func():
		Game.sim.start_quest(q)
		Game.sim.after(), "cek", "Emas"]]))


func _finish(q: String, npc: String) -> void:
	var def := Db.get_def("quest", q)
	if not Game.sim.finish_quest(q):
		return
	Sfx.play("misi")
	var next := Quests.for_npc(Game.sim.s, npc).filter(func(m): return m[1] == "baru")
	var opts := []
	for m in next:
		opts.append([Db.t("Misi: ") + Db.get_def("quest", m[0]).judul, _offer.bind(m[0], npc), "tanya", "Emas"])
	ui.open(Dialog.new(ui, npc, [def.tutup if def.tutup != "" else Db.t("Terima kasih.")], opts))
	ui.toast(Db.t("Hadiah: ") + HalMisi.reward(def.hadiah), "misi")


func _sign(id: String) -> void:
	var s := Game.sim.s
	var t: Array = {
		"jembatan": [Db.t("Jembatan Sotek rusak diterjang banjir. Dilarang menyeberang. Yang ingin membantu perbaikan, temui Pak Kades di Balai Desa.")],
		"papan_hutan": [Db.t("Hutan Lindung Sotek. Kawasan ini tidak bisa dibeli atau dibuka. Mengambil rotan, madu, damar, dan jamur secukupnya diperbolehkan.")],
		"pos_hutan": [Db.t("Pos Jaga Hutan Lindung Sotek. Hari ini %s. Sampah terkumpul %d kantong, pohon sempadan hidup %d batang.") % [(Db.weather.jenis[s.weather].nama as String).to_lower(), int(s.stat("sampah")), s.bank.size()]],
		"menara": [_fire_note()],
		"petunjuk": [Db.t("Barat: kebunmu dan pekarangan usaha. Timur: sungai dan jembatan. Utara: Hutan Lindung. Selatan: perkebunan rakyat.")],
		"papan_info": _notice(),
		"papan_kabar": _papan_kabar()}.get(id, [Db.t("Tulisannya sudah luntur.")])
	var d := Dialog.new(ui, "", t)
	d.speaker = Db.t("Papan pengumuman") if id == "papan_info" else (Db.t("Papan Kabar") if id == "papan_kabar" else Db.t("Papan"))
	ui.open(d)


## Catatan bahaya api di menara pantau, dihitung dari musim, cuaca, dan gulma di kebun pemain.
func _fire_note() -> String:
	var s := Game.sim.s
	var weeds := 0.0
	for p: Palm in s.palms.values():
		weeds += p.weeds
	weeds /= maxf(1.0, s.palms.size())
	return Db.t("Menara Pantau Api. Bahaya kebakaran hari ini: %s. Rata-rata gulma di kebunmu %d%%. Lahan bersih membuat api tidak punya jalan.") % [Musim.bahaya_nama(Musim.bahaya_api(s)), int(weeds)]


func _notice() -> Array:
	var s := Game.sim.s
	var out := [Db.t("Harga TBS hari ini %s/kg. Besok diperkirakan %s.") % [Fmt.rp(Db.bal.pasar.harga_dasar * Economy.price_index(s)), (Db.weather.jenis[s.weather_next].nama as String).to_lower()]]
	out.append("%s. %s" % [Musim.nama(s), Musim.teks(s)])
	for e in s.events:
		out.append(Db.get_def("event", e.id).teks)
	for e in Acara.mendatang(s, 4).slice(0, 3):
		out.append(Db.t("%s: %s, pukul %s di %s.") % [HalAgenda.nama_hari(s, e[0]), e[1].nama, Fmt.clock(e[1].jam[0]), Acara.di(e[1])])
	if s.month() < 7 or (s.month() == 7 and s.date() < 8):
		out.append(Db.t("Festival Panen Sotek: 8 Agustus di lapangan Balai Desa. Semua warga diundang."))
	return out


## Papan Kabar di pasar, sesudah Vina memilih menempel kabarnya: yang sudah dicek, dan siapa yang sedang mencari bantuan.
func _papan_kabar() -> Array:
	var s := Game.sim.s
	var out := [Db.t("Papan Kabar Desa. Yang tertempel di sini sudah dicek dua kali. Tertanda, Vina.")]
	for g in Sosial.terbaru(s).slice(0, 3):
		out.append(Sosial.teks(s, g))
	out.append_array(Cerita.pencari(s).slice(0, 2))
	return out


# ---------------------------------------------------------------- kabar dari aturan main
func _harvested(r: Dictionary, _at: Vector2) -> void:
	if r.baru.kombinasi:
		ui.toast(Db.t("Kombinasi baru: %s, nilai %s") % [Mutation.label(r.lot.m), Fmt.times(Mutation.multiplier(r.lot.m))], "bintang")


## Beberapa pohon sering matang pada jam yang sama, jadi kabarnya dikumpulkan menjadi satu.
func _matang() -> void:
	if _tunggu_matang: return
	_tunggu_matang = true
	await get_tree().create_timer(1.5).timeout
	_tunggu_matang = false
	if Game.sim == null or world == null: return
	var n := Game.sim.s.palms.values().filter(func(p: Palm) -> bool: return p.is_ripe()).size()
	if n > 0:
		Sfx.play("temuan", 0.55)
		ui.toast(Db.t("Tandanmu matang. %d pohon siap panen.") % n, "siap_panen")


func _news(kind: String, d: Dictionary) -> void:
	match kind:
		"toast": ui.toast(d.teks, d.get("ikon", "cek"))
		"pohon": if d.apa == "matang": _matang()
		"pesan":
			Sfx.play("pesan", 0.7)
			ui.toast("%s: %s" % [Hp.nama(d.o), d.teks if d.teks.length() < 70 else d.teks.left(67) + "..."], "pesan")
		"mutasi_baru":
			var ids: Array = d.ids.filter(func(i): return i != "normal")
			if not ids.is_empty():
				ui.later.call_deferred(Temuan.new(ui, ids))
		"misi_baru":
			ui.toast(Db.t("Misi baru: ") + Db.get_def("quest", d.id).judul, "misi")
		"misi_siap":
			Sfx.play("misi", 0.6)
			ui.toast(Db.t("%s selesai. Temui %s.") % [Db.get_def("quest", d.id).judul, Db.get_def("npc", Db.get_def("quest", d.id).pemberi).nama], "seru")
		"latihan":
			Sfx.play("betul", 0.7)
			if d.apa == "tamat":
				ui.later(Dialog.new(ui, Latihan.MENTOR, d.kata))
			else:
				ui.toast(Db.t("Sudah bisa: %s") % d.judul, "cek")
		"tugas":
			match d.apa:
				"mulai": ui.toast(Db.t("Mulai: %s. Ikuti penanda kuning.") % Game.sim.s.tugas.judul, Game.sim.s.tugas.ikon)
				"langkah": Sfx.play("betul", 0.6)
				"ketemu":
					Sfx.play("temuan", 0.8)
					ui.toast(d.teks, d.ikon)
				"kosong":
					ui.toast(d.teks, "tutup")
				"batal": ui.toast(Db.t("Pekerjaan ditinggalkan.") if (d.id as String).begins_with("kerja:") else Db.t("Kali ini kamu tidak ikut sampai selesai."), "tutup")
				"tegur": ui.toast(d.teks, "seru")
				"selesai":
					Sfx.play("misi")
					world.dekor.segarkan()
					if d.has("kerja"):
						world.refresh_griya()
					if d.has("kerja") or d.has("hasil"):
						ui.later.call_deferred(Layar.new(ui, [HalHasil.new(d)], 0, Vector2(470, 240)))
		"kejadian":
			if d.apa == "hasil":
				Sfx.play("misi")
				ui.later.call_deferred(Layar.new(ui, [HalHasil.new(d.hasil)], 0, Vector2(470, 240)))
			if d.apa in ["tahap", "usai", "tiba", "lapor"]:
				world.dekor.segarkan()
		"cerita":
			world.lapangan.segarkan()
			Kisah.tandai(world)
			match d.apa:
				"mulai": ui.toast("%s: %s" % [Cerita.jenis(Cerita.def(d.id).jenis), Cerita.def(d.id).judul], Cerita.def(d.id).ikon)
				"usai":
					Sfx.play("misi")
					ui.later.call_deferred(Layar.new(ui, [HalHasil.new(d.hasil)], 0, Vector2(470, 240)))
		"misi_selesai":
			world.refresh_bridge()
			Kisah.tandai(world)
		"level":
			Sfx.play("naik_level")
			world.fx.burst("ui/kilau", world.player.pos + Vector2(0, -30), 26, Color("ffd84d"), 90.0, 1.2, 40.0)
			world.fx.say("Level %d!" % d.level, world.player.pos + Vector2(0, -62), Color("ffd84d"))
			ui.toast("Level %d. %s" % [d.level, Db.t("Terbuka: ") + ", ".join(d.buka) if not d.buka.is_empty() else Db.t("Terus bertani!")], "bintang")
		"jenjang": ui.later.call_deferred(NaikJenjang.new(ui, Db.career.find_custom(func(c): return c.id == d.id)))
		"muat": ui.toast(Db.t("%s dimuat ke %s") % [Fmt.kg(d.kg), Db.get_def("vehicle", d.id).nama], "kendaraan")
		"capaian":
			Sfx.play("misi")
			ui.toast(Db.t("Pencapaian: %s") % Db.get_def("ach", d.id).nama, "piala")


## Layar menggelap sebentar selagi waktu berjalan, misalnya melewati sisa perjalanan.
func _gelap(cb: Callable) -> void:
	Game.paused = true
	world.control = false
	var fade := ColorRect.new()
	fade.color = Color(0.03, 0.05, 0.09, 0.0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.root.add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.3)
	await tw.finished
	cb.call()
	await get_tree().process_frame
	tw = create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.35)
	await tw.finished
	fade.queue_free()
	if not ui.busy():
		Game.paused = false
		world.control = true


func _sleep(faint: bool, tempat := "rumah") -> void:
	while ui.busy(): ui.closed(ui.stack[-1])
	world.tumpang.lepas()
	Game.paused = true
	world.control = false
	var fade := ColorRect.new()
	fade.color = Color(0.03, 0.05, 0.09, 0.0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.root.add_child(fade)
	Sfx.play("tidur")
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.45)
	await tw.finished
	var before := Game.sim.s.money
	var rep := Game.sim.sleep(faint, "rumah" if faint else tempat)
	var home: Array = Db.map.tempat["rumah" if faint else tempat]
	world.player.pos = world.grid.unstuck(Vector2(home[0], home[1] + 6), world.player.half)
	Game.sim.s.player_pos = world.player.pos
	world.dekor.segarkan()
	world.atur_ulang()
	world.refresh_everything()
	world._camera(0.0, true)
	var err := Game.save_now()
	_night_warned = false
	# adegan tidur diputar di balik tirai yang memudar, sesudah permainan aman tersimpan
	var bed := AdeganTidur.new(WeatherLogic.is_wet(Game.sim.s.weather), 0.3 if get_tree().root.has_meta("tes") else 4.2)
	ui.root.add_child(bed)
	ui.root.move_child(fade, -1)
	var t1 := create_tween()
	t1.tween_property(fade, "color:a", 0.0, 0.35)
	await bed.usai
	t1.kill()
	Sfx.play("ayam", 0.6)
	var tb := create_tween()
	tb.tween_property(fade, "color:a", 1.0, 0.25)
	await tb.finished
	bed.queue_free()
	var w := ui.window([HalLaporan.new(rep, before)], 0, Vector2(470, 310))
	if err != "":
		ui.toast(err, "kunci")
	ui.root.move_child(fade, -1)
	var t2 := create_tween()
	t2.tween_property(fade, "color:a", 0.0, 0.5)
	t2.tween_callback(fade.queue_free)
	w.grab_first.call_deferred()


func _process(delta: float) -> void:
	if title != null and world != null:
		_pan += delta
		world.player.pos = Vector2(700 + sin(_pan * 0.05) * 190.0, 1330 + cos(_pan * 0.04) * 40.0)
	elif Game.sim != null and not Game.paused:
		var h := Game.sim.s.hour
		var s := Game.sim.s
		if h >= 22.0 and not _night_warned:
			_night_warned = true
			ui.toast(Db.t("Sudah larut. Tidur kurang dari 7 jam membuat energi besok tidak penuh, dan lewat pukul 02.00 kamu tertidur di mana saja."), "tidur")
		elif h >= Istirahat.AMBRUK and h < 5.5:
			_sleep(true)
		elif s.energy < s.max_energy() * 0.2 and not _lelah_warned:
			_lelah_warned = true
			ui.toast(Db.t("Energi hampir habis. Makan, istirahat siang di rumah, atau tidur kalau sudah malam."), "energi")
		elif s.energy > s.max_energy() * 0.4:
			_lelah_warned = false
