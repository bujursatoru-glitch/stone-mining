class_name Bot
extends RefCounted
## Pemain otomatis yang memakai fungsi Sim yang sama dengan UI. Untuk menguji keseimbangan dan ketahanan.

var sim: Sim
var s: GameState
var log_: Array = []
var acts_day := 0


func _init(a: Sim) -> void:
	sim = a
	s = a.s


func play(days: int, until_end := false) -> int:
	for d in days:
		day()
		if until_end and s.quests.get("u11", {}).get("st", "") == "selesai":
			return s.day
	return s.day


func note(t: String) -> void:
	log_.append("hari %d lv %d %s: %s" % [s.day, s.level, Fmt.rp_short(s.money), t])


func day() -> void:
	acts_day = 0
	decisions()
	quests()
	invest()
	stock()
	for k in s.palms.keys():
		if s.palms[k].is_ripe():
			go(k, "panen")
	for k in s.spots.keys():
		var a := sim.suggest(k)
		if a in ["bersihkan", "tanam"]:
			if s.money > 60000 + s.palms.size() * 2000 and s.level >= 1:
				if a == "tanam" and sim.seed_in_bag() == "":
					var sd := "bibit_unggul" if s.level >= 3 and s.money > 700000 else "bibit_rakyat"
					if sim.buy(sd, 1) != "":
						continue
				if go(k, a) and a == "bersihkan":
					if sim.seed_in_bag() != "" or sim.buy("bibit_rakyat", 1) == "":
						go(k, "tanam")
	for k in s.palms.keys():
		var a := sim.suggest(k)
		if a in ["sabit", "siram", "pupuk", "semprot"]:
			go(k, a)
	for k in s.palms.keys():
		if s.palms[k].growth_stage == Palm.TUA and not s.palms[k].is_ripe() and s.energy > 30:
			go(k, "remaja")
	for i in range(3):
		if not s.forage.is_empty() and s.energy > 10:
			sim.pick_forage(int(s.forage[0].i))
		if not s.trash.is_empty() and s.energy > 10:
			sim.pick_trash(int(s.trash[0]))
	if s.level >= 2 and s.bank.size() < 12 and s.money > 150000 and s.energy > 20:
		if sim.buy("bibit_pohon", 1) == "":
			for i in 12:
				if not s.bank.has(str(i)):
					sim.plant_bank(i)
					break
	market()
	quests()
	sim.sleep()


## Pilih yang pertama bisa dibayar, di luar pilihan melanggar hukum. Kalau tidak ada, biarkan lewat tenggat.
func decisions() -> void:
	for x in s.putusan.duplicate():
		var opts: Array = Db.get_def("putusan", x.id).pilihan
		for i in opts.size():
			if float(opts[i].get("akibat", {}).get("rep", {}).get("patuh", 0)) < 0.0 or int(opts[i].get("biaya", 0)) > s.money / 3 or Putusan.block(s, opts[i]) != "":
				continue
			if sim.decide(x.id, i).ok:
				s.bump("bot_putusan")
				break


func go(k: String, a: String) -> bool:
	if acts_day > 170:
		return false
	if s.energy < sim.energy_cost(a):
		if s.money < 60000 or s.bag.count("nasi") < 1 and sim.buy("nasi", 1) != "" or not sim.eat("nasi"):
			return false
	if a == "panen" and s.bag.total_kg() > s.capacity() - 40.0:
		market()
	acts_day += 1
	return sim.act(k, a).ok


func stock() -> void:
	var rich := s.money > 250000
	if s.bag.count("pupuk") + s.bag.count("kompos") < 4 and rich:
		sim.buy("pupuk", 6)
	if s.bag.count("pestisida") < 1 and rich:
		sim.buy("pestisida", 2)
	if s.has_fac("gudang") and rich and not s.workers.is_empty():
		if s.store.count("pupuk") + s.store.count("kompos") < 20 and s.money > 1000000:
			sim.buy("pupuk", 20, true)
		if s.store.count("pestisida") < 4:
			sim.buy("pestisida", 4, true)


