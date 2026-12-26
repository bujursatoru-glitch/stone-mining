extends Node
## Simpan dan muat. Format: JSON berversi dengan checksum, ditulis ke file sementara lalu ditukar, plus cadangan .bak.

const VERSION := 1
const DIR := "user://simpan"
const AUTO := 0
const SLOTS := 3  ## slot manual 1..3; slot 0 = otomatis

var folder := DIR  ## diganti oleh uji otomatis supaya simpanan pemain tidak tersentuh
var _pending := false


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(folder)


func path(slot: int) -> String:
	return "%s/slot_%d.json" % [folder, slot]


## Autosave ditunda ke akhir frame, jadi beberapa pemicu di frame yang sama hanya menulis sekali.
func request_autosave() -> void:
	if _pending or not Game.running:
		return
	_pending = true
	await get_tree().process_frame
	_pending = false
	if Game.running and Game.health > 0.0:
		save(AUTO)


func save(slot: int) -> bool:
	Router.capture_player()
	DirAccess.make_dir_recursive_absolute(folder)
	var body := JSON.stringify(Game.to_data())
	var wrap := {"game": "LAST GREEN", "version": VERSION, "saved_at": Time.get_unix_time_from_system(), "checksum": body.sha256_text(), "data": body}
	var target := path(slot)
	var tmp := target + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Gagal menulis simpanan: %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(wrap))
	f.flush()
	var err := f.get_error()
	f.close()
	if err != OK or _read(tmp).is_empty():
		DirAccess.remove_absolute(tmp)
		return false
	if FileAccess.file_exists(target) and not _read(target).is_empty():
		DirAccess.rename_absolute(target, target + ".bak")
	return DirAccess.rename_absolute(tmp, target) == OK


## Membaca satu file; kosong bila rusak atau checksum tidak cocok.
func _read(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var wrap: Variant = _parse(FileAccess.get_file_as_string(file))
	if not wrap is Dictionary or not wrap.get("data") is String:
		return {}
	if String(wrap.data).sha256_text() != wrap.get("checksum", ""):
		return {}
	var data: Variant = _parse(wrap.data)
	if not data is Dictionary:
		return {}
	return {"version": int(wrap.get("version", 0)), "saved_at": float(wrap.get("saved_at", 0)), "data": data}


func _parse(text: String) -> Variant:
	var j := JSON.new()
	return j.data if j.parse(text) == OK else null


## Isi slot, memakai cadangan bila file utama rusak.
func peek(slot: int) -> Dictionary:
	for file: String in [path(slot), path(slot) + ".bak"]:
		var r := _read(file)
		if not r.is_empty() and int(r.version) <= VERSION:
			r["backup"] = file.ends_with(".bak")
			return r
	return {}


func restore(slot: int) -> bool:
	var r := peek(slot)
	if r.is_empty():
		return false
	Game.from_data(_migrate(r.data, r.version))
	if r.backup:
		Events.toast.emit.call_deferred(tr("ui.simpan_cadangan"), &"i_simpan")
	return true


func latest() -> int:
	var best := -1
	var when := -1.0
	for s in SLOTS + 1:
		var r := peek(s)
		if not r.is_empty() and r.saved_at > when:
			when = r.saved_at
			best = s
	return best


func erase(slot: int) -> void:
	for ext: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path(slot) + ext):
			DirAccess.remove_absolute(path(slot) + ext)


## Tempat menaikkan simpanan versi lama ke format sekarang.
func _migrate(data: Dictionary, from: int) -> Dictionary:
	if from < 1:
		data["effects"] = {}
	return data


func _notification(what: int) -> void:
	# Android bisa mematikan aplikasi di latar belakang; simpan dulu bila aman.
	if what == NOTIFICATION_APPLICATION_PAUSED and Game.running and Router.can_autosave():
		save(AUTO)
