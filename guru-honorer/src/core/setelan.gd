extends Node
## Autoload "Setelan": pengaturan pemain, tersimpan di user://setelan.cfg.

signal berubah
signal grafis_berubah
const PATH := "user://setelan.cfg"
const DEF := {"sens": 1.0, "balik_y": false, "fov": 62, "gerak_kamera": true, "tombol": 1.0, "kidal": false, "subtitle": 1.0, "teks": 1.0, "warna": 0, "v_utama": 0.9, "v_musik": 0.7, "v_suasana": 0.8, "v_efek": 0.9, "peta": true, "bantu": true, "sentuh": -1, "tampil_fps": false, "penuh": true}
const AKSI := {"maju": KEY_W, "mundur": KEY_S, "kiri": KEY_A, "kanan": KEY_D, "lari": KEY_SHIFT, "lompat": KEY_SPACE, "aksi": KEY_E, "hp": KEY_TAB, "peta": KEY_M, "tas": KEY_I, "jurnal": KEY_J, "jeda": KEY_ESCAPE}
const NAMA_AKSI := {"maju": "Maju", "mundur": "Mundur", "kiri": "Kiri", "kanan": "Kanan", "lari": "Lari", "lompat": "Lompat / lewati", "aksi": "Berinteraksi", "hp": "Buka ponsel", "peta": "Peta desa", "tas": "Tas", "jurnal": "Daftar tugas", "jeda": "Jeda"}
const PRESET := ["Sangat Rendah", "Rendah", "Sedang", "Tinggi", "Ultra"]
const KUSTOM := 5
## Isi tiap preset, urut dari Sangat Rendah sampai Ultra. Semua kunci ini benar-benar dipakai oleh _pasang() dan Dunia.atur_mutu().
const G := {
	"tekstur": [0, 1, 2, 3, 3],            # sisi tekstur: 1/8, 1/4, 1/2, penuh
	"bayang": [0, 1, 2, 3, 4],             # mati .. peta 4096 dengan 4 lapis jarak
	"shader": [0, 0, 1, 2, 3],             # MUTU di dalam kode shader
	"skala": [.60, .75, .85, 1.0, 1.0],    # resolusi gambar 3D terhadap layar
	"aa": [0, 0, 1, 2, 3],                 # mati, FXAA, MSAA 2x, MSAA 4x
	"ao": [1, 1, 2, 2, 3],                 # mati, bake, bake + bayangan kontak, ditambah SSAO
	"pantul": [0, 0, 1, 1, 2],             # mati, langit, langit + cermin sungai
	"veg": [.2, .4, .7, 1.0, 1.0],
	"pandang": [.45, .65, .85, 1.0, 1.4],
	"lod": [0, 1, 2, 3, 3],
	"partikel": [0, 1, 1, 2, 2],
	"pasca": [0, 0, 1, 2, 2],
	"adaptif": [1, 1, 1, 0, 0],
	"fps": [30, 30, 60, 60, 60],
	"vsync": [1, 1, 1, 1, 1]}
const LEPAS := ["fps", "vsync", "adaptif"]  # tidak ikut menentukan nama preset
const TANDA := "user://memuat.txt"
var v := DEF.duplicate()
var g := {}              # setelan grafis yang sedang berlaku
var otomatis := true     # true = mengikuti saran perangkat, belum diubah pemain
var faktor := 1.0        # pengali resolusi adaptif, .65 sampai 1
var aman := false        # mode aman: peluncuran sebelumnya tidak selesai memuat
var gl := RenderingServer.get_current_rendering_method() == "gl_compatibility"
var kunci := AKSI.duplicate()

func _ready() -> void:
	g = isi_preset(saran()); muat(); _petakan(); terapkan(); _pasang(); _jendela()
	var a := alat()
	print("[perangkat] %s, kelas %d, RAM %.1f GB, %d inti, %s, disarankan %s" % [a.gpu, a.kelas, a.ram, a.inti, a.api, PRESET[saran()]])

func muat() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK: return
	for k in DEF:
		var x = c.get_value("s", k, DEF[k])
		if typeof(x) == typeof(DEF[k]) or (x is float and DEF[k] is int) or (x is int and DEF[k] is float): v[k] = x
	for k in AKSI: kunci[k] = int(c.get_value("k", k, AKSI[k]))
	if c.has_section("g"):
		otomatis = false
		for k: String in G: g[k] = clampf(float(c.get_value("g", k, g[k])), 0, 240)

