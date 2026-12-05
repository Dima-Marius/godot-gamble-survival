class_name SurvivalHero
extends MeshInstance3D

signal attacked(target_position: Vector3)

@export_range(0.1, 20.0) var move_speed: float = 5.0
@export_range(1, 1000) var attack_damage: int = 36
@export_range(0.1, 10.0) var attack_range: float = 2.65
@export_range(0.1, 10.0) var attack_interval: float = 0.48

@onready var health: CombatHealth = $Health
@onready var _destination: Vector3 = global_position

var _target: SurvivalEnemy
var _attack_cooldown := 0.0


func command_move(destination: Vector3) -> void:
	_target = null
	_destination = Vector3(destination.x, global_position.y, destination.z)


func command_attack(target: SurvivalEnemy) -> void:
	_destination = global_position
	_target = target


func step(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if not is_instance_valid(_target) or not _target.health.is_alive():
		_target = null
		global_position = global_position.move_toward(_destination, move_speed * delta)
		return

	_destination = global_position
	var offset := (_target.global_position - global_position).slide(Vector3.UP)
	var distance := offset.length()
	if distance > attack_range + 0.00001:
		global_position += offset.normalized() * minf(move_speed * delta, distance - attack_range)
	elif _attack_cooldown <= 0.00001:
		_attack_cooldown = maxf(0.1, attack_interval)
		attacked.emit(_target.global_position)
		_target.health.take_damage(attack_damage)
