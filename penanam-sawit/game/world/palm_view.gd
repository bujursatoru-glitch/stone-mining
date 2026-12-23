class_name PalmView
extends Node2D
## Tampilan satu titik tanam: semak liar, lubang siap tanam, atau pohon beserta tandanya.

var key := ""
var body := Sprite2D.new()
var weed: Sprite2D
var bug: Sprite2D
var shown := ""
var glow := Color(0, 0, 0, 0)     ## warna aura mutasi untuk peta cahaya
var tall := false
var _t := 0.0
var _shake := 0.0


func setup(k: String, at: Vector2, mat: ShaderMaterial) -> void:
	key = k
	position = at
	body.material = mat
	add_child(body)


func refresh(s: GameState, owned: bool) -> void:
	var st := int(s.spots.get(key, 0)) if owned else 0
	var p: Palm = s.palms.get(key)
	var pick := absi(key.hash())
	var img: String = "obj/" + ["semak0", "ilalang0", "semak2", "ilalang1", "semak3", "pakis0"][pick % 6]
	tall = false
	glow = Color(0, 0, 0, 0)
	if st == 1:
		img = "obj/lubang"
	elif p != null:
		img = Art.palm_name(p, pick % 2 == 1)
		tall = p.growth_stage >= Palm.BERKEMBANG and p.growth_stage <= Palm.TUA
		if p.bears() and not p.mutation_ids.is_empty():
			glow = Color(Db.get_def("mut", Mutation.top(p.mutation_ids)).warna)
	if img != shown:
		shown = img
		Art.put(body, img)
	var weeds := p.weeds if p != null else 0.0
	if weeds > 24.0:
		if weed == null:
			weed = Sprite2D.new()
			weed.position = Vector2(0, 6)
			add_child(weed)
		Art.put(weed, "obj/gulma" if weeds < 60.0 else "obj/gulma_lebat")
		weed.visible = true
	elif weed != null:
		weed.visible = false
	var sick := p != null and p.pests > 0.0
	if sick:
		if bug == null:
			bug = Art.sprite("obj/hama")
			add_child(bug)
		bug.visible = true
	elif bug != null:
		bug.visible = false
	body.modulate = Color(1, 1, 1, body.modulate.a) if p == null or p.health > 45.0 else Color(0.93, 0.88, 0.74, body.modulate.a)


func height() -> float:
	return -body.offset.y


func shake(power := 1.0) -> void:
	_shake = power


func tick(delta: float) -> void:
	_t += delta
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 2.6)
		body.rotation = sin(_t * 38.0) * 0.045 * _shake
	elif body.rotation != 0.0:
		body.rotation = 0.0
	if bug != null and bug.visible:
		bug.position = Vector2(sin(_t * 2.1) * 9.0, -minf(height() * 0.45, 40.0) + cos(_t * 3.3) * 3.0)


func fade(p: Vector2, delta: float) -> void:
	var goal := 1.0
	if tall and position.y > p.y + 2.0 and Rect2(position + body.offset, body.region_rect.size).grow(-14).has_point(p - Vector2(0, 18)):
		goal = 0.45
	if body.modulate.a != goal:
		body.modulate.a = move_toward(body.modulate.a, goal, delta * 4.0)
