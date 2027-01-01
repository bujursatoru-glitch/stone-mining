class_name MemeLogic
extends RefCounted
## Aturan Semesta Meme yang tidak butuh gambar: siapa sedang di mana menurut hari dan jamnya, adegan mana yang boleh dimainkan, boneka
## Cimol yang sesekali hilang, dan catatan yang sudah ditemukan pemain. Panggungnya world/meme.gd, naskahnya data/meme.json.
##
## `s.meme` = {temu: {tokoh: hari}, lihat: {adegan: banyaknya ditonton}, nanti: {adegan: jam boleh lagi}, kabar: [adegan terakhir],
##   sayang: 0..100 kedekatan Cimol dengan pemain, boneka: {h: hari terakhir kali beres, bawa: hari pemain memungutnya}, hadiah: {tokoh: hari}}

const AWAL := {"temu": {}, "lihat": {}, "nanti": {}, "kabar": [], "sayang": 0.0, "boneka": {}, "hadiah": {}}
const KABAR := 6
const SELANG := 3                  ## bonekanya hilang sekali dalam sekian hari


static func siap(s: GameState) -> Dictionary:
	for k in AWAL:
		if typeof(s.meme.get(k)) != typeof(AWAL[k]) and not (AWAL[k] is float and s.meme.get(k) is int):
			s.meme[k] = AWAL[k].duplicate() if AWAL[k] is Dictionary or AWAL[k] is Array else AWAL[k]
	return s.meme


static func rapikan(s: GameState) -> void:
	if s.meme.is_empty(): return
	var p := siap(s)
	for k in ["lihat", "nanti"]:
		for id in p[k].keys():
			if def(str(id)).is_empty() or not (p[k][id] is float or p[k][id] is int): p[k].erase(id)
	for k in ["temu", "hadiah", "boneka"]:
		for id in p[k].keys():
			if not (p[k][id] is float or p[k][id] is int): p[k].erase(id)
	p.kabar = p.kabar.filter(func(x): return x is String and not def(x).is_empty())
	p.sayang = clampf(float(p.sayang), 0.0, 100.0)


static func def(id: String) -> Dictionary:
	for d in Db.meme.adegan:
		if d.id == id: return d
	return {}


static func tokoh(id: String) -> Dictionary:
	for d in Db.meme.tokoh:
		if d.id == id: return d
	return {}


## Kelompok untuk halaman koleksi: tokoh yang tampil sendiri, lalu rombongan buah.
static func kelompok() -> Array:
	var out: Array = Db.meme.tokoh.filter(func(d): return not d.has("kelompok")).map(func(d): return {"id": d.id, "nama": d.nama, "ikon": d.ikon, "teks": d.teks, "muka": d.sprite})
	for k in Db.meme.kelompok: out.append({"id": k, "nama": Db.meme.kelompok[k].nama, "ikon": Db.meme.kelompok[k].ikon, "teks": Db.meme.kelompok[k].teks, "muka": Db.meme.tokoh.filter(func(d): return d.get("kelompok", "") == k)[0].sprite})
	return out


static func adegan_milik(k: String) -> Array:
	return Db.meme.adegan.filter(func(d): return d.tokoh == k)


# ---------------------------------------------------------------- siapa di mana
## Nama titik tempat kelompok ini berada sekarang, atau "" kalau sedang tidak keluar. Selalu sama untuk hari dan jam yang sama.
static func di(s: GameState, k: String) -> String:
	var j: Dictionary = Db.meme.jadwal[k]
	var ada := false
	for i in range(0, j.jam.size(), 2):
		if s.hour >= float(j.jam[i]) and s.hour < float(j.jam[i + 1]): ada = true
	if not ada or k != "kucing_hitam" and (WeatherLogic.is_wet(s.weather) or s.weather == "petir"): return ""      # hujan: semuanya berteduh, kecuali kucing yang tidak peduli
	var n := int(s.hour / float(j.lama)) + s.day * 5 + s.seed_value % 7
	return j.di[posmod(n, j.di.size())]