func simpan() -> void:
	var c := ConfigFile.new()
	for k in v: c.set_value("s", k, v[k])
	for k in kunci: c.set_value("k", k, kunci[k])
	if not otomatis:
		for k: String in G: c.set_value("g", k, g[k])
	c.save(PATH)

func atur(k: String, x) -> void:
	v[k] = x; terapkan(); simpan(); berubah.emit()
	if k == "penuh": _jendela()

# ---------- jendela PC ----------
func pc() -> bool: return OS.has_feature("pc")
var _penuh_kini := true          # project.godot membuka gim Windows dalam layar penuh
func _jendela() -> void:
	## layar penuh atau jendela biasa. Hanya di gim Windows hasil ekspor, supaya uji di editor memakai ukurannya sendiri.
	if not OS.has_feature("windows") or not OS.has_feature("template") or DisplayServer.get_name() == "headless": return
	DisplayServer.window_set_min_size(Vector2i(854, 480))
	if v.penuh == _penuh_kini: return
	_penuh_kini = v.penuh
	if v.penuh: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN); return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	# gim dibuka dalam layar penuh, jadi ukuran jendelanya belum pernah ada: 80% layar, di tengah
	var r := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()); var u := Vector2i(Vector2(r.size) * .8)
	DisplayServer.window_set_size(u); DisplayServer.window_set_position(r.position + (r.size - u) / 2)

func _input(e: InputEvent) -> void:
	# F11 atau Alt+Enter menukar layar penuh dan jendela
	if e is InputEventKey and e.pressed and not e.echo and pc() and (e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed)):
		get_viewport().set_input_as_handled(); atur("penuh", not v.penuh)

func atur_kunci(a: String, code: int) -> void:
	for k in kunci: if kunci[k] == code and k != a: kunci[k] = kunci[a]
	kunci[a] = code; _petakan(); simpan(); berubah.emit()

func _petakan() -> void:
	for a: String in kunci:
		if not InputMap.has_action(a): InputMap.add_action(a, 0.3)
		InputMap.action_erase_events(a); var e := InputEventKey.new(); e.physical_keycode = kunci[a]; InputMap.action_add_event(a, e)
	var pad := {"maju": [JOY_AXIS_LEFT_Y, -1.0], "mundur": [JOY_AXIS_LEFT_Y, 1.0], "kiri": [JOY_AXIS_LEFT_X, -1.0], "kanan": [JOY_AXIS_LEFT_X, 1.0]}
	for a: String in pad: var m := InputEventJoypadMotion.new(); m.axis = pad[a][0]; m.axis_value = pad[a][1]; InputMap.action_add_event(a, m)
	var btn := {"aksi": JOY_BUTTON_A, "lompat": JOY_BUTTON_X, "lari": JOY_BUTTON_LEFT_SHOULDER, "hp": JOY_BUTTON_Y, "jeda": JOY_BUTTON_START}
	for a: String in btn: var b := InputEventJoypadButton.new(); b.button_index = btn[a]; InputMap.action_add_event(a, b)

func nama_kunci(a: String) -> String:
	return {KEY_SHIFT: "Shift", KEY_SPACE: "Spasi", KEY_ESCAPE: "Esc", KEY_TAB: "Tab"}.get(kunci[a], OS.get_keycode_string(kunci[a]))

func sentuh() -> bool:
	if v.sentuh >= 0: return v.sentuh == 1
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")

# ---------- grafis ----------
func isi_preset(p: int) -> Dictionary:
	var d := {}
	for k: String in G: d[k] = float(G[k][p])
	return d

func preset_dari(d: Dictionary) -> int:
	for p in PRESET.size():
		var sama := true
		for k: String in G:
			if k in LEPAS: continue
			if not is_equal_approx(float(d[k]), float(G[k][p])) and not (k == "aa" and aa_efektif(d[k]) == aa_efektif(G[k][p])): sama = false; break
		if sama: return p
	return KUSTOM

func q(k: String) -> float:
	## nilai yang berlaku saat ini; mode aman memaksa preset terendah
	return float(G[k][0]) if aman else float(g[k])

func atur_grafis(d: Dictionary, manual := true) -> void:
	for k: String in G: g[k] = float(d[k])
	otomatis = not manual; faktor = 1.0; _atap = 1.0; _ad_tunda = 3.0
	if manual: aman = false
	_pasang(); simpan(); grafis_berubah.emit()

