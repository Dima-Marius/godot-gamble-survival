class_name SurvivalEnemy
extends MeshInstance3D

signal telegraphed(point: Vector3, radius: float, delay: float)
signal fired(point: Vector3)

const BASE_REACH := 2.4
const HERO_REACH := 1.35

var archetype: EnemyArchetype
@onready var health: CombatHealth = $Health
@onready var _pick_shape: CollisionShape3D = $PickArea/CollisionShape3D

var _attack_cooldown := 0.0
var navigation: DefenseGrid
var roaming := false
var patrol_anchor := Vector3.ZERO
var _windup := 0.0
var _danger := Vector3.ZERO
var fortune_speed := 1.0
var fortune_attack_speed := 1.0
var _route := DefenseGrid.Route.new()
var _slow_strength := 0.0
var _slow_left := 0.0


func apply_slow(strength: float, duration: float) -> void:
	if duration <= 0.0 or strength <= 0.0 or not health.is_alive():
		return
	_slow_strength = maxf(_slow_strength, clampf(strength, 0.0, 0.8))
	_slow_left = maxf(_slow_left, duration)


func current_speed() -> float:
	return archetype.move_speed * fortune_speed * (1.0 - _slow_strength)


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
	_slow_left = maxf(0.0, _slow_left - delta)
	if _slow_left == 0.0:
		_slow_strength = 0.0
	var to_base := (base_position - global_position).slide(Vector3.UP)
	var distance_to_base := to_base.length()
	if roaming:
		_step_patrol(delta, hero)
		return
	if _windup > 0.0:
		_windup = maxf(0.0, _windup - delta)
		if _windup == 0.0:
			var pulse := archetype.attack_profile == "mage_boss"
			var radius := 4.0 if pulse else 2.75
			telegraphed.emit(_danger, radius, 0.0)
			if (hero.global_position - _danger).slide(Vector3.UP).length() <= radius:
				hero.health.take_damage(archetype.attack_damage, self, CombatHealth.DamageKind.MAGICAL if pulse else CombatHealth.DamageKind.PHYSICAL)
			if (base_position - _danger).slide(Vector3.UP).length() <= radius:
				base_health.take_damage(archetype.attack_damage, self, CombatHealth.DamageKind.MAGICAL if pulse else CombatHealth.DamageKind.PHYSICAL)
		return
	if archetype.attack_profile != "melee" and distance_to_base <= archetype.attack_reach and _clear_to(base_position):
		if archetype.attack_profile.ends_with("_boss"):
			if _attack_cooldown <= 0.00001:
				var pulse := archetype.attack_profile == "mage_boss"
				_danger = base_position if pulse else hero.global_position
				_windup = 1.15 if pulse else 0.8
				_attack_cooldown = archetype.attack_interval + _windup
				telegraphed.emit(_danger, 4.0 if pulse else 2.75, _windup)
				if not pulse:
					base_health.take_damage(8, self)
		else:
			_attack(base_health)
		return
	if distance_to_base <= BASE_REACH + 0.00001 and _clear_to(base_position):
		# Give new arrivals room along the fortress perimeter while attacks continue.
		var heading := to_base.normalized()
		if heading.is_zero_approx():
			heading = Vector3.LEFT
		var tangent := Vector3(-heading.z, 0.0, heading.x)
		var steer := _separation_along(tangent, peers)
		var radial := -heading * BASE_REACH + tangent * steer * current_speed() * delta
		var next := Vector3(base_position.x, global_position.y, base_position.z) + radial.normalized() * BASE_REACH
		if _clear_to(next):
			global_position = next
		_attack(base_health)
	elif global_position.slide(Vector3.UP).distance_to(hero.global_position.slide(Vector3.UP)) <= HERO_REACH and _clear_to(hero.global_position):
		_attack(hero.health)
	elif navigation != null and navigation.has_buildings():
		_step_route(delta, base_position, peers)
	else:
		var heading := to_base / distance_to_base
		# Steer sideways around nearby peers while retaining forward movement.
		var sideways := Vector3(-heading.z, 0.0, heading.x)
		var steer := _separation_along(sideways, peers)
		var stride := minf(current_speed() * delta, distance_to_base - BASE_REACH)
		global_position += (heading + sideways * steer) * stride


func _step_route(delta: float, base_position: Vector3, peers: Array[Node]) -> void:
	var next := navigation.waypoint(global_position, base_position, _route, true)
	var blocker := navigation.building_at(next)
	if blocker != null and blocker.distance_to_footprint(global_position) <= 0.79:
		_attack(blocker.health)
		return

	var offset := (next - global_position).slide(Vector3.UP)
	var stride := minf(current_speed() * delta, offset.length())
	var heading := offset.normalized()
	var forward := global_position + heading * stride
	var sideways := Vector3(-heading.z, 0.0, heading.x)
	var separated := forward + sideways * _separation_along(sideways, peers) * stride * 0.35
	if _clear_to(separated):
		global_position = separated
	elif _clear_to(forward):
		global_position = forward


func _clear_to(point: Vector3) -> bool:
	return navigation == null or navigation.clear_line(global_position, point)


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
		_attack_cooldown = maxf(0.1, archetype.attack_interval / maxf(0.05, fortune_attack_speed))
		if archetype.attack_profile in ["ranged", "mage", "siege"]:
			fired.emit((target.get_parent() as Node3D).global_position)
		target.take_damage(archetype.attack_damage, self, CombatHealth.DamageKind.MAGICAL if archetype.attack_profile == "mage" else CombatHealth.DamageKind.PHYSICAL)


func _step_patrol(delta: float, hero: SurvivalHero) -> void:
	var near_camp := (hero.global_position - patrol_anchor).slide(Vector3.UP).length() < 7.5
	var target := hero.global_position if near_camp else patrol_anchor
	var distance := (target - global_position).slide(Vector3.UP).length()
	if near_camp and distance <= HERO_REACH and _clear_to(target):
		_attack(hero.health)
	elif distance > 0.4:
		var next := global_position.move_toward(Vector3(target.x, global_position.y, target.z), current_speed() * delta)
		if _clear_to(next):
			global_position = next
