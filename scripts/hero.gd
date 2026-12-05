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
var navigation: DefenseGrid
var attack_resolver: Callable
var effective_speed := 0.0
var effective_damage := 0
var effective_interval := 0.0
var _route := DefenseGrid.Route.new()


func command_move(destination: Vector3) -> void:
	_target = null
	_route.revision = -1
	_destination = Vector3(destination.x, global_position.y, destination.z)


func command_attack(target: SurvivalEnemy) -> void:
	_destination = global_position
	if _target != target:
		_route.revision = -1
	_target = target


func step(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if not is_instance_valid(_target) or not _target.health.is_alive():
		_target = null
		_move_to(_destination, (effective_speed if effective_speed > 0 else move_speed) * delta)
		return

	_destination = global_position
	var offset := (_target.global_position - global_position).slide(Vector3.UP)
	var distance := offset.length()
	if navigation != null and not navigation.clear_line(global_position, _target.global_position):
		_move_to(_target.global_position, (effective_speed if effective_speed > 0 else move_speed) * delta)
	elif distance > attack_range + 0.00001:
		_move_to(global_position + offset.normalized() * (distance - attack_range),
			(effective_speed if effective_speed > 0 else move_speed) * delta)
	elif _attack_cooldown <= 0.00001:
		_attack_cooldown = maxf(0.1, effective_interval if effective_interval > 0 else attack_interval)
		attacked.emit(_target.global_position)
		var damage := effective_damage if effective_damage > 0 else attack_damage
		if attack_resolver.is_valid():
			attack_resolver.call(_target, damage)
		else:
			_target.health.take_damage(damage, self)


func _move_to(destination: Vector3, stride: float) -> void:
	destination.y = global_position.y
	var waypoint := destination
	if navigation != null and not navigation.clear_line(global_position, destination):
		waypoint = navigation.waypoint(global_position, destination, _route)
	else:
		_route.revision = -1
	var next := global_position.move_toward(waypoint, stride)
	if navigation == null or navigation.clear_line(global_position, next):
		global_position = next
