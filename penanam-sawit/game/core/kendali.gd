class_name Kendali
extends RefCounted
## Lapisan masukan. Keyboard, gamepad, dan joystick layar menghasilkan niat yang sama.

static var stick := Vector2.ZERO      ## diisi joystick layar


static func move() -> Vector2:
	var v := Input.get_vector("kiri", "kanan", "atas", "bawah")
	v += Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)) if not Input.get_connected_joypads().is_empty() else Vector2.ZERO
	v += stick
	return v.limit_length(1.0) if v.length() > 0.18 else Vector2.ZERO


static func run() -> bool:
	return Input.is_action_pressed("lari") or stick.length() > 0.86
