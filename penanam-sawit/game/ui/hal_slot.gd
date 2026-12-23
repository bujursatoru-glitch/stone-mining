class_name HalSlot
extends Halaman
## Tiga slot simpanan. mode "muat" atau "baru".

signal dipilih(slot: int)

var mode := "muat"


func _init(m := "muat") -> void:
	super()
	mode = m
	judul = "Pilih slot" if m == "baru" else "Simpanan"
	ikon = "simpan"


func isi() -> void:
	for i in range(1, SaveStore.SLOTS + 1):
		if not SaveStore.exists(i):
			add_child(Kit.item(Kit.icon("simpan"), "Slot %d, kosong" % i, "Mulai kebun baru di sini.", [Kit.button("Mulai", _new.bind(i), "Emas")] if mode == "baru" else [], "kartu" if mode == "baru" else "kartu_mati"))
			continue
		var r := SaveStore.read(i)
		if not r.ok:
			add_child(Kit.item(Kit.icon("seru"), "Slot %d tidak terbaca" % i, "%s. Berkas aslinya tidak disentuh sampai kamu menghapusnya." % r.pesan, [Kit.button("Hapus", _erase.bind(i), "Merah")]))
			continue
		var g: GameState = r.state
		var right := [Kit.button("Lanjutkan" if mode == "muat" else "Timpa", _load.bind(i) if mode == "muat" else _over.bind(i), "Emas" if mode == "muat" else "Krem")]
		if mode == "muat":
			right.append(Kit.button("Hapus", _erase.bind(i), "Krem"))
		add_child(Kit.item(Kit.icon("simpan"), "Slot %d: %s" % [i, g.farm_name], "%s, hari ke-%d, level %d, %s%s" % [g.player_name, g.day, g.level, Fmt.rp_short(g.money), ". " + r.pesan if r.get("cadangan", false) else ""], right))


func _new(i: int) -> void:
	dipilih.emit(i)


func _load(i: int) -> void:
	dipilih.emit(i)


func _over(i: int) -> void:
	ui.confirm("Slot %d sudah berisi kebun. Mulai baru akan menghapusnya." % i, "Hapus dan mulai baru", func():
		SaveStore.erase(i)
		dipilih.emit(i))


func _erase(i: int) -> void:
	ui.confirm("Hapus slot %d beserta cadangannya? Ini tidak bisa dibatalkan." % i, "Hapus", func():
		SaveStore.erase(i)
		ulang())
