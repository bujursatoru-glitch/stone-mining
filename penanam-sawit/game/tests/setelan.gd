extends DasarUji
## Uji lemari: setelan, setelan presiden lewat nama, aksesori, gaya, dan tanggapan warga.

var w: World


func dunia(sim: Sim, di: Vector2) -> void:
	Game.sim = sim
	Game.paused = false
	get_window().size = Vector2i(1280, 720)
	w = World.new()
	add_child(w)
	w.setup(sim)
	w.set_process(false)
	w.control = true
	w.player.pos = w.grid.unstuck(di, w.player.half)


func tutup() -> void:
	w.free()
	Game.sim = null


func jalan(detik: float, langkah := 0.05) -> void:
	for i in int(ceil(detik / langkah)): w._process(langkah)


## Setiap setelan lengkap: gerak pemain, kendaraan yang pengendaranya terlihat, potret, dan letak kepala untuk aksesori.
func uji_data() -> bool:
	var dasar := {}
	for n: String in Art.rec:
		if n.begins_with("petani/"): dasar[n.substr(7)] = true
	yes(dasar.size() > 700, "gerak dasar: %d" % dasar.size())
	yes(Art.muat("pratinjau") and Art.muat("aksesori", "aks/"), "lembar kecil bisa dimuat")
	for d in Setelan.semua():
		yes(Art.has("lemari/%s/potret" % d.id) and Art.has("lemari/%s/badan" % d.id), d.id + ": ada di pratinjau")
		if d.id == "petani": continue
		yes(Art.muat(d.id), d.id + ": lembarnya ada")
		var kurang := dasar.keys().filter(func(k): return not Art.has(d.id + "/" + k))
		eq(kurang.size(), 0, "%s: gerak yang kurang %s" % [d.id, kurang.slice(0, 5)])
		for r in ["biasa", "senang", "cemas", "marah", "kaget"]: yes(Art.has("potret/%s/%s" % [d.id, r]), "%s: potret %s" % [d.id, r])
		for v in ["sepeda", "motor", "motor_kebun", "traktor", "perahu"]: yes(Art.frames("k/%s@%s/0" % [v, d.id]) == Art.frames("k/%s/0" % v), "%s: naik %s" % [d.id, v])
		var tanpa := dasar.keys().filter(func(k): return Art.kepala(d.id + "/" + k).size() != 3)
		eq(tanpa.size(), 0, "%s: letak kepala yang kurang %s" % [d.id, tanpa.slice(0, 5)])
		if d.has("gaya"): yes(Art.has("%s/%s/d/0" % [d.id, d.gaya.anim]) and Art.has("ikon/" + d.gaya.ikon) and d.gaya.ujar.size() >= 3 and d.gaya.tanggap.size() >= 3, d.id + ": gaya khasnya lengkap")
		if d.has("tokoh"): yes(d.has("gaya") and d.has("dikenal") and d.kunci.size() >= 1 and d.mirip.size() >= 3 and d.tanya.jawab.size() >= 3, d.id + ": isinya lengkap")
		Art.lepas(d.id)
		yes(not Art.has("potret/%s/biasa" % d.id), d.id + ": dilepas lagi")
	for a in Db.skin.aksesori: yes(Art.has("ikon/" + a.ikon) and Art.has("aks/%s/d" % a.id), a.id + ": gambarnya ada")
	for g in Db.skin.gaya: yes(Art.has("petani/%s/d/0" % g.anim) and Art.has("ikon/" + g.ikon), g.id + ": geraknya ada")
	yes(Db.skin.catatan.contains("fiksi"), "ada keterangan karakter fiksi")
	return true


