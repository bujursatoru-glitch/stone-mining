class_name Pantau
extends Node
## Jendela baca untuk uji di peramban. Hanya aktif bila alamat halaman memuat `?uji`; tidak mengubah permainan.

var main: Node
var _t := 0.0


static func wanted() -> bool:
	return OS.has_feature("web") and str(JavaScriptBridge.eval("location.search")).contains("uji")


func _init(m: Node) -> void:
	main = m
	process_mode = PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.1
	var ui: Antarmuka = main.ui
	var d := {"judul": main.title != null, "putar": ui._turn != null, "layar": ui.stack.map(func(l): return l.get_script().get_global_name()), "tombol": [],
		"fps": Engine.get_frames_per_second(), "proses_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, "gambar": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "simpul": Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}
	var k := Vector2(get_window().size) / get_viewport().get_visible_rect().size / DisplayServer.screen_get_scale()
	for b: Control in ui.root.find_children("*", "BaseButton", true, false) + ui.root.find_children("*", "LineEdit", true, false):
		if b.is_visible_in_tree() and not (b is BaseButton and b.disabled):
			var r := b.get_global_rect()
			d.tombol.append([b.text if b.text != "" else b.tooltip_text, (r.get_center().x) * k.x, (r.get_center().y) * k.y])
	if Game.sim != null and ui.world != null:
		var s := Game.sim.s
		var w: World = ui.world
		d.merge({"uang": s.money, "hari": s.day, "jam": s.hour, "energi": s.energy, "level": s.level, "x": w.player.pos.x, "y": w.player.pos.y, "tas": s.bag.total_kg(), "pohon": s.palms.size(), "panen": s.stat("panen"),
			"kendaraan": s.active_vehicle, "alat": w.tool, "target": w.target.get("teks", ""), "nama": s.player_name, "misi": s.tracked, "kamera": [w.view.position.x, w.view.position.y, w.view.size.x, w.view.size.y]})
		var palms := []
		for key in s.palms:
			var p: Palm = s.palms[key]
			palms.append([key, p.is_ripe(), w.palms[key].position.x, w.palms[key].position.y])
		d["daftar_pohon"] = palms
	JavaScriptBridge.eval("window.sawit = %s" % JSON.stringify(d))
