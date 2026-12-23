class_name GimUrut
extends Gim
## Ketuk langkah-langkah pekerjaan dalam urutan yang benar.

var acak: Array = []                ## urutan tampil -> nomor langkah
var maju := 0                       ## langkah yang sudah benar
var salah := 0                      ## salah pilih pada langkah ini


func _cara() -> String:
	return Db.t("Salah pilih mengurangi nilai langkah itu.")


func _atur() -> void:
	n = d.langkah.size()
	acak = range(n)
	while acak == range(n):
		for i in range(n - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var x: int = acak[i]
			acak[i] = acak[j]
			acak[j] = x
	maju = 0
	salah = 0
	_kata(d.petunjuk, Kit.SOFT)


func _ronde() -> void:
	salah = 0


func _meja() -> void:
	var g := GridContainer.new()
	g.columns = 1 if Kit.sempit else 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 5)
	g.size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(g)
	for i in n:
		var sudah: bool = acak[i] < maju
		var b := Kit.button(("%d. " % (int(acak[i]) + 1) if sudah else "") + d.langkah[acak[i]], pilih.bind(i), "Hijau" if sudah else "Pilihan", "cek" if sudah else "")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(200, 36)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.focus_mode = FOCUS_NONE
		g.add_child(b)


func pilih(i: int) -> void:
	if babak != "main" or i >= n or acak[i] < maju or _sela > 0.0:
		return
	if acak[i] != maju:
		salah += 1
		_kata(Db.t("Belum waktunya. Ada yang harus lebih dulu."), Kit.RED)
		Sfx.play("salah", 0.7)
		Settings.vibrate(40)
		ulang()
		return
	maju += 1
	var v: float = [1.0, 0.5, 0.2][mini(salah, 2)]
	hasil.append(v)
	_kata(Db.t("Benar."), Kit.GREEN)
	Sfx.play("betul", 0.7)
	salah = 0
	if maju == n - 1:                   # sisa satu, tidak perlu ditebak
		maju = n
		hasil.append(v)
	if maju >= n:
		_sela = 0.8
	ulang()
