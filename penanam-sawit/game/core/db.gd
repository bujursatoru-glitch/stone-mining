extends Node
## Data permainan dari res://data/*.json. Logika hanya membaca dari sini, tidak menyimpan angka sendiri.

var bal: Dictionary
var seeds: Array
var muts: Array
var items: Dictionary
var tools: Dictionary
var vehicles: Array
var plots: Array
var facilities: Array
var workers: Dictionary
var weather: Dictionary
var events: Array
var docs: Array
var quests: Array
var npcs: Array
var achievements: Array
var map: Dictionary
var traffic: Dictionary
var folk: Dictionary
var career: Array
var decisions: Array
var pairs: Array
var places: Dictionary               ## id bangunan atau toko -> data/tempat.json
var talks: Dictionary                ## obrolan warga, sapaan, dan kabar: data/obrolan.json
var vendors: Dictionary              ## dagangan perorangan: data/dagang.json
var shops: Dictionary                ## toko di dalam ruko: id -> {nama, x, y}
var umum: Dictionary                 ## angkutan umum: ongkos, sopir, tujuan, obrolan di dalamnya
var jobs: Array                      ## kerja sampingan: data/kerja.json
var kopdes: Dictionary               ## aturan dan usul koperasi: data/koperasi.json
var acara: Array                     ## kegiatan bersama: data/acara.json
var cerita: Dictionary               ## misi bercabang para tokoh dan warga: data/cerita.json
var kasus: Dictionary                ## pencurian, ronda, barang temuan, dan warga yang berselisih: data/kasus.json
var latihan: Dictionary              ## empat belas langkah tutorial: data/latihan.json
var dunia: Dictionary                ## peristiwa harian dan acara gagasan warga: data/dunia.json
var kejadian: Dictionary             ## kebakaran, kecelakaan, dan sebangsanya: data/kejadian.json
var sekolah: Dictionary              ## tiga sekolah dan urusannya: data/sekolah.json
var mbg: Dictionary                  ## menu dan tahap kerja dapur: data/mbg.json
var kebun_sayur: Dictionary          ## tanaman bedengan: data/bedeng.json
var kas: Dictionary                  ## golongan uang di buku kas: data/kas.json, m = masuk, k = keluar
var batin: Dictionary                ## sifat, perasaan, ingatan, dan desas-desus: data/batin.json
var ternak: Dictionary               ## jenis hewan kandang: data/ternak.json
var hp: Dictionary                   ## pesan, pengirim, dan jawaban telepon: data/hp.json
var skin: Dictionary                 ## setelan, aksesori, dan gaya pemain: data/skin.json
var sinema: Dictionary               ## kalimat perkenalan tempat dan senja: data/sinema.json
var kiat: Array                      ## kiat di layar masuk dunia: data/kiat.json
var bicara: Dictionary               ## jawaban percakapan bebas: data/bicara.json
var toktok: Dictionary               ## video, akun, dan komentar aplikasi TokTok: data/toktok.json
var paham: Dictionary                ## kamus untuk mengerti ketikan pemain: data/paham.json
var dramok: Dictionary               ## adegan Reza Auditore dan Ladesh Gimank: data/dramok.json
var suara_duo: Dictionary            ## takarir dan lama voice line mereka: data/suara_duo.json
var suara_asli: Dictionary           ## potongan rekaman asli mereka kalau berkasnya dipasang: data/suara_duo_asli.json, lihat README. Biasanya kosong
var drama: Dictionary                ## kalimat adegan kecil antarwarga: data/drama.json
var drivers: Dictionary              ## sopir dan pekerjaannya: data/sopir.json
var badan: Dictionary                ## makanan, menu kafe, layanan laundry: data/badan.json
var modal: Dictionary                ## pinjaman bank, properti, modal usaha, dan armada: data/modal.json
var gims: Dictionary                 ## isi permainan keterampilan: jenis -> {id: isi}, data/gim.json

const CODE_KEYS := ["id", "ikon", "warna", "pemberi", "jenis", "toko", "perlu", "suara", "sprite", "rumah", "muka", "rute", "varian", "benda", "jadwal", "kas", "dari", "cek", "tanda", "hitung", "sapa", "npc", "halaman", "sekolah", "mutu", "gaya", "a", "b", "tempat", "urusan", "peran_id", "kunci", "letak", "teman", "kunci_kata", "buang"]

var _index := {}
var _words := {}                    ## teks Indonesia -> terjemahan; kosong untuk bahasa Indonesia


func _init() -> void:
	_load_all()


## Muat ulang semua data dalam bahasa "id" atau "en".
func set_language(l: String) -> void:
	var words: Dictionary = load_json("en") if l == "en" else {}
	if words == _words:
		return
	_words = words
	Fmt.en = l == "en"
	_load_all()


## Terjemahan satu teks antarmuka. Kunci tidak dikenal kembali apa adanya.
func t(text: String) -> String:
	return _words.get(text, text)


## Hanya teks tampilan yang diterjemahkan. Penanda seperti "tua" atau "badai" dibiarkan karena dipakai logika.
func _translated(v: Variant, key := "") -> Variant:
	if v is String:
		return t(v) if not key in CODE_KEYS and (v.contains(" ") or v.left(1) != v.left(1).to_lower()) else v
	if v is Array:
		return v.map(func(e): return _translated(e, key))
	if v is Dictionary:
		for k in v:
			v[k] = _translated(v[k], str(k))
	return v


