extends RefCounted
## Aturan permainan: tas, rakitan, bertahan hidup, misi, simpan/muat.

var t: Variant


func test_tas() -> void:
	Game.new_game("Uji", 1)
	t.eq(Game.bag.add(&"besi", 25), 0, "25 besi muat")
	t.eq(Game.bag.slots.size(), 2, "tumpukan terbagi dua (batas 20)")
	t.eq(Game.bag.count(&"besi"), 25, "jumlah besi")
	t.ok(Game.bag.remove(&"besi", 21), "ambil lintas tumpukan")
	t.eq(Game.bag.count(&"besi"), 4, "sisa besi")
	t.ok(not Game.bag.remove(&"besi", 9), "tidak bisa mengambil lebih dari yang ada")
	t.eq(Game.bag.count(&"besi"), 4, "jumlah tetap setelah gagal")
	var left := Game.bag.add(&"besi", 9999)
	t.ok(left > 0 and Game.bag.slots.size() == Game.bag.capacity, "tas penuh menyisakan barang")
	t.eq(Game.give(&"kartu_akses", 1), 0, "barang cerita selalu muat")
	t.eq(Game.give(&"tas_besar", 1), 0, "tas besar tidak butuh slot")
	t.eq(Game.bag.capacity, 32, "kapasitas naik")
	var d := Game.to_data()
	Game.from_data(d)
	t.eq(Game.bag.capacity, 32, "kapasitas bertahan setelah simpan dan muat")
	d.erase("base")
	d.capacity = 24
	Game.from_data(d)
	t.eq(Game.bag.capacity, 32, "tas besar dari simpanan v0.1.0 tetap memberi 8 slot")
	Game.new_game("Uji", 3)
	t.eq(Game.bag.capacity, 16, "tas Extinction lebih kecil")


## A-15: misi wajib tidak boleh buntu karena tas penuh atau bahan habis, termasuk di Extinction.
func test_barang_wajib_tidak_buntu() -> void:
	Game.new_game("Uji", 3)
	Game.bag.add(&"besi", 9999)
	t.eq(Game.bag.used(), Game.bag.capacity, "tas penuh")
	var c := LootContainer.new()
	c.uid = "uji:rak"
	c.table = "bengkel"
	c.guaranteed = {"suar": 1}
	var p := Player.new()
	c.interact(p)
	p.free()
	t.eq(Game.bag.count(&"suar"), 1, "barang wajib dari wadah tetap masuk saat tas penuh")
	c.free()
	for row: Array in Game.LIFELINES:
		Game.new_game("Uji", 3)
		for f: String in String(row[0]).split("&"):
			if not f.begins_with("!"):
				Game.flags[f] = true
		Game.bag.add(&"kayu", 9999)
		Game.rest()
		t.ok(Game.bag.has_all(row[1]), "istirahat melengkapi bahan %s" % row[0])
		var before := Game.bag.count(row[1].keys()[0])
		Game.rest()
		t.eq(Game.bag.count(row[1].keys()[0]), before, "tidak menumpuk bila sudah cukup")


## A-19: isi tas yang melebihi batas (karena barang wajib) tidak boleh membuat rakitan ditolak.
func test_rakit_saat_tas_kelebihan() -> void:
	Game.new_game("Uji", 3)
	Game.flags["kenal_raka"] = true
	for id: StringName in DB.recipes[&"tongkat_kejut"].ingredients:
		Game.bag.add(id, 40 if id != &"tongkat_mekanik" else 1, true)
	Game.bag.add(&"kayu", 9999)
	Game.give(&"suar", 1, true, true)
	Game.give(&"kain", 1, true, true)
	t.ok(Game.bag.used() > Game.bag.capacity, "tas melebihi batas (%d dari %d)" % [Game.bag.used(), Game.bag.capacity])
	t.ok(Crafting.craft(DB.recipes[&"tongkat_kejut"], 1), "senjata tetap bisa dirakit")
	t.eq(Game.bag.count(&"tongkat_kejut"), 1, "hasilnya masuk tas")