# ---------------------------------------------------------------- adegan
static func boleh(s: GameState, d: Dictionary, tempat: String, paksa := false) -> bool:
	if d.has("di") and not d.di.is_empty() and not tempat in d.di: return false
	if d.has("boneka") and d.boneka != keadaan_boneka(s): return false
	if not d.has("boneka") and d.tokoh == "kera" and keadaan_boneka(s) != "": return false      # tanpa bonekanya ia tidak ingin bermain
	if paksa: return true
	var p := siap(s)
	if d.get("pancing", false) or d.get("sekali", false) and p.lihat.has(d.id): return false
	if d.has("episode") and int(d.episode) > tayang(s): return false
	if d.id == "pegang" and not p.lihat.has("kenal_kera"): return false
	return Kejadian.sekarang(s) >= float(p.nanti.get(d.id, -1.0))


## Nomor episode Kebun Jodoh yang tayang berikutnya. Sesudah tamat semuanya boleh diputar ulang.
static func tayang(s: GameState) -> int:
	var p := siap(s)
	for d in Db.meme.adegan:
		if d.has("episode") and not p.lihat.has(d.id): return int(d.episode)
	return 99


static func bobot(s: GameState, d: Dictionary) -> float:
	var p := siap(s)
	if d.has("episode") and int(d.episode) == tayang(s): return 40.0                  # ceritanya berurutan
	var b := float(d.get("bobot", 1.0)) / (1.0 + 0.5 * float(p.lihat.get(d.id, 0)))
	var i: int = p.kabar.rfind(d.id)
	return b if i < 0 else b * 0.1 * (p.kabar.size() - i)


static func catat(s: GameState, id: String, ditonton: bool) -> void:
	var p := siap(s)
	var d := def(id)
	if d.is_empty(): return
	p.nanti[id] = snappedf(Kejadian.sekarang(s) + float(d.jeda), 0.01)
	p.kabar.append(id)
	while p.kabar.size() > KABAR: p.kabar.pop_front()
	if ditonton:
		p.lihat[id] = int(p.lihat.get(id, 0)) + 1
		s.bump("meme")


## Pertama kali melihat kelompok ini? Sekali saja seumur permainan.
static func temu(s: GameState, k: String) -> bool:
	var p := siap(s)
	if p.temu.has(k): return false
	p.temu[k] = s.day
	return true


static func sayang(s: GameState, n: float) -> void:
	var p := siap(s)
	p.sayang = clampf(float(p.sayang) + n, 0.0, 100.0)


## Hadiah kecil sesudah ikut campur, paling banyak sekali sehari per kelompok. Kembali XP-nya, 0 kalau hari ini sudah.
static func hadiah(s: GameState, k: String) -> int:
	var p := siap(s)
	if int(p.hadiah.get(k, -1)) == s.day: return 0
	p.hadiah[k] = s.day
	return 12


# ---------------------------------------------------------------- boneka Cimol
## "" kalau bonekanya ada, "hilang" kalau tercecer di desa, "bawa" kalau sudah dipungut pemain.
static func keadaan_boneka(s: GameState) -> String:
	var b: Dictionary = siap(s).boneka
	if int(b.get("bawa", -1)) == s.day: return "bawa"
	if not siap(s).lihat.has("kenal_kera") or posmod(s.day + s.seed_value, SELANG) != 0 or int(b.get("h", -1)) == s.day or s.hour < 8.0 or s.hour > 18.0: return ""
	return "hilang"


## Tempat bonekanya tercecer hari ini.
static func letak_boneka(s: GameState) -> String:
	var l: Array = Db.meme.boneka
	var n := posmod(s.seed_value + s.day / SELANG, l.size())
	return l[n] if l[n] != di(s, "kera") else l[(n + 1) % l.size()]


static func pungut(s: GameState) -> void:
	siap(s).boneka["bawa"] = s.day


static func kembalikan(s: GameState) -> void:
	siap(s).boneka = {"h": s.day}
	s.bump("boneka_pulang")
