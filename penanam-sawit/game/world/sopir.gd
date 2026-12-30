class_name Sopir
extends Orang
## Sopir atau kurir yang turun dari kendaraannya untuk bekerja: menurunkan muatan, mencatat, memeriksa mesin, atau meminta maaf.
## Pekerjaannya daftar langkah pendek; sesudah semuanya selesai ia naik lagi dan kendaraannya meneruskan perjalanan.

const LAJU_JALAN := 58.0

var m: Mobil
var d: Dictionary                  ## dari data/sopir.json
var pos := Vector2.ZERO
var l: Array = []
var i := 0
var usai := false
var ujar: Callable                 ## func(orang, teks)
var taruh: Callable                ## func(titik, gambar)
var grid: WorldGrid
var _u := 0.0
var _baru := true
var _path := PackedVector2Array()
var _bawa := false


func _init(mobil: Mobil, def: Dictionary) -> void:
	super(def.gambar)
	m = mobil
	d = def


func tinggi() -> float:
	return 40.0 if d.get("anak", false) else 50.0


## Tambahkan langkah pulang ke kendaraan di akhir.
func kerjakan(langkah: Array, dari: Vector2) -> void:
	l = langkah + [["naik"]]
	i = 0
	_baru = true
	_u = 0.0
	if pos == Vector2.ZERO:
		pos = dari
		position = pos.round()


func tick(delta: float) -> void:
	_u += delta
	for x in 8:
		if usai or i >= l.size():
			usai = true
			return
		var b := _baru
		_baru = false
		if not _langkah(l[i], b, delta):
			break
		i += 1
		_u = 0.0
		_baru = true
	position = pos.round()


func _langkah(x: Array, baru: bool, delta: float) -> bool:
	match x[0]:
		"ke", "samping", "naik":
			if baru:
				var f := m.depan()
				var q: Vector2 = x[1] if x[0] == "ke" else (m.pos + f * (m.badan.x + 13.0) if x[0] == "samping" else m.pos + Vector2(f.y, -f.x) * (m.badan.y + 15.0))
				q = grid.unstuck(q, Warga.BADAN)
				_path = grid.path(pos, q)
				if _path.is_empty(): _path = PackedVector2Array([q])
			if _melangkah(delta):
				set_anim("kotak_diam" if _bawa else "diam")
				return true
			return _u > 9.0
		"hadap":
			face(x[1] - pos)
			return true
		"kata":
			if ujar.is_valid(): ujar.call(self, x[1])
			return true
		"gerak":
			if baru: set_anim(bisa(x[1]) if bisa(x[1]) != "" else "diam")
			advance(delta)
			if _u < x[2]:
				return false
			set_anim("diam")
			return true
		"angkat":
			_bawa = punya("kotak")
			return true
		"taruh":
			_bawa = false
			if taruh.is_valid(): taruh.call(pos + Vector2(0, -6) + facing() * 12.0, x[1])
			return true
		"tunggu":
			if anim == "jalan": set_anim("diam")
			advance(delta)
			return _u >= x[1]
	return true


func _melangkah(delta: float) -> bool:
	while not _path.is_empty() and pos.distance_to(_path[0]) < 5.0:
		_path.remove_at(0)
	if _path.is_empty():
		return true
	var v := _path[0] - pos
	face(v)
	set_anim("kotak" if _bawa else "jalan")
	var maju := minf(v.length(), LAJU_JALAN * delta)
	pos += v.normalized() * maju
	advance_walk(delta, maju)
	return false
