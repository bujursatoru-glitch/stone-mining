class_name Growth
extends RefCounted
## Pertumbuhan dan perawatan. Dipanggil sekali per jam permainan, tidak pernah per frame (PRD 6.5).


## Nilai perawatan 0..1 dari air, kesuburan, gulma, dan hama.
static func care(p: Palm) -> float:
	var w := clampf(p.water / 55.0, 0.0, 1.0)
	var f := clampf(p.fertility / 60.0, 0.0, 1.0)
	var g := 1.0 - clampf((p.weeds - 20.0) / 80.0, 0.0, 1.0)
	var h := 1.0 - clampf(p.pests / 70.0, 0.0, 1.0)
	return w * 0.32 + f * 0.28 + g * 0.2 + h * 0.2


## Yang menentukan laju tumbuh saat ini: [[ikon, nama, pengali]]. Hasil kalinya adalah laju sebenarnya di `tick_hour`.
static func faktor(p: Palm, env: Dictionary) -> Array:
	var b: Dictionary = Db.bal.tumbuh
	return [["hati", Db.t("Perawatan"), lerpf(b.laju_min, b.laju_maks, care(p))], ["tanah", Db.t("Tanah"), float(env.get("tanah", 1.0))],
		["w_cerah", Db.t("Cuaca"), float(env.get("tumbuh", 1.0))], ["subur", Db.t("Bibit"), float(Db.get_def("seed", p.seed_type).tumbuh)]]


static func laju(p: Palm, env: Dictionary) -> float:
	return faktor(p, env).reduce(func(a, f): return a * f[2], 1.0)


## Perkiraan jam sampai naik ke tahap berikutnya dengan laju ini.
static func jam_tahap(p: Palm, laju_: float) -> float:
	return ceilf(maxf(0.0, Db.bal.tumbuh.durasi_jam[p.growth_stage] - p.stage_hours) / maxf(0.1, laju_))


## Perkiraan jam sampai buah siklus ini matang, dengan perawatan seperti sekarang.
static func jam_buah(p: Palm) -> float:
	var b: Dictionary = Db.bal.tumbuh
	var rate: float = lerpf(b.laju_min, b.laju_maks, care(p)) * Db.get_def("seed", p.seed_type).tumbuh
	return ceilf((1.0 - p.fruit) * b.siklus_buah_jam[b.tahap[p.growth_stage]] / rate)


## "5 jam", "2 hari", atau "1 hari 4 jam".
static func lama(jam: float) -> String:
	var j := maxi(1, int(ceilf(jam)))
	if j < 24: return Db.t("%d jam") % j
	return Db.t("%d hari") % (j / 24) if j % 24 == 0 or j >= 96 else Db.t("%d hari %d jam") % [j / 24, j % 24]


