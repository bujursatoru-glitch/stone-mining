class_name Kemudi
extends RefCounted
## Gerak kendaraan: gas, rem, belok menurut laju, mundur, dan tergelincir di permukaan licin.
## Murni hitungan supaya bisa diuji tanpa layar.

var sudut := 0.0                  ## arah moncong, 0 = kanan
var laju := 0.0                   ## px/detik, negatif = mundur
var vel := Vector2.ZERO           ## kecepatan sebenarnya, bisa tertinggal dari moncong saat licin


func arah16() -> int:
	return posmod(int(round((PI * 0.5 - sudut) / (PI / 8.0))), 16)


static func dari16(a: int) -> float:
	return PI * 0.5 - a * PI / 8.0


func stop() -> void:
	laju = 0.0
	vel = Vector2.ZERO


## Kembali perpindahan untuk frame ini. `cengkeram` 1 = aspal kering, 0.2 = lumpur basah.
func tick(delta: float, wish: Vector2, top: float, def: Dictionary, cengkeram: float) -> Vector2:
	var gas := minf(1.0, wish.length())
	if gas > 0.12:
		var beda := angle_difference(sudut, wish.angle())
		var mundur := absf(beda) > 2.35 and laju < 46.0
		var goal := top * gas
		if mundur:
			goal = -minf(62.0, top * 0.35) * gas
		else:
			goal *= clampf(1.18 - absf(beda) * 0.42, 0.34, 1.0)     # pelan dulu di tikungan tajam
		var acc: float = top * float(def.gigit) * (0.55 + 0.45 * cengkeram)
		if absf(goal) < absf(laju) or signf(goal) != signf(laju) and absf(laju) > 4.0:
			acc = def.rem * (0.35 + 0.65 * cengkeram)
		laju = move_toward(laju, goal, acc * delta)
		# belok: sebanding laju saat pelan, dibatasi jari-jari putar saat cepat
		var belok: float = minf(def.belok, maxf(absf(laju), 34.0) / float(def.putar)) * (0.6 + 0.4 * cengkeram)
		sudut = rotate_toward(sudut, wish.angle(), belok * delta)
	else:
		laju = move_toward(laju, 0.0, def.rem * (0.30 + 0.35 * cengkeram) * delta)
	var ideal := Vector2.from_angle(sudut) * laju
	vel = vel.lerp(ideal, 1.0 - exp(-delta * lerpf(2.2, 22.0, cengkeram)))
	if gas <= 0.12 and absf(laju) < 2.0 and vel.length() < 4.0:
		vel = Vector2.ZERO
	return vel * delta


## Menabrak sesuatu: laju dipotong sesuai seberapa banyak gerak yang tertahan. Kembali kekuatan benturan 0..1.
func benturan(wanted: Vector2, moved: Vector2) -> float:
	var w := wanted.length()
	if w < 0.05:
		return 0.0
	var lost := clampf(1.0 - moved.length() / w, 0.0, 1.0)
	if lost < 0.3:
		return 0.0
	var hit := absf(laju) / 300.0 * lost
	laju *= 1.0 - 0.85 * lost
	vel *= 1.0 - 0.85 * lost
	return hit
