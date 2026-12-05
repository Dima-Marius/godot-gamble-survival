class_name WildernessSite
extends MeshInstance3D

enum Kind { GOLD, WOOD, STONE, METEOR }

@export var kind: Kind
@export var yield_amount := 8
@export var reserve := 4
@export var regeneration_seconds := 44.0

var health: CombatHealth
var rarity := 0
var landing_left := 0.0
var life_left := 0.0
var _remaining := 0
var _recharge := 0.0


func _ready() -> void:
	_remaining = reserve
	var colors := [Color("#cfab52"), Color("#3d7650"), Color("#8d9496"), Color("#92c9e6")]
	var material := StandardMaterial3D.new()
	material.albedo_color = colors[kind] if kind != Kind.METEOR else [Color("#82ccef"), Color("#ad95ed"), Color("#ffc476")][rarity]
	material.roughness = 0.75
	material_override = material
	var crystal := PrismMesh.new()
	crystal.size = Vector3(1.7, 2.0 + rarity * 0.4, 1.65)
	if kind == Kind.WOOD:
		var canopy := CylinderMesh.new()
		canopy.bottom_radius = 1.05
		canopy.top_radius = 0.09
		canopy.height = 2.6
		canopy.radial_segments = 6
		mesh = canopy
		position.y = 1.32
	elif kind == Kind.STONE:
		var rock := SphereMesh.new()
		rock.radial_segments = 6
		rock.rings = 4
		rock.radius = 1.02
		rock.height = 1.5
		mesh = rock
		position.y = 0.78
	else:
		mesh = crystal
		position.y = 1.05 if kind == Kind.GOLD else 12.0
		rotation_degrees.y = 32
	if kind == Kind.METEOR:
		health = CombatHealth.new()
		health.max_health = [145, 250, 360][rarity]
		add_child(health)
	var area := Area3D.new()
	area.collision_layer = 8
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = false
	var collider := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(2.0, 2.45, 2.0)
	collider.shape = bounds
	area.add_child(collider)
	add_child(area)


func step(delta: float) -> void:
	if kind == Kind.METEOR:
		life_left = maxf(0.0, life_left - delta)
		if landing_left > 0.0:
			landing_left = maxf(0.0, landing_left - delta)
			position.y = 1.3 + 10.7 * pow(landing_left / 0.85, 2.0)
	elif _remaining == 0:
		_recharge = maxf(0.0, _recharge - delta)
		if _recharge == 0.0 and regeneration_seconds > 0.0:
			_remaining = reserve
			show()


func harvest() -> int:
	if _remaining <= 0 or kind == Kind.METEOR:
		return 0
	_remaining -= 1
	if _remaining == 0:
		_recharge = regeneration_seconds
		hide()
	return yield_amount


func title() -> String:
	return ["Gold seam", "Timber stand", "Stone outcrop", "Chaos Stone"][kind]
