class_name Halaman
extends VBoxContainer
## Isi layar. Turunannya mengisi `isi()`; `ulang()` menyusun ulang setelah keadaan berubah.

var ui: Antarmuka
var sim: Sim
var s: GameState
var judul := ""
var ikon := ""
var tab := ""                      ## nama pendek di rel menu, kosong berarti sama dengan judul


var kaki: Array = []               ## tombol yang selalu terlihat di bawah isi: [[teks, Callable, jenis, ikon], ...]


func _init() -> void:
	add_theme_constant_override("separation", 5)
	size_flags_horizontal = SIZE_EXPAND_FILL


func pasang(u: Antarmuka) -> void:
	ui = u
	sim = Game.sim
	s = sim.s if sim != null else null
	ulang()


func isi() -> void:
	pass


func ulang() -> void:
	var had := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var idx := -1
	if had != null and is_ancestor_of(had):
		idx = _buttons().find(had)
	for c in get_children():
		remove_child(c)
		c.queue_free()
	isi()
	if idx >= 0:
		var b := _buttons()
		if not b.is_empty():
			b[mini(idx, b.size() - 1)].grab_focus.call_deferred()


func _buttons() -> Array:
	return find_children("*", "Button", true, false).filter(func(b): return not b.disabled and b.focus_mode != FOCUS_NONE and not b.is_queued_for_deletion())


## Pindah ke halaman lain: tabnya kalau ada di jendela yang sama, atau jendela baru.
func ke(h: Script) -> void:
	var l: Variant = ui.stack.back() if not ui.stack.is_empty() else null
	if l is Layar:
		for i in l.pages.size():
			if is_instance_of(l.pages[i], h):
				l.show_page(i)
				return
	ui.window([h.new()], 0, Vector2(560, 330))


## Tutup jendela yang memuat halaman ini, misalnya karena geraknya perlu terlihat.
func tutup() -> void:
	var l: Variant = ui.stack.back() if not ui.stack.is_empty() else null
	if l is Layar: l.close()


func puas(teks: String, ikon_ := "cek") -> void:
	ui.toast(teks, ikon_)


## Jalankan aksi yang mengembalikan "" bila berhasil, atau alasan gagal.
func coba(why: String, ok_text: String, ico := "cek", sound := "koin") -> void:
	if why == "":
		Sfx.play(sound)
		if ok_text != "":
			puas(ok_text, ico)
	else:
		Sfx.play("tolak", 0.6)
		puas(why, "kunci")
	ulang()
