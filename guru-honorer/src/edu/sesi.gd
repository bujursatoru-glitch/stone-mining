class_name Sesi
extends Control
## Sesi mengajar utuh di kelas 3D: buka, presensi, materi + kelola kelas, tanya jawab, latihan, umpan balik, tutup.

signal _p(i: int)
const FASE := ["Buka", "Presensi", "Materi", "Tanya jawab", "Latihan", "Umpan balik", "Tutup"]
const METODE := {"ceramah": ["Ceramah di papan", "Hemat tenaga, perhatian cepat turun", 1.25, 5, .9], "demonstrasi": ["Demonstrasi", "Menarik, butuh tenaga lebih", .8, 10, 1.1], "diskusi": ["Diskusi kelas", "Murid banyak bicara, kelas lebih ramai", 1.0, 7, 1.15], "latihan": ["Latihan terbimbing", "Menguatkan yang sudah paham", 1.05, 6, 1.0], "kelompok": ["Kerja kelompok", "Yang kuat menolong yang lemah", .95, 8, 1.1]}
const KEJADIAN := {"obrol": ["obrol", "sit_chat", "", [["Dekati pelan, lalu tersenyum", 7, 1], ["Tegur keras dari depan", 2, -3], ["Libatkan dengan pertanyaan", 9, 2]]], "tidur": ["tidur", "sit_sad", "ngantuk", [["Ajak sekelas berdiri dan meregang", 9, 2], ["Tanya pelan apakah ia sakit", 6, 3], ["Biarkan saja", -3, 0]]], "bingung": ["tanya", "sit_bored", "ragu", [["Ulangi dengan contoh lain", 8, 2], ["Minta teman sebangku menjelaskan", 7, 2], ["Lanjutkan, waktunya mepet", -5, -2]]], "tangan": ["tangan", "sit_hand", "senyum", [["Beri kesempatan bicara", 8, 2], ["Simpan dulu, nanti dijawab", 1, 0], ["Pura-pura tidak lihat", -5, -3]]]}
var u: Node
var bot := false
var m: Dictionary
var hadir := {}         # id -> "H" / "I" / "A"
var catat := {}
var perhatian := 70.0
var skor := []
var kenangan := []
var hasil := {}
var _atas: HBoxContainer
var _bar: Ui.Bar
var _isi: Control
var _sub: Control
var _subl: Label
var _subn: Label
var _gel := {}          # gelembung kejadian aktif
var _lapis := Control.new()
var _papan: Label3D
var _kt: Array = []
var _rng := RandomNumberGenerator.new()
var topik := ""
var siap := {}
var metode := "ceramah"
var paham := {}

func siapkan(utama: Node) -> void: u = utama; set_anchors_and_offsets_preset(PRESET_FULL_RECT); theme = Ui.tema(); mouse_filter = MOUSE_FILTER_STOP; visible = false
func _kam(p: Vector3, l: Vector3, f: float, t := .9) -> void:
	var c: Camera3D = u.pemain.cam; var ke := Transform3D(Basis.looking_at(l - p), p)
	if t <= 0 or not Setelan.v.gerak_kamera: _tw_baru().kill(); c.global_transform = ke; c.fov = f; return
	var tw := _tw_baru().set_parallel().set_trans(Tween.TRANS_SINE); var a := c.global_transform; tw.tween_method(func(x: float): c.global_transform = a.interpolate_with(ke, x), 0.0, 1.0, t); tw.tween_property(c, "fov", f, t)
var _tw: Tween
func _tw_baru() -> Tween:
	## hanya satu gerak kamera pada satu waktu; dua gerak sekaligus membuat gambar melompat-lompat
	if _tw: _tw.kill()
	_tw = create_tween()
	return _tw
func _depan(t := .9) -> void: _kam(Vector3(-3.55, 2.12, -34.5), Vector3(1.7, .72, -35.55), 64, t)
func _murid(id: String) -> Npc: return u.npc[id]
func _dekat(id: String, t := .8) -> void: var h := _murid(id).kepala(); _kam(h + Vector3(-1.25, .16, .42), h + Vector3(0, -.10, -.22), 40, t)
func _tidur(d: float) -> void: await get_tree().create_timer(d * (.04 if bot else 1.0)).timeout
var _lewat := false
func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed: _lewat = true
func _unhandled_input(e: InputEvent) -> void: if visible and (e.is_action_pressed("aksi") or e.is_action_pressed("lompat")): _lewat = true
func _baca(d: float) -> void:
	## jeda membaca subtitle; ketukan di layar mempercepatnya
	var t := 0.0; _lewat = false; d *= .04 if bot else 1.0
	while t < d and not (_lewat and t > .25):
		if not u.menu.visible: t += get_process_delta_time()
		await get_tree().process_frame

