class_name DefenseBuilding
extends MeshInstance3D

signal shot(origin: Vector3, destination: Vector3, kind: BuildingDefinition.Kind, color: Color)

const MAX_LEVEL := 3

@onready var health: CombatHealth = $Health

var definition: BuildingDefinition
var footprint: Rect2i
var level := 1
var invested_gold := 0
var fortune: FortuneRun
var dormant := false
var betrayal_marked := false
var _betrayal_label: Label3D
var _cooldown := 0.0


func configure(data: BuildingDefinition, area: Rect2i, price := -1) -> void:
	definition = data
	footprint = area
	invested_gold = data.cost if price < 0 else price
	var pool: CombatHealth = $Health
	pool.max_health = data.max_health


func _ready() -> void:
	var size := Vector2(footprint.size) * DefenseGrid.CELL_SIZE
	var picker := Area3D.new()
	picker.collision_layer = 4
	picker.collision_mask = 0
	picker.monitoring = false
	picker.monitorable = false
	var collider := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(size.x, 1.8 if definition.kind == BuildingDefinition.Kind.WALL else 3.2, size.y)
	collider.shape = bounds
	collider.position.y = bounds.size.y * 0.5
	picker.add_child(collider)
	add_child(picker)
	var footing := BoxMesh.new()
	footing.size = Vector3(size.x * 0.94, 0.84, size.y * 0.94)
	mesh = footing
	material_override = _material(Color("#555b57"))
	if definition.kind == BuildingDefinition.Kind.WALL:
		_box(Vector3(size.x * 0.90, 1.15, size.y * 0.80), Vector3(0, 0.96, 0), Color("#75756a"))
		for i in 3:
			_box(Vector3(size.x * 0.20, 0.42, size.y * 0.63), Vector3((i - 1) * size.x * 0.31, 1.66, 0), Color("#969281"))
		return

	var body := CylinderMesh.new()
	body.radial_segments = 8
	body.bottom_radius = minf(0.82, size.y * 0.44)
	body.top_radius = body.bottom_radius * 0.77
	body.height = 1.75
	_part(body, Vector3(0, 1.23, 0), Color("#7d7768"))
	_box(Vector3(1.48, 0.26, 1.48), Vector3(0, 2.14, 0), Color("#494039"))
	match definition.kind:
		BuildingDefinition.Kind.ARROW:
			_box(Vector3(1.14, 0.21, 0.24), Vector3(0, 2.51, 0), definition.accent)
			_box(Vector3(0.22, 0.30, 1.25), Vector3(0, 2.54, 0), Color("#44332a"))
		BuildingDefinition.Kind.CANNON:
			var barrel := CylinderMesh.new()
			barrel.height = 1.25
			barrel.bottom_radius = 0.31
			barrel.top_radius = 0.27
			barrel.radial_segments = 10
			_part(barrel, Vector3(0.1, 2.55, 0), definition.accent).rotation_degrees.z = -67.0
		_:
			var crystal := PrismMesh.new()
			crystal.size = Vector3(0.68, 0.95 if definition.kind == BuildingDefinition.Kind.ARCANE else 0.68, 0.66)
			_part(crystal, Vector3(0, 2.67, 0), definition.accent).rotation_degrees.y = 35.0
			for i in [-1, 1]:
				_box(Vector3(0.22, 0.47, 0.22), Vector3(i * 0.59, 2.45, i * 0.42), definition.accent)


func can_upgrade() -> bool:
	return definition.damage > 0 and level < MAX_LEVEL


func set_betrayal(marked: bool, disabled := false) -> void:
	betrayal_marked = marked
	dormant = marked and disabled
	if not marked:
		if is_instance_valid(_betrayal_label):
			_betrayal_label.hide()
		return
	if not is_instance_valid(_betrayal_label):
		_betrayal_label = Label3D.new()
		_betrayal_label.position.y = 3.65
		_betrayal_label.font_size = 27
		_betrayal_label.pixel_size = 0.012
		_betrayal_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_betrayal_label.modulate = Color("#ffc0a6")
		add_child(_betrayal_label)
	_betrayal_label.text = "Dormant" if dormant else "Marked"
	_betrayal_label.show()


