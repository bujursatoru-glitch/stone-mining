class_name Orang
extends Node2D
## Sprite orang beserta animasinya: delapan arah, langkah mengikuti jarak tempuh, dan berputar lewat arah antara.
## Dipakai pemain, warga, dan pekerja.

const NAMA := ["d", "sd", "s", "su", "u", "su", "s", "sd"]           ## 0 bawah, 2 kanan, 4 atas, 6 kiri
const DEKAT := {"d": ["d", "sd", "s"], "sd": ["sd", "s", "d"], "s": ["s", "sd", "d"], "su": ["su", "s", "u"], "u": ["u", "su", "s"]}
const JARAK := {"jalan": 34.0, "jalan_k": 34.0, "lari": 62.0, "bawa": 30.0, "dorong": 30.0, "kotak": 30.0, "gerobak": 28.0, "panik": 62.0, "ngobrol_jalan": 34.0, "gotong_galon": 30.0, "angkat_tv": 50.0,         ## pixel per putaran kaki, sama dengan gerak.py
	"gerobak_es": 28.0, "gerobak_siomay": 28.0, "gerobak_sayur": 28.0, "gerobak_buah": 28.0, "gerobak_perabot": 28.0}
const LAJU := {"diam": 2.0, "bawa_diam": 1.6, "kotak_diam": 1.6, "duduk": 1.4, "bicara": 6.5, "catat": 5.0, "palu": 9.0, "sapu": 7.0, "pancing": 1.6, "lambai": 8.0, "seka": 6.0,
	"cangkul": 10.0, "tanam": 8.0, "sabit": 10.0, "siram": 8.0, "pupuk": 8.0, "semprot": 8.0, "panen": 9.0, "ambil": 9.0, "naik": 12.0, "putar": 10.0,
	"tinju": 11.0, "hormat": 1.2, "tendang": 13.0, "senam": 6.0, "foto": 3.0, "selang": 9.0, "atur": 3.0, "poster": 5.0, "bendera": 8.0, "kelereng": 5.0, "aduk": 7.0, "baca": 0.7,
	"periksa": 5.0, "tepuk": 10.0, "tari": 7.0, "gendang": 10.0, "gambus": 9.0, "pidato": 6.0, "salam": 3.0, "ember": 9.0,
	"tawa": 7.0, "marah": 6.0, "geleng": 6.0, "kaget": 5.0, "sedih": 1.2, "makan": 2.6, "minum": 2.2, "kantuk": 0.8, "jatuh": 6.0,
	"ngemil": 2.6, "ngopi": 1.5, "makan_s": 2.6, "minum_s": 2.2, "mandi": 5.0, "cuci_tangan": 6.0, "tergelincir": 5.0, "lelah": 3.2, "batuk": 6.0, "joget": 9.0, "selfie": 2.4, "main_hp": 1.6,
	"nangis": 5.0, "olok": 7.0, "elus": 3.0, "raih": 4.5, "tunjuk": 3.0, "semangat": 7.0, "orasi": 5.0, "pesawat": 5.0, "gitar": 7.0,
	"ngakak": 10.0, "guling": 9.0, "tawa_duduk": 8.0, "kesal": 8.0, "tepuk_bahu": 6.0, "bingung": 4.0, "tatap": 1.0, "panik": 14.0, "banting": 9.0, "angkat_galon": 5.0, "barbel": 5.0,
	"maaf": 2.2, "tengok": 1.3, "gaya": 3.0, "lempar": 5.0, "gantung": 5.0, "jemur": 3.0, "kaki": 9.0, "terbang": 12.0, "siul": 3.0, "bersih": 7.0, "berdiri": 2.0, "garuk": 5.0, "peluk": 3.0, "lihat": 1.2, "pamer": 5.0, "cari": 1.6, "meong": 2.0, "jilat": 3.0, "malu": 3.0,
	"intip": 2.0, "cekikik": 8.0, "tepok_jidat": 5.0, "pundung": 0.9, "debat": 6.0, "rebahan": 0.9, "lompat": 9.0}
## Kegiatan pengganti kalau gambarnya tidak ada untuk seseorang.
const GANTI := {"ngakak": "tawa", "guling": "ngakak", "tawa_duduk": "duduk", "kesal": "marah", "tepuk_bahu": "tepuk", "bingung": "geleng", "panik": "lari", "cekikik": "tawa", "maaf": "salam", "tengok": "diam", "tepok_jidat": "geleng", "debat": "bicara",
	"lompat": "semangat", "gotong_galon": "kotak", "angkat_galon": "ambil", "pundung": "sedih", "intip": "diam", "tatap": "diam", "sapu": "lambai", "baca": "duduk", "cangkul": "tanam", "bawa": "kotak", "kotak": "dorong", "panen": "ambil", "lambai": "hormat", "tendang": "lari", "catat": "lambai", "periksa": "catat", "jual": "kotak", "senam": "lambai", "aduk": "kotak", "atur": "lambai", "poster": "lambai", "bendera": "lambai", "tinju": "lari", "pupuk": "sabit", "palu": "ambil", "selang": "ambil", "tepuk": "lambai", "tari": "senam", "gendang": "duduk", "gambus": "duduk", "pidato": "bicara", "salam": "lambai", "ember": "ambil",
	"makan": "duduk", "minum": "lambai", "kantuk": "duduk", "ngemil": "makan", "ngopi": "minum", "makan_s": "makan", "minum_s": "minum", "lelah": "seka", "batuk": "geleng", "joget": "tari", "selfie": "foto", "main_hp": "catat", "nangis": "sedih", "olok": "tawa", "elus": "lambai", "raih": "ambil", "tunjuk": "bicara", "semangat": "tepuk", "tawa": "lambai", "marah": "poster", "geleng": "diam", "kaget": "diam", "sedih": "diam"}