func jalankan() -> Dictionary:
	visible = true; u.sesi_aktif = true; u.jam_beku = true; _rng.seed = hash("%s%d" % [Game.S.nama, Game.S.hari]); m = u.mapel_data(); siap = Game.S.siap if Game.S.siap.get("hari", 0) == Game.S.hari else {}; topik = m.topik[int(siap.get("topik", (int(Game.S.hari) - 1) % m.topik.size()))]; hadir.clear(); catat.clear(); skor.clear(); kenangan.clear(); perhatian = 66.0 + (6 if siap else -6) + Game.S.mengajar * .08; if Game.flag("kerupuk"): perhatian += 8; Game.S.flag.erase("kerupuk"); kenangan.append("Kerupuk pagi itu habis dalam empat menit.")
	for id in Game.MURID: hadir[id] = "H"; paham[id] = 0.0
	_absen_hari(); _bangun(); _tempat(); var mulai: float = maxf(Game.S.jam, 7.5); Game.S.jam = mulai; var telat := mulai > 7.75
	if telat: perhatian -= 8; Game.ubah("reputasi", -3, false)
	await _buka(telat); await _presensi(); await _materi(); await _tanya(); await _latihan(); await _umpan(); await _tutup(); u.sesi_aktif = false; u.jam_beku = false; _bersihkan(); visible = false; return hasil

func _absen_hari() -> void:
	match int(Game.S.hari):
		1: hadir.putri = "I"; hadir.rangga = "T"
		2: hadir.bagas = "H"; hadir.sari = "I"; hadir.rangga = "T" if not Game.misi_selesai("rangga") else "H"
		3: hadir.rangga = "H" if Game.misi_selesai("rangga") else "A"; hadir.dimas = "I"
		_: hadir[Game.MURID[_rng.randi() % 10]] = "I"; if _rng.randf() < .4: hadir[Game.MURID[_rng.randi() % 10]] = "A"

func _bangun() -> void:
	Ui.bersih(self); add_child(Ui.kabut(Vector2(0, 0), Vector2(0, .19), .94, Color(.022, .034, .030), .86)); _atas = Ui.hbox(18); _atas.set_anchors_and_offsets_preset(PRESET_TOP_WIDE); _atas.offset_left = 28; _atas.offset_right = -28; _atas.offset_top = 8; _atas.offset_bottom = 52; add_child(_atas); _lapis = Control.new(); _lapis.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _lapis.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_lapis); _isi = Control.new(); _isi.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _isi.mouse_filter = MOUSE_FILTER_IGNORE; add_child(_isi)
	_sub = Ui.kotak_sub()
	add_child(_sub)
	var v: VBoxContainer = _sub.get_node("isi")
	_subn = Ui.bayangan(Ui.label("", 17, Ui.KUNYIT, "Jakarta-Bold"))
	v.add_child(_subn)
	_subl = Ui.bayangan(Ui.label("", int(22 * Setelan.v.subtitle), Ui.KERTAS, "Jakarta-Regular", true))
	v.add_child(_subl)
	_sub.visible = false
	if _papan == null: _papan = Label3D.new(); _papan.font = Ui.huruf("Kalam"); _papan.pixel_size = .0032; _papan.font_size = 64; _papan.modulate = Color(.93, .94, .90, .92); _papan.outline_size = 0; _papan.width = 860; _papan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _papan.shaded = false; _papan.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; u.dunia.add_child(_papan); _papan.global_position = u.dunia.mark("kelas.papan") + Vector3(.012, .06, 0); _papan.rotation.y = PI / 2
	_papan.text = ""
func _fase(i: int) -> void:
	Ui.bersih(_atas); Ui.bersih(_isi); _sub.visible = false
	for k in FASE.size(): var l := Ui.label(FASE[k], 15 if k != i else 18, Ui.KUNYIT if k == i else (Ui.hijau() if k < i else Color(Ui.REDUP, .7)), "Jakarta-Bold" if k == i else "Jakarta-Regular"); l.size_flags_vertical = SIZE_SHRINK_CENTER; _atas.add_child(l)
	_atas.add_child(Ui.isi(Control.new())); var ik := Ui.Ikon.new("murid", 20, Ui.REDUP); ik.size_flags_vertical = SIZE_SHRINK_CENTER; _atas.add_child(ik); var l2 := Ui.label("Perhatian", 15, Ui.REDUP); l2.size_flags_vertical = SIZE_SHRINK_CENTER; _atas.add_child(l2); _bar = Ui.bar(perhatian, Ui.hijau(), 150, 6); _bar.size_flags_vertical = SIZE_SHRINK_CENTER; _atas.add_child(_bar); var bj := Ui.tombol_ikon("jeda", func(): u.menu.jeda_kelas(), 44); _atas.add_child(bj)

