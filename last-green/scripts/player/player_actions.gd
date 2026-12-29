class_name PlayerActions
extends RefCounted
## Memulai aksi dari keadaan bebas (diam/jalan) beserta syarat dan biayanya.

const DODGE_COST := 20.0
const HEAVY_COST := 26.0


static func start(p: Player) -> bool:
	if p.abyss.on:
		return AbyssActions.start(p)
	if p.take_press("dodge") and dodge(p):
		return true
	if p.take_press("interact") and is_instance_valid(p.target) and p.target.can_interact():
		p.change("interact", {"target": p.target})
		return true
	if p.take_press("heavy") and heavy(p):
		return true
	if p.take_press("attack") and armed(p):
		p.change("attack")
		return true
	if p.take_press("gadget"):
		if Game.gadget != &"" and Game.bag.count(Game.gadget) > 0:
			p.change("gadget")
			return true
		Events.toast.emit(p.tr("ui.tanpa_alat"), &"")
	return false


static func armed(p: Player) -> bool:
	if Game.weapon == &"":
		Events.toast.emit(p.tr("ui.tanpa_senjata"), &"")
		return false
	return true


static func dodge(p: Player) -> bool:
	if not p.spend(DODGE_COST):
		return false
	p.change("dodge")
	return true


## `finisher`: disambung dari kombo, lebih murah dan lebih membuat goyah.
static func heavy(p: Player, finisher := false) -> bool:
	if not armed(p) or not p.spend(HEAVY_COST * (0.6 if finisher else 1.0)):
		return false
	p.change("heavy", {"finisher": finisher})
	return true


## Bantu bidik untuk layar sentuh: serangan mengarah ke robot terdekat di depan pemain.
static func aim_assist(p: Player, reach: float) -> void:
	var v := p.move_input()
	if v != Vector2.ZERO:
		p.face(v)
	var best: Node2D = null
	var best_d := reach
	for r: Node2D in p.get_tree().get_nodes_in_group("robot"):
		if not r.is_targetable():
			continue
		var to: Vector2 = r.global_position - p.global_position
		var d: float = to.length() - r.aim_radius()
		if d < best_d and (v == Vector2.ZERO or v.normalized().dot(to.normalized()) > 0.2):
			best_d = d
			best = r
	if best:
		p.face(best.global_position - p.global_position)
