class_name NpcLogic
extends RefCounted


static func place(s: GameState, npc: Dictionary) -> String:
	var plan: Array = npc.jadwal
	if s.flags.get("jembatan", false) and npc.has("jadwal_jembatan"):
		plan = npc.jadwal_jembatan
	var at: String = plan[-1][1]
	for e in plan:
		if s.hour >= e[0]:
			at = e[1]
	return at


## Rencana lengkap saat ini: [tempat, kegiatan]. Hujan deras membuat orang berteduh, malam membuat orang pulang.
static func plan(s: GameState, d: Dictionary, tokoh := true) -> Array:
	var at := ""
	var act := ""
	if tokoh:
		at = place(s, d)
		act = Db.folk.kegiatan.get(d.id, {}).get(at, "")
	else:
		at = d.jadwal[-1][1]
		act = d.jadwal[-1][2]
		for e in d.jadwal:
			if s.hour >= e[0]:
				at = e[1]
				act = e[2]
	if at == "peron_desa":
		at = "lapak"
	var rumah: String = Db.folk.rumah.get(d.id, "") if tokoh else d.rumah
	if (s.hour >= (21.5 if tokoh else 20.0) or s.hour < 5.0) and rumah != "":
		return ["pulang:" + rumah, ""]
	if s.weather in ["deras", "petir"]:
		if Db.folk.teduh.has(at):
			at = Db.folk.teduh[at]
			act = Db.folk.kegiatan.get(d.id, {}).get(at, "") if tokoh else ""
		elif not tokoh and at in ["kebun_inti", "peron", "dermaga_desa", "menara", "hutan", "sumur"]:
			return ["pulang:" + rumah, ""]
	return [at, act]


static func is_open(s: GameState, npc: Dictionary) -> bool:
	if not npc.has("buka"):
		return true
	return s.hour >= npc.buka[0] and s.hour < npc.buka[1]


static func matches(s: GameState, c: Dictionary, npc_id: String) -> bool:
	for k in c:
		var v: Variant = c[k]
		var ok := true
		match k:
			"hari_maks": ok = s.day <= int(v)
			"cuaca": ok = (v as Array).has(s.weather)
			"relasi": ok = s.relations.get(npc_id, 0.0) >= v
			"energi_maks": ok = s.energy <= v
			"harga_min": ok = Economy.price_index(s) >= v
			"harga_maks": ok = Economy.price_index(s) <= v
			"stat": ok = s.stat(v[0]) >= v[1]
			"purnama": ok = s.date() == int(Db.bal.waktu.hari_purnama)
			"dex": ok = s.dex_count() >= int(v)
			"kendaraan": ok = s.vehicles.has(v)
			"flag": ok = s.flags.get(v, false)
			"flag_tidak": ok = not s.flags.get(v, false)
			"level": ok = s.level >= int(v)
			"reputasi": ok = s.reputation >= v
			"pajak": ok = int(s.tax.tagihan) > 0
			"lestari": ok = s.lestari >= v
			"lestari_maks": ok = s.lestari <= v
			"pekerja": ok = s.workers.size() >= int(v)
			"kontrak": ok = not s.contract.is_empty()
			_: push_error("Syarat dialog tidak dikenal: " + k)
		if not ok:
			return false
	return true


## Kalimat hari ini. Baris bersyarat yang cocok didahulukan, sisanya bergilir per hari.
static func line(s: GameState, npc: Dictionary, turn: int) -> String:
	var hot := []
	var cold := []
	for d in npc.dialog:
		if d.has("jika"):
			if matches(s, d.jika, npc.id):
				hot.append(d.teks)
		else:
			cold.append(d.teks)
	if turn < hot.size():
		return hot[turn]
	return cold[(s.day + turn - hot.size() + npc.id.length()) % cold.size()]


static func bond_name(v: float) -> String:
	return Db.t("Sahabat") if v >= 75.0 else (Db.t("Akrab") if v >= 40.0 else (Db.t("Kenal") if v >= 10.0 else Db.t("Baru kenal")))


static func discount(s: GameState, npc_id: String) -> float:
	return 1.0 - 0.1 * clampf((s.relations.get(npc_id, 0.0) - 30.0) / 70.0, 0.0, 1.0)
