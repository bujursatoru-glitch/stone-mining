extends Node
## Semua gambar: beberapa lembar atlas dan satu daftar isi. Satu lembar per golongan (antarmuka, dunia, orang,
## kendaraan) supaya jumlah draw call kecil dan urutan gambar di layar tetap bisa digabung oleh GPU.

var rec := {}                       ## nama -> [lembar, x, y, w, h, ox, oy]
var sheets: Array[Texture2D] = []
var houses := {}                    ## sprite bangunan -> {tapak, asap, muka}
var _tex := {}
var _tambahan := {}                 ## lembar yang dimuat belakangan -> {i, awalan, nama: []}
var _kepala := {}
var _frames := {}


func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/atlas.json"))
	rec = d.rec
	houses = d.bangunan
	for n in d.lembar:
		sheets.append(load("res://art/%s.png" % n))
	muat("duo")                     # Reza Auditore dan Ladesh Gimank: warga tetap, tetapi geraknya sebanyak skin sehingga lembarnya sendiri
	muat("meme")                    # tokoh Semesta Meme dan barang yang dipegang warga selama adegan


## Lembar tambahan di art/skin yang baru dimuat saat perlu: skin pemain, aksesori, dan pratinjau lemari. Kembali false kalau tidak ada.
func muat(id: String, awalan := "") -> bool:
	if _tambahan.has(id):
		return true
	var p := "res://art/skin/%s" % id
	if not ResourceLoader.exists(p + ".png"):
		return false
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(p + ".json"))
	var i := sheets.find(null)
	if i < 0:
		i = sheets.size()
		sheets.append(null)
	sheets[i] = load(p + ".png")
	var l := []
	for n: String in d:
		var r: Array = d[n]
		r[0] = i
		rec[awalan + n] = r
		l.append(awalan + n)
	_tambahan[id] = {"i": i, "nama": l}
	_frames.clear()
	return true


## Lepaskan lembar tambahan supaya memorinya kembali.
func lepas(id: String) -> void:
	if not _tambahan.has(id):
		return
	var x: Dictionary = _tambahan[id]
	for n in x.nama:
		rec.erase(n)
		_tex.erase(n)
	sheets[x.i] = null
	_tambahan.erase(id)
	_frames.clear()


## Lepaskan semua skin selain yang disebut.
func sisakan(id: String) -> void:
	for k in _tambahan.keys():
		if not k in ["aksesori", "pratinjau", "duo", "meme", "sosial", id]: lepas(k)


## Gerak pergaulan semua warga (berdebat, meminta maaf, menengok, ...) hanya dimuat di perangkat yang memorinya cukup. Di mutu gambar
## "Hemat" gerak penggantinya dipakai lewat Orang.GANTI, jadi adegannya tetap berjalan sama.
func atur_sosial(pakai: bool) -> void:
	if pakai: muat("sosial")
	else: lepas("sosial")


## Letak kepala pada gambar "<siapa>/<gerak>/<arah>/<frame>": [x, y, miring], atau [] kalau tidak dikenal.
func kepala(n: String) -> Array:
	if _kepala.is_empty():
		_kepala = JSON.parse_string(FileAccess.get_file_as_string("res://art/skin/kepala.json"))
	var i := n.find("/")
	return _kepala.get(n.left(i), {}).get(n.substr(i + 1), [])


func has(n: String) -> bool:
	return rec.has(n)


func _rec(n: String) -> Array:
	if not rec.has(n):
		push_error("Gambar tidak ada: " + n)
		return rec["ui/titik"]
	return rec[n]


func rect(n: String) -> Rect2:
	var r := _rec(n)
	return Rect2(r[1], r[2], r[3], r[4])


## Jangkar gambar: sudut kiri atas relatif terhadap kaki benda.
func offset(n: String) -> Vector2:
	var r := _rec(n)
	return Vector2(r[5], r[6])


func sheet(n: String) -> Texture2D:
	return sheets[int(_rec(n)[0])]


func tex(n: String) -> AtlasTexture:
	if not _tex.has(n):
		var t := AtlasTexture.new()
		t.atlas = sheet(n)
		t.region = rect(n)
		_tex[n] = t
	return _tex[n]


func icon(n: String) -> AtlasTexture:
	return tex("ikon/" + n)


## Pasang gambar pada Sprite2D dengan jangkar di kaki benda.
func put(sp: Sprite2D, n: String) -> void:
	var r := _rec(n)
	sp.texture = sheets[int(r[0])]
	sp.region_enabled = true
	sp.centered = false
	sp.region_rect = Rect2(r[1], r[2], r[3], r[4])
	sp.offset = Vector2(r[5], r[6])


func sprite(n: String) -> Sprite2D:
	var sp := Sprite2D.new()
	put(sp, n)
	return sp


## Jumlah frame animasi, misalnya frames("petani/jalan/s").
func frames(prefix: String) -> int:
	if not _frames.has(prefix):
		var n := 0
		while rec.has("%s/%d" % [prefix, n]):
			n += 1
		_frames[prefix] = n
	return _frames[prefix]


## Gambar pohon. `ragam` memilih salah satu dari dua bentuk tajuk supaya barisan tidak seragam.
func palm_name(p: Palm, ragam := false) -> String:
	var st: String = Db.bal.tumbuh.tahap[p.growth_stage]
	var n: String
	if not p.bears():
		n = "sawit/%s/normal/0" % st
		if p.growth_stage < Palm.PEREMAJAAN and (p.water < 12.0 or p.health < 30.0) and rec.has("sawit/%s/kering/0" % st):
			return "sawit/%s/kering/0" % st
	else:
		var m := Mutation.top(p.mutation_ids)
		var f := 2 if p.fruit >= 1.0 else (1 if p.fruit >= 0.35 else 0)
		if m != "normal" and f == 0:
			f = 1
		elif m == "normal" and (p.water < 12.0 or p.health < 30.0) and f == 0 and rec.has("sawit/%s/kering/0" % st):
			return "sawit/%s/kering/0" % st
		n = "sawit/%s/%s/%d" % [st, m, f]
	return n + "b" if ragam and rec.has(n + "b") else n


func item_icon(id: String) -> AtlasTexture:
	return icon(id if rec.has("ikon/" + id) else "tas")


func lot_icon(l: Dictionary) -> AtlasTexture:
	return icon("tbs_" + Mutation.top(l.m))
