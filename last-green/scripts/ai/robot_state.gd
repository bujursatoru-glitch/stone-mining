class_name RobotState
extends Node
## Dasar keadaan robot. Setiap keadaan (patrol, investigate, alert, chase, attack, recover, return, disabled) satu file.

var r: Robot


func enter(_arg: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func tick(_delta: float) -> void:
	pass
