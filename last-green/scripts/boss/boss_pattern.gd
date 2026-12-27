class_name BossPattern
extends Node
## Satu pola serangan bos. tick() mengembalikan true ketika pola selesai.

var b: Boss
var arg: Dictionary = {}


func enter() -> void:
	pass


func exit() -> void:
	b.hitbox.deactivate()


func tick(_t: float, _delta: float) -> bool:
	return true
