class_name Tempat
extends RefCounted
## Tempat umum di peta: jam buka, hari libur, dan daftar layanannya. Isinya dari data/tempat.json.

const BUKAN_HUNIAN := ["rumah_sakit", "rumah_makan"]


static func def(id: String) -> Dictionary:
	return Db.places.get(id, {})


## Rumah warga: pintunya diketuk, bukan dilayani.
static func hunian(id: String) -> bool:
	return id.begins_with("rumah_") and not id in BUKAN_HUNIAN


static func nama(id: String) -> String:
	if Db.shops.has(id):
		return Db.shops[id].nama
	var n: String = Db.get_def("bangunan", id).get("nama", "")
	return n if n != "" else Db.t(Db.folk.nama.get(id, ""))


static func ikon(id: String) -> String:
	return def(id).get("ikon", "rumah")


## Lampunya menyala semalaman.
static func malam(id: String) -> bool:
	return def(id).get("malam", false)


## [buka, tutup] atau [] kalau selalu terbuka. Keputusan warga bisa memperpanjang jam puskesmas.
static func jam(id: String, s: GameState = null) -> Array:
	var d := def(id)
	if d.has("npc"):
		return Db.get_def("npc", d.npc).get("buka", [])
	var j: Array = d.get("buka", [])
	if s != null and id == "puskesmas" and Acara.efek(s, "klinik_malam") != 1.0:
		return [j[0], roundf(float(j[1]) * Acara.efek(s, "klinik_malam"))]
	return j


static func libur(s: GameState, id: String) -> bool:
	return def(id).get("libur", []).any(func(h): return int(h) == s.weekday())


static func buka(s: GameState, id: String) -> bool:
	if libur(s, id) or not s.kejadian.is_empty() and Kejadian.tutup(s, id) != "":
		return false
	var j := jam(id, s)
	return j.is_empty() or s.hour >= j[0] and s.hour < j[1]


static func jam_teks(id: String, s: GameState = null) -> String:
	var j := jam(id, s)
	return Db.t("sepanjang hari") if j.is_empty() else "%s-%s" % [Fmt.clock(j[0]), Fmt.clock(j[1])]


## Alasan pintunya tertutup, atau "".
static func tutup(s: GameState, id: String) -> String:
	if buka(s, id):
		return ""
	var sebab := Kejadian.tutup(s, id)
	if sebab != "":
		return sebab
	if libur(s, id):
		return Db.t("Hari %s libur.") % s.weekday_name()
	var j := jam(id, s)
	return Db.t("Tutup. Buka pukul %s sampai %s.") % [Fmt.clock(j[0]), Fmt.clock(j[1])]


## Titik di depan pintu bangunan atau toko.
static func pintu(id: String) -> Vector2:
	var b := Db.get_def("bangunan", id)
	if not b.is_empty():
		return Vector2(b.pintu[0], b.pintu[1])
	var t: Dictionary = Db.shops.get(id, {})
	return Vector2(t.x, t.y) if not t.is_empty() else Vector2.INF


## Letak apa saja yang punya nama: tempat, bangunan, toko, atau "@x,y".
static func titik(id: String) -> Vector2:
	if id.begins_with("@"):
		return Vector2(float(id.get_slice(",", 0).substr(1)), float(id.get_slice(",", 1)))
	if Db.map.tempat.has(id):
		return Vector2(Db.map.tempat[id][0], Db.map.tempat[id][1])
	return pintu(id)


## Di seberang sungai: hanya bisa dicapai lewat jembatan yang sudah diperbaiki, atau dengan perahu.
static func timur(p: Vector2) -> bool:
	var row: Array = Db.map.sungai[clampi(int(p.y / 64.0), 0, Db.map.sungai.size() - 1)]
	return p.x > row[0]


static func terjangkau(s: GameState, p: Vector2) -> bool:
	return s.flags.get("jembatan", false) or timur(p) == timur(s.player_pos)