func _tempat() -> void:
	var kr: Dictionary = u.kursi; for id: String in Game.MURID: var n := _murid(id); n.tahan += 1; n.jalur = []; n.tiba = true; var ada: bool = hadir[id] == "H"; n.visible = ada; n.process_mode = Node.PROCESS_MODE_INHERIT; if ada: _duduk(id, "", true)
	var t: Tokoh = u.pemain.tokoh; u.pemain.cam_bebas = true; u.pemain.global_position = Vector3(-3.15, .42, -37.0); t.rotation.y = PI / 2; t.visible = true; t.main("idle"); _depan(0); Sfx.suasana({"kelas": .5, "siang": .15, "hujan": .35 if u.dunia.langit.rain_amt > .1 else 0.0})

func _duduk(id: String, a := "", langsung := false) -> void:
	var n := _murid(id); var s: Dictionary = u.dunia.data.seats[int(u.kursi[id])]; n.global_position = Dunia.V(s.p); n.rotation.y = deg_to_rad(s.yaw); n.duduk(a if a else ["sit", "sit", "sit_santai", "sit"][absi(hash(id)) % 4], .45, langsung); n.lihat = u.pemain.tokoh; n.ekspresi("")

func _ubah_perhatian(d: float) -> void: perhatian = clampf(perhatian + d, 5, 100); if is_instance_valid(_bar): _bar.nilai = perhatian; _bar.warna = Ui.hijau() if perhatian > 50 else (Ui.KUNYIT if perhatian > 28 else Ui.merah())
func _tambah(id: String, x: float) -> void: paham[id] += x
func _semua(x: float) -> void: for id in hadir: if hadir[id] == "H": paham[id] += x * (.55 + perhatian / 160.0)

func _kata(w: String, t: String, tunggu := true) -> void:
	_sub.visible = true; _subn.text = str(Game.S.nama) if w == "aku" else Game.NPC.get(w, ""); _subn.visible = _subn.text != ""; _subl.text = Game.isi(t); var tk: Tokoh = u.pemain.tokoh if w == "aku" else u.npc.get(w); if tk: tk.ucap(t); if w == "aku" and not tk.anim.begins_with("sit"): tk.main("talk1")
	if tunggu: await _baca(clampf(t.length() * .05, 1.4, 5.0)); if w == "aku" and tk.anim == "talk1": tk.main("idle")

func _pilih(j: String, o: Array, acak := false) -> int:
	## o: [[teks, keterangan?], ...] -> indeks asli
	Ui.bersih(_isi); var ix: Array = range(o.size()); if acak: for i in range(o.size() - 1, 0, -1): var k := _rng.randi() % (i + 1); var t: int = ix[i]; ix[i] = ix[k]; ix[k] = t
	var p := Ui.panel(20, Color(.035, .052, .046, .84), 18); p.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT); p.offset_right = -22; p.offset_left = -560; p.grow_vertical = GROW_DIRECTION_BOTH; _isi.add_child(p); var v := Ui.vbox(9); p.add_child(v); v.add_child(Ui.label(Game.isi(j), 21, Ui.KERTAS, "Lora-SemiBold", true)); var bs: Array = []
	for i: int in ix: var t: String = Game.isi(o[i][0]) + ("\n" + o[i][1] if o[i].size() > 1 and o[i][1] is String else ""); var b := Ui.opsi(t, func(): _p.emit(i)); v.add_child(b); bs.append(b)
	if not Setelan.sentuh() and bs: Ui.fokus(bs[0], .24)
	var r: int
	if bot: await get_tree().process_frame; r = u.bot_opsi(o)
	else: r = await _p
	Ui.bersih(_isi); return r

# ---------- 1 buka ----------
func _buka(telat: bool) -> void:
	_fase(0); Sfx.main("bel", -6); await _kata("", "Bel masuk berbunyi. %s" % ("Kamu terlambat. Kelas sudah gaduh." if telat else "Sepuluh kursi, tidak semuanya terisi."))
	if u.dunia.langit.rain_amt > .1 and not Game.flag("atap_beres"): await _bocor()
	var r := await _pilih("Bagaimana kamu membuka kelas?", [["Salam, doa bersama, lalu tanya kabar", "Tenang dan hangat"], ["Cerita pemantik tentang %s" % topik.to_lower(), "Membuat penasaran"], ["Langsung ke pelajaran", "Menghemat lima menit"]]); u.pemain.tokoh.main("greet", "idle")
	match r:
		0: _ubah_perhatian(8); await _kata("aku", "Selamat pagi. Sebelum mulai, ada kabar apa pagi ini?"); await _suara("dimas" if hadir.dimas == "H" else "fajar", "Kabarnya lapar, {sapa}!"); skor.append(.95)
		1: _ubah_perhatian(11); Game.ubah("energi", -2); await _kata("aku", "Tadi pagi, di jalan, saya menemukan sesuatu yang ada hubungannya dengan pelajaran kita."); await _suara("melati", "Menemukan apa, {sapa}?"); skor.append(1.0)
		2: _ubah_perhatian(-4); await _kata("aku", "Buka bukunya. Kita langsung mulai."); skor.append(.55)
	Game.waktu(5)