func market() -> void:
	var far: bool = s.flags.get("jembatan", false)
	for inv in [s.bag, s.store]:
		for i in range(inv.lots.size() - 1, -1, -1):
			var best := "joko"
			var top := 0.0
			for b in ["joko", "pabrik", "pasar"]:
				if Db.bal.pembeli[b].jauh and not far:
					continue
				var t: float = Economy.quote(s, b, inv.lots[i]).total
				if t > top:
					top = t
					best = b
			if inv == s.store and s.has_fac("pabrik_mini") and inv.lots[i].m.is_empty():
				continue
			sim.sell(inv, i, best)
	if far:
		for id in ["cpo", "kernel"]:
			Economy.sell_product(s, id, 1e9)
	for id in ["madu", "damar", "jamur"]:
		if s.bag.count(id) > 4:
			sim.sell_item(id, int(s.bag.count(id)) - 4)


func quests() -> void:
	for q in Db.quests:
		if Quests.ready_to_finish(s, q.id) and sim.finish_quest(q.id):
			note("selesai " + q.id)
		if Quests.available(s, q):
			sim.start_quest(q.id)
	for n in Db.npcs:
		if int(s.talked.get(n.id, 0)) != s.day and s.day % 3 == 0:
			sim.talk(n.id)
	if sim.award_ready():
		sim.receive_award()
		note("PENGHARGAAN")
	if s.flags.get("jembatan", false) and s.contract.is_empty() and not s.offer.is_empty():
		Business.accept_offer(s)
	if int(s.tax.tagihan) > 0:
		Economy.pay_tax(s)


func invest() -> void:
	var keep := 90000 + s.palms.size() * 4000
	for id in ["buku_usaha", "izin_usaha", "kajian_lingkungan", "izin_olah", "ispo"]:
		if s.money - int(Db.get_def("doc", id).harga) > keep and sim.request_doc(id):
			note("dokumen " + id)
	for id in ["barat", "tua", "selatan", "timur"]:
		if s.money - int(Db.get_def("plot", id).harga) > keep and sim.buy_plot(id):
			note("lahan " + id)
	for id in ["sepeda", "motor", "pickup", "truk"]:
		if s.money - int(Db.get_def("vehicle", id).harga) > keep * (1 if id == "sepeda" else 3) and not s.vehicles.has(id) and Business.buy_vehicle(s, id) == "":
			sim.set_vehicle(id)
			note("kendaraan " + id)
	if s.active_vehicle != "":
		if sim.drive(12 * 700, "t") or s.vehicles[s.active_vehicle].kondisi < 45.0:
			if sim.fix_vehicle(s.active_vehicle, "bengkel") == "":
				s.bump("bot_servis")
		if s.vehicles[s.active_vehicle].bbm < 6 and Db.get_def("vehicle", s.active_vehicle).tangki > 0:
			if sim.buy("bbm", 1) == "":
				sim.refuel()
	for id in ["gudang", "kantor", "timbang", "mess", "pabrik_mini", "garasi", "distribusi", "rumah"]:
		if Business.fac_block(s, id) == "" and s.money - Business.fac_price(s, id) > keep * 2 and sim.build(id):
			note("bangun %s tingkat %d" % [id, int(s.fac(id).lv) + 1])
	for t in Db.tools:
		if sim.upgrade_block(t) == "" and s.money > keep + int(Db.tools[t].tingkat[int(s.tools[t]) + 1].harga) * 2:
			sim.upgrade_tool(t)
	var cost := 0
	for w in s.workers:
		cost += int(w.gaji)
	if s.has_fac("gudang") and s.workers.size() < Business.worker_limit(s) and s.money > 400000 + cost * 6:
		for i in s.candidates.size():
			var r: String = s.candidates[i].peran
			var have: int = s.workers.filter(func(w): return w.peran == r).size()
			if have < {"kebun": 3, "panen": 3}.get(r, 1):
				if Business.hire(s, i) == "":
					note("rekrut " + r)
					break
	for id in s.facilities.keys():
		if s.fac(id).kondisi < 45.0:
			Business.repair(s, id)
