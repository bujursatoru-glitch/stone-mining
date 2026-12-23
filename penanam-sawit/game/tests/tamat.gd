extends Node
## Bot bermain sampai tamat untuk beberapa benih acak. Mencetak tonggak supaya keseimbangan bisa dibaca.


func _ready() -> void:
	get_tree().root.set_meta("tes", true)
	var bad := 0
	var args := OS.get_cmdline_user_args()
	for sd in ([int(args[0])] if not args.is_empty() else [1, 2, 3, 4, 5]):
		var sim := Sim.new_game("Bot", "Kebun Bot", sd)
		var bot := Bot.new(sim)
		var days := bot.play(400, true)
		var done: bool = sim.s.quests.get("u11", {}).get("st", "") == "selesai"
		if args.has("rinci") or not done:
			print("\n".join(bot.log_))
		print("benih %d: %s hari %d, level %d, %s, dex %d, lestari %d, reputasi %d, pohon %d, pencapaian %d, keputusan %d, karier %d, servis %d" % [sd, "tamat" if done else "BELUM", days, sim.s.level, Fmt.rp(sim.s.money), sim.s.dex_count(), sim.s.lestari, sim.s.reputation, sim.s.palms.size(), sim.s.achievements.size(), int(sim.s.stats.get("bot_putusan", 0)), sim.s.karier, int(sim.s.stats.get("bot_servis", 0))])
		if not done:
			bad += 1
			for q in sim.s.quests:
				if sim.s.quests[q].st == "aktif":
					var parts := []
					for i in Db.get_def("quest", q).langkah.size():
						parts.append("%s" % [Quests.progress(sim.s, q, i)])
					print("  tertahan ", q, " ", parts)
	get_tree().quit(1 if bad > 0 else 0)
