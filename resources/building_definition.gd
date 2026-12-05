class_name BuildingDefinition
extends Resource

enum Kind { ARROW, CANNON, ARCANE, FROST, WALL }

@export var title: String
@export var kind: Kind
@export var footprint := Vector2i.ONE
@export var cost: int = 50
@export var max_health: int = 120
@export var damage: int = 0
@export var attack_range: float = 0.0
@export var interval: float = 1.0
@export var splash_radius: float = 0.0
@export var chain_targets: int = 0
@export var chain_range: float = 0.0
@export var slow_strength: float = 0.0
@export var slow_duration: float = 0.0
@export var accent := Color.WHITE


func description() -> String:
	match kind:
		Kind.ARROW: return "Rapid physical shots"
		Kind.CANNON: return "%.1f splash radius" % splash_radius
		Kind.ARCANE: return "%d chain jumps" % chain_targets
		Kind.FROST: return "%d%% slow for %.1fs" % [roundi(slow_strength * 100.0), slow_duration]
		_: return "Blocks enemy routes"