func _suara(id: String, t: String, a := "") -> void:
	if hadir.get(id, "") != "H": return
	var n := _murid(id); if a: n.duduk(a, .45)
	n.ekspresi("senyum"); _dekat(id); await _tidur(.5); await _kata(id, t); n.ekspresi(""); _depan(.7)

func _bocor() -> void:
	Sfx.main("tetes", -2); _kam(Vector3(.6, 1.7, -36.6), Vector3(3.2, 1.3, -38.7), 50); await _kata("bagas", "{sapa}, mejaku basah lagi."); var r := await _pilih("Air menetes dari plafon yang bolong, tepat di dekat bangku Bagas.", [["Pindahkan Bagas dan geser embernya bersama-sama", "Lima menit, semua ikut membantu"], ["Beri Bagas jaketmu untuk mengeringkan meja", "Kamu yang kedinginan"], ["Minta dia bertahan sampai istirahat", "Pelajaran tidak tertunda"]])
	match r:
		0: _ubah_perhatian(5); Game.waktu(5); Game.ubah_rel("bagas", 4); kenangan.append("Satu kelas menggeser satu ember. Entah kenapa, itu jadi bagian yang paling riang.")
		1: Game.ubah("energi", -5); Game.ubah_rel("bagas", 6); _ubah_perhatian(3); kenangan.append("Jaketmu pulang basah, tapi buku Bagas tidak.")
		2: _ubah_perhatian(-7); Game.ubah_rel("bagas", -5); _tambah("bagas", -3)
	if not Game.S.misi.has("atap"): Game.misi_mulai("atap")
	_depan()

# ---------- 2 presensi ----------
func _presensi() -> void:
	_fase(1); _depan(); await _kata("aku", "Saya absen dulu. Yang dipanggil, angkat tangan.", true); var benar := 0
	for id: String in Game.MURID:
		var st: String = hadir[id]; var n := _murid(id); _sub.visible = true; _subn.visible = true; _subn.text = str(Game.S.nama); _subl.text = Game.NPC[id] + "?"; u.pemain.tokoh.ucap("nama"); await _tidur(.45)
		if st == "H": n.duduk("sit_hand", .45); n.ekspresi("senyum"); n.ucap("hadir"); _subn.text = Game.NPC[id]; _subl.text = Game.isi(["Hadir, {sapa}!", "Ada, {sapa}.", "Hadir!"][absi(hash(id)) % 3])
		elif st == "I": _subn.text = Game.NPC[["yohanes", "aisyah", "nabila", "melati"].filter(func(x): return hadir[x] == "H")[0]]; _subl.text = Game.isi("%s izin, {sapa}. Suratnya di meja." % Game.NPC[id])
		else: _subn.visible = false; _subl.text = "Tidak ada jawaban. Bangkunya kosong."
		var ks := await _absen_tombol(id); catat[id] = ks; if ks == ("A" if st == "T" else st): benar += 1
		elif not bot: Sfx.main("salah", -14)
		if st == "H": _duduk(id)
	skor.append(benar / 10.0); Game.waktu(5); _sub.visible = false
	if benar < 10: Game.notif.emit("Ada %d catatan presensi yang tidak sesuai." % (10 - benar), "buruk")

func _absen_tombol(id: String) -> String:
	Ui.bersih(_isi); var p := Ui.panel(16, Color(.035, .052, .046, .84), 18); p.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT); p.offset_right = -22; p.offset_left = -300; p.grow_vertical = GROW_DIRECTION_BOTH; _isi.add_child(p); var v := Ui.vbox(8); p.add_child(v); v.add_child(Ui.label("Presensi", 15, Ui.REDUP)); v.add_child(Ui.label("%d. %s" % [Game.MURID.find(id) + 1, Game.NPC[id]], 24, Ui.KERTAS, "Kalam")); for x in [["Hadir", 0], ["Izin / sakit", 1], ["Tanpa kabar", 2]]: v.add_child(Ui.tombol(x[0], func(): _p.emit(x[1])))
	var r: int
	if bot: await get_tree().process_frame; r = {"H": 0, "I": 1, "A": 2, "T": 2}[hadir[id]]
	else: r = await _p
	return ["H", "I", "A"][r]

