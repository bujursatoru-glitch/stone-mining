extends DasarUji
## Uji pemahaman ketikan: ejaan percakapan, niat, nada, sangkalan, dan sebutan orang, tempat, serta barang.


func uji_baku() -> bool:
	for e in [["Gmn kabarnya??", "bagaimana kabarnya"], ["baguuuus bgt", "bagus banget"], ["WKWKWK", "haha"], ["mksh yaaa", "terima kasih ya"], ["maaf", "maaf"], ["hahahahaha", "haha"]]:
		eq(Paham.baku(e[0]), e[1], e[0])
	return true


func uji_niat() -> bool:
	var salah := []
	var uji := {
		"salam": ["halo", "Assalamualaikum pak", "selamat pagi bu", "woi"],
		"kabar": ["apa kabar?", "gimana kabarmu hari ini", "lagi apa nih", "lagi ngapain?"],
		"terima_kasih": ["makasih ya", "terima kasih banyak", "thx"],
		"maaf": ["maaf ya tadi", "sori aku salah"],
		"puji": ["kamu baik sekali", "keren banget", "masakanmu enak", "hebat kamu"],
		"lucu": ["wkwkwkwk", "cerita lucu dong", "punya tebak-tebakan?"],
		"kasar": ["dasar bodoh", "kamu jelek", "goblok", "kamu tidak baik, payah"],
		"sedih": ["aku lagi sedih", "aku capek banget hari ini", "panenku gagal, rugi"],
		"senang": ["aku senang banget", "hore berhasil!"],
		"harga": ["harga sawit berapa sekarang", "berapa harga tbs hari ini?", "harganya naik ga"],
		"sawit": ["kapan panen yang bagus", "cara pupuk sawit", "banyak gulma di kebunku"],
		"cuaca": ["besok hujan ga?", "cuacanya gimana", "panas banget ya"],
		"jalan": ["di mana kafe?", "laundry sebelah mana", "bengkel dimana ya", "jalan ke pasar"],
		"kerja": ["ada lowongan ga", "aku butuh kerjaan", "cari uang di mana ya"],
		"uang": ["boleh pinjam uang?", "minjem duit dong"],
		"makan": ["aku laper", "sudah makan belum", "haus nih"],
		"ajak": ["ayo nongkrong", "yuk jalan-jalan", "temani aku dong"],
		"gosip": ["ada gosip apa?", "ada kabar apa di desa"],
		"diri": ["kamu siapa", "hobimu apa", "umur kamu berapa", "cita-citamu apa"],
		"cinta": ["aku suka kamu", "kamu jomblo?", "sudah punya pacar?"],
		"semangat": ["semangat ya!", "kamu pasti bisa, jangan menyerah"],
		"mesin": ["kamu robot ya?", "kamu AI?"],
		"tokoh": ["kamu pilih siapa di pemilu", "menurutmu presiden gimana"],
		"pamit": ["dadah", "aku pamit dulu"],
		"toktok": ["sudah lihat video toktok ku?", "ayo bikin konten viral"],
	}
	var n := 0
	for k in uji:
		for t in uji[k]:
			n += 1
			var p := Paham.baca(t)
			if p.niat != k: salah.append("%s: %s, bukan %s" % [t, p.niat, k])
	yes(salah.size() <= n * 0.06, "%d dari %d keliru: %s" % [salah.size(), n, salah])
	return true


func uji_sebutan() -> bool:
	eq(Paham.baca("pak tani di mana?").orang, "pak_tani", "nama orang")
	eq(Paham.baca("kenal tante lisya ga").orang, "lisya", "nama dengan sapaan")
	eq(Paham.baca("kopdes di mana").tempat, "kopdes", "tempat")
	eq(Paham.baca("kopdes di mana").niat, "jalan", "bertanya tempat")
	eq(Paham.baca("punya cangkul ga").barang == "cangkul" or Paham.baca("punya nasi bungkus").barang != "", true, "barang")
	return true


func uji_nada() -> bool:
	for e in [["bagus", "puji"], ["tidak bagus", "kasar"], ["ga jelek kok", "puji"], ["wkwkwk", "lucu"], ["jelek banget", "kasar"], ["ini di mana?", "tanya"], ["oke", "biasa"], ["KEREN!!!", "puji"], ["norak", "kasar"]]:
		eq(Paham.nada(e[0]), e[1], e[0])
	return true
