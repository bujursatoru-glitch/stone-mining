extends SceneTree
# uji ketahanan simpanan: berkas rusak, terpotong, kosong, versi asing, dan pemulihan cadangan
func _initialize(): _go.call_deferred()
func _go():
	await process_frame
	var G = root.get_node("Game"); G.dir = "user://uji_simpan"; DirAccess.make_dir_recursive_absolute(G.dir)
	for f in DirAccess.get_files_at(G.dir): DirAccess.remove_absolute(G.dir + "/" + f)
	var gagal := 0; G.baru(); G.S.nama = "Uji"; G.S.uang = 111; G.simpan(1); G.S.uang = 222; G.simpan(1)
	print("berkas: ", DirAccess.get_files_at(G.dir)); var asli := ""
	for f in DirAccess.get_files_at(G.dir): if not "bak" in f: asli = G.dir + "/" + f
	var isi := FileAccess.get_file_as_bytes(asli)
	var kasus := {"utuh": isi, "terpotong": isi.slice(0, isi.size() / 2), "kosong": PackedByteArray(), "acak": PackedByteArray([1, 2, 3, 250, 9]), "bukan_kamus": "[1,2]".to_utf8_buffer(), "satu_bit": isi.slice(0, 40) + PackedByteArray([isi[40] ^ 1]) + isi.slice(41)}
	for k in kasus:
		var f := FileAccess.open(asli, FileAccess.WRITE); f.store_buffer(kasus[k]); f.close(); G.S.uang = -1; var ok: bool = G.muat(1); var u = G.S.get("uang", null)
		var baik: bool = ok and int(u) == (222 if k == "utuh" else 111); print("%-12s muat=%s uang=%s %s" % [k, ok, u, "OK" if baik else "GAGAL"]); gagal += 0 if baik else 1
	for f in DirAccess.get_files_at(G.dir): var h := FileAccess.open(G.dir + "/" + f, FileAccess.WRITE); h.store_string("x"); h.close()
	G.S.uang = 7; var ok2: bool = G.muat(1); print("semua rusak  muat=", ok2, " uang tetap=", G.S.uang, " OK" if not ok2 and int(G.S.uang) == 7 else " GAGAL"); gagal += 0 if not ok2 and int(G.S.uang) == 7 else 1
	print("HASIL simpan gagal=", gagal); quit(gagal)