# ---------- 3 materi & kelola kelas ----------
func _materi() -> void:
	_fase(2); var o: Array = []; for k in METODE: o.append([METODE[k][0], METODE[k][1] + ". Energi -%d" % METODE[k][3]])
	var r := await _pilih("Topik: %s. Metode apa yang kamu pakai?" % topik, o); metode = METODE.keys()[r]; var mt: Array = METODE[metode]; Game.ubah("energi", -mt[3]); _papan.text = ""; var t: Tokoh = u.pemain.tokoh; _kam(Vector3(2.6, 1.72, -34.4), Vector3(-3.4, 1.35, -36.5), 44); t.global_position = Vector3(-3.45, .42, -36.9); t.rotation.y = -PI / 2; t.main("write"); Sfx.main("tulis", -6); _tulis(topik); await _kata("", m.metode[metode]); await _tulis_usai(); await _tidur(.6); t.rotation.y = PI / 2; t.position = Vector3.ZERO; t.main({"ceramah": "explain", "demonstrasi": "point", "diskusi": "talk2", "latihan": "explain", "kelompok": "explain"}[metode]); _depan(); await _kelola(mt)
	if hadir.rangga == "T": await _rangga_telat()
	_semua(5.0 * mt[4] * (1.12 if siap.get("fokus", -1) == 1 else 1.0)); if siap.get("media", 0) == 2: _semua(1.2)
	if metode == "kelompok": for id in ["fajar", "rangga", "bagas", "dimas"]: if hadir[id] == "H": _tambah(id, 2)
	skor.append(clampf(perhatian / 85.0, 0, 1)); Game.waktu(20)

var _menulis := false
func _tulis(teks: String) -> void:
	## huruf muncul mengikuti ujung kapur; telapak menempel di papan lewat IK tangan
	_menulis = true
	var t: Tokoh = u.pemain.tokoh
	var pusat: Vector3 = _papan.global_position
	var lama := clampf(teks.length() * .07, 1.4, 3.2)
	var k := 0.0
	while k < 1.0 and _menulis:
		k = minf(1.0, k + get_process_delta_time() / (lama if not bot else .1))
		_papan.text = teks.substr(0, int(ceilf(k * teks.length())))
		# goresan kecil naik turun di jangkauan lengan; badan membelakangi kamera
		var g := Vector3(pusat.x + .035, pusat.y + .05 + sin(k * lama * 17.0) * .035, t.global_position.z - .34 + k * .46 + sin(k * lama * 11.0) * .02)
		t.raga.pegang["R"] = [Transform3D(Basis.IDENTITY, g), minf(1.0, minf(k, 1.0 - k) * 7.0), true]
		await get_tree().process_frame
	t.raga.pegang.erase("R")
	_papan.text = teks
	_menulis = false

func _tulis_usai() -> void:
	while _menulis: await get_tree().process_frame

func _kelola(mt: Array) -> void:
	## waktu nyata: penjelasan berjalan, gelembung muncul di atas murid, pemain memilih tanggapan
	_sub.visible = true; _subn.visible = false; _subl.text = Ui.kata("Jelaskan materi sambil membaca suasana kelas. Ketuk gelembung di atas murid."); var pg := Ui.bar(0, Ui.KUNYIT, 420, 8); pg.set_anchors_and_offsets_preset(PRESET_CENTER_TOP); pg.offset_left = -210; pg.offset_right = 210; pg.offset_top = 70; pg.offset_bottom = 78; _isi.add_child(pg); var t := 0.0; var dur := 3.0 if bot else 38.0; var nx := 2.0 if not bot else .3; var ditangani := 0; _gel.clear()
	while t < dur:
		var d := get_process_delta_time(); await get_tree().process_frame
		if _gel.has("menu") or u.menu.visible: continue   # waktu berhenti saat memilih tanggapan atau saat dijeda
		t += d; nx -= d; pg.nilai = t / dur * 100; _ubah_perhatian(-d * .62 * mt[2])
		if t > 6: _sub.visible = false
		if nx <= 0 and _gel.size() < 3:
			nx = _rng.randf_range(3.0, 5.2) * lerpf(.75, 1.2, perhatian / 100.0); var ks := Game.MURID.filter(func(i): return hadir[i] == "H" and not _gel.has(i))
			if ks: var id: String = ks[_rng.randi() % ks.size()]; var jn: String = _jenis(id); _munculkan(id, jn)
		for id: String in _gel.keys():
			if id == "menu": continue
			var g: Dictionary = _gel[id]; g.t += d; var c: Camera3D = u.pemain.cam; g.b.position = (c.unproject_position(_murid(id).kepala() + Vector3(0, .24, 0)) - _lapis.global_position - Vector2(30, 64)).clamp(Vector2(8, 64), _lapis.size - Vector2(70, 130)); g.b.modulate.a = 1.0 if g.t < 6 else .5 + .5 * absf(sin(g.t * 6)); if bot and g.t > .1: _tanggapi(id); continue
			if g.t > 9: _lepas(id); _ubah_perhatian(-6); _tambah(id, -1.5)
	for id: String in _gel.keys(): if id != "menu": _lepas(id)
	_gel.clear(); Ui.bersih(_isi); u.pemain.tokoh.main("idle")

