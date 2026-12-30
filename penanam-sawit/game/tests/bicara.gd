extends DasarUji
## Uji percakapan bebas: isi datanya, jawaban menurut keadaan, ingatan antarhari, akibat kata kasar, jendela mengobrol, dan jalan bersama.

const SAPA := ["bu_lilis", "vina", "pak_tani", "kai_usman", "haqi", "bang_dito"]


func _c() -> Dictionary:
	return Bicara.konteks(func(_x): return "Pasar Desa")


func _murid(gaya: String) -> String:
	for d in Db.folk.orang:
		if NpcLogic.gaya(d) == gaya: return d.id
	return ""


func _semua_teks(x: Variant, out: Array) -> Array:
	if x is String: out.append(x)
	elif x is Array: for y in x: _semua_teks(y, out)
	elif x is Dictionary: for y in x.values(): _semua_teks(y, out)
	return out


func uji_data() -> bool:
	var b: Dictionary = Db.bicara
	for k in Db.paham.niat:
		if k in ["harga", "sawit", "cuaca", "jalan", "kerja", "gosip", "diri", "aku"]: continue
		yes(b.jawab.has(k), "niat %s punya jawaban" % k)
	for k in b.balik:
		for x in b.balik[k]: yes(x[0].contains("?") and x[1].size() >= 2 and x[1].all(func(o): return o.size() == 3), "pertanyaan balasan " + k)
	for x in b.saran:
		var p := Paham.baca(x.kunci_kata)
		var niat: String = p.niat if p.niat != "" else ("tahu" if not Bicara._tahu(p.kata).is_empty() else "")
		yes(niat != "", "contoh \"%s\" dimengerti" % x.teks)
	for e in b.tahu: yes(e.kunci_kata.size() >= 3 and e.jawab.size() >= 1, "pengetahuan " + e.id)
	for k in b.suasana: yes(Db.batin.emosi.has(k) or Db.batin.butuh.has(k), "suasana " + k)
	for x in b.fakta: yes(x.ingat.all(func(t): return t.contains("{0}")) and x.terima.all(func(t): return t.contains("{0}")), "fakta " + x.id)
	return true


## Setiap niat dan setiap orang mendapat jawaban utuh tanpa isian yang tertinggal.
func uji_semua_menjawab() -> bool:
	var g := game()
	var s := g.s
	s.hour = 10.0
	var kalimat := ["halo", "apa kabar?", "makasih ya", "maaf", "kamu keren", "wkwkwk", "punya tebak-tebakan?", "aku lagi sedih", "aku senang banget", "harga sawit berapa?", "harga pupuk berapa", "besok hujan ga?", "kopdes di mana", "di mana ya", "pak tani di mana", "ada lowongan?", "pinjam uang dong", "aku laper", "ayo nongkrong", "ada gosip?", "kamu siapa?", "hobimu apa", "umur kamu berapa", "cita-citamu apa", "keluargamu siapa aja", "kamu kenal aku?", "aku suka kamu, pacaran yuk", "semangat ya", "minta nasihat", "bahagia itu apa", "pilih siapa di pemilu", "kamu robot?", "sekolahnya gimana", "aku demam", "lihat toktok ku?", "dadah", "kapan panen", "cara pupuk", "banyak gulma", "mutasi itu apa", "qwerty zxcvb", "iya", "nggak", "terus?", "?!", "beli motor di mana", "hutan ada apa"]
	for id in SAPA + [_murid("murid_sd"), _murid("murid_sma")]:
		for t in kalimat:
			var r := Bicara.jawab(g, id, t, _c())
			yes(not r.teks.is_empty() and r.teks.all(func(x): return x is String and x.length() > 1), "%s menjawab \"%s\"" % [id, t])
			for x in r.teks: yes(not x.contains("{") and not x.contains("  "), "%s, \"%s\": %s" % [id, t, x])
			yes(r.raut in ["biasa", "senang", "cemas", "marah", "kaget"], "raut " + r.raut)
			for a in r.aksi: yes(a[0] != "" and a[1] in ["tandai", "janji", "kerja", "temani"], "tindakan %s" % [a])
			Batin.isi(s, id).j = 0.0
	return true


