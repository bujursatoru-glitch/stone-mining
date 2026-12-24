extends LapanganUji
## Cerita dimainkan lewat layar sungguhan: mendatangi orangnya, menekan interaksi, membaca dialog, menekan tombol jawaban,
## memainkan gim di tengah tugas, lalu menutup halaman hasilnya. Env CERITA=a,b memilih ceritanya, PILIH=n jawabannya.

const LEBAR := {"pc": Vector2i(1280, 720), "ponsel": Vector2i(1560, 720)}

var main: Node
var ui: Antarmuka
var halaman := 0                      ## halaman hasil yang tampil
var rupa_dialog := 0


func _buka(hari := 3, jam := 9.0, layar := "pc") -> void:
	if main != null:
		main.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	seed(11)
	Settings.values.sentuh = "selalu" if layar == "ponsel" else "mati"
	Settings.values.getar = false
	get_window().size = LEBAR[layar]
	Settings.apply_display()
	main = load("res://main.tscn").instantiate()
	add_child(main)
	ui = main.ui
	await get_tree().process_frame
	Game.start_new(1, "Uji", "Kebun Uji")
	var s := Game.sim.s
	s.flags["jembatan"] = true
	s.day = hari
	s.hour = jam
	_mampu(Game.sim)
	s.money = 3000000
	main._enter()
	w = main.world
	await get_tree().process_frame
	while ui.busy():
		ui.closed(ui.stack[-1])


## Syarat cerita ini dipenuhi: kepercayaan, cerita sebelumnya, dan harinya.
func _layak(d: Dictionary) -> bool:
	var s := w.sim.s
	for t in Db.cerita.isi:
		if not s.relations.has(t.tokoh) or s.relations[t.tokoh] < 60.0:
			Hubungan.tambah(s, t.tokoh, 70.0, 50.0)
	var u: Variant = d.get("syarat", {}).get("usai", "")
	if u is Array or u != "":
		var id: String = u[0] if u is Array else u
		var kode: String = u[1] if u is Array and u.size() > 1 else Db.cerita.isi.filter(func(x): return x.id == id)[0].langkah.values().filter(func(l): return l.k == "akhir")[0].kode
		s.cerita[id] = {"st": "selesai", "l": "", "h": 1, "j": 9.0, "v": {}, "pilih": [], "jejak": [], "akhir": kode, "hari": 1, "kali": 1, "tunda": 0, "kumpul": []}
	for i in 14:
		if Cerita.bisa(s, d):
			return true
		s.day += 1
	return false


# ---------------------------------------------------------------- jari pemain
## Tanggapi jendela yang terbuka. Kembali false kalau tidak ada.
func _tanggapi(d: Dictionary, pilih: int) -> bool:
	if not ui.busy():
		return false
	var l: Control = ui.stack[-1]
	var s := w.sim.s
	if l is Dialog:
		var g: Dialog = l
		g._finish_line()
		await get_tree().process_frame
		await get_tree().process_frame
		_periksa(g, d.id)
		if g._i < g.lines.size() - 1 or g.options.is_empty():
			(g._opts.get_child(0) as Button).pressed.emit()
			return true
		var cari: String = d.tawar if not Cerita.aktif(s).has(d.id) else Cerita.langkah(s, d.id).get("tanya", Cerita.langkah(s, d.id).get("teks", ""))
		var k := -1
		for i in g.options.size():
			if g.options[i][0] == cari:
				k = i
		if k < 0:
			var bicara: bool = not g.boleh_pergi or g.options[0][1].get_method() in ["_pilih", "_terima", "_jawab"]
			k = pilih % g.options.size() if bicara else g.options.size()
		if OS.has_environment("JEJAK"):
			print("   [%s] %s | %s -> %s" % [Cerita.langkah(s, d.id).get("k", "-"), g._judul.text, (g._text.text as String).left(60), (g._opts.get_child(k) as Button).text])
		(g._opts.get_child(k) as Button).pressed.emit()
		return true
	if l is Layar:
		var h: Halaman = l._page
		if h is Gim:
			var m: Gim = h
			m.mulai()
			while m.hasil.size() < m.n:
				m.hasil.append(0.9)
			m._tamat()
			await get_tree().process_frame
			m._akhiri()
			return true
		if h is HalHasil:
			halaman += 1
		l.jaga = Callable()
		l.close()
	return true


