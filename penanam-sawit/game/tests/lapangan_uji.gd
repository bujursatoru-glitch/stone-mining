class_name LapanganUji
extends DasarUji
## Kerangka uji yang memakai dunia sungguhan: berpindah ke sasaran, menekan interaksi, dan menyetir seperti pemain.

var w: World
var nilai_gim := 90.0
var jawab := 0


func _dunia(jam := 9.0, jembatan := true, hari := 2) -> World:
	if w != null:
		w.queue_free()
		await get_tree().process_frame
	seed(int(OS.get_environment("BENIH")) if OS.has_environment("BENIH") else 11)
	Game.paused = false
	var g := game(3)
	g.s.flags["jembatan"] = jembatan
	g.s.day = hari
	g.s.hour = jam
	_mampu(g)
	w = World.new()
	add_child(w)
	w.setup(g)
	w.set_process(false)
	_sambung()
	return w


## Permainan kecil langsung bernilai `nilai_gim`, dan setiap percakapan menjawab dengan pilihan ke-`jawab`.
func _sambung() -> void:
	w.minta.connect(func(k: String, _id: String):
		if k == "gim":
			Tugas.nilai_gim(w.sim, nilai_gim)
		elif k == "temui":
			var l := Tugas.kini(w.sim.s)
			Tugas.jawab(w.sim, -1 if l.get("pilihan", []).is_empty() else jawab % l.pilihan.size()))


func _mampu(g: Sim) -> void:
	g.s.level = 12
	g.s.reputation = 80.0
	g.s.energy = g.s.max_energy()
	g.s.weather = "cerah"


func _maju(detik: float, dt := 0.05) -> void:
	for i in int(ceil(detik / dt)):
		w._process(dt)


func _panjang(dari: Vector2, l: PackedVector2Array) -> float:
	var n := 0.0
	for p in l:
		n += dari.distance_to(p)
		dari = p
	return n


## Kerjakan satu giliran dari awal sampai selesai lewat dunia: berpindah ke sasaran, menekan interaksi, dan menyetir sungguhan bila `setir`.
func _kerjakan(d: Dictionary, setir := false) -> bool:
	var s := w.sim.s
	for i in 260:
		if s.tugas.is_empty():
			return true
		if Tugas.kini(s).k == "temui":                 # penandanya mengikuti orangnya
			_maju(0.1)
		var sasaran := Tugas.sasaran(s)
		if sasaran.is_empty():
			yes(false, d.id + ": tidak ada sasaran")
			return false
		var t: Dictionary = sasaran[0]
		if t.i < 0:                                    # naik kendaraan dinas
			w.player.pos = w.grid.unstuck(t.at + Vector2(0, 34), Pemain.HALF)
			s.player_pos = w.player.pos
			_maju(0.1)
			w._mount(s.tugas.dinas)
			yes(s.active_vehicle == s.tugas.dinas, d.id + ": naik kendaraan dinas")
			if s.active_vehicle != s.tugas.dinas:
				return false
			_maju(0.1)
			continue
		var kini := Tugas.kini(s)
		var sebelum := str(s.tugas.i, kini.get("st"), kini.get("j"), kini.get("pegang"))
		if kini.k == "rute":
			if setir:
				if not _setir(t.at, t.r):
					yes(false, "%s: tidak sampai di %s" % [d.id, t.teks])
					return false
			else:
				w.player.pos = t.at
				w.player.kemudi.stop()
				s.player_pos = w.player.pos
			_maju(0.1)
		else:
			w.player.pos = t.at + Vector2(0, 6) if not w.grid.blocked(t.at + Vector2(0, 6), Pemain.HALF) else t.at
			s.player_pos = w.player.pos
			_maju(0.1)
		w.interact()
		for k in 120:
			_maju(0.1)
			if s.tugas.is_empty() or str(s.tugas.i, Tugas.kini(s).get("st"), Tugas.kini(s).get("j"), Tugas.kini(s).get("pegang")) != sebelum:
				break
		if not s.tugas.is_empty() and str(s.tugas.i, Tugas.kini(s).get("st"), Tugas.kini(s).get("j"), Tugas.kini(s).get("pegang")) == sebelum:
			yes(false, "%s: %s tidak bisa dikerjakan di %s (sasaran %s)" % [d.id, t.teks, t.at, w._find_target()])
			return false
	yes(false, d.id + ": tidak pernah selesai")
	return false