func _jenis(id: String) -> String:
	if id == "rangga" and _rng.randf() < .6: return "tidur"
	if id in ["dimas", "fajar"] and _rng.randf() < .5: return "obrol"
	return ["obrol", "bingung", "tangan", "tidur"][[0, 1, 1, 2, 2, 3][_rng.randi() % 6]]

func _munculkan(id: String, j: String) -> void:
	var k: Array = KEJADIAN[j]; var n := _murid(id); n.duduk(k[1], .45); n.ekspresi(k[2]); if j in ["obrol", "tidur"]: n.lihat = null
	var b := Button.new(); b.custom_minimum_size = Vector2(60, 60); b.focus_mode = FOCUS_NONE; for z in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(z, Ui.kotak(Ui.KERTAS if z == "normal" else Ui.KUNYIT, 30, 0))
	var ik := Ui.Ikon.new(k[0], 32, Ui.TINTA); b.add_child(ik); ik.position = Vector2(14, 14); _lapis.add_child(b); b.pressed.connect(_tanggapi.bind(id)); _gel[id] = {"b": b, "t": 0.0, "j": j}; Sfx.main("pop", -14)

func _lepas(id: String) -> void: if _gel.has(id): _gel[id].b.queue_free(); _gel.erase(id); _duduk(id)

func _tanggapi(id: String) -> void:
	if _gel.has("menu") or not _gel.has(id): return
	_gel["menu"] = true; var j: String = _gel[id].j; var o: Array = KEJADIAN[j][3]; var ket: String = {"obrol": "asyik mengobrol", "tidur": "menahan kantuk", "bingung": "terlihat bingung", "tangan": "mengangkat tangan"}[j]; _lapis.visible = false; var simpan: Array = _isi.get_children(); for c in simpan: _isi.remove_child(c)
	_dekat(id, .5); var r := await _pilih("%s %s." % [Game.NPC[id], ket], o.map(func(x): return [x[0]]), true); for c in simpan: _isi.add_child(c)
	_ubah_perhatian(o[r][1]); _tambah(id, o[r][2]); if o[r][2] >= 2: Game.S.rel[id] = clampi(Game.rel(id) + 1, 0, 100)
	if o[r][1] < 0: Sfx.main("salah", -14)
	_lepas(id); _lapis.visible = true; _depan(.5); await _tidur(.4); _gel.erase("menu")

func _rangga_telat() -> void:
	var n := _murid("rangga"); hadir.rangga = "H"; n.visible = true; n.global_position = u.dunia.node_pos("k_in"); n.rotation.y = PI; n.lihat = u.pemain.tokoh; n.main("idle"); n.ekspresi("ragu"); Sfx.main("ketuk", -4); _kam(Vector3(-2.2, 1.65, -35.6), n.global_position + Vector3(0, 1.25, 0), 42); await _kata("rangga", "...Permisi, {sapa}. Maaf terlambat.")
	var r := await _pilih("Rangga berdiri di pintu. Sepatunya basah dan berlumpur.", [["Duduklah. Nanti istirahat kita bicara sebentar.", "Tanpa mempermalukan"], ["Ceritakan dulu kenapa kamu terlambat.", "Seluruh kelas mendengar"], ["Berdiri di luar sampai jam kedua.", "Aturan tetap aturan"]])
	match r:
		0: Game.ubah_rel("rangga", 7); _ubah_perhatian(3); await _kata("rangga", "...Iya, {sapa}. Terima kasih."); kenangan.append("Rangga duduk dengan sepatu berlumpur, dan menyalin semua yang ada di papan.")
		1: Game.ubah_rel("rangga", -4); await _kata("rangga", "...Tidak apa-apa, {sapa}. Kesiangan saja."); n.ekspresi("sedih")
		2: Game.ubah_rel("rangga", -9); _ubah_perhatian(-8); hadir.rangga = "L"; await _kata("rangga", "Baik, {sapa}."); kenangan.append("Dari jendela, terlihat Rangga menghitung tetes air di teras.")
	if hadir.rangga == "H":
		var tj := Dunia.V(u.dunia.data.seats[int(u.kursi.rangga)].p); n.jalur = PackedVector3Array([Vector3(-1.6, .3, -34.8), Vector3(1.95, .3, -34.8), Vector3(tj.x + .3, .3, -34.75), tj]); n.lihat = null; n.tiba = false; n.kecepatan = 1.2; _depan(); var b := 0.0
		while not n.tiba and b < 9: b += get_process_delta_time(); await get_tree().process_frame
		_duduk("rangga", "sit_write"); catat.rangga = "H"
	else: n.visible = false; catat.rangga = "A"
	Game.set_flag("tahu_rangga"); if not Game.S.misi.has("rangga"): Game.misi_mulai("rangga")