var who := "petani"
var hadap := 0                    ## arah gambar sekarang, 0..7
var tuju := 0                     ## arah yang diinginkan
var anim := "diam"
var body := Sprite2D.new()
var varian := ""                  ## gambar kendaraan yang sedang dikendarai, misalnya "motor"
var arah16 := 4
var _t := 0.0
var _shown := ""
var _blink := 0.0
var _turn := 0.0
var _roda := 0.0


func _init(w := "petani") -> void:
	who = w
	add_child(body)
	_blink = randf_range(1.0, 4.0)
	_t = randf() * 6.0
	show_frame()


static func kunci_arah(v: Vector2) -> int:
	return posmod(int(round((PI * 0.5 - v.angle()) / (PI * 0.25))), 8)


func face(v: Vector2, snap := false) -> void:
	if v.length_squared() < 0.0001:
		return
	var a := PI * 0.5 - v.angle()
	# histeresis kecil supaya arah tidak bergetar di batas dua gambar
	if absf(angle_difference(tuju * PI * 0.25, a)) > PI * 0.145:
		tuju = kunci_arah(v)
	if snap:
		hadap = tuju


func facing() -> Vector2:
	if varian != "":
		return Vector2.from_angle(PI * 0.5 - arah16 * PI / 8.0)
	return Vector2.from_angle(PI * 0.5 - tuju * PI * 0.25)


func set_anim(a: String) -> void:
	if a != anim:
		# pindah antar gerak kaki tetap di fase yang sama supaya langkah tidak tersendat
		_t = _t / maxf(1.0, _count(anim)) * _count(a) if JARAK.has(a) and JARAK.has(anim) else 0.0
		anim = a


func punya(a: String) -> bool:
	return Art.has("%s/%s/d/0" % [who, a]) or Art.has("%s/%s/s/0" % [who, a])


## Kegiatan yang benar-benar bisa digambar untuk orang ini, atau "" kalau tidak ada penggantinya.
func bisa(a: String) -> String:
	for i in 5:
		if a == "" or punya(a):
			return a
		a = GANTI.get(a, "")
	return ""


func _dir_of(a: String, d: String) -> String:
	for x in DEKAT[d]:
		if Art.frames("%s/%s/%s" % [who, a, x]) > 0:
			return x
	return ""


func _count(a: String) -> int:
	var d := _dir_of(a, NAMA[hadap])
	return maxi(1, Art.frames("%s/%s/%s" % [who, a, d])) if d != "" else 1


## Putar badan selangkah demi selangkah menuju arah tujuan.
func turn(delta: float) -> void:
	if hadap == tuju:
		_turn = 0.0
		return
	_turn += delta
	while _turn > 0.045 and hadap != tuju:
		_turn -= 0.045
		hadap = posmod(hadap + (1 if posmod(tuju - hadap, 8) <= 4 else -1), 8)


## Majukan animasi menurut waktu. Kembali true kalau satu putaran selesai.
func advance(delta: float, fps := -1.0) -> bool:
	turn(delta)
	var n := _count(anim)
	_t += delta * (fps if fps >= 0.0 else LAJU.get(anim, 6.0))
	_blink -= delta
	show_frame()
	if _t >= n:
		_t = fmod(_t, n)
		return true
	return false


## Majukan langkah menurut jarak yang benar-benar ditempuh, jadi telapak tidak meluncur.
func advance_walk(delta: float, moved: float) -> void:
	turn(delta)
	_t = fmod(_t + moved / JARAK.get(anim, 34.0) * _count(anim), _count(anim))
	_blink -= delta
	show_frame()


func show_frame() -> void:
	var img: String
	var flip := false
	if varian != "":
		var a := arah16 if arah16 <= 8 else 16 - arah16
		flip = arah16 > 8
		var n := maxi(1, Art.frames("k/%s/%d" % [varian, a]))
		img = "k/%s/%d/%d" % [varian, a, int(_roda) % n]
	else:
		var d := _dir_of(anim, NAMA[hadap])
		var a := anim
		if d == "":
			a = "diam"
			d = _dir_of(a, NAMA[hadap])
		flip = hadap > 4 and d not in ["d", "u"]
		var pre := "%s/%s/%s" % [who, a, d]
		img = "%s/%d" % [pre, int(_t) % maxi(1, Art.frames(pre))]
		if a == "diam" and _blink < 0.0:
			if _blink < -0.13:
				_blink = randf_range(1.8, 5.0)
			elif Art.has("%s/kedip/%s/0" % [who, d]):
				img = "%s/kedip/%s/0" % [who, d]
	if img != _shown:
		_shown = img
		Art.put(body, img)
	body.scale.x = -1.0 if flip else 1.0