## Mengemudi sungguhan sampai berhenti di `ke`: mengikuti jalan di sisi kiri, bergeser kalau tertahan, seperti pemain.
func _setir(ke: Vector2, r: float) -> bool:
	var kasar := PackedVector2Array([w.player.pos])
	var j := w.traffic.jalan
	var awal: Vector2 = j.dekat(w.player.pos, true).titik
	if awal.distance_to(w.player.pos) > 90.0:          # keluar dari halaman dulu
		kasar.append_array(w.grid.path(w.player.pos, awal))
	kasar.append_array(j.rute(w.player.pos, ke, true))
	if kasar[-1].distance_to(ke) > 90.0:
		kasar.append_array(w.grid.path(kasar[-1], ke))
	var l := PackedVector2Array()
	for i in range(1, kasar.size()):
		var n := maxi(1, int(kasar[i - 1].distance_to(kasar[i]) / 36.0))
		for k in n:
			l.append(kasar[i - 1].lerp(kasar[i], (k + 1.0) / n))
	var at := 0
	var geser: Array[float] = [12.0, 0.0, -14.0, 24.0, -26.0, 6.0]
	var g := 0
	var macet := 0
	var lama := w.player.pos
	for i in 12000:
		while at < l.size() - 1 and w.player.pos.distance_to(l[at]) < 62.0:
			at += 1
		if w.player.pos.distance_to(ke) < r * 0.75:
			for k in 60:
				w.player.tick(0.05, Vector2.ZERO, false)
				if w.player.speed_now < 5.0: break
			return w.player.pos.distance_to(ke) < r
		var u := (l[at] - l[maxi(0, at - 1)]).normalized()
		var arah := l[at] + Vector2(u.y, -u.x) * geser[g] - w.player.pos
		var rem := w.player.speed_now * w.player.speed_now / 500.0 + 24.0
		if w.player.speed_now > 60.0 and w.player.pos.distance_to(ke) < rem:
			arah = Vector2.ZERO                            # mengerem sebelum perhentian
		w.player.tick(0.05, arah.normalized() if macet < 2 or i % 60 > 14 else -arah.normalized(), false)
		w.sim.s.player_pos = w.player.pos
		w.view = Rect2(w.player.pos - Vector2(320, 180), Vector2(640, 360))
		w.traffic.tick(0.05, w.view)
		if i % 30 == 29:
			if w.player.pos.distance_to(lama) < 12.0:
				macet += 1
				if OS.has_environment("MACET"):
					print("      tertahan di ", w.player.pos.round(), " menuju ", l[at].round(), " mobil ", w.traffic.cars.filter(func(c): return c.st != "luar" and c.st != "pinjam" and c.pos.distance_to(w.player.pos) < 110.0).map(func(c): return [c.id, c.st, c.pos.round()]), " orang ", w.penduduk.tampak.filter(func(o): return o.pos.distance_to(w.player.pos) < 70.0).map(func(o): return [o.id, o.pos.round()]), " depan ", w.grid.blocked(w.player.pos + w.player.facing() * 20.0, w.player.half))
				g = (g + 1) % geser.size()
				if macet % 4 == 3:                          # tersesat ke halaman orang: cari jalan keluarnya
					var keluar := w.grid.path(w.player.pos, l[at])
					l = l.slice(0, at) + keluar + l.slice(at)
			else:
				macet = 0
			lama = w.player.pos
			if macet >= 14:
				print("      macet di ", w.player.pos.round(), " menuju ", l[at].round(), " tujuan ", ke.round())
				return false
	return false
