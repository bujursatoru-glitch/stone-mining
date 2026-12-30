class_name Pantau
extends Node
## Jendela baca untuk uji di peramban. Hanya aktif bila alamat halaman memuat `?uji`. Satu-satunya yang bisa diubah dari
## luar adalah jam (window.sawit_jam = 20), supaya uji tidur tidak perlu menunggu malam.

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
	var d := {"judul": main.title != null, "putar": ui._turn != null, "memuat": get_tree().get_first_node_in_group("memuat") != null, "layar": ui.stack.map(func(l): return l.get_script().get_global_name()), "tombol": [], "isian": [], "ketik": Settings.mengetik(), "skala": ui.root.scale.x,
		"fps": Engine.get_frames_per_second(), "proses_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, "gambar": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), "simpul": Performance.get_monitor(Performance.OBJECT_NODE_COUNT)}
	var k := Vector2(get_window().size) / get_viewport().get_visible_rect().size / DisplayServer.screen_get_scale()
	for b: Control in ui.root.find_children("*", "BaseButton", true, false) + ui.root.find_children("*", "LineEdit", true, false):
		if b.is_visible_in_tree() and not (b is BaseButton and b.disabled):
			var r := b.get_global_rect()
			var up := b.get_parent()
			while up != null and not up is ScrollContainer: up = up.get_parent()
			if up is ScrollContainer and not (up as ScrollContainer).get_global_rect().has_point(r.get_center()): continue   # tergulung keluar
			(d.isian if b is LineEdit else d.tombol).append([b.text if b.text != "" else b.tooltip_text, (r.get_center().x) * k.x, (r.get_center().y) * k.y])
	if Game.sim != null and ui.world != null:
		var s := Game.sim.s
		var jam: Variant = JavaScriptBridge.eval("(()=>{const j=window.sawit_jam;window.sawit_jam=undefined;return j??-1})()")
		if jam is float or jam is int:
			if float(jam) >= 0.0: s.hour = float(jam)
		var w: World = ui.world
		d.merge({"uang": s.money, "hari": s.day, "jam": s.hour, "energi": s.energy, "level": s.level, "x": w.player.pos.x, "y": w.player.pos.y, "tas": s.bag.total_kg(), "pohon": s.palms.size(), "panen": s.stat("panen"),
			"kendaraan": s.active_vehicle, "alat": w.tool, "target": w.target.get("teks", ""), "nama": s.player_name, "setelan": Setelan.kini(s), "misi": s.tracked, "kamera": [w.view.position.x, w.view.position.y, w.view.size.x, w.view.size.y]})
		d.merge({"lari": Kendali.run(), "gerak": w.player.anim, "analog": Kendali.stick.length()})
		if ui.touch.visible:
			d["sentuh"] = {}
			var at := func(p: Vector2) -> Array: return [(p.x * ui.root.scale.x + ui.root.position.x) * k.x, (p.y * ui.root.scale.x + ui.root.position.y) * k.y]
			d.sentuh["analog"] = at.call(ui.touch._rumah())
			for n in ui.touch._act: d.sentuh[n] = at.call(ui.touch._act[n].get_center())
		var palms := []
		for key in s.palms:
			var p: Palm = s.palms[key]
			palms.append([key, p.is_ripe(), w.palms[key].position.x, w.palms[key].position.y])
		d["daftar_pohon"] = palms
	JavaScriptBridge.eval("window.sawit = %s" % JSON.stringify(d))
