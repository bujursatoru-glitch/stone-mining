class_name Mutation
extends RefCounted
## Peluang, undian, dan pengali mutasi. Angkanya dari data/mutations.json dan ditampilkan apa adanya di SAWITDEX.


## Peluang satu mutasi untuk pohon p dalam keadaan env. p boleh null (peluang dasar hari ini).
static func chance(m: Dictionary, p: Palm, env: Dictionary) -> float:
	var c: float = m.peluang * float(Db.bal.mutasi.kali)         # buah matang lebih cepat, jadi undiannya lebih sering
	if c <= 0.0:
		return 0.0
	if m.has("kondisi") and _met(m.kondisi, p, env):
		c *= m.kondisi.kali
	if p != null:
		c *= Db.get_def("seed", p.seed_type).mutasi * p.luck
	return minf(c, Db.bal.mutasi.peluang_maks)


static func _met(k: Dictionary, p: Palm, env: Dictionary) -> bool:
	if k.has("cuaca") and not k.cuaca.has(env.cuaca):
		return false
	if k.has("setelah_hujan") and not env.setelah_hujan:
		return false
	if k.has("malam") and not env.malam:
		return false
	if k.has("purnama") and not env.purnama:
		return false
	if k.has("lestari") and float(env.get("lestari", 0.0)) < float(k.lestari):
		return false
	if p == null:
		return not k.has("tahap")
	if float(env.get("mutu_tanah", 0.0)) < float(k.get("tanah_min", 0.0)):
		return false
	if p.water < k.get("air_min", 0.0) or p.fertility < k.get("subur_min", 0.0) or p.health < k.get("sehat_min", 0.0):
		return false
	if k.has("tahap"):
		return k.tahap.has(Db.bal.tumbuh.tahap[p.growth_stage]) or (k.get("atau_warisan", false) and p.heritage)
	return true


static func roll(p: Palm, env: Dictionary, rng: RandomNumberGenerator) -> Array:
	var got: Array = []
	# dari yang paling langka, supaya batas jumlah tidak pernah membuang yang langka
	for i in range(Db.muts.size() - 1, 0, -1):
		var m: Dictionary = Db.muts[i]
		if rng.randf() < chance(m, p, env):
			got.append(m.id)
			if got.size() >= int(Db.bal.mutasi.maks_per_pohon):
				break
	return got


## Hasil kali seluruh pengali, dengan batas atas dari konfigurasi.
static func multiplier(ids: Array) -> float:
	return minf(_raw(ids), Db.bal.mutasi.batas_pengali)


static func _raw(ids: Array) -> float:
	var k := 1.0
	for id in ids:
		k *= Db.get_def("mut", id).kali
	for c in pairs(ids):
		k *= c.kali
	return k


## Kombinasi bernama yang ada di dalam daftar mutasi ini.
static func pairs(ids: Array) -> Array:
	return Db.pairs.filter(func(c): return c.isi.all(func(m): return ids.has(m)))


static func is_capped(ids: Array) -> bool:
	return _raw(ids) > Db.bal.mutasi.batas_pengali


static func grade(q: float) -> String:
	var g: Dictionary = Db.bal.pasar.batas_mutu
	return "A" if q >= g.A else ("B" if q >= g.B else "C")


## Mutasi paling langka, dipakai untuk memilih gambar.
static func top(ids: Array) -> String:
	var best := "normal"
	var k := 0.0
	for id in ids:
		var v: float = Db.get_def("mut", id).kali
		if v > k:
			k = v
			best = id
	return best


static func combo_key(ids: Array) -> String:
	var a := ids.duplicate()
	a.sort()
	return "+".join(a)


static func label(ids: Array) -> String:
	if ids.is_empty():
		return "Normal"
	var names: Array = []
	for id in ids:
		names.append(Db.get_def("mut", id).nama)
	var named := pairs(ids)
	return " + ".join(names) if named.is_empty() else "%s (%s)" % [named[-1].nama, " + ".join(names)]
