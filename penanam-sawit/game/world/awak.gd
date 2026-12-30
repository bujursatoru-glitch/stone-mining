class_name Awak
extends RefCounted
## Pekerjaan sopir di setiap singgahan. Kendaraan yang singgah di dekat layar tidak hanya berhenti: sopirnya turun, menurunkan muatan ke
## tempat tujuannya, mencatat, atau memanggil penumpang. Pemain bisa menyapa dan ikut membantu.

const SISA_BARANG := 45.0

var w: World
var lalin: Lalin
var turun := {}                    ## id kendaraan -> Sopir yang sedang di luar
var _barang: Array = []            ## [Sprite2D, detik tersisa]


func _init(l: Lalin) -> void:
	lalin = l
	w = l.w


func punya(id: String) -> bool:
	return Db.drivers.sopir.has(id)


static func def(id: String) -> Dictionary:
	return Db.drivers.sopir.get(id, {})


func bubar() -> void:
	for k in turun.keys(): _masuk(k)
	for b in _barang: b[0].queue_free()
	_barang.clear()


## Kendaraan baru saja singgah di `di`.
func singgah(m: Mobil, di: String) -> void:
	var d := def(m.id)
	if d.is_empty() or not m.dekat or turun.has(m.id) or m.sirene != "" or m.def.has("sungai"):
		return
	if d.has("seru"):
		if randf() < 0.7: w.penduduk.balon.ucap(m.node, d.seru[randi() % d.seru.size()])
		return
	var ke := Penduduk.titik(di)
	var jarak := ke.distance_to(m.pos)
	var tuju := m.pos.move_toward(ke, clampf(jarak - 18.0, 52.0, 130.0)) if jarak > 30.0 else m.pos + Vector2(0, 40)
	var l := []
	if d.has("benda"):
		var isi: bool = m.def.get("muat", []).is_empty() or not (m.ke in (m.def.muat as Array).map(func(k): return int(k)))
		for k in mini(int(d.n), 3):
			var q := tuju + Vector2((k - 1) * 22.0, (k % 2) * 6.0)
			if isi: l.append_array([["angkat"], ["ke", q], ["gerak", "ambil", 0.6], ["taruh", d.benda]])
			else: l.append_array([["ke", q], ["gerak", "ambil", 0.7], ["angkat"]])
			if k < int(d.n) - 1: l.append(["naik"])
		l.append(["gerak", ["seka", "catat", "lambai"][randi() % 3], 1.8])
	else:
		l = [["ke", tuju]]
		for a in d.get("anim", ["periksa"]): l.append(["gerak", a, 2.2])
	if randf() < 0.5: l.append(["kata", d.ujar])
	keluar(m, l)


## Turunkan sopirnya sekarang juga untuk mengerjakan langkah-langkah ini.
func keluar(m: Mobil, langkah: Array) -> void:
	var d := def(m.id)
	if d.is_empty():
		return
	var o: Sopir = turun.get(m.id)
	if o == null:
		o = Sopir.new(m, d)
		o.grid = lalin.grid
		o.ujar = func(n, t): w.penduduk.balon.ucap(n, t if t is String else t[randi() % t.size()])
		o.taruh = _taruh
		w.sorted.add_child(o)
		turun[m.id] = o
		_kosongkan_jok(m, true)
		if m.dekat: w.suara_di("pintu", m.pos, 0.35)
	o.kerjakan(langkah, lalin._samping(m))


## Sisa pekerjaannya diganti, misalnya karena pemain sudah membantu.
func potong(m: Mobil, langkah: Array) -> void:
	if turun.has(m.id): (turun[m.id] as Sopir).kerjakan(langkah, (turun[m.id] as Sopir).pos)
	m.wait = minf(m.wait, 6.0)


## Motor dan sepeda tampak tanpa pengendara selama sopirnya di luar.
func _kosongkan_jok(m: Mobil, ya: bool) -> void:
	if m.varian != m.diam: m.node.varian = m.diam if ya else m.varian


func _taruh(at: Vector2, g: String) -> void:
	var sp := Sprite2D.new()
	Art.put(sp, "obj/" + g)
	sp.position = at.round()
	w.sorted.add_child(sp)
	_barang.append([sp, SISA_BARANG])
	w.suara_di("kotak", at, 0.4)


