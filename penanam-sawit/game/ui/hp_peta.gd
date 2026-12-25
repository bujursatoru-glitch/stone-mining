class_name HpPeta
extends HalPeta
## Peta di ponsel: pemain, orang penting, tempat usaha, fasilitas, dan penanda misi, dengan saringan.

const SARING := [["semua", "Semua"], ["orang", "Orang"], ["usaha", "Usaha"], ["layanan", "Fasilitas"]]
const USAHA := ["lapak", "pembibitan", "bengkel", "toko", "pasar_baru", "kantor_riski", "pasar_kab", "pabrik", "pelabuhan", "swalayan", "kantor_bian", "kebun_bian", "tambang", "pelelangan", "showroom", "graha_iky", "kantor_bayu", "ladang_minyak", "kebun_barat", "spbu"]
const LAYANAN := ["balai", "kopdes", "puskesmas", "sd", "dapur_mbg", "masjid", "halte_desa", "kantor_kab", "smp", "sma", "polisi", "damkar", "rumah_sakit", "terminal", "bank", "losmen", "konservasi", "apartemen"]

var hp: Ponsel
var saring := "semua"


func mundur() -> bool:
	if pilih == "":
		return false
	_pilih("")
	return true


func isi() -> void:
	var f := Kit.flow(3)
	add_child(f)
	for e in SARING:
		f.add_child(Kit.button(Db.t(e[1]), func(): saring = e[0]; pilih = ""; ulang(), "Emas" if saring == e[0] else "Krem"))
	super()
	peta.custom_minimum_size.y = clampf(ui.root.size.y - 215.0, 120.0, 220.0)
	peta.tanda = _tanda()


func _tanda() -> Array:
	match saring:
		"orang": return _penting()
		"usaha": return STOPS.filter(func(e): return e[0] in USAHA)
		"layanan": return STOPS.filter(func(e): return e[0] in LAYANAN)
	return STOPS + Hp.siap(s).k.filter(func(id): return Hubungan.teman(s, id) >= 40.0).map(_orang)


func _orang(id: String) -> Array:
	return ["orang:" + id, Db.orang(id).nama, "teman"]


## Pemberi misi dan semua orang yang nomornya tersimpan.
func _penting() -> Array:
	var l: Array = Hp.siap(s).k.duplicate()
	for n in ui.world.bertanda:
		if not n.def.id in l: l.append(n.def.id)
	return l.filter(func(id): return ui.world.penduduk.per_id.has(id)).map(_orang)


func _rinci() -> void:
	super()
	if pilih == "" and saring != "semua":                    # daftar tombol mengikuti saringan
		for c in _info.get_children():
			_info.remove_child(c)
			c.queue_free()
		_info.add_child(Kit.strong(Db.t("Pilih orang") if saring == "orang" else Db.t("Pilih tempat"), 13, Kit.GREEN))
		var g := Kit.flow(3)
		_info.add_child(g)
		for e in _tanda():
			g.add_child(Kit.button(Db.t(e[1]), _pilih.bind(e[0]), "Krem", e[2]))
	elif pilih.begins_with("orang:"):
		_info.add_child(Kit.button(Db.t("Buka kontak"), func():
			var id := pilih.substr(6)
			if Hp.punya(s, id):
				hp.buka("kontak")
				hp.halaman().lihat(id)
			else: puas(Db.t("Kamu belum punya nomornya"), "kontak"), "Emas", "kontak"))