func uji_nama() -> bool:
	for e in [["Prabowo", "prabowo"], ["prabowo subianto", "prabowo"], ["B.J. Habibie", "habibie"], ["BJ Habibie", "habibie"], ["Jokowi", "jokowi"], ["Pak Joko Widodo", "jokowi"], ["Bung Karno", "soekarno"], ["Sukarno", "soekarno"], ["Pak Harto", "soeharto"], ["GUS DUR", "gusdur"], ["Megawati", "megawati"], ["SBY", "sby"],
			["Petani", ""], ["Joko", ""], ["Samsuri", ""], ["Sbyan", ""], ["Hartono", ""], ["", ""]]:
		eq(Setelan.cocok(e[0]), e[1], "nama '%s'" % e[0])
	var s := game().s
	s.player_name = "Prabowo"
	eq(Setelan.tawaran(s), "prabowo", "ditawari")
	eq(Setelan.kini(s), "petani", "belum berubah sebelum disetujui")
	yes(Setelan.pakai(s, "prabowo") != "", "tidak bisa dipakai sebelum disetujui")
	Setelan.jawab(s, "prabowo", false)
	eq(Setelan.tawaran(s), "", "yang ditolak tidak ditawarkan lagi")
	eq(Setelan.kini(s), "petani", "tetap petani biasa")
	eq(Setelan.ganti_nama(s, "Jokowi"), "", "ganti nama")
	eq(Setelan.tawaran(s), "jokowi", "nama baru ditawari lagi")
	Setelan.jawab(s, "jokowi", true)
	eq(Setelan.kini(s), "jokowi", "dipakai sesudah disetujui")
	yes(Setelan.ganti_nama(s, "   ") != "" and s.player_name == "Jokowi", "nama kosong ditolak")
	eq(Setelan.pakai(s, "petani"), "", "bisa kembali")
	eq(Setelan.pakai(s, "jokowi"), "", "sesudah terbuka bisa dipakai kapan saja")
	return true


func uji_beli_dan_simpan() -> bool:
	var s := game().s
	s.money = 200000
	eq(Setelan.beli(s, "santai"), "", "beli setelan")
	eq(int(s.money), 80000, "uangnya berkurang")
	yes(Setelan.beli(s, "juragan") != "" and int(s.money) == 80000, "uang kurang: tidak jadi")
	yes(Setelan.beli(s, "prabowo") != "", "setelan tokoh tidak dijual")
	eq(Setelan.pasang(s, "kacamata"), "", "kacamata")
	eq(Setelan.pasang(s, "masker"), "", "masker menggantikan kacamata")
	yes(Setelan.dipakai(s, "masker") and not Setelan.dipakai(s, "kacamata"), "satu letak satu barang")
	eq(Setelan.pasang(s, "bunga"), "", "bunga di telinga bersamaan")
	var uang := int(s.money)
	eq(Setelan.pasang(s, "kacamata"), "", "pasang lagi yang sudah punya")
	eq(int(s.money), uang, "tidak bayar dua kali")
	eq(Setelan.pasang(s, "kacamata"), "", "lepas")
	yes(not Setelan.dipakai(s, "kacamata"), "terlepas")
	var t := SaveCodec.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	eq(Setelan.kini(t), "santai", "setelan tersimpan")
	yes(t.skin.punya.has("santai") and t.skin.aks.get("telinga", "") == "bunga", "isi lemari tersimpan")
	for rusak in [{"pakai": "hantu"}, {"pakai": "prabowo", "punya": []}, {"pakai": 5, "punya": "x", "aks": {"muka": "bunga", "x": 3}, "aks_punya": [1, "zzz"]}, {}]:
		var d: Dictionary = s.to_dict()
		d["skin"] = rusak
		var r := SaveCodec.from_dict(JSON.parse_string(JSON.stringify(d)))
		eq(Setelan.kini(r), "petani", "simpanan rusak kembali ke setelan awal")
		yes(r.skin.aks.is_empty(), "aksesori rusak dibuang")
	var lama: Dictionary = s.to_dict()
	lama.erase("skin")
	eq(Setelan.kini(SaveCodec.from_dict(lama)), "petani", "simpanan lama tetap jalan")
	return true


## Di dunia: gambar pemain berganti, juga saat berkendara; aksesorinya menempel di kepala; lembar yang lama dilepas.
func uji_di_dunia() -> bool:
	var g := game()
	var s := g.s
	s.weather = "cerah"
	s.hour = 10.0
	s.money = 900000.0
	Setelan.terima(s, "prabowo")
	Setelan.pakai(s, "prabowo")
	Setelan.pasang(s, "kacamata")
	dunia(g, Tempat.titik("los_desa") + Vector2(0, 70))
	eq(w.player.who, "prabowo", "pemain memakai setelannya")
	w.player.tuju = 0
	w.player.hadap = 0
	jalan(0.3)
	yes(w.player._shown.begins_with("prabowo/"), "gambarnya " + w.player._shown)
	yes(w.player._hias.muka.visible and w.player._hias.muka.position.y < -30.0, "kacamata di kepala")
	eq(Setelan.rupa(), "prabowo", "potretnya ikut")
	yes(w.pengikut.sp != null, "kucingnya ikut")
	w.player.pos += Vector2(180, 0)
	jalan(6.0)
	yes(w.pengikut.sp.position.distance_to(w.player.pos) < 90.0, "kucing menyusul: %d px" % w.pengikut.sp.position.distance_to(w.player.pos))
	s.vehicles["motor"] = {"bbm": 7.0, "kondisi": 80.0, "mogok": false, "lots": []}
	eq(w.player.mount("motor"), "", "naik motor")
	jalan(0.2)
	yes(w.player._shown.begins_with("k/motor@prabowo/") or w.player._shown.begins_with("k/motor_i@prabowo/"), "pengendaranya ikut berganti: " + w.player._shown)
	yes(not w.player._hias.muka.visible and not w.pengikut.sp.visible, "aksesori dan kucing disembunyikan di kendaraan")
	w.player.mount("")
	Setelan.pakai(s, "putri")
	w.player.pakai_skin()
	yes(Art.has("putri/diam/d/0") and not Art.has("prabowo/diam/d/0"), "lembar lama dilepas dari memori")
	yes(w.pengikut.sp == null, "kucingnya pulang")
	s.warna = 2
	w.player.pakai_baju()
	yes(w.player.body.material != null, "setelan ini bisa ganti warna")
	tutup()
	return true