func uji_menurut_keadaan() -> bool:
	var g := game()
	var s := g.s
	s.hour = 10.0
	s.weather = "cerah"
	s.weather_next = "deras"
	yes(Bicara.jawab(g, "vina", "besok hujan?", _c()).teks[0].to_lower().contains("hujan deras"), "ramalan sesuai cuaca besok")
	s.market.d = 1.25
	var naik: String = Bicara.jawab(g, "vina", "harga tandan berapa", _c()).teks[0]
	s.market.d = 0.8
	var turun: String = Bicara.jawab(g, "vina", "harga tandan berapa", _c()).teks[0]
	yes(naik != turun and naik.contains("Rp") and turun.contains("Rp"), "harga mengikuti pasar: %s | %s" % [naik, turun])
	s.player_pos = Tempat.titik("kafe") + Vector2(900, 0)
	var r := Bicara.jawab(g, "vina", "kafe di mana?", _c())
	yes(r.teks[0].contains("barat"), "arah benar: " + r.teks[0])
	eq(r.aksi[0].slice(1), ["tandai", "kafe"], "bisa ditandai di peta")
	for t in {"where is the cafe?": "kafe", "where is the forest": "hutan", "sekolah di mana": "sd_gerbang", "alun-alun di mana ya": "alun_alun", "jembatan dimana?": "jembatan", "where is the school?": "sd_gerbang"}:
		eq(Paham.baca(t).tempat, {"where is the cafe?": "kafe", "where is the forest": "hutan", "sekolah di mana": "sd_gerbang", "alun-alun di mana ya": "alun_alun", "jembatan dimana?": "jembatan", "where is the school?": "sd_gerbang"}[t], "tempat dalam \"%s\"" % t)
	for k in Paham.SEBUTAN: yes(Tempat.titik(Paham.SEBUTAN[k]) != Vector2.ZERO, "tempat %s ada di peta" % k)
	s.player_pos = Tempat.titik("kafe") + Vector2(0, -900)
	yes(Bicara.jawab(g, "vina", "kafe di mana?", _c()).teks[0].contains("selatan"), "dan berubah menurut tempat berdiri")
	for a in [[Vector2(10, 0), "timur"], [Vector2(0, 10), "selatan"], [Vector2(-10, 0), "barat"], [Vector2(0, -10), "utara"], [Vector2(10, -10), "timur laut"]]:
		eq(Bicara.arah(Vector2.ZERO, a[0]), a[1], "arah " + a[1])
	var p: Palm = s.palms.values()[0]
	for q in s.palms.values(): q.fruit = 0.0
	yes(not " ".join(Bicara.jawab(g, "pak_tani", "kapan panen?", _c()).teks).contains("pohon yang sudah siap"), "tidak mengada-ada soal buah matang")
	p.growth_stage = 5
	p.fruit = 1.0
	yes(p.is_ripe(), "satu pohon matang")
	yes(" ".join(Bicara.jawab(g, "pak_tani", "kapan panen?", _c()).teks).contains("1 pohon"), "ia tahu kebun pemain")
	return true


