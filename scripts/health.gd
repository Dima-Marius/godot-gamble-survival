class_name CombatHealth
extends Node

signal changed(current: int, maximum: int)
signal damaged(amount: int)
signal died

@export_range(1, 100000) var max_health: int = 100

var current_health: int:
	get:
		return _current_health

var _current_health: int


func _ready() -> void:
	max_health = maxi(1, max_health)
	_current_health = max_health


func is_alive() -> bool:
	return _current_health > 0


func take_damage(amount: int) -> void:
	if amount <= 0 or not is_alive():
		return

	var applied := mini(amount, _current_health)
	_current_health -= applied
	var killed := _current_health == 0
	changed.emit(_current_health, max_health)
	damaged.emit(applied)
	if killed:
		died.emit()


func heal(amount: int) -> void:
	if amount <= 0 or not is_alive():
		return

	var restored := mini(amount, max_health - _current_health)
	if restored > 0:
		_current_health += restored
		changed.emit(_current_health, max_health)
