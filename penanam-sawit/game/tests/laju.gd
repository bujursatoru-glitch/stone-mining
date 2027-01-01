extends Node
## Ukur lama satu bingkai utuh (dunia, antarmuka, gambar, aturan) di tempat-tempat yang ramai.
## godot --headless --path . res://tests/laju.tscn [-- nama,nama]      RINCI=1 menampilkan bagian yang paling berat.
## Penyajian oleh GPU tidak termasuk, jadi angka ini untuk membandingkan sebelum dan sesudah, dan untuk menjaga anggaran skrip.

const TEMPAT := {
	"kebun": [Vector2(1000, 2300), 9.0, 2, "cerah", ""],
	"pasar": [Vector2(-416, 1843), 8.0, 2, "cerah", ""],
	"sekolah": [Vector2(-1408, 1300), 9.7, 2, "cerah", ""],
	"kota": [Vector2(6784, 1504), 8.0, 2, "cerah", ""],
	"kota_hujan": [Vector2(6784, 1504), 17.0, 2, "deras", ""],
	"pasar_malam": [Vector2(-1204, 1800), 19.5, 6, "cerah", ""],
	"taman": [Vector2(7021, 1696), 17.3, 2, "cerah", ""],
	"laga": [Vector2(7406, 3190), 19.2, 19, "cerah", "laga_amal"],
	"unjuk_rasa": [Vector2(1965, 1470), 10.2, 9, "cerah", "aksi_desa"],
	"semesta": [Vector2(1752, 1960), 10.0, 2, "cerah", ""],                # Kebun Jodoh sedang tayang, warga lewat di gapura desa
	"kafe": [Vector2(1120, 1440), 15.5, 2, "cerah", ""],                   # Kopi Senja dan jemurannya: duo, warga, dan tokoh meme bergantian
	"kerumunan": [Vector2(-1587, 1738), 16.5, 2, "cerah", "semua"],      # semua warga di satu lapangan
}
const ANGGARAN := 2.5              ## milidetik rata-rata per bingkai di komputer uji; ponsel menengah kira-kira enam kali lebih lambat

var main: Node
var gagal := 0


func _ready() -> void:
	get_tree().root.set_meta("tes", true)
	SaveStore.dir = "user://laju_simpanan"
	get_window().size = Vector2i(1560, 720)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.title.queue_free()
	main.title = null
	var sim := Sim.new_game("Rani", "Kebun Rani", 3)
	Bot.new(sim).play(48)
	sim.s.flags["jembatan"] = true
	Game.sim = sim
	main._enter()
	Engine.max_fps = 0
	OS.low_processor_usage_mode_sleep_usec = 1        # tanpa layar, Godot biasanya tidur 6,9 ms tiap bingkai
	var pilih := OS.get_cmdline_user_args()
	for k in TEMPAT:
		if pilih.is_empty() or pilih[0] == "" or k in pilih[0].split(","):
			await _ukur(k, TEMPAT[k])
	var gambar := 0.0
	for l in Art.sheets:
		if l != null: gambar += l.get_width() * l.get_height() * 4.0 / 1048576.0
	print("memori: skrip dan data %.0f MB, lembar gambar %.0f MB, simpul %d, simpul lepas %d" % [OS.get_static_memory_usage() / 1048576.0, gambar, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	print("laju: %s" % ("benar" if gagal == 0 else "SALAH, %d tempat melewati anggaran" % gagal))
	get_tree().quit(1 if gagal > 0 else 0)


func _ukur(nm: String, e: Array) -> void:
	var s: GameState = Game.sim.s
	while (s.day - 1) % 70 != (int(e[2]) - 1) % 70: s.day += 1
	s.hour = e[1] - 0.25
	s.weather = e[3]
	if not e[4] in ["", "semua"]: Acara.jadwalkan(s, e[4], s.day)
	Game.paused = false
	var w: World = main.world
	w.player.pos = w.grid.unstuck(e[0], w.player.half)
	w._camera(0.0, true)
	w.penduduk.atur_ulang()
	for i in 200:                          # warga sampai di tempatnya lebih dulu
		Game.sim.advance(0.05)
		w._process(0.05)
	if e[4] == "semua":
		var i := 0
		for n: Warga in w.penduduk.semua:
			if n.naik: continue
			n._masuk(false)
			n.pos = w.grid.unstuck(e[0] + Vector2(i % 18 * 26 - 230, i / 18 * 20 - 90), Warga.BADAN)
			n.path = PackedVector2Array()
			n.talking = 60.0
			i += 1
	await _bingkai(20)
	var t: Array[float] = await _bingkai(300)
	t.sort()
	var rata := 0.0
	for x in t: rata += x / t.size()
	if rata > ANGGARAN * (2.0 if e[4] == "semua" else 1.0): gagal += 1
	print("%s: rata-rata %.2f ms, persentil 95 %.2f ms, terlama %.2f ms, %d warga dan %d kendaraan terlihat, %d simpul" % [nm, rata, t[int(t.size() * 0.95)], t[-1], w.penduduk.tampak.size(), w.traffic.tampak.size(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	if DisplayServer.get_name() != "headless":
		print("    %d panggilan gambar, %d benda digambar, memori gambar %.0f MB, memori skrip %.0f MB" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	if OS.has_environment("RINCI"): await _rinci(rata)


## Lama tiap bingkai dalam milidetik, dari sinyal ke sinyal.
func _bingkai(n: int) -> Array[float]:
	var out: Array[float] = []
	await get_tree().process_frame
	for i in n:
		Kendali.stick = Vector2.from_angle(i * 0.03)
		var t0 := Time.get_ticks_usec()
		await get_tree().process_frame
		out.append((Time.get_ticks_usec() - t0) / 1000.0)
	Kendali.stick = Vector2.ZERO
	return out


## Matikan satu bagian, ukur lagi, dan lihat berapa yang hemat.
func _rinci(_dasar: float) -> void:
	var w: World = main.world
	var bagian := {"dunia": w, "hud": main.ui.hud, "sentuh": main.ui.touch, "antarmuka": main.ui, "main": main, "aturan": Game, "suara": Sfx, "efek": w.fx, "debu": w.dust}
	var dasar := _rata(await _bingkai(150))
	var teks := []
	for k in bagian:
		var n: Node = bagian[k]
		if n == null: continue
		n.set_process(false)
		teks.append("%s %.2f" % [k, dasar - _rata(await _bingkai(100))])
		n.set_process(true)
	for k in [["bayangan", w.shade], ["cahaya", w.light], ["langit", w.sky], ["hud", main.ui.hud], ["satwa", w.life], ["tanah", w.ground]]:
		k[1].visible = false
		teks.append("gambar %s %.2f" % [k[0], dasar - _rata(await _bingkai(100))])
		k[1].visible = true
	print("    hemat bila dimatikan (ms): " + ", ".join(teks))


func _rata(t: Array[float]) -> float:
	var j := 0.0
	for x in t: j += x / t.size()
	return j
