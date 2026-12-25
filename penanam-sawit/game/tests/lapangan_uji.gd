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
		var sasaran := Tugas.sasaran(s)
		if sasaran.is_empty():
			yes(false, d.id + ": tidak ada sasaran")
			return false
		var t: Dictionary = sasaran[0]
		if Tugas.kini(s).k == "jaga":
			if not _berjaga(d):
				return false
			continue
		if Tugas.kini(s).k == "iring":
			if not _mengiring(d):
				return false
			continue
		if Tugas.kini(s).k == "temui":
			if not _menemui(d):
				return false
			continue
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


## Mengejar orang yang dicari: ia bisa sedang berjalan, di dalam rumah, atau di kendaraan yang baru bisa diajak bicara saat berhenti.
func _menemui(d: Dictionary) -> bool:
	var s := w.sim.s
	var l := Tugas.kini(s)
	var i := int(s.tugas.i)
	var n: Warga = w.penduduk.per_id[l.orang]
	for k in 400:
		_maju(0.1)
		var t: Dictionary = w.lapangan.titik[0]
		if t.get("lewat", false):
			_maju(0.5)
			continue
		var q: Vector2 = t.at + (Vector2(0, 44) if n.naik else Vector2(0, 6))
		w.player.pos = w.grid.unstuck(q, Pemain.HALF)
		s.player_pos = w.player.pos
		_maju(0.05)
		w.interact()
		if s.tugas.is_empty() or int(s.tugas.i) != i:
			return true
	yes(false, "%s: %s tidak bisa ditemui, %s di %s %s dalam %s naik %s, pemain di %s, sasaran %s" % [d.id, l.teks, l.orang, n.pos.round(), n.place, n.inside, n.naik, w.player.pos.round(), w._find_target()])
	return false


## Berdiri di dalam lingkaran jaga, di titik yang tidak terlalu dekat dengan yang diamati, sampai waktunya habis.
func _berjaga(d: Dictionary) -> bool:
	var s := w.sim.s
	var l := Tugas.kini(s)
	var i := int(s.tugas.i)
	var c := Vector2(l.at[0], l.at[1])
	for r: float in [0.0, 30.0, 60.0, 80.0]:
		for a in 8:
			var q := c + Vector2.from_angle(a * TAU / 8.0) * r
			if w.grid.blocked(q, Pemain.HALF) or l.has("jauhi") and q.distance_to(Vector2(l.jauhi[0], l.jauhi[1])) < float(l.jauhi[2]) + 8.0:
				continue
			w.player.pos = q
			s.player_pos = q
			for k in int(l.detik) * 2 + 8:
				_maju(0.5)
				if s.tugas.is_empty() or int(s.tugas.i) != i:
					return true
			yes(false, "%s: %s tidak selesai dijaga di %s (%s dari %s detik)" % [d.id, l.teks, q, l.j, l.detik])
			return false
	yes(false, "%s: %s tidak punya tempat berjaga" % [d.id, l.teks])
	return false


## Berjalan bersama seseorang: pemain melangkah pelan menuju tujuan selama temannya dekat.
func _mengiring(d: Dictionary) -> bool:
	var s := w.sim.s
	var l := Tugas.kini(s)
	var i := int(s.tugas.i)
	var n: Warga = w.penduduk.per_id[l.orang]
	var ke := Vector2(l.at[0], l.at[1])
	w.player.pos = w.grid.unstuck((n.pos if not n.inside else Tempat.titik(n.di)) + Vector2(24, 20), Pemain.HALF)
	for k in 600:
		s.player_pos = w.player.pos
		_maju(0.25)
		if s.tugas.is_empty() or int(s.tugas.i) != i:
			return true
		if n.inside or n.pos.distance_to(w.player.pos) > 110.0:
			continue
		var j := w.grid.path(w.player.pos, ke)
		var sisa := 60.0 * 0.25
		while sisa > 0.0 and not j.is_empty():
			var lama := w.player.pos
			w.player.pos = w.player.pos.move_toward(j[0], sisa)
			sisa -= lama.distance_to(w.player.pos)
			if w.player.pos.distance_to(j[0]) < 1.0:
				j.remove_at(0)
			else:
				break
	yes(false, "%s: %s tidak sampai, pemain %s, %s di %s" % [d.id, l.teks, w.player.pos.round(), l.orang, n.pos.round()])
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
					var keluar := w.grid.path(w.player.pos, j.dekat(w.player.pos, true).titik)
					if macet >= 7:                         # terjepit di celah selebar badan orang: dorong kembali ke jalan
						w.player.pos = j.dekat(w.player.pos, true).titik
						keluar = PackedVector2Array()
					l = l.slice(0, at) + keluar + l.slice(at)
			else:
				macet = 0
			lama = w.player.pos
			if macet >= 14:
				print("      macet di ", w.player.pos.round(), " menuju ", l[at].round(), " tujuan ", ke.round())
				return false
	return false
