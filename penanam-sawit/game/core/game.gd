extends Node
## Sesi yang sedang berjalan: simulasi, slot, dan simpan otomatis.

signal mulai
signal tersimpan(pesan: String)

var sim: Sim
var slot := 1
var paused := true                  ## waktu berhenti saat menu, dialog, atau layar judul terbuka
var boot_message := ""
var _auto := 0.0
var _hide_cb: Variant                ## dipegang supaya panggilan dari JavaScript tidak dibuang


func _ready() -> void:
	if OS.has_feature("web"):
		_hide_cb = JavaScriptBridge.create_callback(func(_a): _leave())
		JavaScriptBridge.get_interface("window").addEventListener("pagehide", _hide_cb)
		JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", _hide_cb)


## Halaman atau aplikasi ditinggalkan.
func _leave() -> void:
	if sim != null and not get_tree().root.has_meta("tes"):
		save_now()


func start_new(at_slot: int, player: String, farm: String) -> void:
	slot = at_slot
	sim = Sim.new_game(player, farm, int(Time.get_unix_time_from_system()) ^ (randi() & 0xffffff))
	boot_message = ""
	Latihan.mulai(sim.s)
	save_now()
	mulai.emit()


func load_slot(i: int) -> String:
	var r := SaveStore.read(i)
	if not r.ok:
		return r.pesan
	slot = i
	sim = Sim.new(r.state)
	boot_message = r.pesan
	mulai.emit()
	return ""


func save_now() -> String:
	if sim == null:
		return Db.t("Belum ada permainan")
	sim.settle()
	sim.s.rng_state = sim.rng.state
	var err := SaveStore.write(slot, sim.s)
	_auto = 0.0
	tersimpan.emit(err)
	return err


## Simpan otomatis: keadaannya dipotret sekarang, menulisnya di latar supaya permainan tidak tersendat.
func simpan_latar() -> void:
	if sim == null or SaveStore.sibuk():
		return
	sim.settle()
	sim.s.rng_state = sim.rng.state
	_auto = 0.0
	SaveStore.latar(slot, sim.s)


func _process(delta: float) -> void:
	if SaveStore.sibuk() and SaveStore.usai():
		tersimpan.emit(SaveStore.pesan_latar())
	if sim == null or paused:
		return
	sim.advance(minf(delta, World.LANGKAH))            # jam dan warga melambat bersama di perangkat lambat, supaya tidak ada yang terlambat datang
	_auto += delta
	if _auto > 90.0:
		simpan_latar()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_leave()
