class_name Bedeng
extends RefCounted
## Bedengan sayur: empat di halaman rumah pemain dan empat di kebun sekolah SD. Tanamannya dari data/bedeng.json.
## `s.bedeng[id]` = {jenis, umur, air: hari terakhir disiram, kering: hari tanpa air}. Bedengan kosong tidak punya catatan.

const SIRAM := 1.0
const TANAM := 1.5


static func tanaman(jenis: String) -> Dictionary:
	return Db.kebun_sayur.tanaman[jenis]


static func ada(s: GameState, id: String) -> bool:
	return s.bedeng.has(id)


static func sekolah(id: String) -> bool:
	return id.begins_with("sd")


static func matang(s: GameState, id: String) -> bool:
	return ada(s, id) and int(s.bedeng[id].umur) >= int(tanaman(s.bedeng[id].jenis).hari)


## Tahap gambar 1..4.
static func tahap(s: GameState, id: String) -> int:
	var b: Dictionary = s.bedeng[id]
	var k := float(b.umur) / float(tanaman(b.jenis).hari)
	return 4 if k >= 1.0 else (3 if k >= 0.5 else (2 if int(b.umur) > 0 else 1))


static func basah(s: GameState, id: String) -> bool:
	return WeatherLogic.is_wet(s.weather) or ada(s, id) and int(s.bedeng[id].air) == s.day


## Apa yang bisa dilakukan sekarang: tanam, siram, panen, atau lihat.
static func aksi(s: GameState, id: String) -> String:
	if not ada(s, id):
		return "tanam"
	if matang(s, id):
		return "panen"
	return "lihat" if basah(s, id) else "siram"


static func teks(s: GameState, id: String) -> String:
	match aksi(s, id):
		"tanam": return Db.t("Tanam sayur")
		"panen": return Db.t("Panen %s") % (tanaman(s.bedeng[id].jenis).nama as String).to_lower()
		"siram": return Db.t("Siram %s") % (tanaman(s.bedeng[id].jenis).nama as String).to_lower()
	var t := tanaman(s.bedeng[id].jenis)
	return Db.t("%s, %d hari lagi") % [t.nama, int(t.hari) - int(s.bedeng[id].umur)]


static func ikon(s: GameState, id: String) -> String:
	return "cangkul" if not ada(s, id) else ("gembor" if aksi(s, id) == "siram" else s.bedeng[id].jenis)


static func tanam(sim: Sim, id: String, jenis: String) -> String:
	var s := sim.s
	if ada(s, id):
		return Db.t("Bedengan ini sudah ditanami.")
	var t := tanaman(jenis)
	if s.bag.count(t.benih) < 1:
		return Db.t("Belum punya %s.") % Db.items[t.benih].nama
	if s.energy < TANAM:
		return Db.t("Terlalu lelah.")
	s.bag.take(t.benih, 1)
	s.energy -= TANAM
	s.bedeng[id] = {"jenis": jenis, "umur": 0, "air": 0, "kering": 0}
	sim.gain_xp(4)
	s.bump("sayur_tanam")
	sim.kabar.emit("bedeng", {"id": id})
	sim.after()
	return ""


static func siram(sim: Sim, id: String) -> String:
	var s := sim.s
	if not ada(s, id) or basah(s, id):
		return Db.t("Tanahnya masih basah.")
	if s.energy < SIRAM:
		return Db.t("Terlalu lelah.")
	s.energy -= SIRAM
	s.bedeng[id].air = s.day
	sim.gain_xp(2)
	if sekolah(id):
		Sekolah.dekati(s, "sd", 0.6)
	sim.kabar.emit("bedeng", {"id": id})
	sim.after()
	return ""


## Kembali {item, n, sekolah}. Panen kebun sekolah masuk ke Dapur MBG dan pemain membawa pulang seikat.
static func panen(sim: Sim, id: String) -> Dictionary:
	var s := sim.s
	if not matang(s, id):
		return {}
	var b: Dictionary = s.bedeng[id]
	var t := tanaman(b.jenis)
	var n := maxi(1, int(t.hasil[1]) - int(b.kering))
	s.bedeng.erase(id)
	var out := {"item": t.hasil[0], "n": n, "sekolah": sekolah(id)}
	if out.sekolah:
		Mbg.terima(s, t.hasil[0], n - 1)
		Sekolah.dekati(s, "sd", 3.0)
		Reputasi.add(s, "warga", 0.6)
		out.n = 1
	s.bag.add(t.hasil[0], out.n)
	s.bump("sayur_panen", n)
	sim.gain_xp(6 + n)
	sim.kabar.emit("bedeng", {"id": id})
	sim.after()
	return out


## Malam berlalu. Yang tidak disiram berhenti tumbuh; kalau dibiarkan terlalu lama, tanamannya layu.
static func hari(s: GameState, hujan: bool) -> Array:
	var out := []
	for id in s.bedeng.keys():
		var b: Dictionary = s.bedeng[id]
		var piket: bool = sekolah(id) and (s.day - 2) % 7 < 6              # murid piket menyiram kecuali hari Minggu
		if hujan or piket or int(b.air) == s.day - 1:
			b.umur = int(b.umur) + 1
		elif not matang(s, id):
			b.kering = int(b.kering) + 1
			if int(b.kering) >= int(Db.kebun_sayur.kering_mati):
				s.bedeng.erase(id)
				out.append(Db.t("%s di halaman layu karena tidak disiram.") % tanaman(b.jenis).nama)
				continue
		if matang(s, id) and not b.get("kabar", false):
			b["kabar"] = true
			if not sekolah(id):
				out.append(Db.t("%s di halaman siap dipanen.") % tanaman(b.jenis).nama)
	if (s.day - 1) % 7 == 0:
		for i in 4:
			var id := "sd%d" % i
			if matang(s, id) and int(s.bedeng[id].umur) > int(tanaman(s.bedeng[id].jenis).hari) + 4:
				Mbg.terima(s, tanaman(s.bedeng[id].jenis).hasil[0], int(tanaman(s.bedeng[id].jenis).hasil[1]))        # dipanen murid sendiri
				s.bedeng.erase(id)
		piket_tanam(s)
	return out


## Kebun sekolah selalu ditanami lagi oleh murid setiap Senin, dan sudah berisi saat permainan dimulai.
static func piket_tanam(s: GameState) -> void:
	for i in 4:
		var id := "sd%d" % i
		if not ada(s, id):
			s.bedeng[id] = {"jenis": ["bayam", "kacang", "cabai", "bayam"][(i + int(s.day / 7.0)) % 4], "umur": 1 + i % 2, "air": s.day, "kering": 0}


static func benda(s: GameState) -> Array:
	return Db.map.bedeng.map(func(b): return {"id": "bedeng:" + b[0], "gbr": "bedeng1" if ada(s, b[0]) and basah(s, b[0]) else "bedeng0", "at": Vector2(b[1], b[2]), "atas": "%s%d" % [s.bedeng[b[0]].jenis, tahap(s, b[0])] if ada(s, b[0]) else ""})