func _load_all() -> void:
	bal = _translated(load_json("balance"))
	seeds = _translated(load_json("seeds"))
	muts = _translated(load_json("mutations"))
	items = _translated(load_json("items"))
	tools = _translated(load_json("tools"))
	vehicles = _translated(load_json("vehicles"))
	plots = _translated(load_json("plots"))
	facilities = _translated(load_json("facilities"))
	workers = _translated(load_json("workers"))
	weather = _translated(load_json("weather"))
	events = _translated(load_json("events"))
	docs = _translated(load_json("docs"))
	quests = _translated(load_json("quests"))
	npcs = _translated(load_json("npcs"))
	achievements = _translated(load_json("achievements"))
	if map.is_empty() or map.get("bahasa", "id") != "id":       # peta besar: hanya namanya yang perlu bahasa
		map = load_json("map")
	map["bahasa"] = "en" if Fmt.en else "id"
	for b in map.bangunan:
		b.nama = t(b.nama)
		for k in b.get("toko", []):
			k[1] = t(k[1])
	for w in map.petak + map.wilayah:
		if not w.has("kode"): w["kode"] = w.nama
		w.nama = t(w.nama)
	shops = {}
	for b in map.bangunan:
		for k in b.get("toko", []):
			shops[k[0]] = {"nama": k[1], "x": k[2], "y": k[3]}
	places = _translated(load_json("tempat"))
	traffic = load_json("lalin")
	folk = _translated(load_json("warga"))
	talks = _translated(load_json("obrolan"))
	vendors = _translated(load_json("dagang"))
	career = _translated(load_json("karier"))
	decisions = _translated(load_json("putusan"))
	pairs = _translated(load_json("kombinasi"))
	umum = _translated(load_json("umum"))
	jobs = _translated(load_json("kerja"))
	gims = _translated(load_json("gim"))
	kopdes = _translated(load_json("koperasi"))
	acara = _translated(load_json("acara"))
	kejadian = _translated(load_json("kejadian"))
	dunia = _translated(load_json("dunia"))
	latihan = _translated(load_json("latihan"))
	kasus = _translated(load_json("kasus"))
	cerita = _translated(load_json("cerita"))
	sekolah = _translated(load_json("sekolah"))
	mbg = _translated(load_json("mbg"))
	kebun_sayur = _translated(load_json("bedeng"))
	kas = _translated(load_json("kas"))
	modal = _translated(load_json("modal"))
	batin = _translated(load_json("batin"))
	hp = _translated(load_json("hp"))
	ternak = _translated(load_json("ternak"))
	badan = _translated(load_json("badan"))
	drama = _translated(load_json("drama"))
	skin = _translated(load_json("skin"))
	drivers = _translated(load_json("sopir"))
	toktok = _translated(load_json("toktok"))
	dramok = _translated(load_json("dramok"))
	suara_duo = _translated(load_json("suara_duo"))
	suara_asli = _translated(load_json("suara_duo_asli")) if FileAccess.file_exists("res://data/suara_duo_asli.json") else {}
	bicara = _translated(load_json("bicara"))
	sinema = _translated(load_json("sinema"))
	kiat = _translated(load_json("kiat"))
	paham = load_json("paham")
	for pair in [["seed", seeds], ["mut", muts], ["vehicle", vehicles], ["plot", plots], ["fac", facilities], ["event", events], ["doc", docs], ["quest", quests], ["npc", npcs], ["ach", achievements], ["petak", map.petak], ["lot", map.lot], ["bangunan", map.bangunan], ["putusan", decisions], ["kombinasi", pairs], ["orang", folk.orang + folk.tamu], ["aksi", acara.reduce(func(l, a): return l + a.get("topik", []), [])], ["kerja", jobs], ["umum", umum.angkutan], ["acara", acara], ["sekolah", sekolah.sekolah], ["lokasi", kejadian.lokasi], ["cerita", cerita.isi], ["pinjaman", modal.pinjaman], ["properti", modal.properti], ["modal", modal.modal], ["ternak", ternak.jenis], ["skin", skin.skin], ["aksesori", skin.aksesori]]:
		var d := {}
		for e in pair[1]:
			d[e.id] = e
		_index[pair[0]] = d
	for d in _translated(load_json("dinas")):                  # kendaraan dinas meniru kendaraan yang dijual, tetapi tidak ikut dijual
		_index.vehicle[d.id] = d.merged(get_def("vehicle", d.dasar))
	for s in seeds:
		items[s.item] = {"nama": s.nama, "harga": s.harga, "level": s.level, "toko": "rina", "teks": s.teks, "bibit": s.id}


static func load_json(name: String) -> Variant:
	var text := FileAccess.get_file_as_string("res://data/%s.json" % name)
	var data: Variant = JSON.parse_string(text)
	if data == null:
		push_error("Data %s.json rusak atau tidak ada" % name)
	return data


## Ambil satu entri menurut jenis dan id, misalnya Db.get_def("seed", "rakyat").
func get_def(kind: String, id: String) -> Dictionary:
	return _index[kind].get(id, {})


## Sifat permukaan menurut hurufnya di peta. Tebing dan luar peta dianggap rumput.
func ground(muka: String) -> Dictionary:
	return bal.medan.get(muka, bal.medan.r)


## Siapa saja yang punya nama: tokoh cerita atau warga biasa.
func orang(id: String) -> Dictionary:
	var d := get_def("npc", id)
	return d if not d.is_empty() else get_def("orang", id)


## Nama gambar orang ini. Tokoh memakai id-nya sendiri, dan "" adalah pemain.
func rupa(id: String) -> String:
	return Setelan.rupa() if id == "" else orang(id).get("sprite", id)


func has_def(kind: String, id: String) -> bool:
	return _index[kind].has(id)
