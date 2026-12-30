class_name Terrain
extends Node2D
## Tanah lukis, dipotong 512 x 512 px. Potongan di sekitar kamera dimuat di latar belakang, yang jauh dilepas,
## jadi seluruh peta tidak pernah berada di memori sekaligus.

const C := 512
const SIMPAN := 14                 ## potongan yang boleh tinggal di memori

var mat := ShaderMaterial.new()
var _a := Vector2i.ZERO             ## potongan paling kiri atas dan kanan bawah
var _b := Vector2i.ZERO
var _node := {}                    ## Vector2i -> Sprite2D
var _wait := {}                    ## Vector2i -> path yang sedang dimuat
var _used := {}                    ## Vector2i -> kapan terakhir terlihat
var _tick := 0


func _init() -> void:
	_a = Vector2i(floori(Db.map.x0 * 32.0 / C), floori(Db.map.y0 * 32.0 / C))
	_b = Vector2i(ceili((Db.map.x0 + Db.map.w) * 32.0 / C), ceili((Db.map.y0 + Db.map.h) * 32.0 / C)) - Vector2i.ONE
	mat.shader = preload("res://world/bumi.gdshader")
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.045
	noise.fractal_octaves = 2
	mat.set_shader_parameter("derau", ImageTexture.create_from_image(noise.get_seamless_image(128, 128)))


func weather(basah: float, hujan: float, siang: float, gersang := 0.35, sungai := 0.5, jam := 12.0) -> void:
	var c := Cahaya.pantul(jam)
	mat.set_shader_parameter("pantul", Vector3(c.r, c.g, c.b))
	mat.set_shader_parameter("senja", maxf(Cahaya.senja(jam), Cahaya.fajar(jam) * 0.8))
	mat.set_shader_parameter("rinci", Settings.rinci("tekstur") > 0)
	mat.set_shader_parameter("gersang", gersang)
	mat.set_shader_parameter("sungai", sungai)
	mat.set_shader_parameter("basah", basah)
	mat.set_shader_parameter("hujan", hujan)
	mat.set_shader_parameter("siang", siang)


## Nama berkas dihitung dari sudut peta supaya tidak ada angka negatif.
func _path(k: Vector2i) -> String:
	return "res://art/bumi/%d_%d.png" % [k.x - _a.x, k.y - _a.y]


## Pastikan semua yang terlihat sudah ada. `snap` memuat langsung, dipakai saat masuk dunia dan berpindah jauh.
func update_view(r: Rect2, snap := false) -> void:
	_tick += 1
	var a := Vector2i((r.position / C).floor()).clamp(_a, _b)
	var b := Vector2i((r.end / C).floor()).clamp(_a, _b)
	var g := r.grow(190)
	var ga := Vector2i((g.position / C).floor()).clamp(_a, _b)
	var gb := Vector2i((g.end / C).floor()).clamp(_a, _b)
	var asked := 0
	for y in range(ga.y, gb.y + 1):
		for x in range(ga.x, gb.x + 1):
			var k := Vector2i(x, y)
			_used[k] = _tick
			if _node.has(k):
				continue
			var must := snap or (x >= a.x and x <= b.x and y >= a.y and y <= b.y)
			if must:
				if _wait.has(k):
					_wait.erase(k)
					_put(k, ResourceLoader.load_threaded_get(_path(k)))
				else:
					_put(k, load(_path(k)))
			elif not _wait.has(k) and asked == 0:
				asked += 1
				if ResourceLoader.load_threaded_request(_path(k)) == OK:
					_wait[k] = true
	for k in _wait.keys():
		if ResourceLoader.load_threaded_get_status(_path(k)) == ResourceLoader.THREAD_LOAD_LOADED:
			_wait.erase(k)
			_put(k, ResourceLoader.load_threaded_get(_path(k)))
			break                                  # satu unggahan ke GPU per frame
	if _node.size() > SIMPAN:
		var old: Vector2i = _node.keys()[0]
		for k in _node:
			if _used.get(k, 0) < _used.get(old, 0):
				old = k
		if _used.get(old, 0) < _tick:
			_node[old].queue_free()
			_node.erase(old)


func _put(k: Vector2i, t: Texture2D) -> void:
	if _node.has(k) or t == null:
		return
	var sp := Sprite2D.new()
	sp.texture = t
	sp.centered = false
	sp.position = Vector2(k * C)
	sp.material = mat
	add_child(sp)
	_node[k] = sp


func loaded() -> int:
	return _node.size()
