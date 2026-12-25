class_name Animasi
extends AnimationTree
## Pohon animasi tiap tokoh:
##   gerak (mesin keadaan: diri, jalan, turun, duduk, bangun, aksi)
##     -> gest (gestur badan atas) -> angguk (kepala saja) -> bawa (lengan memegang benda) -> keluaran

const ATAS := ["spine", "chest", "neck", "head", "shoulder.L", "shoulder.R", "upperarm.L", "upperarm.R", "lengan.L", "lengan.R", "forearm.L", "forearm.R", "pergelangan.L", "pergelangan.R", "hand.L", "hand.R", "thumb1.L", "thumb2.L", "index1.L", "index2.L", "fingers1.L", "fingers2.L", "thumb1.R", "thumb2.R", "index1.R", "index2.R", "fingers1.R", "fingers2.R"]
var keadaan := ""
var pustaka: AnimationLibrary
var _pb: AnimationNodeStateMachinePlayback
var _klip := {}                 # keadaan -> AnimationNodeAnimation
var _gest := AnimationNodeAnimation.new()
var _angguk := AnimationNodeAnimation.new()
var _titik: Array = []          # [posisi ruang laju, panjang langkah (tinggi panggul per putaran)]

func pasang(akar: Node, lib: AnimationLibrary, perempuan: bool) -> void:
	pustaka = lib
	add_animation_library("", lib)
	callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var pohon := AnimationNodeBlendTree.new()
	pohon.add_node("gerak", _mesin(perempuan))
	var g := AnimationNodeOneShot.new()
	g.fadein_time = .28
	g.fadeout_time = .38
	_saring(g, ATAS)
	pohon.add_node("gest", g)
	_gest.animation = "wave"
	pohon.add_node("klip_gest", _gest)
	var a := AnimationNodeOneShot.new()
	a.fadein_time = .16
	a.fadeout_time = .25
	_saring(a, ["neck", "head"])
	pohon.add_node("angguk", a)
	_angguk.animation = "nod"
	pohon.add_node("klip_angguk", _angguk)
	var b := AnimationNodeBlend2.new()
	_saring(b, ATAS.slice(4))
	pohon.add_node("bawa", b)
	var kb := AnimationNodeAnimation.new()
	kb.animation = "bawa"
	pohon.add_node("klip_bawa", kb)
	for c: Array in [["gest", 0, "gerak"], ["gest", 1, "klip_gest"], ["angguk", 0, "gest"], ["angguk", 1, "klip_angguk"], ["bawa", 0, "angguk"], ["bawa", 1, "klip_bawa"], ["output", 0, "bawa"]]: pohon.connect_node(c[0], c[1], c[2])
	tree_root = pohon
	root_node = get_path_to(akar)
	active = true
	_pb = get("parameters/gerak/playback")

func _saring(n: AnimationNode, tulang: Array) -> void:
	n.filter_enabled = true
	for t: String in tulang: n.set_filter_path(NodePath("Skeleton3D:" + t), true)

func _mesin(perempuan: bool) -> AnimationNodeStateMachine:
	var m := AnimationNodeStateMachine.new()
	for k: Array in [["diri", "idle"], ["turun", "turun"], ["duduk", "sit"], ["bangun", "bangun"], ["aksi", "talk1"]]:
		var n := AnimationNodeAnimation.new()
		n.animation = k[1]
		_klip[k[0]] = n
		m.add_node(k[0], n)
	# laju -> gaya jalan. Semua putaran dinormalkan satu detik dan dimulai dari tumit kiri, jadi kakinya selalu seiring.
	var ruang := AnimationNodeBlendSpace1D.new()
	ruang.sync = true
	ruang.min_space = 0
	ruang.max_space = 4
	var biasa := "walk_f" if perempuan else "walk"
	for t: Array in [[.72, "walk_slow"], [1.12, biasa], [1.80, biasa], [2.75, "run"]]:
		var n := AnimationNodeAnimation.new()
		n.animation = t[1]
		ruang.add_blend_point(n, t[0])
		var an := pustaka.get_animation(t[1])
		_titik.append([t[0], float(an.get_meta("speed")) * float(an.get_meta("dur"))])
	var bt := AnimationNodeBlendTree.new()
	bt.add_node("ruang", ruang)
	bt.add_node("tempo", AnimationNodeTimeScale.new())
	bt.connect_node("tempo", 0, "ruang")
	bt.connect_node("output", 0, "tempo")
	m.add_node("jalan", bt)
	var tr := AnimationNodeStateMachineTransition.new()
	tr.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_AT_END
	tr.advance_mode = AnimationNodeStateMachineTransition.ADVANCE_MODE_AUTO
	tr.xfade_time = .3
	m.add_transition("turun", "duduk", tr)
	return m

func mulai(k: String, klip := "", dari := 0.0) -> void:
	## pindah keadaan. Kesinambungan pose dijaga peredam di Raga, jadi di sini cukup melompat.
	keadaan = k
	if klip != "" and _klip.has(k): (_klip[k] as AnimationNodeAnimation).animation = klip
	_pb.start(k, true)
	advance(0.0)   # pose baru langsung terpasang, supaya peredam menghitung selisihnya di bingkai yang sama
	if dari > 0.0: advance(dari)

func siapkan_duduk(klip: String) -> void: (_klip["duduk"] as AnimationNodeAnimation).animation = klip

func laju(x: float) -> void:
	## x = laju dalam tinggi panggul per detik. Tempo dihitung dari panjang langkah supaya telapak tidak meluncur.
	var p := clampf(x, _titik[0][0], _titik[-1][0])
	var l: float = _titik[-1][1]
	for i in range(1, _titik.size()):
		if p <= _titik[i][0]:
			l = lerpf(_titik[i - 1][1], _titik[i][1], inverse_lerp(_titik[i - 1][0], _titik[i][0], p))
			break
	set("parameters/gerak/jalan/ruang/blend_position", p)
	set("parameters/gerak/jalan/tempo/scale", clampf(x / l, .42, 1.9))

func gestur(a: String) -> void:
	if a == "nod" or a == "geleng":
		_angguk.animation = a
		set("parameters/angguk/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	else:
		_gest.animation = a
		set("parameters/gest/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

func bobot_bawa(w: float) -> void: set("parameters/bawa/blend_amount", w)