func uji_perasaan_dan_ingatan() -> bool:
	var g := game()
	var s := g.s
	s.hour = 10.0
	s.relations["vina"] = 30.0
	var c := _c()
	Bicara.jawab(g, "vina", "aku lagi sedih, capek banget", c)
	eq(Bicara.lanjutan(s, "vina"), "", "tidak ditanya lagi hari itu juga")
	s.day += 1
	yes(Bicara.lanjutan(s, "vina") != "", "besoknya ditanyakan: " + Bicara.lanjutan(s, "vina"))
	var r := Bicara.mulai(g, "vina", _c())
	yes(r.opsi.size() == 2, "pemain bisa menjawab")
	eq(Bicara.lanjutan(s, "vina"), "", "sekali saja")
	# fakta tentang pemain
	c = _c()
	c.tunggu = {"jenis": "fakta", "id": "makanan"}
	r = Bicara.jawab(g, "vina", "aku suka banget rendang padang", c)
	eq(s.batin.vina.f.makanan[0], "rendang padang", "makanan kesukaan diingat")
	yes(r.teks[0].contains("endang padang"), "dan diulang: " + r.teks[0])
	s.day += 1
	yes(Bicara.fakta_ingat(s, "vina", _c()).contains("rendang padang"), "besok masih ingat")
	yes(Bicara.fakta_ingat(s, "andi", _c()) == "", "orang lain tidak tahu")
	c.tunggu = {"jenis": "fakta", "id": "hobi"}
	Bicara.jawab(g, "vina", "bodoh", c)
	yes(not s.batin.vina.f.has("hobi"), "makian tidak dicatat sebagai hobi")
	# tebakan
	c = _c()
	c.tunggu = {"jenis": "tebak", "i": 2}
	yes(Bicara.jawab(g, "vina", "balon ya?", c).teks[0] in Db.bicara.tebak_betul, "tebakan benar")
	c.tunggu = {"jenis": "tebak", "i": 2}
	yes(Bicara.jawab(g, "vina", "kucing", c).teks[0].contains("Balon"), "tebakan salah diberi jawabannya")
	# simpanan
	var t := SaveCodec.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	eq(t.batin.vina.f.makanan[0], "rendang padang", "ingatan ikut tersimpan")
	var u: Dictionary = s.to_dict()
	u.batin["vina"]["p"] = "rusak"
	u.batin["vina"]["f"] = {"makanan": 7, "hobi": ["memancing", 2]}
	t = SaveCodec.from_dict(JSON.parse_string(JSON.stringify(u)))
	yes(not t.batin.vina.has("p") and not t.batin.vina.f.has("makanan") and t.batin.vina.f.has("hobi"), "yang rusak saja yang dibuang")
	Bicara.mulai(g, "vina", _c())
	return true


func uji_kata_kasar() -> bool:
	var g := game()
	var s := g.s
	s.hour = 10.0
	var sd := _murid("murid_sd")
	for id in ["vina", sd]:
		s.relations[id] = 30.0
		var c := _c()
		var r := Bicara.jawab(g, id, "dasar bodoh", c)
		yes(not r.akhir and Hubungan.teman(s, id) < 30.0, id + ": tersinggung")
		yes(Batin.emosi(s, id) in ["sedih", "marah"], "%s: merasa %s" % [id, Batin.emosi(s, id)])
		r = Bicara.jawab(g, id, "jelek kamu", c)
		yes(r.akhir, id + ": pergi kalau diulang")
		yes(Batin.punya(s, id, "ganggu"), id + ": mengingatnya")
		Bicara.jawab(g, id, "maaf ya", _c())
		Bicara.jawab(g, id, "maaf ya", _c())
		yes(not Batin.punya(s, id, "ganggu"), id + ": memaafkan sesudah diminta baik-baik")
	var cinta := Bicara.jawab(g, sd, "aku suka kamu, jadi pacarku", _c())
	yes(cinta.teks[0] in Db.bicara.jawab.cinta.anak, "anak sekolah menolak dengan polos: " + cinta.teks[0])
	yes(Bicara.jawab(g, _murid("murid_sma"), "kamu jomblo?", _c()).teks[0] in Db.bicara.jawab.cinta.anak, "anak SMA juga")
	return true