func _masuk(id: String) -> void:
	var o: Sopir = turun[id]
	turun.erase(id)
	_kosongkan_jok(o.m, false)
	o.queue_free()


func tick(delta: float) -> void:
	for k in turun.keys():
		var o: Sopir = turun[k]
		if not o.m.dekat or o.m.st != "singgah":
			_masuk(k)
			continue
		o.m.wait = maxf(o.m.wait, 0.6)
		o.tick(delta)
		if o.usai: _masuk(k)
	for i in range(_barang.size() - 1, -1, -1):
		var b: Array = _barang[i]
		b[1] -= delta
		if b[1] < 1.0: (b[0] as Sprite2D).modulate.a = maxf(0.0, b[1])
		if b[1] <= 0.0:
			b[0].queue_free()
			_barang.remove_at(i)


# ---------------------------------------------------------------- pemain
func sasaran() -> Array:
	var out := []
	if not w.player.visible:
		return out
	for k in turun:
		var o: Sopir = turun[k]
		out.append({"jenis": "sopir", "id": k, "pos": o.pos, "r": 44.0, "teks": Db.t("Sapa %s") % o.d.nama, "ikon": "bicara"})
	return out


## Sesudah ini ia ke mana.
func berikut(m: Mobil) -> String:
	var l: Array = m.henti
	if l.is_empty(): return Db.t("pangkalan")
	return sebut(l[(maxi(0, m.ke) + 1) % l.size()])


static func sebut(at: String) -> String:
	if at.begins_with("@"): return Db.t("kebun")
	var n := Tumpangan.sebut(at)
	return n if n != "" else Db.t("tempat berikutnya")


func dialog(ui: Antarmuka, id: String) -> Dialog:
	var s := w.sim.s
	var o: Sopir = turun.get(id)
	if o == null:
		return null
	var m := o.m
	var d := o.d
	var t: Dictionary = Db.drivers.tanya
	var kini: String = (t.kerja[(s.day + int(s.hour)) % t.kerja.size()] as String).format({"kerja": d.kerja, "di": sebut(m.henti[clampi(m.ke, 0, m.henti.size() - 1)]) if not m.henti.is_empty() else Db.t("jalan"), "ke": berikut(m)})
	kini = kini.left(1).to_upper() + kini.substr(1)
	var pil := []
	if d.has("benda") and not Layanan.sudah(s, "sopir_" + id):
		pil.append([Db.t("Saya bantu turunkan"), func(): bantu(id), d.get("ikon", "kotak"), "Emas"])
	pil.append([Db.t("Hati-hati di jalan"), func():
		if turun.has(id): w.penduduk.balon.ucap(turun[id], t.pamit[randi() % t.pamit.size()]), "jabat"])
	var g := Dialog.new(ui, "", [d.ujar[(s.day + absi(id.hash())) % d.ujar.size()], kini], pil)
	g.wajah = d.gambar
	g.speaker = d.nama
	g.role = d.kerja
	return g


func bantu(id: String) -> void:
	var o: Sopir = turun.get(id)
	if o == null:
		return
	var s := w.sim.s
	Layanan.tandai(s, "sopir_" + id)
	w.player.face(o.pos - w.player.pos)
	w.player.play_action("ambil", 1.8, 3)
	_taruh(w.player.pos + w.player.facing() * 22.0, o.d.benda)
	potong(o.m, [["hadap", w.player.pos], ["kata", Db.drivers.tanya.bantu], ["gerak", "salam", 2.0]])
	var u := 8000 + (absi(id.hash()) + s.day) % 5 * 1000
	Economy.earn(s, u, "Lain-lain")
	s.energy = maxf(0.0, s.energy - 2.0)
	Reputasi.add(s, "warga", 0.5)
	s.bump("tolong_warga")
	w.sim.gain_xp(6)
	w.sim.after()
	w.fx.say("+" + Fmt.rp(u), w.player.pos - Vector2(0, 60), Color("ffd84d"))
	Sfx.play("koin", 0.6)
