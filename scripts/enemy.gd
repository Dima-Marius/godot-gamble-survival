class_name SurvivalEnemy
extends MeshInstance3D

const BASE_REACH := 2.4
const HERO_REACH := 1.35

var archetype: EnemyArchetype
@onready var health: CombatHealth = $Health
@onready var _pick_shape: CollisionShape3D = $PickArea/CollisionShape3D

var _attack_cooldown := 0.0


func _ready() -> void:
	var body := CapsuleMesh.new()
	body.radius = archetype.body_radius
	body.height = maxf(archetype.body_height, body.radius * 2.0)
	mesh = body

	var material := StandardMaterial3D.new()
	material.albedo_color = archetype.body_color
	material.roughness = 0.9
	material_override = material

	var shape := CapsuleShape3D.new()
	shape.radius = body.radius
	shape.height = body.height
	_pick_shape.shape = shape


func configure(definition: EnemyArchetype) -> void:
	archetype = definition
	var health_component: CombatHealth = $Health
	health_component.max_health = archetype.max_health


func step(
	delta: float, base_position: Vector3, base_health: CombatHealth, hero: SurvivalHero, peers: Array[Node]
) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	var to_base := (base_position - global_position).slide(Vector3.UP)
	var distance_to_base := to_base.length()
	if distance_to_base <= BASE_REACH + 0.00001:
		# Give new arrivals room along the fortress perimeter while attacks continue.
		var heading := to_base.normalized()
		if heading.is_zero_approx():
			heading = Vector3.LEFT
		var tangent := Vector3(-heading.z, 0.0, heading.x)
		var steer := _separation_along(tangent, peers)
		var radial := -heading * BASE_REACH + tangent * steer * archetype.move_speed * delta
		global_position = Vector3(base_position.x, global_position.y, base_position.z) + radial.normalized() * BASE_REACH
		_attack(base_health)
	elif global_position.slide(Vector3.UP).distance_to(hero.global_position.slide(Vector3.UP)) <= HERO_REACH:
		_attack(hero.health)
	else:
		var heading := to_base / distance_to_base
		# Steer sideways around nearby peers while retaining forward movement.
		var sideways := Vector3(-heading.z, 0.0, heading.x)
		var steer := _separation_along(sideways, peers)
		var stride := minf(archetype.move_speed * delta, distance_to_base - BASE_REACH)
		global_position += (heading + sideways * steer) * stride


func _separation_along(axis: Vector3, peers: Array[Node]) -> float:
	var steer := 0.0
	for node in peers:
		var peer := node as SurvivalEnemy
		if peer == self or not peer.health.is_alive():
			continue

		var offset := (global_position - peer.global_position).slide(Vector3.UP)
		var spacing := archetype.body_radius + peer.archetype.body_radius + 0.35
		if offset.length_squared() >= spacing * spacing:
			continue

		var side := offset.dot(axis)
		if absf(side) < 0.01:
			side = -1.0 if get_index() < peer.get_index() else 1.0
		steer += signf(side) * (1.0 - offset.length() / spacing)

	return clampf(steer, -1.0, 1.0)


func _attack(target: CombatHealth) -> void:
	if _attack_cooldown <= 0.00001:
		_attack_cooldown = maxf(0.1, archetype.attack_interval)
		target.take_damage(archetype.attack_damage)
