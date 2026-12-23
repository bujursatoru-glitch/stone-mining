class_name Kejadian
extends RefCounted
## Kejadian di dunia: kebakaran, banjir, kecelakaan, dan sebagainya. Keadaannya di `s.kejadian`.


## Ada kejadian jenis ini yang belum pulih.
static func ada(s: GameState, jenis: String) -> bool:
	return s.kejadian.any(func(k): return k.jenis == jenis)