## A-20: hadiah misi, dialog, dan catatan tidak boleh hilang saat tas penuh.
func test_hadiah_tidak_hilang_saat_tas_penuh() -> void:
	for id: StringName in DB.quests:
		var reward: Dictionary = DB.quests[id].get("reward", {})
		if reward.is_empty():
			continue
		Game.new_game("Uji", 3)
		for i in 40:
			Game.bag.add([&"besi", &"kayu", &"kain"][i % 3], 99)
		var before := {}
		for it: String in reward:
			before[it] = Game.bag.count(StringName(it))
		Game.quests.start(id)
		Game.quests._finish(id)
		for it: String in reward:
			if DB.item(StringName(it)).category != ItemData.Category.UPGRADE:
				t.eq(Game.bag.count(StringName(it)) - int(before[it]), int(reward[it]), "hadiah %s dari %s" % [it, id])
	# Tas penuh sungguhan tetap menolak rongsokan dan rakitan yang menambah slot.
	Game.new_game("Uji", 3)
	Game.flags["kenal_raka"] = true
	Game.bag.add(&"besi", 9999)
	t.eq(Game.bag.add(&"kayu", 1), 1, "rongsokan tetap ditolak saat penuh")
	t.eq(Game.bag.room_for(&"kayu"), 0, "tidak ada ruang")


func test_rakit() -> void:
	Game.new_game("Uji", 1)
	var r := DB.recipes[&"perban"]
	t.ok(not Crafting.craft(r, 0), "tanpa bahan gagal")
	Game.give(&"kain", 3)
	t.ok(Crafting.craft(r, 0), "rakit perban")
	t.eq(Game.bag.count(&"kain"), 1, "bahan terpotong")
	t.eq(Game.bag.count(&"perban"), 1, "hasil didapat")
	var s := DB.recipes[&"tongkat_kejut"]
	Game.give(&"tongkat_mekanik")
	for i: StringName in [&"kabel", &"baterai", &"besi"]:
		Game.give(i, 2)
	t.eq(Crafting.reason(s, 0)[0], "rakit.terkunci", "resep belum dipelajari menyebut alasannya")
	Game.set_flag(s.unlock_flag)
	t.eq(Crafting.reason(s, 0)[0], "rakit.butuh_1", "tongkat kejut butuh meja kerja")
	t.ok(not Crafting.craft(s, 0), "tidak bisa dirakit di lapangan")
	t.ok(Crafting.craft(s, 1), "tongkat kejut di meja kerja")
	t.eq(Game.weapon, &"tongkat_kejut", "senjata baru langsung terpasang")
	t.eq(Game.bag.count(&"tongkat_mekanik"), 0, "tongkat lama terpakai")
	t.ok(Game.flag("rakit_tongkat_kejut"), "penanda rakit")
	# Hasil tidak muat: semua dikembalikan.
	Game.new_game("Uji", 1)
	Game.bag.add(&"kabel", 5)
	Game.bag.add(&"baterai", 5)
	Game.bag.add(&"besi", 5)
	Game.bag.add(&"plastik", 20 * 13)
	t.eq(Game.bag.slots.size(), 16, "tas penuh")
	t.ok(not Crafting.craft(DB.recipes[&"emp"], 1), "hasil tidak muat")
	t.eq([Game.bag.count(&"kabel"), Game.bag.count(&"baterai"), Game.bag.count(&"emp")], [5, 5, 0], "bahan utuh setelah gagal")


func test_bertahan_hidup() -> void:
	Game.new_game("Uji", 1)
	Game.give(&"sarden", 1)
	Game.give(&"air_kotor", 1)
	Game.give(&"perban", 1)
	t.ok(not Game.can_use(&"perban"), "perban ditolak saat sehat")
	Game.hunger = 40.0
	Game.thirst = 30.0
	t.ok(Game.use_item(&"sarden"), "makan")
	t.eq(Game.hunger, 72.0, "kenyang naik")
	t.ok(Game.use_item(&"air_kotor"), "minum air kotor")
	t.ok(Game.effects.has("mual") and Game.stamina_regen() < 30.0, "air kotor bikin mual")
	Game.health = 50.0
	Game.use_item(&"perban")
	t.eq(Game.health, 80.0, "perban memulihkan")
	Game.hunger = 0.0
	Game.thirst = 0.0
	for i in 4000:
		Game.tick_survival(0.1, false)
	t.ok(Game.health >= 29.9, "lapar tidak membunuh (kesehatan %.1f)" % Game.health)
	t.ok(Game.stamina_cap() < 100.0, "lapar menurunkan batas stamina")
	Game.rest()
	t.ok(Game.health == 100.0 and Game.day == 2 and Game.tired == 0.0, "istirahat memulihkan")
	Game.give(&"rompi")
	Game.hurt(10.0)
	t.ok(absf(Game.health - 92.2) < 0.01, "rompi mengurangi kerusakan (%.2f)" % Game.health)


