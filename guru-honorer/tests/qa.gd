extends SceneTree
# Bot uji: berjalan memakai input pemain (bukan teleport), memainkan 3 hari penuh lewat fungsi interaksi yang sama dengan pemain.
# godot --headless --fixed-fps 60 --path . -s tests/qa.gd -- mapel=0 gaya=baik
var u: Node; var G: Node; var arg := {}; var macet := 0; var teleport := 0; var gagal: Array = []; var npc_diam := {}; var log_ := []
func _initialize():
	for a in OS.get_cmdline_user_args(): if "=" in a: arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	_jalan.call_deferred()
func catat(t: String): print("  [H%d %s] %s" % [G.S.hari, G.jam_teks(), t])
func salah(t: String): gagal.append(t); print("  GAGAL [H%d %s] %s" % [G.S.hari, G.jam_teks(), t])
func bebas() -> bool: return u.mode == "main" and u.sibuk == 0
func tunggu_bebas(batas := 900.0):
	var t := 0.0
	while not bebas() and u.mode != "judul" and t < batas: t += 1 / 60.0; await process_frame
	if t >= batas: salah("layar terkunci: sibuk=%d dialog=%s sinema=%s sesi=%s meja=%s" % [u.sibuk, u.percakapan.jalan, u.sinema.jalan, u.sesi.visible, u.meja.visible])
	return t < batas

func pergi(p: Vector3, r := 1.3) -> bool:
	var ph = u.pemain; var P = func() -> Vector3: return ph.global_position
	var simpul: String = u.dunia.ids.keys()[u.dunia.astar.get_closest_point(p)]; var rute: Array = Array(u.dunia.route(P.call(), simpul)); rute.append(p); var t := 0.0; var diam := 0.0; var lalu: Vector3 = P.call(); ph.lari_layar = true
	while rute.size() > 0 and t < 260:
		if not bebas(): ph.stik = Vector2.ZERO; if not await tunggu_bebas(): return false
		if u.mode != "main": return false
		var d: Vector3 = rute[0] - P.call(); var datar := Vector2(d.x, d.z); var akhir := rute.size() == 1
		if datar.length() < (r if akhir else .55): rute.pop_front(); continue
		if akhir and Vector2(p.x - P.call().x, p.z - P.call().z).length() < r: break
		var w := Vector3(d.x, 0, d.z).normalized().rotated(Vector3.UP, -ph.yaw); ph.stik = Vector2(w.x, w.z); await process_frame; t += 1 / 60.0; diam += 1 / 60.0
		if diam > 2.0:
			diam = 0; var geser: float = P.call().distance_to(lalu); lalu = P.call()
			if geser < .35:
				macet += 1; if rute.size() > 1: rute.pop_front()
				else: break
				if macet % 3 == 0: catat("tersendat di %s menuju %s" % [P.call().snapped(Vector3.ONE * .1), simpul])
	ph.stik = Vector2.ZERO; await process_frame; var ok: bool = Vector2(p.x - P.call().x, p.z - P.call().z).length() < r + 1.0
	if not ok: teleport += 1; salah("tidak sampai ke %s, berhenti di %s" % [p.snapped(Vector3.ONE * .1), P.call().snapped(Vector3.ONE * .1)]); ph.taruh(p + Vector3(.6, .1, .6), 0); await process_frame; await process_frame
	return ok

func pakai(kunci: String) -> bool:
	for i in 40:
		if not bebas(): await tunggu_bebas()
		for x in u._titik():
			if kunci in x.label and Vector2(x.pos.x - u.pemain.global_position.x, x.pos.z - u.pemain.global_position.z).length() <= x.r + .3:
				catat(x.label); u.pemain.fokus = x; u._interaksi(); await process_frame; await tunggu_bebas(); return true
		await process_frame
	return false

func temui(id: String) -> bool:
	var n = u.npc[id]; if not n.visible: return false
	for k in 4:
		await pergi(n.global_position if id != "imah" else u.dunia.node_pos("wr1"), 1.35 if id != "imah" else .5)
		if await pakai(("dengan " + n.label) if id != "imah" else "Acil Imah"): return true
	salah("tidak bisa bicara dengan " + id); return false

func ke_titik(p: Vector3, k: String) -> bool:
	await pergi(p, 1.25); if await pakai(k): return true
	salah("interaksi tidak muncul: " + k); return false

func sampingan() -> bool:
	if arg.get("gaya", "baik") != "baik": return false
	var r: int = G.tahap("rangga"); var a: int = G.tahap("atap"); var j: float = G.S.jam
	if G.S.misi.has("rangga") and not G.misi_selesai("rangga"):
		if r == 3 and j < 18: return await ke_titik(u.dunia.tag.meja_ikan.origin, "Pilah ikan")
		var t: String = {0: "yohanes", 1: "rangga", 2: "karim", 4: "karim"}.get(r, "")
		if t != "" and u.npc[t].visible and (r != 0 or j < 12.6): return await temui(t)
	if G.S.misi.has("atap") and not G.misi_selesai("atap"):
		var t2: String = ["dullah", "imah", "dullah"][a]; if u.npc[t2].visible: return await temui(t2)
	return false