func upgrade_cost() -> int:
	var base_cost := ceili(definition.cost * (0.55 + 0.25 * level))
	return ceili(fortune.value("upgrade_cost", base_cost)) if fortune != null else base_cost


func upgrade() -> void:
	invested_gold += upgrade_cost()
	level += 1
	health.increase_maximum(maxi(1, roundi(definition.max_health * 0.24)))


func damage() -> int:
	var base_damage := definition.damage * (1.0 + 0.34 * (level - 1))
	return roundi(fortune.value("tower_damage", base_damage)) if fortune != null else roundi(base_damage)


func reach() -> float:
	return definition.attack_range + 0.6 * (level - 1)


func attack_interval() -> float:
	var interval := definition.interval * pow(0.88, level - 1)
	var rate := fortune.value("tower_attack_speed", 1.0) if fortune != null else 1.0
	return maxf(0.1, interval / maxf(0.05, rate))


func distance_to_footprint(point: Vector3) -> float:
	var start := Vector2(footprint.position) * DefenseGrid.CELL_SIZE
	var ending := Vector2(footprint.end) * DefenseGrid.CELL_SIZE
	var planar := Vector2(point.x, point.z)
	return planar.distance_to(planar.clamp(start, ending))


func step(delta: float, enemies: Array[Node]) -> void:
	if definition.damage <= 0 or dormant or not health.is_alive():
		return
	_cooldown -= delta
	if _cooldown > 0.00001:
		return

	var hit: Array[SurvivalEnemy] = []
	var target := _nearest(global_position, reach(), enemies, hit)
	if target == null:
		_cooldown = 0.18
		return

	_cooldown = attack_interval()
	var origin := global_position + Vector3.UP * 2.55
	var impact := target.global_position
	if definition.kind == BuildingDefinition.Kind.FROST:
		target.apply_slow(definition.slow_strength, definition.slow_duration)
	_strike(origin, target, damage())
	match definition.kind:
		BuildingDefinition.Kind.CANNON:
			for node in enemies:
				var enemy := node as SurvivalEnemy
				if enemy != target and enemy.health.is_alive() and _distance_squared(impact, enemy.global_position) <= pow(definition.splash_radius, 2):
					enemy.health.take_damage(damage(), self)
		BuildingDefinition.Kind.ARCANE:
			hit.append(target)
			for i in definition.chain_targets:
				var next := _nearest(impact, definition.chain_range, enemies, hit)
				if next == null:
					break
				hit.append(next)
				_strike(impact, next, maxi(1, roundi(damage() * pow(0.72, i + 1))))
				impact = next.global_position


func _nearest(origin: Vector3, radius: float, enemies: Array[Node], excluded: Array[SurvivalEnemy]) -> SurvivalEnemy:
	var nearest: SurvivalEnemy
	var best := radius * radius
	for node in enemies:
		var candidate := node as SurvivalEnemy
		if not candidate.health.is_alive() or candidate in excluded:
			continue
		var distance := _distance_squared(origin, candidate.global_position)
		if distance <= best and (nearest == null or distance < best):
			nearest = candidate
			best = distance
	return nearest


func _strike(origin: Vector3, target: SurvivalEnemy, amount: int) -> void:
	shot.emit(origin, target.global_position, definition.kind, definition.accent)
	var magical := definition.kind in [BuildingDefinition.Kind.ARCANE, BuildingDefinition.Kind.FROST]
	var kind := CombatHealth.DamageKind.MAGICAL if magical else CombatHealth.DamageKind.PHYSICAL
	target.health.take_damage(amount, self, kind)


func _distance_squared(a: Vector3, b: Vector3) -> float:
	return (a - b).slide(Vector3.UP).length_squared()


func _box(size: Vector3, offset: Vector3, color: Color) -> void:
	var box := BoxMesh.new()
	box.size = size
	_part(box, offset, color)


func _part(shape: Mesh, offset: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.material_override = _material(color)
	part.position = offset
	add_child(part)
	return part


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material