func test_misi() -> void:
	Game.new_game("Uji", 1)
	t.ok(Game.test("step:utama/ambil_tongkat"), "misi utama mulai")
	Game.give(&"tongkat_mekanik")
	t.ok(Game.test("step:utama/keluar"), "langkah maju saat barang didapat")
	Game.set_flag(&"di_luar")
	Game.give(&"sarden", 2)
	t.ok(Game.test("step:utama/cari_bekal"), "butuh minuman juga")
	Game.give(&"air_kotor")
	t.ok(Game.test("step:utama/minimarket"), "bekal lengkap")
	Game.set_flag(&"mira_bebas")
	t.ok(Game.test("step:utama/minimarket"), "urutan tidak terlompati")
	Game.set_flag(&"daya_minimarket")
	Game.set_flag(&"masuk_minimarket")
	t.ok(Game.test("step:utama/ke_laundry"), "langkah yang sudah terpenuhi dilewati otomatis")
	t.ok(Game.test("past:utama/minimarket&!past:utama/ke_laundry"), "syarat past")
	Game.quests.start(&"s_obat")
	Game.give(&"obat")
	Game.give(&"perban")
	t.ok(Game.test("step:s_obat/serahkan"), "misi sampingan maju")
	Game.set_flag(&"obat_diserahkan")
	t.ok(Game.test("done:s_obat") and Game.armor == &"rompi", "hadiah misi sampingan")
	Game.quests.start(&"s_obat")
	t.ok(not Game.test("quest:s_obat"), "misi selesai tidak bisa diulang")
	Game.set_flag(&"tahu_taman")
	t.ok(Game.test("quest:s_taman"), "misi kebun mulai dari catatan")


func test_simpan_muat() -> void:
	Game.new_game(Game.NAME, 2)
	Game.give(&"tongkat_mekanik")
	Game.give(&"besi", 27)
	Game.give(&"sarden", 3)
	Game.give(&"tas_besar")
	Game.set_flag(&"di_luar")
	Game.set_flag(&"punya_abyss")
	Game.world["uji:laci"] = {"buka": true, "sisa": {"besi": 2}}
	Game.health = 61.5
	Game.play_time = 321.0
	Game.level_id = "distrik"
	Game.position = Vector2(700, 1100)
	Game.fog["distrik"] = PackedByteArray([1, 0, 1, 1])
	Game.places.append("tempat.rusun")
	var a := JSON.stringify(Game.to_data())
	t.ok(SaveGame.save(1), "simpan slot 1")
	Game.new_game("Lain", 0)
	t.ok(SaveGame.restore(1), "muat slot 1")
	var b := JSON.stringify(JSON.parse_string(JSON.stringify(Game.to_data())))
	t.eq(b, JSON.stringify(JSON.parse_string(a)), "keadaan sama persis setelah dimuat")
	t.eq(Game.bag.count(&"besi"), 27, "barang tidak bertambah")
	for i in 5:
		SaveGame.save(1)
		SaveGame.restore(1)
	t.eq(Game.bag.count(&"besi"), 27, "tidak ada duplikasi setelah 5 kali simpan-muat")
	t.ok(Game.test("step:utama/cari_bekal"), "langkah misi pulih")
	# Berkas utama rusak: cadangan dipakai.
	var f := FileAccess.open(SaveGame.path(1), FileAccess.WRITE)
	f.store_string("{rusak")
	f.close()
	Game.new_game("Lain", 0)
	t.ok(SaveGame.restore(1) and Game.bag.count(&"besi") == 27, "cadangan dipakai saat berkas rusak")
	# Berkas diutak-atik: checksum menolak.
	SaveGame.save(2)
	var txt := FileAccess.get_file_as_string(SaveGame.path(2)).replace("61.5", "99.9")
	f = FileAccess.open(SaveGame.path(2), FileAccess.WRITE)
	f.store_string(txt)
	f.close()
	t.ok(SaveGame.peek(2).is_empty(), "berkas yang diubah ditolak")
	t.eq(SaveGame.latest(), 1, "slot terbaru")
	for s in 4:
		SaveGame.erase(s)
	t.eq(SaveGame.latest(), -1, "slot terhapus")


func test_isi_wadah_tetap() -> void:
	Game.new_game("Uji", 1)
	var a := LootTable.roll("toko", "uji:1")
	t.eq(LootTable.roll("toko", "uji:1"), a, "isi wadah sama untuk benih yang sama")
	var kinds := {}
	for i in 60:
		for id: StringName in LootTable.roll("sampah", "uji:%d" % i):
			kinds[id] = true
	t.ok(kinds.size() >= 4, "isi wadah bervariasi")
	t.ok(LootTable.roll("medis", "x", {"obat": 1}).has(&"obat"), "barang pasti")