## Kotak dialog muat di layar, dan semua tombolnya di dalam kotak.
func _periksa(g: Dialog, id: String) -> void:
	rupa_dialog += 1
	var layar := Rect2(Vector2.ZERO, g.size)
	var kotak := Rect2(g._panel.position, g._panel.size)
	if not layar.encloses(kotak) or g._nama.position.y < 0.0:
		yes(false, "%s: kotak dialog keluar layar %s di %s: %s" % [id, kotak, layar, g._text.text])
	for b in g._opts.get_children():
		if not kotak.grow(2.0).encloses(Rect2((b as Control).global_position / g.get_global_transform().get_scale() - g.global_position / g.get_global_transform().get_scale(), (b as Control).size)):
			yes(false, "%s: tombol '%s' keluar kotak" % [id, (b as Button).text])
	if g.lines[g._i] is String and g.lines[g._i].length() > 210 or g.lines[g._i] is Array and g.lines[g._i][1].length() > 210:
		yes(false, "%s: kalimat terlalu panjang: %s" % [id, g._text.text])


## Datangi orang ini dan tekan interaksi, seperti pemain. Jamnya dicari sampai ia di luar rumah.
func _datangi(orang: String, jam: Array = []) -> bool:
	var s := w.sim.s
	var n: Warga = w.penduduk.per_id[orang]
	var pernah := false
	for h: float in jam if not jam.is_empty() else [s.hour, 9.8, 12.3, 16.2, 17.6, 19.2, 7.0, 6.2]:
		s.hour = h
		w.penduduk.atur_ulang()
		for i in 6:
			await get_tree().process_frame
		for i in 40:
			if n.inside or n.naik:                            # masuk rumah atau berangkat dengan mobilnya: temui di jam lain
				break
			pernah = true
			w.player.pos = w.grid.unstuck(n.pos + Vector2(0, 24), Pemain.HALF)
			w.player.face(n.pos - w.player.pos, true)
			s.player_pos = w.player.pos
			s.energy = 100.0
			await get_tree().process_frame
			var t := w._find_target()
			if t.get("id", "") == orang:
				w.interact()
				return ui.busy()
			if not t.is_empty() and i > 20:                    # terhalang sasaran lain: tekan orangnya langsung
				w.use(w.describe({"jenis": "warga" if n.tokoh else "orang", "id": orang, "pos": n.pos, "r": 60.0, "nama": n.def.nama}))
				return ui.busy()
	yes(false, "%s %s, terakhir di %s, sasaran %s" % [orang, "tidak bisa disapa" if pernah else "tidak pernah di luar", n.pos.round(), w._find_target()])
	return false


## Satu sasaran tugas lapangan.
func _kerja_lapangan(d: Dictionary) -> bool:
	var s := w.sim.s
	var l := Tugas.kini(s)
	w.set_process(false)
	var ok_ := true
	match l.k:
		"jaga": ok_ = _berjaga(d)
		"iring": ok_ = _mengiring(d)
		_:
			_maju(0.1)
			var t: Dictionary = w.lapangan.titik[0]
			if t.get("lewat", false):
				_maju(1.0)
			elif t.i < 0:
				w.player.pos = w.grid.unstuck(t.at + Vector2(0, 34), Pemain.HALF)
				s.player_pos = w.player.pos
				_maju(0.1)
				w._mount(s.tugas.dinas)
				_maju(0.1)
			else:
				if l.k == "rute":
					w.player.pos = t.at
					w.player.kemudi.stop()
				else:
					w.player.pos = w.grid.unstuck(t.at + Vector2(0, 6), Pemain.HALF)
				s.player_pos = w.player.pos
				_maju(0.1)
				w.interact()
				if not ui.busy():
					_maju(3.0)
	w.set_process(true)
	return ok_


