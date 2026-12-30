class_name Setelan
extends RefCounted
## Penampilan pemain: setelan, aksesori, dan gaya. Semuanya hanya hiasan, tidak mengubah kemampuan. Isinya dari data/skin.json.
## `s.skin` = {pakai, punya: [], aks: {letak: id}, aks_punya: [], tanya: nama yang sudah pernah ditawari}
## Setelan bertema presiden adalah karakter fiksi bergaya parodi. Terbuka kalau nama petaninya cocok, dan selalu lewat persetujuan pemain.

const AWAL := {"pakai": "petani", "punya": [], "aks": {}, "aks_punya": [], "tanya": ""}


static func isi(s: GameState) -> Dictionary:
	if s.skin.is_empty(): s.skin = AWAL.duplicate(true)
	return s.skin


static func def(id: String) -> Dictionary:
	return Db.get_def("skin", id)


static func semua() -> Array:
	return Db.skin.skin


static func tokoh(id: String) -> bool:
	return def(id).has("tokoh")


static func kini(s: GameState) -> String:
	return isi(s).pakai


## Nama gambar pemain untuk potret dan antarmuka. Kembali ke "petani" kalau lembarnya belum dimuat.
static func rupa() -> String:
	if Game.sim == null:
		return "petani"
	var id := kini(Game.sim.s)
	return id if Art.has("potret/%s/biasa" % id) else "petani"


static func punya(s: GameState, id: String) -> bool:
	return not tokoh(id) and int(def(id).get("harga", 0)) == 0 or isi(s).punya.has(id)


## Presiden yang namanya cocok dengan nama ini, atau "".
static func cocok(nama: String) -> String:
	var t := " " + " ".join(nama.to_lower().replace(".", " ").split(" ", false)) + " "
	for d in semua():
		for k: String in d.get("kunci", []):
			if t.contains(" " + " ".join(k.replace(".", " ").split(" ", false)) + " "):
				return d.id
	return ""


## Penampilan yang perlu ditawarkan kepada pemain karena namanya. Sekali untuk setiap nama.
static func tawaran(s: GameState) -> String:
	var id := cocok(s.player_name)
	return "" if id == "" or isi(s).tanya == s.player_name or kini(s) == id else id


static func jawab(s: GameState, id: String, mau: bool) -> void:
	isi(s).tanya = s.player_name
	if mau:
		terima(s, id)
		isi(s).pakai = id


static func terima(s: GameState, id: String) -> void:
	if not isi(s).punya.has(id): isi(s).punya.append(id)


static func pakai(s: GameState, id: String) -> String:
	if def(id).is_empty() or not punya(s, id):
		return Db.t("Setelan itu belum kamu punya")
	isi(s).pakai = id
	return ""


static func beli(s: GameState, id: String) -> String:
	if tokoh(id):
		return Db.t("Setelan ini terbuka kalau nama petanimu cocok")
	if not punya(s, id):
		if not Economy.pay(s, int(def(id).harga), "Belanja"):
			return Db.t("Uang belum cukup")
		terima(s, id)
	return pakai(s, id)


# ---------------------------------------------------------------- aksesori
static func aks(id: String) -> Dictionary:
	return Db.get_def("aksesori", id)


static func dipakai(s: GameState, id: String) -> bool:
	return isi(s).aks.get(aks(id).letak, "") == id


## Beli bila perlu, lalu pasang. Yang sudah terpasang dilepas.
static func pasang(s: GameState, id: String) -> String:
	var x := isi(s)
	var d := aks(id)
	if d.is_empty():
		return Db.t("Barang itu tidak ada")
	if dipakai(s, id):
		x.aks.erase(d.letak)
		return ""
	if not x.aks_punya.has(id):
		if not Economy.pay(s, int(d.harga), "Belanja"):
			return Db.t("Uang belum cukup")
		x.aks_punya.append(id)
	x.aks[d.letak] = id
	return ""


# ---------------------------------------------------------------- gaya
## Gaya khas setelan yang sedang dipakai, lalu gaya umum: [{nama, anim, detik, putaran, ikon, ujar, tanggap, ikut}].
static func daftar_gaya(s: GameState) -> Array:
	var out := []
	var d := def(kini(s))
	if d.has("gaya"): out.append(d.gaya.merged({"id": "khas"}))
	return out + Db.skin.gaya


static func gaya(s: GameState, id: String) -> Dictionary:
	for g in daftar_gaya(s):
		if g.id == id: return g
	return {}


static func ganti_nama(s: GameState, nama: String) -> String:
	nama = nama.strip_edges().strip_escapes().left(20)
	if nama == "":
		return Db.t("Namanya jangan kosong")
	if nama == s.player_name:
		return Db.t("Itu sudah namamu")
	s.player_name = nama
	return ""


## Buang isi yang rusak atau tidak dikenal lagi dari simpanan.
static func rapikan(s: GameState) -> void:
	var x: Dictionary = AWAL.duplicate(true)
	for k in x:
		if typeof(s.skin.get(k)) == typeof(x[k]): x[k] = s.skin[k]
	x.punya = x.punya.filter(func(i): return i is String and not def(i).is_empty())
	x.aks_punya = x.aks_punya.filter(func(i): return i is String and not aks(i).is_empty())
	for l in x.aks.keys():
		if not x.aks[l] is String or not x.aks_punya.has(x.aks[l]) or aks(x.aks[l]).letak != l: x.aks.erase(l)
	s.skin = x
	if def(x.pakai).is_empty() or not punya(s, x.pakai): x.pakai = "petani"
