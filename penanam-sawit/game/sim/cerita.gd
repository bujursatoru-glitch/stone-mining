class_name Cerita
extends RefCounted
## Cerita bercabang: keadaannya di `s.cerita[id]` = {st, l, h, v, pilih}.


## Cerita ini sedang berjalan.
static func cocok(s: GameState, id: String) -> bool:
	return s.cerita.get(id, {}).get("st", "") == "aktif"