## Satu cerita dari tawaran sampai halaman hasil.
func _mainkan(d: Dictionary, pilih: int) -> void:
	var s := w.sim.s
	halaman = 0
	if not _layak(d):
		yes(false, d.id + ": syaratnya tidak pernah terpenuhi")
		return
	w.lapangan.segarkan()
	var macet := 0
	for putar in 900:
		await get_tree().process_frame
		s.energy = 100.0
		if await _tanggapi(d, pilih):
			macet = 0
			continue
		var c: Dictionary = s.cerita.get(d.id, {})
		if c.get("st", "") == "selesai":
			if halaman == 0 and macet < 8:
				macet += 1
				continue
			yes(halaman == 1, "%s: halaman hasil tampil sekali, bukan %d kali" % [d.id, halaman])
			w._process(0.05)
			for f in Db.cerita.bekas:
				if s.flags.has(f.flag):
					yes(Cerita.benda(s).size() > 0, "%s: bekasnya tampak" % d.id)
			return
		macet += 1
		if macet > 60:
			yes(false, "%s: macet di %s %s, tugas %s, pemain %s" % [d.id, c.get("l", "tawaran"), Cerita.langkah(s, d.id).get("k", ""), Tugas.kini(s).get("teks", "-"), w.player.pos.round()])
			return
		if c.is_empty():
			if not await _datangi(d.tokoh, [float(d.syarat.jam[0]) + 0.3] if d.get("syarat", {}).has("jam") else []):
				return
			continue
		var l := Cerita.langkah(s, d.id)
		match l.k:
			"bicara":
				var jam: Array = l.get("jam", [])
				if not await _datangi(l.orang, [float(jam[0]) + 1.05] if not jam.is_empty() else ([s.hour] if l.has("di") else [])):
					return
			"tugas":
				if l.has("jam") and (s.hour < l.jam[0] or s.hour >= l.jam[1]):
					s.hour = float(l.jam[0]) + 0.1
				if s.tugas.is_empty():
					w.minta.emit("cerita", d.id) if false else Cerita.kerjakan(w.sim, d.id)
					await get_tree().process_frame
				elif not _kerja_lapangan({"id": d.id + "." + c.l}):
					return
			"tunggu":
				if l.has("acara"):
					Acara.hari_ini(s)
					s.acara.id = [l.acara]
					s.hour = 23.5
				elif l.has("jam"):
					s.hour = float(l.jam[0]) + 0.1
				if l.has("stat"):
					s.bump(l.stat[0], float(l.stat[1]))
				var lama: String = c.l
				Cerita.periksa(w.sim)
				if c.l == lama and c.st == "aktif":
					s.day += 1
				if s.hour > 20.0:
					s.hour = 9.0
	yes(false, d.id + ": tidak pernah tuntas")


func _bagian(di: int, dari: int, layar: String) -> bool:
	var pilih := int(OS.get_environment("PILIH")) if OS.has_environment("PILIH") else 0
	for i in Db.cerita.isi.size():
		var d: Dictionary = Db.cerita.isi[i]
		if i % dari != di or OS.has_environment("CERITA") and not d.id in OS.get_environment("CERITA").split(","):
			continue
		var t := Time.get_ticks_msec()
		await _buka(3, 9.0, layar)
		await _mainkan(d, pilih)
		if OS.has_environment("RINCI"):
			print("      %-16s %.1f detik" % [d.id, (Time.get_ticks_msec() - t) / 1000.0])
	yes(rupa_dialog > 0, "ada dialog yang diperiksa")
	return true


func uji_layar_a() -> bool: return await _bagian(0, 4, "pc")
func uji_layar_b() -> bool: return await _bagian(1, 4, "ponsel")
func uji_layar_c() -> bool: return await _bagian(2, 4, "pc")
func uji_layar_d() -> bool: return await _bagian(3, 4, "ponsel")