var penerap := Callable()   # diisi Utama: menerapkan setelan sambil menampilkan kemajuan
var menerapkan := false
func terapkan_grafis(d: Dictionary, manual := true) -> void:
	if menerapkan: return
	menerapkan = true
	if penerap.is_valid(): await penerap.call(d, manual)
	else: atur_grafis(d, manual)
	menerapkan = false

func aa_efektif(x: float) -> int:
	## FXAA tidak ada di OpenGL. MSAA di GPU Mali bisa membocorkan memori sampai gim tertutup (godotengine/godot#126228).
	var i := int(x)
	if not gl: return i
	return 0 if i == 1 or "mali" in gpu().to_lower() else i

var hp := OS.has_feature("mobile")
func msaa_boleh() -> bool:
	## Kebocoran memori itu muncul bila MSAA dipakai bersama skala selain 100% atau penyesuaian warna. GPU selain Mali belum
	## diketahui aman, jadi di semua HP MSAA hanya menyala sendirian, dan efek akhir mesin mengalah kepadanya.
	return not (gl and hp) or (q("skala") >= 1.0 and q("adaptif") < 1 and q("ao") < 3)

func rapuh() -> bool:
	## GPU yang efek akhir mesinnya dimatikan di OpenGL sebagai pencegahan
	return gl and ("mali" in gpu().to_lower() or "powervr" in gpu().to_lower())

func pasca_mesin() -> bool:
	## Tahap akhir milik mesin dipakai? Di OpenGL hanya bersama pendar; tanpa pendar warna terang terpotong menjadi abu-abu.
	return q("pasca") >= (2 if gl else 1) and not rapuh() and not (gl and hp and aa_efektif(q("aa")) >= 2 and msaa_boleh())

func langsung() -> bool:
	## OpenGL menggambar langsung ke layar tanpa penyangga perantara
	return q("skala") >= 1.0 and q("adaptif") < 1 and q("ao") < 3 and not pasca_mesin()

func ssao_ada() -> bool: return RenderingServer.get_current_rendering_method() != "mobile"
func gpu() -> String: return RenderingServer.get_video_adapter_name()
var _ram := -1.0
func ram_gb() -> float:
	if _ram >= 0: return _ram
	_ram = maxf(0.0, float(OS.get_memory_info().get("physical", 0)) / 1073741824.0)
	if _ram <= 0 and OS.has_feature("android"):
		# Godot 4.6 tidak melaporkan RAM di Android, jadi dibaca lewat Java dari /proc/meminfo
		var kelas: Variant = JavaClassWrapper.wrap("java.io.RandomAccessFile")
		var berkas: Variant = kelas.RandomAccessFile("/proc/meminfo", "r") if kelas else null
		if berkas:
			var a := RegEx.create_from_string("MemTotal:\\s+(\\d+)").search(str(berkas.readLine()))
			berkas.close()
			if a: _ram = float(a.get_string(1)) / 1048576.0
	return _ram

func alat() -> Dictionary:
	var r := ram_gb(); var n := gpu(); var layar := DisplayServer.window_get_size()
	return {"gpu": n.get_slice(" (", 0) if n else "tidak dikenal", "ram": r, "inti": OS.get_processor_count(), "layar": layar, "api": "OpenGL ES 3" if gl else "Vulkan", "kelas": _kelas_gpu(n.to_lower())}

func _kelas_gpu(n: String) -> int:
	## 0 sangat lemah .. 4 sangat kuat. Dugaan dari nama GPU; kecepatan nyatanya diperiksa lagi oleh uji_kecepatan().
	var a := RegEx.create_from_string("(\\d{2,4})").search(n); var i := int(a.get_string(1)) if a else 0
	if n == "" or "llvmpipe" in n or "swiftshader" in n or "softpipe" in n: return 0
	if "adreno" in n: return 0 if i < 506 else (1 if i < 616 else (2 if i < 650 else (3 if i < 740 else 4)))
	if "immortalis" in n: return 4
	if "mali" in n:
		if "-t" in n or "g31" in n or "g51" in n or "g52" in n: return 1 if "g52" in n else 0
		if "g57" in n or "g68" in n or "g71" in n or "g72" in n: return 2
		return 3
	if "powervr" in n: return 0 if "ge8" in n or "rogue" in n else 2
	if "xclipse" in n or "apple" in n: return 4
	if "rtx" in n or "arc a" in n or "rx 6" in n or "rx 7" in n or "rx 9" in n: return 4
	if "geforce" in n or "radeon" in n: return 3
	return 2 if "intel" in n else 1

