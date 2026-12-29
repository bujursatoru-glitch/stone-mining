class_name AbyssActions
extends RefCounted
## Memulai aksi dari keadaan bebas dalam wujud ABYSS. Tombolnya sama dengan wujud manusia, artinya yang berganti.


static func start(p: Player) -> bool:
	if p.take_press("dodge") and rift(p):
		return true
	if p.take_press("interact") and is_instance_valid(p.target) and p.target.can_interact():
		if p.target.human_only:
			Events.toast.emit(p.tr("ui.kembali_dulu"), &"i_abyss")
			Sound.play("ui_gagal", -4.0)
			return false
		p.change("interact", {"target": p.target})
		return true
	if p.take_press("heavy") and lash(p):
		return true
	if p.take_press("attack"):
		p.change("rend")
		return true
	return p.take_press("gadget") and guard(p)


static func rift(p: Player) -> bool:
	if not p.abyss.pay("rift"):
		return false
	p.change("rift")
	return true


static func lash(p: Player) -> bool:
	if not p.abyss.pay("lash"):
		return false
	p.change("lash")
	return true


static func guard(p: Player) -> bool:
	if not p.abyss.pay("ward"):
		return false
	p.change("ward")
	return true


## Tombol cepat 1 dan 2 menjadi Predator Sense dan Overdrive.
static func quick(p: Player, i: int) -> void:
	if i > 1 or not p.state_name() in ["idle", "move"]:
		return
	if i == 0 and p.abyss.sense <= 0.0 and p.abyss.pay("sense"):
		p.change("surge", {"kind": "sense"})
	elif i == 1 and p.abyss.overdrive <= 0.0 and p.abyss.pay("overdrive"):
		p.change("surge", {"kind": "overdrive"})


## Semua lawan yang bisa dibidik, termasuk bos.
static func foes(p: Player) -> Array[Node2D]:
	var out: Array[Node2D] = []
	for n: Node2D in p.get_tree().get_nodes_in_group("robot"):
		if n.is_targetable():
			out.append(n)
	return out


static func robots(p: Player) -> Array[Robot]:
	var out: Array[Robot] = []
	for n in foes(p):
		if n is Robot:
			out.append(n)
	return out