# ---------- 4 tanya jawab ----------
func _tanya() -> void:
	_fase(3); var qa: Array = m.qa.duplicate(); var ps: Array = ["melati", "fajar", "sari", "yohanes", "bagas", "aisyah", "rangga", "nabila", "dimas"].filter(func(i): return hadir[i] == "H"); var n := 3 if metode == "diskusi" else 2; var bn := 0.0; var g := int(Game.S.hari) - 1
	for i in n:
		var q: Dictionary = qa[(g + i) % qa.size()]; var id: String = ps[(g * 2 + i) % ps.size()]; var s := _murid(id); s.duduk("sit_hand", .45); _dekat(id); await _tidur(.4); await _kata(id, q.t, false); var r := await _pilih(Game.NPC[id] + ": \"" + q.t + "\"", q.o.map(func(x): return [x[0]]), true); var ok: bool = q.o[r][1] == 1; bn += 1.0 if ok else 0.0; s.ekspresi("senyum" if ok else "ragu"); s.duduk("sit", .45); Sfx.main("benar" if ok else "salah", -10); await _kata(id, q.o[r][2]); _ubah_perhatian(5 if ok else -4); _tambah(id, 5 if ok else -1); _semua(1.6 if ok else 0.0); _duduk(id)
	skor.append(bn / n); Game.waktu(10); _depan()

# ---------- 5 latihan (aktivitas mapel) ----------
func _latihan() -> void:
	_fase(4); _kam(Vector3(-3.4, 2.15, -34.0), Vector3(3.2, .55, -40.2), 66); for id in hadir: if hadir[id] == "H": _murid(id).duduk("sit_write", .45)
	u.pemain.tokoh.main("explain"); var a := Aktivitas.buat(m.aktivitas, u.mapel_semua, hash("%d%s" % [Game.S.hari, m.id])); _isi.add_child(a); if bot: u.bot_aktivitas(a)
	var s: float = await a.selesai; Ui.bersih(_isi); skor.append(s); _semua(7.0 * s); _ubah_perhatian(6 * s - 2); hasil["aktivitas"] = s; Game.waktu(15); _depan()

# ---------- 6 umpan balik ----------
func _umpan() -> void:
	_fase(5); var ks: Array = m.koreksi; var ps: Array = ["sari", "fajar", "bagas", "yohanes", "nabila"].filter(func(i): return hadir[i] == "H"); var bn := 0.0; var g := (int(Game.S.hari) - 1) * 2; var n := 3
	for i in n:
		var k: Array = ks[(g + i * (1 if i < 2 else 3)) % ks.size()]; var id: String = ps[(i + g) % ps.size()]; var r := await _kertas(id, k); var tepat: bool = (r == 0) == (k[2] == 1); bn += 1.0 if tepat else 0.0
		if not tepat: Sfx.main("salah", -8); await _kata("", "Kamu memeriksa ulang. Ternyata %s" % ("jawabannya sudah benar." if k[2] == 1 else str(k[3]).to_lower() + ".")); continue
		Sfx.main("benar", -8)
		if k[2] == 1: _tambah(id, 2); continue
		var f := await _pilih("%s. Bagaimana kamu menyampaikannya kepada %s?" % [k[3], Game.NPC[id]], [["Tunjukkan bagian yang sudah benar, lalu letak kelirunya", "Butuh satu menit lebih lama"], ["Tulis jawaban yang benar di bukunya", "Cepat"], ["Coret, minta ulang semua", "Tegas"]], true); _tambah(id, [6, 2, -1][f] * (1.25 if siap.get("fokus", -1) == 2 else 1.0)); Game.S.murid[id].minat = clampf(Game.S.murid[id].minat + [5, 0, -4][f], 0, 100); if f == 0: _dekat(id, .5); _murid(id).ekspresi("senyum"); await _kata(id, "Oh... berarti yang ini sudah betul ya, {sapa}?"); kenangan.append("%s menutup bukunya pelan, seperti menyimpan sesuatu." % Game.NPC[id]); _depan(.6)
	skor.append(bn / n); Game.waktu(10)

func _kertas(id: String, k: Array) -> int:
	Ui.bersih(_isi); var p := Ui.kertas(28); p.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT); p.offset_right = -30; p.offset_left = -520; p.grow_vertical = GROW_DIRECTION_BOTH; p.rotation_degrees = -.8; _isi.add_child(p); var v := Ui.vbox(10); p.add_child(v); v.add_child(Ui.label("Nama: " + Game.NPC[id], 20, Color("35508a"), "Kalam")); v.add_child(Ui.label(k[0], 22, Ui.TINTA, "Jakarta-SemiBold", true)); v.add_child(Ui.label("Jawab: " + str(k[1]), 32, Color("35508a"), "Kalam", true)); var h := Ui.hbox(); v.add_child(h); h.add_child(Ui.isi(Ui.tombol("Benar", func(): _p.emit(0)))); h.add_child(Ui.isi(Ui.tombol("Perlu diperbaiki", func(): _p.emit(1))))
	var r: int
	if bot: await get_tree().process_frame; r = 0 if k[2] == 1 else 1
	else: r = await _p
	Ui.bersih(_isi); return r

