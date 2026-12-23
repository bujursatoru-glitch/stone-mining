class_name Palm
extends RefCounted
## Satu pohon sawit. Nama medan mengikuti PRD 6.1.

enum { BIBIT, KECAMBAH, MUDA, BERKEMBANG, DEWASA, PRODUKTIF, TUA, PEREMAJAAN }

const FIELDS := ["unique_id", "seed_type", "growth_stage", "stage_hours", "age", "health", "fertility", "water", "weeds", "pests",
	"fruit_quality", "mutation_ids", "rolled", "fruit", "ripe_hours", "harvest_history", "harvest_count", "productivity", "heritage", "parcel", "spot"]

var unique_id := 0
var parcel := ""
var spot := 0
var seed_type := "rakyat"
var growth_stage := BIBIT
var stage_hours := 0.0
var age := 0                       ## jam permainan sejak ditanam
var health := 100.0
var fertility := 60.0
var water := 70.0
var weeds := 0.0
var pests := 0.0
var fruit_quality := 70.0          ## rata-rata perawatan selama siklus buah, 0..100
var mutation_ids: Array = []
var rolled := false                ## undian mutasi sudah dilakukan untuk siklus buah ini
var fruit := 0.0                   ## 0..1, 1 = matang
var ripe_hours := 0.0
var harvest_history: Array = []    ## 8 panen terakhir: {d, kg, m, q}
var harvest_count := 0
var productivity := 1.0
var heritage := false              ## hasil peremajaan sawit tua


func key() -> String:
	return "%s:%d" % [parcel, spot]


func is_ripe() -> bool:
	return bears() and fruit >= 1.0


func bears() -> bool:
	return growth_stage >= DEWASA and growth_stage <= TUA


func to_dict() -> Dictionary:
	var d := {}
	for f in FIELDS:
		var v: Variant = get(f)
		d[f] = snappedf(v, 0.001) if v is float else (v.duplicate(true) if v is Array else v)
	return d


static func from_dict(d: Dictionary) -> Palm:
	var p := Palm.new()
	for f in FIELDS:
		if not d.has(f):
			continue
		match typeof(p.get(f)):
			TYPE_INT: p.set(f, int(d[f]))
			TYPE_FLOAT: p.set(f, float(d[f]))
			TYPE_BOOL: p.set(f, bool(d[f]))
			TYPE_STRING: p.set(f, str(d[f]))
			TYPE_ARRAY: p.set(f, (d[f] as Array).duplicate(true) if d[f] is Array else [])
	return p
