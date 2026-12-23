class_name Bantu
extends RefCounted
## Keadaan siap pakai untuk uji dan tangkapan layar.


## Kasus tandan yang hilang di petak pemula, sampai `tahap`: hilang, selidik, lengkap (semua bukti dan saksi), salah, periksa, polisi, atau putusan.
static func kasus(sim: Sim, tahap: String, petak := "pemula") -> void:
	var s := sim.s
	s.kasus = {}
	s.tugas = {}
	if not s.parcels.has(petak):
		s.parcels.append(petak)
	matang(sim, petak)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	Kasus.mulai(sim, petak, rng)
	if tahap == "hilang":
		return
	Kasus.lapor(sim)
	if tahap in ["lengkap", "salah", "periksa", "putusan"]:
		for i in 3: Kasus.periksa(sim, i)
		for x in s.kasus.saksi: Kasus.dengar(sim, x.id)
	match tahap:
		"salah": Kasus.tuduh(sim, (int(s.kasus.pelaku) + 1) % 4)
		"periksa", "putusan": Kasus.tuduh(sim, int(s.kasus.pelaku))
		"polisi": Kasus.serahkan(sim)
	if tahap == "putusan":
		s.kasus.tahap = "putusan"
		s.kasus.sampai = s.day + 6


## Semua titik di petak ini berisi pohon produktif bertandan matang biasa.
static func matang(sim: Sim, petak: String) -> void:
	var s := sim.s
	for i in Db.get_def("petak", petak).titik.size():
		var k := "%s:%d" % [petak, i]
		if not s.palms.has(k):
			var p := Palm.new()
			p.unique_id = s.next_palm_id
			s.next_palm_id += 1
			p.parcel = petak
			p.spot = i
			s.palms[k] = p
			s.spots[k] = 2
		var x: Palm = s.palms[k]
		x.growth_stage = Palm.PRODUKTIF
		x.fruit = 1.0
		x.mutation_ids = []


## Barang yang tercecer di `di` milik `siapa`.
static func temuan(sim: Sim, jenis: String, di: String, siapa: String, bawa := false) -> void:
	var c := Tempat.titik(di)
	sim.s.lapor["temuan"] = {"jenis": jenis, "di": di, "at": [c.x + 46.0, c.y + 10.0], "hari": sim.s.day, "siapa": siapa, "bawa": bawa}
