extends Node
## Papan sinyal global. Sistem saling bicara lewat sini, bukan lewat referensi langsung.

@warning_ignore_start("unused_signal")
signal player_spawned(player: Player)
signal player_died
signal stats_changed
signal inventory_changed
signal item_gained(id: StringName, amount: int)
signal quest_started(id: StringName)
signal quest_advanced(id: StringName)
signal quest_completed(id: StringName)
signal quest_lost(id: StringName)
signal flag_changed(flag: StringName, value: Variant)
signal toast(text: String, icon: StringName)
signal interact_target_changed(target: Interactable)
## Suara di dunia yang bisa didengar robot. kind: "langkah", "pukul", "umpan", "ledakan", "alarm"
signal noise(at: Vector2, radius: float, kind: StringName)
signal robot_alerted(robot: Node2D)
signal robot_destroyed(kind: StringName, at: Vector2)
signal threat_changed(level: float)
signal shake(strength: float)
signal flash(color: Color)
signal abyss_stage(now: int, before: int)  ## tahap Instability berubah
signal abyss_changed(on: bool)  ## Sam berubah wujud
signal abyss_challenge(action: String, time: float)  ## ABYSS mencoba mengambil alih; "" = selesai
signal darken(amount: float, time: float)  ## layar menggelap (Blackout)
signal boss_started(boss: Node2D)
signal boss_health(ratio: float, phase: int)
signal boss_ended(victory: bool)
signal boss_switch  ## saklar arena bos dinyalakan
signal dialogue_started
signal dialogue_finished(id: StringName)
signal level_ready(level: Level)
signal settings_changed
signal open_screen(screen: StringName, arg: Variant)
@warning_ignore_restore("unused_signal")
