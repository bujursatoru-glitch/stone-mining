class_name Cerita
extends RefCounted
## Cerita bercabang: keadaannya di `s.cerita[id]` = {st, l, h, v, pilih}.


## Cerita ini sedang berjalan.
static func cocok(s: GameState, id: String) -> bool:
	if id == "curi_tbs":
		return Kasus.aktif(s)
	return s.cerita.get(id, {}).get("st", "") == "aktif"