func _jalan():
	await process_frame; G = root.get_node("Game"); G.dir = "user://qa%s%s" % [arg.get("mapel", "0"), arg.get("gaya", "baik")]; DirAccess.make_dir_recursive_absolute(G.dir)
	u = load("res://src/utama.tscn").instantiate(); u.bot = true; u.bot_gaya = arg.get("gaya", "baik"); root.add_child(u); current_scene = u
	while u.mode == "muat": await process_frame
	for x in ["percakapan", "sesi", "meja", "sinema"]: u.get(x).bot = true
	await create_timer(.5).timeout; u._cipta(); await process_frame; G.S.nama = "Uji"; G.S.gender = "l" if int(arg.get("mapel", "0")) % 2 else "p"; G.S.mapel = int(arg.get("mapel", "0")); print("MULAI ", G.MAPEL[G.S.mapel], " ", arg.get("gaya", "baik")); u.permainan_baru(); await process_frame; await tunggu_bebas()
	var langkah := 0; var hari_lalu := 1; var ulang := 0; var kunci_lalu := ""
	while langkah < 160 and u.mode == "main" and not G.S.has("tamat"):
		langkah += 1; if not await tunggu_bebas(): break
		_cek_npc()
		if G.S.hari != hari_lalu: hari_lalu = G.S.hari; await _uji_simpan()
		if G.S.has("tamat"): break
		var tj: Dictionary = G.tujuan(); var kc := str(tj.get("id", "")) + str(tj.get("di", "")) + str(G.tahap(tj.get("id", "")) if tj else ""); ulang = ulang + 1 if kc == kunci_lalu else 0; kunci_lalu = kc; u.bot_ulang = ulang
		if ulang > 14: salah("tujuan tidak maju: " + kc); break
		if G.S.has("tamat"): break
		if G.flag("jurnal_%d" % G.S.hari) and await sampingan(): ulang = 0; continue
		if tj.is_empty(): await ke_titik(u.dunia.tag.ranjang.origin, "tidur"); continue
		var di: String = tj.di; catat("tujuan: " + tj.teks)
		if di.begins_with("npc."):
			if not await temui(di.substr(4)):
				u.tunggu_sampai(G.S.jam + .25)
				await process_frame
		elif di == "rumah.meja": await ke_titik(u.dunia.tag.meja_kerja.origin, "bahan ajar" if "bahan" in tj.teks else "atur uang")
		elif di == "rumah.ranjang":
			if G.S.tas.beras > 0 and not G.flag("makan_%d_malam" % G.S.hari) and u.bot_gaya == "baik":
				if G.S.jam < 12: u.tunggu_sampai(17.6); await process_frame; await tunggu_bebas()
				await ke_titik(u.dunia.tag.kompor.origin, "Masak")
			await ke_titik(u.dunia.tag.ranjang.origin, "tidur")
		elif di == "kelas.mulai": await ke_titik(u.dunia.node_pos("teach"), "mengajar")
		elif di == "guru.meja": await ke_titik(u.dunia.tag.meja0.origin, "jurnal")
		else: salah("tujuan tak dikenal " + di); break
	if G.S.has("tamat"): await tunggu_bebas(200)
	var hs := []; for k in G.S.hasil: hs.append("%.2f" % G.S.hasil[k].skor)
	print("HASIL mapel=%s gaya=%s akhir=%s mode=%s skor=%s uang=%d paham=%d macet=%d gagal=%d" % [G.MAPEL[G.S.mapel], arg.get("gaya", "baik"), (u.akhir_terakhir if u.akhir_terakhir else "-"), u.mode, ",".join(hs), G.S.uang, u.meja.rata("paham"), macet, gagal.size()])
	for g in gagal: print("   - ", g)
	quit(1 if gagal else 0)

func _cek_npc():
	for id in u.npc:
		var n = u.npc[id]
		if n.visible and not n.tiba:
			var x: Array = npc_diam.get(id, [n.global_position, 0]); if x[0].distance_to(n.global_position) < .05: x[1] += 1
			else: x = [n.global_position, 0]
			npc_diam[id] = x; if x[1] == 3: salah("NPC macet: %s di %s" % [id, n.global_position])
		else: npc_diam.erase(id)

func _uji_simpan():
	u._catat_posisi(); var a: String = _inti(); if not G.simpan(1): salah("simpan slot 1"); return
	if not G.muat(1): salah("muat slot 1"); return
	var b: String = _inti()
	if a != b: salah("isi simpanan berubah:\n%s\n%s" % [a, b])
	else: catat("simpan/muat cocok")

func _inti() -> String: return JSON.stringify(JSON.parse_string(JSON.stringify([G.S.misi, G.S.uang, G.S.flag, G.S.hari, G.S.rel, G.S.murid, G.S.tas, G.S.honor])))
