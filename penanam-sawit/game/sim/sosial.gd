class_name Sosial
extends RefCounted
## Pergaulan antarwarga yang terus berjalan walau pemain tidak melihatnya: siapa bertemu siapa, siapa makin akrab atau bertengkar,
## dan kabar yang menyebar dari mulut ke mulut. Memakai acak sendiri supaya tidak menggeser acak aturan main lain.

const AKRAB := 60.0
const MUSUH := -20.0
const GOSIP_MAKS := 10
const UMUR := 7                    ## hari sebelum sebuah kabar basi
const PEMAIN := "@pemain"


static func kunci(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


static func _awal(a: String, b: String, k: String) -> float:
	if Db.talks.awal.has(k):
		return float(Db.talks.awal[k])
	var x := Db.orang(a)
	var y := Db.orang(b)
	if rumah_dari(a) == rumah_dari(b) and not rumah_dari(a) in ["barak", "barak_riski", "apartemen", "sasana"]:
		return 70.0
	return 32.0 if x.get("peran", "a") == y.get("peran", "b") else 8.0


## Keakraban dua orang: -100 bermusuhan sampai 100 sahabat.
static func akrab(s: GameState, a: String, b: String) -> float:
	var k := kunci(a, b)
	return float(s.akrab[k]) if s.akrab.has(k) else _awal(a, b, k)


static func ubah(s: GameState, a: String, b: String, n: float, tempat := "") -> void:
	var lama := akrab(s, a, b)
	var baru := clampf(lama + n, -100.0, 100.0)
	s.akrab[kunci(a, b)] = snappedf(baru, 0.1)
	if lama < AKRAB and baru >= AKRAB:
		kabar(s, "akrab", ["@" + a, "@" + b, "#" + tempat], a)
	elif lama > MUSUH and baru <= MUSUH:
		kabar(s, "cekcok", ["@" + a, "@" + b, "#" + tempat], a)
		Batin.ingat(s, a, "cekcok", "@" + b, 0.8)
		Batin.ingat(s, b, "cekcok", "@" + a, 0.8)
		Dunia.cekcok(s, a, b, tempat)
	elif lama <= MUSUH and baru >= 0.0:
		kabar(s, "damai", ["@" + a, "@" + b, "#" + tempat], a)
		Batin.ingat(s, a, "damai", "@" + b)
		Batin.ingat(s, b, "damai", "@" + a)
	if s.akrab.size() > 700:                       # simpan yang benar-benar berbeda dari biasanya
		for k in s.akrab.keys():
			if absf(float(s.akrab[k]) - _awal(k.get_slice("|", 0), k.get_slice("|", 1), k)) < 12.0:
				s.akrab.erase(k)


# ---------------------------------------------------------------- hubungan dan perselisihan
## `s.relasi["a|b"]` = {j: jasa, berapa kali saling menolong atau berbaikan; u: jam berselisihnya reda, 0 kalau tidak; s: soalnya; h: hari mulainya}
const HUBUNGAN := {"baru": ["Baru kenal", "tanya"], "teman": ["Teman", "teman"], "akrab": ["Akrab", "senang"], "percaya": ["Saling percaya", "percaya"], "musuh": ["Tidak akur", "tersinggung"], "selisih": ["Sedang berselisih", "marah"]}
const KENAL := 14.0


## Hubungan dua orang dalam satu kata: kunci HUBUNGAN.
static func status(s: GameState, a: String, b: String) -> String:
	if not selisih(s, a, b).is_empty(): return "selisih"
	var k := akrab(s, a, b)
	if k <= MUSUH: return "musuh"
	if k < KENAL: return "baru"
	if k >= AKRAB or saling_percaya(s, a, b) >= 62.0: return "percaya" if saling_percaya(s, a, b) >= 62.0 else "akrab"
	return "teman"


## Seberapa besar mereka bisa saling diandalkan: tumbuh dari keakraban, keluarga, dan berapa kali mereka berbaikan atau menolong.
static func saling_percaya(s: GameState, a: String, b: String) -> float:
	return akrab(s, a, b) * 0.62 + float(s.relasi.get(kunci(a, b), {}).get("j", 0)) * 9.0 + (16.0 if rumah_dari(a) == rumah_dari(b) else 0.0)


## Perselisihan yang sedang berjalan di antara keduanya, atau {}.
static func selisih(s: GameState, a: String, b: String) -> Dictionary:
	var r: Dictionary = s.relasi.get(kunci(a, b), {})
	return r if float(r.get("u", 0.0)) > Kejadian.sekarang(s) else {}


## Mulai berselisih soal `soal`. Lamanya menurut mudah tidaknya mereka marah; sesudah itu reda sendiri kalau tidak sempat berbaikan.
static func berselisih(s: GameState, a: String, b: String, soal: String, tempat := "") -> void:
	var r: Dictionary = s.relasi.get_or_add(kunci(a, b), {"j": 0})
	var marah := (Batin.sifat(a, "marah") + Batin.sifat(b, "marah")) * 0.5
	r.merge({"u": snappedf(Kejadian.sekarang(s) + 4.0 + marah * 26.0, 0.01), "s": soal, "h": s.day}, true)
	ubah(s, a, b, -5.0, tempat)
	kabar(s, "selisih", ["@" + a, "@" + b, "$soal:" + soal], a)
	for e in [[a, b], [b, a]]:
		Batin.rasa(s, e[0], "marah" if Batin.sifat(e[0], "marah") > 0.4 else "tersinggung", 0.5)
		Batin.ingat(s, e[0], "cekcok", "@" + e[1], 0.5)


static func berdamai(s: GameState, a: String, b: String, tempat := "") -> void:
	var r: Dictionary = s.relasi.get_or_add(kunci(a, b), {"j": 0})
	var tadi := float(r.get("u", 0.0)) > Kejadian.sekarang(s)
	r.j = mini(6, int(r.get("j", 0)) + 1)
	r.erase("u")
	r.erase("s")
	ubah(s, a, b, 9.0, tempat)
	if tadi: kabar(s, "damai", ["@" + a, "@" + b, "#" + tempat], a)
	for e in [[a, b], [b, a]]:
		Batin.rasa(s, e[0], "senang", 0.45)
		Batin.ingat(s, e[0], "damai", "@" + e[1])


## Yang sedang berselisih dengannya, atau "".
static func sedang_selisih(s: GameState, id: String) -> String:
	for k: String in s.relasi:
		if float(s.relasi[k].get("u", 0.0)) <= Kejadian.sekarang(s): continue
		if k.get_slice("|", 0) == id: return k.get_slice("|", 1)
		if k.get_slice("|", 1) == id: return k.get_slice("|", 0)
	return ""


## Buang yang rusak dari simpanan dan yang sudah tidak berarti.
static func rapikan(s: GameState) -> void:
	for k in s.relasi.keys():
		var r: Variant = s.relasi[k]
		if not k is String or (k as String).count("|") != 1 or not r is Dictionary or Db.orang(k.get_slice("|", 0)).is_empty() or Db.orang(k.get_slice("|", 1)).is_empty():
			s.relasi.erase(k)
			continue
		r["j"] = clampi(int(r.get("j", 0)), 0, 6)
		if r.has("u") and (not (r.u is float or r.u is int) or not Db.kampung.soal.has(str(r.get("s", "")))):
			r.erase("u")
			r.erase("s")


static func _semua() -> Array:
	return Db.npcs + Db.folk.orang


## Sahabat terdekat di luar rumahnya, atau "" kalau belum ada yang benar-benar dekat.
static func terdekat(s: GameState, id: String) -> String:
	var rumah := rumah_dari(id)
	var top := 14.0
	var out := ""
	for d in _semua():
		if d.id == id or rumah_dari(d.id) == rumah:
			continue
		var k := akrab(s, id, d.id)
		if k > top:
			top = k
			out = d.id
	return out


## Orang yang sedang bermusuhan dengannya, atau "".
static func lawan(s: GameState, id: String) -> String:
	var top := MUSUH
	var out := ""
	for d in _semua():
		if d.id != id and akrab(s, id, d.id) <= top:
			top = akrab(s, id, d.id)
			out = d.id
	return out


## Hubungan yang paling terasa bagi orang ini, [[id, kunci HUBUNGAN], ...]: teman di luar rumahnya lebih dulu, yang renggang di belakang.
static func terasa(s: GameState, id: String, maks := 5) -> Array:
	var rumah := rumah_dari(id)
	var dekat := []
	var renggang := []
	for d in _semua():
		if d.id == id or rumah_dari(d.id) == rumah: continue
		var j := status(s, id, d.id)
		if j in ["musuh", "selisih"]: renggang.append([d.id, j])
		elif j != "baru" and akrab(s, id, d.id) > KENAL: dekat.append([d.id, j, akrab(s, id, d.id)])
	dekat.sort_custom(func(a, b): return a[2] > b[2] if a[2] != b[2] else a[0] < b[0])
	renggang = renggang.slice(0, 2)
	return dekat.slice(0, maks - renggang.size()).map(func(e): return [e[0], e[1]]) + renggang


static func rumah_dari(id: String) -> String:
	return Db.get_def("orang", id).get("rumah", Db.folk.rumah.get(id, id))


## Satu jam pergaulan di seluruh desa dan kota.
static func jam(s: GameState) -> void:
	cicil(s, siapkan(s), 1 << 30)


## Pertemuan satu jam menghitung tempat 160 orang lebih. Selama bermain dikerjakan sedikit demi sedikit lewat `cicil`.
static func siapkan(s: GameState) -> Dictionary:
	if s.hour < 5.5 or s.hour > 22.0:
		return {}
	return {"benih": s.seed_value * 31 + s.day * 24 + int(s.hour), "i": 0, "per": {}}


## Kembali true kalau pertemuan jam ini sudah selesai dihitung.
static func cicil(s: GameState, k: Dictionary, n: int) -> bool:
	if k.is_empty():
		return true
	var tokoh: int = Db.npcs.size()
	var semua: int = tokoh + Db.folk.orang.size()
	while n > 0 and int(k.i) < semua:
		var i: int = k.i
		_catat(k.per, s, Db.npcs[i] if i < tokoh else Db.folk.orang[i - tokoh], i < tokoh)
		k.i = i + 1
		n -= 1
	if int(k.i) < semua:
		return false
	_bertemu(s, k.per, int(k.benih))
	return true


static func _bertemu(s: GameState, per: Dictionary, benih: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = benih
	for t in per:
		var l: Array = per[t]
		if l.size() < 2:
			continue
		for i in mini(3, l.size() / 2):
			var a: String = l[rng.randi() % l.size()]
			var b: String = l[rng.randi() % l.size()]
			if a != b:
				temu(s, a, b, t, rng)
		for g in s.gosip:                         # kabar dibawa ke mana pun orangnya pergi
			var tahu := l.filter(func(id): return g.t.has(id))
			if not tahu.is_empty() and tahu.size() < l.size() and rng.randf() < 0.42:
				if tahu.all(func(id): return Batin.percaya_kabar(s, id, g) == "tidak"):
					continue                          # yang tidak percaya tidak ikut menyebarkan
				var baru: String = l.filter(func(id): return not g.t.has(id))[rng.randi() % (l.size() - tahu.size())]
				dengar(g, baru)
				if g.a.has("@" + baru) and g.k in ["cekcok", "curi", "desas"]:
					Batin.rasa(s, baru, "tersinggung" if Batin.sifat(baru, "marah") > 0.35 else "malu", 0.6)      # mendengar dirinya dibicarakan


static func _catat(per: Dictionary, s: GameState, d: Dictionary, tokoh: bool) -> void:
	var at: String = NpcLogic.plan(s, d, tokoh)[0]
	if at.begins_with("pulang:") or at.begins_with("@") or at.begins_with("patroli:") or at.begins_with("keliling:") or at.begins_with("kendara:"):
		return
	at = NpcLogic.pokok(at.trim_prefix("dalam:"))
	if not per.has(at):
		per[at] = []
	per[at].append(d.id)


## Dua orang bertemu: keakraban bergeser sedikit.
static func temu(s: GameState, a: String, b: String, tempat: String, rng: RandomNumberGenerator) -> void:
	if not selisih(s, a, b).is_empty():                # di luar pandangan pun yang berselisih bisa saling menghampiri
		if rng.randf() < 0.05 + 0.1 * (Batin.sifat(a, "ramah") + Batin.sifat(b, "ramah")) * 0.5: berdamai(s, a, b, tempat)
		return
	var k := akrab(s, a, b)
	if k < AKRAB and rng.randf() < 0.0008 + 0.0012 * Batin.sifat(a, "marah"):
		berselisih(s, a, b, Db.kampung.soal.keys()[rng.randi() % Db.kampung.soal.size()], tempat)
		return
	var n := rng.randf_range(0.2, 0.9) * clampf(1.0 - k / 88.0, 0.05, 1.0)
	if k < 0.0:
		n = -rng.randf_range(0.2, 1.0) if rng.randf() < 0.45 else n
		if k <= MUSUH and rng.randf() < 0.02:
			n = absf(k) + 6.0                         # berbaikan
	elif rng.randf() < 0.0012 and k < 60.0:
		n = -(k + 24.0)                              # salah paham besar
	ubah(s, a, b, n, tempat)


## `id` baru saja mendengar kabar ini. Lewat Vina ceritanya selalu bertambah.
static func dengar(g: Dictionary, id: String) -> void:
	if g.t.has(id):
		return
	if g.t.size() < 48:
		g.t.append(id)
	if id == "vina" or int(g.get("s", 0)) == 0 and Batin.sifat(id, "usil") > 0.8 and Batin._acak(id, str(g.a)) < 0.4:
		g.n = mini(2, int(g.n) + 1)


# ---------------------------------------------------------------- kabar
## Kabar baru yang mulai diketahui `saksi`. Isinya disimpan sebagai rujukan, jadi ikut berganti bahasa.
static func kabar(s: GameState, k: String, isi: Array, saksi := "vina") -> void:
	var baru := 0
	for g in s.gosip:
		if g.k == k and g.a == isi:
			return
		baru += int(int(g.h) == s.day)
	if baru >= 3 and not isi.has(PEMAIN):
		return
	s.gosip.append({"k": k, "a": isi, "h": s.day, "n": 0, "t": [saksi]})
	while s.gosip.size() > GOSIP_MAKS:
		s.gosip.pop_front()


## Kabar tentang pemain: disaksikan orang yang paling dekat dengan urusan itu.
static func tentang_pemain(s: GameState, k: String, isi: Array = [], saksi := "vina") -> void:
	kabar(s, k, [PEMAIN] + isi, saksi)


static func hari(s: GameState) -> void:
	s.gosip = s.gosip.filter(func(g): return s.day - int(g.h) <= UMUR and Db.talks.gosip.has(g.k))
	for k in s.relasi.keys():                          # yang sudah reda dan tidak punya jasa tidak perlu diingat
		var r: Dictionary = s.relasi[k]
		if float(r.get("u", 0.0)) <= Kejadian.sekarang(s):
			r.erase("u")
			r.erase("s")
			if int(r.get("j", 0)) == 0: s.relasi.erase(k)


## Rujukan menjadi nama dalam bahasa sekarang: "@pemain", "@vina", "#balai", "$quest:u1", atau teks biasa.
static func sebut(s: GameState, a: String) -> String:
	if a == PEMAIN:
		return s.player_name
	if a.begins_with("@"):
		return Db.orang(a.substr(1)).get("nama", "")
	if a.begins_with("#"):
		var n := Tempat.nama(a.substr(1))
		return n if n != "" else Db.t("pasar")
	if a.begins_with("$"):
		var id := a.get_slice(":", 1)
		match a.get_slice(":", 0):
			"$soal": return Db.kampung.soal.get(id, "")
			"$item": return Db.items.get(id, {}).get("nama", id)
			"$peristiwa": return Sapaan._kecil(Dunia.def(id).get("nama", id))
			"$karier": return Db.career[clampi(int(id), 0, Db.career.size() - 1)].nama
			"$kisah": return Cerita.penutup(id.get_slice(".", 0), id.get_slice(".", 1)).get("gosip", "").replace("{pemain}", s.player_name)
		var d := Db.get_def(a.get_slice(":", 0).substr(1), id)
		if a.begins_with("$kerja"):               # nama pekerjaan berada di tengah kalimat
			return Sapaan._kecil(d.get("nama", id))
		return d.get("nama", d.get("judul", id))
	return Db.t(a)


static func teks(s: GameState, g: Dictionary) -> String:
	if g.k == "desas":
		var e := Batin.desas((g.a[0] as String).get_slice(":", 1))
		return e.teks[mini(2, int(g.n))] if not e.is_empty() else ""
	return (Db.talks.gosip[g.k][mini(2, int(g.n))] as String).format(g.a.map(func(x): return sebut(s, x)))


## Kabar yang diketahui `a`, tidak menyangkut dirinya, dan belum didengar `b`. {} kalau tidak ada.
static func untuk(s: GameState, a: String, b := "") -> Dictionary:
	for i in range(s.gosip.size() - 1, -1, -1):
		var g: Dictionary = s.gosip[i]
		if g.t.has(a) and not g.a.has("@" + a) and (b == "" or not g.t.has(b) and not g.a.has("@" + b) and Batin.percaya_kabar(s, a, g) != "tidak"):
			return g
	return {}


## Kabar terbaru di seluruh desa, untuk Vina dan papan pengumuman.
static func terbaru(s: GameState) -> Array:
	var out: Array = s.gosip.duplicate()
	out.reverse()
	return out