## env: {air, kering, cuaca, setelah_hujan, malam, purnama, sempadan}
## Kembali: "" atau nama kejadian ("tahap", "mutasi", "matang").
static func tick_hour(p: Palm, env: Dictionary, rng: RandomNumberGenerator) -> String:
	var b: Dictionary = Db.bal.tumbuh
	var seed_def: Dictionary = Db.get_def("seed", p.seed_type)
	var out := ""
	p.age += 1
	var size := clampf(float(p.growth_stage) / 5.0, 0.25, 1.0)
	p.water = clampf(p.water + env.air - b.air_turun * env.kering * seed_def.haus * (0.6 + 0.4 * size), 0.0, 100.0)
	p.fertility = clampf(p.fertility - b.subur_turun * (0.5 + 0.5 * size) * (1.0 + p.weeds / 120.0) / float(env.get("tanah", 1.0)), 0.0, 100.0)
	p.weeds = clampf(p.weeds + b.gulma_naik * float(env.get("gulma", 1.0)) * (1.25 if env.air > 0.0 else 0.85), 0.0, 100.0)
	if p.pests > 0.0:
		p.pests = clampf(p.pests + b.hama_naik, 0.0, 100.0)
	var c := care(p)
	var target := 25.0 + 75.0 * c
	p.health = clampf(move_toward(p.health, target, 0.9), 5.0, 100.0)
	p.productivity = snappedf(lerpf(0.65, 1.2, c) * seed_def.hasil * (1.1 if p.elder else 1.0), 0.01)
	var rate := laju(p, env)
	p.stage_hours += rate
	var need: float = b.durasi_jam[p.growth_stage]
	if need > 0.0 and p.stage_hours >= need:
		p.stage_hours = 0.0
		if p.growth_stage == Palm.PEREMAJAAN:
			p.growth_stage = Palm.BIBIT
			p.heritage = true
		else:
			p.growth_stage += 1
			if p.growth_stage == Palm.DEWASA:
				_new_cycle(p)
		out = "tahap"
	if p.bears():
		if p.fruit < 1.0:
			var before := p.fruit
			var cycle: float = b.siklus_buah_jam[b.tahap[p.growth_stage]]
			p.fruit = minf(1.0, p.fruit + rate / cycle)
			p.fruit_quality = clampf(lerpf(p.fruit_quality, 100.0 * c * (0.7 + 0.3 * p.health / 100.0), 0.06), b.mutu_min, 100.0)
			if before < 0.5 and p.fruit >= 0.5 and not p.rolled:
				p.rolled = true
				p.mutation_ids = Mutation.roll(p, env, rng)
				p.luck = 1.0
				if not p.mutation_ids.is_empty():
					out = "mutasi"
			if p.fruit >= 1.0:
				p.ripe_hours = 0.0
				if out == "":
					out = "matang"
		else:
			p.ripe_hours += 1.0
			if p.ripe_hours > b.lewat_matang_jam:
				p.fruit_quality = maxf(b.mutu_min, p.fruit_quality - 0.5)
	return out


static func _new_cycle(p: Palm) -> void:
	p.fruit = 0.0
	p.ripe_hours = 0.0
	p.mutation_ids = []
	p.rolled = false
	p.fruit_quality = clampf(100.0 * care(p), 40.0, 90.0)


## Panen satu pohon matang. Kembali lot TBS: {m, q, kg, n}. Kosong kalau belum matang.
static func harvest(p: Palm, day: int, quality_bonus: float, rng: RandomNumberGenerator) -> Dictionary:
	if not p.is_ripe():
		return {}
	var isi := _tandan(p, rng)
	var n: int = isi[0]
	var kg: float = isi[1]
	var q := clampf(p.fruit_quality + quality_bonus, 0.0, 100.0)
	var lot := {"m": p.mutation_ids.duplicate(), "q": Mutation.grade(q), "kg": kg, "n": n}
	p.harvest_count += 1
	p.harvest_history.append({"d": day, "kg": kg, "m": p.mutation_ids.duplicate(), "q": lot.q})
	if p.harvest_history.size() > 8:
		p.harvest_history.pop_front()
	_new_cycle(p)
	return lot


## [banyak tandan, beratnya] di pohon yang matang ini.
static func _tandan(p: Palm, rng: RandomNumberGenerator) -> Array:
	var b: Dictionary = Db.bal.tumbuh
	var stage: String = b.tahap[p.growth_stage]
	var n := rng.randi_range(int(b.tandan[stage][0]), int(b.tandan[stage][1]))
	var kg := 0.0
	for i in n:
		kg += rng.randf_range(b.berat_tandan[0], b.berat_tandan[1])
	return [n, snappedf(kg * p.productivity * (1.6 if p.mutation_ids.has("giant") else 1.0), 0.1)]


## Tandannya diambil orang: pohonnya mulai berbuah lagi, tetapi tidak masuk catatan panen. Kembali beratnya.
static func diambil(p: Palm, rng: RandomNumberGenerator) -> float:
	var kg: float = _tandan(p, rng)[1]
	_new_cycle(p)
	return kg


## Persentase menuju tahap berikutnya, 0..1. Tahap tua tidak punya tahap berikutnya.
static func stage_progress(p: Palm) -> float:
	var need: float = Db.bal.tumbuh.durasi_jam[p.growth_stage]
	return 1.0 if need <= 0.0 else clampf(p.stage_hours / need, 0.0, 1.0)
