class_name CombatHealth
extends Node

signal changed(current: int, maximum: int)
signal damaged(amount: int)
signal died

enum DamageKind { PHYSICAL, MAGICAL }

@export_range(1, 100000) var max_health: int = 100

var current_health: int:
	get:
		return _current_health

var _current_health: int
var last_attacker_id := 0
var last_damage_kind := DamageKind.PHYSICAL
var damage_received := 1.0
var armor := 0.0
var shielding := 0
var _shield_left := 0.0


func _ready() -> void:
	max_health = maxi(1, max_health)
	_current_health = max_health


func is_alive() -> bool:
	return _current_health > 0


func take_damage(amount: int, attacker: Node3D = null, kind := DamageKind.PHYSICAL) -> void:
	if amount <= 0 or not is_alive():
		return

	var mitigation := 100.0 / (100.0 + maxf(0.0, armor)) if kind == DamageKind.PHYSICAL else 1.0
	var incoming := maxi(1, roundi(amount * damage_received * mitigation))
	var absorbed := mini(incoming, shielding)
	shielding -= absorbed
	var applied := mini(incoming - absorbed, _current_health)
	if applied == 0:
		return
	last_attacker_id = attacker.get_instance_id() if attacker != null else 0
	last_damage_kind = kind
	_current_health -= applied
	var killed := _current_health == 0
	changed.emit(_current_health, max_health)
	damaged.emit(applied)
	if killed:
		died.emit()


func grant_shield(amount: int, duration: float) -> void:
	shielding = maxi(shielding, amount)
	_shield_left = maxf(_shield_left, duration)


func tick_shield(delta: float) -> void:
	_shield_left = maxf(0.0, _shield_left - delta)
	if _shield_left == 0.0:
		shielding = 0


func spend_health(amount: int) -> void:
	if amount > 0 and _current_health > amount:
		_current_health -= amount
		changed.emit(_current_health, max_health)


func heal(amount: int) -> void:
	if amount <= 0 or not is_alive():
		return

	var restored := mini(amount, max_health - _current_health)
	if restored > 0:
		_current_health += restored
		changed.emit(_current_health, max_health)


func increase_maximum(amount: int) -> void:
	if amount <= 0 or not is_alive():
		return
	set_maximum(max_health + amount)


func set_maximum(value: int) -> void:
	value = maxi(1, value)
	if value == max_health or not is_alive():
		return
	var added := value - max_health
	max_health = value
	_current_health = clampi(_current_health + maxi(0, added), 1, max_health)
	changed.emit(_current_health, max_health)
