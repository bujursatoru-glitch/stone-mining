class_name SaveStore
extends RefCounted
## Tiga slot. Tulis ke berkas sementara, baca ulang, baru ganti nama. Berkas lama yang sah menjadi cadangan.

const SLOTS := 3
const CERMIN := "sawit_slot_"

static var dir := "user://simpanan"
static var _restored := false


static func path(slot: int) -> String:
	return "%s/slot_%d.json" % [dir, slot]


## Kembali "" kalau berhasil, atau pesan kesalahan.
static func write(slot: int, s: GameState) -> String:
	if s == null or s.palms.is_empty() and s.day <= 1 and s.money <= 0:
		return Db.t("Tidak ada yang bisa disimpan")
	DirAccess.make_dir_recursive_absolute(dir)
	var text := SaveCodec.encode(s)
	if not SaveCodec.decode(text).ok:
		return Db.t("Data permainan tidak lolos pemeriksaan")
	var p := path(slot)
	var f := FileAccess.open(p + ".tmp", FileAccess.WRITE)
	if f == null:
		return Db.t("Penyimpanan tidak bisa ditulis")
	f.store_string(text)
	f.close()
	if FileAccess.get_file_as_string(p + ".tmp") != text:
		DirAccess.remove_absolute(p + ".tmp")
		return Db.t("Penyimpanan penuh atau terganggu")
	if FileAccess.file_exists(p) and SaveCodec.decode(FileAccess.get_file_as_string(p)).ok:
		DirAccess.copy_absolute(p, p + ".bak")
	if DirAccess.rename_absolute(p + ".tmp", p) != OK:
		# sebagian sistem berkas menolak menimpa lewat ganti nama
		DirAccess.remove_absolute(p)
		if DirAccess.rename_absolute(p + ".tmp", p) != OK:
			return Db.t("Simpanan tidak bisa diganti")
	_mirror(slot, text)
	return ""


# Di peramban, Godot memindahkan berkas ke IndexedDB beberapa detik setelah ditulis, sehingga menutup tab
# bisa menghilangkan simpanan terakhir. Salinan di localStorage ditulis seketika dan selalu sama atau lebih baru.
static func _mirror(slot: int, text: String) -> void:
	if not OS.has_feature("web"):
		return
	var k := JSON.stringify(CERMIN + str(slot))
	if text == "":
		JavaScriptBridge.eval("try { localStorage.removeItem(%s) } catch (e) {}" % k)
	else:
		JavaScriptBridge.eval("try { localStorage.setItem(%s, %s) } catch (e) { try { localStorage.removeItem(%s) } catch (f) {} }" % [k, JSON.stringify(text), k])


static func _restore_mirror() -> void:
	if _restored or not OS.has_feature("web"):
		return
	_restored = true
	for slot in range(1, SLOTS + 1):
		var got: Variant = JavaScriptBridge.eval("(() => { try { return localStorage.getItem(%s) || '' } catch (e) { return '' } })()" % JSON.stringify(CERMIN + str(slot)))
		if not got is String or got == "" or not SaveCodec.decode(got).ok:
			continue
		var p := path(slot)
		if FileAccess.file_exists(p) and FileAccess.get_file_as_string(p) == got:
			continue
		DirAccess.make_dir_recursive_absolute(dir)
		var f := FileAccess.open(p, FileAccess.WRITE)
		if f != null:
			f.store_string(got)
			f.close()


## Kembali {ok, state, pesan, cadangan}. Kalau berkas utama rusak, cadangan dicoba.
static func read(slot: int) -> Dictionary:
	_restore_mirror()
	var p := path(slot)
	var main := {"ok": false, "pesan": Db.t("Slot kosong")}
	if FileAccess.file_exists(p):
		main = SaveCodec.decode(FileAccess.get_file_as_string(p))
		if main.ok:
			if main.migrasi:
				DirAccess.copy_absolute(p, p + ".sebelum_migrasi")
			return main
	if FileAccess.file_exists(p + ".bak"):
		var b := SaveCodec.decode(FileAccess.get_file_as_string(p + ".bak"))
		if b.ok:
			b["cadangan"] = true
			b.pesan = Db.t("Simpanan utama tidak terbaca. Memakai cadangan hari ke-%d.") % b.state.day
			return b
	return main


static func exists(slot: int) -> bool:
	_restore_mirror()
	return FileAccess.file_exists(path(slot)) or FileAccess.file_exists(path(slot) + ".bak")


static func erase(slot: int) -> void:
	_mirror(slot, "")
	for ext in ["", ".bak", ".tmp", ".sebelum_migrasi"]:
		if FileAccess.file_exists(path(slot) + ext):
			DirAccess.remove_absolute(path(slot) + ext)


## Slot yang terakhir ditulis, atau 0.
static func latest() -> int:
	var best := 0
	var t := -1
	for i in range(1, SLOTS + 1):
		if exists(i):
			var m := FileAccess.get_modified_time(path(i)) if FileAccess.file_exists(path(i)) else 0
			if m > t:
				t = m
				best = i
	return best