func uji_kebaikan() -> bool:
	var g := game()
	var s := g.s
	s.hour = 10.0
	s.relations["vina"] = 60.0
	s.money = 5000
	var r := Bicara.jawab(g, "vina", "boleh pinjam uang?", _c())
	eq(int(s.money), 25000, "teman dekat memberi sedikit")
	yes(r.has("dapat"), "keterangannya tampil")
	Bicara.jawab(g, "vina", "boleh pinjam uang?", _c())
	eq(int(s.money), 25000, "tidak bisa diulang terus")
	s.badan["k"] = 20.0
	var n: int = s.bag.count("roti") + s.bag.count("pisang") + s.bag.count("nasi")
	Bicara.jawab(g, "vina", "aku lapar", _c())
	eq(int(s.bag.count("roti") + s.bag.count("pisang") + s.bag.count("nasi")), n + 1, "diberi bekal")
	r = Bicara.jawab(g, "vina", "ayo nongkrong", _c())
	yes(r.aksi.any(func(a): return a[1] == "temani") and r.aksi.any(func(a): return a[1] == "janji"), "bisa jalan sekarang atau berjanji")
	yes(Bicara.jawab(g, "kai_usman", "ayo jalan-jalan", _c()).aksi.is_empty(), "yang belum kenal menolak halus")
	return true


func uji_di_layar() -> bool:
	get_window().size = Vector2i(1280, 720)
	var m: Node = load("res://main.tscn").instantiate()
	add_child(m)
	for i in 3: await get_tree().process_frame
	Game.sim = game(7)
	Game.slot = 1
	var s := Game.sim.s
	s.hour = 10.0
	s.weather = "cerah"
	m._enter()
	for i in 8: await get_tree().process_frame
	for i in 5:
		if m.ui.busy(): m.ui.stack[-1].close()
		await get_tree().process_frame
	s.relations["vina"] = 60.0
	var x := Ngobrol.new(m.ui, "vina")
	m.ui.open(x)
	for i in 60: x._process(0.05)
	yes(x.log_.size() >= 1 and x._saran.get_child_count() >= 3, "menyapa dan memberi contoh pertanyaan")
	x.kirim("harga sawit berapa?")
	yes(x._titik != null and x._pikir > 0.0, "berpikir dulu")
	for i in 120: x._process(0.05)
	yes(x._ketik == null and x.log_[-1][0] == "vina" and x.log_.any(func(l): return l[1].contains("Rp")), "lalu menjawab: %s" % [x.log_[-1]])
	x.kirim("kafe di mana")
	for i in 120: x._process(0.05)
	x._aksi(Bicara.jawab(Game.sim, "vina", "kafe di mana", x.c).aksi[0])
	eq(s.penanda, "kafe", "tujuan ditandai")
	yes(x._panel.get_global_rect().end.x <= x.size.x and x._panel.position.y >= 0.0, "muat di layar")
	x.close()
	yes(not m.ui.busy(), "jendela tertutup")
	# berjalan bersama
	var w: World = m.world
	var n: Warga = w.penduduk.per_id.vina
	w.drama.batal()
	w.player.pos = w.grid.unstuck(Tempat.titik("los_desa") + Vector2(0, 90), Pemain.HALF)
	n.pos = w.grid.unstuck(w.player.pos + Vector2(50, 0), Pemain.HALF)
	n.inside = false
	n.visible = true
	yes(w.drama.temani(n), "mau ikut")
	var dekat := 0
	var total := 0
	for i in 1700:
		w._process(0.05)
		if w.drama.kini.get("id", "") != "temani": break
		if i % 4 == 0 and i < 500: w.player.pos = w.grid.unstuck(w.player.pos + Vector2(5, 0), Pemain.HALF)
		total += 1
		if n.pos.distance_to(w.player.pos) < 180.0: dekat += 1
	yes(total > 200 and dekat > total * 0.7, "mengiringi: %d dari %d" % [dekat, total])
	yes(w.drama.kini.get("id", "") != "temani", "lalu pulang")
	m.queue_free()
	await get_tree().process_frame
	Game.sim = null
	return true
