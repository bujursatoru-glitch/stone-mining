class_name SkillTree
extends RefCounted
## Pohon keahlian: enam cabang, tiga tingkat. Tingkat berikutnya terbuka setelah tingkat sebelumnya dimiliki.
## Angka efeknya dibaca lewat Game.skill(id); nama dan penjelasan ada di localization (keahlian.<id>, keahlian.<id>.info).

const BRANCHES := {
	"penyintas": ["perut_baja", "tangan_cermat", "paru_kuat"],
	"tempur": ["ayunan_mantap", "langkah_balas", "penghancur"],
	"teknisi": ["hemat_suku", "rangkai_ganda", "arus_balik"],
	"pengintai": ["langkah_ringan", "mata_tajam", "napas_panjang"],
	"abyss": ["inang", "cakar_dalam", "jangkar"],
	"tekad": ["keras_kepala", "bangkit_lagi", "demi_mereka"],
}
const ICONS := {"penyintas": &"i_makan", "tempur": &"i_petir", "teknisi": &"i_rakit", "pengintai": &"i_peta", "abyss": &"i_abyss", "tekad": &"i_hati"}


static func cost(level: int) -> int:
	return 90 + 35 * level


static func can_learn(id: String) -> bool:
	if Game.skills.has(id) or Game.points <= 0:
		return false
	for b: String in BRANCHES:
		var i: int = (BRANCHES[b] as Array).find(id)
		if i >= 0:
			return i == 0 or Game.skills.has(BRANCHES[b][i - 1])
	return false


static func learn(id: String) -> bool:
	if not can_learn(id):
		return false
	Game.points -= 1
	Game.skills[id] = true
	Game.set_flag(&"punya_keahlian")
	Events.stats_changed.emit()
	return true