func saran() -> int:
	## preset yang disarankan: dibatasi oleh bagian terlemah, GPU atau RAM
	var a := alat(); var r: float = a.ram; var batas := 4
	if sentuh():
		if r > 0: batas = 0 if r < 3.2 else (1 if r < 4.3 else (2 if r < 6.5 else 3))
		if a.inti < 6: batas = mini(batas, 1)
	elif r > 0 and r < 7: batas = 2
	return mini(a.kelas, batas)

func berat(d: Dictionary) -> Array[String]:
	## setelan yang dua tingkat atau lebih di atas saran untuk perangkat ini
	var s := isi_preset(saran()); var o: Array[String] = []
	for x: Array in [["tekstur", "tekstur", 2], ["bayang", "bayangan", 2], ["shader", "shader", 2], ["ao", "ambient occlusion", 2], ["skala", "skala render", .26], ["aa", "anti-aliasing", 2], ["pantul", "pantulan", 2], ["veg", "vegetasi", .55], ["pandang", "jarak pandang", .5]]:
		if float(d[x[0]]) - float(s[x[0]]) >= x[2]: o.append(x[1])
	return o

func beban(d: Dictionary) -> float:
	## Perkiraan beban GPU, 0 sampai 1 (1 = Ultra). Hanya untuk ditampilkan sebagai gambaran di menu.
	var f := func(x: Dictionary) -> float:
		var piksel := float(x.skala) * float(x.skala) * (.30 + .16 * float(x.shader) + .05 * float(x.pantul) + (.12 if float(x.ao) >= 3 and ssao_ada() else 0.0) + .05 * float(x.pasca)) * (1.0 + .10 * aa_efektif(x.aa))
		var isi_ := .10 + .07 * float(x.bayang) + .16 * float(x.veg) + .14 * float(x.pandang) + .03 * float(x.lod) + .02 * float(x.partikel)
		return piksel + isi_
	return clampf(f.call(d) / f.call(isi_preset(4)), 0, 1)

func memori_tekstur(d: Dictionary) -> int: return [19, 19, 24, 48][int(d.tekstur)]   # MB, hasil ukur di dalam gim (tests/ukur.gd)

func jarak_ik() -> float: return [3.0, 6.0, 11.0, 16.0][int(q("lod"))]   # sejauh ini telapak kaki tokoh lain dihitung menapak

func _pasang() -> void:
	## Bagian yang tidak butuh dunia. Sisanya di Dunia.atur_mutu(), dipanggil lewat sinyal grafis_berubah.
	Tekstur.atur(3 - int(q("tekstur"))); Mutu.atur(int(q("shader")), int(q("pantul")), 1 if q("ao") > 0 else 0, 1 if q("bayang") < 1 else 0, 1 if gl and q("pasca") >= 1 and not pasca_mesin() else 0)
	Engine.max_fps = int(q("fps"))
	DisplayServer.window_set_vsync_mode([DisplayServer.VSYNC_DISABLED, DisplayServer.VSYNC_ENABLED, DisplayServer.VSYNC_ADAPTIVE][int(q("vsync"))])
	var vp := get_viewport(); var a := aa_efektif(q("aa")) if msaa_boleh() else 0
	vp.msaa_3d = Viewport.MSAA_4X if a == 3 else (Viewport.MSAA_2X if a == 2 else Viewport.MSAA_DISABLED)
	if not gl: vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if a == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.mesh_lod_threshold = [6.0, 3.0, 1.6, 1.0][int(q("lod"))]
	_skala()

func _skala() -> void:
	# OpenGL memakai jalur gambar lain pada skala tepat 100%. Dengan resolusi adaptif, jalurnya dijaga tetap sama supaya warna tidak melompat.
	get_viewport().scaling_3d_scale = clampf(q("skala") * faktor, .4, .98 if gl and q("adaptif") >= 1 else 1.0)

var _ad_n := 0
var _ad_t := 0.0
var _ad_baik := 0
func _process(d: float) -> void:
	## Resolusi adaptif: turun bila bingkai terlambat, naik pelan-pelan bila longgar.
	if q("adaptif") < 1 or get_viewport().disable_3d or menerapkan or d > .5: _ad_n = 0; _ad_t = 0; return
	if _ad_tunda > 0: _ad_tunda -= d; return
	_ad_n += 1; _ad_t += d
	if _ad_t < 1.5: return
	var fps := _ad_n / _ad_t; _ad_n = 0; _ad_t = 0
	if sesuaikan(fps, float(Engine.max_fps) if Engine.max_fps > 0 else 60.0, Time.get_ticks_msec() * .001): _skala()

