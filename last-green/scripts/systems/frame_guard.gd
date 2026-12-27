class_name FrameGuard
extends Node
## Penjaga kelancaran: bila FPS rendah bertahan lama, preset grafis turun satu tingkat dan pemain diberi tahu.
## Hanya menurunkan, tidak pernah menaikkan, supaya grafik tidak bolak-balik. Bisa dimatikan di pengaturan.

const FLOOR := 26.0  ## di bawah ini permainan terasa tersendat
const PATIENCE := 8.0  ## lamanya harus tersendat terus-menerus
const GRACE := 6.0  ## jeda setelah masuk area; pemuatan bukan tanda perangkat lemah

var _slow := 0.0
var _grace := GRACE


func _ready() -> void:
	Events.level_ready.connect(func(_l: Variant) -> void: rest())
	get_window().focus_entered.connect(rest)


func rest() -> void:
	_grace = GRACE
	_slow = 0.0


func _process(delta: float) -> void:
	feed(delta, Engine.get_frames_per_second())


## Dipisah dari _process supaya bisa diuji dengan angka FPS buatan.
func feed(delta: float, fps: float) -> void:
	if not Settings.value("auto_graphics") or Settings.effects() == Settings.Graphics.LOW:
		return
	if _grace > 0.0:
		_grace -= delta
		return
	_slow = _slow + delta if fps > 0.0 and fps < FLOOR else maxf(_slow - delta * 2.0, 0.0)
	if _slow >= PATIENCE:
		rest()
		Settings.put("graphics", Settings.effects() - 1)
		Events.toast.emit(tr("ui.grafik_turun"), &"i_gir")