func uji_gaya() -> bool:
	var g := game()
	var s := g.s
	s.weather = "cerah"
	s.weather_next = "cerah"
	s.hour = 9.0
	Setelan.terima(s, "prabowo")
	Setelan.pakai(s, "prabowo")
	dunia(g, Tempat.titik("los_desa") + Vector2(0, 70))
	jalan(4.0)
	var l := w.penduduk.tampak.filter(func(n): return n.bebas())
	yes(l.size() >= 1, "ada warga di pasar")
	w.player.pos = w.grid.unstuck(l[0].pos + Vector2(40, 0), Pemain.HALF)
	eq(Setelan.daftar_gaya(s)[0].id, "khas", "gaya khas paling depan")
	eq(w.raga.gaya("khas"), "", "bergaya")
	jalan(0.3)
	eq(w.player.anim, "joget", "berjoget")
	yes(w.raga.gaya("lambai") != "", "tidak bisa dua gaya sekaligus")
	var suka := {}
	for n in l: suka[n.id] = Hubungan.teman(s, n.id)
	jalan(2.0)
	yes(l.any(func(n): return Hubungan.teman(s, n.id) > suka[n.id]), "ada yang senang melihatnya")
	jalan(3.0)
	eq(w.player.anim, "diam", "selesai")
	for x in Setelan.daftar_gaya(s):
		eq(w.raga.gaya(x.id), "", "gaya " + x.id)
		jalan(x.detik + 0.4)
	Setelan.pakai(s, "petani")
	w.player.pakai_skin()
	yes(w.raga.gaya("khas") != "", "tanpa setelan khas tidak ada gaya khas")
	tutup()
	return true


## Halaman lemari dan tawaran bisa dibuka, dicoba, dan menutup dengan bersih.
func uji_halaman() -> bool:
	var g := game()
	var s := g.s
	s.money = 900000.0
	s.player_name = "Habibie"
	Game.sim = g
	var ui := Antarmuka.new()
	add_child(ui)
	yes(HalTawaran.tawarkan(ui), "ditawari lewat jendela")
	await get_tree().process_frame
	var t: Layar = ui.stack[-1]
	yes(not t.can_close, "harus dijawab")
	yes(Art.has("habibie/pesawat/d/0"), "pratinjaunya bergerak")
	t.pages[0]._jawab(true)
	eq(Setelan.kini(s), "habibie", "dipakai")
	yes(not ui.busy() and not HalTawaran.tawarkan(ui), "tidak ditawari dua kali")
	for b in HalLemari.BAGIAN:
		var h := HalLemari.new(b[0])
		ui.window([h], 0, Vector2(600, 340))
		await get_tree().process_frame
		yes(h.find_children("*", "Button", true, false).size() >= 6, "bagian %s berisi tombol" % b[0])
		if b[0] == "setelan":
			h._coba("juragan")
			yes(Setelan.kini(s) == "habibie", "mencoba belum berarti memakai")
			h._peragakan()
			await get_tree().process_frame
			h._pakai()
			eq(Setelan.kini(s), "juragan", "dibeli dan dipakai")
		ui.stack[-1].close()
		await get_tree().process_frame
	yes(not Art.has("habibie/diam/d/0") and Art.has("juragan/diam/d/0"), "yang hanya dicoba dilepas saat ditutup")
	ui.queue_free()
	await get_tree().process_frame
	Game.sim = null
	return true