var _atap := 1.0          # batas atas sementara: naik ke atas ini tadi terbukti terlalu berat
var _atap_t := 0.0
var _naik_t := -1e6
var _ad_tunda := 3.0      # detik tanpa penilaian sesudah setelan berubah
func sesuaikan(fps: float, target: float, kini: float) -> bool:
	## Satu keputusan resolusi adaptif. Setiap perubahan membuat ulang penyangga gambar, jadi dibuat sejarang mungkin:
	## turun sekali langsung ke ukuran yang diperkirakan cukup, dan tidak bolak-balik di sekitar batas.
	var lama := faktor
	if fps < target * .86:
		faktor = clampf(snappedf(faktor * sqrt(fps / target) - .024, .05), .65, maxf(.65, lama - .05)); _ad_baik = 0
		if kini - _naik_t < 12.0: _atap = maxf(.65, lama - .05); _atap_t = kini
	elif fps > target * .96:
		if _atap < 1.0 and kini - _atap_t > 120.0: _atap = 1.0; _atap_t = kini
		_ad_baik += 1
		if _ad_baik >= 5 and faktor < _atap: _ad_baik = 0; faktor = minf(_atap, faktor + .05); _naik_t = kini
	else: _ad_baik = 0
	return not is_equal_approx(faktor, lama)

func uji_kecepatan(detik := 2.0) -> float:
	## Ukur bingkai per detik yang nyata pada adegan yang sedang tampil, tanpa batas FPS.
	var m := Engine.max_fps; var vs := DisplayServer.window_get_vsync_mode(); Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for i in 8: await get_tree().process_frame
	var t0 := Time.get_ticks_usec(); var n := 0
	while Time.get_ticks_usec() - t0 < detik * 1e6: await get_tree().process_frame; n += 1
	Engine.max_fps = m; DisplayServer.window_set_vsync_mode(vs)
	return n * 1e6 / (Time.get_ticks_usec() - t0)

func deteksi(kemajuan := Callable()) -> Dictionary:
	## Deteksi otomatis: mulai dari saran perangkat, lalu turunkan preset selama kecepatan nyata belum cukup.
	var p := saran(); var fps := 0.0; var awal := g.duplicate(); var lama := otomatis; var n := p + 1.0
	while true:
		var d := isi_preset(p); d.adaptif = 0.0; g = d; faktor = 1.0; _pasang(); grafis_berubah.emit()
		if kemajuan.is_valid(): kemajuan.call((n - p - .5) / n)
		fps = await uji_kecepatan()
		if p == 0 or fps >= float(G.fps[p]) * (.95 if int(G.fps[p]) > 30 else 1.1): break
		p -= 1
	g = awal; otomatis = lama; _pasang(); grafis_berubah.emit()
	return {"preset": p, "fps": fps}

func terapkan() -> void:
	for b: Array in [["Master", v.v_utama], ["Musik", v.v_musik], ["Suasana", v.v_suasana], ["Efek", v.v_efek]]:
		var i := AudioServer.get_bus_index(b[0])
		if i >= 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(b[1], 0.0001))); AudioServer.set_bus_mute(i, b[1] < 0.01)

func mulai_muat() -> void:
	## Tanda ini dihapus selesai_muat(). Bila masih ada, peluncuran sebelumnya macet atau tertutup paksa saat memuat.
	aman = FileAccess.file_exists(TANDA)
	var f := FileAccess.open(TANDA, FileAccess.WRITE)
	if f: f.store_string(perangkat()); f.close()
	if aman: _pasang()

func tandai(ada: bool) -> void:
	if not ada: selesai_muat(); return
	var f := FileAccess.open(TANDA, FileAccess.WRITE)
	if f: f.store_string(perangkat()); f.close()

func selesai_muat() -> void:
	if FileAccess.file_exists(TANDA): DirAccess.remove_absolute(TANDA)

func perangkat() -> String:
	var gpu := RenderingServer.get_video_adapter_name()
	var api := " ".join(RenderingServer.get_video_adapter_api_version().split(" ").slice(0, 3))
	return "%s · %s%s" % [gpu.get_slice(" (", 0) if gpu else "GPU tidak dikenal", api if gl else "Vulkan " + api, " · mode aman" if aman else ""]