# ---------- 7 tutup ----------
func _tutup() -> void:
	_fase(6); u.pemain.tokoh.main("talk1"); var r := await _pilih("Lima menit terakhir.", [["Minta tiap anak menyebut satu hal yang dipahami", "Refleksi bersama"], ["Beri satu soal untuk dibawa pulang", "Latihan di rumah"], ["Akhiri dengan ucapan terima kasih", "Sederhana"]])
	match r:
		0: _semua(2); _ubah_perhatian(4); skor.append(1.0); await _suara("fajar" if hadir.fajar == "H" else "aisyah", "Saya paham... bahwa saya belum paham bagian tengah. Boleh, {sapa}?", "sit_hand"); kenangan.append("Fajar berani bilang bagian mana yang belum ia pahami.")
		1: _semua(1.5); skor.append(.85); await _suara("dimas" if hadir.dimas == "H" else "nabila", "Satu saja ya, {sapa}. Janji satu.")
		2: skor.append(.8); await _kata("aku", "Terima kasih sudah belajar hari ini. Hati-hati di jalan nanti.")
	Game.waktu(5); Sfx.main("bel", -6); var s := 0.0; for x in skor: s += x
	s /= skor.size(); var hd := 0; var iz := 0; var al := 0
	for id: String in Game.MURID:
		var st: String = catat.get(id, "A"); if st == "H": hd += 1
		elif st == "I": iz += 1
		else: al += 1
		var md: Dictionary = Game.S.murid[id]; if hadir[id] == "H": md.hadir += 1; md.paham = clampf(md.paham + paham[id] * .55, 0, 100); md.minat = clampf(md.minat + (perhatian - 55) * .08 + (1.5 if siap.get("fokus", -1) == 0 else 0.0), 0, 100); md.nilai.append(int(clampf(48 + paham[id] * 1.8 + md.paham * .25, 20, 100)))
		else: md.absen += 1
	hasil = {"topik": topik, "metode": METODE[metode][0].to_lower(), "hadir": hd, "izin": iz, "alpa": al, "skor": s, "perhatian": perhatian, "kenangan": kenangan[-1] if kenangan else "Kelas berjalan biasa saja. Biasa juga patut disyukuri."}; Game.S.hasil[str(int(Game.S.hari))] = hasil; Game.ubah("mengajar", 1.5 + 2.5 * s); Game.ubah("energi", -6); Game.ubah("stres", 4 - 9 * s); Game.ubah("reputasi", (s - .5) * 8); await _laporan(s)

func _laporan(s: float) -> void:
	Ui.bersih(_isi); var p := Ui.panel(26); p.custom_minimum_size.x = 660; var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(PRESET_FULL_RECT); c.offset_top = 50; _isi.add_child(c); c.add_child(p); _sub.visible = false; var v := Ui.vbox(10); p.add_child(v); v.add_child(Ui.judul("Pelajaran selesai")); v.add_child(Ui.label(hasil.kenangan, 19, Ui.REDUP, "Lora-Italic", true)); var g := Ui.grid(3, 10); v.add_child(g)
	for i in FASE.size(): g.add_child(Ui.label(FASE[i], 16)); g.add_child(Ui.isi(Ui.bar(skor[i] * 100, Ui.hijau() if skor[i] > .6 else Ui.KUNYIT, 240, 9))); g.add_child(Ui.label(["Perlu diulang", "Cukup", "Baik"][0 if skor[i] < .45 else (1 if skor[i] < .75 else 2)], 15, Ui.REDUP))
	var top := Game.MURID.filter(func(i): return hadir[i] == "H"); top.sort_custom(func(a, b): return paham[a] > paham[b]); v.add_child(Ui.label("Paling berkembang hari ini: %s dan %s." % [Game.NPC[top[0]], Game.NPC[top[1]]], 18, Ui.KERTAS, "Jakarta-SemiBold", true)); v.add_child(Ui.tombol("Selesai", func(): _p.emit(0), true)); _depan()
	if bot: await get_tree().process_frame
	else: await _p

func _bersihkan() -> void:
	_tw_baru().kill(); Ui.bersih(self); u.pemain.cam_bebas = false; for id: String in Game.MURID: var n := _murid(id); n.tahan = maxi(0, n.tahan - 1); n.lihat = null; n.ekspresi(""); n.kecepatan = 1.0; n.idx = -1; n.segarkan(Game.S.jam, true)
	u.pemain.taruh(Vector3(-2.6, .42, -35.2), PI / 2)
